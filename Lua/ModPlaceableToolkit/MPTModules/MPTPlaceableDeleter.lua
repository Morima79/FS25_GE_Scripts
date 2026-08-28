-- Author: Morima79
-- Name: MPTPlaceableDeleter
-- Description: Safe deletion of selected map placeables
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableDeleter = {}

local isBlank = M79Utils.isBlank

local function readState(filename, handleName)
    return MPTXmlTransaction.readPlaceablesState(filename, handleName)
end

function MPTPlaceableDeleter.analyze(filename, uniqueId)
    if isBlank(uniqueId) then
        return nil, "Selected placeable has no uniqueId; add missing unique IDs and reload XML data before deleting"
    end
    local state, stateError = readState(filename, "mptAnalyzePlaceableDelete")
    if state == nil then return nil, stateError end
    local matches = state.entriesByUniqueId[uniqueId] or {}
    if #matches == 0 then
        return nil, "Selected uniqueId does not exist in the map XML; reload XML data and select the current entry"
    end
    if #matches > 1 then
        return nil, string.format("Selected uniqueId occurs %d times in the map XML; resolve the duplicates with Validate Data and reload XML data", #matches)
    end
    return {
        filename = filename,
        uniqueId = uniqueId,
        sourceSnapshot = state.snapshot,
        entries = state.entries,
        targetEntry = matches[1],
        sourceCount = #state.entries
    }, nil
end

function MPTPlaceableDeleter.restoreBackup(backupFilename, filename)
    return MPTXmlTransaction.restoreBackup(backupFilename, filename)
end

local function planMatches(expected, actual)
    return actual ~= nil
        and expected.filename == actual.filename
        and expected.uniqueId == actual.uniqueId
        and expected.sourceSnapshot == actual.sourceSnapshot
end

function MPTPlaceableDeleter.execute(toolkit, plan)
    if toolkit == nil or plan == nil then
        return false, "Placeable deletion plan is missing"
    end
    local currentPlan, analyzeError = MPTPlaceableDeleter.analyze(plan.filename, plan.uniqueId)
    if currentPlan == nil then return false, analyzeError end
    if not planMatches(plan, currentPlan) then
        return false, "Map placeables XML changed after the deletion preview"
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.filename,
        backupErrorPrefix = "Could not create map placeables XML backup: ",
        revalidate = function()
            local revalidatedPlan, revalidateError = MPTPlaceableDeleter.analyze(plan.filename, plan.uniqueId)
            if revalidatedPlan == nil or not planMatches(plan, revalidatedPlan) then
                return false, revalidateError or "Map placeables XML changed after backup"
            end
            return true, revalidatedPlan
        end,
        write = function()
            local xmlFile = XMLFile.load("mptDeleteSelectedPlaceable", plan.filename)
            if xmlFile == nil then
                return false, "Could not reopen map placeables XML after backup"
            end
            local ok, writeError = pcall(function()
                xmlFile:removeProperty(plan.targetEntry.key)
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, plan.targetEntry.index
        end,
        writeErrorPrefix = "Could not delete selected placeable: ",
        verify = function()
            local finalState, finalError = readState(plan.filename, "mptVerifyPlaceableDelete")
            if finalState == nil then return false, finalError end
            if #finalState.entries ~= plan.sourceCount - 1 then
                return false, "Deleted map XML has an unexpected placeable count"
            end
            local finalIndex = 1
            for _, entry in ipairs(plan.entries) do
                if entry.index ~= plan.targetEntry.index then
                    local finalEntry = finalState.entries[finalIndex]
                    if finalEntry == nil or finalEntry.snapshot ~= entry.snapshot then
                        return false, string.format("Map placeable %d changed during deletion", entry.index)
                    end
                    finalIndex = finalIndex + 1
                end
            end
            if finalState.entriesByUniqueId[plan.uniqueId] ~= nil then
                return false, "Selected uniqueId still exists after deletion"
            end
            return true, finalState
        end
    })
    if not transactionOk then return false, transaction end

    local dependencySummary = nil
    local dependencyError = nil
    if not isBlank(plan.targetEntry.modName) then
        if toolkit.CheckDependencies == nil then
            dependencyError = "Dependency update is not available"
        else
            local dependencyOk, dependencyResult = pcall(
                toolkit.CheckDependencies,
                toolkit,
                {
                    suppressMessage = true,
                    removableModNames = {[plan.targetEntry.modName] = true}
                }
            )
            if dependencyOk and dependencyResult ~= nil then
                dependencySummary = dependencyResult
            elseif dependencyOk then
                dependencyError = "Dependency update returned no result"
            else
                dependencyError = tostring(dependencyResult)
            end
        end
    end

    return true, {
        removed = 1,
        backupFilename = transaction.backupFilename,
        removedIndex = plan.targetEntry.index,
        dependencySummary = dependencySummary,
        dependencyError = dependencyError
    }
end

function MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
    if entry == nil or not entry.isPreplaced then return true, nil end
    local node = entry.sceneNode
    if node == nil or node == 0 or not entityExists(node) then
        return false, "Selected preplaced Scenegraph node is not available"
    end
    local ok, deleteError = pcall(delete, node)
    if not ok then return false, tostring(deleteError) end
    if entityExists(node) then return false, "Selected preplaced Scenegraph node still exists" end
    return true, nil
end
