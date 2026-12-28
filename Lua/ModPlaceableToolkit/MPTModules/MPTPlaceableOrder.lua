-- Author: Morima79
-- Name: MPTPlaceableOrder
-- Description: Private draft of complete XML nodes between fixed section boundaries
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableOrder = {}

-- Positions in the sequence include markers. Sections start at zero and
-- include empty sections, even when consecutive markers share an XML index.
local function locate(nodes, key)
    local from, section, boundaries = nil, 0, {[0] = 0}
    for i, node in ipairs(nodes) do
        if node.kind == "marker" then
            boundaries[node.section] = i
        elseif node.key == key then
            from, section = i, #boundaries
        end
    end
    return from, section, boundaries
end

local function neighbour(nodes, i, step)
    repeat i = i + step until not nodes[i] or not nodes[i].deleted
    if nodes[i] and nodes[i].kind ~= "marker" then return i end
end

local function copy(values)
    local result = {}
    for k, v in pairs(values) do result[k] = v end
    return result
end

local function move(nodes, key, action, target)
    local from, section, boundaries = locate(nodes, key)
    if not from or nodes[from].deleted then return nil end
    local dest
    if action == "section" then
        if not boundaries[target] or target == section then return nil end
        dest = boundaries[target + 1] or (#nodes + 1)
        if from < dest then dest = dest - 1 end
    elseif action == "up" then dest = neighbour(nodes, from, -1)
    elseif action == "down" then dest = neighbour(nodes, from, 1)
    elseif action == "first" and neighbour(nodes, from, -1) then dest = boundaries[section] + 1
    elseif action == "last" and neighbour(nodes, from, 1) then dest = (boundaries[section + 1] or (#nodes + 1)) - 1
    end
    if not dest or dest == from then return nil end
    local result = copy(nodes)
    table.remove(result, from)
    table.insert(result, dest, nodes[from])
    return result
end

-- A different row count needs new separators. Only expand/collapse the
-- root when its original content is exactly the canonical GE row layout.
local function resizedXml(base, blocks)
    local xml, last = base.xml, base.rootEnd
    local eol = xml:find("\r\n", 1, true) and "\r\n" or "\n"
    local prefix = xml:sub(1, last - (base.rootClose and 1 or 2))
    local suffix = xml:sub(base.rootClose and base.rootClose + #"</placeables>" or last + 1)
    local function assemble(rows)
        if #rows == 0 then return prefix .. "/>" .. suffix end
        local gap = eol .. "    "
        return prefix .. ">" .. gap .. table.concat(rows, gap) .. eol .. "</placeables>" .. suffix
    end
    local original = {}
    for i, node in ipairs(base.nodes) do original[i] = xml:sub(node.first, node.last) end
    if assemble(original) ~= xml then error(MPTLocalization.message("groupReadOnly"), 0) end
    return assemble(blocks)
end

local function project(base, draft)
    local nodes, blocks = {}, {}
    local plan = {nodes = nodes, indices = {}, keys = {}, reordered = false}
    for _, node in ipairs(draft) do
        if not node.deleted then nodes[#nodes + 1] = node end
        if node.deleted or node.edited then plan.edited = true end
    end
    local section, index, comments = 0, 0, 0
    for i, node in ipairs(nodes) do
        blocks[i] = node.edited and ("<!--" .. node.text .. "-->") or base.xml:sub(node.first, node.last)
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
    if #nodes ~= #base.nodes then
        plan.xml = resizedXml(base, blocks)
    else
        local parts, cursor = {}, 1
        for i, slot in ipairs(base.nodes) do
            local gap = base.xml:sub(cursor, slot.first - 1)
            if i > 1 and gap:find("%S") then error(MPTLocalization.message("groupReadOnly"), 0) end
            parts[#parts + 1] = gap
            parts[#parts + 1] = blocks[i]
            cursor = slot.last + 1
        end
        parts[#parts + 1] = base.xml:sub(cursor)
        plan.xml = table.concat(parts)
    end
    return plan
end

-- Only detached rows leave the draft. In particular a caller cannot inject
-- XML, supply a permutation or change what a later save will verify.
function MPTPlaceableOrder.new(base, validate, persist)
    local nodes, closed = base.nodes, false
    local originalPositions, originals, position = {}, {}, 0
    for _, node in ipairs(nodes) do
        if node.kind ~= "marker" then
            position = position + 1
            originalPositions[node.key], originals[node.key] = position, node.text
        end
    end
    local function preview(proposed)
        local plan = project(base, proposed)
        validate(plan)
        local result = {rows = {}, sections = {[0] = {section = 0, name = ""}},
            indices = plan.indices, changed = plan.xml ~= base.xml}
        local section, current = 0, 0
        for i, node in ipairs(proposed) do
            if node.kind == "marker" then
                section = node.section
                result.sections[section] = {section = section, name = node.name}
            else
                if not node.deleted then current = current + 1 end
                local following = neighbour(proposed, i, 1)
                local row = {kind = node.kind, key = node.key, targetKey = plan.keys[node.key],
                    originalPosition = originalPositions[node.key], position = not node.deleted and current or nil,
                    originalSection = node.section, section = section, text = node.text,
                    originalText = originals[node.key], deleted = node.deleted, edited = node.edited,
                    canMoveUp = not node.deleted and neighbour(proposed, i, -1) ~= nil,
                    canMoveDown = not node.deleted and following ~= nil}
                if node.deleted then
                    result.hasDeleted = true
                    if following then row.targetKey = plan.keys[proposed[following].key] end
                end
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
    local serial = 0
    local function comment(_, action, key, text, target)
        local at, section, boundaries = locate(nodes, key)
        local old = nodes[at]
        local result = copy(nodes)
        local adding = action == "before" or action == "after" or action == "append"
        if adding or action == "edit" then
            local reason = MPTPlaceableGroups.commentError(text)
            if reason then return nil, reason end
        end
        if adding then
            if action == "append" then
                if not boundaries[target] then return try(nil) end
                at, section = boundaries[target + 1] or (#nodes + 1), target
            elseif not old or old.deleted then return try(nil)
            elseif action == "after" then at = at + 1 end
            serial = serial + 1
            key = "new:" .. serial
            table.insert(result, at, {kind = "comment", key = key, text = text, section = section, edited = true})
        else
            if not old or old.kind ~= "comment" then return try(nil) end
            local node = copy(old)
            if action == "restore" and node.deleted then node.deleted = nil
            elseif node.deleted then return try(nil)
            elseif action == "delete" then node.deleted = true
            elseif action == "edit" then
                node.text, node.edited = text, text ~= originals[key]
            else return try(nil) end
            result[at] = node
        end
        local view, reason = try(result)
        if view then view.focus = key end
        return view, reason
    end
    local function save()
        if closed then return false, MPTLocalization.message("groupStale") end
        local ok, saved, detail = pcall(function() return persist(project(base, nodes)) end)
        if not ok then return false, saved end
        closed = saved
        return saved, detail
    end
    return {
        comment = comment,
        preview = function() return try(nodes) end,
        move = function(_, key, action, target) return try(move(nodes, key, action, target)) end,
        reset = function() return try(base.nodes) end,
        save = save
    }
end
