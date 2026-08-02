MPTPlaceableMetadata = {}

MPTPlaceableMetadata.DEFINITIONS = {
    {
        field = "boughtWithFarmlandOverwrite",
        userAttribute = "mpt01_boughtWithFarmlandOverwrite",
        officialUserAttribute = "boughtWithFarmlandOverwrite",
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
        officialUserAttribute = "customImageFilename",
        userAttributeType = UserAttributeType.STRING,
        xmlPath = ".customImage#filename",
        emptyElementPath = ".customImage",
        emptyElementPresentField = "customImageElementExists",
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

local function getEntryField(entry, field)
    if entry == nil or field == nil then
        return nil
    end
    if entry.xmlMetadata ~= nil and entry.xmlMetadata[field] ~= nil then
        return entry.xmlMetadata[field]
    end
    return entry[field]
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
        if definition.emptyElementPath ~= nil then
            local elementPath = key .. definition.emptyElementPath
            if xmlFile:hasProperty(elementPath) then
                xmlFile:removeProperty(elementPath)
            end
        elseif xmlFile:hasProperty(path) then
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

local function xmlValueNeedsWrite(xmlFile, key, definition, requestedValue)
    if xmlValueDiffers(definition, readXmlValue(xmlFile, key, definition), requestedValue) then
        return true
    end
    return canonicalXmlValue(definition, requestedValue) == nil
        and definition.emptyElementPath ~= nil
        and xmlFile:hasProperty(key .. definition.emptyElementPath)
end

local function entryValueDiffers(entry, definition, requestedValue)
    if xmlValueDiffers(definition, getEntryRawValue(entry, definition), requestedValue) then
        return true
    end
    return canonicalXmlValue(definition, requestedValue) == nil
        and definition.emptyElementPresentField ~= nil
        and getEntryField(entry, definition.emptyElementPresentField) == true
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

function MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(node, entry)
    if node == nil or node == 0 or not entityExists(node) or entry == nil or not entry.isPreplaced then
        return 0
    end

    local aiSplinesValue = ""
    local aiSplinesNode = getChild(node, "aiSplines")
    if aiSplinesNode ~= nil and aiSplinesNode ~= 0 and entityExists(aiSplinesNode) then
        aiSplinesValue = I3DUtil.getNodePathIndices(aiSplinesNode, node, false) or ""
    end

    local definitions = {
        {name = "onCreate", attributeType = UserAttributeType.CALLBACK, value = "Placeable.onCreate"},
        {name = "xmlFilename", attributeType = UserAttributeType.STRING, value = entry.filename or ""},
        {name = "uniqueId", attributeType = UserAttributeType.STRING, value = entry.uniqueId or ""},
        {
            name = "boughtWithFarmlandOverwrite",
            attributeType = UserAttributeType.BOOLEAN,
            value = M79Utils.toBool(entry.boughtWithFarmlandOverwrite)
        },
        {name = "customImageFilename", attributeType = UserAttributeType.STRING, value = entry.customImageFilename or ""},
        {
            name = "aiSplines",
            attributeType = UserAttributeType.STRING,
            value = aiSplinesValue
        }
    }

    local added = 0
    for _, definition in ipairs(definitions) do
        if getUserAttribute(node, definition.name) == nil then
            setUserAttribute(node, definition.name, definition.attributeType, definition.value)
            added = added + 1
        end
    end
    return added
end

function MPTPlaceableMetadata.readPreplacedUserAttributes(node, entry)
    if node == nil or node == 0 or not entityExists(node) then
        return nil
    end
    local values = {}
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local value = getEntryRawValue(entry, definition)
        if definition.officialUserAttribute ~= nil then
            local userValue = getUserAttribute(node, definition.officialUserAttribute)
            if userValue ~= nil then
                value = userValue
            end
        end
        values[definition.field] = normalizeUserValue(definition, value, "preplaced")
    end
    return values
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
        if entryValueDiffers(entry, definition, values[definition.field]) then
            return true
        end
    end
    return false
end

function MPTPlaceableMetadata.valuesDifferFromEntry(entry, values)
    if entry == nil or values == nil then
        return false
    end
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if entryValueDiffers(entry, definition, values[definition.field]) then
            return true
        end
    end
    return false
end

function MPTPlaceableMetadata.writeXml(xmlFile, key, values)
    local changed = false
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local requested = nil
        if values ~= nil then
            requested = values[definition.field]
        end
        if xmlValueNeedsWrite(xmlFile, key, definition, requested) then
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
        if definition.emptyElementPath ~= nil then
            local currentElementExists = xmlFile:hasProperty(key .. definition.emptyElementPath)
            local expectedElementExists = getEntryField(entry, definition.emptyElementPresentField) == true
                or canonicalXmlValue(definition, getEntryRawValue(entry, definition)) ~= nil
            if currentElementExists ~= expectedElementExists then
                return false, definition.field
            end
        end
    end
    return true, nil
end

function MPTPlaceableMetadata.matchesXmlValues(xmlFile, key, values)
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if xmlValueNeedsWrite(xmlFile, key, definition, values ~= nil and values[definition.field] or nil) then
            return false, definition.field
        end
    end
    return true, nil
end
