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

local function getMapLocalFilename(entry, descriptor)
    if not descriptor or isBlank(entry.modName) then return nil end
    local root = M79Utils.dirname(descriptor)
    local owner = root:match("([^/]+)$")
    local name, relative = M79Utils.parseModDirFilename(entry.filename)
    -- A matching file alone proves nothing: external mods can use the same layout.
    if not owner or not name or name:lower() ~= owner:lower() or entry.modName:lower() ~= owner:lower()
        or relative:find(":", 1, true) or relative:sub(1, 1) == "/"
        or ("/" .. relative .. "/"):find("/../", 1, true) then return nil end
    local file = M79Utils.joinPath(root, relative)
    if fileExists(file) and MPTDependencies.owner(file, descriptor) then return relative end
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
    local descriptor = MPTDependencies.owner(targetFilename)
    local source, sourceError = MPTXmlTransaction.readOpenPlaceablesState(sourceId, sourceFilename)
    if source == nil then return nil, sourceError end
    local target, targetError = MPTXmlTransaction.readOpenPlaceablesState(targetId, targetFilename)
    if target == nil then return nil, targetError end

    if #source.missingUniqueIds > 0 then
        return nil, MPTLocalization.message("savegameMissing", "count", #source.missingUniqueIds)
    end
    local sourceDuplicates = countKeys(source.duplicateUniqueIds)
    if sourceDuplicates > 0 then
        return nil, MPTLocalization.message("savegameDuplicate", "count", sourceDuplicates)
    end
    if #target.missingUniqueIds > 0 then
        return nil, MPTLocalization.message("mapIdsMissing", "count", #target.missingUniqueIds)
    end
    local targetDuplicates = countKeys(target.duplicateUniqueIds)
    if targetDuplicates > 0 then
        return nil, MPTLocalization.message("mapDuplicate", "count", targetDuplicates)
    end

    local _, sourceDuplicateIdentities = indexEntriesByUniqueIdIdentity(source.entries)
    local sourceIdentityDuplicateCount = countKeys(sourceDuplicateIdentities)
    if sourceIdentityDuplicateCount > 0 then
        return nil, MPTLocalization.message("savegameHash", "count", sourceIdentityDuplicateCount)
    end
    local targetEntriesByIdentity, targetDuplicateIdentities = indexEntriesByUniqueIdIdentity(target.entries)
    local targetIdentityDuplicateCount = countKeys(targetDuplicateIdentities)
    if targetIdentityDuplicateCount > 0 then
        return nil, MPTLocalization.message("mapHash", "count", targetIdentityDuplicateCount)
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
        local mapLocalFilename = getMapLocalFilename(entry, descriptor)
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
        return nil, MPTLocalization.message("sameSource")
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
    if not ok then return nil, plan end
    if expected ~= nil then return nil, err or MPTLocalization.message("importBackup") end
    return plan, err
end

function MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    return inspectImport(sourceFilename, targetFilename, nil, true)
end

function MPTSavegameImporter.execute(toolkit, plan)
    if toolkit == nil or plan == nil then
        return false, MPTLocalization.message("importPlan")
    end

    local activePath = toolkit.settings.placeablesConfigFilename
    local currentPlan, analyzeError = inspectImport(plan.sourceFilename, plan.targetFilename)
    if currentPlan == nil then return false, analyzeError end
    if not plansMatch(plan, currentPlan) then
        return false, MPTLocalization.message("importChanged")
    end
    if plan.missingCount == 0 then
        return true, {imported = 0, existing = plan.existingCount, backupFilename = nil}
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.targetFilename,
        revalidate = function()
            -- An active map may change while the backup is being written.
            if toolkit.settings.placeablesConfigFilename ~= activePath then
                return false, MPTLocalization.message("stale")
            end
            if activePath == plan.targetFilename then
                local sync = MPTValidation.scanPreplacedSynchronization({placeablesCache = plan.targetEntries})
                if not sync.isSynchronized then
                    return false, MPTLocalization.message("repairHint", "summary", MPTValidation.formatPreplacedSynchronizationSummary(sync))
                end
            end
            local files, err = inspectImport(plan.sourceFilename, plan.targetFilename, plan)
            if files == nil then return false, err end
            return true, files
        end,
        write = function(files, save)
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
                local saveResult = save(targetId)
                if saveResult == false then error(MPTLocalization.message("saveMapXml")) end
            end)
            MPTXmlTransaction.closeXml(sourceId)
            MPTXmlTransaction.closeXml(targetId)
            if not ok then return false, writeError end
            return true, plan.missingCount
        end,
        verify = function()
            local finalState, finalError = MPTXmlTransaction.readPlaceablesState(plan.targetFilename, "mptVerifySavegameImport")
            if finalState == nil then return false, finalError end
            if #finalState.entries ~= plan.targetCount + plan.missingCount then
                return false, MPTLocalization.message("importCount")
            end
            for index, entry in ipairs(plan.targetEntries) do
                if finalState.entries[index] == nil or finalState.entries[index].snapshot ~= entry.snapshot then
                    return false, MPTLocalization.message("importOther", "index", index - 1)
                end
            end
            for offset, entry in ipairs(plan.missingEntries) do
                local finalEntry = finalState.entries[plan.targetCount + offset]
                if finalEntry == nil or finalEntry.snapshot ~= entry.importedSnapshot then
                    return false, MPTLocalization.message("verifyImport", "id", tostring(entry.uniqueId))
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
