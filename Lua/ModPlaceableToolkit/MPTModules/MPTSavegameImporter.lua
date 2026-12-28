-- Author: Morima79
-- Name: MPTSavegameImporter
-- Description: Safe import of missing savegame placeables
-- Hide: yes
-- Version: 1.0.1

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

local function getMapRoot(targetFilename)
    local normalized = M79Utils.normalizeSlashes(targetFilename or "")
    local mapRoot = normalized:match("^(.-)/maps/")
    if isBlank(mapRoot) or not fileExists(M79Utils.joinPath(mapRoot, "modDesc.xml")) then
        return nil
    end
    return mapRoot
end

local function getMapLocalFilename(entry, mapRoot)
    if entry == nil or isBlank(mapRoot) or isBlank(entry.modName) or isBlank(entry.filename) then
        return nil
    end
    local filenameModName, relativeFilename = M79Utils.normalizeSlashes(entry.filename):match("^%$moddir%$([^/]+)/(.+)$")
    if isBlank(filenameModName)
        or isBlank(relativeFilename)
        or string.lower(filenameModName) ~= string.lower(entry.modName) then
        return nil
    end
    if not fileExists(M79Utils.joinPath(mapRoot, relativeFilename)) then
        return nil
    end
    return relativeFilename
end

local function getImportXmlOptions(entry)
    return {
        includeAttribute = function(attributeName, _, isRoot)
            return not EXCLUDED_SAVEGAME_ATTRIBUTES[attributeName]
                and not (isRoot and entry.importAsMapPlaceable and attributeName == "modName")
        end,
        transformAttribute = function(attributeName, value, _, isRoot)
            if isRoot and attributeName == "filename" and entry.importAsMapPlaceable then
                return entry.importFilename
            end
            return value
        end,
        addRootAttributes = {
            boughtWithFarmlandOverwrite = "true"
        }
    }
end

local function countKeys(values)
    local count = 0
    for _ in pairs(values or {}) do count = count + 1 end
    return count
end

local function indexEntriesByUniqueIdIdentity(entries)
    local entriesByIdentity = {}
    local duplicateIdentities = {}
    for _, entry in ipairs(entries or {}) do
        local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(entry.uniqueId)
        if entriesByIdentity[comparisonKey] == nil then
            entriesByIdentity[comparisonKey] = entry
        else
            duplicateIdentities[comparisonKey] = true
        end
    end
    return entriesByIdentity, duplicateIdentities
end

local function analyzeOpen(sourceFilename, targetFilename, sourceId, targetId, preview)
    local mapRoot = getMapRoot(targetFilename)
    local source, sourceError = MPTXmlTransaction.readOpenPlaceablesState(sourceId, sourceFilename)
    if source == nil then return nil, sourceError end
    local target, targetError = MPTXmlTransaction.readOpenPlaceablesState(targetId, targetFilename)
    if target == nil then return nil, targetError end

    if #source.missingUniqueIds > 0 then
        return nil, MPTLocalization.text("savegameMissing", "count", #source.missingUniqueIds)
    end
    local sourceDuplicates = countKeys(source.duplicateUniqueIds)
    if sourceDuplicates > 0 then
        return nil, MPTLocalization.text("savegameDuplicate", "count", sourceDuplicates)
    end
    if #target.missingUniqueIds > 0 then
        return nil, MPTLocalization.text("mapIdsMissing", "count", #target.missingUniqueIds)
    end
    local targetDuplicates = countKeys(target.duplicateUniqueIds)
    if targetDuplicates > 0 then
        return nil, MPTLocalization.text("mapDuplicate", "count", targetDuplicates)
    end

    local _, sourceDuplicateIdentities = indexEntriesByUniqueIdIdentity(source.entries)
    local sourceIdentityDuplicateCount = countKeys(sourceDuplicateIdentities)
    if sourceIdentityDuplicateCount > 0 then
        return nil, MPTLocalization.text("savegameHash", "count", sourceIdentityDuplicateCount)
    end
    local targetEntriesByIdentity, targetDuplicateIdentities = indexEntriesByUniqueIdIdentity(target.entries)
    local targetIdentityDuplicateCount = countKeys(targetDuplicateIdentities)
    if targetIdentityDuplicateCount > 0 then
        return nil, MPTLocalization.text("mapHash", "count", targetIdentityDuplicateCount)
    end

    local missingEntries = {}
    local existingCount = 0
    for _, entry in ipairs(source.entries) do
        local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(entry.uniqueId)
        if targetEntriesByIdentity[comparisonKey] == nil then
            table.insert(missingEntries, entry)
        else
            existingCount = existingCount + 1
        end
    end

    local importSignatureParts = {}
    for _, entry in ipairs(missingEntries) do
        local mapLocalFilename = getMapLocalFilename(entry, mapRoot)
        entry.importAsMapPlaceable = not isBlank(mapLocalFilename)
        entry.importFilename = entry.importAsMapPlaceable and mapLocalFilename or entry.filename
        entry.importModName = entry.modName
        if entry.importAsMapPlaceable then entry.importModName = nil end
        if preview then
            entry.importedSnapshot = MPTXmlTransaction.readElementSnapshot(sourceId, entry.key, getImportXmlOptions(entry), true)
        end
        table.insert(importSignatureParts, table.concat({
            tostring(entry.uniqueId),
            tostring(entry.importModName),
            tostring(entry.importFilename),
            tostring(entry.importAsMapPlaceable)
        }, "|"))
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
        missingCount = #missingEntries,
        importSignature = table.concat(importSignatureParts, "\n")
    }, nil
end

local function plansMatch(expected, actual)
    if actual == nil then return false end
    return expected.sourceSnapshot == actual.sourceSnapshot
        and expected.targetSnapshot == actual.targetSnapshot
        and expected.sourceFilename == actual.sourceFilename
        and expected.targetFilename == actual.targetFilename
        and expected.importSignature == actual.importSignature
end

local function inspectImport(sourceFilename, targetFilename, expected, preview)
    if normalizedFilename(sourceFilename) == normalizedFilename(targetFilename) then
        return nil, MPTLocalization.text("sameSource")
    end

    local sourceId, sourceError = MPTXmlTransaction.openPlaceablesXml(sourceFilename, "mptAnalyzeSavegamePlaceables")
    if sourceId == nil then return nil, sourceError end
    local targetId, targetError = MPTXmlTransaction.openPlaceablesXml(targetFilename, "mptAnalyzeMapPlaceables")
    if targetId == nil then
        MPTXmlTransaction.closeXml(sourceId)
        return nil, targetError
    end
    local ok, plan, err = pcall(analyzeOpen, sourceFilename, targetFilename, sourceId, targetId, preview)
    -- Only the verified post-backup pair passes ownership to the writer.
    if ok and expected ~= nil and plansMatch(expected, plan) then
        return {sourceId = sourceId, targetId = targetId, plan = plan}
    end
    MPTXmlTransaction.closeXml(sourceId)
    MPTXmlTransaction.closeXml(targetId)
    if not ok then return nil, tostring(plan) end
    if expected ~= nil then return nil, err or MPTLocalization.text("importBackup") end
    return plan, err
end

function MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    return inspectImport(sourceFilename, targetFilename, nil, true)
end

function MPTSavegameImporter.execute(toolkit, plan)
    if toolkit == nil or plan == nil then
        return false, MPTLocalization.text("importPlan")
    end

    local currentPlan, analyzeError = inspectImport(plan.sourceFilename, plan.targetFilename)
    if currentPlan == nil then return false, analyzeError end
    if not plansMatch(plan, currentPlan) then
        return false, MPTLocalization.text("importChanged")
    end
    if plan.missingCount == 0 then
        return true, {imported = 0, existing = plan.existingCount, backupFilename = nil}
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.targetFilename,
        backupErrorPrefix = MPTLocalization.text("backupMap"),
        revalidate = function()
            local files, err = inspectImport(plan.sourceFilename, plan.targetFilename, plan)
            if files == nil then return false, err end
            return true, files
        end,
        write = function(files)
            local sourceId, targetId = files.sourceId, files.targetId
            local ok, writeError = pcall(function()
                for offset, entry in ipairs(files.plan.missingEntries) do
                    local targetKey = string.format("placeables.placeable(%d)", plan.targetCount + offset - 1)
                    MPTXmlTransaction.copyXmlElement(
                        sourceId,
                        entry.key,
                        targetId,
                        targetKey,
                        getImportXmlOptions(entry)
                    )
                end
                local saveResult = saveXMLFile(targetId)
                if saveResult == false then error(MPTLocalization.text("saveMapXml")) end
            end)
            MPTXmlTransaction.closeXml(sourceId)
            MPTXmlTransaction.closeXml(targetId)
            if not ok then return false, writeError end
            return true, plan.missingCount
        end,
        writeErrorPrefix = MPTLocalization.text("importError"),
        verify = function()
            local finalState, finalError = MPTXmlTransaction.readPlaceablesState(plan.targetFilename, "mptVerifySavegameImport")
            if finalState == nil then return false, finalError end
            if #finalState.entries ~= plan.targetCount + plan.missingCount then
                return false, MPTLocalization.text("importCount")
            end
            for index, entry in ipairs(plan.targetEntries) do
                if finalState.entries[index] == nil or finalState.entries[index].snapshot ~= entry.snapshot then
                    return false, MPTLocalization.text("importOther", "index", index - 1)
                end
            end
            for offset, entry in ipairs(plan.missingEntries) do
                local finalEntry = finalState.entries[plan.targetCount + offset]
                if finalEntry == nil or finalEntry.snapshot ~= entry.importedSnapshot then
                    return false, MPTLocalization.text("verifyImport", "id", tostring(entry.uniqueId))
                end
            end
            return true, finalState
        end
    })
    if not transactionOk then return false, transaction end

    local dependencySummary, dependencyError = MPTXmlTransaction.updateDependencies(
        toolkit, nil, "[MPT] Savegame dependency update failed: "
    )

    return true, {
        imported = plan.missingCount,
        existing = plan.existingCount,
        backupFilename = transaction.backupFilename,
        dependencySummary = dependencySummary,
        dependencyError = dependencyError
    }
end
