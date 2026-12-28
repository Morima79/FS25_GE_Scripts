-- Author: Morima79
-- Name: MPTPlaceableOrder
-- Description: Private draft of complete XML nodes between fixed section boundaries
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableOrder = {}

-- Positions in the sequence include markers. Sections start at zero and
-- include empty sections, even when consecutive markers share an XML index.
local function move(nodes, key, action, target)
    local from, section, boundaries = nil, 0, {[0] = 0}
    for i, node in ipairs(nodes) do
        if node.kind == "marker" then
            boundaries[node.section] = i
        elseif node.key == key then
            from, section = i, #boundaries
        end
    end
    if not from then return nil end
    local first = boundaries[section] + 1
    local last = (boundaries[section + 1] or (#nodes + 1)) - 1
    local dest
    if action == "section" then
        if not boundaries[target] or target == section then return nil end
        dest = boundaries[target + 1] or (#nodes + 1)
        if from < dest then dest = dest - 1 end
    elseif action == "up" and from > first then dest = from - 1
    elseif action == "down" and from < last then dest = from + 1
    elseif action == "first" then dest = first
    elseif action == "last" then dest = last
    end
    if not dest or dest == from then return nil end
    local result = {}
    for i, node in ipairs(nodes) do result[i] = node end
    table.remove(result, from)
    table.insert(result, dest, nodes[from])
    return result
end

-- Keep all separators in their original slots. Unknown root children must
-- never be crossed by a move. The scanner owns all block boundaries.
local function project(base, nodes)
    local parts, cursor, section, index, comments = {}, 1, 0, 0, 0
    local plan = {nodes = nodes, indices = {}, keys = {}, reordered = false}
    for i, node in ipairs(nodes) do
        local slot = base.nodes[i]
        local gap = base.xml:sub(cursor, slot.first - 1)
        if i > 1 and gap:find("%S") then
            error(MPTLocalization.message("groupReadOnly"), 0)
        end
        parts[#parts + 1] = gap
        parts[#parts + 1] = base.xml:sub(node.first, node.last)
        cursor = slot.last + 1
        if node.kind == "marker" then
            section = section + 1
            if node ~= base.markers[section] then error(MPTLocalization.message("groupMismatch"), 0) end
        elseif node.kind == "placeable" then
            plan.indices[node.before] = index
            plan.keys[node.key] = "placeable:" .. index
            if index ~= node.before then plan.reordered = true end
            index = index + 1
        else
            comments = comments + 1
            plan.keys[node.key] = "comment:" .. comments
        end
    end
    parts[#parts + 1] = base.xml:sub(cursor)
    plan.xml = table.concat(parts)
    return plan
end

-- Only detached rows leave the draft. In particular a caller cannot inject
-- XML, supply a permutation or change what a later save will verify.
function MPTPlaceableOrder.new(base, validate, persist)
    local nodes, closed = base.nodes, false
    local originalPositions, position = {}, 0
    for _, node in ipairs(nodes) do
        if node.kind ~= "marker" then
            position = position + 1
            originalPositions[node.key] = position
        end
    end
    local function preview(proposed)
        local plan = project(base, proposed)
        validate(plan)
        local result = {rows = {}, sections = {[0] = {section = 0, name = ""}},
            indices = plan.indices, changed = plan.xml ~= base.xml}
        local section = 0
        for i, node in ipairs(proposed) do
            if node.kind == "marker" then
                section = node.section
                result.sections[section] = {section = section, name = node.name}
            else
                local row = {kind = node.kind, key = node.key, targetKey = plan.keys[node.key],
                    originalPosition = originalPositions[node.key], position = #result.rows + 1,
                    originalSection = node.section, section = section, text = node.text,
                    canMoveUp = i > 1 and proposed[i - 1].kind ~= "marker",
                    canMoveDown = i < #proposed and proposed[i + 1].kind ~= "marker"}
                if node.kind == "placeable" then
                    row.originalIndex, row.index = node.before, plan.indices[node.before]
                end
                result.rows[#result.rows + 1] = row
            end
        end
        nodes = proposed
        return result
    end
    local function try(proposed)
        if closed then return nil, MPTLocalization.message("groupStale") end
        if not proposed then return nil, MPTLocalization.message("groupBadEdit") end
        local ok, result = pcall(preview, proposed)
        if not ok then return nil, result end
        return result
    end
    local function save()
        if closed then return false, MPTLocalization.message("groupStale") end
        local ok, saved, detail = pcall(function() return persist(project(base, nodes)) end)
        if not ok then return false, saved end
        closed = saved
        return saved, detail
    end
    return {
        preview = function() return try(nodes) end,
        move = function(_, key, action, target) return try(move(nodes, key, action, target)) end,
        reset = function() return try(base.nodes) end,
        save = save
    }
end
