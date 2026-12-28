-- Author: Morima79
-- Name: MPTPlaceableGroups
-- Description: Section boundaries and guarded group edits in GE-serialized placeables XML
-- Hide: yes
-- Version: 1.1.0

MPTPlaceableGroups = {}

function MPTPlaceableGroups.sceneParent(entry)
    if entry.isPreplaced and entry.sceneNode and entityExists(entry.sceneNode) then
        local parent = getParent(entry.sceneNode)
        if parent and parent ~= 0 then return parent end
    end
end

-- Include hidden siblings. An unresolved parent is unsafe when multiple
-- preplaced objects would land in different sections.
function MPTPlaceableGroups.checkParents(entries, groups, strict)
    if not groups then return true end
    local parents, first, unresolved, different = {}, nil, false, false
    for _, entry in ipairs(entries) do
        if entry.isPreplaced then
            local parent = MPTPlaceableGroups.sceneParent(entry)
            local group = groups[entry.index] or false
            if first == nil then first = group end
            different = different or first ~= group
            if not parent then
                unresolved = unresolved or entry.index
            elseif parents[parent] ~= nil and parents[parent].group ~= group then
                return false, MPTLocalization.message("groupConflict", "first", parents[parent].index, "second", entry.index)
            else
                parents[parent] = {group = group, index = entry.index}
            end
        end
    end
    if strict and unresolved and different then return false, MPTLocalization.message("groupParentMissing", "index", unresolved) end
    return true
end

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

local function scan(xml, count, layout)
    if not layout and not xml:find("g:", 1, true) then return nil end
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
                    if layout then
                        table.insert(layout.markers, {first = start, last = last + 2, before = index, name = name})
                    end
                    active = nil
                    if name ~= "" then
                        occurrences[name] = (occurrences[name] or 0) + 1
                        active = {first = index, name = name, key = name .. ":" .. occurrences[name]}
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
                if layout and depth == 1 then layout.starts[index] = start end
                depth = depth - 1
            else
                local name = xml:match("^<([^%s/>]+)", start)
                if depth == 0 then assert(name == "placeables") end
                if depth == 1 and name == "placeable" then
                    if layout then layout.starts[index] = start end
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
    local ok, groups = pcall(function() return scan(saveXMLFileToMemory(id), count) end)
    if not ok then return nil, MPTLocalization.message("invalidGroups") end
    return groups
end

-- Ordinary writers may append after the final stop or remove whole entries.
-- Compare every direct marker, including empty and equally named sections.
function MPTPlaceableGroups.boundaries(path)
    local tx = MPTXmlTransaction
    local id, reason = tx.openPlaceablesXml(path, "mptGroupBoundaries")
    if not id then return nil, reason end
    local ok, layout = pcall(function()
        local xml = saveXMLFileToMemory(id)
        local result = {markers = {}, starts = {}}
        if xml:find("g:", 1, true) then
            result.groups = scan(xml, getXMLNumOfElements(id, "placeables.placeable") or 0, result)
            for _, marker in ipairs(result.markers) do
                marker.text = xml:sub(marker.first, marker.last)
            end
        end
        return result
    end)
    tx.closeXml(id)
    if not ok then return nil, MPTLocalization.message("invalidGroups") end
    return layout
end

function MPTPlaceableGroups.matchesBoundaries(expected, path, removed)
    local actual = MPTPlaceableGroups.boundaries(path)
    if not actual or #actual.markers ~= #expected.markers then return false end
    for i, marker in ipairs(expected.markers) do
        local before = marker.before
        for _, index in ipairs(removed or {}) do
            if index < marker.before then before = before - 1 end
        end
        if actual.markers[i].text ~= marker.text or actual.markers[i].before ~= before then return false end
    end
    return true
end

-- GE's assert only supports strings. Preserve localized message objects.
local function requireEdit(condition, reason)
    if not condition then error(reason, 0) end
end

-- GE caches checksums by path and second argument, even after a write.
-- Use a fresh comparison key for each pair, never copy read-only attributes.
local serial = 0
local function nextKey()
    serial = serial + 1
    return "mpt_groups_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. serial .. "_"
        .. tostring(getTimeSec()):gsub("%D", "") .. "_" .. tostring(math.random(100000, 999999))
end

local function fingerprint(path, key)
    requireEdit(type(getFileMD5) == "function" and fileExists(path), MPTLocalization.message("groupReadOnly"))
    local value = getFileMD5(path, key)
    requireEdit(type(value) == "string" and #value == 32 and value:match("^%x+$")
        and not value:match("^0+$"), MPTLocalization.message("groupReadOnly"))
    return value
end

local function inspect(path)
    local tx = MPTXmlTransaction
    local id, err = tx.openPlaceablesXml(path, "mptGroupEdit")
    if not id then error(err, 0) end
    local ok, doc = pcall(function()
        local state, reason = tx.readOpenPlaceablesState(id, path)
        if not state then error(reason, 0) end
        local result = {xml = saveXMLFileToMemory(id), state = state, starts = {}, markers = {}}
        local parsed, groups = pcall(scan, result.xml, #state.entries, result)
        requireEdit(parsed, MPTLocalization.message("invalidGroups"))
        result.groups = groups
        return result
    end)
    tx.closeXml(id)
    if not ok then error(doc, 0) end
    return doc
end

local function withStage(text, callback)
    local path = M79Utils.joinPath(getAppDataPath(), nextKey() .. ".xml")
    requireEdit(not fileExists(path) and type(deleteFile) == "function", MPTLocalization.message("groupReadOnly"))
    local out = io.open(path, "w")
    requireEdit(out, MPTLocalization.message("groupReadOnly"))
    local written, reason = pcall(function() out:write(text) end)
    local closed = pcall(function() out:close() end)
    local ok, value, detail = pcall(function()
        if not written then error(reason, 0) end
        requireEdit(closed, MPTLocalization.message("groupReadOnly"))
        return callback(path)
    end)
    if fileExists(path) then deleteFile(path) end
    if not ok then error(value, 0) end
    return value, detail
end

local function matches(path, text)
    return withStage(text, function(reference)
        local key = nextKey()
        return fingerprint(path, key) == fingerprint(reference, key)
    end)
end

local function markerText(name)
    requireEdit(type(name) == "string" and not name:find("[%c]") and not name:find("--", 1, true)
        and not name:find("%-$") and not name:find("^%s") and not name:find("%s$"), MPTLocalization.message("groupBadEdit"))
    return "<!-- g:" .. name .. " -->"
end

-- Explicit edits use one-based marker ordinals and zero-based XML boundaries.
-- Never search by group name, unique ID, visible row or the contents of a comment.
local function patch(doc, edits)
    local changes, used = {}, {}
    local function add(first, last, text)
        changes[#changes + 1] = {first = first, last = last, text = text, order = #changes + 1}
    end
    requireEdit(type(edits) == "table" and #edits > 0, MPTLocalization.message("groupBadEdit"))
    for _, edit in ipairs(edits) do
        local old = doc.markers[edit.marker]
        if edit.marker ~= nil then
            requireEdit(old and not used[old], MPTLocalization.message("groupBadEdit"))
            used[old] = true
        end
        local before = edit.before
        if edit.remove or (old and before ~= nil and before ~= old.before) then
            requireEdit(old and (not edit.remove or (before == nil and edit.name == nil)), MPTLocalization.message("groupBadEdit"))
            -- A GE marker owns its indentation and trailing line break.
            local first = old.first - 4
            local eol = doc.xml:match("^(\r?\n)", old.last + 1)
            requireEdit(eol and doc.xml:sub(first, old.first - 1) == "    "
                and doc.xml:sub(first - 1, first - 1) == "\n", MPTLocalization.message("groupReadOnly"))
            add(first, old.last + #eol, "")
        end
        if not edit.remove then
            local name = edit.name
            if old and name == nil then name = old.name end
            local text = markerText(name)
            if old and (before == nil or before == old.before) then
                if old.name ~= name then add(old.first, old.last, text) end
            else
                local start = doc.starts[before]
                requireEdit(start, MPTLocalization.message("groupBadEdit"))
                local indent = before == #doc.state.entries and "" or "    "
                local first = start - #indent
                requireEdit(doc.xml:sub(first, start - 1) == indent
                    and doc.xml:sub(first - 1, first - 1) == "\n", MPTLocalization.message("groupReadOnly"))
                local eol = doc.xml:sub(first - 2, first - 1) == "\r\n" and "\r\n" or "\n"
                add(first, first - 1, "    " .. text .. eol)
            end
        end
    end
    table.sort(changes, function(a, b)
        if a.first == b.first then return a.order < b.order end
        return a.first < b.first
    end)
    local parts, cursor = {}, 1
    for _, change in ipairs(changes) do
        requireEdit(change.first >= cursor, MPTLocalization.message("groupBadEdit"))
        table.insert(parts, doc.xml:sub(cursor, change.first - 1))
        table.insert(parts, change.text)
        cursor = change.last + 1
    end
    table.insert(parts, doc.xml:sub(cursor))
    return table.concat(parts)
end

local function checkCache(toolkit, state, groups)
    local cached = toolkit.placeablesCache
    local stale = MPTLocalization.message("groupStale")
    requireEdit(cached and #cached == #state.entries, stale)
    for i, entry in ipairs(state.entries) do
        local row = cached[i]
        requireEdit(row.index == entry.index and row.uniqueId == entry.uniqueId
            and row.isPreplaced == entry.isPreplaced, stale)
    end
    local valid, reason = MPTPlaceableGroups.checkParents(cached, groups, true)
    if not valid then error(reason, 0) end
end

local function commit(toolkit, file, base, edits)
    local candidate = patch(base, edits)
    local function unchanged()
        requireEdit(toolkit.settings.placeablesConfigFilename == file and matches(file, base.xml), MPTLocalization.message("groupStale"))
    end
    unchanged()
    if candidate == base.xml then return true, {unchanged = true} end
    return withStage(candidate, function(stage)
        local tx = MPTXmlTransaction
        local function verify(path)
            local after = inspect(path)
            requireEdit(after.xml == candidate and after.state.snapshot == base.state.snapshot
                and matches(path, candidate), MPTLocalization.message("groupMismatch"))
            checkCache(toolkit, base.state, after.groups)
            return true, after.groups
        end
        verify(stage)
        return tx.execute(toolkit, {
            editGroups = true,
            filename = file,
            preflight = function()
                unchanged()
                return true
            end,
            revalidate = function(_, backup)
                requireEdit(matches(backup, base.xml), MPTLocalization.message("changedDuringBackup"))
                requireEdit(matches(stage, candidate), MPTLocalization.message("groupMismatch"))
                unchanged()
                return true
            end,
            write = function()
                if copyFile(stage, file, true) == false then return false, MPTLocalization.message("copyFalse") end
                return true
            end,
            verify = function() return verify(file) end,
            recover = function(backup, reason)
                if matches(file, base.xml) then return reason end
                -- A different file could be a concurrent edit or a partial copy.
                -- Never overwrite unknown bytes. Keep the backup for recovery.
                requireEdit(matches(file, candidate) and matches(backup, base.xml), MPTLocalization.message("groupUnknown"))
                local restored, err = tx.restoreBackup(backup, file)
                if not restored then error(err, 0) end
                requireEdit(matches(file, base.xml), MPTLocalization.message("groupMismatch"))
                return MPTLocalization.message("originalRestored", "reason", reason)
            end
        })
    end)
end

-- Internal until the editor is available. Bind a draft to the original path
-- and bytes. Expose only copies of the marker metadata to the caller.
function MPTPlaceableGroups.beginEdit(toolkit)
    local ok, result = pcall(function()
        local file = toolkit.settings.placeablesConfigFilename
        local base = inspect(file)
        requireEdit(matches(file, base.xml), MPTLocalization.message("groupReadOnly"))
        checkCache(toolkit, base.state, base.groups)
        local markers = {}
        for i, marker in ipairs(base.markers) do
            markers[i] = {before = marker.before, name = marker.name}
        end
        local function preview(_, edits)
            local ok, result = pcall(function()
                local candidate = patch(base, edits)
                local parsed, groups = pcall(scan, candidate, #base.state.entries)
                requireEdit(parsed, MPTLocalization.message("invalidGroups"))
                checkCache(toolkit, base.state, groups)
                return groups or {}
            end)
            if not ok then return nil, result end
            return result
        end
        local function save(_, edits)
            local called, saved, detail = pcall(commit, toolkit, file, base, edits)
            if not called then return false, saved end
            if saved and not detail.unchanged then
                toolkit.placeableGroups, toolkit.groupWarning = detail.verificationResult, nil
            end
            return saved, detail
        end
        return {markers = markers, count = #base.state.entries, groups = base.groups or {},
            preview = preview, save = save}
    end)
    if not ok then return nil, result end
    return result
end
