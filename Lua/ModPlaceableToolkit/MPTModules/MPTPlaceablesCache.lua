-- Author: Morima79
-- Name: MPTPlaceablesCache
-- Description: Read-only cache for map placeables.xml entries
-- Hide: yes
-- Version: 1.0.0

MPTPlaceablesCache = {}

local isBlank = M79Utils.isBlank

local function addIssue(result, severity, code, entry, message)
    table.insert(result.validationIssues, {
        severity = severity,
        code = code,
        uniqueId = entry ~= nil and entry.uniqueId or nil,
        runtimeKey = entry ~= nil and entry.runtimeKey or nil,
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

local function validateFenceSegments(result, entry, segments, label, code)
    -- A single XML block may contain several spatially separate fence runs.
    -- Their boundaries are handled by MPTFencePreview; only malformed
    -- coordinates make the segment data unsafe to transform.
    local valid = true
    for segmentIndex, segment in ipairs(segments) do
        local startX = M79Utils.parseVec3(segment.start)
        local endX = M79Utils.parseVec3(segment["end"])
        if startX == nil or endX == nil then
            valid = false
            addIssue(
                result,
                "error",
                code,
                entry,
                string.format(
                    "%s segment(%d) has invalid coordinates: start '%s', end '%s'",
                    label,
                    segmentIndex - 1,
                    tostring(segment.start),
                    tostring(segment["end"])
                )
            )
        end
    end
    return valid
end

local function readEntry(xmlFile, key, index)
    local filename = xmlFile:getString(key .. "#filename")
    local modName = xmlFile:getString(key .. "#modName")

    local fenceSegments = {}
    for _, segmentKey in xmlFile:iterator(M79Utils.getFenceSegmentRoot(key, false)) do
        table.insert(fenceSegments, {
            start = xmlFile:getString(segmentKey .. "#start"),
            ["end"] = xmlFile:getString(segmentKey .. "#end"),
            id = xmlFile:getString(segmentKey .. "#id")
        })
    end

    local husbandryFenceSegments = {}
    for _, segmentKey in xmlFile:iterator(M79Utils.getFenceSegmentRoot(key, true)) do
        table.insert(husbandryFenceSegments, {
            start = xmlFile:getString(segmentKey .. "#start"),
            ["end"] = xmlFile:getString(segmentKey .. "#end"),
            id = xmlFile:getString(segmentKey .. "#id")
        })
    end

    local riceFields = {}
    for _, fieldKey in xmlFile:iterator(key .. ".riceField.fields.field") do
        local vertices = {}
        for _, vertexKey in xmlFile:iterator(fieldKey .. ".v") do
            local x, z = M79Utils.parseVec2(xmlFile:getString(vertexKey))
            if x ~= nil then
                table.insert(vertices, {x = x, z = z})
            end
        end
        table.insert(riceFields, {
            worldHeight = xmlFile:getFloat(fieldKey .. "#worldHeight"),
            waterHeight = xmlFile:getFloat(fieldKey .. "#waterHeight"),
            initialFruit = xmlFile:getString(fieldKey .. "#initialFruit"),
            vertices = vertices
        })
    end

    local boughtWithFarmlandOverwrite = xmlFile:getBool(key .. "#boughtWithFarmlandOverwrite")
    local boughtWithFarmlandOverwriteExists = xmlFile:hasProperty(key .. "#boughtWithFarmlandOverwrite")
    local canBeDeletedOverwrite = xmlFile:getBool(key .. "#canBeDeletedOverwrite")
    local canBeDeletedOverwriteExists = xmlFile:hasProperty(key .. "#canBeDeletedOverwrite")
    local farmId = xmlFile:getInt(key .. "#farmId")
    local displayName = xmlFile:getString(key .. "#name")
    local nameL10nKey = xmlFile:getString(key .. "#nameL10nKey")
    local customImageFilename = xmlFile:getString(key .. ".customImage#filename")
    local customImageElementExists = xmlFile:hasProperty(key .. ".customImage")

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
        boughtWithFarmlandOverwrite = boughtWithFarmlandOverwrite,
        boughtWithFarmlandOverwriteExists = boughtWithFarmlandOverwriteExists,
        canBeDeletedOverwrite = canBeDeletedOverwrite,
        canBeDeletedOverwriteExists = canBeDeletedOverwriteExists,
        farmId = farmId,
        displayName = displayName,
        nameL10nKey = nameL10nKey,
        customImageFilename = customImageFilename,
        customImageElementExists = customImageElementExists,
        xmlMetadata = {
            boughtWithFarmlandOverwrite = boughtWithFarmlandOverwrite,
            boughtWithFarmlandOverwriteExists = boughtWithFarmlandOverwriteExists,
            canBeDeletedOverwrite = canBeDeletedOverwrite,
            canBeDeletedOverwriteExists = canBeDeletedOverwriteExists,
            farmId = farmId,
            displayName = displayName,
            nameL10nKey = nameL10nKey,
            customImageFilename = customImageFilename,
            customImageElementExists = customImageElementExists
        },
        isFence = #fenceSegments > 0,
        fenceSegments = fenceSegments,
        hasHusbandryFence = #husbandryFenceSegments > 0,
        husbandryFenceSegments = husbandryFenceSegments,
        fenceSegmentChainValid = true,
        husbandryFenceSegmentChainValid = true,
        isRiceField = #riceFields > 0,
        riceFields = riceFields,
        resolvedXmlFilename = nil,
        resolvedDefinition = nil,
        husbandryFenceResolvedXmlFilename = nil,
        husbandryFenceResolvedDefinition = nil,
        status = {
            duplicateUniqueId = false,
            duplicateUniqueIdIdentity = false,
            missingUniqueId = false,
            missingMod = false,
            missingXml = false,
            invalidFenceSegments = false,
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
    local entriesByUniqueIdIdentity = {}
    local duplicateIdentityEntries = {}

    for _, key in xmlFile:iterator("placeables.placeable") do
        local index = #result.placeablesCache
        local entry = readEntry(xmlFile, key, index)
        table.insert(result.placeablesCache, entry)
        result.placeablesByRuntimeKey[entry.runtimeKey] = entry
        entry.fenceSegmentChainValid = validateFenceSegments(
            result,
            entry,
            entry.fenceSegments,
            "newFence",
            "FENCE_SEGMENT_COORDINATES_INVALID"
        )
        entry.husbandryFenceSegmentChainValid = validateFenceSegments(
            result,
            entry,
            entry.husbandryFenceSegments,
            "husbandryFence",
            "HUSBANDRY_FENCE_SEGMENT_COORDINATES_INVALID"
        )
        entry.status.invalidFenceSegments = not entry.fenceSegmentChainValid
            or not entry.husbandryFenceSegmentChainValid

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

        if not isBlank(entry.uniqueId) then
            local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(entry.uniqueId)
            local firstIdentityEntry = entriesByUniqueIdIdentity[comparisonKey]
            if firstIdentityEntry == nil then
                entriesByUniqueIdIdentity[comparisonKey] = entry
            elseif firstIdentityEntry.uniqueId ~= entry.uniqueId then
                firstIdentityEntry.status.duplicateUniqueIdIdentity = true
                entry.status.duplicateUniqueIdIdentity = true
                local identityEntries = duplicateIdentityEntries[comparisonKey]
                if identityEntries == nil then
                    identityEntries = {firstIdentityEntry}
                    duplicateIdentityEntries[comparisonKey] = identityEntries
                end
                table.insert(identityEntries, entry)
            end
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

    for _, entries in pairs(duplicateIdentityEntries) do
        local identity = M79Utils.getGeneratedPlaceableUniqueIdIdentity(entries[1].uniqueId)
        addIssue(result, "error", "DUPLICATE_UNIQUE_ID_IDENTITY", entries[1], string.format(
            "Generated uniqueId identity '%s' is used by %d differently prefixed entries",
            tostring(identity),
            #entries
        ))
    end

    for modName, _ in pairs(modNameSet) do
        table.insert(result.modNames, modName)
    end
    table.sort(result.modNames)

    local extractRoot = options ~= nil and M79Utils.ensureTrailingSlash(options.modExtractFolder) or ""
    local folderExistsFunction = options ~= nil and options.folderExists or folderExists
    if extractRoot ~= "" and type(folderExistsFunction) == "function" then
        local availableModDirectories = {}
        for _, entry in ipairs(result.placeablesCache) do
            if entry.sourceType == "mod" and not isBlank(entry.modName) then
                local modDirectory = extractRoot .. entry.modName
                local available = availableModDirectories[entry.modName]
                if available == nil then
                    available = folderExistsFunction(modDirectory)
                    availableModDirectories[entry.modName] = available and true or false
                end
                if not available then
                    entry.status.missingMod = true
                    addIssue(result, "error", "MISSING_MOD", entry, string.format("Extracted mod folder not found: %s", modDirectory))
                end
            end
        end
    end

    return result, true
end
