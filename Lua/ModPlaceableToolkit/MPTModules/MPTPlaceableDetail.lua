-- The controller owns drafts. Never attach mutable edits to cache entries.
MPTPlaceableDetail = {}
local Detail = MPTPlaceableDetail
local Metadata = MPTPlaceableMetadata
Detail.booleanOptions = {"unset", "false", "true"}

local function decode(definition, input)
    if definition.optionalUserAttribute then
        if input == "unset" then return true, nil end
        if input == "false" then return true, false end
        if input == "true" then return true, true end
        return false, "Select unset, false or true"
    end
    if type(input) ~= "string" or input:find("[%z\1-\31]") then
        return false, "Enter a single line of text"
    end
    if input:match("^%s*$") then return true, nil end
    if definition.valueType == "integer" then
        if not input:match("^%s*[+-]?%d+%s*$") then
            return false, "Enter an integer"
        end
        local value = tonumber(input)
        if value == nil or value < -2147483648 or value > 2147483647 then
            return false, "Integer is outside the 32-bit range"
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

function Detail.open(metadata, entry)
    local draft = {entry = entry, controls = {}, edits = {}}
    local values = metadata.readEntryValues(entry)
    local presence = entry.xmlMetadata or entry
    for _, definition in ipairs(metadata.DEFINITIONS) do
        local field = definition.field
        draft.controls[field] = readChoice(definition, values, presence)
    end
    return draft
end

function Detail.set(draft, field, input)
    if draft.controls[field] == nil then return false end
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

function Detail.imageReference(selected, roots, exists)
    if selected == nil or selected == "" then return nil, nil end
    local path = absolutePickerPath(selected)
    local extension = path and path:match("%.([%a]+)$")
    if extension == nil or (extension:lower() ~= "dds" and extension:lower() ~= "png") then
        return nil, "Select an existing DDS or PNG file"
    end
    if not exists(path) then return nil, "Image file does not exist" end
    for _, root in ipairs(roots) do
        local directory = absolutePickerPath(root.directory)
        if directory ~= nil then
            directory = directory:gsub("/+$", "") .. "/"
            if path:sub(1, #directory):lower() == directory:lower() then
                local relative = path:sub(#directory + 1)
                if relative ~= "" then
                    return root.prefix .. relative, nil
                end
            end
        end
    end
    return nil, "Choose an image inside an approved asset root"
end

local function sameTarget(t, entry, node, draft)
    if not draft then return true end
    if t.settings.placeablesConfigFilename ~= draft.path or node ~= draft.node then return false end
    for _, key in ipairs({"uniqueId", "filename", "modName", "isPreplaced", "position", "rotation"}) do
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

function Detail.target(t, entry, draft)
    if not entry or string.isNilOrWhitespace(entry.uniqueId) then return nil, "Select a root with a unique ID" end
    local status = entry.status or {}
    if status.duplicateUniqueId or status.duplicateUniqueIdIdentity or entry.ambiguousDetailNode
        or t.placeablesByUniqueId[entry.uniqueId] ~= entry then return nil, "Ambiguous placeable" end
    if entry.isFence or entry.isRiceField then return nil, "Read only: fence or rice field" end
    local node = t.previewNodesByRuntimeKey[entry.runtimeKey]
    if not node or node == 0 or not entityExists(node) or status.missingXml or status.missingMod
        or status.previewLoaded == false then return nil, "Placeable is not loaded" end
    if entry.isPreplaced then
        if entry.sceneNode ~= node or getUserAttribute(node, "onCreate") ~= "Placeable.onCreate"
            or getUserAttribute(node, "uniqueId") ~= entry.uniqueId then return nil, "Preplaced identity mismatch" end
    elseif MPTPreviewManager.getPreviewAttribute(node, "uniqueId") ~= entry.uniqueId
        or MPTPreviewManager.getPreviewAttribute(node, "runtimeKey") ~= entry.runtimeKey
        or not M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) then
        return nil, "Preview identity mismatch"
    end
    if not sameTarget(t, entry, node, draft) then return nil, "Draft conflict: target or XML changed" end
    return node
end

function Detail.begin(t, entry, node)
    local draft = Detail.open(Metadata, entry)
    draft.path, draft.node = t.settings.placeablesConfigFilename, node
    draft.identity, draft.baseline, draft.scene = {}, {}, {}
    for _, key in ipairs({"uniqueId", "filename", "modName", "isPreplaced", "position", "rotation"}) do
        draft.identity[key] = entry[key]
    end
    for k, v in pairs(entry.xmlMetadata) do draft.baseline[k] = v end
    for _, def in ipairs(Metadata.DEFINITIONS) do
        local name = def.userAttribute
        if entry.isPreplaced then name = def.officialUserAttribute end
        if name then draft.scene[def.field] = getUserAttribute(node, name) end
    end
    return draft
end

-- An item with a nil value explicitly removes the field. No item means preserve.
function Detail.fields(entry, draft, scene, detailOnly)
    local fields = {}
    for _, def in ipairs(Metadata.DEFINITIONS) do
        local key = def.field
        local edit = draft and draft.edits[key]
        local current = scene[key]
        local sceneChanged = Metadata.fieldDiffersFromEntry(entry, key, current)
        local original = entry.xmlMetadata[key]
        if not def.optionalUserAttribute and (current == nil or current == def.defaultValue)
            and (original == nil or original == def.defaultValue) then sceneChanged = false end
        local value = current
        if edit then
            local ok
            ok, value = decode(def, edit.value)
            if not ok then return nil, key .. ": " .. value end
            if key == "customImageFilename" and value ~= nil then return nil, "Image reference pending FS25 validation" end
            local before = draft.scene and draft.scene[key]
            local changedSinceOpen = draft.scene and before ~= current
                and not (before == nil and current == def.defaultValue)
                and not (before == nil and def.optionalUserAttribute and current == original)
            if (sceneChanged or changedSinceOpen) and current ~= value and not (current == def.defaultValue and value == nil and not def.optionalUserAttribute) then
                return nil, "Conflicting Scenegraph change: " .. key
            end
        end
        if (edit or (not detailOnly and sceneChanged)) and Metadata.fieldDiffersFromEntry(entry, key, value) then
            fields[#fields + 1] = {field = key, value = value, definition = def, fromForm = edit ~= nil}
        end
    end
    return fields
end
