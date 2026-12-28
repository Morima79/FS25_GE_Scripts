-- Hide: yes
-- Isolated GE feasibility probe. Never replace a map or an existing file.
local function read(path)
    local tx = MPTXmlTransaction
    local id = assert(tx.openPlaceablesXml(path, "mptReorderProbe"))
    local state, reason = tx.readOpenPlaceablesState(id, path)
    local _, warning, layout = MPTPlaceableGroups.read(id)
    tx.closeXml(id)
    assert(state, tostring(reason))
    assert(layout, tostring(warning))
    return layout, state.entries
end

-- Only move standalone blocks in canonical GE output, including indentation
-- and the final newline. Internal newlines belong to the block.
local function lineStart(xml, first, indent)
    local pos = first - #indent
    assert(xml:sub(pos - 1, first - 1) == "\n" .. indent, "Unsupported indentation")
    return pos
end

local function move(parent, source, key, before)
    assert(folderExists(parent) and fileExists(source), "Invalid inputs")
    local doc, entries = read(source)
    local xml, order = doc.xml, {}
    local slot, target
    for _, node in ipairs(doc.nodes) do
        if node.key == key then slot = node end
        if node.key == before then target = node end
    end
    assert(slot and slot.kind ~= "marker" and slot ~= target and (target or not before), "Invalid move")
    local dest = target and lineStart(xml, target.first, "    ") or lineStart(xml, doc.starts[#entries], "")
    local first = lineStart(xml, slot.first, "    ")
    local stop = slot.last + 1 + #assert(xml:match("^(\r?\n)", slot.last + 1))
    local block = xml:sub(first, stop - 1)
    local rest = xml:sub(1, first - 1) .. xml:sub(stop)
    if dest >= stop then dest = dest - #block end
    local candidate = rest:sub(1, dest - 1) .. block .. rest:sub(dest)
    for _, node in ipairs(doc.nodes) do
        if node == target then order[#order + 1] = slot end
        if node ~= slot then order[#order + 1] = node end
    end
    if not target then order[#order + 1] = slot end

    local dir = M79Utils.joinPath(parent, "T98_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999))
    assert(not folderExists(dir) and not fileExists(dir), "Probe directory exists")
    createFolder(dir)
    local path = M79Utils.joinPath(dir, "candidate.xml")
    assert(folderExists(dir) and not fileExists(path), "Unsafe output")
    local out = assert(io.open(path, "w"))
    out:write(candidate)
    out:close()
    local actual, result = read(path)
    assert(actual.xml == candidate and #entries == #result and #order == #actual.nodes, "Round trip differs")
    for i, node in ipairs(order) do
        local other = actual.nodes[i]
        assert(node.kind == other.kind, "Node kind changed")
        assert(xml:sub(node.first, node.last) == actual.xml:sub(other.first, other.last), "Block changed")
        if node.kind == "placeable" then
            assert(entries[node.before + 1].snapshot == result[other.before + 1].snapshot, "Payload changed")
            if slot.kind == "comment" then
                assert(node.before == other.before and node.section == other.section, "Placeable moved")
            end
        elseif slot.kind == "comment" and node.kind == "marker" then
            assert(node.before == other.before, "Boundary moved")
        end
    end
    print(string.format("[T98] PASS %s, %d entries, %d nodes: %s", key, #result, #order, path))
    return path
end

-- Object indices start at zero. Marker and comment ordinals start at one.
function probePlaceableReorder(parent, source, from, before, marker)
    assert(not (before and marker), "Ambiguous target")
    return move(parent, source, "placeable:" .. from,
        before and "placeable:" .. before or marker and "marker:" .. marker or nil)
end

-- Target keys refer to the current source. An omitted key means end of list.
function probeCommentReorder(parent, source, ordinal, beforeKey)
    return move(parent, source, "comment:" .. ordinal, beforeKey)
end
