-- Standalone design prototype. No editor globals are required at load time.
local Detail = {}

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

function Detail.chooseImage(draft, selected, roots, exists)
    local reference, message = Detail.imageReference(selected, roots, exists)
    if reference == nil then return message == nil, message end
    return Detail.set(draft, "customImageFilename", reference), nil
end

function Detail.plan(metadata, draft, target, validateImageReference)
    local entry = draft.entry
    if target.entry ~= entry or target.editable ~= true then
        return nil, target.reason or "Placeable identity or baseline changed"
    end
    local changes = {}
    for _, definition in ipairs(metadata.DEFINITIONS) do
        local field = definition.field
        local edit = draft.edits[field]
        if edit ~= nil then
            local valid, value = decode(definition, edit.value)
            if not valid then return nil, value, field end
            if metadata.fieldDiffersFromEntry(entry, field, value) then
                if field == "customImageFilename" and value ~= nil then
                    local imageOk, imageError = validateImageReference(value)
                    if not imageOk then return nil, imageError, field end
                end
                changes[#changes + 1] = {
                    entry = entry,
                    node = target.node,
                    attrs = {[field] = value},
                    existingOnly = true,
                    requireUniqueId = true,
                    syncMetadata = true,
                    metadataOnly = true,
                    metadataField = field
                }
            end
        end
    end
    return changes
end

function Detail.save(metadata, transaction, toolkit, draft, target, validateImageReference)
    local changes, message, field = Detail.plan(metadata, draft, target, validateImageReference)
    if changes == nil then return false, message, field end
    if #changes == 0 then return true, {changed = false} end
    local saved, result = transaction.saveChanges(
        toolkit, toolkit.settings.placeablesConfigFilename, changes, {},
        {normalizeTransforms = false, skipUnchangedWrite = true}
    )
    if not saved then return false, result end
    -- The editor adapter projects these fields and reloads the cache only after success.
    return true, {changed = true, fields = changes, transaction = result}
end

return Detail
