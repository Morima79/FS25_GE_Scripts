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
        return nil, MPTLocalization.message("deleteMissingId")
    end
    local state, stateError = readState(filename, "mptAnalyzePlaceableDelete")
    if state == nil then return nil, stateError end
    local matches = state.entriesByUniqueId[uniqueId] or {}
    if #matches == 0 then
        return nil, MPTLocalization.message("idNotFound")
    end
    if #matches > 1 then
        return nil, MPTLocalization.message("idRepeated", "count", #matches)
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

local function planMatches(expected, actual)
    return actual ~= nil
        and expected.filename == actual.filename
        and expected.uniqueId == actual.uniqueId
        and expected.sourceSnapshot == actual.sourceSnapshot
end

function MPTPlaceableDeleter.execute(toolkit, plan, deferDependencies, sceneEntry)
    if toolkit == nil or plan == nil then
        return false, MPTLocalization.message("deletePlan")
    end
    local function verifyScene()
        if not plan.targetEntry.isPreplaced then return true end
        if toolkit.settings.placeablesConfigFilename ~= plan.filename then return false, MPTLocalization.message("deleteStale") end
        if sceneEntry then
            if sceneEntry.uniqueId ~= plan.uniqueId then return false, MPTLocalization.message("preplacedChanged") end
            return MPTPreviewIndex.checkTarget(sceneEntry)
        end
        -- XML-only deletion is reserved for a still orphaned entry.
        if MPTPreviewIndex.sceneById()[plan.uniqueId] then return false, MPTLocalization.message("preplacedChanged") end
        return true
    end
    local valid, reason = verifyScene()
    if not valid then return false, reason end
    local currentPlan, analyzeError = MPTPlaceableDeleter.analyze(plan.filename, plan.uniqueId)
    if currentPlan == nil then return false, analyzeError end
    if not planMatches(plan, currentPlan) then
        return false, MPTLocalization.message("deletePreviewChanged")
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.filename,
        removedIndices = {plan.targetEntry.index},
        revalidate = function()
            local safe, err = verifyScene()
            if not safe then return false, err end
            return MPTXmlTransaction.openVerifiedXml(plan.filename, currentPlan.sourceSnapshot,
                MPTLocalization.message("afterBackup"))
        end,
        write = function(xmlFile, save)
            return MPTXmlTransaction.writeVerifiedXml(xmlFile, save, function()
                xmlFile:removeProperty(plan.targetEntry.key)
                return plan.targetEntry.index
            end)
        end,
        verify = function()
            local finalState, finalError = readState(plan.filename, "mptVerifyPlaceableDelete")
            if finalState == nil then return false, finalError end
            if #finalState.entries ~= plan.sourceCount - 1 then
                return false, MPTLocalization.message("deleteCount")
            end
            local finalIndex = 1
            for _, entry in ipairs(plan.entries) do
                if entry.index ~= plan.targetEntry.index then
                    local finalEntry = finalState.entries[finalIndex]
                    if finalEntry == nil or finalEntry.snapshot ~= entry.snapshot then
                        return false, MPTLocalization.message("deleteOther", "index", entry.index)
                    end
                    finalIndex = finalIndex + 1
                end
            end
            if finalState.entriesByUniqueId[plan.uniqueId] ~= nil then
                return false, MPTLocalization.message("idRemains")
            end
            return true, finalState
        end
    })
    if not transactionOk then return false, transaction end

    local result = {
        removed = 1,
        backupFilename = transaction.backupFilename,
        removedIndex = plan.targetEntry.index
    }
    if not deferDependencies then MPTPlaceableDeleter.finishDependencies(toolkit, plan, result) end
    return true, result
end

function MPTPlaceableDeleter.finishDependencies(toolkit, plan, result)
    local name = MPTDependencies.modName(plan.targetEntry.modName, plan.targetEntry.filename)
    if not isBlank(name) then
        result.dependencySummary, result.dependencyError = MPTXmlTransaction.updateDependencies(
            toolkit, {[name] = true})
    end
end

function MPTPlaceableDeleter.checkSceneNode(entry)
    if not entry.isPreplaced then return true end
    local node = entry.sceneNode
    if node == nil or node == 0 or not entityExists(node) then
        return false, MPTLocalization.message("selectionMissingNode")
    end
    if isBlank(entry.uniqueId) or getUserAttribute(node, "onCreate") ~= "Placeable.onCreate"
        or getUserAttribute(node, "uniqueId") ~= entry.uniqueId then
        return false, MPTLocalization.message("preplacedChanged")
    end
    return MPTPreviewIndex.checkTarget(entry)
end

function MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
    if not entry.isPreplaced then return true end
    local valid, reason = MPTPlaceableDeleter.checkSceneNode(entry)
    if not valid then return false, reason end
    local node = entry.sceneNode
    local ok, deleteError = pcall(delete, node)
    if not ok then return false, tostring(deleteError) end
    if entityExists(node) then return false, MPTLocalization.message("nodeRemains") end
    return true, nil
end
