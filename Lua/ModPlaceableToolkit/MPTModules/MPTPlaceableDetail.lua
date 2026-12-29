-- The controller owns drafts. Never attach mutable edits to cache entries.
MPTPlaceableDetail = {}
local Metadata = MPTPlaceableMetadata
MPTPlaceableDetail.booleanOptions = {"unset", "false", "true"}

local function decode(definition, input)
    if definition.optionalUserAttribute then
        if input == "unset" then return true, nil end
        if input == "false" then return true, false end
        if input == "true" then return true, true end
        return false, MPTLocalization.message("invalidChoice")
    end
    if type(input) ~= "string" or input:find("[%z\1-\31]") then
        return false, MPTLocalization.message("singleLine")
    end
    if input:match("^%s*$") then return true, nil end
    if definition.valueType == "integer" then
        if not input:match("^%s*[+-]?%d+%s*$") then
            return false, MPTLocalization.message("integer")
        end
        local value = tonumber(input)
        if value == nil or value < -2147483648 or value > 2147483647 then
            return false, MPTLocalization.message("integerRange")
        end
        if value == definition.defaultValue then return true, nil end
        return true, value
    end
    return true, input
end

local function readChoice(definition, values, presence)
    local value = values[definition.field]
    if definition.optionalUserAttribute then
        if value == nil then
            return presence[definition.presenceField] and "false" or "unset"
        end
        return tostring(value)
    end
    return value == nil and "" or tostring(value)
end

function MPTPlaceableDetail.open(metadata, entry)
    local draft = {entry = entry, controls = {}, edits = {}}
    local values = metadata.readEntryValues(entry)
    local presence = entry.xmlMetadata or entry
    for _, definition in ipairs(metadata.DEFINITIONS) do
        local field = definition.field
        draft.controls[field] = readChoice(definition, values, presence)
    end
    return draft
end

function MPTPlaceableDetail.set(draft, field, input)
    if draft.controls[field] == nil or not Metadata.canEdit(draft.entry, field) then return false end
    draft.edits[field] = {value = input}
    return true
end

local function absolutePickerPath(path)
    if type(path) ~= "string" then return nil end
    path = path:gsub("\\", "/")
    if path:find("[%z\1-\31]") or path:sub(1, 4) == "//?/" or path:sub(1, 4) == "//./" then return nil end
    if not (path:match("^%a:/") or path:match("^//[^/]+/[^/]+/") or path:match("^/[^/]")) then
        return nil
    end
    local prefix = path:sub(1, 2) == "//" and "/" or ""
    path = prefix .. path:gsub("/+", "/")
    for segment in path:gmatch("[^/]+") do
        if segment == "." or segment == ".." then return nil end
    end
    return path
end

function MPTPlaceableDetail.imageReference(selected, roots, exists)
    if selected == nil or selected == "" then return nil, nil end
    local path = absolutePickerPath(selected)
    local extension = path and path:match("%.([%a]+)$")
    if extension == nil or (extension:lower() ~= "dds" and extension:lower() ~= "png") then
        return nil, MPTLocalization.message("imageType")
    end
    if not exists(path) then return nil, MPTLocalization.message("imageMissing") end
    for _, root in ipairs(roots) do
        local directory = absolutePickerPath(root.directory)
        if directory ~= nil then
            directory = directory:gsub("/+$", "") .. "/"
            if path:sub(1, #directory):lower() == directory:lower() then
                local relative = path:sub(#directory + 1)
                if relative ~= "" and not relative:find("[:%$]") then
                    return root.prefix .. relative, nil
                end
            end
        end
    end
    return nil, MPTLocalization.message("imageLocation")
end

function MPTPlaceableDetail.imageRoots(t, entry)
    local map = absolutePickerPath(MPTPlaceableCreator.getMapModRoot(t))
    if not map or not fileExists(M79Utils.joinPath(map, "modDesc.xml")) then return {} end
    local roots = {{directory = map, prefix = "$mapdir$/"}}
    local name = entry.effectiveModName or entry.modName
    local token = M79Utils.parseModDirFilename(entry.filename or "")
    if entry.sourceType ~= "mod" or not name or not name:match("^[%a_][%w_]*$")
        or (token and token ~= "" and token ~= name) then return roots end
    local xml = XMLFile.load("mptDetailDependencies", M79Utils.joinPath(map, "modDesc.xml"))
    if not xml then return roots end
    local matches = 0
    for _, key in xml:iterator("modDesc.dependencies.dependency") do
        if xml:getString(key) == name then matches = matches + 1 end
    end
    xml:delete()
    if matches ~= 1 then return roots end
    local folder = absolutePickerPath(MPTPathResolver.resolveModRoot(name, t.settings))
    if not folder or not fileExists(M79Utils.joinPath(folder, "modDesc.xml")) then return roots end
    local source = MPTPathResolver.resolveFile(entry.filename, {
        modName = name, modExtractFolder = t.settings.modExtractFolder
    })
    local prefix = M79Utils.ensureTrailingSlash(folder)
    if not source or M79Utils.normalizeSlashes(source):sub(1, #prefix):lower() ~= prefix:lower() then return roots end
    roots[#roots + 1] = {directory = folder, prefix = "$moddir$" .. name .. "/"}
    return roots
end

function MPTPlaceableDetail.imageStart(t, path, map)
    local resolved
    if not string.isNilOrWhitespace(path) then
        if path:sub(1, 1) == "$" or M79Utils.isAbsolutePath(path) then
            resolved = MPTPathResolver.resolveFile(path, t.settings)
        else
            local a = M79Utils.joinPath(map, path)
            local b = M79Utils.joinPath(M79Utils.dirname(t.settings.placeablesConfigFilename), path)
            if fileExists(a) then
                if a:lower() == b:lower() or not fileExists(b) then resolved = a end
            elseif fileExists(b) then resolved = b end
        end
    end
    if resolved and fileExists(resolved) then return M79Utils.dirname(resolved) end
    if t.lastImageFolder and folderExists(t.lastImageFolder) then return t.lastImageFolder end
    return map
end

local identityFields = {"uniqueId", "filename", "modName", "isPreplaced", "position", "rotation", "isFence", "isRiceField"}

local function sameTarget(t, entry, node, draft)
    if not draft then return true end
    if t.settings.placeablesConfigFilename ~= draft.path or node ~= draft.node then return false end
    for _, key in ipairs(identityFields) do
        if draft.identity[key] ~= entry[key] then return false end
    end
    for key, value in pairs(entry.xmlMetadata) do
        if draft.baseline[key] ~= value then return false end
    end
    for key, value in pairs(draft.baseline) do
        if entry.xmlMetadata[key] ~= value then return false end
    end
    return true
end

function MPTPlaceableDetail.target(t, entry, draft)
    if not entry or string.isNilOrWhitespace(entry.uniqueId) then return nil, MPTLocalization.message("rootId") end
    local status = entry.status or {}
    if status.duplicateUniqueId or status.duplicateUniqueIdIdentity or entry.ambiguousDetailNode
        or t.placeablesByUniqueId[entry.uniqueId] ~= entry then return nil, MPTLocalization.message("ambiguous") end
    if draft and (entry.isFence or entry.isRiceField) and draft.runtimeKey ~= entry.runtimeKey then
        return nil, MPTLocalization.message("renumbered")
    end
    local node = t.previewNodesByRuntimeKey[entry.runtimeKey]
    if not node or node == 0 or not entityExists(node) or status.missingXml or status.missingMod
        or status.previewLoaded == false then return nil, MPTLocalization.message("notLoaded") end
    if entry.isPreplaced then
        if entry.sceneNode ~= node or getUserAttribute(node, "onCreate") ~= "Placeable.onCreate"
            or getUserAttribute(node, "uniqueId") ~= entry.uniqueId then return nil, MPTLocalization.message("preplacedMismatch") end
    elseif not MPTPreviewManager.matchesEntry(node, entry, false)
        or MPTPreviewManager.getPreviewAttribute(node, "uniqueId") ~= entry.uniqueId
        or MPTPreviewManager.getPreviewAttribute(node, "runtimeKey") ~= entry.runtimeKey
        or not M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) then
        return nil, MPTLocalization.message("previewMismatch")
    end
    if not sameTarget(t, entry, node, draft) then return nil, MPTLocalization.message("conflict") end
    return node
end

function MPTPlaceableDetail.begin(t, entry, node)
    local draft = MPTPlaceableDetail.open(Metadata, entry)
    draft.path, draft.node = t.settings.placeablesConfigFilename, node
    draft.identity, draft.baseline, draft.scene = {}, {}, {}
    draft.runtimeKey = entry.runtimeKey
    for _, key in ipairs(identityFields) do
        draft.identity[key] = entry[key]
    end
    for k, v in pairs(entry.xmlMetadata) do draft.baseline[k] = v end
    for _, def in ipairs(Metadata.DEFINITIONS) do
        local name = Metadata.getScenegraphUserAttributeName(def.field, entry.isPreplaced)
        if name then draft.scene[def.field] = getUserAttribute(node, name) end
    end
    return draft
end

-- An item with a nil value explicitly removes the field. No item means preserve.
function MPTPlaceableDetail.fields(entry, draft, scene, detailOnly)
    local fields = {}
    for _, def in ipairs(Metadata.DEFINITIONS) do
        local key = def.field
        local edit = draft and draft.edits[key]
        local allowed = Metadata.canEdit(entry, key)
        if edit and not allowed then return nil, MPTLocalization.message("readOnly", "field", key) end
        local current = scene[key]
        local sceneChanged = Metadata.fieldDiffersFromEntry(entry, key, current)
        local original = (entry.xmlMetadata or entry)[key]
        if not def.optionalUserAttribute and (current == nil or current == def.defaultValue)
            and (original == nil or original == def.defaultValue) then sceneChanged = false end
        local value = current
        if edit then
            local ok
            ok, value = decode(def, edit.value)
            if not ok then return nil, key .. ": " .. value end
            if key == "customImageFilename" and value ~= nil and not draft.imageFile then
                return nil, MPTLocalization.message("imageBrowse")
            end
            local before = draft.scene and draft.scene[key]
            local changedSinceOpen = draft.scene and (not entry.isPreplaced or def.officialUserAttribute) and before ~= current
                and not (before == nil and current == def.defaultValue)
                and not (before == nil and def.optionalUserAttribute and current == original)
            if (sceneChanged or changedSinceOpen) and current ~= value and not (current == def.defaultValue and value == nil and not def.optionalUserAttribute) then
                return nil, MPTLocalization.message("nodeConflict", "field", key)
            end
        end
        if allowed and (edit or (not detailOnly and sceneChanged)) and Metadata.fieldDiffersFromEntry(entry, key, value) then
            fields[#fields + 1] = {field = key, value = value, definition = def, fromForm = edit ~= nil}
        end
    end
    return fields
end

local function readScene(entry, node)
    if entry.isPreplaced then return Metadata.readPreplacedUserAttributes(node, entry) end
    return Metadata.readUserAttributes(node, entry.sourceType, entry)
end

function MPTPlaceableDetail.sceneChanged(entry, node)
    if not entry.isPreplaced and not entry.isFence and not entry.isRiceField and not (entry.xmlMetadata or entry).customImageElementExists then
        return MPTPlaceableMetadata.differsFromEntry(entry, node)
    end
    local scene = readScene(entry, node)
    return scene ~= nil and #MPTPlaceableDetail.fields(entry, nil, scene) > 0
end

function MPTPlaceableDetail.includeDrafts(t, changes, filter)
    local seen = {}
    for _, item in ipairs(changes.metadata) do seen[item.entry] = true end
    for id, draft in pairs(t.detailDrafts or {}) do
        local entry = t.placeablesByUniqueId[id]
        if not filter or (entry and entry.runtimeKey == filter) then
            if not entry then changes.detailError = MPTLocalization.message("draftTarget", "id", id) end
            if not entry or not seen[entry] then
                table.insert(changes.metadata, {entry = entry or draft.entry, node = draft.node})
            end
        end
    end
end

function MPTPlaceableDetail.prepare(t, change, detailOnly)
    local entry = change.entry
    local draft = t.detailDrafts and t.detailDrafts[entry.uniqueId]
    local function validate()
        local node, err = MPTPlaceableDetail.target(t, entry, draft)
        if not node or node ~= change.node then return false, err or MPTLocalization.message("replaced") end
        if draft and t.detailDrafts[entry.uniqueId] ~= draft then return false, MPTLocalization.message("draftChanged") end
        for _, patch in ipairs(change.metadataFields or {}) do
            if not Metadata.canEdit(entry, patch.field) then return false, MPTLocalization.message("readOnly", "field", patch.field) end
            if patch.attribute and getUserAttribute(node, patch.attribute) ~= patch.before then
                return false, MPTLocalization.message("nodeBefore", "field", patch.field)
            end
        end
        local image = draft and draft.edits.customImageFilename
        if image and image.value ~= "" then
            local roots = MPTPlaceableDetail.imageRoots(t, entry)
            local ref, err = MPTPlaceableDetail.imageReference(draft.imageFile, roots, fileExists)
            if not ref or ref ~= image.value then return false, err or MPTLocalization.message("imageChanged") end
        end
        return true
    end
    local valid, reason = validate()
    if not valid then return false, reason end
    local fields, err = MPTPlaceableDetail.fields(entry, draft, readScene(entry, change.node), detailOnly)
    if not fields then return false, err end
    for _, patch in ipairs(fields) do
        local name = Metadata.getScenegraphUserAttributeName(patch.definition.field, entry.isPreplaced)
        patch.attribute = name
        if name then patch.before = getUserAttribute(change.node, name) end
    end
    change.validateTarget, change.metadataFields = validate, fields
    change.existingOnly, change.requireUniqueId = true, true
    change.syncMetadata, change.metadataOnly = true, not change.transformChanged
    change.attrs, change.draft = change.attrs or {}, draft
    return true
end

local function project(t, change)
    local entry = assert(t.placeablesByUniqueId[change.entry.uniqueId], MPTLocalization.message("missingCommit"))
    local node, reason = MPTPlaceableDetail.target(t, entry)
    assert(node and node == change.node and entry.filename == change.entry.filename
        and entry.isPreplaced == change.entry.isPreplaced and entry.modName == change.entry.modName,
        reason or MPTLocalization.message("nodeAfter"))
    for _, patch in ipairs(change.metadataFields) do
        local def, value = patch.definition, patch.value
        local name = patch.attribute
        if name and patch.fromForm then
            if value == nil and not def.optionalUserAttribute then value = def.defaultValue end
            local current = getUserAttribute(node, name)
            if current ~= value then
                assert(current == patch.before, MPTLocalization.message("sceneAfter", "field", patch.field))
                if value == nil then removeUserAttribute(node, name)
                else setUserAttribute(node, name, def.userAttributeType, value) end
                assert(getUserAttribute(node, name) == value, MPTLocalization.message("updateFailed", "field", name))
                if entry.isPreplaced then t.detailMapChanged = true end
            end
        end
        entry.xmlMetadata[def.field], entry[def.field] = patch.value, patch.value
        local presence = def.presenceField or def.emptyElementPresentField
        if presence then
            entry.xmlMetadata[presence], entry[presence] = patch.value ~= nil, patch.value ~= nil
        end
    end
    if t.ui and t.ui.refreshEntry and not t.detailClosing then t.ui:refreshEntry(entry, false) end
end

-- Only this reconciliation may be retried once the XML transaction has succeeded.
function MPTPlaceableDetail.finish(t, changes)
    t.detailPending = changes
    for _, change in ipairs(changes) do
        if change.metadataFields then
            local ok, err = pcall(project, t, change)
            if not ok then return false, MPTLocalization.message("syncPending", "reason", err) end
            if change.draft then t.detailDrafts[change.entry.uniqueId] = nil end
        end
    end
    t.detailPending = nil
    if t.ui and t.ui.refreshDetails and not t.detailClosing then t.ui:refreshDetails() end
    return true
end

function MPTPlaceableDetail.save(t, entry)
    if t.detailPending then return MPTPlaceableDetail.finish(t, t.detailPending) end
    local draft = t.detailDrafts[entry.uniqueId]
    if not draft then return true end
    local change = {entry = entry, node = draft.node}
    local ready, reason = MPTPlaceableDetail.prepare(t, change, true)
    if not ready then return false, reason end
    if #change.metadataFields == 0 then
        for _, def in ipairs(Metadata.DEFINITIONS) do
            if draft.edits[def.field] and Metadata.nodeDiffers(entry, def, draft.node) then
                return false, MPTLocalization.message("checkAttribute", "field", def.field)
            end
        end
        t.detailDrafts[entry.uniqueId] = nil
        return true
    end
    local saved, result = MPTXmlTransaction.saveChanges(t, draft.path, {change}, {},
        {normalizeTransforms = false, skipUnchangedWrite = true})
    if not saved then return false, result end
    return MPTPlaceableDetail.finish(t, {change})
end

-- Selection can change while a GE dialog is open. Recheck before resuming.
function MPTPlaceableDetail.guard(t, question, entry, resume, cancel)
    local drafts = t.detailDrafts or {}
    if t.detailPending then
        t:setUIError(MPTLocalization.text("retrySync"))
        if cancel then cancel() end
        return true
    end
    if not next(drafts) or (entry and not drafts[entry.uniqueId]) then return false end
    local path, revision = t.settings.placeablesConfigFilename, t.detailRevision
    local function stop(message)
        if cancel then cancel() end
        if message then t:setUIError(message) end
    end
    MPTDialog.showSaveDiscardCancel(MPTLocalization.text("draftTitle"), question,
        function(choice)
            if choice ~= "save" and choice ~= "discard" then return stop() end
            if path ~= t.settings.placeablesConfigFilename or revision ~= t.detailRevision or drafts ~= t.detailDrafts
                or (entry and (t.placeablesByUniqueId[entry.uniqueId] ~= entry or t.selectedPlaceableRuntimeKey ~= entry.runtimeKey)) then
                return stop(MPTLocalization.text("stale"))
            end
            if choice == "save" then
                local ok, reason
                if entry then ok, reason = MPTPlaceableDetail.save(t, entry)
                else ok, reason = t:saveUnsavedPreviewChanges(t:collectUnsavedPreviewChanges(), {suppressUIRefresh = true}) end
                if not ok then return stop(tostring(reason)) end
            elseif entry then drafts[entry.uniqueId] = nil
            else t.detailDrafts = {} end
            if t.ui and t.ui.refreshDetails and not t.detailClosing then t.ui:refreshDetails() end
            resume()
        end, entry and MPTLocalization.text("saveMetadata") or MPTLocalization.text("saveAll"), entry and MPTLocalization.text("discardOne") or MPTLocalization.text("discardAll"))
    return true
end
