-- Author: Morima79
-- Name: MPTPreviewManager
-- Description: Temporary Scenegraph preview lifecycle for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTPreviewManager = {}

MPTPreviewManager.TEMP_ROOT_NAME = "ModPlaceableToolkit_Temporary"
MPTPreviewManager.LEGACY_ROOT_NAME = "ModPlaceables"
MPTPreviewManager.PREVIEW_PREFIX = "mptPreview_"

local function isValidNode(node)
    return node ~= nil and node ~= 0 and entityExists(node)
end

local function setOptionalUserAttribute(node, name, attributeType, value)
    if value ~= nil then
        setUserAttribute(node, name, attributeType, value)
    end
end

local function markTemporaryNode(node)
    setUserAttribute(node, "mptTemporary", UserAttributeType.BOOLEAN, true)
end

local function getOrCreateChild(parent, name)
    local node = getChild(parent, name)
    if not isValidNode(node) then
        node = createTransformGroup(name)
        link(parent, node)
    end
    markTemporaryNode(node)
    return node
end

function MPTPreviewManager.getTemporaryRoot()
    local root = getChild(getRootNode(), MPTPreviewManager.TEMP_ROOT_NAME)
    if not isValidNode(root) then
        return nil
    end
    return root
end

function MPTPreviewManager.getLegacyRoot()
    local root = getChild(getRootNode(), MPTPreviewManager.LEGACY_ROOT_NAME)
    if not isValidNode(root) then
        return nil
    end
    return root
end

function MPTPreviewManager.getOrCreateTemporaryRoot()
    local root = MPTPreviewManager.getTemporaryRoot()
    if root ~= nil then
        if not M79Utils.toBool(getUserAttribute(root, "mptTemporary")) then
            printError(string.format("ModPlaceableToolkit: Scenegraph node '%s' exists but is not marked as temporary", MPTPreviewManager.TEMP_ROOT_NAME))
            return nil
        end
        if type(excludeFromSave) == "function" then
            excludeFromSave(root, true)
        end
        return root
    end

    root = createTransformGroup(MPTPreviewManager.TEMP_ROOT_NAME)
    link(getRootNode(), root)
    markTemporaryNode(root)
    setUserAttribute(root, "mptPreviewOnly", UserAttributeType.BOOLEAN, true)

    if type(excludeFromSave) == "function" then
        excludeFromSave(root, true)
    else
        printWarning("ModPlaceableToolkit: excludeFromSave is unavailable; temporary previews must be cleared before saving")
    end

    return root
end

function MPTPreviewManager.getOrCreateSourceGroup(entry)
    local root = MPTPreviewManager.getOrCreateTemporaryRoot()
    if root == nil then
        return nil
    end

    local sourceType = entry ~= nil and entry.sourceType or "mod"
    if sourceType == "basegame" then
        return getOrCreateChild(root, "Basegame")
    elseif sourceType == "map" then
        return getOrCreateChild(root, "Map")
    end

    local modsGroup = getOrCreateChild(root, "Mods")
    local modName = entry ~= nil and entry.modName or nil
    if string.isNilOrWhitespace(modName) then
        modName = "UnknownMod"
    end
    return getOrCreateChild(modsGroup, modName)
end

function MPTPreviewManager.getOrCreateFenceGroup()
    local root = MPTPreviewManager.getOrCreateTemporaryRoot()
    if root == nil then
        return nil
    end
    return getOrCreateChild(root, "Fences")
end

function MPTPreviewManager.applyPreviewAttributes(node, attrs)
    if not isValidNode(node) or attrs == nil then
        return false
    end

    markTemporaryNode(node)
    setUserAttribute(node, "mptPreviewOnly", UserAttributeType.BOOLEAN, true)
    setUserAttribute(node, "mptSourceType", UserAttributeType.STRING, attrs.sourceType or "mod")
    setOptionalUserAttribute(node, "uniqueId", UserAttributeType.STRING, attrs.uniqueId)
    setOptionalUserAttribute(node, "mptRuntimeKey", UserAttributeType.STRING, attrs.runtimeKey)
    setOptionalUserAttribute(node, "xmlFilename", UserAttributeType.STRING, attrs.xmlFilename)
    setOptionalUserAttribute(node, "modName", UserAttributeType.STRING, attrs.modName)
    setOptionalUserAttribute(node, "modPlaceableXml", UserAttributeType.STRING, attrs.modPlaceableXml)
    setOptionalUserAttribute(node, "placeablesXmlIndex", UserAttributeType.INTEGER, attrs.placeablesXmlIndex)
    setOptionalUserAttribute(node, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, attrs.boughtWithFarmlandOverwrite)
    setOptionalUserAttribute(node, "canBeDeletedOverwrite", UserAttributeType.BOOLEAN, attrs.canBeDeletedOverwrite)
    setOptionalUserAttribute(node, "farmId", UserAttributeType.INTEGER, attrs.farmId)
    setOptionalUserAttribute(node, "displayName", UserAttributeType.STRING, attrs.displayName)
    setOptionalUserAttribute(node, "nameL10nKey", UserAttributeType.STRING, attrs.nameL10nKey)
    return true
end

function MPTPreviewManager.createPreviewNode(entry, i3dRef)
    if entry == nil or not isValidNode(i3dRef) then
        return nil
    end

    local sourceGroup = MPTPreviewManager.getOrCreateSourceGroup(entry)
    if sourceGroup == nil then
        return nil
    end

    local wrapper = createTransformGroup(MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry))
    link(sourceGroup, wrapper)

    local placeableNode = createTransformGroup("placeable")
    link(wrapper, placeableNode)
    link(placeableNode, i3dRef)

    local propsNode = createTransformGroup("props")
    link(wrapper, propsNode)

    setLockedGroup(wrapper, true)
    MPTPreviewManager.applyPreviewAttributes(wrapper, entry)
    return wrapper
end

function MPTPreviewManager.updatePreviewName(node, entry, suffix)
    if not isValidNode(node) or entry == nil or not M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) then
        return false
    end
    setName(node, MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry) .. (suffix or ""))
    return true
end

local function visitMarkedPreviews(node, callback, isLegacy)
    if not isValidNode(node) then
        return
    end

    if isLegacy then
        local uniqueId = getUserAttribute(node, "uniqueId")
        local modName = getUserAttribute(node, "modName")
        if not string.isNilOrWhitespace(uniqueId) or not string.isNilOrWhitespace(modName) then
            callback(node, true)
            return
        end
    elseif M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) and node ~= MPTPreviewManager.getTemporaryRoot() then
        callback(node, false)
        return
    end

    for i = 0, getNumOfChildren(node) - 1 do
        visitMarkedPreviews(getChildAt(node, i), callback, isLegacy)
    end
end

function MPTPreviewManager.iteratePreviewNodes(callback, includeLegacy)
    local root = MPTPreviewManager.getTemporaryRoot()
    if root ~= nil then
        visitMarkedPreviews(root, callback, false)
    end

    if includeLegacy then
        local legacyRoot = MPTPreviewManager.getLegacyRoot()
        if legacyRoot ~= nil then
            visitMarkedPreviews(legacyRoot, callback, true)
        end
    end
end

function MPTPreviewManager.collectPreviewNodes(includeLegacy)
    local nodes = {}
    MPTPreviewManager.iteratePreviewNodes(function(node, isLegacy)
        table.insert(nodes, {node = node, isLegacy = isLegacy})
    end, includeLegacy)
    return nodes
end

function MPTPreviewManager.findByUniqueId(uniqueId, includeLegacy)
    if string.isNilOrWhitespace(uniqueId) then
        return nil, false
    end

    local foundNode = nil
    local foundLegacy = false
    MPTPreviewManager.iteratePreviewNodes(function(node, isLegacy)
        if foundNode == nil and getUserAttribute(node, "uniqueId") == uniqueId then
            foundNode = node
            foundLegacy = isLegacy
        end
    end, includeLegacy)
    return foundNode, foundLegacy
end

function MPTPreviewManager.clearTemporaryRoot()
    local root = MPTPreviewManager.getTemporaryRoot()
    if root == nil then
        return true, 0
    end
    if not M79Utils.toBool(getUserAttribute(root, "mptTemporary")) then
        return false, 0
    end

    local count = #MPTPreviewManager.collectPreviewNodes(false)
    if type(excludeFromSave) == "function" then
        excludeFromSave(root, false)
    end
    delete(root)
    return true, count
end
