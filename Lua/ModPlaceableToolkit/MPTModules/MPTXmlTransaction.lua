-- Author: Morima79
-- Name: MPTXmlTransaction
-- Description: Shared snapshot, backup, rollback and verification workflow for placeables XML writes
-- Hide: yes
-- Version: 1.0.0

MPTXmlTransaction = {}

local isBlank = M79Utils.isBlank

-- Called after a successful XML edit. Dependency errors must not undo that edit.
function MPTXmlTransaction.updateDependencies(toolkit, removableModNames, errorPrefix)
    if toolkit.CheckDependencies == nil then return nil, MPTLocalization.message("noDependencyUpdate") end
    local ok, result, reason = pcall(toolkit.CheckDependencies, toolkit, {
        suppressMessage = true,
        removableModNames = removableModNames
    })
    if not ok then
        local message = tostring(result)
        if errorPrefix ~= nil then printError(errorPrefix .. message) end
        return nil, message
    end
    if result == nil then return nil, reason or MPTLocalization.message("noDependencyResult") end
    return result, nil
end

local function encode(value)
    value = tostring(value or "")
    return tostring(#value) .. ":" .. value
end

function MPTXmlTransaction.closeXml(xmlId)
    if xmlId ~= nil and xmlId ~= 0 then
        delete(xmlId)
    end
end

local function visitElementAttributes(xmlId, path, options, isRoot, visit, defaultValue)
    local numAttributes = getXMLNumOfAttributes(xmlId, path) or 0
    for index = 0, numAttributes - 1 do
        local attributeName = getXMLAttributeName(xmlId, path, index)
        if options.includeAttribute == nil or options.includeAttribute(attributeName, path, isRoot) then
            local value = getXMLString(xmlId, path .. "#" .. attributeName) or defaultValue
            if options.transformAttribute ~= nil then
                value = options.transformAttribute(attributeName, value, path, isRoot)
            end
            visit(attributeName, value)
        end
    end
    if options.addRootAttributes ~= nil and isRoot then
        for attributeName, value in pairs(options.addRootAttributes) do
            visit(attributeName, value)
        end
    end
end

function MPTXmlTransaction.copyXmlElement(sourceId, sourcePath, targetId, targetPath, options, isRoot)
    options = options or {}
    local text = getXMLString(sourceId, sourcePath)
    if text ~= nil then setXMLString(targetId, targetPath, text) end

    local hasAttributes = false
    local function copyAttribute(attributeName, value)
        setXMLString(targetId, targetPath .. "#" .. attributeName, value or "")
        hasAttributes = true
    end
    if isRoot ~= false and options.rootAttributeOrder ~= nil then
        local values, names = {}, {}
        visitElementAttributes(sourceId, sourcePath, options, true, function(name, value)
            values[name] = value
            table.insert(names, name)
        end, "")
        table.sort(names, options.rootAttributeOrder)
        for _, name in ipairs(names) do copyAttribute(name, values[name]) end
    else
        visitElementAttributes(sourceId, sourcePath, options, isRoot ~= false, copyAttribute, "")
    end

    local numChildren = getXMLNumOfChildren(sourceId, sourcePath) or 0
    if text == nil and not hasAttributes and numChildren == 0 then
        setXMLString(targetId, targetPath, "")
    end

    local childCounts = {}
    for index = 0, numChildren - 1 do
        local sourceChild = sourcePath .. ".*(" .. index .. ")"
        local childName = getXMLElementName(sourceId, sourceChild)
        local childIndex = childCounts[childName] or 0
        childCounts[childName] = childIndex + 1
        MPTXmlTransaction.copyXmlElement(
            sourceId,
            sourceChild,
            targetId,
            string.format("%s.%s(%d)", targetPath, childName, childIndex),
            options,
            false
        )
    end
end

function MPTXmlTransaction.readElementSnapshot(xmlId, path, options, isRoot, placeableSnapshots)
    options = options or {}
    local parts = {"element", encode(getXMLString(xmlId, path))}
    local attributes = {}
    visitElementAttributes(xmlId, path, options, isRoot == true, function(attributeName, value)
        attributes[attributeName] = value
    end)

    local attributeNames = {}
    for attributeName in pairs(attributes) do
        table.insert(attributeNames, attributeName)
    end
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
        local name = getXMLElementName(xmlId, childPath)
        local snapshot = MPTXmlTransaction.readElementSnapshot(xmlId, childPath, options, false)
        table.insert(parts, encode(name))
        table.insert(parts, snapshot)
        if placeableSnapshots ~= nil and name == "placeable" then
            table.insert(placeableSnapshots, snapshot)
        end
    end
    return table.concat(parts, "|")
end

local fenceAttributeRanks = {id = 1, start = 2, ["end"] = 3}

local function fenceAttributeLess(left, right)
    local leftRank = fenceAttributeRanks[left] or 4
    local rightRank = fenceAttributeRanks[right] or 4
    if leftRank ~= rightRank then return leftRank < rightRank end
    return left < right
end

local function fenceAttributesAreOrdered(xmlId, key)
    local previous
    for index = 0, (getXMLNumOfAttributes(xmlId, key) or 0) - 1 do
        local name = getXMLAttributeName(xmlId, key, index)
        if previous ~= nil and fenceAttributeLess(name, previous) then return false end
        previous = name
    end
    return true
end

-- Build the persisted layout in the transaction's model before writing the file.
function MPTXmlTransaction.orderFenceSegments(xmlId, root, fenceXml)
    local segmentCount = getXMLNumOfElements(xmlId, root) or 0
    local segments, snapshots = {}, {}
    local needsWrite = false
    for index = 1, segmentCount do
        local key = string.format("%s(%d)", root, index - 1)
        segments[index] = {
            id = getXMLString(xmlId, key .. "#id"),
            start = getXMLString(xmlId, key .. "#start"),
            ["end"] = getXMLString(xmlId, key .. "#end")
        }
        snapshots[index] = MPTXmlTransaction.readElementSnapshot(xmlId, key)
        needsWrite = needsWrite or not fenceAttributesAreOrdered(xmlId, key)
    end

    local result = {segments = {}, snapshots = {}, newIndexByOld = {}, positionChanged = false}
    for index, oldIndex in ipairs(MPTFencePreview.getSegmentWriteOrder(segments, fenceXml)) do
        result.newIndexByOld[oldIndex] = index
        result.segments[index] = segments[oldIndex]
        result.snapshots[index] = snapshots[oldIndex]
        result.positionChanged = result.positionChanged or index ~= oldIndex
    end
    if not (needsWrite or result.positionChanged) then return result end

    local stagingId = createXMLFile("mptFenceOrderStaging", "", "segments")
    if stagingId == nil or stagingId == 0 then error(MPTLocalization.message("stageXml")) end
    local ok, err = pcall(function()
        for oldIndex = 1, segmentCount do
            local newIndex = result.newIndexByOld[oldIndex]
            MPTXmlTransaction.copyXmlElement(
                xmlId, string.format("%s(%d)", root, oldIndex - 1),
                stagingId, string.format("segments.segment(%d)", newIndex - 1),
                {rootAttributeOrder = fenceAttributeLess}
            )
        end
        for index = segmentCount - 1, 0, -1 do
            removeXMLProperty(xmlId, string.format("%s(%d)", root, index))
        end
        for index = 0, segmentCount - 1 do
            MPTXmlTransaction.copyXmlElement(
                stagingId, string.format("segments.segment(%d)", index),
                xmlId, string.format("%s(%d)", root, index)
            )
        end
    end)
    MPTXmlTransaction.closeXml(stagingId)
    if not ok then error(err) end
    return result
end

function MPTXmlTransaction.verifyFenceOrder(xmlId, root, order)
    if (getXMLNumOfElements(xmlId, root) or 0) ~= #order.snapshots then
        return false, MPTLocalization.message("savedCount", "path", root)
    end
    for index, expected in ipairs(order.snapshots) do
        local key = string.format("%s(%d)", root, index - 1)
        if MPTXmlTransaction.readElementSnapshot(xmlId, key) ~= expected
            or not fenceAttributesAreOrdered(xmlId, key) then
            return false, MPTLocalization.message("savedSegment", "path", key)
        end
    end
    return true
end

local function checkSnapshot(xmlId, expected, changedMessage)
    local ok, snapshot = pcall(MPTXmlTransaction.readElementSnapshot, xmlId, "placeables")
    if not ok then return false, snapshot end
    if snapshot ~= expected then return false, changedMessage end
    return true
end

local function openFenceEdit(plan, changedMessage)
    local xmlId = loadXMLFile("mptFenceEdit", plan.filename)
    if xmlId == nil or xmlId == 0 then return false, MPTLocalization.message("loadObjectsXml", "path", plan.filename) end
    local valid, err = checkSnapshot(xmlId, plan.sourceSnapshot, changedMessage)
    if not valid then
        MPTXmlTransaction.closeXml(xmlId)
        return false, err
    end
    return true, xmlId
end

local function copyFenceSegments(sourceId, sourceRoot, targetId, targetRoot, count, offset)
    for index = 0, count - 1 do
        MPTXmlTransaction.copyXmlElement(sourceId, string.format("%s(%d)", sourceRoot, index),
            targetId, string.format("%s(%d)", targetRoot, offset + index))
    end
end

-- Stage complete subtrees outside the map XML before removing indexed siblings.
local function rebuildFenceSegments(xmlId, root, count, rebuild)
    local staged = createXMLFile("mptFenceEditSource", "", "segments")
    if staged == nil or staged == 0 then error(MPTLocalization.message("stageSegments")) end
    local ok, result, extra = pcall(function()
        copyFenceSegments(xmlId, root, staged, "segments.segment", count, 0)
        for index = count - 1, 0, -1 do
            removeXMLProperty(xmlId, string.format("%s(%d)", root, index))
        end
        return rebuild(staged)
    end)
    MPTXmlTransaction.closeXml(staged)
    if not ok then error(result) end
    return result, extra
end

function MPTXmlTransaction.executeFenceEdit(toolkit, plan, root, edit, verify, changedMessage)
    return MPTXmlTransaction.execute(toolkit, {
        filename = plan.filename,
        preflight = function()
            local ok, result = openFenceEdit(plan, changedMessage)
            if not ok then return false, result end
            MPTXmlTransaction.closeXml(result)
            return true
        end,
        -- Pass the verified handle directly to write. A conflict here must never
        -- trigger rollback over an external edit made during backup.
        revalidate = function() return openFenceEdit(plan, changedMessage) end,
        write = function(targetId, save)
            local ok, result = pcall(function()
                local gateIndex, foreignRoot = rebuildFenceSegments(targetId, root, plan.segmentCount, function(staged)
                    return edit(plan, staged, targetId)
                end)
                local order = MPTXmlTransaction.orderFenceSegments(
                    targetId, root, MPTFencePreview.getSegmentDesignFilename(plan.entry, plan.auxiliary)
                )
                local foreignOrder
                if foreignRoot ~= nil then
                    foreignOrder = MPTXmlTransaction.orderFenceSegments(targetId, foreignRoot)
                elseif gateIndex ~= nil then
                    gateIndex = order.newIndexByOld[gateIndex]
                end
                if save(targetId) == false then error(MPTLocalization.message("saveMapXml")) end
                return {order = order, foreignOrder = foreignOrder, gateSegmentIndex = gateIndex}
            end)
            MPTXmlTransaction.closeXml(targetId)
            return ok, result
        end,
        verify = function(_, _, result) return verify(plan, result) end,
    })
end

function MPTXmlTransaction.readFenceSegments(xmlId, root, readPayload)
    local segments = {}
    local count = getXMLNumOfElements(xmlId, root) or 0
    for index = 0, count - 1 do
        local key = string.format("%s(%d)", root, index)
        table.insert(segments, {
            id = getXMLString(xmlId, key .. "#id"),
            start = getXMLString(xmlId, key .. "#start"),
            ["end"] = getXMLString(xmlId, key .. "#end"),
            payload = readPayload and readPayload(xmlId, key) or nil
        })
    end
    return segments
end

-- The caller retains ownership of the open XML handle.
function MPTXmlTransaction.readOpenPlaceablesState(xmlId, filename, options)
    options = options or {}
    local ok, state = pcall(function()
        if not hasXMLProperty(xmlId, "placeables") then
            error(MPTLocalization.message("missingXmlRoot"))
        end
        local snapshots = {}
        local result = {
            filename = filename,
            snapshot = MPTXmlTransaction.readElementSnapshot(xmlId, "placeables", nil, false, snapshots),
            entries = {},
            entriesByUniqueId = {},
            missingUniqueIds = {},
            duplicateUniqueIds = {}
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
                filename = getXMLString(xmlId, key .. "#filename"),
                position = getXMLString(xmlId, key .. "#position"),
                rotation = getXMLString(xmlId, key .. "#rotation"),
                isPreplaced = getXMLBool(xmlId, key .. "#isPreplaced") == true,
                boughtWithFarmlandOverwrite = getXMLBool(xmlId, key .. "#boughtWithFarmlandOverwrite"),
                boughtWithFarmlandOverwriteExists = hasXMLProperty(xmlId, key .. "#boughtWithFarmlandOverwrite"),
                canBeDeletedOverwrite = getXMLBool(xmlId, key .. "#canBeDeletedOverwrite"),
                canBeDeletedOverwriteExists = hasXMLProperty(xmlId, key .. "#canBeDeletedOverwrite"),
                farmId = getXMLInt(xmlId, key .. "#farmId"),
                displayName = getXMLString(xmlId, key .. "#name"),
                nameL10nKey = getXMLString(xmlId, key .. "#nameL10nKey"),
                customImageFilename = getXMLString(xmlId, key .. ".customImage#filename"),
                customImageElementExists = hasXMLProperty(xmlId, key .. ".customImage"),
                snapshot = assert(snapshots[index + 1], MPTLocalization.message("noSnapshot"))
            }
            if options.entrySnapshotOptions ~= nil then
                entry.alternateSnapshot = MPTXmlTransaction.readElementSnapshot(
                    xmlId,
                    key,
                    options.entrySnapshotOptions,
                    true
                )
            end
            table.insert(result.entries, entry)
            if isBlank(uniqueId) then
                table.insert(result.missingUniqueIds, entry)
            else
                result.entriesByUniqueId[uniqueId] = result.entriesByUniqueId[uniqueId] or {}
                table.insert(result.entriesByUniqueId[uniqueId], entry)
                if #result.entriesByUniqueId[uniqueId] > 1 then
                    result.duplicateUniqueIds[uniqueId] = true
                end
            end
        end
        return result
    end)
    if not ok then
        return nil, MPTLocalization.message("inspectXml", "path", tostring(filename), "error", tostring(state))
    end
    return state, nil
end

function MPTXmlTransaction.openPlaceablesXml(filename, handleName)
    if isBlank(filename) or not fileExists(filename) then
        return nil, MPTLocalization.message("objectsMissing", "path", filename)
    end

    local xmlId = loadXMLFile(handleName, filename)
    if xmlId == nil or xmlId == 0 then
        return nil, MPTLocalization.message("loadObjectsXml", "path", filename)
    end

    if getXMLRootName(xmlId) ~= "placeables" then
        delete(xmlId)
        return nil, MPTLocalization.message("missingXmlRoot")
    end
    return xmlId
end

function MPTXmlTransaction.readPlaceablesState(filename, handleName, options)
    local xmlId, openError = MPTXmlTransaction.openPlaceablesXml(filename, handleName)
    if xmlId == nil then return nil, openError end
    local state, err = MPTXmlTransaction.readOpenPlaceablesState(xmlId, filename, options)
    MPTXmlTransaction.closeXml(xmlId)
    return state, err
end

-- The writer owns the file only after a successful post-backup comparison.
function MPTXmlTransaction.openVerifiedXml(filename, expected, changedMessage)
    local xmlFile = XMLFile.load("mptVerifiedPlaceables", filename)
    if xmlFile == nil then return false, MPTLocalization.message("reopenBackup") end
    local valid, err = checkSnapshot(xmlFile.handle, expected, changedMessage)
    if not valid then
        xmlFile:delete()
        return false, err
    end
    return true, xmlFile
end

function MPTXmlTransaction.writeVerifiedXml(xmlFile, save, edit)
    local ok, result = pcall(function()
        local value = edit()
        if save(xmlFile) == false then error(MPTLocalization.message("saveFalse")) end
        return value
    end)
    xmlFile:delete()
    return ok, result
end

function MPTXmlTransaction.convertToPreplaced(toolkit, filename, entry, uniqueId)
    if entry == nil or isBlank(entry.key) or isBlank(uniqueId) then
        return false, MPTLocalization.message("conversionData")
    end

    local targetKey = entry.key
    local function inspectTarget()
        local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptConvertPlaceableState")
        if state == nil then return nil, stateError end
        local target = state.entries[(tonumber(entry.index) or -1) + 1]
        if target == nil or target.key ~= entry.key then
            return nil, MPTLocalization.message("selectionGone")
        end
        if target.isPreplaced then
            return nil, MPTLocalization.message("selectionPlaced")
        end
        if target.filename ~= entry.filename or target.uniqueId ~= entry.uniqueId then
            return nil, MPTLocalization.message("selectionChanged")
        end
        local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(uniqueId)
        for _, candidate in ipairs(state.entries) do
            if candidate.key ~= target.key and not isBlank(candidate.uniqueId)
                and M79Utils.getPlaceableUniqueIdComparisonKey(candidate.uniqueId) == comparisonKey then
                return nil, MPTLocalization.message("convertedExists", "id", candidate.uniqueId)
            end
        end
        state.target = target
        return state, nil
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function()
            local state, stateError = inspectTarget()
            if state == nil then return false, stateError end
            return true, state
        end,
        revalidate = function(beforeState)
            return MPTXmlTransaction.openVerifiedXml(filename, beforeState.snapshot,
                MPTLocalization.message("objectsBackup"))
        end,
        write = function(xmlFile, save)
            return MPTXmlTransaction.writeVerifiedXml(xmlFile, save, function()
                local key = targetKey
                for _, attributePath in ipairs({"#modName", "#filename", "#position", "#rotation"}) do
                    local path = key .. attributePath
                    if xmlFile:hasProperty(path) then xmlFile:removeProperty(path) end
                end
                xmlFile:setBool(key .. "#isPreplaced", true)
                xmlFile:setString(key .. "#uniqueId", uniqueId)
                return {key = targetKey}
            end)
        end,
        verify = function(beforeState, _, writeResult)
            local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptVerifyConvertedPlaceable")
            if state == nil then return false, stateError end
            if #state.entries ~= #beforeState.entries then
                return false, MPTLocalization.message("convertedCount")
            end
            local targetIndex = beforeState.target.index + 1
            for index, beforeEntry in ipairs(beforeState.entries) do
                local afterEntry = state.entries[index]
                if index ~= targetIndex and afterEntry.snapshot ~= beforeEntry.snapshot then
                    return false, MPTLocalization.message("convertedOther")
                end
            end
            local converted = state.entries[targetIndex]
            if converted == nil
                or converted.key ~= writeResult.key
                or not converted.isPreplaced
                or converted.uniqueId ~= uniqueId
                or converted.filename ~= nil
                or converted.position ~= nil
                or converted.rotation ~= nil
                or converted.modName ~= nil then
                return false, MPTLocalization.message("verifyConversion")
            end
            return true, converted
        end
    })
    if not transactionOk then return false, transaction end
    return true, transaction
end

function MPTXmlTransaction.snapshotsMatch(expected, actual)
    if expected == nil or actual == nil or #expected ~= #actual then
        return false
    end
    for index, value in ipairs(expected) do
        if actual[index] ~= value then
            return false
        end
    end
    return true
end

-- Late scene recovery can only undo the last toolkit write to this file.
local lastWrite = {}
function MPTXmlTransaction.restoreBackup(backupFilename, targetFilename)
    if isBlank(backupFilename) or not fileExists(backupFilename) then
        return false, MPTLocalization.message("backupMissing", "path", backupFilename)
    end
    if type(copyFile) ~= "function" then
        return false, MPTLocalization.message("noCopyApi")
    end
    local guard = lastWrite[targetFilename]
    lastWrite[targetFilename] = nil
    if not guard or not guard.restore(targetFilename, backupFilename) then
        return false, MPTLocalization.message("unsafeRecovery", "path", backupFilename)
    end
    return true, nil
end

function MPTXmlTransaction.rollback(backupFilename, targetFilename, message)
    local restored, restoreError = MPTXmlTransaction.restoreBackup(backupFilename, targetFilename)
    if not restored then
        return false, MPTLocalization.message("rollbackFailed",
            "message", message,
            "error", restoreError,
            "backup", tostring(backupFilename))
    end
    return false, MPTLocalization.message("originalRestored", "reason", message)
end

local function callStage(callback, ...)
    local callOk, stageOk, result = pcall(callback, ...)
    if not callOk then
        return false, stageOk
    end
    if stageOk == false or stageOk == nil then
        return false, result or MPTLocalization.message("stageResult")
    end
    return true, result
end

function MPTXmlTransaction.execute(toolkit, spec)
    if toolkit == nil or spec == nil or isBlank(spec.filename) then
        return false, MPTLocalization.message("transactionConfig")
    end

    if toolkit.orderReloadRequired then return false, MPTLocalization.message("orderReload") end
    local beforeState = nil
    if spec.preflight ~= nil then
        local preflightOk, preflightResult = callStage(spec.preflight)
        if not preflightOk then
            return false, preflightResult
        end
        beforeState = preflightResult
    end

    local boundaries
    if spec.layoutEdit == "groups" or spec.layoutEdit == "order" then
        -- Only the staged layout writer may intentionally move boundaries.
        if not (spec.preflight and spec.revalidate and spec.verify and spec.recover) then
            return false, MPTLocalization.message("transactionConfig")
        end
    else
        local reason
        boundaries, reason = MPTPlaceableGroups.boundaries(spec.filename)
        if not boundaries then return false, reason end
        if spec.confirmGroups and not spec.confirmGroups(boundaries.groups or {}) then
            return false, MPTLocalization.message("groupMergeCancelled")
        end
    end

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(spec.filename)
    if backupFilename == nil then
        return false, MPTLocalization.message("backupFailed", "reason", backupError)
    end

    if boundaries and not MPTPlaceableGroups.matchesBoundaries(boundaries, spec.filename) then
        return false, MPTLocalization.message("groupStale")
    end
    local guard
    if not spec.recover then
        local reason
        guard, reason = MPTFileOperations.prepareWrite(spec.filename, backupFilename)
        if not guard then return false, reason end
    end
    local currentState = beforeState
    if spec.revalidate ~= nil then
        local revalidateOk, revalidateResult = callStage(spec.revalidate, beforeState, backupFilename)
        if not revalidateOk then
            return false, revalidateResult
        end
        currentState = revalidateResult
    end

    -- A guarded writer may encounter an external replacement. Never
    -- fall back to unconditional restore after guarded recovery fails.
    local function recover(message)
        if spec.recover then
            local ok, reason = pcall(spec.recover, backupFilename, message)
            if ok then return false, reason end
            return false, MPTLocalization.message("rollbackFailed",
                "message", message, "error", tostring(reason), "backup", backupFilename)
        end
        return MPTXmlTransaction.rollback(backupFilename, spec.filename, message)
    end

    lastWrite[spec.filename] = guard
    local writeOk, writeResult = callStage(spec.write, currentState, guard and guard.save)
    if not writeOk then
        return recover(MPTLocalization.message("writeFailed", "reason", writeResult))
    end

    if boundaries then
        local removed = spec.removedIndices or {}
        if not MPTPlaceableGroups.matchesBoundaries(boundaries, spec.filename, removed) then
            return recover(MPTLocalization.message("groupMismatch"))
        end
    end
    local verificationResult = nil
    if spec.verify ~= nil then
        local verifyOk
        verifyOk, verificationResult = callStage(spec.verify, beforeState, currentState, writeResult)
        if not verifyOk then
            return recover(verificationResult)
        end
    end

    return true, {
        backupFilename = backupFilename,
        beforeState = beforeState,
        currentState = currentState,
        writeResult = writeResult,
        verificationResult = verificationResult
    }
end

local function findPlaceableKey(xmlFile, entry, existingOnly, requireUniqueId)
    if not requireUniqueId and entry ~= nil and not isBlank(entry.key) and xmlFile:hasProperty(entry.key) then
        local keyUniqueId = xmlFile:getString(entry.key .. "#uniqueId")
        if isBlank(entry.uniqueId) or keyUniqueId == entry.uniqueId then
            return entry.key, false
        end
    end

    local foundKey = nil
    local matches = 0
    for _, key in xmlFile:iterator("placeables.placeable") do
        if xmlFile:getString(key .. "#uniqueId") == (entry ~= nil and entry.uniqueId or nil) then
            foundKey = key
            matches = matches + 1
        end
    end
    if matches > 1 then
        return nil, false, MPTLocalization.message("idAmbiguous", "id", entry.uniqueId)
    end
    if foundKey == nil and existingOnly then
        return nil, false, MPTLocalization.message("idEntryMissing", "id", entry and entry.uniqueId)
    end
    return foundKey, foundKey == nil, nil
end

local function verifyPatch(xml, key, change, afterWrite)
    local entry = change.entry
    if isBlank(entry.uniqueId) or xml:getString(key .. "#uniqueId") ~= entry.uniqueId
        or xml:getString(key .. "#filename") ~= entry.filename
        or xml:getString(key .. "#modName") ~= entry.modName
        or (xml:getBool(key .. "#isPreplaced") == true) ~= (entry.isPreplaced == true)
        or ((not afterWrite or change.metadataOnly) and
            (xml:getString(key .. "#position") ~= entry.position or xml:getString(key .. "#rotation") ~= entry.rotation)) then
        return false, MPTLocalization.message("identityChanged")
    end
    if not afterWrite and change.validateTarget then
        local valid, reason = change.validateTarget()
        if not valid then return false, reason end
    end
    local path = key .. ".customImage"
    for _, patch in ipairs(change.metadataFields) do
        if patch.field == "customImageFilename" and patch.value == nil and xml:hasProperty(path) then
            local id = xml.handle
            local count = getXMLNumOfAttributes(id, path)
            local value = getXMLString(id, path)
            if getXMLNumOfElements(id, path) ~= 1 or getXMLNumOfChildren(id, path) ~= 0
                or (value ~= nil and value ~= "")
                or (count ~= 0 and (count ~= 1 or getXMLAttributeName(id, path, 0) ~= "filename"))
                or xml:getString(path .. "#filename") ~= entry.xmlMetadata.customImageFilename then
                return false, MPTLocalization.message("unsafeImage")
            end
        end
    end
    return true
end

function MPTXmlTransaction.verifyPlaceableChanges(xmlFile, changes)
    local identities
    for _, change in ipairs(changes or {}) do
        local entry = change.entry
        local key, _, keyError = findPlaceableKey(xmlFile, entry, true, change.requireUniqueId)
        if key == nil then return false, keyError end
        if change.metadataFields then
            if not identities then
                identities = {}
                for _, candidate in xmlFile:iterator("placeables.placeable") do
                    local id = M79Utils.getPlaceableUniqueIdComparisonKey(xmlFile:getString(candidate .. "#uniqueId"))
                    identities[id] = (identities[id] or 0) + 1
                end
            end
            if identities[M79Utils.getPlaceableUniqueIdComparisonKey(entry.uniqueId)] ~= 1 then
                return false, MPTLocalization.message("identityAmbiguous")
            end
            local valid, reason = verifyPatch(xmlFile, key, change, false)
            if not valid then return false, reason end
        end
        if entry.position ~= nil and xmlFile:getString(key .. "#position") ~= entry.position then
            return false, MPTLocalization.message("externalPosition", "id", entry.runtimeKey)
        end
        if entry.rotation ~= nil and xmlFile:getString(key .. "#rotation") ~= entry.rotation then
            return false, MPTLocalization.message("externalRotation", "id", entry.runtimeKey)
        end
        local metadataMatches, metadataField = MPTPlaceableMetadata.matchesXmlEntry(xmlFile, key, entry)
        if not metadataMatches then
            return false, MPTLocalization.message("externalMetadata", "id", tostring(entry.runtimeKey), "field", tostring(metadataField))
        end
    end
    return true, nil
end

function MPTXmlTransaction.applyPlaceableChanges(xmlFile, changes)
    local savedTransforms = 0
    local savedMetadata = 0
    for _, change in ipairs(changes or {}) do
        local key, isNew, keyError = findPlaceableKey(
            xmlFile, change.entry or change.attrs, change.existingOnly ~= false, change.requireUniqueId
        )
        if key == nil and not isNew then return false, keyError end
        if isNew then
            local attrs = change.attrs
            key = string.format("placeables.placeable(%d)", xmlFile:getNumOfElements("placeables.placeable"))
            xmlFile:setString(key .. "#modName", attrs.modName)
            xmlFile:setString(key .. "#filename", attrs.filename)
            xmlFile:setString(key .. "#uniqueId", attrs.uniqueId)
        end

        local attrs = change.attrs
        local normalizedPosition = nil
        local normalizedRotation = nil
        local transformChanged = false
        if not change.metadataOnly then
            normalizedPosition = M79Utils.normalizePosition(attrs.position)
            normalizedRotation = M79Utils.normalizeRotation(attrs.rotation)
            if normalizedPosition == nil or normalizedRotation == nil then
                return false, MPTLocalization.message("invalidVector")
            end
            local currentPosition = M79Utils.normalizePosition(xmlFile:getString(key .. "#position"))
            local currentRotation = M79Utils.normalizeRotation(xmlFile:getString(key .. "#rotation"))
            transformChanged = isNew or currentPosition ~= normalizedPosition or currentRotation ~= normalizedRotation
            if transformChanged then
                xmlFile:setString(key .. "#position", normalizedPosition)
                xmlFile:setString(key .. "#rotation", normalizedRotation)
                savedTransforms = savedTransforms + 1
            end
        end
        local metadataChanged = false
        if isNew or change.syncMetadata then
            if change.metadataFields then
                for _, patch in ipairs(change.metadataFields) do
                    if MPTPlaceableMetadata.writeXmlField(xmlFile, key, patch.field, patch.value) then
                        metadataChanged = true
                    end
                end
            else
                metadataChanged = MPTPlaceableMetadata.writeXml(xmlFile, key, attrs)
            end
        end
        if metadataChanged then savedMetadata = savedMetadata + 1 end
        change.xmlKey = key
        change.persistedPosition = normalizedPosition
        change.persistedRotation = normalizedRotation
    end
    return true, {transforms = savedTransforms, metadata = savedMetadata}
end

function MPTXmlTransaction.normalizeTransforms(xmlFile)
    local normalizedEntryCount = 0
    for _, key in xmlFile:iterator("placeables.placeable") do
        local positionPath = key .. "#position"
        local rotationPath = key .. "#rotation"
        local currentPosition = xmlFile:getString(positionPath)
        local currentRotation = xmlFile:getString(rotationPath)
        local formattedPosition = M79Utils.normalizePosition(currentPosition)
        local formattedRotation = M79Utils.normalizeRotation(currentRotation)
        if formattedPosition ~= nil and formattedRotation ~= nil
            and (currentPosition ~= formattedPosition or currentRotation ~= formattedRotation) then
            xmlFile:setString(positionPath, formattedPosition)
            xmlFile:setString(rotationPath, formattedRotation)
            normalizedEntryCount = normalizedEntryCount + 1
        end
    end
    return normalizedEntryCount
end

local function getUniqueStateEntry(state, uniqueId)
    local matches = state ~= nil and state.entriesByUniqueId[uniqueId] or nil
    if matches == nil or #matches == 0 then
        return nil, MPTLocalization.message("idEntryMissing", "id", uniqueId)
    end
    if #matches ~= 1 then
        return nil, MPTLocalization.message("idAmbiguous", "id", uniqueId)
    end
    return matches[1], nil
end

local function verifyPreplacedState(filename, handleName, verify)
    local xmlFile = XMLFile.load(handleName, filename)
    if xmlFile == nil then return false, MPTLocalization.message("verifyPlaced") end
    local state, err = MPTXmlTransaction.readOpenPlaceablesState(xmlFile.handle, filename)
    if state == nil then
        xmlFile:delete()
        return false, err
    end
    local ok, valid, result = pcall(verify, state, xmlFile)
    xmlFile:delete()
    if not ok then return false, valid end
    return valid, result
end

function MPTXmlTransaction.savePreplacedMetadata(toolkit, filename, entry, values)
    local valid, reason = MPTPreviewIndex.checkTarget(entry)
    if not valid then return false, reason end
    local function validate(state)
        local current, currentError = getUniqueStateEntry(state, entry.uniqueId)
        if current == nil then return false, currentError end
        if not current.isPreplaced then return false, MPTLocalization.message("notPlaced") end
        return true, {state = state, entry = current}
    end

    local initial, initialError = MPTXmlTransaction.readPlaceablesState(filename, "mptPreplacedMetadataBefore")
    if initial == nil then return false, initialError end
    local currentOk, current = validate(initial)
    if not currentOk then return false, current end
    if not MPTPlaceableMetadata.valuesDifferFromEntry(current.entry, values) then
        return true, {changed = false, backupFilename = nil}
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function()
            return true, current
        end,
        revalidate = function(beforeState)
            local safe, err = MPTPreviewIndex.checkTarget(entry)
            if not safe then return false, err end
            return MPTXmlTransaction.openVerifiedXml(filename, beforeState.state.snapshot,
                MPTLocalization.message("placedBackup"))
        end,
        write = function(xmlFile, save)
            return MPTXmlTransaction.writeVerifiedXml(xmlFile, save, function()
                MPTPlaceableMetadata.writeXml(xmlFile, current.entry.key, values)
                return current.entry.key
            end)
        end,
        verify = function(beforeState)
            return verifyPreplacedState(filename, "mptPreplacedMetadataAfter", function(state, verifyFile)
                local valid, final = validate(state)
                if not valid then return false, final end
                if final.entry.position ~= beforeState.entry.position or final.entry.rotation ~= beforeState.entry.rotation then
                    return false, MPTLocalization.message("placedTransform")
                end
                local metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(verifyFile, final.entry.key, values)
                if not metadataOk then
                    return false, MPTLocalization.message("verifyField", "field", metadataField)
                end
                if #final.state.entries ~= #beforeState.state.entries then
                    return false, MPTLocalization.message("placedCount")
                end
                for index, beforeEntry in ipairs(beforeState.state.entries) do
                    if beforeEntry.uniqueId ~= entry.uniqueId and final.state.entries[index].snapshot ~= beforeEntry.snapshot then
                        return false, MPTLocalization.message("placedOther", "index", index - 1)
                    end
                end
                return true, final
            end)
        end
    })
    if not transactionOk then return false, transaction end
    return true, {changed = true, backupFilename = transaction.backupFilename}
end

local function cachedEntryStillMatches(xmlFile, entry)
    if entry == nil or isBlank(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, MPTLocalization.message("xmlGone", "path", entry and entry.key)
    end
    if not isBlank(xmlFile:getString(entry.key .. "#uniqueId")) then
        return false, MPTLocalization.message("xmlHasId", "path", entry.key)
    end
    for _, attribute in ipairs({"filename", "position", "rotation"}) do
        if xmlFile:getString(entry.key .. "#" .. attribute) ~= entry[attribute] then
            return false, MPTLocalization.message("xmlChanged", "path", entry.key, "attribute", attribute)
        end
    end
    return true, nil
end

function MPTXmlTransaction.addMissingUniqueIds(toolkit, filename, entries)
    entries = entries or {}
    if #entries == 0 then return true, {added = 0, backupFilename = nil} end
    local assignedIds = {}
    local function verifyEntries(handleName, expectAssigned, keepOpen)
        local xmlFile = XMLFile.load(handleName, filename)
        if xmlFile == nil then return false, MPTLocalization.message("loadMap") end
        for index, entry in ipairs(entries) do
            local matches, matchError
            if expectAssigned then
                matches = xmlFile:getString(entry.key .. "#uniqueId") == assignedIds[index]
                matchError = MPTLocalization.message("verifyGenerated", "path", entry.key)
            else
                matches, matchError = cachedEntryStillMatches(xmlFile, entry)
            end
            if not matches then
                xmlFile:delete()
                return false, matchError
            end
        end
        if keepOpen then return true, xmlFile end
        xmlFile:delete()
        return true, true
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function() return verifyEntries("mptVerifyMissingUniqueIdsBefore", false) end,
        revalidate = function() return verifyEntries("mptVerifyMissingUniqueIdsAfterBackup", false, true) end,
        write = function(xmlFile, save)
            return MPTXmlTransaction.writeVerifiedXml(xmlFile, save, function()
                local existingUniqueIds = {}
                for _, key in xmlFile:iterator("placeables.placeable") do
                    local uniqueId = xmlFile:getString(key .. "#uniqueId")
                    if not isBlank(uniqueId) then existingUniqueIds[uniqueId] = true end
                end
                for index, entry in ipairs(entries) do
                    -- Earlier assignments in this batch may have touched this key.
                    local matches, matchError = cachedEntryStillMatches(xmlFile, entry)
                    if not matches then error(matchError) end
                    local identity = table.concat({entry.filename or "", entry.position or "", entry.rotation or "", entry.key}, "|")
                    local uniqueId = Utils.getUniqueId(identity, existingUniqueIds, "placeable")
                    xmlFile:setString(entry.key .. "#uniqueId", uniqueId)
                    existingUniqueIds[uniqueId] = true
                    assignedIds[index] = uniqueId
                end
                return assignedIds
            end)
        end,
        verify = function()
            return verifyEntries("mptVerifyMissingUniqueIdsResult", true)
        end
    })
    if not transactionOk then return false, transaction end
    return true, {added = #entries, backupFilename = transaction.backupFilename, uniqueIds = assignedIds}
end

function MPTXmlTransaction.appendPreplacedEntries(toolkit, filename, entries)
    entries = entries or {}
    if #entries == 0 then return true, {added = 0, backupFilename = nil} end
    local requests = {}
    for _, entry in ipairs(entries) do
        if type(entry) == "table" then
            table.insert(requests, {
                uniqueId = entry.uniqueId,
                values = entry.values
            })
        else
            table.insert(requests, {uniqueId = entry})
        end
    end
    local beforeCount = 0
    local function inspect(handleName)
        local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, handleName)
        if state == nil then return false, stateError end
        local requestedUniqueIds = {}
        for _, request in ipairs(requests) do
            if isBlank(request.uniqueId) then
                return false, MPTLocalization.message("appendId")
            end
            if requestedUniqueIds[request.uniqueId] then
                return false, MPTLocalization.message("requestedTwice", "id", request.uniqueId)
            end
            requestedUniqueIds[request.uniqueId] = true
            if state.entriesByUniqueId[request.uniqueId] ~= nil then
                return false, MPTLocalization.message("placedExists", "id", request.uniqueId)
            end
        end
        return true, state
    end
    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function()
            local valid, state = inspect("mptAppendPreplacedBefore")
            if valid then beforeCount = #state.entries end
            return valid, state
        end,
        revalidate = function(beforeState)
            return MPTXmlTransaction.openVerifiedXml(filename, beforeState.snapshot,
                MPTLocalization.message("changedDuringBackup"))
        end,
        write = function(xmlFile, save)
            return MPTXmlTransaction.writeVerifiedXml(xmlFile, save, function()
                for offset, request in ipairs(requests) do
                    local key = string.format("placeables.placeable(%d)", beforeCount + offset - 1)
                    xmlFile:setBool(key .. "#isPreplaced", true)
                    xmlFile:setString(key .. "#uniqueId", request.uniqueId)
                    if request.values ~= nil then
                        MPTPlaceableMetadata.writeXml(xmlFile, key, request.values)
                    end
                end
                return #requests
            end)
        end,
        verify = function(beforeState)
            return verifyPreplacedState(filename, "mptAppendPreplacedResult", function(state, verifyFile)
                if #state.entries ~= beforeCount + #requests then return false, MPTLocalization.message("appendPlacedCount") end
                for index, beforeEntry in ipairs(beforeState.entries) do
                    if state.entries[index] == nil or state.entries[index].snapshot ~= beforeEntry.snapshot then
                        return false, MPTLocalization.message("appendPlacedOther", "index", index - 1)
                    end
                end
                for _, request in ipairs(requests) do
                    local entryValue, entryError = getUniqueStateEntry(state, request.uniqueId)
                    if entryValue == nil then
                        return false, entryError
                    end
                    if not entryValue.isPreplaced
                        or entryValue.modName ~= nil
                        or entryValue.filename ~= nil
                        or entryValue.position ~= nil
                        or entryValue.rotation ~= nil then
                        return false, MPTLocalization.message("verifyAppend", "id", request.uniqueId)
                    end
                    if request.values ~= nil then
                        local metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(
                            verifyFile,
                            entryValue.key,
                            request.values
                        )
                        if not metadataOk then
                            return false, MPTLocalization.message("verifyAppendMeta", "id", tostring(request.uniqueId), "error", tostring(metadataField))
                        end
                    end
                end
                return true, state
            end)
        end
    })
    if not transactionOk then return false, transaction end
    return true, {added = #requests, backupFilename = transaction.backupFilename}
end

local function inspectFencePlaceableMerges(xmlId, filename, requests)
    local state, stateError = MPTXmlTransaction.readOpenPlaceablesState(xmlId, filename, {})
    if state == nil then return nil, stateError end

    local usedUniqueIds = {}
    local merges = {}
    local ok, inspectError = pcall(function()
        for _, request in ipairs(requests or {}) do
            local targetEntry = request.targetEntry
            local sourceEntry = request.sourceEntry
            local targetUniqueId = targetEntry ~= nil and targetEntry.uniqueId or nil
            local sourceUniqueId = sourceEntry ~= nil and sourceEntry.uniqueId or nil
            if isBlank(targetUniqueId) or isBlank(sourceUniqueId) then
                error(MPTLocalization.message("mergeIds"))
            end
            if targetUniqueId == sourceUniqueId then
                error(MPTLocalization.message("mergeSelf"))
            end
            local sourcePlacement = request.sourcePlacement or "append"
            if sourcePlacement ~= "append" and sourcePlacement ~= "prepend" then
                error(MPTLocalization.message("mergePlacement"))
            end
            if usedUniqueIds[targetUniqueId] or usedUniqueIds[sourceUniqueId] then
                error(MPTLocalization.message("mergeMultiple"))
            end

            local targetMatches = state.entriesByUniqueId[targetUniqueId] or {}
            local sourceMatches = state.entriesByUniqueId[sourceUniqueId] or {}
            if #targetMatches ~= 1 or #sourceMatches ~= 1 then
                error(MPTLocalization.message("mergeIdentity"))
            end
            local target = targetMatches[1]
            local source = sourceMatches[1]
            if target.filename ~= targetEntry.filename or target.modName ~= targetEntry.modName
                or source.filename ~= sourceEntry.filename or source.modName ~= sourceEntry.modName then
                error(MPTLocalization.message("mergeSource"))
            end

            local targetRoot = M79Utils.getFenceSegmentRoot(target.key, false)
            local sourceRoot = M79Utils.getFenceSegmentRoot(source.key, false)
            local targetSegmentCount = getXMLNumOfElements(xmlId, targetRoot) or 0
            local sourceSegmentCount = getXMLNumOfElements(xmlId, sourceRoot) or 0
            if targetSegmentCount < 1 or sourceSegmentCount < 1 then
                error(MPTLocalization.message("mergeNormal"))
            end
            if targetSegmentCount ~= #(targetEntry.fenceSegments or {})
                or sourceSegmentCount ~= #(sourceEntry.fenceSegments or {}) then
                error(MPTLocalization.message("mergeSegments"))
            end

            usedUniqueIds[targetUniqueId] = true
            usedUniqueIds[sourceUniqueId] = true
            table.insert(merges, {
                targetUniqueId = targetUniqueId,
                sourceUniqueId = sourceUniqueId,
                targetRuntimeKey = targetEntry.runtimeKey,
                sourceRuntimeKey = sourceEntry.runtimeKey,
                targetIndex = target.index,
                sourceIndex = source.index,
                targetKey = target.key,
                sourceKey = source.key,
                targetSegmentCount = targetSegmentCount,
                sourceSegmentCount = sourceSegmentCount,
                sourcePlacement = sourcePlacement,
                fenceXml = targetEntry.resolvedXmlFilename
            })
        end
    end)
    if not ok then return nil, inspectError end

    local removed, retained, removals = {}, {}, {}
    for _, merge in ipairs(merges) do
        removed[merge.sourceIndex] = merge
        retained[merge.targetIndex] = merge
    end
    local unrelatedSnapshots, unrelatedIndices = {}, {}
    for _, entry in ipairs(state.entries) do
        local target = retained[entry.index]
        if removed[entry.index] then
            table.insert(removals, removed[entry.index].sourceKey)
        elseif target then
            target.finalIndex = entry.index - #removals
        else
            table.insert(unrelatedSnapshots, entry.snapshot)
            unrelatedIndices[entry.key] = #unrelatedSnapshots
        end
    end
    return {
        filename = filename,
        sourceSnapshot = state.snapshot,
        merges = merges,
        removals = removals,
        expectedEntryCount = #state.entries - #merges,
        participatingUniqueIds = usedUniqueIds,
        unrelatedSnapshots = unrelatedSnapshots,
        unrelatedIndices = unrelatedIndices
    }, nil
end

local function applyFencePlaceableMerges(xmlId, plan)
    if plan == nil or #plan.merges == 0 then return {} end

    local results = {}
    results.expectedEntryCount = plan.expectedEntryCount
    results.participatingUniqueIds = plan.participatingUniqueIds
    results.unrelatedSnapshots = plan.unrelatedSnapshots
    for _, merge in ipairs(plan.merges) do
        local targetRoot = M79Utils.getFenceSegmentRoot(merge.targetKey, false)
        local sourceRoot = M79Utils.getFenceSegmentRoot(merge.sourceKey, false)
        if merge.sourcePlacement == "prepend" then
            rebuildFenceSegments(xmlId, targetRoot, merge.targetSegmentCount, function(staged)
                copyFenceSegments(xmlId, sourceRoot, xmlId, targetRoot, merge.sourceSegmentCount, 0)
                copyFenceSegments(staged, "segments.segment", xmlId, targetRoot, merge.targetSegmentCount, merge.sourceSegmentCount)
            end)
        else
            copyFenceSegments(xmlId, sourceRoot, xmlId, targetRoot, merge.sourceSegmentCount, merge.targetSegmentCount)
        end

        local order = MPTXmlTransaction.orderFenceSegments(xmlId, targetRoot, merge.fenceXml)
        local index = merge.finalIndex
        table.insert(results, {
            targetUniqueId = merge.targetUniqueId,
            sourceUniqueId = merge.sourceUniqueId,
            targetRuntimeKey = merge.targetRuntimeKey,
            sourceRuntimeKey = merge.sourceRuntimeKey,
            targetSegmentCount = merge.targetSegmentCount,
            sourceSegmentCount = merge.sourceSegmentCount,
            sourcePlacement = merge.sourcePlacement,
            segmentRoot = M79Utils.getFenceSegmentRoot(string.format("placeables.placeable(%d)", index), false),
            order = order,
            newIndexByOld = order.newIndexByOld
        })
    end

    for index = #plan.removals, 1, -1 do removeXMLProperty(xmlId, plan.removals[index]) end
    return results
end

local function verifyMergedFencePlaceables(xmlId, merges)
    if #(merges or {}) == 0 then return true end
    local ok, verifyError = pcall(function()
        local entriesByUniqueId = {}
        local unrelatedSnapshots = {}
        local entryCount = getXMLNumOfElements(xmlId, "placeables.placeable") or 0
        if entryCount ~= merges.expectedEntryCount then
            error(MPTLocalization.message("mergeCount"))
        end
        for index = 0, entryCount - 1 do
            local key = string.format("placeables.placeable(%d)", index)
            local uniqueId = getXMLString(xmlId, key .. "#uniqueId")
            if not isBlank(uniqueId) then
                entriesByUniqueId[uniqueId] = entriesByUniqueId[uniqueId] or {}
                table.insert(entriesByUniqueId[uniqueId], key)
            end
            if not merges.participatingUniqueIds[uniqueId] then
                table.insert(unrelatedSnapshots, MPTXmlTransaction.readElementSnapshot(xmlId, key))
            end
        end
        if #unrelatedSnapshots ~= #(merges.unrelatedSnapshots or {}) then
            error(MPTLocalization.message("mergeOtherCount"))
        end
        for index, expectedSnapshot in ipairs(merges.unrelatedSnapshots or {}) do
            if unrelatedSnapshots[index] ~= expectedSnapshot then
                error(MPTLocalization.message("mergeOther", "index", index - 1))
            end
        end

        for _, merge in ipairs(merges or {}) do
            if #(entriesByUniqueId[merge.sourceUniqueId] or {}) ~= 0 then
                error(MPTLocalization.message("mergeSourceRemains"))
            end
            local targetKeys = entriesByUniqueId[merge.targetUniqueId] or {}
            if #targetKeys ~= 1 then
                error(MPTLocalization.message("mergeTarget"))
            end
            if merge.segmentRoot ~= M79Utils.getFenceSegmentRoot(targetKeys[1], false) then
                error(MPTLocalization.message("mergeIndex"))
            end
            local verified, verifyError = MPTXmlTransaction.verifyFenceOrder(xmlId, merge.segmentRoot, merge.order)
            if not verified then error(verifyError) end
        end
    end)
    if not ok then return false, verifyError end
    return true, nil
end

local function verifyFenceEntryIdentity(xmlFile, entry)
    if entry == nil or isBlank(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, MPTLocalization.message("cacheGone")
    end
    if not isBlank(entry.uniqueId) then
        if xmlFile:getString(entry.key .. "#uniqueId") ~= entry.uniqueId then
            return false, MPTLocalization.message("cacheId")
        end
        return true, nil
    end
    for _, attribute in ipairs({"filename", "position", "rotation"}) do
        local expected = entry[attribute]
        if not isBlank(expected) and xmlFile:getString(entry.key .. "#" .. attribute) ~= expected then
            return false, MPTLocalization.message("cacheMismatch", "field", attribute)
        end
    end
    return true, nil
end

local function verifyFenceSegmentInsertions(xmlFile, group, persisted)
    for _, insertion in ipairs(group.segmentInsertions or {}) do
        local segmentIndex = tonumber(insertion.segmentIndex)
        local beforeGateIndex = tonumber(insertion.beforeGateSegmentIndex)
        local afterGateIndex = tonumber(insertion.afterGateSegmentIndex)
        if segmentIndex == nil or beforeGateIndex == nil or afterGateIndex == nil then
            return false, MPTLocalization.message("fillIncomplete", "id", group.entry.runtimeKey)
        end
        local segmentRoot = M79Utils.getFenceSegmentRoot(group.entry.key, false)
        local insertionKey = string.format("%s(%d)", segmentRoot, segmentIndex - 1)
        local beforeGateKey = string.format("%s(%d)", segmentRoot, beforeGateIndex - 1)
        local afterGateKey = string.format("%s(%d)", segmentRoot, afterGateIndex - 1)
        if persisted then
            if not xmlFile:hasProperty(insertionKey)
                or xmlFile:getString(insertionKey .. "#id") ~= insertion.segmentId
                or xmlFile:getString(insertionKey .. "#start") ~= insertion.start
                or xmlFile:getString(insertionKey .. "#end") ~= insertion["end"] then
                return false, MPTLocalization.message("verifyFill", "id", group.entry.runtimeKey)
            end
            if xmlFile:getString(beforeGateKey .. "#end") ~= insertion.start
                or xmlFile:getString(afterGateKey .. "#start") ~= insertion["end"] then
                return false, MPTLocalization.message("fillDisconnected", "id", group.entry.runtimeKey)
            end
        else
            if xmlFile:hasProperty(insertionKey) then
                return false, MPTLocalization.message("externalCount", "id", group.entry.runtimeKey)
            end
            if xmlFile:getString(beforeGateKey .. "#id") ~= insertion.beforeGateId
                or xmlFile:getString(beforeGateKey .. "#end") ~= insertion.beforeXmlPosition
                or xmlFile:getString(afterGateKey .. "#id") ~= insertion.afterGateId
                or xmlFile:getString(afterGateKey .. "#start") ~= insertion.afterXmlPosition then
                return false, MPTLocalization.message("externalGate", "id", group.entry.runtimeKey)
            end
        end
    end
    return true, nil
end

local function getFenceRemovalIndices(group)
    local indices = {}
    for _, removal in ipairs(group.segmentRemovals or {}) do
        local segmentIndex = tonumber(removal.segmentIndex)
        if segmentIndex ~= nil then indices[segmentIndex] = true end
    end
    return indices
end

local function mapFenceSegmentIndexAfterRemovals(group, segmentIndex)
    local mappedIndex = segmentIndex
    for _, removal in ipairs(group.segmentRemovals or {}) do
        local removedIndex = tonumber(removal.segmentIndex)
        if removedIndex ~= nil and removedIndex < segmentIndex then mappedIndex = mappedIndex - 1 end
    end
    return mappedIndex
end

local function verifyFenceSegmentRemovals(xmlFile, group, persisted)
    local segmentRoot = M79Utils.getFenceSegmentRoot(group.entry.key, false)
    local expectedCount = persisted
        and (#(group.entry.fenceSegments or {}) - #(group.segmentRemovals or {}))
        or (#(group.entry.fenceSegments or {}) - #(group.segmentInsertions or {}))
    if xmlFile:getNumOfElements(segmentRoot) ~= expectedCount then
        return false, MPTLocalization.message("verifyFillCount", "id", group.entry.runtimeKey)
    end
    for _, removal in ipairs(group.segmentRemovals or {}) do
        local segmentIndex = tonumber(removal.segmentIndex)
        local beforeGateIndex = tonumber(removal.beforeGateSegmentIndex)
        local afterGateIndex = tonumber(removal.afterGateSegmentIndex)
        if segmentIndex == nil or beforeGateIndex == nil or afterGateIndex == nil then
            return false, MPTLocalization.message("removeIncomplete", "id", group.entry.runtimeKey)
        end
        if persisted then
            local mappedBeforeGateIndex = mapFenceSegmentIndexAfterRemovals(group, beforeGateIndex)
            local mappedAfterGateIndex = mapFenceSegmentIndexAfterRemovals(group, afterGateIndex)
            local beforeGateKey = string.format("%s(%d)", segmentRoot, mappedBeforeGateIndex - 1)
            local afterGateKey = string.format("%s(%d)", segmentRoot, mappedAfterGateIndex - 1)
            if xmlFile:getString(beforeGateKey .. "#id") ~= removal.beforeGateId
                or xmlFile:getString(afterGateKey .. "#id") ~= removal.afterGateId
                or xmlFile:getString(beforeGateKey .. "#end") ~= removal.joinedPosition
                or xmlFile:getString(afterGateKey .. "#start") ~= removal.joinedPosition then
                return false, MPTLocalization.message("removeDisconnected", "id", group.entry.runtimeKey)
            end
        else
            local removalKey = string.format("%s(%d)", segmentRoot, segmentIndex - 1)
            if not xmlFile:hasProperty(removalKey)
                or xmlFile:getString(removalKey .. "#id") ~= removal.segmentId
                or xmlFile:getString(removalKey .. "#start") ~= removal.startXmlPosition
                or xmlFile:getString(removalKey .. "#end") ~= removal.endXmlPosition then
                return false, MPTLocalization.message("externalFill", "id", group.entry.runtimeKey)
            end
        end
    end
    return true, nil
end

function MPTXmlTransaction.verifyFenceGroups(xmlFile, groups, persisted)
    for _, group in ipairs(groups or {}) do
        local identityOk, identityError = verifyFenceEntryIdentity(xmlFile, group.entry)
        if not identityOk then return false, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", identityError) end
        local segments = group.auxiliary and group.entry.husbandryFenceSegments or group.entry.fenceSegments
        local segmentRoot = M79Utils.getFenceSegmentRoot(group.entry.key, group.auxiliary)
        -- Both repair types depend on the design, transform and entire chain.
        -- A matching uniqueId alone cannot establish a current repair plan.
        if group.checkRepairLayout and not persisted then
            for _, field in ipairs({"uniqueId", "filename", "modName", "position", "rotation"}) do
                if xmlFile:getString(group.entry.key .. "#" .. field) ~= group.entry[field] then
                    return false, MPTLocalization.message("stale")
                end
            end
            if getXMLNumOfElements(xmlFile.handle, segmentRoot) ~= #segments then
                return false, MPTLocalization.message("stale")
            end
            for i, segment in ipairs(segments) do
                local key = string.format("%s(%d)", segmentRoot, i - 1)
                if xmlFile:getString(key .. "#id") ~= segment.id or xmlFile:getString(key .. "#start") ~= segment.start
                    or xmlFile:getString(key .. "#end") ~= segment["end"] then
                    return false, MPTLocalization.message("stale")
                end
            end
        end
        local removalIndices = getFenceRemovalIndices(group)
        for _, point in ipairs(group.points or {}) do
            local beforeSegment = point.beforeSegmentIndex ~= nil and segments[point.beforeSegmentIndex] or nil
            local afterSegment = point.afterSegmentIndex ~= nil and segments[point.afterSegmentIndex] or nil
            if beforeSegment == nil and afterSegment == nil then
                return false, MPTLocalization.message("changedDetached", "id", group.entry.runtimeKey)
            end
            if point.beforeSegmentIndex ~= nil and beforeSegment == nil then
                return false, MPTLocalization.message("previousGone", "id", group.entry.runtimeKey)
            end
            if point.afterSegmentIndex ~= nil and afterSegment == nil then
                return false, MPTLocalization.message("nextGone", "id", group.entry.runtimeKey)
            end
            if beforeSegment ~= nil then
                if not persisted or not removalIndices[point.beforeSegmentIndex] then
                    local mappedIndex = persisted
                        and mapFenceSegmentIndexAfterRemovals(group, point.beforeSegmentIndex)
                        or point.beforeSegmentIndex
                    local key = string.format("%s(%d)", segmentRoot, mappedIndex - 1)
                    if not xmlFile:hasProperty(key) or xmlFile:getString(key .. "#id") ~= beforeSegment.id then
                        return false, MPTLocalization.message("previousChanged", "id", group.entry.runtimeKey)
                    end
                    local expected = persisted and point.position or point.beforeXmlPosition or point.xmlPosition
                    if xmlFile:getString(key .. "#end") ~= expected then
                        return false, persisted and MPTLocalization.message("verifyPoint", "id", group.entry.runtimeKey)
                            or MPTLocalization.message("externalPoint", "id", group.entry.runtimeKey)
                    end
                end
            end
            if afterSegment ~= nil then
                if not persisted or not removalIndices[point.afterSegmentIndex] then
                    local mappedIndex = persisted
                        and mapFenceSegmentIndexAfterRemovals(group, point.afterSegmentIndex)
                        or point.afterSegmentIndex
                    local key = string.format("%s(%d)", segmentRoot, mappedIndex - 1)
                    if not xmlFile:hasProperty(key) or xmlFile:getString(key .. "#id") ~= afterSegment.id then
                        return false, MPTLocalization.message("nextChanged", "id", group.entry.runtimeKey)
                    end
                    local expected = persisted and point.position or point.afterXmlPosition or point.xmlPosition
                    if xmlFile:getString(key .. "#start") ~= expected then
                        return false, persisted and MPTLocalization.message("verifyPoint", "id", group.entry.runtimeKey)
                            or MPTLocalization.message("externalPoint", "id", group.entry.runtimeKey)
                    end
                end
            end
        end
        local insertionsOk, insertionsError = verifyFenceSegmentInsertions(xmlFile, group, persisted)
        if not insertionsOk then return false, insertionsError end
        local removalsOk, removalsError = verifyFenceSegmentRemovals(xmlFile, group, persisted)
        if not removalsOk then return false, removalsError end
    end
    return true, nil
end

function MPTXmlTransaction.applyFenceGroups(xmlFile, groups)
    local saved = 0
    local inserted = 0
    local removed = 0
    for _, group in ipairs(groups or {}) do
        local segmentRoot = M79Utils.getFenceSegmentRoot(group.entry.key, group.auxiliary)
        for _, point in ipairs(group.points or {}) do
            if point.beforeSegmentIndex ~= nil then
                local key = string.format("%s(%d)#end", segmentRoot, point.beforeSegmentIndex - 1)
                xmlFile:setString(key, point.position)
            end
            if point.afterSegmentIndex ~= nil then
                local key = string.format("%s(%d)#start", segmentRoot, point.afterSegmentIndex - 1)
                xmlFile:setString(key, point.position)
            end
            saved = saved + 1
        end
        for _, insertion in ipairs(group.segmentInsertions or {}) do
            local key = string.format("%s(%d)", M79Utils.getFenceSegmentRoot(group.entry.key, false), insertion.segmentIndex - 1)
            xmlFile:setString(key .. "#id", insertion.segmentId)
            xmlFile:setString(key .. "#start", insertion.start)
            xmlFile:setString(key .. "#end", insertion["end"])
            inserted = inserted + 1
        end
        local removals = group.segmentRemovals or {}
        table.sort(removals, function(a, b) return (a.segmentIndex or 0) > (b.segmentIndex or 0) end)
        for _, removal in ipairs(removals) do
            local key = string.format("%s(%d)", M79Utils.getFenceSegmentRoot(group.entry.key, false), removal.segmentIndex - 1)
            xmlFile:removeProperty(key)
            removed = removed + 1
        end
    end
    return saved, inserted, removed
end

function MPTXmlTransaction.saveChanges(toolkit, filename, placeableChanges, fenceGroups, options)
    placeableChanges = placeableChanges or {}
    fenceGroups = fenceGroups or {}
    options = options or {}
    local fencePlaceableMergePlan
    local removedIndices = {}
    local function verifyChanges(xmlFile, afterBackup)
        -- One fresh index for the whole batch, including the post-backup check.
        local byId
        for _, change in ipairs(placeableChanges) do
            if change.entry.isPreplaced then
                byId = byId or MPTPreviewIndex.sceneById()
                local valid, reason = MPTPreviewIndex.checkTarget(change.entry, byId)
                if not valid then return false, reason end
            end
        end
        local placeablesOk, placeablesError = MPTXmlTransaction.verifyPlaceableChanges(xmlFile, placeableChanges)
        if not placeablesOk then return false, placeablesError end
        local fencesOk, fencesError = MPTXmlTransaction.verifyFenceGroups(xmlFile, fenceGroups, false)
        if not fencesOk then return false, fencesError end
        -- The stationary end may have no pending edit of its own.
        for _, merge in ipairs(options.fencePlaceableMerges or {}) do
            local contactsOk, reason = MPTXmlTransaction.verifyFenceGroups(xmlFile, {
                {entry=merge.sourceEntry, points={merge.sourcePoint}},
                {entry=merge.targetEntry, points={merge.targetPoint}}
            }, false)
            if not contactsOk then return false, reason end
        end
        if afterBackup then
            -- The plan is frozen at preflight. Recheck the complete source on
            -- the same handle that will be edited, without rebuilding the plan.
            if fencePlaceableMergePlan ~= nil and MPTXmlTransaction.readElementSnapshot(xmlFile.handle, "placeables")
                ~= fencePlaceableMergePlan.sourceSnapshot then
                return false, MPTLocalization.message("beforeMergeChanged")
            end
            return true
        end
        if #(options.fencePlaceableMerges or {}) == 0 then return true end
        local plan, err = inspectFencePlaceableMerges(xmlFile.handle, filename, options.fencePlaceableMerges)
        if plan == nil then return false, err end
        if #placeableChanges > 0 then
            return false, MPTLocalization.message("mergeMetadata")
        end
        for _, group in ipairs(fenceGroups) do
            if #(group.segmentInsertions or {}) > 0 or #(group.segmentRemovals or {}) > 0 then
                return false, MPTLocalization.message("mergeGateConflict")
            end
            if not group.entry or not (plan.participatingUniqueIds[group.entry.uniqueId]
                or (group.terrainOnly and plan.unrelatedIndices[group.entry.key])) then
                return false, MPTLocalization.message("mergeOtherChanges")
            end
        end
        for _, merge in ipairs(plan.merges) do table.insert(removedIndices, merge.sourceIndex) end
        fencePlaceableMergePlan = plan
        return true
    end

    local function verifyCurrentXml(handleName, afterBackup)
        local xmlFile = XMLFile.load(handleName, filename)
        if xmlFile == nil then return false, MPTLocalization.message("loadVerification") end
        local ok, verified, err = pcall(verifyChanges, xmlFile, afterBackup)
        if ok and verified and afterBackup then return true, xmlFile end
        xmlFile:delete()
        if not ok then return false, verified end
        return verified, err
    end

    return MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        removedIndices = removedIndices,
        confirmGroups = function(groups)
            return not fencePlaceableMergePlan or MPTGroupEditor.confirmMerges(groups, fencePlaceableMergePlan.merges)
        end,
        preflight = function()
            return verifyCurrentXml("mptVerifyXmlTransactionBefore")
        end,
        revalidate = function()
            return verifyCurrentXml("mptVerifyXmlTransactionAfterBackup", true)
        end,
        write = function(xmlFile, save)
            local ok, writeResult = pcall(function()
                local placeablesOk, placeableResult = MPTXmlTransaction.applyPlaceableChanges(xmlFile, placeableChanges)
                if not placeablesOk then error(placeableResult) end
                local fencePointCount, fenceSegmentCount, removedFenceSegmentCount = MPTXmlTransaction.applyFenceGroups(xmlFile, fenceGroups)
                local verified, verifyError = MPTXmlTransaction.verifyFenceGroups(xmlFile, fenceGroups, true)
                if not verified then error(verifyError) end
                local fenceOrder = {}
                if fencePlaceableMergePlan == nil then
                    for _, group in ipairs(fenceGroups) do
                        local root = M79Utils.getFenceSegmentRoot(group.entry.key, group.auxiliary)
                        if not group.terrainOnly and fenceOrder[root] == nil then
                            local order = MPTXmlTransaction.orderFenceSegments(
                                xmlFile.handle, root, MPTFencePreview.getSegmentDesignFilename(group.entry, group.auxiliary)
                            )
                            order.entry = group.entry
                            fenceOrder[root] = order
                        end
                    end
                end
                -- Only validated height edits may update unrelated snapshots.
                -- Capture them before removals shift the XML indices.
                if fencePlaceableMergePlan then
                    for _, group in ipairs(fenceGroups) do
                        local index = fencePlaceableMergePlan.unrelatedIndices[group.entry.key]
                        if index and group.terrainOnly then
                            fencePlaceableMergePlan.unrelatedSnapshots[index] =
                                MPTXmlTransaction.readElementSnapshot(xmlFile.handle, group.entry.key)
                        end
                    end
                end
                local merges = applyFencePlaceableMerges(xmlFile.handle, fencePlaceableMergePlan)
                local normalizedEntryCount = options.normalizeTransforms ~= false and #placeableChanges > 0
                    and MPTXmlTransaction.normalizeTransforms(xmlFile)
                    or 0
                local hasChanges = placeableResult.transforms > 0 or placeableResult.metadata > 0
                    or fencePointCount > 0 or fenceSegmentCount > 0 or removedFenceSegmentCount > 0
                    or normalizedEntryCount > 0 or #merges > 0
                if hasChanges or not options.skipUnchangedWrite then
                    local saveResult = save(xmlFile)
                    if saveResult == false then error(MPTLocalization.message("saveFalse")) end
                end
                return {
                    transforms = placeableResult.transforms,
                    metadata = placeableResult.metadata,
                    fencePoints = fencePointCount,
                    fenceSegments = fenceSegmentCount,
                    removedFenceSegments = removedFenceSegmentCount,
                    normalizedTransforms = normalizedEntryCount,
                    fencePlaceableMerges = merges,
                    fenceOrder = fenceOrder
                }
            end)
            xmlFile:delete()
            if not ok then return false, writeResult end
            return true, writeResult
        end,
        verify = function(beforeState, currentState, writeResult)
            local xmlFile = XMLFile.load("mptVerifyXmlTransactionResult", filename)
            if xmlFile == nil then return false, MPTLocalization.message("verifyXml") end
            for _, change in ipairs(placeableChanges) do
                local key = change.xmlKey
                if not change.metadataOnly and (xmlFile:getString(key .. "#position") ~= change.persistedPosition
                    or xmlFile:getString(key .. "#rotation") ~= change.persistedRotation) then
                    xmlFile:delete()
                    return false, MPTLocalization.message("verifyTransform", "id", change.entry.runtimeKey)
                end
                if change.syncMetadata then
                    local metadataOk, metadataField
                    if change.metadataFields then
                        metadataOk, metadataField = verifyPatch(xmlFile, key, change, true)
                        if metadataOk then
                            for _, patch in ipairs(change.metadataFields) do
                                if not MPTPlaceableMetadata.matchesXmlField(xmlFile, key, patch.field, patch.value) then
                                    metadataOk, metadataField = false, patch.field
                                    break
                                end
                            end
                        end
                    else
                        metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(xmlFile, key, change.attrs)
                    end
                    if not metadataOk then
                        xmlFile:delete()
                        return false, MPTLocalization.message("verifyMetadata", "id", tostring(change.entry.runtimeKey), "field", tostring(metadataField))
                    end
                end
            end
            if not fencePlaceableMergePlan then
                for _, group in ipairs(fenceGroups) do
                    if group.terrainOnly then
                        local verified, reason = MPTXmlTransaction.verifyFenceGroups(xmlFile, {group}, true)
                        if not verified then
                            xmlFile:delete()
                            return false, reason
                        end
                    end
                end
            end
            for root, order in pairs(writeResult.fenceOrder) do
                local identityOk, identityError = verifyFenceEntryIdentity(xmlFile, order.entry)
                if not identityOk then
                    xmlFile:delete()
                    return false, MPTLocalization.message("identityError", "id", order.entry.runtimeKey, "reason", identityError)
                end
                local verified, verifyError = MPTXmlTransaction.verifyFenceOrder(xmlFile.handle, root, order)
                if not verified then
                    xmlFile:delete()
                    return false, verifyError
                end
            end
            local mergedOk, mergedError = verifyMergedFencePlaceables(xmlFile.handle, writeResult.fencePlaceableMerges)
            if not mergedOk then
                xmlFile:delete()
                return false, mergedError
            end
            if options.normalizeTransforms ~= false and #placeableChanges > 0 then
                for _, key in xmlFile:iterator("placeables.placeable") do
                    local position = xmlFile:getString(key .. "#position")
                    local rotation = xmlFile:getString(key .. "#rotation")
                    local normalizedPosition = M79Utils.normalizePosition(position)
                    local normalizedRotation = M79Utils.normalizeRotation(rotation)
                    if normalizedPosition ~= nil and normalizedRotation ~= nil
                        and (position ~= normalizedPosition or rotation ~= normalizedRotation) then
                        xmlFile:delete()
                        return false, MPTLocalization.message("verifyNormalization", "path", key)
                    end
                end
            end
            xmlFile:delete()
            return true, writeResult
        end
    })
end
