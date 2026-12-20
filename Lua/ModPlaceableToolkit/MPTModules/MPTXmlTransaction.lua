-- Author: Morima79
-- Name: MPTXmlTransaction
-- Description: Shared snapshot, backup, rollback and verification workflow for placeables XML writes
-- Hide: yes
-- Version: 1.0.0

MPTXmlTransaction = {}

local isBlank = M79Utils.isBlank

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
    if not hasAttributes and numChildren == 0 then
        setXMLString(targetId, targetPath, getXMLString(sourceId, sourcePath) or "")
        return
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

function MPTXmlTransaction.readElementSnapshot(xmlId, path, options, isRoot)
    options = options or {}
    local parts = {"element"}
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
        table.insert(parts, encode(getXMLElementName(xmlId, childPath)))
        table.insert(parts, MPTXmlTransaction.readElementSnapshot(xmlId, childPath, options, false))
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

-- Called within an XML transaction after its index-based edit verification.
-- Sorting retains a permutation so the live preview can still address the same segments.
function MPTXmlTransaction.normalizeFenceSegments(filename, targets)
    if #targets == 0 then return true, {} end
    local sourceId = loadXMLFile("mptFenceOrderSource", filename)
    if sourceId == nil or sourceId == 0 then return false, "Could not open fence XML for sorting" end
    local targetId, verifyId
    local ok, result = pcall(function()
        local ordered = {}
        for _, target in ipairs(targets) do
            local root = target.root
            local segmentCount = getXMLNumOfElements(sourceId, root) or 0
            local segments, originals = {}, {}
            local needsWrite = false
            for index = 1, segmentCount do
                local key = string.format("%s(%d)", root, index - 1)
                segments[index] = {
                    id = getXMLString(sourceId, key .. "#id"),
                    start = getXMLString(sourceId, key .. "#start"),
                    ["end"] = getXMLString(sourceId, key .. "#end")
                }
                needsWrite = needsWrite or not fenceAttributesAreOrdered(sourceId, key)
            end
            local sortedSegments, newIndexByOld = {}, {}
            local positionChanged = false
            if segmentCount > 0 then
                for index, sourceIndex in ipairs(MPTFencePreview.getSegmentWriteOrder(segments, target.fenceXml)) do
                    newIndexByOld[sourceIndex] = index
                    sortedSegments[index] = segments[sourceIndex]
                    positionChanged = positionChanged or index ~= sourceIndex
                end
            end
            ordered[root] = {
                segments = sortedSegments,
                newIndexByOld = newIndexByOld,
                positionChanged = positionChanged
            }
            if needsWrite or positionChanged then
                ordered[root].snapshots = originals
                if targetId == nil then
                    targetId = loadXMLFile("mptFenceOrderWrite", filename)
                    if targetId == nil or targetId == 0 then error("Could not reopen fence XML for sorting") end
                end
                for index = segmentCount - 1, 0, -1 do
                    removeXMLProperty(targetId, string.format("%s(%d)", root, index))
                end
                for oldIndex = 1, segmentCount do
                    local newIndex = newIndexByOld[oldIndex]
                    local sourceKey = string.format("%s(%d)", root, oldIndex - 1)
                    MPTXmlTransaction.copyXmlElement(
                        sourceId, sourceKey, targetId, string.format("%s(%d)", root, newIndex - 1),
                        {rootAttributeOrder = fenceAttributeLess}
                    )
                    originals[newIndex] = MPTXmlTransaction.readElementSnapshot(sourceId, sourceKey)
                end
            end
        end
        if targetId ~= nil then
            if saveXMLFile(targetId) == false then error("Could not save sorted fence XML") end
            MPTXmlTransaction.closeXml(targetId)
            targetId = nil
            verifyId = loadXMLFile("mptFenceOrderVerify", filename)
            if verifyId == nil or verifyId == 0 then error("Could not reopen sorted fence XML") end
            for root, data in pairs(ordered) do
                if data.snapshots ~= nil then
                    if (getXMLNumOfElements(verifyId, root) or 0) ~= #data.snapshots then
                        error("Sorted fence segment count changed at " .. root)
                    end
                    for index, expected in ipairs(data.snapshots) do
                        local key = string.format("%s(%d)", root, index - 1)
                        if MPTXmlTransaction.readElementSnapshot(verifyId, key) ~= expected
                            or not fenceAttributesAreOrdered(verifyId, key) then
                            error("Sorted fence segment could not be verified at " .. key)
                        end
                    end
                    data.snapshots = nil
                end
            end
        end
        return ordered
    end)
    MPTXmlTransaction.closeXml(sourceId)
    MPTXmlTransaction.closeXml(targetId)
    MPTXmlTransaction.closeXml(verifyId)
    return ok, result
end

function MPTXmlTransaction.readPlaceablesState(filename, handleName, options)
    options = options or {}
    if isBlank(filename) or not fileExists(filename) then
        return nil, "Placeables XML does not exist: " .. tostring(filename)
    end

    local xmlId = loadXMLFile(handleName, filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not load placeables XML: " .. tostring(filename)
    end

    local ok, state = pcall(function()
        if not hasXMLProperty(xmlId, "placeables") then
            error("XML root 'placeables' is missing")
        end
        local result = {
            filename = filename,
            snapshot = MPTXmlTransaction.readElementSnapshot(xmlId, "placeables"),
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
                snapshot = MPTXmlTransaction.readElementSnapshot(xmlId, key)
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
    MPTXmlTransaction.closeXml(xmlId)
    if not ok then
        return nil, string.format("Could not inspect placeables XML '%s': %s", tostring(filename), tostring(state))
    end
    return state, nil
end

function MPTXmlTransaction.convertToPreplaced(toolkit, filename, entry, uniqueId)
    if entry == nil or isBlank(entry.key) or isBlank(uniqueId) then
        return false, "Placeable conversion data is incomplete"
    end

    local function inspectTarget()
        local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptConvertPlaceableState")
        if state == nil then return nil, stateError end
        local target = state.entries[(tonumber(entry.index) or -1) + 1]
        if target == nil or target.key ~= entry.key then
            return nil, "Selected placeable XML entry no longer exists; reload XML data"
        end
        if target.isPreplaced then
            return nil, "Selected placeable is already preplaced"
        end
        if target.filename ~= entry.filename or target.uniqueId ~= entry.uniqueId then
            return nil, "Selected placeable XML entry changed externally; reload XML data"
        end
        local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(uniqueId)
        for _, candidate in ipairs(state.entries) do
            if candidate.key ~= target.key and not isBlank(candidate.uniqueId)
                and M79Utils.getPlaceableUniqueIdComparisonKey(candidate.uniqueId) == comparisonKey then
                return nil, "Converted uniqueId identity already exists in placeables.xml: " .. tostring(candidate.uniqueId)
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
            local state, stateError = inspectTarget()
            if state == nil then return false, stateError end
            if state.snapshot ~= beforeState.snapshot then
                return false, "Placeables XML changed while the backup was created"
            end
            return true, state
        end,
        write = function(currentState)
            local xmlFile = XMLFile.load("mptConvertPlaceable", filename)
            if xmlFile == nil then return false, "Could not reopen map placeables XML" end
            local ok, writeError = pcall(function()
                local key = currentState.target.key
                for _, attributePath in ipairs({"#modName", "#filename", "#position", "#rotation"}) do
                    local path = key .. attributePath
                    if xmlFile:hasProperty(path) then xmlFile:removeProperty(path) end
                end
                xmlFile:setBool(key .. "#isPreplaced", true)
                xmlFile:setString(key .. "#uniqueId", uniqueId)
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, {key = currentState.target.key}
        end,
        writeErrorPrefix = "Could not convert the selected placeable: ",
        restoredSuffix = "; the original map XML was restored",
        verify = function(beforeState, _, writeResult)
            local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptVerifyConvertedPlaceable")
            if state == nil then return false, stateError end
            if #state.entries ~= #beforeState.entries then
                return false, "Placeable conversion changed the XML entry count unexpectedly"
            end
            local targetIndex = beforeState.target.index + 1
            for index, beforeEntry in ipairs(beforeState.entries) do
                local afterEntry = state.entries[index]
                if index ~= targetIndex and afterEntry.snapshot ~= beforeEntry.snapshot then
                    return false, "Placeable conversion changed an unrelated XML entry"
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
                return false, "Converted preplaced XML entry could not be verified"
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

function MPTXmlTransaction.restoreBackup(backupFilename, targetFilename)
    if isBlank(backupFilename) or not fileExists(backupFilename) then
        return false, "XML backup does not exist: " .. tostring(backupFilename)
    end
    if type(copyFile) ~= "function" then
        return false, "GIANTS copyFile API is not available"
    end
    local ok, result = pcall(copyFile, backupFilename, targetFilename, true)
    if not ok then
        return false, tostring(result)
    end
    if result == false or not fileExists(targetFilename) then
        return false, "copyFile returned false"
    end
    return true, nil
end

function MPTXmlTransaction.rollback(backupFilename, targetFilename, message, restoredSuffix)
    local restored, restoreError = MPTXmlTransaction.restoreBackup(backupFilename, targetFilename)
    if not restored then
        return false, string.format("%s; rollback failed: %s", tostring(message), tostring(restoreError))
    end
    return false, tostring(message) .. (restoredSuffix or "; the original map XML was restored")
end

local function callStage(callback, ...)
    local callOk, stageOk, result = pcall(callback, ...)
    if not callOk then
        return false, tostring(stageOk)
    end
    if stageOk == false or stageOk == nil then
        return false, tostring(result or "transaction stage returned no result")
    end
    return true, result
end

function MPTXmlTransaction.execute(toolkit, spec)
    if toolkit == nil or spec == nil or isBlank(spec.filename) then
        return false, "XML transaction configuration is incomplete"
    end

    local beforeState = nil
    if spec.preflight ~= nil then
        local preflightOk, preflightResult = callStage(spec.preflight)
        if not preflightOk then
            return false, preflightResult
        end
        beforeState = preflightResult
    end

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(spec.filename)
    if backupFilename == nil then
        return false, (spec.backupErrorPrefix or "Could not create XML backup: ") .. tostring(backupError)
    end

    local currentState = beforeState
    if spec.revalidate ~= nil then
        local revalidateOk, revalidateResult = callStage(spec.revalidate, beforeState)
        if not revalidateOk then
            return false, revalidateResult
        end
        currentState = revalidateResult
    end

    local writeOk, writeResult = callStage(spec.write, currentState)
    if not writeOk then
        return MPTXmlTransaction.rollback(
            backupFilename,
            spec.filename,
            (spec.writeErrorPrefix or "XML write failed: ") .. tostring(writeResult),
            spec.restoredSuffix
        )
    end

    local verificationResult = nil
    if spec.verify ~= nil then
        local verifyOk
        verifyOk, verificationResult = callStage(spec.verify, beforeState, currentState, writeResult)
        if not verifyOk then
            return MPTXmlTransaction.rollback(
                backupFilename,
                spec.filename,
                tostring(verificationResult),
                spec.restoredSuffix
            )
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
        return nil, false, "uniqueId is not unique in placeables.xml: " .. tostring(entry.uniqueId)
    end
    if foundKey == nil and existingOnly then
        return nil, false, "No XML entry found for uniqueId " .. tostring(entry ~= nil and entry.uniqueId or nil)
    end
    return foundKey, foundKey == nil, nil
end

function MPTXmlTransaction.verifyPlaceableChanges(xmlFile, changes)
    for _, change in ipairs(changes or {}) do
        local entry = change.entry
        local key, _, keyError = findPlaceableKey(xmlFile, entry, true, change.requireUniqueId)
        if key == nil then return false, keyError end
        if entry.position ~= nil and xmlFile:getString(key .. "#position") ~= entry.position then
            return false, tostring(entry.runtimeKey) .. ": position changed externally; reload before saving"
        end
        if entry.rotation ~= nil and xmlFile:getString(key .. "#rotation") ~= entry.rotation then
            return false, tostring(entry.runtimeKey) .. ": rotation changed externally; reload before saving"
        end
        local metadataMatches, metadataField = MPTPlaceableMetadata.matchesXmlEntry(xmlFile, key, entry)
        if not metadataMatches then
            return false, string.format("%s: metadata '%s' changed externally; reload before saving", tostring(entry.runtimeKey), tostring(metadataField))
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
                return false, "Position or rotation is not a valid three-component vector"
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
            if change.metadataField ~= nil then
                metadataChanged = MPTPlaceableMetadata.writeXmlField(
                    xmlFile,
                    key,
                    change.metadataField,
                    attrs[change.metadataField]
                )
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
        return nil, "No XML entry found for uniqueId " .. tostring(uniqueId)
    end
    if #matches ~= 1 then
        return nil, "uniqueId is not unique in placeables.xml: " .. tostring(uniqueId)
    end
    return matches[1], nil
end

function MPTXmlTransaction.savePreplacedMetadata(toolkit, filename, entry, values)
    local function readAndValidate(handleName)
        local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, handleName)
        if state == nil then return false, stateError end
        local current, currentError = getUniqueStateEntry(state, entry.uniqueId)
        if current == nil then return false, currentError end
        if not current.isPreplaced then return false, "Selected XML entry is not marked as preplaced" end
        return true, {state = state, entry = current}
    end

    local currentOk, current = readAndValidate("mptPreplacedMetadataBefore")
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
            local valid, verified = readAndValidate("mptPreplacedMetadataAfterBackup")
            if not valid then return false, verified end
            if verified.state.snapshot ~= beforeState.state.snapshot then
                return false, "Preplaced XML state changed while the backup was created"
            end
            return true, verified
        end,
        write = function(currentState)
            local xmlFile = XMLFile.load("mptPreplacedMetadataWrite", filename)
            if xmlFile == nil then return false, "Could not reopen map placeables XML after backup" end
            local ok, writeError = pcall(function()
                MPTPlaceableMetadata.writeXml(xmlFile, currentState.entry.key, values)
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, currentState.entry.key
        end,
        writeErrorPrefix = "Could not save preplaced metadata: ",
        verify = function(beforeState)
            local valid, final = readAndValidate("mptPreplacedMetadataAfter")
            if not valid then return false, final end
            if final.entry.position ~= beforeState.entry.position or final.entry.rotation ~= beforeState.entry.rotation then
                return false, "Preplaced position or rotation changed unexpectedly"
            end
            local verifyFile = XMLFile.load("mptPreplacedMetadataValuesAfter", filename)
            if verifyFile == nil then return false, "Could not verify saved preplaced metadata" end
            local metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(verifyFile, final.entry.key, values)
            verifyFile:delete()
            if not metadataOk then
                return false, tostring(metadataField) .. " could not be verified"
            end
            if #final.state.entries ~= #beforeState.state.entries then
                return false, "Preplaced metadata update changed the placeable count"
            end
            for index, beforeEntry in ipairs(beforeState.state.entries) do
                if beforeEntry.uniqueId ~= entry.uniqueId and final.state.entries[index].snapshot ~= beforeEntry.snapshot then
                    return false, string.format("Preplaced metadata update changed placeable %d", index - 1)
                end
            end
            return true, final
        end
    })
    if not transactionOk then return false, transaction end
    return true, {changed = true, backupFilename = transaction.backupFilename}
end

local function cachedEntryStillMatches(xmlFile, entry)
    if entry == nil or isBlank(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, "XML entry no longer exists: " .. tostring(entry ~= nil and entry.key or nil)
    end
    if not isBlank(xmlFile:getString(entry.key .. "#uniqueId")) then
        return false, "XML entry already has a uniqueId: " .. tostring(entry.key)
    end
    for _, attribute in ipairs({"filename", "position", "rotation"}) do
        if xmlFile:getString(entry.key .. "#" .. attribute) ~= entry[attribute] then
            return false, string.format("XML entry changed at %s#%s", entry.key, attribute)
        end
    end
    return true, nil
end

function MPTXmlTransaction.addMissingUniqueIds(toolkit, filename, entries)
    entries = entries or {}
    if #entries == 0 then return true, {added = 0, backupFilename = nil} end
    local assignedIds = {}
    local function verifyEntries(handleName, expectAssigned)
        local xmlFile = XMLFile.load(handleName, filename)
        if xmlFile == nil then return false, "Could not load map placeables XML" end
        for index, entry in ipairs(entries) do
            local matches, matchError
            if expectAssigned then
                matches = xmlFile:getString(entry.key .. "#uniqueId") == assignedIds[index]
                matchError = "Generated uniqueId could not be verified at " .. tostring(entry.key)
            else
                matches, matchError = cachedEntryStillMatches(xmlFile, entry)
            end
            if not matches then
                xmlFile:delete()
                return false, matchError
            end
        end
        xmlFile:delete()
        return true, true
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function() return verifyEntries("mptVerifyMissingUniqueIdsBefore", false) end,
        revalidate = function() return verifyEntries("mptVerifyMissingUniqueIdsAfterBackup", false) end,
        write = function()
            local xmlFile = XMLFile.load("mptAddMissingUniqueIds", filename)
            if xmlFile == nil then return false, "Could not reload map placeables XML" end
            local ok, writeError = pcall(function()
                local existingUniqueIds = {}
                for _, key in xmlFile:iterator("placeables.placeable") do
                    local uniqueId = xmlFile:getString(key .. "#uniqueId")
                    if not isBlank(uniqueId) then existingUniqueIds[uniqueId] = true end
                end
                for index, entry in ipairs(entries) do
                    local matches, matchError = cachedEntryStillMatches(xmlFile, entry)
                    if not matches then error(matchError) end
                    local identity = table.concat({entry.filename or "", entry.position or "", entry.rotation or "", entry.key}, "|")
                    local uniqueId = Utils.getUniqueId(identity, existingUniqueIds, "placeable")
                    xmlFile:setString(entry.key .. "#uniqueId", uniqueId)
                    existingUniqueIds[uniqueId] = true
                    assignedIds[index] = uniqueId
                end
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, assignedIds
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
                return false, "Preplaced append entry has no uniqueId"
            end
            if requestedUniqueIds[request.uniqueId] then
                return false, "Preplaced uniqueId was requested more than once: " .. tostring(request.uniqueId)
            end
            requestedUniqueIds[request.uniqueId] = true
            if state.entriesByUniqueId[request.uniqueId] ~= nil then
                return false, "Preplaced uniqueId already exists in placeables.xml: " .. tostring(request.uniqueId)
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
            local valid, state = inspect("mptAppendPreplacedAfterBackup")
            if not valid then return false, state end
            if state.snapshot ~= beforeState.snapshot then return false, "Map placeables XML changed while the backup was created" end
            return true, state
        end,
        write = function(currentState)
            local xmlFile = XMLFile.load("mptAppendPendingPreplaced", filename)
            if xmlFile == nil then return false, "Could not load map placeables XML" end
            local ok, writeError = pcall(function()
                for offset, request in ipairs(requests) do
                    local key = string.format("placeables.placeable(%d)", #currentState.entries + offset - 1)
                    xmlFile:setBool(key .. "#isPreplaced", true)
                    xmlFile:setString(key .. "#uniqueId", request.uniqueId)
                    if request.values ~= nil then
                        MPTPlaceableMetadata.writeXml(xmlFile, key, request.values)
                    end
                end
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, #requests
        end,
        verify = function(beforeState)
            local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptAppendPreplacedResult")
            if state == nil then return false, stateError end
            if #state.entries ~= beforeCount + #requests then return false, "Preplaced append changed the placeable count unexpectedly" end
            for index, beforeEntry in ipairs(beforeState.entries) do
                if state.entries[index] == nil or state.entries[index].snapshot ~= beforeEntry.snapshot then
                    return false, string.format("Preplaced append changed placeable %d", index - 1)
                end
            end
            local verifyFile = XMLFile.load("mptAppendPreplacedValuesResult", filename)
            if verifyFile == nil then return false, "Could not verify appended preplaced metadata" end
            for _, request in ipairs(requests) do
                local entryValue, entryError = getUniqueStateEntry(state, request.uniqueId)
                if entryValue == nil then
                    verifyFile:delete()
                    return false, entryError
                end
                if not entryValue.isPreplaced
                    or entryValue.modName ~= nil
                    or entryValue.filename ~= nil
                    or entryValue.position ~= nil
                    or entryValue.rotation ~= nil then
                    verifyFile:delete()
                    return false, "Preplaced append entry could not be verified: " .. tostring(request.uniqueId)
                end
                if request.values ~= nil then
                    local metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(
                        verifyFile,
                        entryValue.key,
                        request.values
                    )
                    if not metadataOk then
                        verifyFile:delete()
                        return false, string.format(
                            "Preplaced append metadata could not be verified for %s: %s",
                            tostring(request.uniqueId),
                            tostring(metadataField)
                        )
                    end
                end
            end
            verifyFile:delete()
            return true, state
        end
    })
    if not transactionOk then return false, transaction end
    return true, {added = #requests, backupFilename = transaction.backupFilename}
end

local function inspectFencePlaceableMerges(filename, requests, handleName)
    if #(requests or {}) == 0 then return nil, nil end
    local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, handleName .. "State")
    if state == nil then return nil, stateError end
    local xmlId = loadXMLFile(handleName, filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not inspect placeables XML for fence-placeable merging"
    end

    local usedUniqueIds = {}
    local merges = {}
    local ok, inspectError = pcall(function()
        for _, request in ipairs(requests or {}) do
            local targetEntry = request.targetEntry
            local sourceEntry = request.sourceEntry
            local targetUniqueId = targetEntry ~= nil and targetEntry.uniqueId or nil
            local sourceUniqueId = sourceEntry ~= nil and sourceEntry.uniqueId or nil
            if isBlank(targetUniqueId) or isBlank(sourceUniqueId) then
                error("Both fence placeables need a uniqueId before they can be merged")
            end
            if targetUniqueId == sourceUniqueId then
                error("A fence placeable cannot be merged into itself")
            end
            local sourcePlacement = request.sourcePlacement or "append"
            if sourcePlacement ~= "append" and sourcePlacement ~= "prepend" then
                error("Fence-placeable merge segment placement is invalid")
            end
            if usedUniqueIds[targetUniqueId] or usedUniqueIds[sourceUniqueId] then
                error("One fence placeable participates in more than one automatic merge")
            end

            local targetMatches = state.entriesByUniqueId[targetUniqueId] or {}
            local sourceMatches = state.entriesByUniqueId[sourceUniqueId] or {}
            if #targetMatches ~= 1 or #sourceMatches ~= 1 then
                error("Fence-placeable merge identities are missing or ambiguous")
            end
            local target = targetMatches[1]
            local source = sourceMatches[1]
            if target.filename ~= targetEntry.filename or target.modName ~= targetEntry.modName
                or source.filename ~= sourceEntry.filename or source.modName ~= sourceEntry.modName then
                error("Fence-placeable source data changed; reload before saving")
            end

            local targetRoot = target.key .. ".newFence.segment"
            local sourceRoot = source.key .. ".newFence.segment"
            local targetSegmentCount = getXMLNumOfElements(xmlId, targetRoot) or 0
            local sourceSegmentCount = getXMLNumOfElements(xmlId, sourceRoot) or 0
            if targetSegmentCount < 1 or sourceSegmentCount < 1 then
                error("Both fence placeables need at least one normal fence segment")
            end
            if targetSegmentCount ~= #(targetEntry.fenceSegments or {})
                or sourceSegmentCount ~= #(sourceEntry.fenceSegments or {}) then
                error("Fence segment counts changed; reload before saving")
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
    MPTXmlTransaction.closeXml(xmlId)
    if not ok then return nil, tostring(inspectError) end

    local unrelatedSnapshots = {}
    for _, entry in ipairs(state.entries) do
        if not usedUniqueIds[entry.uniqueId] then
            table.insert(unrelatedSnapshots, entry.snapshot)
        end
    end
    return {
        filename = filename,
        sourceSnapshot = state.snapshot,
        merges = merges,
        expectedEntryCount = #state.entries - #merges,
        participatingUniqueIds = usedUniqueIds,
        unrelatedSnapshots = unrelatedSnapshots
    }, nil
end

local function fencePlaceableMergePlansMatch(expected, actual)
    if expected == nil or actual == nil or expected.sourceSnapshot ~= actual.sourceSnapshot
        or #expected.merges ~= #actual.merges then
        return false
    end
    for index, expectedMerge in ipairs(expected.merges) do
        local actualMerge = actual.merges[index]
        if actualMerge == nil
            or expectedMerge.targetUniqueId ~= actualMerge.targetUniqueId
            or expectedMerge.sourceUniqueId ~= actualMerge.sourceUniqueId
            or expectedMerge.targetSegmentCount ~= actualMerge.targetSegmentCount
            or expectedMerge.sourceSegmentCount ~= actualMerge.sourceSegmentCount
            or expectedMerge.sourcePlacement ~= actualMerge.sourcePlacement then
            return false
        end
    end
    return true
end

local function applyFencePlaceableMerges(filename, plan)
    if plan == nil or #plan.merges == 0 then return true, {} end
    local xmlId = loadXMLFile("mptMergeFencePlaceables", filename)
    if xmlId == nil or xmlId == 0 then
        return false, "Could not reopen placeables XML for fence-placeable merging"
    end

    local results = {}
    results.expectedEntryCount = plan.expectedEntryCount
    results.participatingUniqueIds = plan.participatingUniqueIds
    results.unrelatedSnapshots = plan.unrelatedSnapshots
    local ok, mergeError = pcall(function()
        for _, merge in ipairs(plan.merges) do
            local targetRoot = merge.targetKey .. ".newFence.segment"
            local sourceRoot = merge.sourceKey .. ".newFence.segment"
            if merge.sourcePlacement == "prepend" then
                local temporaryRoot = merge.targetKey .. ".mptFencePlaceableMergeTemporary"
                local temporarySegmentRoot = temporaryRoot .. ".segment"
                if hasXMLProperty(xmlId, temporaryRoot) then
                    error("Fence-placeable merge temporary XML path already exists")
                end
                for targetIndex = 0, merge.targetSegmentCount - 1 do
                    MPTXmlTransaction.copyXmlElement(
                        xmlId,
                        string.format("%s(%d)", targetRoot, targetIndex),
                        xmlId,
                        string.format("%s(%d)", temporarySegmentRoot, targetIndex)
                    )
                end
                for targetIndex = merge.targetSegmentCount - 1, 0, -1 do
                    removeXMLProperty(xmlId, string.format("%s(%d)", targetRoot, targetIndex))
                end
                for sourceIndex = 0, merge.sourceSegmentCount - 1 do
                    MPTXmlTransaction.copyXmlElement(
                        xmlId,
                        string.format("%s(%d)", sourceRoot, sourceIndex),
                        xmlId,
                        string.format("%s(%d)", targetRoot, sourceIndex)
                    )
                end
                for targetIndex = 0, merge.targetSegmentCount - 1 do
                    MPTXmlTransaction.copyXmlElement(
                        xmlId,
                        string.format("%s(%d)", temporarySegmentRoot, targetIndex),
                        xmlId,
                        string.format("%s(%d)", targetRoot, merge.sourceSegmentCount + targetIndex)
                    )
                end
                removeXMLProperty(xmlId, temporaryRoot)
            else
                for sourceIndex = 0, merge.sourceSegmentCount - 1 do
                    MPTXmlTransaction.copyXmlElement(
                        xmlId,
                        string.format("%s(%d)", sourceRoot, sourceIndex),
                        xmlId,
                        string.format("%s(%d)", targetRoot, merge.targetSegmentCount + sourceIndex)
                    )
                end
            end

            local expectedSegmentSnapshots = {}
            local totalSegmentCount = merge.targetSegmentCount + merge.sourceSegmentCount
            for segmentIndex = 0, totalSegmentCount - 1 do
                table.insert(expectedSegmentSnapshots, MPTXmlTransaction.readElementSnapshot(
                    xmlId,
                    string.format("%s(%d)", targetRoot, segmentIndex)
                ))
            end
            table.insert(results, {
                targetUniqueId = merge.targetUniqueId,
                sourceUniqueId = merge.sourceUniqueId,
                targetRuntimeKey = merge.targetRuntimeKey,
                sourceRuntimeKey = merge.sourceRuntimeKey,
                targetSegmentCount = merge.targetSegmentCount,
                sourceSegmentCount = merge.sourceSegmentCount,
                sourcePlacement = merge.sourcePlacement,
                expectedSegmentSnapshots = expectedSegmentSnapshots,
                fenceXml = merge.fenceXml
            })
        end

        local removals = {}
        for _, merge in ipairs(plan.merges) do table.insert(removals, merge) end
        table.sort(removals, function(a, b) return a.sourceIndex > b.sourceIndex end)
        for _, merge in ipairs(removals) do removeXMLProperty(xmlId, merge.sourceKey) end
        local saveResult = saveXMLFile(xmlId)
        if saveResult == false then error("Could not save merged fence placeables XML") end
    end)
    MPTXmlTransaction.closeXml(xmlId)
    if not ok then return false, tostring(mergeError) end
    return true, results
end

local function verifyMergedFencePlaceables(filename, merges)
    if #(merges or {}) == 0 then return true, nil end
    local xmlId = loadXMLFile("mptVerifyMergedFencePlaceables", filename)
    if xmlId == nil or xmlId == 0 then
        return false, "Could not verify merged fence placeables XML"
    end

    local ok, verifyError = pcall(function()
        local entriesByUniqueId = {}
        local unrelatedSnapshots = {}
        local entryCount = getXMLNumOfElements(xmlId, "placeables.placeable") or 0
        if entryCount ~= merges.expectedEntryCount then
            error("Merged placeables XML has an unexpected entry count")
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
            error("Fence-placeable merging changed the unrelated placeable count")
        end
        for index, expectedSnapshot in ipairs(merges.unrelatedSnapshots or {}) do
            if unrelatedSnapshots[index] ~= expectedSnapshot then
                error(string.format("Unrelated map placeable %d changed during fence-placeable merging", index - 1))
            end
        end

        for _, merge in ipairs(merges or {}) do
            if #(entriesByUniqueId[merge.sourceUniqueId] or {}) ~= 0 then
                error("Merged source fence placeable still exists")
            end
            local targetKeys = entriesByUniqueId[merge.targetUniqueId] or {}
            if #targetKeys ~= 1 then
                error("Merged target fence placeable is missing or ambiguous")
            end
            if hasXMLProperty(xmlId, targetKeys[1] .. ".mptFencePlaceableMergeTemporary") then
                error("Fence-placeable merge temporary XML data was not removed")
            end
            local targetRoot = targetKeys[1] .. ".newFence.segment"
            local segmentCount = getXMLNumOfElements(xmlId, targetRoot) or 0
            if segmentCount ~= #merge.expectedSegmentSnapshots then
                error("Merged target fence has an unexpected segment count")
            end
            for segmentIndex, expectedSnapshot in ipairs(merge.expectedSegmentSnapshots) do
                local actualSnapshot = MPTXmlTransaction.readElementSnapshot(
                    xmlId,
                    string.format("%s(%d)", targetRoot, segmentIndex - 1)
                )
                if actualSnapshot ~= expectedSnapshot then
                    error(string.format("Merged fence segment %d could not be verified", segmentIndex - 1))
                end
            end
        end
    end)
    MPTXmlTransaction.closeXml(xmlId)
    if not ok then return false, tostring(verifyError) end
    return true, nil
end

local function verifyFenceEntryIdentity(xmlFile, entry)
    if entry == nil or isBlank(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, "The cached placeable XML entry no longer exists"
    end
    if not isBlank(entry.uniqueId) then
        if xmlFile:getString(entry.key .. "#uniqueId") ~= entry.uniqueId then
            return false, "The placeable uniqueId no longer matches the cached XML entry"
        end
        return true, nil
    end
    for _, attribute in ipairs({"filename", "position", "rotation"}) do
        local expected = entry[attribute]
        if not isBlank(expected) and xmlFile:getString(entry.key .. "#" .. attribute) ~= expected then
            return false, "The placeable " .. attribute .. " no longer matches the cached XML entry"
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
            return false, tostring(group.entry.runtimeKey) .. ": Adjacent-gate fill plan is incomplete"
        end
        local segmentRoot = group.entry.key .. ".newFence.segment"
        local insertionKey = string.format("%s(%d)", segmentRoot, segmentIndex - 1)
        local beforeGateKey = string.format("%s(%d)", segmentRoot, beforeGateIndex - 1)
        local afterGateKey = string.format("%s(%d)", segmentRoot, afterGateIndex - 1)
        if persisted then
            if not xmlFile:hasProperty(insertionKey)
                or xmlFile:getString(insertionKey .. "#id") ~= insertion.segmentId
                or xmlFile:getString(insertionKey .. "#start") ~= insertion.start
                or xmlFile:getString(insertionKey .. "#end") ~= insertion["end"] then
                return false, tostring(group.entry.runtimeKey) .. ": Saved adjacent-gate fill segment verification failed"
            end
            if xmlFile:getString(beforeGateKey .. "#end") ~= insertion.start
                or xmlFile:getString(afterGateKey .. "#start") ~= insertion["end"] then
                return false, tostring(group.entry.runtimeKey) .. ": Saved adjacent-gate fill is not connected to both gates"
            end
        else
            if xmlFile:hasProperty(insertionKey) then
                return false, tostring(group.entry.runtimeKey) .. ": Fence segment count changed externally; reload before saving"
            end
            if xmlFile:getString(beforeGateKey .. "#id") ~= insertion.beforeGateId
                or xmlFile:getString(beforeGateKey .. "#end") ~= insertion.beforeXmlPosition
                or xmlFile:getString(afterGateKey .. "#id") ~= insertion.afterGateId
                or xmlFile:getString(afterGateKey .. "#start") ~= insertion.afterXmlPosition then
                return false, tostring(group.entry.runtimeKey) .. ": Adjacent gate connection changed externally; reload before saving"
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
    local segmentRoot = group.entry.key .. ".newFence.segment"
    local expectedCount = persisted
        and (#(group.entry.fenceSegments or {}) - #(group.segmentRemovals or {}))
        or (#(group.entry.fenceSegments or {}) - #(group.segmentInsertions or {}))
    if xmlFile:getNumOfElements(segmentRoot) ~= expectedCount then
        return false, tostring(group.entry.runtimeKey) .. ": Adjacent-gate fence segment count verification failed"
    end
    for _, removal in ipairs(group.segmentRemovals or {}) do
        local segmentIndex = tonumber(removal.segmentIndex)
        local beforeGateIndex = tonumber(removal.beforeGateSegmentIndex)
        local afterGateIndex = tonumber(removal.afterGateSegmentIndex)
        if segmentIndex == nil or beforeGateIndex == nil or afterGateIndex == nil then
            return false, tostring(group.entry.runtimeKey) .. ": Adjacent-gate removal plan is incomplete"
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
                return false, tostring(group.entry.runtimeKey) .. ": Removed adjacent-gate segment did not leave a direct gate connection"
            end
        else
            local removalKey = string.format("%s(%d)", segmentRoot, segmentIndex - 1)
            if not xmlFile:hasProperty(removalKey)
                or xmlFile:getString(removalKey .. "#id") ~= removal.segmentId
                or xmlFile:getString(removalKey .. "#start") ~= removal.startXmlPosition
                or xmlFile:getString(removalKey .. "#end") ~= removal.endXmlPosition then
                return false, tostring(group.entry.runtimeKey) .. ": Fence segment between the gates changed externally; reload before saving"
            end
        end
    end
    return true, nil
end

function MPTXmlTransaction.verifyFenceGroups(xmlFile, groups, persisted)
    for _, group in ipairs(groups or {}) do
        local identityOk, identityError = verifyFenceEntryIdentity(xmlFile, group.entry)
        if not identityOk then return false, tostring(group.entry.runtimeKey) .. ": " .. tostring(identityError) end
        local segments = group.auxiliary and group.entry.husbandryFenceSegments or group.entry.fenceSegments
        local segmentRoot = group.auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"
        local removalIndices = getFenceRemovalIndices(group)
        for _, point in ipairs(group.points or {}) do
            local beforeSegment = point.beforeSegmentIndex ~= nil and segments[point.beforeSegmentIndex] or nil
            local afterSegment = point.afterSegmentIndex ~= nil and segments[point.afterSegmentIndex] or nil
            if beforeSegment == nil and afterSegment == nil then
                return false, tostring(group.entry.runtimeKey) .. ": A changed fence point no longer has an adjacent segment"
            end
            if point.beforeSegmentIndex ~= nil and beforeSegment == nil then
                return false, tostring(group.entry.runtimeKey) .. ": The previous fence segment no longer exists in the cache"
            end
            if point.afterSegmentIndex ~= nil and afterSegment == nil then
                return false, tostring(group.entry.runtimeKey) .. ": The next fence segment no longer exists in the cache"
            end
            if beforeSegment ~= nil then
                if not persisted or not removalIndices[point.beforeSegmentIndex] then
                    local mappedIndex = persisted
                        and mapFenceSegmentIndexAfterRemovals(group, point.beforeSegmentIndex)
                        or point.beforeSegmentIndex
                    local key = string.format("%s%s(%d)", group.entry.key, segmentRoot, mappedIndex - 1)
                    if not xmlFile:hasProperty(key) or xmlFile:getString(key .. "#id") ~= beforeSegment.id then
                        return false, tostring(group.entry.runtimeKey) .. ": The previous fence segment changed"
                    end
                    local expected = persisted and point.position or point.beforeXmlPosition or point.xmlPosition
                    if xmlFile:getString(key .. "#end") ~= expected then
                        return false, tostring(group.entry.runtimeKey) .. (persisted and ": Saved fence point verification failed" or ": Fence point coordinates changed externally; reload before saving")
                    end
                end
            end
            if afterSegment ~= nil then
                if not persisted or not removalIndices[point.afterSegmentIndex] then
                    local mappedIndex = persisted
                        and mapFenceSegmentIndexAfterRemovals(group, point.afterSegmentIndex)
                        or point.afterSegmentIndex
                    local key = string.format("%s%s(%d)", group.entry.key, segmentRoot, mappedIndex - 1)
                    if not xmlFile:hasProperty(key) or xmlFile:getString(key .. "#id") ~= afterSegment.id then
                        return false, tostring(group.entry.runtimeKey) .. ": The next fence segment changed"
                    end
                    local expected = persisted and point.position or point.afterXmlPosition or point.xmlPosition
                    if xmlFile:getString(key .. "#start") ~= expected then
                        return false, tostring(group.entry.runtimeKey) .. (persisted and ": Saved fence point verification failed" or ": Fence point coordinates changed externally; reload before saving")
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
        local segmentRoot = group.auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"
        for _, point in ipairs(group.points or {}) do
            if point.beforeSegmentIndex ~= nil then
                local key = string.format("%s%s(%d)#end", group.entry.key, segmentRoot, point.beforeSegmentIndex - 1)
                xmlFile:setString(key, point.position)
            end
            if point.afterSegmentIndex ~= nil then
                local key = string.format("%s%s(%d)#start", group.entry.key, segmentRoot, point.afterSegmentIndex - 1)
                xmlFile:setString(key, point.position)
            end
            saved = saved + 1
        end
        for _, insertion in ipairs(group.segmentInsertions or {}) do
            local key = string.format("%s.newFence.segment(%d)", group.entry.key, insertion.segmentIndex - 1)
            xmlFile:setString(key .. "#id", insertion.segmentId)
            xmlFile:setString(key .. "#start", insertion.start)
            xmlFile:setString(key .. "#end", insertion["end"])
            inserted = inserted + 1
        end
        local removals = group.segmentRemovals or {}
        table.sort(removals, function(a, b) return (a.segmentIndex or 0) > (b.segmentIndex or 0) end)
        for _, removal in ipairs(removals) do
            local key = string.format("%s.newFence.segment(%d)", group.entry.key, removal.segmentIndex - 1)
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
    local fencePlaceableMergePlan, fencePlaceableMergePlanError = inspectFencePlaceableMerges(
        filename,
        options.fencePlaceableMerges,
        "mptAnalyzeFencePlaceableMerges"
    )
    if fencePlaceableMergePlanError ~= nil then
        return false, fencePlaceableMergePlanError
    end
    local fencePlaceableMergeUniqueIds = {}
    local hasFenceSegmentInsertions = false
    for _, group in ipairs(fenceGroups) do
        if #(group.segmentInsertions or {}) > 0 or #(group.segmentRemovals or {}) > 0 then
            hasFenceSegmentInsertions = true
            break
        end
    end
    if fencePlaceableMergePlan ~= nil then
        if hasFenceSegmentInsertions then
            return false, "Adjacent-gate segment insertion or removal cannot be combined with a fence-placeable merge; save the gate change first"
        end
        if #placeableChanges > 0 then
            return false, "Fence-placeable merging cannot be combined with other placeable transform or metadata changes; save those changes first"
        end
        for _, merge in ipairs(fencePlaceableMergePlan.merges) do
            fencePlaceableMergeUniqueIds[merge.targetUniqueId] = true
            fencePlaceableMergeUniqueIds[merge.sourceUniqueId] = true
        end
        for _, group in ipairs(fenceGroups) do
            if group.entry == nil or not fencePlaceableMergeUniqueIds[group.entry.uniqueId] then
                return false, "Fence-placeable merging cannot be combined with unrelated fence changes; save those changes first"
            end
        end
    end
    local function verifyCurrentXml(handleName)
        local xmlFile = XMLFile.load(handleName, filename)
        if xmlFile == nil then return false, "Could not load placeables.xml for transaction verification" end
        local placeablesOk, placeablesError = MPTXmlTransaction.verifyPlaceableChanges(xmlFile, placeableChanges)
        local fencesOk, fencesError = MPTXmlTransaction.verifyFenceGroups(xmlFile, fenceGroups, false)
        xmlFile:delete()
        if not placeablesOk then return false, placeablesError end
        if not fencesOk then return false, fencesError end
        if fencePlaceableMergePlan ~= nil then
            local currentMergePlan, currentMergeError = inspectFencePlaceableMerges(
                filename,
                options.fencePlaceableMerges,
                handleName .. "FencePlaceableMerges"
            )
            if currentMergePlan == nil or not fencePlaceableMergePlansMatch(fencePlaceableMergePlan, currentMergePlan) then
                return false, currentMergeError or "Fence placeables XML changed before the merge"
            end
        end
        return true, true
    end

    return MPTXmlTransaction.execute(toolkit, {
        filename = filename,
        preflight = function()
            return verifyCurrentXml("mptVerifyXmlTransactionBefore")
        end,
        revalidate = function()
            return verifyCurrentXml("mptVerifyXmlTransactionAfterBackup")
        end,
        write = function()
            local xmlFile = XMLFile.load("mptWriteXmlTransaction", filename)
            if xmlFile == nil then return false, "Could not reopen placeables.xml after backup" end
            local ok, writeResult = pcall(function()
                local placeablesOk, placeableResult = MPTXmlTransaction.applyPlaceableChanges(xmlFile, placeableChanges)
                if not placeablesOk then error(placeableResult) end
                local fencePointCount, fenceSegmentCount, removedFenceSegmentCount = MPTXmlTransaction.applyFenceGroups(xmlFile, fenceGroups)
                local normalizedEntryCount = options.normalizeTransforms ~= false and #placeableChanges > 0
                    and MPTXmlTransaction.normalizeTransforms(xmlFile)
                    or 0
                local hasChanges = placeableResult.transforms > 0 or placeableResult.metadata > 0
                    or fencePointCount > 0 or fenceSegmentCount > 0 or removedFenceSegmentCount > 0
                    or normalizedEntryCount > 0
                if hasChanges or not options.skipUnchangedWrite then
                    local saveResult = xmlFile:save()
                    if saveResult == false then error("XMLFile.save returned false") end
                end
                return {
                    transforms = placeableResult.transforms,
                    metadata = placeableResult.metadata,
                    fencePoints = fencePointCount,
                    fenceSegments = fenceSegmentCount,
                    removedFenceSegments = removedFenceSegmentCount,
                    normalizedTransforms = normalizedEntryCount,
                    fencePlaceableMerges = {}
                }
            end)
            xmlFile:delete()
            if not ok then return false, writeResult end
            if fencePlaceableMergePlan ~= nil then
                local merged, mergeResult = applyFencePlaceableMerges(filename, fencePlaceableMergePlan)
                if not merged then return false, mergeResult end
                writeResult.fencePlaceableMerges = mergeResult
            end
            return true, writeResult
        end,
        verify = function(beforeState, currentState, writeResult)
            local xmlFile = XMLFile.load("mptVerifyXmlTransactionResult", filename)
            if xmlFile == nil then return false, "Could not verify saved placeables.xml" end
            for _, change in ipairs(placeableChanges) do
                local key = change.xmlKey
                if not change.metadataOnly and (xmlFile:getString(key .. "#position") ~= change.persistedPosition
                    or xmlFile:getString(key .. "#rotation") ~= change.persistedRotation) then
                    xmlFile:delete()
                    return false, tostring(change.entry.runtimeKey) .. ": Saved transform verification failed"
                end
                if change.syncMetadata then
                    local metadataOk, metadataField
                    if change.metadataField ~= nil then
                        metadataField = change.metadataField
                        metadataOk = MPTPlaceableMetadata.matchesXmlField(
                            xmlFile,
                            key,
                            metadataField,
                            change.attrs[metadataField]
                        )
                    else
                        metadataOk, metadataField = MPTPlaceableMetadata.matchesXmlValues(xmlFile, key, change.attrs)
                    end
                    if not metadataOk then
                        xmlFile:delete()
                        return false, string.format("%s: Saved metadata '%s' verification failed", tostring(change.entry.runtimeKey), tostring(metadataField))
                    end
                end
            end
            local persistedFenceGroups = fenceGroups
            if fencePlaceableMergePlan ~= nil then
                persistedFenceGroups = {}
                for _, group in ipairs(fenceGroups) do
                    if group.entry == nil or not fencePlaceableMergeUniqueIds[group.entry.uniqueId] then
                        table.insert(persistedFenceGroups, group)
                    end
                end
            end
            local fencesOk, fencesError = MPTXmlTransaction.verifyFenceGroups(xmlFile, persistedFenceGroups, true)
            if options.normalizeTransforms ~= false and #placeableChanges > 0 then
                for _, key in xmlFile:iterator("placeables.placeable") do
                    local position = xmlFile:getString(key .. "#position")
                    local rotation = xmlFile:getString(key .. "#rotation")
                    local normalizedPosition = M79Utils.normalizePosition(position)
                    local normalizedRotation = M79Utils.normalizeRotation(rotation)
                    if normalizedPosition ~= nil and normalizedRotation ~= nil
                        and (position ~= normalizedPosition or rotation ~= normalizedRotation) then
                        xmlFile:delete()
                        return false, "Saved transform normalization verification failed at " .. tostring(key)
                    end
                end
            end
            xmlFile:delete()
            if not fencesOk then return false, fencesError end
            local mergedOk, mergedError = verifyMergedFencePlaceables(
                filename,
                writeResult.fencePlaceableMerges
            )
            if not mergedOk then return false, mergedError end
            local targets = {}
            for _, group in ipairs(persistedFenceGroups) do
                local entry = group.entry
                table.insert(targets, {
                    root = entry.key .. (group.auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"),
                    fenceXml = MPTFencePreview.getSegmentDesignFilename(entry, group.auxiliary)
                })
            end
            if #writeResult.fencePlaceableMerges > 0 then
                local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptFenceOrderMergeTargets")
                if state == nil then return false, stateError end
                for _, merge in ipairs(writeResult.fencePlaceableMerges) do
                    local target = state.entriesByUniqueId[merge.targetUniqueId][1]
                    merge.segmentRoot = target.key .. ".newFence.segment"
                    table.insert(targets, {root = merge.segmentRoot, fenceXml = merge.fenceXml})
                end
            end
            local sorted, order = MPTXmlTransaction.normalizeFenceSegments(filename, targets)
            if not sorted then return false, order end
            writeResult.fenceOrder = order
            for _, merge in ipairs(writeResult.fencePlaceableMerges) do
                merge.newIndexByOld = order[merge.segmentRoot].newIndexByOld
            end

            return true, writeResult
        end
    })
end
