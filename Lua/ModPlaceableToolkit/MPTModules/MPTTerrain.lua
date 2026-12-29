-- Name: MPTTerrain
-- Description: Terrain checks and reversible heightmap edits in the current GE scene
-- Hide: yes

MPTTerrain = {}

local function height(terrain, x, z)
    return getTerrainHeightAtWorldPos(terrain, x, 0, z)
end

local function distance(x, z)
    return math.sqrt(x*x + z*z)
end

-- Conservative swept area on both sides. Animation XML does not guarantee
-- that the direction of opening or the hinge is the same for all variants.
local function swingDepth(radius, length, along)
    local d = math.min(along, length-along)
    return math.sqrt(math.max(0, radius*radius - d*d))
end

function MPTTerrain.scan(terrain, entry, segments, data, result, label, sampler)
    local sample = sampler or height
    if not terrain or terrain == 0 then return end
    local function issue(index, code, message, isError)
        local counter = isError and "errors" or "warnings"
        result[counter] = (result[counter] or 0) + 1
        table.insert(result.issues, {entry=entry, runtimeKey=entry.runtimeKey, uniqueId=entry.uniqueId,
            severity=isError and "error" or "warning", code=code,
            message=string.format("%s · %d (%s) · %s", label, index, segments[index].id, tostring(message))})
    end
    for index, segment in ipairs(segments) do
        local info = data[segment.id]
        local x, _, z = M79Utils.parseVec3(segment.start)
        local ex, _, ez = M79Utils.parseVec3(segment["end"])
        local length = x and ex and distance(ex-x, ez-z) or 0
        if info and length > 0.0001 then
            local dx, dz = (ex-x)/length, (ez-z)/length
            local base = sample(terrain, x, z)
            local gate = info.class == "FenceGate"
            local limit = info.maxSlopeAngle or 45
            if gate then
                length = info.length or length
                limit = math.min(limit, info.maxVerticalAngle or limit)
            end
            local delta = sample(terrain, x+dx*length, z+dz*length) - base
            local slope = math.deg(math.atan(math.abs(delta)/length))
            if not gate and length > 1 then
                local steps = math.min(4096, math.ceil(length))
                local previous = base
                for j=1,steps do
                    local along = length*j/steps
                    local y = sample(terrain,x+dx*along,z+dz*along)
                    slope = math.max(slope,math.deg(math.atan(math.abs(y-previous)*steps/length)))
                    previous = y
                end
            end
            if slope > limit + 0.001 then
                issue(index, "FENCE_SLOPE", MPTLocalization.message("terrainSlope", "angle", string.format("%.2f",slope), "limit", tostring(limit)))
            end
            if gate and length > 0 and length <= 100 then
                if math.abs(delta) > 0.05 then
                    issue(index, "GATE_HEIGHT", MPTLocalization.message("terrainDelta", "cm", string.format("%.1f",delta*100)),
                        math.abs(delta) > 0.20)
                end
                local obstruction, swing = 0, 0
                local steps = math.ceil(length / 0.25)
                for j=0,steps do
                    local along = length*j/steps
                    local ax, az = x + dx*along, z + dz*along
                    if j > 0 and j < steps then
                        obstruction = math.max(obstruction, sample(terrain, ax, az)-base)
                    end
                    local depth = swingDepth(info.swingRadius or 0, length, along)
                    local samples = math.ceil(depth/0.5)
                    for k=1,samples do
                        local side = depth*k/samples
                        swing = math.max(swing, sample(terrain, ax+dz*side, az-dx*side)-base,
                            sample(terrain, ax-dz*side, az+dx*side)-base)
                    end
                end
                if obstruction > 0.05 then
                    issue(index, "GATE_TERRAIN", MPTLocalization.message("terrainIntrusion", "cm", string.format("%.1f",obstruction*100)), true)
                end
                if swing > 0.05 then
                    issue(index, "GATE_SWING", MPTLocalization.message("terrainSwing", "cm", string.format("%.1f",swing*100)))
                end
            end
        end
    end
end

-- Oriented rectangles in world XZ. All areas share the object's base height.
local function rectangle(x, z, dx, dz, width, depth)
    return {x=x, z=z, dx=dx, dz=dz, w=width/2, d=depth/2}
end

function MPTTerrain.gateArea(node, info)
    local x, _, z = getWorldTranslation(node)
    local dx, _, dz = localDirectionToWorld(node, 0, 0, 1)
    local length = info.length
    if not length or length <= 0 or math.abs(distance(dx,dz)-1) > 0.001 then return end
    return {rectangle(x+dx*length/2, z+dz*length/2, dx, dz, length,
        2*math.max(0.5, info.swingRadius or 0))}, x, z
end

function MPTTerrain.objectAreas(node, definition)
    local root = MPTPreviewManager.getPlaceableI3DRoot(node)
    local function position(name)
        if not name then return end
        local part = MPTPathResolver.resolveI3DNode(root, name, definition.i3dMappings)
        if part and part ~= 0 and entityExists(part) then return getWorldTranslation(part) end
    end
    local areas = {}
    for _, area in ipairs(definition.levelAreas or {}) do
        local x, _, z = position(area.startNode)
        local u, _, v = position(area.widthNode)
        local a, _, b = position(area.heightNode)
        if not (x and u and a) then return end
        local w, d = distance(u-x,v-z), distance(a-x,b-z)
        if w < 0.01 or d < 0.01 or math.abs((u-x)*(a-x)+(v-z)*(b-z)) > 0.01*w*d then return end
        table.insert(areas, rectangle((u+a)/2, (v+b)/2, (u-x)/w, (v-z)/w, w, d))
    end
    local _, y = getWorldTranslation(node)
    return areas, y
end

-- A selection can keep its node ID while a parent moves or rotates.
function MPTTerrain.matchesSelection(plan, areas, target)
    if not areas or target ~= plan.target or #areas ~= #plan.areas then return false end
    for i, expected in ipairs(plan.areas) do
        for key, value in pairs(expected) do
            if areas[i][key] ~= value then return false end
        end
    end
    return true
end

function MPTTerrain.plan(terrain, areas, target)
    if not terrain or terrain == 0 or not areas or #areas == 0 or not target then return end
    local unit, size = getTerrainHeightmapUnitSize(terrain), getTerrainSize(terrain)
    if not unit or unit <= 0 or not size or size <= 0 then return end
    local plan = {terrain=terrain, areas=areas, cells={}, target=target, delta=0}
    local seen = {}
    local blend = math.max(2, 2*unit)
    for _, area in ipairs(areas) do
        local padding = unit*math.sqrt(2)
        local radius = distance(area.w+padding, area.d+padding) + blend
        local x1, x2 = math.floor((area.x-radius)/unit), math.ceil((area.x+radius)/unit)
        local z1, z2 = math.floor((area.z-radius)/unit), math.ceil((area.z+radius)/unit)
        if (x2-x1+1)*(z2-z1+1) > 262144 then return end
        for i=x1,x2 do
            for j=z1,z2 do
                local x, z = i*unit, j*unit
                local dx, dz = x-area.x, z-area.z
                local outside = distance(math.max(0,math.abs(dx*area.dx+dz*area.dz)-area.w-padding),
                    math.max(0,math.abs(dx*area.dz-dz*area.dx)-area.d-padding))
                if outside < blend then
                    if math.max(math.abs(x),math.abs(z)) >= size/2 then return end
                    local key = i..":"..j
                    local t = 1 - outside/blend
                    local weight = t*t*(3-2*t)
                    local cell = seen[key]
                    if not cell or weight > cell.weight then
                        local old = height(terrain,x,z)
                        local new = old + weight*(target-old)
                        if math.abs(new-old) > 0.002 then
                            if not cell then
                                cell = {x=x,z=z,old=old}
                                seen[key] = cell
                                table.insert(plan.cells, cell)
                                if #plan.cells > 65536 then return end
                            end
                            cell.new, cell.weight = new, weight
                            plan.delta = math.max(plan.delta,math.abs(new-old))
                        end
                    end
                end
            end
        end
    end
    return plan
end

-- GE quantizes height samples. A value read from terrain can fall just
-- below the original step when written back as a float.
local function writeHeight(terrain, cell, target, restoring)
    setTerrainHeightAtWorldPos(terrain,cell.x,0,cell.z,target)
    local actual = height(terrain,cell.x,cell.z)
    if restoring and math.abs(actual-target) > 0.0001 then
        setTerrainHeightAtWorldPos(terrain,cell.x,0,cell.z,target+(target-actual)*0.5)
        actual = height(terrain,cell.x,cell.z)
    end
    if math.abs(actual-target) > (restoring and 0.0001 or 0.01) then
        error(string.format("Terrain (%g, %g) expected %.7f, got %.7f", cell.x, cell.z, target, actual))
    end
    return actual
end

function MPTTerrain.apply(plan, undo)
    local terrain = plan.terrain
    if terrain ~= getChild(getRootNode(), "terrain") or not entityExists(terrain) then return false end
    local source, dest = "old", "new"
    if undo then source, dest = dest, source end
    for _, c in ipairs(plan.cells) do
        if math.abs(height(terrain,c.x,c.z)-c[source]) > 0.0001 then return false end
    end
    local written = 0
    local ok, err = pcall(function()
        for i, c in ipairs(plan.cells) do
            written = i
            local actual = writeHeight(terrain,c,c[dest],undo)
            if not undo then c.new = actual end
        end
    end)
    if not ok then
        printError("[MPT] "..tostring(err))
        for i=written,1,-1 do
            local c = plan.cells[i]
            local restored, reason = pcall(writeHeight,terrain,c,c[source],true)
            if not restored then printError("[MPT] "..tostring(reason)) end
        end
    end
    return ok
end
