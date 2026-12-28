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
function MPTPlaceableGroups.checkParents(entries, groups, strict, indices)
    if not groups then return true end
    local parents, first, unresolved, different = {}, nil, false, false
    for _, entry in ipairs(entries) do
        if entry.isPreplaced then
            local parent = MPTPlaceableGroups.sceneParent(entry)
            local group = groups[indices and indices[entry.index] or entry.index] or false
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

-- Keep the original comment in the model and shorten only its display text.
function MPTPlaceableGroups.commentLabel(text)
    local line = text:gsub("%s+", " "):match("^%s*(.-)%s*$")
    local limit = 84
    if #line > limit then
        while line:byte(limit + 1) >= 128 and line:byte(limit + 1) < 192 do limit = limit - 1 end
        line = line:sub(1, limit) .. "…"
    end
    return MPTLocalization.text("xmlComment") .. "  ·  " .. line
end

local function markerName(text)
    return text:match("^%s*g:%s*(.-)%s*$")
end

-- GE has no Lua utf8 library. Accept XML 1.0 characters encoded as UTF-8
-- scalars only. In particular reject truncated, overlong and surrogate forms.
local function isSpace(code)
    return code == 32 or (code >= 9 and code <= 13) or code == 0x85 or code == 0xA0
        or code == 0x1680 or (code >= 0x2000 and code <= 0x200A) or code == 0x2028
        or code == 0x2029 or code == 0x202F or code == 0x205F or code == 0x3000
end

local function xmlCharacters(text)
    local i, content = 1, false
    while i <= #text do
        local b = text:byte(i)
        local size, code
        if b < 0x80 then size, code = 1, b
        elseif b < 0xC2 or b > 0xF4 then return false
        elseif b < 0xE0 then size, code = 2, b % 32
        elseif b < 0xF0 then size, code = 3, b % 16
        else size, code = 4, b % 8 end
        for j = i + 1, i + size - 1 do
            local nextByte = text:byte(j)
            if not nextByte or nextByte < 0x80 or nextByte > 0xBF then return false end
            code = code * 64 + nextByte - 0x80
        end
        if (size == 3 and code < 0x800) or (size == 4 and code < 0x10000)
            or (code < 32 and code ~= 9 and code ~= 10 and code ~= 13)
            or (code >= 0xD800 and code <= 0xDFFF) or code == 0xFFFE or code == 0xFFFF or code > 0x10FFFF then
            return false
        end
        content = content or not isSpace(code)
        i = i + size
    end
    return true, content
end

function MPTPlaceableGroups.commentError(text)
    if type(text) ~= "string" then return MPTLocalization.message("commentBlank") end
    local valid, content = xmlCharacters(text)
    if not valid then return MPTLocalization.message("commentCharacter") end
    if not content then return MPTLocalization.message("commentBlank") end
    if markerName(text) then return MPTLocalization.message("commentReserved") end
    if text:find("--", 1, true) or text:sub(-1) == "-" then return MPTLocalization.message("commentDash") end
    if text:find("\r", 1, true) then return MPTLocalization.message("commentLoss") end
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

-- Byte ranges refer to this GE serialization only. A section is the ordinal
-- of its opening marker (including stops), or zero before the first marker.
local function scan(xml, count)
    local layout = {xml = xml, starts = {}, markers = {}, nodes = {}}
    local groups, occurrences = {}, {}
    local pos, depth, index, comments = 1, 0, 0, 0
    local active, pending
    local function append(kind, ordinal, first, last)
        local node = {
            kind = kind, key = kind .. ":" .. ordinal, first = first, last = last,
            before = index, section = #layout.markers, group = active
        }
        layout.nodes[#layout.nodes + 1] = node
        return node
    end
    while true do
        local start = xml:find("<", pos, true)
        if not start then break end
        if xml:sub(start, start + 3) == "<!--" then
            local last = assert(xml:find("-->", start + 4, true))
            if depth == 1 then
                local text = xml:sub(start + 4, last - 1)
                local name = markerName(text)
                if name then
                    assert(not text:find("[\r\n]"))
                    active = nil
                    if name ~= "" then
                        occurrences[name] = (occurrences[name] or 0) + 1
                        active = {first = index, name = name, key = name .. ":" .. occurrences[name]}
                    end
                    local ordinal = #layout.markers + 1
                    local marker = append("marker", ordinal, start, last + 2)
                    marker.section, marker.name, marker.text = ordinal, name, xml:sub(start, last + 2)
                    layout.markers[ordinal] = marker
                else
                    comments = comments + 1
                    append("comment", comments, start, last + 2).text = text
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
                if depth == 1 then
                    layout.starts[index], layout.rootClose = start, start
                end
                if depth == 2 and pending then
                    pending.last = last
                    pending = nil
                end
                depth = depth - 1
            else
                local name = xml:match("^<([^%s/>]+)", start)
                local empty = xml:sub(last - 1, last - 1) == "/"
                if depth == 0 then
                    assert(name == "placeables")
                    layout.rootEnd = last
                end
                if depth == 1 and name == "placeable" then
                    local node = append("placeable", index, start, last)
                    if not empty then pending = node end
                    layout.starts[index] = start
                    groups[index] = active
                    index = index + 1
                end
                if not empty then depth = depth + 1 end
            end
            pos = last + 1
        end
    end
    assert(depth == 0 and not pending and not active and index == count)
    if next(groups) then layout.groups = groups end
    return layout
end

-- Keep the original group and warning results for callers that only need
-- membership. Never expose partial nodes after a failed scan.
function MPTPlaceableGroups.read(id, count)
    local ok, layout = pcall(function()
        return scan(saveXMLFileToMemory(id), count or getXMLNumOfElements(id, "placeables.placeable") or 0)
    end)
    if not ok then return nil, MPTLocalization.message("invalidGroups") end
    return layout.groups, nil, layout
end

-- Ordinary writers may append after the final stop or remove whole entries.
-- Compare every direct marker, including empty and equally named sections.
function MPTPlaceableGroups.boundaries(path)
    local tx = MPTXmlTransaction
    local id, reason = tx.openPlaceablesXml(path, "mptGroupBoundaries")
    if not id then return nil, reason end
    local _, warning, layout = MPTPlaceableGroups.read(id)
    tx.closeXml(id)
    return layout, warning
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
        local _, warning, result = MPTPlaceableGroups.read(id, #state.entries)
        requireEdit(result, warning)
        result.state = state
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

local function checkCache(toolkit, state, groups, indices)
    local cached = toolkit.placeablesCache
    local stale = MPTLocalization.message("groupStale")
    requireEdit(cached and #cached == #state.entries, stale)
    for i, entry in ipairs(state.entries) do
        local row = cached[i]
        requireEdit(row.index == entry.index and row.uniqueId == entry.uniqueId
            and row.isPreplaced == entry.isPreplaced, stale)
    end
    local valid, reason = MPTPlaceableGroups.checkParents(cached, groups, true, indices)
    if not valid then error(reason, 0) end
end

-- Compare the exact sequence as well as the parsed payload. T97 keeps its
-- whole-document snapshot check, which intentionally rejects permutations.
local function checkOrder(base, plan, layout)
    local mismatch = MPTLocalization.message("groupMismatch")
    requireEdit(#layout.nodes == #plan.nodes and #layout.markers == #base.markers, mismatch)
    for i, original in ipairs(plan.nodes) do
        local node = layout.nodes[i]
        requireEdit(node.kind == original.kind, mismatch)
        if node.kind == "comment" then
            requireEdit(node.text == original.text and node.key == plan.keys[original.key], mismatch)
        else
            requireEdit(layout.xml:sub(node.first, node.last) == base.xml:sub(original.first, original.last), mismatch)
        end
        if node.kind == "placeable" then
            requireEdit(plan.indices[original.before] == node.before, mismatch)
            if layout.state then
                requireEdit(layout.state.entries[node.before + 1].snapshot
                    == base.state.entries[original.before + 1].snapshot, mismatch)
            end
        end
    end
end

local function checkReady(toolkit, base)
    requireEdit(not toolkit.orderReloadRequired and toolkit.placeableLayoutXml == base.xml,
        MPTLocalization.message("groupStale"))
    requireEdit(not toolkit:hasPendingGroupChanges(), MPTLocalization.message("groupPending"))
end

local function commit(toolkit, file, base, candidate, plan)
    local function unchanged()
        if plan then checkReady(toolkit, base) end
        requireEdit(toolkit.settings.placeablesConfigFilename == file and matches(file, base.xml), MPTLocalization.message("groupStale"))
    end
    unchanged()
    if candidate == base.xml then return true, {unchanged = true} end
    return withStage(candidate, function(stage)
        local tx = MPTXmlTransaction
        local function verify(path)
            local after = inspect(path)
            requireEdit(after.xml == candidate and matches(path, candidate),
                plan and plan.edited and MPTLocalization.message("commentLoss") or MPTLocalization.message("groupMismatch"))
            if plan then
                checkOrder(base, plan, after)
            else
                requireEdit(after.state.snapshot == base.state.snapshot, MPTLocalization.message("groupMismatch"))
            end
            checkCache(toolkit, base.state, after.groups, plan and plan.indices)
            return true, {groups = after.groups, nodes = after.nodes, xml = after.xml}
        end
        verify(stage)
        return tx.execute(toolkit, {
            layoutEdit = plan and "order" or "groups",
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

local function publish(toolkit, verified)
    toolkit.placeableGroups, toolkit.placeableNodes, toolkit.groupWarning = verified.groups, verified.nodes, nil
    toolkit.placeableLayoutXml = verified.xml
end

local function beginOrder(toolkit, file, base)
    checkReady(toolkit, base)
    local function validate(plan)
        local layout = scan(plan.xml, #base.state.entries)
        checkOrder(base, plan, layout)
        checkCache(toolkit, base.state, layout.groups, plan.indices)
    end
    local function persist(plan)
        local saved, result = commit(toolkit, file, base, plan.xml, plan)
        if not saved or result.unchanged then return saved, result end
        result.indices, result.keys = plan.indices, plan.keys
        if not plan.reordered then
            publish(toolkit, result.verificationResult)
            return true, result
        end
        -- The file has been verified and committed. A rebuild failure must
        -- not be reported as a failed write or allow another stale write.
        toolkit.orderReloadRequired = true
        local called, loaded = pcall(toolkit.reloadFromUI, toolkit, {
            skipUnsavedCheck = true, orderKeys = plan.keys, expectedXml = plan.xml
        })
        if not called or not loaded then
            toolkit.orderReloadRequired = true
            result.reloadError = MPTLocalization.message("orderReload")
            if not called then printError("[MPT] Order reload failed: " .. tostring(loaded)) end
        end
        return true, result
    end
    return MPTPlaceableOrder.new(base, validate, persist)
end

-- Both modes bind their private draft to the same source path and bytes.
function MPTPlaceableGroups.beginEdit(toolkit, mode)
    local ok, result = pcall(function()
        local file = toolkit.settings.placeablesConfigFilename
        requireEdit(not toolkit.orderReloadRequired, MPTLocalization.message("groupStale"))
        local base = inspect(file)
        requireEdit(matches(file, base.xml), MPTLocalization.message("groupReadOnly"))
        checkCache(toolkit, base.state, base.groups)
        if mode == "order" then return beginOrder(toolkit, file, base) end
        requireEdit(mode == nil, MPTLocalization.message("groupBadEdit"))
        local markers = {}
        for i, marker in ipairs(base.markers) do
            markers[i] = {before = marker.before, name = marker.name}
        end
        local function preview(_, edits)
            local ok, result = pcall(function()
                local candidate = patch(base, edits)
                local parsed, layout = pcall(scan, candidate, #base.state.entries)
                requireEdit(parsed, MPTLocalization.message("invalidGroups"))
                checkCache(toolkit, base.state, layout.groups)
                return layout.groups or {}
            end)
            if not ok then return nil, result end
            return result
        end
        local function save(_, edits)
            local called, saved, detail = pcall(function()
                return commit(toolkit, file, base, patch(base, edits))
            end)
            if not called then return false, saved end
            if saved and not detail.unchanged then
                publish(toolkit, detail.verificationResult)
            end
            return saved, detail
        end
        return {markers = markers, count = #base.state.entries, groups = base.groups or {},
            preview = preview, save = save}
    end)
    if not ok then return nil, result end
    return result
end
