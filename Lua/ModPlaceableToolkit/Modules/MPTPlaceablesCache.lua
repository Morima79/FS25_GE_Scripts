-- Author: Morima79
-- Name: MPTPlaceablesCache
-- Description: Read-only cache for map placeables.xml entries
-- Hide: yes
-- Version: 1.0.0

MPTPlaceablesCache = {}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

local function addIssue(result, severity, code, entry, message)
    table.insert(result.validationIssues, {
        severity = severity,
        code = code,
        uniqueId = entry ~= nil and entry.uniqueId or nil,
        index = entry ~= nil and entry.index or nil,
        message = message
    })
end

local function classifySource(filename, modName)
    local normalized = M79Utils.normalizeSlashes(filename or "")
    local lower = string.lower(normalized)

    if not isBlank(modName) or string.startsWith(lower, "$moddir$") then
        return "mod"
    elseif string.startsWith(lower, "$data") or string.startsWith(lower, "data/") then
        return "basegame"
    end

    return "map"
end

local function readEntry(xmlFile, key, index)
    local filename = xmlFile:getString(key .. "#filename")
    local modName = xmlFile:getString(key .. "#modName")

    local fenceSegments = {}
    for _, segmentKey in xmlFile:iterator(key .. ".newFence.segment") do
        table.insert(fenceSegments, {
            start = xmlFile:getString(segmentKey .. "#start"),
            ["end"] = xmlFile:getString(segmentKey .. "#end"),
            id = xmlFile:getString(segmentKey .. "#id")
        })
    end

    local husbandryFenceSegments = {}
    for _, segmentKey in xmlFile:iterator(key .. ".husbandryFence.fence.segment") do
        table.insert(husbandryFenceSegments, {
            start = xmlFile:getString(segmentKey .. "#start"),
            ["end"] = xmlFile:getString(segmentKey .. "#end"),
            id = xmlFile:getString(segmentKey .. "#id")
        })
    end

    return {
        index = index,
        key = key,
        runtimeKey = string.format("placeable:%d", index),
        uniqueId = xmlFile:getString(key .. "#uniqueId"),
        filename = filename,
        modName = modName,
        position = xmlFile:getString(key .. "#position"),
        rotation = xmlFile:getString(key .. "#rotation"),
        isPreplaced = xmlFile:getBool(key .. "#isPreplaced", false),
        sourceType = classifySource(filename, modName),
        boughtWithFarmlandOverwrite = xmlFile:getBool(key .. "#boughtWithFarmlandOverwrite"),
        canBeDeletedOverwrite = xmlFile:getBool(key .. "#canBeDeletedOverwrite"),
        farmId = xmlFile:getInt(key .. "#farmId"),
        displayName = xmlFile:getString(key .. "#name"),
        nameL10nKey = xmlFile:getString(key .. "#nameL10nKey"),
        customImageFilename = xmlFile:getString(key .. ".customImage#filename"),
        isFence = #fenceSegments > 0,
        fenceSegments = fenceSegments,
        hasHusbandryFence = #husbandryFenceSegments > 0,
        husbandryFenceSegments = husbandryFenceSegments,
        resolvedXmlFilename = nil,
        status = {
            duplicateUniqueId = false,
            missingUniqueId = false,
            missingMod = false,
            missingXml = false,
            previewLoaded = false,
            transformChanged = false
        }
    }
end

function MPTPlaceablesCache.load(filename, options)
    local result = {
        placeablesCache = {},
        placeablesByUniqueId = {},
        placeablesByRuntimeKey = {},
        modNames = {},
        validationIssues = {}
    }

    if isBlank(filename) then
        addIssue(result, "error", "MISSING_CONFIG_FILENAME", nil, "No placeables.xml configured")
        return result, false
    end

    local xmlFile = XMLFile.load("mptPlaceablesCache", filename)
    if xmlFile == nil then
        addIssue(result, "error", "CONFIG_LOAD_FAILED", nil, "Could not load placeables.xml: " .. tostring(filename))
        return result, false
    end

    local modNameSet = {}
    local duplicateEntries = {}

    for _, key in xmlFile:iterator("placeables.placeable") do
        local index = #result.placeablesCache
        local entry = readEntry(xmlFile, key, index)
        table.insert(result.placeablesCache, entry)
        result.placeablesByRuntimeKey[entry.runtimeKey] = entry

        if isBlank(entry.uniqueId) then
            entry.status.missingUniqueId = true
            addIssue(result, "warning", "MISSING_UNIQUE_ID", entry, string.format("Missing uniqueId at %s", key))
        elseif result.placeablesByUniqueId[entry.uniqueId] == nil then
            result.placeablesByUniqueId[entry.uniqueId] = entry
        else
            entry.status.duplicateUniqueId = true
            result.placeablesByUniqueId[entry.uniqueId].status.duplicateUniqueId = true
            duplicateEntries[entry.uniqueId] = duplicateEntries[entry.uniqueId] or {}
            table.insert(duplicateEntries[entry.uniqueId], entry)
        end

        if entry.sourceType == "mod" and not isBlank(entry.modName) then
            modNameSet[entry.modName] = true
        end
    end

    xmlFile:delete()

    for uniqueId, entries in pairs(duplicateEntries) do
        local firstEntry = result.placeablesByUniqueId[uniqueId]
        addIssue(result, "error", "DUPLICATE_UNIQUE_ID", firstEntry, string.format("Duplicate uniqueId '%s' is used by %d entries", uniqueId, #entries + 1))
    end

    for modName, _ in pairs(modNameSet) do
        table.insert(result.modNames, modName)
    end
    table.sort(result.modNames)

    local extractRoot = options ~= nil and M79Utils.ensureTrailingSlash(options.modExtractFolder) or ""
    if extractRoot ~= "" and type(folderExists) == "function" then
        for _, entry in ipairs(result.placeablesCache) do
            if entry.sourceType == "mod" and not isBlank(entry.modName) then
                local modDirectory = extractRoot .. entry.modName
                if not folderExists(modDirectory) then
                    entry.status.missingMod = true
                    addIssue(result, "error", "MISSING_MOD", entry, string.format("Extracted mod folder not found: %s", modDirectory))
                end
            end
        end
    end

    return result, true
end
