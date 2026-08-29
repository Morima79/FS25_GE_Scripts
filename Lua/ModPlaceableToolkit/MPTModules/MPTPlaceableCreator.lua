-- Author: Morima79
-- Name: MPTPlaceableCreator
-- Description: Creation workflows for mod previews and GIANTS preplaced placeables
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableCreator = {}
MPTPlaceableCreator.CONVERTED_PARENT_NAME = "preplacedPlaceables"

local isBlank = M79Utils.isBlank

local function startsWithPath(filename, directory)
    local normalizedFilename = M79Utils.normalizeSlashes(filename)
    local normalizedDirectory = M79Utils.ensureTrailingSlash(directory)
    return string.sub(string.lower(normalizedFilename), 1, #normalizedDirectory) == string.lower(normalizedDirectory)
end

local function rememberPlaceableDirectory(toolkit, settingKey, filename)
    toolkit.settings[settingKey] = MPTPlaceableCreator.getDialogDirectory(filename)
    toolkit:saveSettings()
end

local function reportCreatorError(toolkit, title, message)
    local errorMessage = tostring(message)
    local statusMessage = tostring(title) .. ": " .. errorMessage
    if toolkit ~= nil and type(toolkit.setUIError) == "function" then
        toolkit:setUIError(statusMessage)
    else
        printError("[MPT] " .. statusMessage)
    end
    MPTDialog.showMessage(title, errorMessage)
end

function MPTPlaceableCreator.getDialogStartPath(toolkit, settingKey, firstFallback, secondFallback)
    local lastFilename = toolkit.settings[settingKey]
    if not isBlank(lastFilename) then
        return MPTPlaceableCreator.getDialogDirectory(lastFilename)
    end
    if not isBlank(firstFallback) then
        return firstFallback
    end
    return secondFallback or ""
end

function MPTPlaceableCreator.getDialogDirectory(path)
    if isBlank(path) then
        return path
    end
    local normalizedPath = M79Utils.normalizeSlashes(path)
    if string.lower(string.sub(normalizedPath, -4)) == ".xml" then
        return M79Utils.dirname(normalizedPath)
    end
    return normalizedPath
end

function MPTPlaceableCreator.getDisplayedPath(toolkit, widgetKey, settingKey)
    local widget = toolkit[widgetKey]
    if widget ~= nil and widget.getValue ~= nil then
        local displayedPath = widget:getValue()
        if not isBlank(displayedPath) then
            return displayedPath
        end
    end
    return toolkit.settings[settingKey]
end

function MPTPlaceableCreator.getMapModRoot(toolkit)
    local modDescFilename = toolkit.settings.modDescFilename
    if isBlank(modDescFilename) and toolkit.findMapModDescFilename ~= nil then
        modDescFilename = toolkit:findMapModDescFilename()
    end
    if isBlank(modDescFilename) then
        return nil
    end
    return M79Utils.dirname(modDescFilename)
end

function MPTPlaceableCreator.classifyModXmlPath(filename, modExtractFolder)
    if isBlank(filename) or isBlank(modExtractFolder) then
        return nil, "Extracted mods folder is not configured; configure it in the Toolkit paths before selecting a mod XML"
    end

    local normalizedFilename = M79Utils.normalizeSlashes(filename)
    local normalizedRoot = M79Utils.ensureTrailingSlash(modExtractFolder)
    if not startsWithPath(normalizedFilename, normalizedRoot) then
        return nil, "Selected XML is outside the extracted mods folder; select an XML below <Extracted Mods Folder>/<ModName>/"
    end

    local relativeFilename = string.sub(normalizedFilename, #normalizedRoot + 1)
    local modName, modRelativeFilename = relativeFilename:match("^([^/]+)/(.+)$")
    if isBlank(modName) or isBlank(modRelativeFilename) then
        return nil, "Selected XML must be inside a mod subfolder; select an XML below <Extracted Mods Folder>/<ModName>/"
    end
    if string.lower(string.sub(modRelativeFilename, -4)) ~= ".xml" then
        return nil, "Selected file is not an XML file; select the placeable's XML file"
    end

    return {
        absoluteFilename = normalizedFilename,
        modName = modName,
        modRoot = M79Utils.joinPath(normalizedRoot, modName),
        relativeFilename = modRelativeFilename,
        gameFilename = "$moddir$" .. modName .. "/" .. modRelativeFilename
    }
end

function MPTPlaceableCreator.convertPreplacedPath(toolkit, filename)
    local normalizedFilename = M79Utils.normalizeSlashes(filename)
    local mapModRoot = MPTPlaceableCreator.getMapModRoot(toolkit)
    if not isBlank(mapModRoot) and startsWithPath(normalizedFilename, mapModRoot) then
        return string.sub(normalizedFilename, #M79Utils.ensureTrailingSlash(mapModRoot) + 1), "map"
    end

    local gameBasePath = M79Utils.ensureTrailingSlash(EditorUtils.getGameBasePath())
    if startsWithPath(normalizedFilename, gameBasePath) then
        return "$" .. string.sub(normalizedFilename, #gameBasePath + 1), "basegame"
    end

    return nil, nil, "Select a placeable XML from the current map or the base game"
end

function MPTPlaceableCreator.canConvertEntry(entry)
    if entry == nil then
        return false, "No placeable is selected; select one temporary Basegame or map placeable in the Toolkit Tree"
    end
    if entry.isPreplaced then
        return false, "Selected placeable is already preplaced; use the existing Scenegraph object or select a temporary placeable"
    end
    if entry.status ~= nil and entry.status.duplicateUniqueId then
        return false, "Selected placeable has a duplicate uniqueId; resolve the duplicate with Validate Data and reload XML data"
    end
    if entry.status ~= nil and entry.status.duplicateUniqueIdIdentity then
        return false, "Selected placeable has a duplicate generated uniqueId identity; resolve the colliding hash identities with Validate Data and reload XML data"
    end
    if entry.sourceType ~= "basegame" and entry.sourceType ~= "map" then
        return false, "Only Basegame and map placeables can be converted; select a Basegame or map entry instead"
    end
    if entry.isFence or entry.isRiceField then
        return false, "Fence and rice field placeables cannot be converted safely; use the fence workflow or keep the RiceField XML-managed"
    end
    if isBlank(entry.filename) then
        return false, "Selected placeable has no source XML filename; correct the map XML entry and reload XML data"
    end
    return true, nil
end

function MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if parentNode == nil or parentNode == 0 or not entityExists(parentNode) then
        return false, "The selected Scenegraph node is invalid; select one existing permanent map node as the parent."
    end

    local currentNode = parentNode
    local rootNode = getRootNode()
    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) do
        if M79Utils.toBool(getUserAttribute(currentNode, "mptTemporary")) then
            return false, "The selected Scenegraph node is inside the temporary ModPlaceableToolkit tree; select a permanent map node outside that tree."
        end
        if getUserAttribute(currentNode, "onCreate") == "Placeable.onCreate" then
            return false, "The selected Scenegraph node is a preplaced placeable or is inside one; select its permanent parent outside the preplaced object."
        end
        if currentNode == rootNode then
            break
        end
        currentNode = getParent(currentNode)
    end
    return true, nil
end

function MPTPlaceableCreator.resolveSelectedPreplacedParent(selectedNode)
    if selectedNode == nil or selectedNode == 0 or not entityExists(selectedNode) then
        return selectedNode, false
    end

    local currentNode = selectedNode
    local rootNode = getRootNode()
    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) do
        if M79Utils.toBool(getUserAttribute(currentNode, "mptTemporary")) then
            return selectedNode, false
        end
        if getUserAttribute(currentNode, "onCreate") == "Placeable.onCreate" then
            return getParent(currentNode), true
        end
        if currentNode == rootNode then
            break
        end
        currentNode = getParent(currentNode)
    end
    return selectedNode, false
end

local function getTerrainSpawnPosition()
    local x, y, z = localToWorld(getCamera(), 0, 0, -75)
    local dirX, dirY, dirZ = localDirectionToWorld(getCamera(), 0, 0, -1)
    local cameraX, cameraY, cameraZ = getWorldTranslation(getCamera())
    local target = {}
    target.findTerrainPositionCallback = function(_, hitObjectId, hitX, hitY, hitZ)
        x, y, z = hitX, hitY, hitZ
    end
    raycastAll(cameraX, cameraY, cameraZ, dirX, dirY, dirZ, 500, "findTerrainPositionCallback", target, CollisionFlag.TERRAIN)
    return x, y, z
end

MPTPlaceableCreator.getTerrainSpawnPosition = getTerrainSpawnPosition

local function resolveConversionDefinition(toolkit, entry)
    if entry.resolvedDefinition ~= nil then
        return entry.resolvedDefinition, nil
    end
    local context = {
        gamePath = EditorUtils.getGameBasePath(),
        modExtractFolder = toolkit.settings.modExtractFolder,
        modDescFilename = toolkit.settings.modDescFilename,
        mapRoot = MPTPlaceableCreator.getMapModRoot(toolkit),
        modName = entry.modName,
        sourceType = entry.sourceType,
        storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping
    }
    local resolvedXml, _, resolveError = MPTPathResolver.resolvePlaceableXml(entry, context)
    if isBlank(resolvedXml) then return nil, resolveError end
    local definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(resolvedXml, context)
    if definition == nil then return nil, definitionError end
    entry.resolvedXmlFilename = resolvedXml
    entry.resolvedDefinition = definition
    return definition, nil
end

local function getConversionTransform(toolkit, entry)
    local preview = toolkit.previewNodesByRuntimeKey ~= nil
        and toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        or nil
    if preview ~= nil and preview ~= 0 and entityExists(preview) then
        local x, y, z = getWorldTranslation(preview)
        local rx, ry, rz = getWorldRotation(preview)
        return {x, y, z}, {rx, ry, rz}
    end
    local x, y, z = M79Utils.parseVec3(entry.position)
    local rx, ry, rz = M79Utils.parseVec3(entry.rotation)
    if x == nil or rx == nil then
        return nil, nil, "Selected placeable has no valid transform"
    end
    return {x, y, z}, {math.rad(rx), math.rad(ry), math.rad(rz)}, nil
end

local function getOrCreateConvertedParent()
    local rootNode = getRootNode()
    local parentNode = getChild(rootNode, MPTPlaceableCreator.CONVERTED_PARENT_NAME)
    if parentNode ~= nil and parentNode ~= 0 and entityExists(parentNode) then
        local valid, validationError = MPTPlaceableCreator.validatePreplacedParent(parentNode)
        if not valid then return nil, false, validationError end
        return parentNode, false, nil
    end
    parentNode = createTransformGroup(MPTPlaceableCreator.CONVERTED_PARENT_NAME)
    link(rootNode, parentNode)
    return parentNode, true, nil
end

local function deleteEmptyConvertedParent(parentNode, wasCreated)
    if wasCreated and parentNode ~= nil and parentNode ~= 0 and entityExists(parentNode)
        and getNumOfChildren(parentNode) == 0 then
        delete(parentNode)
    end
end

function MPTPlaceableCreator.getConvertedUniqueId(uniqueId, rootName)
    local identity = M79Utils.getGeneratedPlaceableUniqueIdIdentity(uniqueId)
    if identity == nil then return uniqueId end
    local name = string.trim(rootName or "")
    if not string.startsWith(name, "preplaced_") then
        name = "preplaced_" .. name
    end
    return name .. "_0" .. identity
end

local function hasPreplacedIdentityCollision(node, ownNode, comparisonKey)
    if node ~= ownNode and getUserAttribute(node, "onCreate") == "Placeable.onCreate" then
        local uniqueId = getUserAttribute(node, "uniqueId")
        if not isBlank(uniqueId)
            and M79Utils.getPlaceableUniqueIdComparisonKey(uniqueId) == comparisonKey then
            return true
        end
    end
    for index = 0, getNumOfChildren(node) - 1 do
        if hasPreplacedIdentityCollision(getChildAt(node, index), ownNode, comparisonKey) then
            return true
        end
    end
    return false
end

local function createConvertedPreplacedNode(toolkit, entry, uniqueId, position, rotation)
    local definition, definitionError = resolveConversionDefinition(toolkit, entry)
    if definition == nil then return nil, nil, false, definitionError end

    local i3d, failedReason = createI3DReference(definition.i3dFilename, true)
    if i3d == nil or failedReason ~= LoadI3DFailedReason.NONE then
        return nil, nil, false, "Placeable I3D could not be loaded: " .. tostring(definition.i3dFilename)
    end
    for _, warning in ipairs(MPTPathResolver.applyDeletedNodes(i3d, definition.deletedNodes, definition.i3dMappings)) do
        printWarning("[MPT] " .. warning)
    end

    local parentNode, parentWasCreated, parentError = getOrCreateConvertedParent()
    if parentNode == nil then
        delete(i3d)
        return nil, nil, false, parentError
    end
    local rootNode = createTransformGroup("preplaced_" .. getName(i3d))
    setLockedGroup(rootNode, true)
    link(parentNode, rootNode)
    local placeableNode = createTransformGroup("placeable")
    link(rootNode, placeableNode)
    link(placeableNode, i3d)
    local propsNode = createTransformGroup("props")
    link(rootNode, propsNode)
    local aiSplinesNode = createTransformGroup("aiSplines")
    link(rootNode, aiSplinesNode)
    MPTPreviewManager.loadDynamicallyLoadedParts(rootNode, definition, entry.filename)
    MPTPreviewManager.hideAuxiliaryNodes(rootNode)

    local preplacedEntry = {
        isPreplaced = true,
        sourceType = entry.sourceType,
        filename = entry.filename,
        uniqueId = uniqueId,
        boughtWithFarmlandOverwrite = entry.boughtWithFarmlandOverwrite,
        boughtWithFarmlandOverwriteExists = entry.boughtWithFarmlandOverwriteExists,
        canBeDeletedOverwrite = entry.canBeDeletedOverwrite,
        canBeDeletedOverwriteExists = entry.canBeDeletedOverwriteExists,
        farmId = entry.farmId,
        displayName = entry.displayName,
        nameL10nKey = entry.nameL10nKey,
        customImageFilename = entry.customImageFilename,
        customImageElementExists = entry.customImageElementExists,
        xmlMetadata = entry.xmlMetadata
    }
    MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(rootNode, preplacedEntry)
    MPTPlaceableMetadata.syncOptionalPreplacedUserAttributes(rootNode, preplacedEntry)
    setWorldTranslation(rootNode, position[1], position[2], position[3])
    setWorldRotation(rootNode, rotation[1], rotation[2], rotation[3])
    return rootNode, parentNode, parentWasCreated, nil
end

local function restoreConversion(toolkit, backupFilename, rootNode, parentNode, parentWasCreated, entry)
    local restored, restoreError = MPTXmlTransaction.restoreBackup(
        backupFilename,
        toolkit.settings.placeablesConfigFilename
    )
    if restored then
        if rootNode ~= nil and rootNode ~= 0 and entityExists(rootNode) then delete(rootNode) end
        deleteEmptyConvertedParent(parentNode, parentWasCreated)
    end
    toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    local restoredEntry = toolkit.placeablesByRuntimeKey[entry.runtimeKey]
    if restored and restoredEntry ~= nil then
        toolkit:recreateModPlaceableNodeFromConfig(restoredEntry)
        toolkit:refreshPreviewNodeIndex()
    end
    return restored, restoreError
end

function MPTPlaceableCreator.convertSelectedPlaceable(toolkit, entry)
    local eligible, eligibilityError = MPTPlaceableCreator.canConvertEntry(entry)
    if not eligible then return false, eligibilityError end
    local position, rotation, transformError = getConversionTransform(toolkit, entry)
    if position == nil then return false, transformError end

    local uniqueId = entry.uniqueId
    local rootNode, parentNode, parentWasCreated, createError = createConvertedPreplacedNode(
        toolkit,
        entry,
        isBlank(uniqueId) and "mptPendingConversionId" or uniqueId,
        position,
        rotation
    )
    if rootNode == nil then return false, createError end
    if isBlank(uniqueId) then
        removeUserAttribute(rootNode, "uniqueId")
        uniqueId = toolkit:createNewUniqueId(rootNode)
    else
        uniqueId = MPTPlaceableCreator.getConvertedUniqueId(uniqueId, getName(rootNode))
        setUserAttribute(rootNode, "uniqueId", UserAttributeType.STRING, uniqueId)
    end
    local comparisonKey = M79Utils.getPlaceableUniqueIdComparisonKey(uniqueId)
    if hasPreplacedIdentityCollision(getRootNode(), rootNode, comparisonKey) then
        delete(rootNode)
        deleteEmptyConvertedParent(parentNode, parentWasCreated)
        return false, "Converted uniqueId identity already exists in the Scenegraph: " .. tostring(uniqueId)
    end

    local converted, transaction = MPTXmlTransaction.convertToPreplaced(
        toolkit,
        toolkit.settings.placeablesConfigFilename,
        entry,
        uniqueId
    )
    if not converted then
        delete(rootNode)
        deleteEmptyConvertedParent(parentNode, parentWasCreated)
        return false, transaction
    end

    local previewDeleted, previewDeleteResult = MPTPreviewManager.deletePreviewNodesByRuntimeKey(entry.runtimeKey)
    if not previewDeleted then
        local restored, restoreError = restoreConversion(
            toolkit,
            transaction.backupFilename,
            rootNode,
            parentNode,
            parentWasCreated,
            entry
        )
        return false, restored
            and ("Preview deletion failed; map XML was restored: " .. tostring(previewDeleteResult))
            or string.format("Preview deletion failed and XML rollback failed: %s; rollback: %s", tostring(previewDeleteResult), tostring(restoreError))
    end

    local cacheOk = toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    local convertedEntry = toolkit.placeablesByUniqueId[uniqueId]
    if not cacheOk or convertedEntry == nil or not convertedEntry.isPreplaced then
        local restored, restoreError = restoreConversion(
            toolkit,
            transaction.backupFilename,
            rootNode,
            parentNode,
            parentWasCreated,
            entry
        )
        return false, restored
            and "Converted placeable was not found after cache refresh; map XML was restored"
            or "Converted placeable cache refresh failed and XML rollback failed: " .. tostring(restoreError)
    end
    local husbandryFenceSummary = nil
    if convertedEntry.hasHusbandryFence then
        husbandryFenceSummary = toolkit:loadHusbandryFencePreviews({convertedEntry})
        if husbandryFenceSummary.failed > 0 then
            printWarning(string.format(
                "[MPT] converted stall '%s', but its husbandry fence preview could not be reloaded",
                tostring(uniqueId)
            ))
        end
    end
    if toolkit.ui ~= nil then
        toolkit.ui:selectPlaceableByUniqueId(uniqueId)
    else
        M79Utils.selectAndRefresh(rootNode)
    end
    return true, {
        entry = convertedEntry,
        node = rootNode,
        uniqueId = uniqueId,
        backupFilename = transaction.backupFilename,
        previewsDeleted = previewDeleteResult,
        husbandryFenceSummary = husbandryFenceSummary
    }
end

function MPTPlaceableCreator.promptConvertSelectedPlaceable(toolkit)
    local entry = toolkit.placeablesByRuntimeKey[toolkit.selectedPlaceableRuntimeKey]
    local eligible, eligibilityError = MPTPlaceableCreator.canConvertEntry(entry)
    if not eligible then
        reportCreatorError(toolkit, "Convert Placeable failed", eligibilityError)
        return false
    end
    MPTDialog.showYesNo("Convert selected placeable?", string.format(
        "Convert the selected placeable into a real preplaced Scenegraph object?\n\nName: %s\nSource: %s\nUniqueId: %s\n\nThe required XML attributes are changed atomically and a backup is created. Save the map afterwards to persist the new Scenegraph object.",
        M79Utils.getPlaceableDisplayName(entry),
        tostring(entry.sourceType),
        isBlank(entry.uniqueId) and "will be generated" or tostring(entry.uniqueId)
    ), function(yes)
        if not yes then return end
        local converted, result = MPTPlaceableCreator.convertSelectedPlaceable(toolkit, entry)
        if not converted then
            reportCreatorError(toolkit, "Convert Placeable failed", result)
            return
        end
        toolkit:setUIStatusSilent(string.format("Converted placeable '%s'", result.uniqueId))
        print(string.format(
            "[MPT] converted placeable '%s'; removed %d preview node(s); backup: %s",
            result.uniqueId,
            result.previewsDeleted,
            result.backupFilename
        ))
    end)
    return true
end

local function snapshotPlaceablesXml(filename)
    local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptAddPlaceableSnapshot")
    if state == nil then return nil, nil, stateError end
    local snapshot = {}
    local existingUniqueIds = {}
    for _, entry in ipairs(state.entries) do
        local uniqueId = entry.uniqueId
        if not isBlank(uniqueId) then
            existingUniqueIds[uniqueId] = true
        end
        table.insert(snapshot, entry.snapshot)
    end
    return snapshot, existingUniqueIds, nil
end

local function writeHusbandryFenceSegments(xmlFile, key, segments)
    for segmentIndex, segment in ipairs(segments or {}) do
        local segmentKey = string.format("%s.husbandryFence.fence.segment(%d)", key, segmentIndex - 1)
        xmlFile:setString(segmentKey .. "#id", segment.id)
        xmlFile:setString(segmentKey .. "#start", segment.start)
        xmlFile:setString(segmentKey .. "#end", segment["end"])
    end
end

local function verifyHusbandryFenceSegments(xmlFile, key, segments)
    segments = segments or {}
    for segmentIndex, segment in ipairs(segments) do
        local segmentKey = string.format("%s.husbandryFence.fence.segment(%d)", key, segmentIndex - 1)
        if xmlFile:getString(segmentKey .. "#id") ~= segment.id
            or xmlFile:getString(segmentKey .. "#start") ~= segment.start
            or xmlFile:getString(segmentKey .. "#end") ~= segment["end"] then
            return false
        end
    end
    return not xmlFile:hasProperty(string.format(
        "%s.husbandryFence.fence.segment(%d)",
        key,
        #segments
    ))
end

local function appendPreplacedPlaceable(toolkit, uniqueId, boughtWithFarmlandOverwrite, husbandryFenceSegments)
    local mapFilename = toolkit.settings.placeablesConfigFilename
    if isBlank(mapFilename) or not fileExists(mapFilename) then
        return false, "Map placeables XML is missing"
    end

    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = mapFilename,
        preflight = function()
            local snapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
            if snapshot == nil then return false, snapshotError end
            return true, {snapshot = snapshot, existingUniqueIds = existingUniqueIds}
        end,
        revalidate = function(beforeState)
            local snapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
            if snapshot == nil then return false, snapshotError end
            if not MPTXmlTransaction.snapshotsMatch(beforeState.snapshot, snapshot) then
                return false, "Map placeables XML changed while the backup was created"
            end
            if existingUniqueIds[uniqueId] then
                return false, "The generated unique ID already exists in placeables.xml"
            end
            return true, {snapshot = snapshot, existingUniqueIds = existingUniqueIds}
        end,
        write = function(currentState)
            local xmlFile = XMLFile.load("mptAddPreplacedPlaceable", mapFilename)
            if xmlFile == nil then return false, "Could not reopen map placeables XML" end
            local key
            local ok, writeError = pcall(function()
                key = string.format("placeables.placeable(%d)", #currentState.snapshot)
                xmlFile:setBool(key .. "#isPreplaced", true)
                xmlFile:setString(key .. "#uniqueId", uniqueId)
                if boughtWithFarmlandOverwrite then
                    xmlFile:setBool(key .. "#boughtWithFarmlandOverwrite", true)
                end
                writeHusbandryFenceSegments(xmlFile, key, husbandryFenceSegments)
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, {key = key}
        end,
        writeErrorPrefix = "Could not append the preplaced placeable: ",
        restoredSuffix = "; the original file was restored from backup",
        verify = function(beforeState, currentState, writeResult)
            local verifyFile = XMLFile.load("mptVerifyAddedPreplacedPlaceable", mapFilename)
            if verifyFile == nil then return false, "Could not verify the new map placeables XML entry" end
            local key = writeResult.key
            local verified = verifyFile:getBool(key .. "#isPreplaced", false)
                and verifyFile:getString(key .. "#uniqueId") == uniqueId
                and (not boughtWithFarmlandOverwrite or verifyFile:getBool(key .. "#boughtWithFarmlandOverwrite", false))
            verified = verified and verifyHusbandryFenceSegments(verifyFile, key, husbandryFenceSegments)
            verifyFile:delete()
            if not verified then return false, "New preplaced placeable entry could not be verified" end
            local finalSnapshot, _, snapshotError = snapshotPlaceablesXml(mapFilename)
            if finalSnapshot == nil then return false, snapshotError end
            if #finalSnapshot ~= #beforeState.snapshot + 1 then
                return false, "XML append changed the placeable count unexpectedly"
            end
            for index, value in ipairs(beforeState.snapshot) do
                if finalSnapshot[index] ~= value then
                    return false, "XML append changed existing entries"
                end
            end
            return true, finalSnapshot
        end
    })
    if not transactionOk then return false, transaction end
    return true, transaction.backupFilename
end

local function appendModPlaceable(toolkit, selected)
    local mapFilename = toolkit.settings.placeablesConfigFilename
    if isBlank(mapFilename) or not fileExists(mapFilename) then
        return false, "Map placeables XML is missing"
    end

    local definition, definitionError = selected.definition, nil
    if definition == nil then
        definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(selected.absoluteFilename, {
            sourceType = selected.sourceType or "mod",
            modName = selected.modName,
            modRoot = selected.modRoot,
            mapRoot = selected.mapRoot,
            gamePath = selected.gamePath,
            modExtractFolder = toolkit.settings.modExtractFolder
        })
    end
    if definition == nil then
        return false, definitionError
    end
    local defaultFenceSegmentInfo, segmentInfoError
    if isBlank(selected.defaultFenceSegmentId) then
        defaultFenceSegmentInfo, segmentInfoError = MPTFencePreview.getDefaultSegmentInfo(selected.absoluteFilename)
    else
        defaultFenceSegmentInfo, segmentInfoError = MPTFencePreview.getSegmentInfo(
            selected.absoluteFilename,
            selected.defaultFenceSegmentId
        )
        if defaultFenceSegmentInfo == nil then return false, segmentInfoError end
    end
    local defaultFenceSegmentId = defaultFenceSegmentInfo ~= nil and defaultFenceSegmentInfo.id or nil
    local initialFenceLength = defaultFenceSegmentInfo ~= nil and defaultFenceSegmentInfo.panelLength or nil
    local isFence = defaultFenceSegmentId ~= nil

    local x, y, z
    if selected.spawnPosition ~= nil then
        x, y, z = selected.spawnPosition.x, selected.spawnPosition.y, selected.spawnPosition.z
    else
        x, y, z = getTerrainSpawnPosition()
    end
    local position = isFence and M79Utils.fmtPos(0, -151, 0) or M79Utils.fmtPos(x, y, z)
    local fenceStart = M79Utils.fmtPos(x, y, z)
    local fenceEnd = M79Utils.fmtPos(x + (initialFenceLength or 0), y, z)
    local rotation = M79Utils.fmtRotDeg(0, 0, 0)
    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = mapFilename,
        preflight = function()
            local snapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
            if snapshot == nil then return false, snapshotError end
            return true, {snapshot = snapshot, existingUniqueIds = existingUniqueIds}
        end,
        revalidate = function(beforeState)
            local snapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
            if snapshot == nil then return false, snapshotError end
            if not MPTXmlTransaction.snapshotsMatch(beforeState.snapshot, snapshot) then
                return false, "Map placeables XML changed while the backup was created"
            end
            return true, {snapshot = snapshot, existingUniqueIds = existingUniqueIds}
        end,
        write = function(currentState)
            local identity = table.concat({selected.gameFilename, position, rotation, tostring(#currentState.snapshot)}, "|")
            local uniqueId = Utils.getUniqueId(identity, currentState.existingUniqueIds, "placeable")
            local key = string.format("placeables.placeable(%d)", #currentState.snapshot)
            local xmlFile = XMLFile.load("mptAddRuntimePlaceable", mapFilename)
            if xmlFile == nil then return false, "Could not reopen map placeables XML" end
            local ok, writeError = pcall(function()
                if not isBlank(selected.modName) then
                    xmlFile:setString(key .. "#modName", selected.modName)
                end
                xmlFile:setString(key .. "#filename", selected.gameFilename)
                xmlFile:setString(key .. "#uniqueId", uniqueId)
                xmlFile:setString(key .. "#position", position)
                xmlFile:setString(key .. "#rotation", rotation)
                MPTPlaceableMetadata.writeXml(xmlFile, key, {
                    boughtWithFarmlandOverwrite = true
                })
                if isFence then
                    local segmentKey = key .. ".newFence.segment(0)"
                    xmlFile:setString(segmentKey .. "#id", defaultFenceSegmentId)
                    xmlFile:setString(segmentKey .. "#start", fenceStart)
                    xmlFile:setString(segmentKey .. "#end", fenceEnd)
                end
                writeHusbandryFenceSegments(xmlFile, key, selected.husbandryFenceSegments)
                local saveResult = xmlFile:save()
                if saveResult == false then error("XMLFile.save returned false") end
            end)
            xmlFile:delete()
            if not ok then return false, writeError end
            return true, {key = key, uniqueId = uniqueId}
        end,
        writeErrorPrefix = "Could not append the placeable: ",
        verify = function(beforeState, currentState, writeResult)
            local verifyFile = XMLFile.load("mptVerifyAddedRuntimePlaceable", mapFilename)
            if verifyFile == nil then return false, "Could not verify the new map placeables XML entry" end
            local key = writeResult.key
            local verified = (isBlank(selected.modName)
                    or verifyFile:getString(key .. "#modName") == selected.modName)
                and verifyFile:getString(key .. "#filename") == selected.gameFilename
                and verifyFile:getString(key .. "#uniqueId") == writeResult.uniqueId
                and verifyFile:getString(key .. "#position") == position
                and verifyFile:getString(key .. "#rotation") == rotation
                and verifyFile:getBool(key .. "#boughtWithFarmlandOverwrite", false)
                and (not isFence
                    or verifyFile:getString(key .. ".newFence.segment(0)#id") == defaultFenceSegmentId
                    and verifyFile:getString(key .. ".newFence.segment(0)#start") == fenceStart
                    and verifyFile:getString(key .. ".newFence.segment(0)#end") == fenceEnd)
                and verifyHusbandryFenceSegments(verifyFile, key, selected.husbandryFenceSegments)
            verifyFile:delete()
            if not verified then return false, "New placeable entry could not be verified" end
            local finalSnapshot, _, snapshotError = snapshotPlaceablesXml(mapFilename)
            if finalSnapshot == nil then return false, snapshotError end
            if #finalSnapshot ~= #beforeState.snapshot + 1 then
                return false, "XML append changed the placeable count unexpectedly"
            end
            for index, value in ipairs(beforeState.snapshot) do
                if finalSnapshot[index] ~= value then
                    return false, "XML append changed existing entries"
                end
            end
            return true, finalSnapshot
        end
    })
    if not transactionOk then return false, transaction end
    local backupFilename = transaction.backupFilename
    local uniqueId = transaction.writeResult.uniqueId

    local finalized, finalizedResult = MPTPlaceableCreator.finalizeAddedModPlaceable(toolkit, uniqueId)
    if not finalized then return false, finalizedResult end
    local entry = finalizedResult.entry
    local previewOrError = finalizedResult.node
    local dependencySummary = toolkit:CheckDependencies({suppressMessage = true})
    return true, {
        backupFilename = backupFilename,
        dependencySummary = dependencySummary,
        uniqueId = uniqueId,
        entry = entry,
        node = previewOrError,
        isFence = isFence,
        initialFenceLength = initialFenceLength,
        husbandryFenceMode = selected.husbandryFenceMode
    }
end

function MPTPlaceableCreator.finalizeAddedModPlaceable(toolkit, uniqueId)
    local cacheOk = toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    local entry = toolkit.placeablesByUniqueId[uniqueId]
    if not cacheOk or entry == nil then
        if toolkit.ui ~= nil then toolkit.ui:refreshWidgets(true, true) end
        return false, "New placeable was saved but not found in the refreshed cache"
    end

    local loaded, previewOrError = toolkit:recreateModPlaceableNodeFromConfig(entry)
    if not loaded then
        -- Keep the newly written, but unloaded entry visible without causing a
        -- second rebuild on the successful creator path.
        if toolkit.ui ~= nil then toolkit.ui:refreshWidgets(true, true) end
        return false, "New placeable was saved but its preview failed: " .. tostring(previewOrError)
    end

    local husbandryFenceSummary = nil
    if entry.hasHusbandryFence then
        husbandryFenceSummary = toolkit:loadHusbandryFencePreviews({entry})
        if husbandryFenceSummary.failed > 0 then
            printWarning(string.format(
                "[MPT] added mod stall '%s', but its husbandry fence preview could not be loaded",
                tostring(uniqueId)
            ))
        end
    end

    -- recreateModPlaceableNodeFromConfig updates both preview lookup tables for
    -- the new node. The cache reload already indexed every existing preview, so
    -- another global Scenegraph scan is unnecessary here.
    if toolkit.ui ~= nil then
        toolkit.ui:selectPlaceableByUniqueId(uniqueId)
    else
        M79Utils.selectAndRefresh(previewOrError)
    end
    return true, {
        entry = entry,
        node = previewOrError,
        husbandryFenceSummary = husbandryFenceSummary
    }
end

function MPTPlaceableCreator.buildFenceCatalogSelection(toolkit, fence)
    if toolkit == nil or fence == nil then
        return nil, "Fence catalog selection is missing"
    end
    if isBlank(fence.resolvedFilename) or not fileExists(fence.resolvedFilename) then
        return nil, "Selected fence XML is missing"
    end
    if isBlank(fence.placeableFilename) then
        return nil, "Selected fence has no map-compatible XML filename"
    end
    local segmentId, segmentError = MPTFenceCatalog.getDefaultSegmentId(fence.resolvedFilename)
    if segmentId == nil then
        return nil, segmentError or "Selected XML has no normal fence segment"
    end
    if not isBlank(fence.defaultSegmentId) and fence.defaultSegmentId ~= segmentId then
        return nil, "Fence catalog changed while the selection dialog was open"
    end

    local mapRoot = MPTPlaceableCreator.getMapModRoot(toolkit)
    local modRoot = fence.sourceType == "mod" and fence.assetRoot or nil
    if isBlank(modRoot) and fence.sourceType == "mod" and not isBlank(fence.modName)
        and not isBlank(toolkit.settings.modExtractFolder) then
        modRoot = M79Utils.joinPath(toolkit.settings.modExtractFolder, fence.modName)
    end
    return {
        absoluteFilename = fence.resolvedFilename,
        gameFilename = fence.placeableFilename,
        defaultFenceSegmentId = segmentId,
        sourceType = fence.sourceType,
        modName = fence.modName,
        modRoot = modRoot,
        mapRoot = mapRoot,
        gamePath = toolkit.gamePath
    }, nil
end

function MPTPlaceableCreator.addFenceFromCatalog(toolkit, fence)
    local selected, selectionError = MPTPlaceableCreator.buildFenceCatalogSelection(toolkit, fence)
    if selected == nil then return false, selectionError end
    local ok, result = appendModPlaceable(toolkit, selected)
    if not ok then return false, result end
    if result.isFence ~= true then
        return false, "Selected catalog entry did not create a fence"
    end
    return true, result
end

local function buildHusbandryFenceCreationDetails(rootNode, definition, placeableXmlFilename, resolverContext)
    local fenceDefinition, fenceXmlFilename, fenceError = MPTPathResolver.resolveHusbandryFence(
        placeableXmlFilename,
        resolverContext
    )
    if fenceDefinition == nil then
        return nil, "Husbandry fence could not be resolved: " .. tostring(fenceError)
    end
    local standardSegments, standardError = MPTFencePreview.buildHusbandryFenceSegments(
        rootNode,
        definition,
        fenceXmlFilename,
        "standard"
    )
    if standardSegments == nil then
        return nil, "Husbandry fence could not be created: " .. tostring(standardError)
    end
    local stubSegments, stubError, stubDetails = MPTFencePreview.buildHusbandryFenceSegments(
        rootNode,
        definition,
        fenceXmlFilename,
        "stubs"
    )
    return {
        pendingHusbandryFence = true,
        standardSegments = standardSegments,
        stubSegments = stubSegments,
        stubError = stubError,
        stubLength = stubDetails ~= nil and stubDetails.minimumLength or nil
    }, nil
end

local function getHusbandryFenceChoices(creationDetails)
    local choices = {
        {label = "Standard fence", mode = "standard", segments = creationDetails.standardSegments}
    }
    if creationDetails.stubSegments ~= nil then
        table.insert(choices, {
            label = string.format("Start/end pieces (%.3f m)", creationDetails.stubLength or 0),
            mode = "stubs",
            segments = creationDetails.stubSegments
        })
    elseif not isBlank(creationDetails.stubError) then
        printWarning("[MPT] Husbandry fence start/end pieces are unavailable: " .. tostring(creationDetails.stubError))
    end
    table.insert(choices, {label = "Without fence", mode = "none", segments = {}})
    return choices
end

local function promptHusbandryFenceChoice(creationDetails, callback)
    local choices = getHusbandryFenceChoices(creationDetails)
    MPTDialog.showChoice(
        "Add husbandry fence?",
        "The husbandry was placed. Add its configured standard fence, only the minimum supported start/end pieces, or no fence?",
        choices,
        function(choice)
            callback(choice or choices[#choices])
        end,
        "Add",
        "Without fence"
    )
end

local function prepareModHusbandryFenceCreation(toolkit, selected, definition)
    local i3d, failedReason = createI3DReference(definition.i3dFilename, true)
    if i3d == nil or failedReason ~= LoadI3DFailedReason.NONE then
        if i3d ~= nil and i3d ~= 0 and entityExists(i3d) then delete(i3d) end
        return nil, "Placeable I3D could not be loaded: " .. tostring(definition.i3dFilename)
    end
    for _, warning in ipairs(MPTPathResolver.applyDeletedNodes(i3d, definition.deletedNodes, definition.i3dMappings)) do
        printWarning("[MPT] " .. warning)
    end

    local displayName = not isBlank(definition.displayName)
        and not string.startsWith(definition.displayName, "$l10n_")
        and definition.displayName
        or nil
    local rootNode = MPTPreviewManager.createPreviewNode({
        sourceType = selected.sourceType or "mod",
        modName = selected.modName,
        filename = selected.gameFilename,
        xmlFilename = selected.gameFilename,
        displayName = displayName,
        metadataEditable = false
    }, i3d)
    if rootNode == nil then
        if entityExists(i3d) then delete(i3d) end
        return nil, "Temporary husbandry preview could not be created"
    end
    local x, y, z = getTerrainSpawnPosition()
    selected.spawnPosition = {x = x, y = y, z = z}
    setWorldTranslation(rootNode, x, y, z)
    local details, detailsError = buildHusbandryFenceCreationDetails(
        rootNode,
        definition,
        selected.absoluteFilename,
        {
            sourceType = selected.sourceType or "mod",
            modName = selected.modName,
            modRoot = selected.modRoot,
            mapRoot = selected.mapRoot,
            gamePath = selected.gamePath,
            modExtractFolder = toolkit.settings.modExtractFolder
        }
    )
    if details == nil then
        delete(rootNode)
        return nil, detailsError
    end
    details.stagingRoot = rootNode
    return details, detailsError
end

local function addSelectedModPlaceable(toolkit, selected, husbandryFenceChoice)
    if husbandryFenceChoice ~= nil then
        selected.husbandryFenceSegments = husbandryFenceChoice.segments
        selected.husbandryFenceMode = husbandryFenceChoice.mode
    end
    local ok, result = appendModPlaceable(toolkit, selected)
    if not ok then
        reportCreatorError(toolkit, "Add Mod Placeable failed", result)
        return false
    end
    local fenceDescription = result.husbandryFenceMode == "standard" and " with standard husbandry fence"
        or (result.husbandryFenceMode == "stubs" and " with husbandry fence start/end pieces" or "")
    toolkit:setUIStatusSilent(result.isFence
        and string.format("Added fence with initial %.3f m panel (%s)", result.initialFenceLength, result.uniqueId)
        or "Added mod placeable" .. fenceDescription .. " " .. result.uniqueId)
    print(string.format(
        "[MPT] added %s%s '%s'; backup: %s",
        result.isFence and string.format("fence with initial %.3f m panel", result.initialFenceLength) or "mod placeable",
        fenceDescription,
        result.uniqueId,
        result.backupFilename
    ))
    return true
end

function MPTPlaceableCreator.addModPlaceableFromUI(toolkit)
    local settingKey = "lastModPlaceableConfig"
    local startPath = MPTPlaceableCreator.getDialogStartPath(
        toolkit,
        settingKey,
        MPTPlaceableCreator.getDisplayedPath(toolkit, "modExtractFolderText", "modExtractFolder"),
        MPTPlaceableCreator.getMapModRoot(toolkit)
    )
    local filename = openFileDialog(startPath, "Placeable XML File|*.xml")
    if isBlank(filename) then
        return false
    end

    local selected, classifyError = MPTPlaceableCreator.classifyModXmlPath(filename, toolkit.settings.modExtractFolder)
    if selected == nil then
        reportCreatorError(toolkit, "Add Mod Placeable failed", classifyError)
        return false
    end
    rememberPlaceableDirectory(toolkit, settingKey, filename)

    local definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(selected.absoluteFilename, {
        sourceType = "mod",
        modName = selected.modName,
        modRoot = selected.modRoot,
        modExtractFolder = toolkit.settings.modExtractFolder
    })
    if definition == nil then
        reportCreatorError(toolkit, "Add Mod Placeable failed", definitionError)
        return false
    end
    selected.definition = definition
    if definition.husbandryFence ~= nil then
        local creationDetails, creationError = prepareModHusbandryFenceCreation(toolkit, selected, definition)
        if creationDetails == nil then
            reportCreatorError(toolkit, "Add Mod Placeable failed", creationError)
            return false
        end
        promptHusbandryFenceChoice(creationDetails, function(choice)
            if creationDetails.stagingRoot ~= nil
                and creationDetails.stagingRoot ~= 0
                and entityExists(creationDetails.stagingRoot) then
                delete(creationDetails.stagingRoot)
            end
            addSelectedModPlaceable(toolkit, selected, choice)
        end)
        return true
    end
    return addSelectedModPlaceable(toolkit, selected, nil)
end

local finalizePreplacedPlaceable

local function createPreplacedPlaceable(toolkit, isReferenced, parentNode)
    local parentValid, parentError = MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if not parentValid then
        return false, parentError
    end
    if g_terrainNode == nil or g_terrainNode == 0 then
        return false, "No terrain is loaded; open a map with a valid terrain before adding a preplaced placeable"
    end

    local settingKey = "lastPreplacedPlaceableConfig"
    local mapModRoot = MPTPlaceableCreator.getMapModRoot(toolkit)
    local startPath = MPTPlaceableCreator.getDialogStartPath(
        toolkit,
        settingKey,
        mapModRoot,
        M79Utils.joinPath(EditorUtils.getGameBasePath(), "data")
    )
    local xmlFilename = openFileDialog(startPath, "Placeable XML File|*.xml")
    if isBlank(xmlFilename) then
        return nil
    end

    local gameXmlFilename, sourceType, convertError = MPTPlaceableCreator.convertPreplacedPath(toolkit, xmlFilename)
    if gameXmlFilename == nil then
        return false, convertError
    end
    rememberPlaceableDirectory(toolkit, settingKey, xmlFilename)

    local definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(xmlFilename, {
        sourceType = sourceType,
        mapRoot = mapModRoot,
        gamePath = EditorUtils.getGameBasePath()
    })
    if definition == nil then
        return false, definitionError
    end

    local defaultFenceSegmentId = MPTFencePreview.getDefaultSegmentId(xmlFilename)
    if defaultFenceSegmentId ~= nil then
        local added, result = appendModPlaceable(toolkit, {
            absoluteFilename = xmlFilename,
            gameFilename = gameXmlFilename,
            sourceType = sourceType,
            mapRoot = mapModRoot,
            gamePath = EditorUtils.getGameBasePath()
        })
        if not added then return false, result end
        return true, result.node, result.uniqueId, result.backupFilename, true, {
            initialFenceLength = result.initialFenceLength
        }
    end

    local i3d
    local failedReason
    if isReferenced then
        i3d, failedReason = createI3DReference(definition.i3dFilename, true)
    else
        local loadedRoot
        loadedRoot, _, failedReason = loadSharedI3DFile(definition.i3dFilename, false, false)
        if loadedRoot ~= nil and entityExists(loadedRoot) and getNumOfChildren(loadedRoot) > 0 then
            i3d = getChildAt(loadedRoot, 0)
        end
    end
    if i3d == nil or failedReason ~= LoadI3DFailedReason.NONE then
        return false, "Placeable I3D could not be loaded: " .. tostring(definition.i3dFilename)
    end

    for _, warning in ipairs(MPTPathResolver.applyDeletedNodes(i3d, definition.deletedNodes, definition.i3dMappings)) do
        printWarning("[MPT] " .. warning)
    end

    local rootName = getName(i3d)
    local rootNode = createTransformGroup("preplaced_" .. rootName)
    setLockedGroup(rootNode, true)
    link(parentNode, rootNode)

    local placeableNode = createTransformGroup("placeable")
    link(rootNode, placeableNode)
    link(placeableNode, i3d)

    local propsNode = createTransformGroup("props")
    link(rootNode, propsNode)
    local aiSplinesNode = createTransformGroup("aiSplines")
    link(rootNode, aiSplinesNode)
    MPTPreviewManager.loadDynamicallyLoadedParts(rootNode, definition, gameXmlFilename)
    MPTPreviewManager.hideAuxiliaryNodes(rootNode)

    local uniqueId = toolkit:createNewUniqueId(i3d)
    setUserAttribute(rootNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(rootNode, "xmlFilename", UserAttributeType.STRING, gameXmlFilename)
    setUserAttribute(rootNode, "uniqueId", UserAttributeType.STRING, uniqueId)
    setUserAttribute(rootNode, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, true)
    setUserAttribute(rootNode, "aiSplines", UserAttributeType.STRING, I3DUtil.getNodePathIndices(aiSplinesNode, rootNode, false))

    local x, y, z = getTerrainSpawnPosition()
    setWorldTranslation(rootNode, x, y, z)

    if definition.husbandryFence ~= nil then
        local resolverContext = {
            sourceType = sourceType,
            mapRoot = mapModRoot,
            gamePath = EditorUtils.getGameBasePath()
        }
        local creationDetails, creationError = buildHusbandryFenceCreationDetails(
            rootNode,
            definition,
            xmlFilename,
            resolverContext
        )
        if creationDetails == nil then
            delete(rootNode)
            return false, creationError
        end
        return true, rootNode, uniqueId, nil, false, creationDetails
    end

    local finalized, backupOrError = finalizePreplacedPlaceable(toolkit, rootNode, uniqueId, nil)
    if not finalized then return false, backupOrError end
    return true, rootNode, uniqueId, backupOrError
end

finalizePreplacedPlaceable = function(toolkit, rootNode, uniqueId, husbandryFenceSegments)
    local saved, backupOrError = appendPreplacedPlaceable(toolkit, uniqueId, true, husbandryFenceSegments)
    if not saved then
        if rootNode ~= nil and rootNode ~= 0 and entityExists(rootNode) then delete(rootNode) end
        return false, backupOrError
    end

    toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    local entry = toolkit.placeablesByUniqueId[uniqueId]
    if entry == nil then
        local restored, restoreError = MPTXmlTransaction.restoreBackup(backupOrError, toolkit.settings.placeablesConfigFilename)
        if rootNode ~= nil and rootNode ~= 0 and entityExists(rootNode) then delete(rootNode) end
        toolkit:loadPlaceablesCache()
        if not restored then
            return false, "The saved preplaced placeable was not found in the refreshed cache and rollback failed: " .. tostring(restoreError)
        end
        return false, "The saved preplaced placeable was not found in the refreshed cache; the original XML was restored"
    end
    if entry.hasHusbandryFence then
        toolkit:loadHusbandryFencePreviews({entry})
    end
    if toolkit.ui ~= nil then
        toolkit.ui:selectPlaceableByUniqueId(uniqueId)
        toolkit.ui:refreshWidgets(true, true)
    else
        M79Utils.selectAndRefresh(rootNode)
    end
    return true, backupOrError
end

local function reportPreplacedCreation(toolkit, modeLabel, uniqueId, backupFilename, fenceDescription)
    toolkit:setUIStatusSilent(fenceDescription ~= nil
        and string.format("Added preplaced %s with %s (%s)", modeLabel, fenceDescription, uniqueId)
        or string.format("Added preplaced %s (%s)", modeLabel, uniqueId))
    print(string.format(
        "[MPT] added preplaced %s%s '%s'; backup: %s",
        modeLabel,
        fenceDescription ~= nil and (" with " .. fenceDescription) or "",
        uniqueId,
        backupFilename
    ))
end

function MPTPlaceableCreator.promptAddPreplacedPlaceable(toolkit, isReferenced)
    if getNumSelected() ~= 1 then
        reportCreatorError(toolkit, "Add Placeable failed", "Select exactly one Scenegraph node as the parent first.")
        return false
    end
    local selectedNode = getSelection(0)
    local parentNode, parentWasResolved = MPTPlaceableCreator.resolveSelectedPreplacedParent(selectedNode)
    if parentWasResolved and parentNode ~= nil and parentNode ~= 0 and entityExists(parentNode) then
        M79Utils.selectAndRefresh(parentNode)
    end
    local parentValid, parentError = MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if not parentValid then
        reportCreatorError(toolkit, "Add Placeable failed", parentError)
        return false
    end

    local nodePath = I3DUtil.getNodePathIndices(parentNode, getRootNode(), false)
    local modeLabel = isReferenced and "Reference" or "Import"
    local resolvedText = parentWasResolved
        and "The selected node belongs to a preplaced placeable. Its parent was selected automatically.\n\n"
        or ""
    MPTDialog.showYesNo("Confirm Scenegraph parent", string.format(
        "%sCreate the new %s placeable below this Scenegraph node?\n\nName: %s\nIndex path: %s",
        resolvedText,
        modeLabel,
        getName(parentNode),
        tostring(nodePath)
    ), function(yes)
        if not yes then return end
        local ok, nodeOrError, uniqueId, backupFilename, isFence, creationDetails = createPreplacedPlaceable(toolkit, isReferenced, parentNode)
        if ok == nil then
            return
        end
        if not ok then
            reportCreatorError(toolkit, "Add Placeable failed", nodeOrError)
            return
        end
        if creationDetails ~= nil and creationDetails.pendingHusbandryFence then
            promptHusbandryFenceChoice(creationDetails, function(choice)
                    local finalized, finalizeResult = finalizePreplacedPlaceable(
                        toolkit,
                        nodeOrError,
                        uniqueId,
                        choice.segments
                    )
                    if not finalized then
                        reportCreatorError(toolkit, "Add Placeable failed", finalizeResult)
                        return
                    end
                    local description = choice.mode == "standard" and "standard husbandry fence"
                        or (choice.mode == "stubs" and "husbandry fence start/end pieces" or nil)
                    reportPreplacedCreation(toolkit, modeLabel, uniqueId, finalizeResult, description)
                end)
            return
        end
        if isFence then
            local initialFenceLength = creationDetails ~= nil and creationDetails.initialFenceLength or 0
            toolkit:setUIStatusSilent(string.format("Added fence with initial %.3f m panel (%s)", initialFenceLength, uniqueId))
            print(string.format(
                "[MPT] added fence with initial %.3f m panel '%s'; backup: %s",
                initialFenceLength,
                uniqueId,
                backupFilename
            ))
        else
            reportPreplacedCreation(toolkit, modeLabel, uniqueId, backupFilename, nil)
        end
    end)
    return true
end
