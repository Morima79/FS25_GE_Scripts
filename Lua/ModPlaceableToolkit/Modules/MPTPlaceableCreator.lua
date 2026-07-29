-- Author: Morima79
-- Name: MPTPlaceableCreator
-- Description: Creation workflows for mod previews and GIANTS preplaced placeables
-- Hide: yes
-- Version: 1.0.0

MPTPlaceableCreator = {}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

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
        printError("ModPlaceableToolkit: " .. statusMessage)
    end
    if MessageBox ~= nil then
        MessageBox.show(title, errorMessage)
    end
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
        return nil, "Extracted mods folder is not configured"
    end

    local normalizedFilename = M79Utils.normalizeSlashes(filename)
    local normalizedRoot = M79Utils.ensureTrailingSlash(modExtractFolder)
    if not startsWithPath(normalizedFilename, normalizedRoot) then
        return nil, "Selected XML is outside the extracted mods folder"
    end

    local relativeFilename = string.sub(normalizedFilename, #normalizedRoot + 1)
    local modName, modRelativeFilename = relativeFilename:match("^([^/]+)/(.+)$")
    if isBlank(modName) or isBlank(modRelativeFilename) then
        return nil, "Selected XML must be inside a mod subfolder"
    end
    if string.lower(string.sub(modRelativeFilename, -4)) ~= ".xml" then
        return nil, "Selected file is not an XML file"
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

function MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if parentNode == nil or parentNode == 0 or not entityExists(parentNode) then
        return false, "The selected Scenegraph node is invalid."
    end

    local currentNode = parentNode
    local rootNode = getRootNode()
    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) do
        if M79Utils.toBool(getUserAttribute(currentNode, "mptTemporary")) then
            return false, "The selected Scenegraph node is inside the temporary ModPlaceableToolkit tree."
        end
        if getUserAttribute(currentNode, "onCreate") == "Placeable.onCreate" then
            return false, "The selected Scenegraph node is a preplaced placeable or is inside one."
        end
        if currentNode == rootNode then
            break
        end
        currentNode = getParent(currentNode)
    end
    return true, nil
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

local function snapshotPlaceablesXml(filename)
    local xmlFile = XMLFile.load("mptAddPlaceableSnapshot", filename)
    if xmlFile == nil then
        return nil, nil, "Could not load map placeables XML"
    end

    local snapshot = {}
    local existingUniqueIds = {}
    for _, key in xmlFile:iterator("placeables.placeable") do
        local uniqueId = xmlFile:getString(key .. "#uniqueId")
        if not isBlank(uniqueId) then
            existingUniqueIds[uniqueId] = true
        end
        table.insert(snapshot, table.concat({
            key,
            xmlFile:getString(key .. "#modName", ""),
            xmlFile:getString(key .. "#filename", ""),
            uniqueId or "",
            xmlFile:getString(key .. "#position", ""),
            xmlFile:getString(key .. "#rotation", ""),
            tostring(xmlFile:getBool(key .. "#isPreplaced", false)),
            tostring(xmlFile:getBool(key .. "#boughtWithFarmlandOverwrite", false))
        }, "|"))
    end
    xmlFile:delete()
    return snapshot, existingUniqueIds, nil
end

local function snapshotsMatch(expected, actual)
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

local function restoreXmlBackup(backupFilename, targetFilename)
    if type(copyFile) ~= "function" then
        return false, "GIANTS copyFile API is not available"
    end
    local ok, result = pcall(copyFile, backupFilename, targetFilename, true)
    if not ok or result == false then
        return false, tostring(result)
    end
    return true, nil
end

local function appendPreplacedPlaceable(toolkit, uniqueId, boughtWithFarmlandOverwrite)
    local mapFilename = toolkit.settings.placeablesConfigFilename
    if isBlank(mapFilename) or not fileExists(mapFilename) then
        return false, "Map placeables XML is missing"
    end

    local beforeSnapshot = snapshotPlaceablesXml(mapFilename)
    if beforeSnapshot == nil then
        return false, "Could not capture map placeables XML state"
    end

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(mapFilename)
    if backupFilename == nil then
        return false, "Could not create XML backup: " .. tostring(backupError)
    end

    local afterBackupSnapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
    if afterBackupSnapshot == nil then
        return false, snapshotError
    end
    if not snapshotsMatch(beforeSnapshot, afterBackupSnapshot) then
        return false, "Map placeables XML changed while the backup was created"
    end
    if existingUniqueIds[uniqueId] then
        return false, "The generated unique ID already exists in placeables.xml"
    end

    local function rollback(message)
        local restored, restoreError = restoreXmlBackup(backupFilename, mapFilename)
        if not restored then
            return false, string.format("%s; rollback failed: %s", message, tostring(restoreError))
        end
        return false, message .. "; the original file was restored from backup"
    end

    local xmlFile = XMLFile.load("mptAddPreplacedPlaceable", mapFilename)
    if xmlFile == nil then
        return false, "Could not reopen map placeables XML"
    end
    local key
    local writeOk, writeError = pcall(function()
        key = string.format("placeables.placeable(%d)", xmlFile:getNumOfElements("placeables.placeable"))
        xmlFile:setBool(key .. "#isPreplaced", true)
        xmlFile:setString(key .. "#uniqueId", uniqueId)
        if boughtWithFarmlandOverwrite then
            xmlFile:setBool(key .. "#boughtWithFarmlandOverwrite", true)
        end
        xmlFile:save()
    end)
    xmlFile:delete()
    if not writeOk then
        return rollback("Could not append the preplaced placeable: " .. tostring(writeError))
    end

    local verifyFile = XMLFile.load("mptVerifyAddedPreplacedPlaceable", mapFilename)
    if verifyFile == nil then
        return rollback("Could not verify the new map placeables XML entry")
    end
    local verified = verifyFile:getBool(key .. "#isPreplaced", false)
        and verifyFile:getString(key .. "#uniqueId") == uniqueId
        and (not boughtWithFarmlandOverwrite or verifyFile:getBool(key .. "#boughtWithFarmlandOverwrite", false))
    verifyFile:delete()
    if not verified then
        return rollback("New preplaced placeable entry could not be verified")
    end

    local finalSnapshot = snapshotPlaceablesXml(mapFilename)
    local previousEntriesUnchanged = finalSnapshot ~= nil and #finalSnapshot == #beforeSnapshot + 1
    if previousEntriesUnchanged then
        for index, value in ipairs(beforeSnapshot) do
            if finalSnapshot[index] ~= value then
                previousEntriesUnchanged = false
                break
            end
        end
    end
    if not previousEntriesUnchanged then
        return rollback("XML append changed existing entries")
    end

    return true, backupFilename
end

local function appendModPlaceable(toolkit, selected)
    local mapFilename = toolkit.settings.placeablesConfigFilename
    if isBlank(mapFilename) or not fileExists(mapFilename) then
        return false, "Map placeables XML is missing"
    end

    local definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(selected.absoluteFilename, {
        sourceType = "mod",
        modName = selected.modName,
        modRoot = selected.modRoot,
        modExtractFolder = toolkit.settings.modExtractFolder
    })
    if definition == nil then
        return false, definitionError
    end

    local beforeSnapshot = snapshotPlaceablesXml(mapFilename)
    if beforeSnapshot == nil then
        return false, "Could not capture map placeables XML state"
    end

    local backupFilename, backupError = toolkit:createPlaceablesXmlBackup(mapFilename)
    if backupFilename == nil then
        return false, "Could not create XML backup: " .. tostring(backupError)
    end

    local afterBackupSnapshot, existingUniqueIds, snapshotError = snapshotPlaceablesXml(mapFilename)
    if afterBackupSnapshot == nil then
        return false, snapshotError
    end
    if not snapshotsMatch(beforeSnapshot, afterBackupSnapshot) then
        return false, "Map placeables XML changed while the backup was created"
    end

    local x, y, z = getTerrainSpawnPosition()
    local position = M79Utils.fmtPos(x, y, z)
    local rotation = M79Utils.fmtRotDeg(0, 0, 0)
    local identity = table.concat({selected.gameFilename, position, rotation, tostring(#afterBackupSnapshot)}, "|")
    local uniqueId = Utils.getUniqueId(identity, existingUniqueIds, "placeable")

    local xmlFile = XMLFile.load("mptAddModPlaceable", mapFilename)
    if xmlFile == nil then
        return false, "Could not reopen map placeables XML"
    end
    local key
    local writeOk, writeError = pcall(function()
        key = string.format("placeables.placeable(%d)", xmlFile:getNumOfElements("placeables.placeable"))
        xmlFile:setString(key .. "#modName", selected.modName)
        xmlFile:setString(key .. "#filename", selected.gameFilename)
        xmlFile:setString(key .. "#uniqueId", uniqueId)
        xmlFile:setString(key .. "#position", position)
        xmlFile:setString(key .. "#rotation", rotation)
        MPTPlaceableMetadata.writeXml(xmlFile, key, {
            boughtWithFarmlandOverwrite = true
        })
        xmlFile:save()
    end)
    xmlFile:delete()
    if not writeOk then
        return false, "Could not append the mod placeable: " .. tostring(writeError)
    end

    local verifyFile = XMLFile.load("mptVerifyAddedModPlaceable", mapFilename)
    if verifyFile == nil then
        return false, "Could not verify the new map placeables XML entry"
    end
    local verified = verifyFile:getString(key .. "#modName") == selected.modName
        and verifyFile:getString(key .. "#filename") == selected.gameFilename
        and verifyFile:getString(key .. "#uniqueId") == uniqueId
        and verifyFile:getString(key .. "#position") == position
        and verifyFile:getString(key .. "#rotation") == rotation
        and verifyFile:getBool(key .. "#boughtWithFarmlandOverwrite", false)
    verifyFile:delete()
    if not verified then
        return false, "New mod placeable entry could not be verified"
    end

    local finalSnapshot, _, finalSnapshotError = snapshotPlaceablesXml(mapFilename)
    local previousEntriesUnchanged = finalSnapshot ~= nil and #finalSnapshot == #beforeSnapshot + 1
    if previousEntriesUnchanged then
        for index, value in ipairs(beforeSnapshot) do
            if finalSnapshot[index] ~= value then
                previousEntriesUnchanged = false
                break
            end
        end
    end
    if not previousEntriesUnchanged then
        local restored, restoreError = restoreXmlBackup(backupFilename, mapFilename)
        if not restored then
            return false, string.format(
                "XML append changed existing entries and rollback failed: %s; verification: %s",
                tostring(restoreError),
                tostring(finalSnapshotError)
            )
        end
        return false, "XML append changed existing entries; the original file was restored from backup"
    end

    toolkit:loadPlaceablesCache()
    local entry = toolkit.placeablesByUniqueId[uniqueId]
    if entry == nil then
        return false, "New mod placeable was saved but not found in the refreshed cache"
    end
    local loaded, previewOrError = toolkit:recreateModPlaceableNodeFromConfig(entry)
    if not loaded then
        return false, "New mod placeable was saved but its preview failed: " .. tostring(previewOrError)
    end
    toolkit:refreshPreviewNodeIndex()
    if toolkit.ui ~= nil then
        toolkit.ui:selectPlaceableByUniqueId(uniqueId)
    else
        M79Utils.selectAndRefresh(previewOrError)
    end
    local dependencySummary = toolkit:CheckDependencies({suppressMessage = true})
    return true, {
        backupFilename = backupFilename,
        dependencySummary = dependencySummary,
        uniqueId = uniqueId,
        entry = entry,
        node = previewOrError
    }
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

    local ok, result = appendModPlaceable(toolkit, selected)
    if not ok then
        reportCreatorError(toolkit, "Add Mod Placeable failed", result)
        return false
    end
    toolkit:setUIStatusSilent("Added mod placeable " .. result.uniqueId)
    print(string.format(
        "ModPlaceableToolkit: added mod placeable '%s'; backup: %s",
        result.uniqueId,
        result.backupFilename
    ))
    return true
end

local function createPreplacedPlaceable(toolkit, isReferenced, parentNode)
    local parentValid, parentError = MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if not parentValid then
        return false, parentError
    end
    if g_terrainNode == nil or g_terrainNode == 0 then
        return false, "No terrain is loaded"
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
        printWarning("ModPlaceableToolkit: " .. warning)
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

    local uniqueId = toolkit:createNewUniqueId(i3d)
    setUserAttribute(rootNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(rootNode, "xmlFilename", UserAttributeType.STRING, gameXmlFilename)
    setUserAttribute(rootNode, "uniqueId", UserAttributeType.STRING, uniqueId)
    setUserAttribute(rootNode, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, true)
    setUserAttribute(rootNode, "aiSplines", UserAttributeType.STRING, I3DUtil.getNodePathIndices(aiSplinesNode, rootNode, false))

    local x, y, z = getTerrainSpawnPosition()
    setWorldTranslation(rootNode, x, y, z)

    local saved, backupOrError = appendPreplacedPlaceable(toolkit, uniqueId, true)
    if not saved then
        delete(rootNode)
        return false, backupOrError
    end

    toolkit:loadPlaceablesCache()
    if toolkit.placeablesByUniqueId[uniqueId] == nil then
        local restored, restoreError = restoreXmlBackup(backupOrError, toolkit.settings.placeablesConfigFilename)
        delete(rootNode)
        toolkit:loadPlaceablesCache()
        if not restored then
            return false, "The saved preplaced placeable was not found in the refreshed cache and rollback failed: " .. tostring(restoreError)
        end
        return false, "The saved preplaced placeable was not found in the refreshed cache; the original XML was restored"
    end
    toolkit:refreshPreviewNodeIndex()
    if toolkit.ui ~= nil then
        toolkit.ui:selectPlaceableByUniqueId(uniqueId)
    else
        M79Utils.selectAndRefresh(rootNode)
    end
    return true, rootNode, uniqueId, backupOrError
end

function MPTPlaceableCreator.promptAddPreplacedPlaceable(toolkit, isReferenced)
    if getNumSelected() ~= 1 then
        reportCreatorError(toolkit, "Add Placeable failed", "Select exactly one Scenegraph node as the parent first.")
        return false
    end
    local parentNode = getSelection(0)
    local parentValid, parentError = MPTPlaceableCreator.validatePreplacedParent(parentNode)
    if not parentValid then
        reportCreatorError(toolkit, "Add Placeable failed", parentError)
        return false
    end

    local nodePath = I3DUtil.getNodePathIndices(parentNode, getRootNode(), false)
    local modeLabel = isReferenced and "Reference" or "Import"
    YesNoDialog.show("Confirm Scenegraph parent", string.format(
        "Create the new %s placeable below this Scenegraph node?\n\nName: %s\nIndex path: %s",
        modeLabel,
        getName(parentNode),
        tostring(nodePath)
    ), function(yes)
        if not yes then return end
        local ok, nodeOrError, uniqueId, backupFilename = createPreplacedPlaceable(toolkit, isReferenced, parentNode)
        if ok == nil then
            return
        end
        if not ok then
            reportCreatorError(toolkit, "Add Placeable failed", nodeOrError)
            return
        end
        toolkit:setUIStatusSilent(string.format("Added preplaced %s (%s)", modeLabel, uniqueId))
        print(string.format(
            "ModPlaceableToolkit: added preplaced %s '%s'; backup: %s",
            modeLabel,
            uniqueId,
            backupFilename
        ))
    end)
    return true
end
