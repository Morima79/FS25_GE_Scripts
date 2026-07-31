-- Author: Morima79
-- Name: MPTSavegameImporter
-- Description: Safe import of missing savegame placeables
-- Hide: yes
-- Version: 1.0.0

MPTSavegameImporter = {}

local isBlank = M79Utils.isBlank

local function normalizedFilename(filename)
    return string.lower(M79Utils.normalizeSlashes(filename or ""))
end

local EXCLUDED_SAVEGAME_ATTRIBUTES = {
    age = true,
    price = true,
    farmId = true
}

local importedSnapshotOptions = {
    includeAttribute = function(attributeName)
        return not EXCLUDED_SAVEGAME_ATTRIBUTES[attributeName]
    end,
    transformAttribute = function(attributeName, value, path, isRoot)
        if isRoot and attributeName == "boughtWithFarmlandOverwrite" then
            return "true"
        end
        return value
    end,
    addRootAttributes = {
        boughtWithFarmlandOverwrite = "true"
    }
}

local function readPlaceables(filename, handleName)
    local data, readError = MPTXmlTransaction.readPlaceablesState(filename, handleName, {
        entrySnapshotOptions = importedSnapshotOptions
    })
    if data == nil then
        return nil, readError
    end
    for _, entry in ipairs(data.entries) do
        entry.importedSnapshot = entry.alternateSnapshot
        entry.alternateSnapshot = nil
    end
    return data, nil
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

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.targetFilename,
        backupErrorPrefix = "Could not create map placeables XML backup: ",
        revalidate = function()
            local revalidatedPlan, revalidateError = MPTSavegameImporter.analyze(plan.sourceFilename, plan.targetFilename)
            if revalidatedPlan == nil or not plansMatch(plan, revalidatedPlan) then
                return false, revalidateError or "Savegame or map placeables XML changed after backup"
            end
            return true, revalidatedPlan
        end,
        write = function()
            local sourceId = loadXMLFile("mptImportSavegameSource", plan.sourceFilename)
            local targetId = loadXMLFile("mptImportSavegameTarget", plan.targetFilename)
            local ok, writeError = pcall(function()
                if sourceId == nil or sourceId == 0 then error("Could not reopen savegame placeables XML") end
                if targetId == nil or targetId == 0 then error("Could not reopen map placeables XML") end
                for offset, entry in ipairs(plan.missingEntries) do
                    local targetKey = string.format("placeables.placeable(%d)", plan.targetCount + offset - 1)
                    copyElement(sourceId, entry.key, targetId, targetKey, true, true)
                end
                local saveResult = saveXMLFile(targetId)
                if saveResult == false then error("Could not save map placeables XML") end
            end)
            MPTXmlTransaction.closeXml(sourceId)
            MPTXmlTransaction.closeXml(targetId)
            if not ok then return false, writeError end
            return true, plan.missingCount
        end,
        writeErrorPrefix = "Savegame import failed: ",
        verify = function()
            local finalState, finalError = readPlaceables(plan.targetFilename, "mptVerifySavegameImport")
            if finalState == nil then return false, finalError end
            if #finalState.entries ~= plan.targetCount + plan.missingCount then
                return false, "Imported map XML has an unexpected placeable count"
            end
            for index, entry in ipairs(plan.targetEntries) do
                if finalState.entries[index] == nil or finalState.entries[index].snapshot ~= entry.snapshot then
                    return false, string.format("Existing map placeable %d changed during import", index - 1)
                end
            end
            for offset, entry in ipairs(plan.missingEntries) do
                local finalEntry = finalState.entries[plan.targetCount + offset]
                if finalEntry == nil or finalEntry.snapshot ~= entry.importedSnapshot then
                    return false, string.format("Imported savegame placeable '%s' could not be verified", tostring(entry.uniqueId))
                end
            end
            return true, finalState
        end
    })
    if not transactionOk then return false, transaction end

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
        backupFilename = transaction.backupFilename,
        dependencySummary = dependencySummary,
        dependencyError = dependencyError
    }
end
