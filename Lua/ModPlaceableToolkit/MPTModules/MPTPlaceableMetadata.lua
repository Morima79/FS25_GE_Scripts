MPTPlaceableMetadata = {}

MPTPlaceableMetadata.DEFINITIONS = {
    {
        field = "boughtWithFarmlandOverwrite",
        userAttribute = "mpt01_boughtWithFarmlandOverwrite",
        officialUserAttribute = "boughtWithFarmlandOverwrite",
        userAttributeType = UserAttributeType.BOOLEAN,
        xmlPath = "#boughtWithFarmlandOverwrite",
        valueType = "boolean",
        optionalUserAttribute = true,
        editableOnGeometryRoot = true,
        writeFalse = true,
        presenceField = "boughtWithFarmlandOverwriteExists",
        defaultValue = false
    },
    {
        field = "canBeDeletedOverwrite",
        userAttribute = "mpt01_canBeDeletedOverwrite",
        officialUserAttribute = "canBeDeletedOverwrite",
        userAttributeType = UserAttributeType.BOOLEAN,
        xmlPath = "#canBeDeletedOverwrite",
        valueType = "boolean",
        optionalUserAttribute = true,
        editableOnGeometryRoot = true,
        writeFalse = true,
        presenceField = "canBeDeletedOverwriteExists",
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

local function getDefinition(field)
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if definition.field == field then
            return definition
        end
    end
    return nil
end

function MPTPlaceableMetadata.canEdit(entry, field)
    local definition = getDefinition(field)
    return entry ~= nil and definition ~= nil
        and (not (entry.isFence or entry.isRiceField) or definition.editableOnGeometryRoot == true)
end

function MPTPlaceableMetadata.getScenegraphUserAttributeName(field, isPreplaced)
    local definition = getDefinition(field)
    if not definition then return nil end
    if isPreplaced then return definition.officialUserAttribute end
    return definition.userAttribute
end

local function getDefaultValue(definition, sourceType)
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
        if definition.writeFalse then
            if value == nil then
                return nil
            end
            return M79Utils.toBool(value)
        end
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
    if entry.xmlMetadata ~= nil then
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

function MPTPlaceableMetadata.readXml(xmlFile, key)
    local values = {}
    for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        values[def.field] = readXmlValue(xmlFile, key, def)
        if def.presenceField then values[def.presenceField] = xmlFile:hasProperty(key .. def.xmlPath) end
        if def.emptyElementPresentField then
            values[def.emptyElementPresentField] = xmlFile:hasProperty(key .. def.emptyElementPath)
        end
    end
    return values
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
        if MPTPlaceableMetadata.canEdit(entry, definition.field) then
            local rawValue = getEntryRawValue(entry, definition)
            local isPresent = not definition.optionalUserAttribute
                or rawValue ~= nil
                or getEntryField(entry, definition.presenceField) == true
            if isPresent then
                local value = normalizeUserValue(definition, rawValue, sourceType)
                setUserAttribute(node, definition.userAttribute, definition.userAttributeType, value)
            elseif getUserAttribute(node, definition.userAttribute) ~= nil then
                removeUserAttribute(node, definition.userAttribute)
            end
        end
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
        {name = "customImageFilename", attributeType = UserAttributeType.STRING, value = entry.customImageFilename or ""},
        {
            name = "aiSplines",
            attributeType = UserAttributeType.STRING,
            value = aiSplinesValue
        }
    }
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if definition.optionalUserAttribute and definition.officialUserAttribute ~= nil then
            local rawValue = getEntryRawValue(entry, definition)
            if rawValue ~= nil or getEntryField(entry, definition.presenceField) == true then
                table.insert(definitions, 4, {
                    name = definition.officialUserAttribute,
                    attributeType = definition.userAttributeType,
                    value = normalizeUserValue(definition, rawValue, "preplaced")
                })
            end
        end
    end

    local added = 0
    for _, definition in ipairs(definitions) do
        if getUserAttribute(node, definition.name) == nil then
            setUserAttribute(node, definition.name, definition.attributeType, definition.value)
            added = added + 1
        end
    end
    return added
end

function MPTPlaceableMetadata.syncOptionalPreplacedUserAttributes(node, entry)
    if node == nil or node == 0 or not entityExists(node) or entry == nil or not entry.isPreplaced then
        return 0
    end

    local changed = 0
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        if definition.optionalUserAttribute and definition.officialUserAttribute ~= nil then
            local rawValue = getEntryRawValue(entry, definition)
            local isPresent = rawValue ~= nil or getEntryField(entry, definition.presenceField) == true
            local currentValue = getUserAttribute(node, definition.officialUserAttribute)
            if isPresent then
                local expectedValue = normalizeUserValue(definition, rawValue, "preplaced")
                if currentValue == nil or currentValue ~= expectedValue then
                    setUserAttribute(node, definition.officialUserAttribute, definition.userAttributeType, expectedValue)
                    changed = changed + 1
                end
            elseif currentValue ~= nil then
                removeUserAttribute(node, definition.officialUserAttribute)
                changed = changed + 1
            end
        end
    end
    return changed
end

function MPTPlaceableMetadata.readPreplacedUserAttributes(node, entry)
    if node == nil or node == 0 or not entityExists(node) then
        return nil
    end
    local values = {}
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local value = getEntryRawValue(entry, definition)
        local userValue = nil
        if definition.officialUserAttribute ~= nil then
            userValue = getUserAttribute(node, definition.officialUserAttribute)
            if userValue ~= nil then
                value = userValue
            end
        end
        if definition.optionalUserAttribute and userValue == nil then
            values[definition.field] = value
        else
            values[definition.field] = normalizeUserValue(definition, value, "preplaced")
        end
    end
    return values
end

function MPTPlaceableMetadata.readUserAttributes(node, sourceType, entry)
    if node == nil or node == 0 or not entityExists(node) then
        return nil
    end
    local values = {}
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local value = getUserAttribute(node, definition.userAttribute)
        if definition.optionalUserAttribute and value == nil then
            values[definition.field] = getEntryRawValue(entry, definition)
        else
            values[definition.field] = normalizeUserValue(
                definition,
                value,
                sourceType
            )
        end
    end
    return values
end

function MPTPlaceableMetadata.readEntryValues(entry)
    if entry == nil then
        return nil
    end
    local values = {}
    for _, definition in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        values[definition.field] = getEntryRawValue(entry, definition)
    end
    return values
end

local function metadataDiffers(entry, values)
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

function MPTPlaceableMetadata.differsFromEntry(entry, node)
    local values = MPTPlaceableMetadata.readUserAttributes(node, entry ~= nil and entry.sourceType or nil, entry)
    return metadataDiffers(entry, values)
end

function MPTPlaceableMetadata.valuesDifferFromEntry(entry, values)
    return entry ~= nil and metadataDiffers(entry, values)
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

-- UI comparison only. Missing optional flags must not inherit the XML value.
function MPTPlaceableMetadata.nodeDiffers(entry, definition, node)
    local name = MPTPlaceableMetadata.getScenegraphUserAttributeName(definition.field, entry.isPreplaced)
    if not name or not node then return false end
    return canonicalXmlValue(definition, getUserAttribute(node, name))
        ~= canonicalXmlValue(definition, getEntryRawValue(entry, definition))
end

function MPTPlaceableMetadata.fieldDiffersFromEntry(entry, field, value)
    local definition = getDefinition(field)
    return definition ~= nil and entryValueDiffers(entry, definition, value)
end

function MPTPlaceableMetadata.writeXmlField(xmlFile, key, field, value)
    local definition = getDefinition(field)
    if definition == nil or not xmlValueNeedsWrite(xmlFile, key, definition, value) then
        return false
    end
    writeXmlValue(xmlFile, key, definition, value)
    return true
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
        local requestedValue = nil
        if values ~= nil then
            requestedValue = values[definition.field]
        end
        if xmlValueNeedsWrite(xmlFile, key, definition, requestedValue) then
            return false, definition.field
        end
    end
    return true, nil
end

function MPTPlaceableMetadata.matchesXmlField(xmlFile, key, field, value)
    local definition = getDefinition(field)
    if definition == nil then
        return false
    end
    return not xmlValueNeedsWrite(xmlFile, key, definition, value)
end
