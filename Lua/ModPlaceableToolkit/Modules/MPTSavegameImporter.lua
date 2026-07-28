-- Author: Morima79
-- Name: MPTSavegameImporter
-- Description: Safe import of missing savegame placeables
-- Hide: yes
-- Version: 1.0.0

MPTSavegameImporter = {}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

local function normalizedFilename(filename)
    return string.lower(M79Utils.normalizeSlashes(filename or ""))
end

local function encode(value)
    value = tostring(value or "")
    return tostring(#value) .. ":" .. value
end

local EXCLUDED_SAVEGAME_ATTRIBUTES = {
    age = true,
    price = true,
    farmId = true
}

local function readElementSnapshot(xmlId, path, normalizeImportedPlaceable, isPlaceableRoot)
    local parts = {"element"}
    local numAttributes = getXMLNumOfAttributes(xmlId, path) or 0
    local attributes = {}
    for index = 0, numAttributes - 1 do
        local attributeName = getXMLAttributeName(xmlId, path, index)
        if not normalizeImportedPlaceable or not EXCLUDED_SAVEGAME_ATTRIBUTES[attributeName] then
            attributes[attributeName] = normalizeImportedPlaceable
                and isPlaceableRoot
                and attributeName == "boughtWithFarmlandOverwrite"
                and "true"
                or getXMLString(xmlId, path .. "#" .. attributeName)
        end
    end
    if normalizeImportedPlaceable and isPlaceableRoot then
        attributes.boughtWithFarmlandOverwrite = "true"
    end
    local attributeNames = {}
    for attributeName in pairs(attributes) do table.insert(attributeNames, attributeName) end
    table.sort(attributeNames)
    table.insert(parts, tostring(#attributeNames))
    for _, attributeName in ipairs(attributeNames) do
        table.insert(parts, encode(attributeName))
        table.insert(parts, encode(attributes[attributeName]))
    end

    local numChildren = getXMLNumOfChildren(xmlId, path) or 0
    table.insert(parts, tostring(numChildren))
    for index = 0, numChildren - 1 do
        local childPath = path .. ".*(" .. index .. ")"
        table.insert(parts, encode(getXMLElementName(xmlId, childPath)))
        table.insert(parts, readElementSnapshot(xmlId, childPath, normalizeImportedPlaceable, false))
    end
    return table.concat(parts, "|")
end

local function closeXml(xmlId)
    if xmlId ~= nil and xmlId ~= 0 then
        delete(xmlId)
    end
end

local function readPlaceables(filename, handleName)
    if isBlank(filename) or not fileExists(filename) then
        return nil, "Placeables XML does not exist: " .. tostring(filename)
    end

    local xmlId = loadXMLFile(handleName, filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not load placeables XML: " .. tostring(filename)
    end

    local readOk, result = pcall(function()
        if not hasXMLProperty(xmlId, "placeables") then
            error("XML root 'placeables' is missing")
        end
        local data = {
            filename = filename,
            entries = {},
            entriesByUniqueId = {},
            missingUniqueIds = {},
            duplicateUniqueIds = {},
            snapshot = readElementSnapshot(xmlId, "placeables", false, false)
        }
        local count = getXMLNumOfElements(xmlId, "placeables.placeable") or 0
        for index = 0, count - 1 do
            local key = string.format("placeables.placeable(%d)", index)
            local uniqueId = getXMLString(xmlId, key .. "#uniqueId")
            local entry = {
                index = index,
                key = key,
                uniqueId = uniqueId,
                snapshot = readElementSnapshot(xmlId, key, false, false),
                importedSnapshot = readElementSnapshot(xmlId, key, true, true)
            }
            table.insert(data.entries, entry)
            if isBlank(uniqueId) then
                table.insert(data.missingUniqueIds, entry)
            elseif data.entriesByUniqueId[uniqueId] ~= nil then
                data.duplicateUniqueIds[uniqueId] = true
            else
                data.entriesByUniqueId[uniqueId] = entry
            end
        end
        return data
    end)
    closeXml(xmlId)
    if not readOk then
        return nil, string.format("Could not inspect placeables XML '%s': %s", tostring(filename), tostring(result))
    end
    return result, nil
end

local function countKeys(values)
    local count = 0
    for _ in pairs(values or {}) do count = count + 1 end
    return count
end

function MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    if normalizedFilename(sourceFilename) == normalizedFilename(targetFilename) then
        return nil, "Savegame source and map target must be different XML files"
    end

    local source, sourceError = readPlaceables(sourceFilename, "mptAnalyzeSavegamePlaceables")
    if source == nil then return nil, sourceError end
    local target, targetError = readPlaceables(targetFilename, "mptAnalyzeMapPlaceables")
    if target == nil then return nil, targetError end

    if #source.missingUniqueIds > 0 then
        return nil, string.format("Savegame XML contains %d placeable(s) without uniqueId", #source.missingUniqueIds)
    end
    local sourceDuplicates = countKeys(source.duplicateUniqueIds)
    if sourceDuplicates > 0 then
        return nil, string.format("Savegame XML contains %d duplicate uniqueId value(s)", sourceDuplicates)
    end
    if #target.missingUniqueIds > 0 then
        return nil, string.format(
            "Map XML contains %d placeable(s) without uniqueId; use Add Missing Unique IDs before importing",
            #target.missingUniqueIds
        )
    end
    local targetDuplicates = countKeys(target.duplicateUniqueIds)
    if targetDuplicates > 0 then
        return nil, string.format("Map XML contains %d duplicate uniqueId value(s)", targetDuplicates)
    end

    local missingEntries = {}
    local existingCount = 0
    for _, entry in ipairs(source.entries) do
        if target.entriesByUniqueId[entry.uniqueId] == nil then
            table.insert(missingEntries, entry)
        else
            existingCount = existingCount + 1
        end
    end

    return {
        sourceFilename = sourceFilename,
        targetFilename = targetFilename,
        sourceSnapshot = source.snapshot,
        targetSnapshot = target.snapshot,
        sourceEntries = source.entries,
        targetEntries = target.entries,
        sourceCount = #source.entries,
        targetCount = #target.entries,
        existingCount = existingCount,
        mapOnlyCount = #target.entries - existingCount,
        missingEntries = missingEntries,
        missingCount = #missingEntries
    }, nil
end

local function copyElement(sourceId, sourcePath, targetId, targetPath, normalizeImportedPlaceable, isPlaceableRoot)
    local numAttributes = getXMLNumOfAttributes(sourceId, sourcePath) or 0
    local numChildren = getXMLNumOfChildren(sourceId, sourcePath) or 0
    if numAttributes == 0 and numChildren == 0 then
        setXMLString(targetId, targetPath, getXMLString(sourceId, sourcePath) or "")
        return
    end

    local copiedAttributeCount = 0
    for index = 0, numAttributes - 1 do
        local attributeName = getXMLAttributeName(sourceId, sourcePath, index)
        if not normalizeImportedPlaceable or not EXCLUDED_SAVEGAME_ATTRIBUTES[attributeName] then
            setXMLString(
                targetId,
                targetPath .. "#" .. attributeName,
                normalizeImportedPlaceable
                    and isPlaceableRoot
                    and attributeName == "boughtWithFarmlandOverwrite"
                    and "true"
                    or getXMLString(sourceId, sourcePath .. "#" .. attributeName)
                    or ""
            )
            copiedAttributeCount = copiedAttributeCount + 1
        end
    end
    if normalizeImportedPlaceable and isPlaceableRoot then
        setXMLString(targetId, targetPath .. "#boughtWithFarmlandOverwrite", "true")
        copiedAttributeCount = copiedAttributeCount + 1
    end
    if copiedAttributeCount == 0 and numChildren == 0 then
        setXMLString(targetId, targetPath, getXMLString(sourceId, sourcePath) or "")
    end

    local childCounts = {}
    for index = 0, numChildren - 1 do
        local sourceChild = sourcePath .. ".*(" .. index .. ")"
        local childName = getXMLElementName(sourceId, sourceChild)
        local childIndex = childCounts[childName] or 0
        childCounts[childName] = childIndex + 1
        copyElement(
            sourceId,
            sourceChild,
            targetId,
            string.format("%s.%s(%d)", targetPath, childName, childIndex),
            normalizeImportedPlaceable,
            false
        )
    end
end

local function restoreBackup(backupFilename, targetFilename)
    local ok, result = pcall(copyFile, backupFilename, targetFilename, true)
    if not ok then return false, tostring(result) end
    if result == false then return false, "copyFile returned false" end
    return true, nil
end

local function plansMatch(expected, actual)
    if actual == nil then return false end
    return expected.sourceSnapshot == actual.sourceSnapshot
        and expected.targetSnapshot == actual.targetSnapshot
        and expected.sourceFilename == actual.sourceFilename
        and expected.targetFilename == actual.targetFilename
end

function MPTSavegameImporter.execute(toolkit, plan)
    if toolkit == nil or plan == nil then
        return false, "Savegame import plan is missing"
    end

    local currentPlan, analyzeError = MPTSavegameImporter.analyze(plan.sourceFilename, plan.targetFilename)
    if currentPlan == nil then return false, analyzeError end
    if not plansMatch(plan, currentPlan) then
        return false, "Savegame or map placeables XML changed after the import preview"
    end
    if plan.missingCount == 0 then
        return true, {imported = 0, existing = plan.existingCount, backupFilename = nil}
    end

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(plan.targetFilename)
    if backupFilename == nil then
        return false, "Could not create map placeables XML backup: " .. tostring(backupError)
    end

    currentPlan, analyzeError = MPTSavegameImporter.analyze(plan.sourceFilename, plan.targetFilename)
    if currentPlan == nil or not plansMatch(plan, currentPlan) then
        return false, analyzeError or "Savegame or map placeables XML changed after backup"
    end

    local sourceId = loadXMLFile("mptImportSavegameSource", plan.sourceFilename)
    local targetId = loadXMLFile("mptImportSavegameTarget", plan.targetFilename)
    local writeOk, writeError = pcall(function()
        if sourceId == nil or sourceId == 0 then error("Could not reopen savegame placeables XML") end
        if targetId == nil or targetId == 0 then error("Could not reopen map placeables XML") end
        for offset, entry in ipairs(plan.missingEntries) do
            local targetKey = string.format("placeables.placeable(%d)", plan.targetCount + offset - 1)
            copyElement(sourceId, entry.key, targetId, targetKey, true, true)
        end
        local saveResult = saveXMLFile(targetId)
        if saveResult == false then error("Could not save map placeables XML") end
    end)
    closeXml(sourceId)
    closeXml(targetId)

    local function rollback(message)
        local restored, restoreError = restoreBackup(backupFilename, plan.targetFilename)
        if not restored then
            return false, string.format("%s; rollback failed: %s", message, tostring(restoreError))
        end
        return false, message .. "; the original map XML was restored"
    end

    if not writeOk then
        return rollback("Savegame import failed: " .. tostring(writeError))
    end

    local finalState, finalError = readPlaceables(plan.targetFilename, "mptVerifySavegameImport")
    if finalState == nil then return rollback(finalError) end
    if #finalState.entries ~= plan.targetCount + plan.missingCount then
        return rollback("Imported map XML has an unexpected placeable count")
    end
    for index, entry in ipairs(plan.targetEntries) do
        if finalState.entries[index] == nil or finalState.entries[index].snapshot ~= entry.snapshot then
            return rollback(string.format("Existing map placeable %d changed during import", index - 1))
        end
    end
    for offset, entry in ipairs(plan.missingEntries) do
        local finalEntry = finalState.entries[plan.targetCount + offset]
        if finalEntry == nil or finalEntry.snapshot ~= entry.importedSnapshot then
            return rollback(string.format("Imported savegame placeable '%s' could not be verified", tostring(entry.uniqueId)))
        end
    end

    local dependencySummary = nil
    local dependencyError = nil
    if toolkit.CheckDependencies ~= nil then
        local dependencyOk, dependencyResult = pcall(
            toolkit.CheckDependencies,
            toolkit,
            {suppressMessage = true}
        )
        if dependencyOk then
            dependencySummary = dependencyResult
            if dependencySummary == nil then
                dependencyError = "Dependency update returned no result"
            end
        else
            dependencyError = tostring(dependencyResult)
            printError("ModPlaceableToolkit: Savegame dependency update failed: " .. dependencyError)
        end
    else
        dependencyError = "Dependency update is not available"
    end

    return true, {
        imported = plan.missingCount,
        existing = plan.existingCount,
        backupFilename = backupFilename,
        dependencySummary = dependencySummary,
        dependencyError = dependencyError
    }
end
