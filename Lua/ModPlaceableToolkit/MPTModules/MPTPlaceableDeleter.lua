-- Author: Morima79
-- Name: MPTPlaceableDeleter
-- Description: Safe deletion of selected map placeables
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableDeleter = {}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

local function encode(value)
    value = tostring(value or "")
    return tostring(#value) .. ":" .. value
end

local function readElementSnapshot(xmlId, path)
    local parts = {"element"}
    local attributes = {}
    local numAttributes = getXMLNumOfAttributes(xmlId, path) or 0
    for index = 0, numAttributes - 1 do
        local attributeName = getXMLAttributeName(xmlId, path, index)
        attributes[attributeName] = getXMLString(xmlId, path .. "#" .. attributeName)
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
        table.insert(parts, readElementSnapshot(xmlId, childPath))
    end
    return table.concat(parts, "|")
end

local function closeXml(xmlId)
    if xmlId ~= nil and xmlId ~= 0 then delete(xmlId) end
end

local function readState(filename, handleName)
    if isBlank(filename) or not fileExists(filename) then
        return nil, "Map placeables XML does not exist: " .. tostring(filename)
    end
    local xmlId = loadXMLFile(handleName, filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not load map placeables XML"
    end

    local ok, result = pcall(function()
        if not hasXMLProperty(xmlId, "placeables") then
            error("XML root 'placeables' is missing")
        end
        local state = {
            snapshot = readElementSnapshot(xmlId, "placeables"),
            entries = {},
            entriesByUniqueId = {}
        }
        local count = getXMLNumOfElements(xmlId, "placeables.placeable") or 0
        for index = 0, count - 1 do
            local key = string.format("placeables.placeable(%d)", index)
            local uniqueId = getXMLString(xmlId, key .. "#uniqueId")
            local entry = {
                index = index,
                key = key,
                uniqueId = uniqueId,
                modName = getXMLString(xmlId, key .. "#modName"),
                snapshot = readElementSnapshot(xmlId, key)
            }
            table.insert(state.entries, entry)
            if not isBlank(uniqueId) then
                state.entriesByUniqueId[uniqueId] = state.entriesByUniqueId[uniqueId] or {}
                table.insert(state.entriesByUniqueId[uniqueId], entry)
            end
        end
        return state
    end)
    closeXml(xmlId)
    if not ok then return nil, tostring(result) end
    return result, nil
end

function MPTPlaceableDeleter.analyze(filename, uniqueId)
    if isBlank(uniqueId) then
        return nil, "Selected placeable has no uniqueId"
    end
    local state, stateError = readState(filename, "mptAnalyzePlaceableDelete")
    if state == nil then return nil, stateError end
    local matches = state.entriesByUniqueId[uniqueId] or {}
    if #matches == 0 then
        return nil, "Selected uniqueId does not exist in the map XML"
    end
    if #matches > 1 then
        return nil, string.format("Selected uniqueId occurs %d times in the map XML", #matches)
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
    local ok, result = pcall(copyFile, backupFilename, filename, true)
    if not ok then return false, tostring(result) end
    if result == false or not fileExists(filename) then
        return false, "copyFile returned false"
    end
    return true, nil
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

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(plan.filename)
    if backupFilename == nil then
        return false, "Could not create map placeables XML backup: " .. tostring(backupError)
    end
    currentPlan, analyzeError = MPTPlaceableDeleter.analyze(plan.filename, plan.uniqueId)
    if currentPlan == nil or not planMatches(plan, currentPlan) then
        return false, analyzeError or "Map placeables XML changed after backup"
    end

    local xmlFile = XMLFile.load("mptDeleteSelectedPlaceable", plan.filename)
    if xmlFile == nil then
        return false, "Could not reopen map placeables XML after backup"
    end
    local writeOk, writeError = pcall(function()
        xmlFile:removeProperty(plan.targetEntry.key)
        xmlFile:save()
    end)
    xmlFile:delete()

    local function rollback(message)
        local restored, restoreError = MPTPlaceableDeleter.restoreBackup(backupFilename, plan.filename)
        if not restored then
            return false, string.format("%s; rollback failed: %s", message, tostring(restoreError))
        end
        return false, message .. "; the original map XML was restored"
    end
    if not writeOk then
        return rollback("Could not delete selected placeable: " .. tostring(writeError))
    end

    local finalState, finalError = readState(plan.filename, "mptVerifyPlaceableDelete")
    if finalState == nil then return rollback(finalError) end
    if #finalState.entries ~= plan.sourceCount - 1 then
        return rollback("Deleted map XML has an unexpected placeable count")
    end
    local finalIndex = 1
    for _, entry in ipairs(plan.entries) do
        if entry.index ~= plan.targetEntry.index then
            local finalEntry = finalState.entries[finalIndex]
            if finalEntry == nil or finalEntry.snapshot ~= entry.snapshot then
                return rollback(string.format("Map placeable %d changed during deletion", entry.index))
            end
            finalIndex = finalIndex + 1
        end
    end
    if finalState.entriesByUniqueId[plan.uniqueId] ~= nil then
        return rollback("Selected uniqueId still exists after deletion")
    end

    local dependencySummary = nil
    local dependencyError = nil
    if not isBlank(plan.targetEntry.modName) then
        if toolkit.CheckDependencies == nil then
            dependencyError = "Dependency update is not available"
        else
            local dependencyOk, dependencyResult = pcall(
                toolkit.CheckDependencies,
                toolkit,
                {suppressMessage = true}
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
        backupFilename = backupFilename,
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
