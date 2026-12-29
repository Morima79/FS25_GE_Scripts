-- Author: Morima79
-- Name: MPTPreviewManager
-- Description: Temporary Scenegraph preview lifecycle for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.1

MPTPreviewManager = {}

MPTPreviewManager.TEMP_ROOT_NAME = "ModPlaceableToolkit_Temporary"
MPTPreviewManager.PREVIEW_PREFIX = "mptPreview_"
MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME = "dynamicallyLoadedPart"
MPTPreviewManager.HIDDEN_AUXILIARY_NODE_NAMES = {
    aispline = true,
    pipeeffect = true,
    pipeeffectsmoke = true
}
MPTPreviewManager.ATTRIBUTE_DEFINITIONS = {
    uniqueId = {
        name = "mpt02_uniqueId",
        attributeType = UserAttributeType.STRING
    },
    runtimeKey = {
        name = "mpt02_runtimeKey",
        attributeType = UserAttributeType.STRING
    },
    modName = {
        name = "mpt99_modName",
        attributeType = UserAttributeType.STRING
    },
    modPlaceableXml = {
        name = "mpt99_modPlaceableXml",
        attributeType = UserAttributeType.STRING
    },
    placeablesXmlIndex = {
        name = "mpt02_placeablesXmlIndex",
        attributeType = UserAttributeType.INTEGER
    },
    sourceType = {
        name = "mpt99_sourceType",
        attributeType = UserAttributeType.STRING
    },
    xmlFilename = {
        name = "mpt99_xmlFilename",
        attributeType = UserAttributeType.STRING
    }
}

local HUSBANDRY_FENCE_RUNTIME_SUFFIX = ":husbandryFence"

function MPTPreviewManager.getFencePreviewRuntimeKey(entryRuntimeKey, auxiliary)
    return auxiliary and (entryRuntimeKey .. HUSBANDRY_FENCE_RUNTIME_SUFFIX) or entryRuntimeKey
end

function MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey)
    return type(runtimeKey) == "string" and string.endsWith(runtimeKey, HUSBANDRY_FENCE_RUNTIME_SUFFIX)
end

function MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
    if MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        return string.sub(runtimeKey, 1, #runtimeKey - #HUSBANDRY_FENCE_RUNTIME_SUFFIX), true
    end
    return runtimeKey, false
end

local isValidNode = M79Utils.isValidNode

function MPTPreviewManager.getPreviewAttribute(node, key)
    local definition = MPTPreviewManager.ATTRIBUTE_DEFINITIONS[key]
    if definition == nil or not isValidNode(node) then
        return nil
    end
    return getUserAttribute(node, definition.name)
end

function MPTPreviewManager.setPreviewAttribute(node, key, value)
    local definition = MPTPreviewManager.ATTRIBUTE_DEFINITIONS[key]
    if definition == nil or not isValidNode(node) or value == nil then
        return false
    end
    setUserAttribute(node, definition.name, definition.attributeType, value)
    return true
end

local function markTemporaryNode(node)
    setUserAttribute(node, "mptTemporary", UserAttributeType.BOOLEAN, true)
end

function MPTPreviewManager.hideAuxiliaryNodes(rootNode)
    if not isValidNode(rootNode) then
        return 0
    end

    local hiddenCount = 0
    local function visit(node)
        local nodeName = string.lower(tostring(getName(node) or ""))
        if MPTPreviewManager.HIDDEN_AUXILIARY_NODE_NAMES[nodeName] then
            setVisibility(node, false)
            hiddenCount = hiddenCount + 1
        end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            visit(getChildAt(node, childIndex))
        end
    end
    visit(rootNode)
    return hiddenCount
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

function MPTPreviewManager.getOrCreateTemporaryRoot()
    local root = MPTPreviewManager.getTemporaryRoot()
    if root ~= nil then
        if not M79Utils.toBool(getUserAttribute(root, "mptTemporary")) then
            printError(string.format("[MPT] Scenegraph node '%s' exists but is not marked as temporary", MPTPreviewManager.TEMP_ROOT_NAME))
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
        printWarning("[MPT] excludeFromSave is unavailable; temporary previews must be cleared before saving")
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
    local modName = entry ~= nil and (entry.effectiveModName or entry.modName) or nil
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

    local sourceType = attrs.sourceType or "mod"

    markTemporaryNode(node)
    setUserAttribute(node, "mptPreviewOnly", UserAttributeType.BOOLEAN, true)
    MPTPreviewManager.setPreviewAttribute(node, "sourceType", sourceType)
    MPTPreviewManager.setPreviewAttribute(node, "uniqueId", attrs.uniqueId)
    MPTPreviewManager.setPreviewAttribute(node, "runtimeKey", attrs.runtimeKey)
    MPTPreviewManager.setPreviewAttribute(node, "xmlFilename", attrs.xmlFilename or attrs.filename)
    MPTPreviewManager.setPreviewAttribute(node, "modName", attrs.modName)
    MPTPreviewManager.setPreviewAttribute(node, "modPlaceableXml", attrs.modPlaceableXml)
    MPTPreviewManager.setPreviewAttribute(node, "placeablesXmlIndex", attrs.placeablesXmlIndex)
    if attrs.metadataEditable ~= false then
        MPTPlaceableMetadata.applyUserAttributes(node, attrs)
    end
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

    local wrapper = createTransformGroup(MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry, "(unnamed)"))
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

local function getPlaceableI3DRoot(placeableRoot)
    local placeableGroup = getChild(placeableRoot, "placeable")
    if isValidNode(placeableGroup) and getNumOfChildren(placeableGroup) > 0 then
        return getChildAt(placeableGroup, 0)
    end
    return placeableRoot
end

MPTPreviewManager.getPlaceableI3DRoot = getPlaceableI3DRoot

local function findDynamicPartHolder(group, partIndex)
    for childIndex = 0, getNumOfChildren(group) - 1 do
        local child = getChildAt(group, childIndex)
        if getUserAttribute(child, "mptDynamicPartIndex") == partIndex then
            return child
        end
    end
    return nil
end

local function getOrCreateDynamicPartsGroup(placeableRoot)
    local group = getChild(placeableRoot, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
    if isValidNode(group) then
        if not M79Utils.toBool(getUserAttribute(group, "mptDynamicallyLoadedParts"))
            or not M79Utils.toBool(getUserAttribute(group, "mptTemporary")) then
            printWarning(string.format(
                "[MPT] Scenegraph node '%s/%s' already exists and is not a toolkit visualization; dynamically loaded parts skipped",
                getName(placeableRoot),
                MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME
            ))
            return nil
        end
        return group
    end

    group = createTransformGroup(MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
    link(placeableRoot, group)
    markTemporaryNode(group)
    setUserAttribute(group, "mptDynamicallyLoadedParts", UserAttributeType.BOOLEAN, true)
    setLockedGroup(group, true)
    if type(excludeFromSave) == "function" then
        excludeFromSave(group, true)
    else
        printWarning("[MPT] excludeFromSave is unavailable; dynamically loaded part visualizations must be cleared before saving")
    end
    return group
end

local function parseVec4(value)
    if value == nil then
        return nil
    end
    local values = {}
    for numberText in tostring(value):gmatch("[^%s,]+") do
        table.insert(values, tonumber(numberText))
    end
    if #values ~= 4 or values[1] == nil or values[2] == nil or values[3] == nil or values[4] == nil then
        return nil
    end
    return values[1], values[2], values[3], values[4]
end

local function shouldLoadDynamicallyLoadedPart(part)
    local filename = string.lower(M79Utils.normalizeSlashes(part.rawFilename or part.filename or ""))
    if filename:find("/effects/", 1, true) ~= nil
        or string.startsWith(filename, "$data/effects/")
        or string.startsWith(filename, "data/effects/") then
        return false, MPTLocalization.message("effectI3d")
    end
    return true, nil
end

function MPTPreviewManager.loadDynamicallyLoadedParts(placeableRoot, definition, sourceXmlFilename)
    local summary = {loaded = 0, alreadyLoaded = 0, filtered = 0, failed = 0}
    local parts = definition ~= nil and definition.dynamicallyLoadedParts or nil
    if not isValidNode(placeableRoot) or parts == nil or #parts == 0 then
        return summary
    end

    local loadableParts = {}
    for _, part in ipairs(parts) do
        local shouldLoad = shouldLoadDynamicallyLoadedPart(part)
        if shouldLoad then
            table.insert(loadableParts, part)
        else
            summary.filtered = summary.filtered + 1
        end
    end
    if #loadableParts == 0 then
        return summary
    end

    local group = getOrCreateDynamicPartsGroup(placeableRoot)
    if group == nil then
        summary.failed = #loadableParts
        return summary
    end

    local baseI3DRoot = getPlaceableI3DRoot(placeableRoot)
    local function warn(part, message)
        summary.failed = summary.failed + 1
        printWarning(string.format(
            "[MPT] dynamicallyLoadedPart(%d) skipped: %s (%s)",
            part.index or -1,
            tostring(message),
            tostring(sourceXmlFilename or definition.xmlFilename)
        ))
    end

    for _, part in ipairs(loadableParts) do
        if findDynamicPartHolder(group, part.index) ~= nil then
            summary.alreadyLoaded = summary.alreadyLoaded + 1
        elseif string.isNilOrWhitespace(part.filename) then
            warn(part, part.resolveError or (MPTLocalization.message("resolveFailed", "path", part.rawFilename)))
        else
            local loadedRoot, _, failedReason = loadSharedI3DFile(part.filename, false, false)
            if not isValidNode(loadedRoot) or failedReason ~= LoadI3DFailedReason.NONE then
                if isValidNode(loadedRoot) then
                    delete(loadedRoot)
                end
                warn(part, MPTLocalization.message("i3dError", "path", part.filename))
            else
                local partNode = MPTPathResolver.resolveI3DNode(loadedRoot, part.node or "0")
                local linkNode = MPTPathResolver.resolveI3DNode(baseI3DRoot, part.linkNode or "0>", definition.i3dMappings)
                if not isValidNode(partNode) then
                    delete(loadedRoot)
                    warn(part, MPTLocalization.message("missingNode", "name", part.node))
                elseif not isValidNode(linkNode) then
                    delete(loadedRoot)
                    warn(part, MPTLocalization.message("missingLink", "name", part.linkNode))
                else
                    local rotationNode = MPTPathResolver.resolveI3DNode(loadedRoot, part.rotationNode or part.node or "0") or partNode
                    local px, py, pz = M79Utils.parseVec3(part.position)
                    if px ~= nil then
                        setTranslation(partNode, px, py, pz)
                    end
                    local rx, ry, rz = M79Utils.parseVec3(part.rotation)
                    if rx ~= nil then
                        setRotation(rotationNode, M79Utils.degToRad(rx), M79Utils.degToRad(ry), M79Utils.degToRad(rz))
                    end
                    local sx, sy, sz, sw = parseVec4(part.shaderParameter)
                    if not string.isNilOrWhitespace(part.shaderParameterName) and sx ~= nil then
                        setShaderParameter(partNode, part.shaderParameterName, sx, sy, sz, sw, false)
                    end

                    removeFromPhysics(partNode)
                    local holder = createTransformGroup(string.format("part_%03d", (part.index or 0) + 1))
                    link(group, holder)
                    local lx, ly, lz = localToLocal(linkNode, group, 0, 0, 0)
                    local dx, dy, dz = localDirectionToLocal(linkNode, group, 0, 0, 1)
                    local ux, uy, uz = localDirectionToLocal(linkNode, group, 0, 1, 0)
                    setTranslation(holder, lx, ly, lz)
                    setDirection(holder, dx, dy, dz, ux, uy, uz)
                    link(holder, partNode)
                    setUserAttribute(holder, "mptDynamicPartIndex", UserAttributeType.INTEGER, part.index or 0)
                    setUserAttribute(holder, "mptDynamicPartFilename", UserAttributeType.STRING, part.filename)
                    setLockedGroup(holder, true)
                    if partNode ~= loadedRoot then
                        delete(loadedRoot)
                    end
                    summary.loaded = summary.loaded + 1
                end
            end
        end
    end

    return summary
end

function MPTPreviewManager.updatePreviewName(node, entry, suffix)
    if not isValidNode(node) or entry == nil or not M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) then
        return false
    end
    setName(node, MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry, "(unnamed)") .. (suffix or ""))
    return true
end

local function visitMarkedPreviews(node, callback, temporaryRoot, nodeCallback, insideTemporary)
    if not isValidNode(node) then
        return
    end

    if nodeCallback ~= nil then
        insideTemporary = insideTemporary or M79Utils.toBool(getUserAttribute(node, "mptTemporary"))
        nodeCallback(node, insideTemporary)
    end

    if M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) and node ~= temporaryRoot then
        callback(node)
    end

    for i = 0, getNumOfChildren(node) - 1 do
        visitMarkedPreviews(getChildAt(node, i), callback, temporaryRoot, nodeCallback, insideTemporary)
    end
end

function MPTPreviewManager.iteratePreviewNodes(callback, nodeCallback)
    -- Auxiliary previews such as husbandry fences may live below their real
    -- preplaced object so they inherit its transform. Scan the complete scene
    -- instead of limiting discovery to the global temporary root.
    visitMarkedPreviews(getRootNode(), callback, MPTPreviewManager.getTemporaryRoot(), nodeCallback, false)
end

function MPTPreviewManager.collectPreviewNodes(nodeCallback)
    local nodes = {}
    MPTPreviewManager.iteratePreviewNodes(function(node)
        table.insert(nodes, {node = node})
    end, nodeCallback)
    return nodes
end

function MPTPreviewManager.deletePreviewNodesByRuntimeKey(runtimeKey)
    if string.isNilOrWhitespace(runtimeKey) then
        return false, MPTLocalization.message("runtimeKey")
    end

    return MPTPreviewManager.deletePreviewNodesByRuntimeKeys({runtimeKey})
end

function MPTPreviewManager.deletePreviewNodesByRuntimeKeys(runtimeKeys)
    local wanted = {}
    for _, key in ipairs(runtimeKeys) do
        if string.isNilOrWhitespace(key) then return false, MPTLocalization.message("runtimeKey") end
        wanted[key] = true
    end
    if next(wanted) == nil then return true, 0 end
    local nodes = {}
    MPTPreviewManager.iteratePreviewNodes(function(node)
        local key = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey")
        while key ~= nil and not wanted[key] do
            key = key:match("^(.*):[^:]*$")
        end
        if key ~= nil then
            table.insert(nodes, node)
        end
    end)

    for _, node in ipairs(nodes) do
        if isValidNode(node) then
            if type(excludeFromSave) == "function" then
                excludeFromSave(node, false)
            end
            delete(node)
        end
        if isValidNode(node) then
            return false, MPTLocalization.message("previewRemains")
        end
    end
    return true, #nodes
end

-- A runtime key identifies a row, not the object currently occupying it.
function MPTPreviewManager.matchesEntry(node, entry, auxiliary)
    if not entry or not isValidNode(node) then return false end
    local function attr(key) return MPTPreviewManager.getPreviewAttribute(node, key) end
    local id = attr("uniqueId")
    if (id or "") ~= (entry.uniqueId or "") and not (auxiliary and M79Utils.isBlank(id)) then return false end
    if M79Utils.normalizeSlashes(attr("xmlFilename") or "") ~= M79Utils.normalizeSlashes(entry.filename or "") then return false end
    local source = attr("sourceType")
    if source and entry.sourceType and source ~= entry.sourceType then return false end
    local mod = attr("modName")
    if mod and entry.sourceType == "mod" and mod ~= (entry.effectiveModName or entry.modName) then return false end
    local fence = M79Utils.toBool(getUserAttribute(node, "mptFencePreview"))
    if auxiliary then return fence and entry.hasHusbandryFence == true end
    return not entry.isPreplaced and not M79Utils.toBool(getUserAttribute(node, "mptAuxiliaryPreview"))
        and fence == (entry.isFence == true)
        and M79Utils.toBool(getUserAttribute(node, "mptRiceFieldPreview")) == (entry.isRiceField == true)
end

function MPTPreviewManager.remapPreviewRuntimeKeys(placeablesByUniqueId, previewNodes)
    local remapped = 0
    local function remapDescendants(node, previousRuntimeKey, expectedRuntimeKey)
        if not isValidNode(node) or string.isNilOrWhitespace(previousRuntimeKey) then return end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            local child = getChildAt(node, childIndex)
            if MPTPreviewManager.getPreviewAttribute(child, "runtimeKey") == previousRuntimeKey then
                MPTPreviewManager.setPreviewAttribute(child, "runtimeKey", expectedRuntimeKey)
            end
            remapDescendants(child, previousRuntimeKey, expectedRuntimeKey)
        end
    end
    local function remapNode(node)
        local uniqueId = MPTPreviewManager.getPreviewAttribute(node, "uniqueId")
        local currentRuntimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey")
        local auxiliary = MPTPreviewManager.isHusbandryFenceRuntimeKey(currentRuntimeKey)
        if string.isNilOrWhitespace(uniqueId) and auxiliary then
            local owner = getParent(node)
            while isValidNode(owner) and string.isNilOrWhitespace(uniqueId) do
                uniqueId = MPTPreviewManager.getPreviewAttribute(owner, "uniqueId")
                owner = getParent(owner)
            end
        end
        local entry = not string.isNilOrWhitespace(uniqueId)
            and placeablesByUniqueId ~= nil
            and placeablesByUniqueId[uniqueId]
            or nil
        -- A duplicate ID maps to the first occurrence only. Keep the XML
        -- index assigned to each preview during creation in this case.
        if entry and entry.status and entry.status.duplicateUniqueId then return end
        if MPTPreviewManager.matchesEntry(node, entry, auxiliary) and not string.isNilOrWhitespace(entry.runtimeKey) then
            local expectedRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, auxiliary)
            local previousRuntimeKey = currentRuntimeKey
            if string.isNilOrWhitespace(previousRuntimeKey) then
                local previousIndex = tonumber(MPTPreviewManager.getPreviewAttribute(node, "placeablesXmlIndex"))
                previousRuntimeKey = previousIndex ~= nil
                    and MPTPreviewManager.getFencePreviewRuntimeKey("placeable:" .. tostring(previousIndex), auxiliary)
                    or nil
            end
            local changed = false
            if currentRuntimeKey ~= expectedRuntimeKey then
                MPTPreviewManager.setPreviewAttribute(node, "runtimeKey", expectedRuntimeKey)
                remapDescendants(node, previousRuntimeKey, expectedRuntimeKey)
                changed = true
            end
            if entry.index ~= nil
                and MPTPreviewManager.getPreviewAttribute(node, "placeablesXmlIndex") ~= entry.index then
                MPTPreviewManager.setPreviewAttribute(node, "placeablesXmlIndex", entry.index)
                changed = true
            end
            if changed then remapped = remapped + 1 end
        end
    end
    if previewNodes ~= nil then
        for _, preview in ipairs(previewNodes) do
            remapNode(preview.node or preview)
        end
    else
        MPTPreviewManager.iteratePreviewNodes(remapNode)
    end
    return remapped
end

function MPTPreviewManager.clearTemporaryRoot()
    local temporaryRoot = MPTPreviewManager.getTemporaryRoot()
    if temporaryRoot and not M79Utils.toBool(getUserAttribute(temporaryRoot, "mptTemporary")) then
        return false, 0
    end

    local embeddedPreviews = {}
    local embeddedDynamicGroups = {}
    local temporaryRootPreviewCount = 0
    local function collectTemporaryNodes(node, insideTemporaryRoot)
        if not isValidNode(node) then
            return
        end
        insideTemporaryRoot = insideTemporaryRoot or node == temporaryRoot
        if M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly")) and node ~= temporaryRoot then
            if insideTemporaryRoot then
                temporaryRootPreviewCount = temporaryRootPreviewCount + 1
            else
                table.insert(embeddedPreviews, node)
            end
        end
        if not insideTemporaryRoot
            and M79Utils.toBool(getUserAttribute(node, "mptDynamicallyLoadedParts"))
            and M79Utils.toBool(getUserAttribute(node, "mptTemporary")) then
            table.insert(embeddedDynamicGroups, node)
        end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            collectTemporaryNodes(getChildAt(node, childIndex), insideTemporaryRoot)
        end
    end
    collectTemporaryNodes(getRootNode(), false)

    for _, node in ipairs(embeddedPreviews) do
        if isValidNode(node) then
            if type(excludeFromSave) == "function" then
                excludeFromSave(node, false)
            end
            delete(node)
        end
    end

    for _, group in ipairs(embeddedDynamicGroups) do
        if isValidNode(group) then
            if type(excludeFromSave) == "function" then
                excludeFromSave(group, false)
            end
            delete(group)
        end
    end

    if temporaryRoot == nil then
        return true, #embeddedPreviews
    end
    if type(excludeFromSave) == "function" then
        excludeFromSave(temporaryRoot, false)
    end
    delete(temporaryRoot)
    return true, temporaryRootPreviewCount + #embeddedPreviews
end
