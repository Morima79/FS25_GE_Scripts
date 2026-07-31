MPTPlaceableMetadata = {}

MPTPlaceableMetadata.DEFINITIONS = {
    {
        field = "boughtWithFarmlandOverwrite",
        userAttribute = "mpt01_boughtWithFarmlandOverwrite",
        userAttributeType = UserAttributeType.BOOLEAN,
        xmlPath = "#boughtWithFarmlandOverwrite",
        valueType = "boolean",
        defaultForMod = true,
        defaultValue = false
    },
    {
        field = "canBeDeletedOverwrite",
        userAttribute = "mpt01_canBeDeletedOverwrite",
        userAttributeType = UserAttributeType.BOOLEAN,
        xmlPath = "#canBeDeletedOverwrite",
        valueType = "boolean",
        defaultValue = false
    },
    {
        field = "farmId",
        userAttribute = "mpt01_farmId",
        userAttributeType = UserAttributeType.INTEGER,
        xmlPath = "#farmId",
        valueType = "integer",
        defaultValue = -1
    },
    {
        field = "displayName",
        userAttribute = "mpt01_displayName",
        userAttributeType = UserAttributeType.STRING,
        xmlPath = "#name",
        valueType = "string",
        defaultValue = ""
    },
    {
        field = "nameL10nKey",
        userAttribute = "mpt01_nameL10nKey",
        userAttributeType = UserAttributeType.STRING,
        xmlPath = "#nameL10nKey",
        valueType = "string",
        defaultValue = ""
    },
    {
        field = "customImageFilename",
        userAttribute = "mpt01_customImageFilename",
        userAttributeType = UserAttributeType.STRING,
        xmlPath = ".customImage#filename",
        valueType = "string",
        defaultValue = ""
    }
}

function MPTPlaceableMetadata.getUserAttributeName(field)
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if definition.field == field then
            return definition.userAttribute
        end
    end
    return nil
end

local function getDefaultValue(definition, sourceType)
    if sourceType == "mod" and definition.defaultForMod ~= nil then
        return definition.defaultForMod
    end
    return definition.defaultValue
end

local function normalizeUserValue(definition, value, sourceType)
    if value == nil then
        value = getDefaultValue(definition, sourceType)
    end
    if definition.valueType == "boolean" then
        return M79Utils.toBool(value)
    elseif definition.valueType == "integer" then
        return tonumber(value) or getDefaultValue(definition, sourceType)
    end
    return tostring(value or "")
end

local function canonicalXmlValue(definition, value)
    if definition.valueType == "boolean" then
        return M79Utils.toBool(value) and true or nil
    elseif definition.valueType == "integer" then
        local number = tonumber(value)
        return number ~= nil and number ~= -1 and number or nil
    end
    if value == nil or string.isNilOrWhitespace(tostring(value)) then
        return nil
    end
    return tostring(value)
end

local function getEntryRawValue(entry, definition)
    if entry == nil then
        return nil
    end
    if entry.xmlMetadata ~= nil then
        return entry.xmlMetadata[definition.field]
    end
    return entry[definition.field]
end

local function readXmlValue(xmlFile, key, definition)
    local path = key .. definition.xmlPath
    if definition.valueType == "boolean" then
        return xmlFile:getBool(path)
    elseif definition.valueType == "integer" then
        return xmlFile:getInt(path)
    end
    return xmlFile:getString(path)
end

local function writeXmlValue(xmlFile, key, definition, value)
    local path = key .. definition.xmlPath
    local canonical = canonicalXmlValue(definition, value)
    if canonical == nil then
        if xmlFile:hasProperty(path) then
            xmlFile:removeProperty(path)
        end
    elseif definition.valueType == "boolean" then
        xmlFile:setBool(path, canonical)
    elseif definition.valueType == "integer" then
        xmlFile:setInt(path, canonical)
    else
        xmlFile:setString(path, canonical)
    end
end

local function xmlValueDiffers(definition, currentRawValue, requestedValue)
    local requested = canonicalXmlValue(definition, requestedValue)
    if requested == nil then
        return currentRawValue ~= nil
    end
    return canonicalXmlValue(definition, currentRawValue) ~= requested
end

function MPTPlaceableMetadata.applyUserAttributes(node, entry)
    if node == nil or node == 0 or not entityExists(node) or entry == nil then
        return false
    end
    local sourceType = entry.sourceType or "mod"
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local value = normalizeUserValue(definition, getEntryRawValue(entry, definition), sourceType)
        setUserAttribute(node, definition.userAttribute, definition.userAttributeType, value)
    end
    return true
end

function MPTPlaceableMetadata.readUserAttributes(node, sourceType)
    if node == nil or node == 0 or not entityExists(node) then
        return nil
    end
    local values = {}
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local value = getUserAttribute(node, definition.userAttribute)
        values[definition.field] = normalizeUserValue(
            definition,
            value,
            sourceType
        )
    end
    return values
end

function MPTPlaceableMetadata.differsFromEntry(entry, node)
    local values = MPTPlaceableMetadata.readUserAttributes(node, entry ~= nil and entry.sourceType or nil)
    if values == nil then
        return false
    end
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if xmlValueDiffers(
            definition,
            getEntryRawValue(entry, definition),
            values[definition.field]
        ) then
            return true
        end
    end
    return false
end

function MPTPlaceableMetadata.writeXml(xmlFile, key, values)
    local changed = false
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local current = readXmlValue(xmlFile, key, definition)
        local requested = nil
        if values ~= nil then
            requested = values[definition.field]
        end
        if xmlValueDiffers(definition, current, requested) then
            writeXmlValue(xmlFile, key, definition, requested)
            changed = true
        end
    end
    return changed
end

function MPTPlaceableMetadata.matchesXmlEntry(xmlFile, key, entry)
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if xmlValueDiffers(definition, readXmlValue(xmlFile, key, definition), getEntryRawValue(entry, definition)) then
            return false, definition.field
        end
    end
    return true, nil
end

function MPTPlaceableMetadata.matchesXmlValues(xmlFile, key, values)
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if xmlValueDiffers(definition, readXmlValue(xmlFile, key, definition), values ~= nil and values[definition.field] or nil) then
            return false, definition.field
        end
    end
    return true, nil
end
