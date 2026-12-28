-- Author: Morima79
-- Name: MPTPlaceableGroups
-- Description: Read-only section boundaries in GE-serialized placeables XML
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableGroups = {}

-- GE has no comment iterator. Only inspect the serialization of a parsed handle.
-- Skip quoted attributes as a unit, including '>' and comment-like values.
local function tagEnd(xml, pos)
    while true do
        pos = assert(xml:find("[>\"']", pos))
        local char = xml:sub(pos, pos)
        if char == ">" then return pos end
        pos = assert(xml:find(char, pos + 1, true)) + 1
    end
end

local function scan(id, count)
    local xml = saveXMLFileToMemory(id)
    if not xml:find("g:", 1, true) then return nil end
    local groups, occurrences = {}, {}
    local pos, depth, index, active = 1, 0, 0, nil
    while true do
        local start = xml:find("<", pos, true)
        if not start then break end
        if xml:sub(start, start + 3) == "<!--" then
            local last = assert(xml:find("-->", start + 4, true))
            if depth == 1 then
                local text = xml:sub(start + 4, last - 1)
                local name = text:match("^%s*g:%s*(.-)%s*$")
                if name then
                    assert(not text:find("[\r\n]"))
                    active = nil
                    if name ~= "" then
                        occurrences[name] = (occurrences[name] or 0) + 1
                        active = {name = name, key = name .. ":" .. occurrences[name]}
                    end
                end
            end
            pos = last + 3
        elseif xml:sub(start, start + 1) == "<?" then
            pos = assert(xml:find("?>", start + 2, true)) + 2
        else
            -- Fall back for declarations or CDATA instead of guessing boundaries.
            assert(xml:sub(start, start + 1) ~= "<!")
            local last = tagEnd(xml, start + 1)
            if xml:sub(start + 1, start + 1) == "/" then
                depth = depth - 1
            else
                local name = xml:match("^<([^%s/>]+)", start)
                if depth == 0 then assert(name == "placeables") end
                if depth == 1 and name == "placeable" then
                    groups[index] = active
                    index = index + 1
                end
                if xml:sub(last - 1, last - 1) ~= "/" then depth = depth + 1 end
            end
            pos = last + 1
        end
    end
    assert(depth == 0 and not active and index == count)
    if next(groups) then return groups end
end

-- Publish only after validating the whole document. Indices are zero-based,
-- independent of unique IDs, source filters and the order of visible rows.
function MPTPlaceableGroups.read(id, count)
    local ok, groups = pcall(scan, id, count)
    if not ok then return nil, MPTLocalization.message("invalidGroups") end
    return groups
end
