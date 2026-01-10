-- Author:mleithner
-- Name:PlaceableToolkit
-- Namespace: local
-- Description:
-- Icon:iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAABHNCSVQICAgIfAhkiAAAAdpJREFUOI21kr1rk1EUxn/nzZsQIYNTyCBUJJi8i92cFKlkS7V7jNA9g4vp0D9ASvI/CGLGQoeaRagtdA2FCuGFNkMQGohgwI8Kyf04DmlDG4gUwbPcy+WcH895ngv/s1rwugX+X4f1e6mkg0JBW6CL+oIFw/752hokk+qAx4UCiyAy//BzfV0xBh2Pcd0u7TimHEV8cw6vyv3TU1kI+FWrKcZgj450OByK7O2p9146xSLlKNKv1uJBoiuQ4FLy+caGkkphDg/50OlIYn8f773kcjkenpzQjmPJhqE4VT7n8/6agvPNTU8iwWR7m3Ycy6N+XzOZjACqqsLF5WM2SzmKpG+Mdns9qYKEAHjPZGdHJgcHPJlMSCaTYq1FderbxSkrZ2f8Bu6WSgT5PPR6hAA7W1tyXK/zyhhEBGPMTGE6nabRaMx8qtVqvFldleVmE2AKqILUQa21+u79WxERFRF5+WJdnXMi956hqP44n2CtFUCrF/6FV1MwxkgYhjN3lpaWGAwGfDr6MlNkzJ1rsc8DkEAQRMbjMYA451i5fTwz3NplADcPSDJdgSAIBND0rTQAo9GISqVymQjGGHZ3d58CCcBdfogUUKzX68fcoJrN5gMgBuxN+v9afwDko+FPXNsnygAAAABJRU5ErkJgggBcAEMAqK5DAUkLAIBcAFIARQBHAEkAUwBUAFIAWQBcAFUAUwBFAFIAXABTAC0AMQAtADUALQAyADEALQAxADkAMgA3ADMAMwA5ADIAMwAtADEAMAAyADMAOQAzADYAMgAxADQALQAyADAANAA2ADIANwA4ADMAOQAxAC0AMQAwADAAMQBfAEMAbABhAHMAcwBlAHMAXABDAEwAUwBJAEQAXAB7ADkAYQBjADkAZgBiAGUAMQAtAGUAMABhADIALQA0AGEAZAA2AC0AYgA0AGUAZQAtAGUAMgAxADIAMAAxADMAZQBhADkAMQA3AH0AXABJAG4AUAByAG8AYwBTAGUAcgB2AGUAcgAzADIAAAAAAG1sWOJMLgAAAHYDAAAAAAYAAAAAAAAAAAAAAAAAAADJPd4AYgBpAG4AAAASAE4AMQAAAAAAT1iUWRAAZGF0YQAAOgAJAAQA774HVzZtbFjiTC4AAAB8AwAAAAAKAAAAAAAAAAAAAAAAAAAAv33kAGQAYQB0AGEAAAAUAE4AMQAAAAAAaFg8XxAAbWFwcwAAOgAJAAQA774HV1VtbFjjTC4AAADFJAUAAAAFAAAAAAAAAAAAAAAAAAAA3hGOAG0AYQBwAHMAAAAUAFAAMQ==
-- Hide: no
-- AlwaysLoaded: no

source("editorUtils.lua")
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/std.lua")
source(gamePath .. "dataS/scripts/shared/class.lua")
source(gamePath .. "dataS/scripts/misc/Logging.lua")
source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
source(gamePath .. "dataS/scripts/xml/XMLManager.lua")
source(gamePath .. "dataS/scripts/Files.lua")
source(gamePath .. "dataS/scripts/io.lua")
source(gamePath .. "dataS/scripts/i3d/I3DManager.lua")
source(gamePath .. "dataS/scripts/CollisionFlag.lua")
source(gamePath .. "dataS/scripts/utils/Utils.lua")
source("ui/MessageBox.lua")
source("ui/YesNoDialog.lua")

PlaceableToolkit = {}
PlaceableToolkit.WINDOW_WIDTH = 400
PlaceableToolkit.WINDOW_HEIGHT = -1

PlaceableToolkit.SETTINGS_PATH = getAppDataPath() .. "placeableToolkit.xml"

function PlaceableToolkit.new()
    local self = setmetatable({}, {__index=PlaceableToolkit})

    self.window = nil

    if g_currentPlaceableToolkitDialog ~= nil then
        g_currentPlaceableToolkitDialog:close()
    end

    self.settings = {
        modFolder = gamePath,
        placeablesConfigFilename = gamePath .. "data/maps/mapUS/config/placeables.xml",
        lastPlaceableConfig = ""
    }

    self.pendingUniqueIds = {}

    self:loadSettings()

    self:generateUI()

    g_currentPlaceableToolkitDialog = self

    self.saveListener = addEventListener(HookType.ON_SAVE, self.onSave, self)

    return self
end

function PlaceableToolkit:loadSettings()
    local xmlFile = XMLFile.loadIfExists("placeableToolkitSettings", PlaceableToolkit.SETTINGS_PATH)
    if xmlFile == nil then
        return
    end

    self.settings.modFolder = xmlFile:getString("settings.modFolder", self.settings.modFolder)
    self.settings.placeablesConfigFilename = xmlFile:getString("settings.placeablesConfig", self.settings.placeablesConfigFilename)
    self.settings.lastPlaceableConfig = xmlFile:getString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)

    xmlFile:delete()
end

function PlaceableToolkit:saveSettings()
    local xmlFile = XMLFile.create("placeableToolkitSettings", PlaceableToolkit.SETTINGS_PATH, "settings")
    if xmlFile == nil then
        return
    end

    xmlFile:setString("settings.modFolder", self.settings.modFolder)
    xmlFile:setString("settings.placeablesConfig", self.settings.placeablesConfigFilename)
    xmlFile:setString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)

    xmlFile:save()
    xmlFile:delete()
end

function PlaceableToolkit:generateUI()
    local frameRowSizer = UIRowLayoutSizer.new()
    self.window = UIWindow.new(frameRowSizer, "Placeable Toolkit")

    local borderSizer = UIRowLayoutSizer.new()
    UIPanel.new(frameRowSizer, borderSizer, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local rowSizer = UIRowLayoutSizer.new()
    UIPanel.new(borderSizer, rowSizer, -1, -1, PlaceableToolkit.WINDOW_WIDTH, PlaceableToolkit.WINDOW_HEIGHT, BorderDirection.ALL, 10, 1)

    local title = UILabel.new(rowSizer, "Mod Folder", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)

    local modFolderColumnLayout = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, modFolderColumnLayout, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    self.modFolderText = UITextArea.new(modFolderColumnLayout, self.settings.modFolder, TextAlignment.LEFT, true, false, -1, -1, -1, -1, BorderDirection.RIGHT, 5, 1)
    local onSelectModFolder = function()
        local modFolder = openDirDialog(self.settings.modFolder)
        self:setModFolder(modFolder)
    end
    UIButton.new(modFolderColumnLayout, "🗁", onSelectModFolder, nil, -1, -1, 25, -1)
    local onClearModFolder = function()
        self:setModFolder(gamePath)
    end
    UIButton.new(modFolderColumnLayout, "X", onClearModFolder, nil, -1, -1, 25, -1)

    title = UILabel.new(rowSizer, "Map Placeables Config", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)

    local xmlFileColumnLayout = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, xmlFileColumnLayout, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    self.placeablesConfigFilenameText = UITextArea.new(xmlFileColumnLayout, self.settings.placeablesConfigFilename, TextAlignment.LEFT, true, false, -1, -1, -1, -1, BorderDirection.RIGHT, 5, 1)
    local onSelectMapPlaceablesFile = function()
        local filepath = openFileDialog(self.settings.placeablesConfigFilename, "Placeable XML File|*.xml")
        self:setPlaceableConfigFile(filepath)
    end
    UIButton.new(xmlFileColumnLayout, "🗁", onSelectMapPlaceablesFile, nil, -1, -1, 25, -1)

    title = UILabel.new(rowSizer, "Creation", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    UIButton.new(rowSizer, "Create Placeable (Referenced)", function() self:createPlaceable(true) end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 5, 1)
    UIButton.new(rowSizer, "Create Placeable (Imported)", function() self:createPlaceable(false) end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)

    title = UILabel.new(rowSizer, "Validate", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    UIButton.new(rowSizer, "Validate Placeables", function() self:validatePlaceables() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15,1)

    -- layout and show window
    self.window:setOnCloseCallback(function() self:onClose() end)
    self.window:showWindow()
end

function PlaceableToolkit:close()
    self.window:close()
end

function PlaceableToolkit:onClose()
    if #self.pendingUniqueIds > 0 then
        YesNoDialog.show("Unsaved preplaced placeables?", string.format("Do you want to save them to '%s'?", self.settings.placeablesConfigFilename), function(yes)
            if yes then
                self:saveToXML()
            end
        end)
    end

    if self.saveListener ~= nil then
        removeEventListener(HookType.ON_SAVE, self.saveListener)
        self.saveListener = nil
    end

    g_currentPlaceableToolkitDialog = nil
end

function PlaceableToolkit:setModFolder(folder)
    self.settings.modFolder = folder

    if self.modFolderText ~= nil then
        self.modFolderText:setValue(folder)
        self:saveSettings()
    end
end

function PlaceableToolkit:setPlaceableConfigFile(filepath)
    self.settings.placeablesConfigFilename = filepath

    if self.placeablesConfigFilenameText ~= nil then
        self.placeablesConfigFilenameText:setValue(filepath)
        self:saveSettings()
    end
end

function PlaceableToolkit:validatePlaceables()
    local terrainNode = getChild(getRootNode(), "terrain")
    if terrainNode == nil or terrainNode == 0 then
        printError("Error: Preplaced placeables are only supported for maps")
        return
    end

    print("\nPlaceables: Start validation")
    local placeableEntries = self:getPreplacedConfigEntries()

    local preplacedNodes = {}
    local duplicateUniqueIdNodes = {}
    local missingUniqueIdsNodes = {}
    self:fillPreplacedNodes(getRootNode(), preplacedNodes, duplicateUniqueIdNodes, missingUniqueIdsNodes)

    for _, preplacedNode in pairs(preplacedNodes) do
        local entry = placeableEntries[preplacedNode.uniqueId]
        if entry == nil then
            local isPending = table.find(self.pendingUniqueIds, preplacedNode.uniqueId)
            if not isPending then
                local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), preplacedNode.node)
                YesNoDialog.show("Missing preplaced placeables", string.format("The following preplaced placeable is not yet part of the maps config file:\n\nName: %s\nPath: %s \nUniqueId: %s\n\nDo you want to add it?", getName(preplacedNode.node), nodePath, preplacedNode.uniqueId), function(yes)
                    if yes then
                        self:addPendingConfigEntry(preplacedNode.uniqueId)
                    end
                end)
            end
        end
    end

    for _, entry in pairs(placeableEntries) do
        local node = preplacedNodes[entry.uniqueId]
        if node == nil then
            YesNoDialog.show("Preplaced placeables not defined in map", string.format("The following preplaced placeable is not part of the map anymore:\n\nUniqueId: %s\n\nDo you want to remove the entry from the config file?", entry.uniqueId), function(yes)
                if yes then
                    self:removeConfigEntry(entry.uniqueId)
                end
            end)
        end
    end

    for _, node in ipairs(duplicateUniqueIdNodes) do
        local uniqueId = getUserAttribute(node, "uniqueId")
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)
        local orginal = preplacedNodes[uniqueId]
        local originalNodePath = EditorUtils.getNodeIndexPath(getRootNode(), orginal.node)

        YesNoDialog.show("Duplicate preplaced placeables uniqueId", string.format("The following preplaced placeable uses a uniqueId that is already in use:\n\nName: %s\nPath: %s\n\nUsed by:\n\nName: %s\nPath: %s\n\nDo you want to assign a new uniqueId?", getName(node), nodePath, getName(orginal.node), originalNodePath), function(yes)
            if yes then
                local uniqueId = self:createNewUniqueId(node)
                self:addPendingConfigEntry(uniqueId)
            end
        end)
    end

    for _, node in ipairs(missingUniqueIdsNodes) do
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)
        YesNoDialog.show("Missing preplaced placeables uniqueId", string.format("The following preplaced placeable has no uniqueId assigned:\n\nName: %s\nPath: %s\n\nDo you want to assign a uniqueId?", getName(node), nodePath), function(yes)
            if yes then
                local uniqueId = self:createNewUniqueId(node)
                self:addPendingConfigEntry(uniqueId)
            end
        end)
    end

    for _, preplacedNode in pairs(preplacedNodes) do
        local node = preplacedNode.node
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)
        local parentId = getParent(node)
        while parentId ~= 0 and parentId ~= getRootNode() do
            local callback = getUserAttribute(parentId, "onCreate")
            if callback == "Placeable.onCreate" then
                MessageBox.show("Nested Placeable", string.format("The following preplaced placeable is nested in another preplaced placeable:\n\nName: %s\nPath: %s\n\nPlease readjust the hierarchy!", getName(node), nodePath))
                clearSelection()
                addSelection(node)
                printError("Placeables: Validation Error. Please fix the issue and rerun validation again!\n")
                return
            end

            parentId = getParent(parentId)
        end
    end

    for _, preplacedNode in pairs(preplacedNodes) do
        local node = preplacedNode.node
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)
        local aiSplineIndex = getUserAttribute(node, "aiSplines")
        if not string.isNilOrWhitespace(aiSplineIndex) then
            local aiSplineNode = EditorUtils.getNodeByIndexPath(aiSplineIndex, node)
            if aiSplineNode == nil then
                MessageBox.show("Invalid AI Spline Node", string.format("The following preplaced placeable references to a \naiSplines index path '%s' but node does not exist:\n\nName: %s\nPath: %s\n\nPlease adjust user attribute value 'aiSplines' or remove the user attribute!", aiSplineIndex, getName(node), nodePath))
                clearSelection()
                addSelection(node)
                printError("Placeables: Validation Error. Please fix the issue and rerun validation again!\n")
                return
            elseif getName(aiSplineNode) ~= "aiSplines" then
                MessageBox.show("Invalid AI Spline Node", string.format("The following preplaced placeable references to a \naiSplines index path '%s' but node does not match naming schema:\n\nName: %s\nPath: %s\n\nPlease adjust user attribute value 'aiSplines' or rename the node to 'aiSplines'!", aiSplineIndex, getName(node), nodePath))
                clearSelection()
                addSelection(node)
                printError("Placeables: Validation Error. Please fix the issue and rerun validation again!\n")
                return
            end
        end
    end

    print("Placeables: Finished validation\n")
end

function PlaceableToolkit:fillPreplacedNodes(node, preplacedNodes, duplicateUniqueIdNodes, missingUniqueIdsNodes)
    if getHasClassId(node, ClassIds.TRANSFORM_GROUP) then
        local callback = getUserAttribute(node, "onCreate")
        if callback ~= nil and callback == "Placeable.onCreate" then
            local uniqueId = getUserAttribute(node, "uniqueId")
            if uniqueId ~= nil then
                if preplacedNodes[uniqueId] == nil then
                    preplacedNodes[uniqueId] = {
                        node = node,
                        uniqueId = uniqueId
                    }
                else
                    table.insert(duplicateUniqueIdNodes, node)
                end
            else
                table.insert(missingUniqueIdsNodes, node)
            end
        end

        for i=0, getNumOfChildren(node)-1 do
            local child = getChildAt(node, i)
            self:fillPreplacedNodes(child, preplacedNodes, duplicateUniqueIdNodes, missingUniqueIdsNodes)
        end
    end
end

function PlaceableToolkit:createNewUniqueId(node)
    local existingUniqueIds = self:getPreplacedConfigEntries()
    local rootName = getName(node)
    local name = rootName
    if not string.startsWith(name, "preplaced_") then
        name = string.format("preplaced_%s", name)
    end
    local uniqueId = Utils.getUniqueId(rootName, existingUniqueIds, name .. "_")
    setUserAttribute(node, "uniqueId", UserAttributeType.STRING, uniqueId)

    return uniqueId
end

function PlaceableToolkit:createPlaceable(isReferenced)
    local terrainNode = getChild(getRootNode(), "terrain")
    if terrainNode == nil or terrainNode == 0 then
        printError("Error: Preplaced placeables are only supported for maps")
        return
    end

    local xmlFilename = openFileDialog(self.settings.lastPlaceableConfig, "*.xml")
    if string.isNilOrWhitespace(xmlFilename) then
        return
    end

    self.settings.lastPlaceableConfig = xmlFilename
    self:saveSettings()

    local xmlFile = XMLFile.load("placeable", xmlFilename)
    if xmlFile == nil then
        return
    end

    if not xmlFile:hasProperty("placeable") then
        printError("Error: Invalid placeable xml file, file must use 'placeable' root element")
        xmlFile:delete()
        return
    end

    local i3dFilename = xmlFile:getString("placeable.base.filename")
    if i3dFilename == nil then
        printError("Error: I3D filename not found at 'placeable.base.filename'")
        xmlFile:delete()
        return
    end

    if i3dFilename:sub(1, 1) == "$" then
        i3dFilename = gamePath..i3dFilename:sub(2)
    else
        i3dFilename = self.settings.modFolder.."/"..i3dFilename
    end

    xmlFile:delete()

    local i3d, failedReason, _

    if isReferenced then
        i3d, failedReason = createI3DReference(i3dFilename, true)
        if failedReason ~= LoadI3DFailedReason.NONE then
            printError(string.format("Error: I3D %q could not be loaded", i3dFilename))
            return
        end
    else
        i3d, _, failedReason = loadSharedI3DFile(i3dFilename, false, false)
        if failedReason ~= LoadI3DFailedReason.NONE then
            printError(string.format("Error: I3D %q could not be loaded", i3dFilename))
            return
        end

        i3d = getChildAt(i3d, 0)
    end

    local rootName = getName(i3d)

    local existingUniqueIds = self:getPreplacedConfigEntries()

    local gameXMLFilename = EditorUtils.getGamePath(xmlFilename)
    local name = string.format("preplaced_%s", rootName)

    local uniqueId = Utils.getUniqueId(i3dFilename, existingUniqueIds, name .. "_")

    self:addPendingConfigEntry(uniqueId)

    local parentNode = getSelection(0)
    if parentNode == 0 or parentNode == nil then
        parentNode = getRootNode()
    end

    local rootNode = createTransformGroup(name)
    setLockedGroup(rootNode, true)
    link(parentNode, rootNode)

    local placeableNode = createTransformGroup("placeable")
    link(rootNode, placeableNode)

    link(placeableNode, i3d)

    local propsNode = createTransformGroup("props")
    link(rootNode, propsNode)

    local aiSplinesNode = createTransformGroup("aiSplines")
    link(rootNode, aiSplinesNode)

    setUserAttribute(rootNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(rootNode, "xmlFilename", UserAttributeType.STRING, gameXMLFilename)
    setUserAttribute(rootNode, "uniqueId", UserAttributeType.STRING, uniqueId)
    setUserAttribute(rootNode, "aiSplines", UserAttributeType.STRING, EditorUtils.getNodeIndexPath(rootNode, aiSplinesNode))

    local x, y, z = localToWorld(getCamera(), 0, 0, -75)
    local dirX, dirY, dirZ = localDirectionToWorld(getCamera(), 0, 0, -1)
    local cx, cy, cz = getWorldTranslation(getCamera())

    local target = {}
    target.findTerrainPositionCallback = function(_, hitObjectId, hx, hy, hz, distance)
        x, y, z = hx, hy, hz
    end
    raycastAll(cx, cy, cz, dirX, dirY, dirZ, 500, "findTerrainPositionCallback", target, CollisionFlag.TERRAIN)
    setWorldTranslation(rootNode, x, y, z)

    clearSelection()
    addSelection(rootNode)
    refreshViewport(true)

    print(string.format("Created new placeable '%s'", name))
end

function PlaceableToolkit:addPendingConfigEntry(uniqueId)
    table.insert(self.pendingUniqueIds, uniqueId)
end

function PlaceableToolkit:removeConfigEntry(uniqueId)
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placable config file")
        return
    end

    for _, key in xmlFile:iterator("placeables.placeable") do
        local configUniqueId = xmlFile:getString(key .. "#uniqueId")
        if uniqueId ~= nil and uniqueId == configUniqueId then
            xmlFile:removeProperty(key)
            break
        end
    end

    xmlFile:save()
    xmlFile:delete()
end

function PlaceableToolkit:onSave()
    self:saveToXML()
end

function PlaceableToolkit:saveToXML()
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placable config file")
        return
    end

    for _, pendingUniqueId in ipairs(self.pendingUniqueIds) do
        local numElements = xmlFile:getNumOfElements("placeables.placeable")
        local key = string.format("placeables.placeable(%d)", numElements)

        xmlFile:setBool(key .. "#isPreplaced", true)
        xmlFile:setString(key .. "#uniqueId", pendingUniqueId)

        print(string.format("    PlaceableToolkit: saved preplaced placeable '%s' to map config file", pendingUniqueId))
    end

    table.clear(self.pendingUniqueIds)

    xmlFile:save()
    xmlFile:delete()
end

function PlaceableToolkit:getPreplacedConfigEntries()
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placable config file")
        return {}
    end

    local entries = {}

    for _, key in xmlFile:iterator("placeables.placeable") do
        if xmlFile:getBool(key .. "#isPreplaced") then
            local uniqueId = xmlFile:getString(key .. "#uniqueId")
            if uniqueId ~= nil then
                if entries[uniqueId] == nil then
                    entries[uniqueId] = {
                        key = key,
                        uniqueId = uniqueId
                    }
                else
                    printError(string.format("Error: duplicate unique id found. Ignoring '%s'", key))
                end
            else
                printError(string.format("Error: missing unique id for '%s'", key))
            end
        end
    end

    return entries
end


PlaceableToolkit.new()



