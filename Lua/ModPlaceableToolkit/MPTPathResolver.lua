-- Author: Morima79
-- Name: MPTPathResolver
-- Description: Path and parent-placeable resolution for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTPathResolver = {
    MAX_PARENT_DEPTH = 16,
    zipCapabilityCache = {},
    zipSupported = false
}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

local function addCandidate(candidates, seen, path, strategy)
    if isBlank(path) then
        return
    end

    local normalized = M79Utils.normalizeSlashes(path)
    local key = string.lower(normalized)
    if not seen[key] then
        seen[key] = true
        table.insert(candidates, {filename = normalized, strategy = strategy})
    end
end

local function buildDiagnostic(rawFilename, candidates)
    local lines = {string.format("Could not resolve '%s'. Checked:", tostring(rawFilename))}
    for _, candidate in ipairs(candidates) do
        table.insert(lines, string.format("- [%s] %s", candidate.strategy, candidate.filename))
    end
    return table.concat(lines, "\n")
end

function MPTPathResolver.resolveMapRoot(context)
    if context ~= nil and not isBlank(context.mapRoot) then
        return M79Utils.ensureTrailingSlash(context.mapRoot)
    end
    if context ~= nil and not isBlank(context.modDescFilename) then
        return M79Utils.ensureTrailingSlash(Utils.getDirectory(context.modDescFilename))
    end
    return ""
end

function MPTPathResolver.resolveModRoot(modName, context)
    if context ~= nil and not isBlank(context.modRoot) and (type(folderExists) ~= "function" or folderExists(context.modRoot)) then
        return M79Utils.ensureTrailingSlash(context.modRoot)
    end

    if not isBlank(modName) and g_modNameToDirectory ~= nil and not isBlank(g_modNameToDirectory[modName]) then
        return M79Utils.ensureTrailingSlash(g_modNameToDirectory[modName])
    end

    if context ~= nil and not isBlank(context.modExtractFolder) and not isBlank(modName) then
        return M79Utils.ensureTrailingSlash(M79Utils.joinPath(context.modExtractFolder, modName))
    end
    return ""
end

function MPTPathResolver.resolveSourceRoot(modName, context)
    if context.sourceType == "mod" then
        return MPTPathResolver.resolveModRoot(modName, context)
    elseif context.sourceType == "basegame" then
        return M79Utils.ensureTrailingSlash(context.gamePath or EditorUtils.getGameBasePath())
    end
    return MPTPathResolver.resolveMapRoot(context)
end

function MPTPathResolver.resolveFile(rawFilename, context)
    local candidates = {}
    local seen = {}
    if isBlank(rawFilename) then
        return nil, candidates, "Filename is empty"
    end

    context = context or {}
    local raw = M79Utils.normalizeSlashes(rawFilename)
    local modName, modRelative = M79Utils.parseModDirFilename(raw)
    if isBlank(modName) then
        modName = context.modName
    end

    if M79Utils.isAbsolutePath(raw) then
        addCandidate(candidates, seen, raw, "direct")
    end

    if not isBlank(modRelative) then
        if not isBlank(context.modRoot) then
            addCandidate(candidates, seen, M79Utils.joinPath(context.modRoot, modRelative), "modRoot")
        end
        if not isBlank(context.modExtractFolder) then
            addCandidate(candidates, seen, M79Utils.joinPath(M79Utils.joinPath(context.modExtractFolder, modName), modRelative), "modExtractFolder")
        end
        if g_modNameToDirectory ~= nil and not isBlank(g_modNameToDirectory[modName]) then
            addCandidate(candidates, seen, M79Utils.joinPath(g_modNameToDirectory[modName], modRelative), "g_modNameToDirectory")
        end
        if (context.zipCapabilitySupported or MPTPathResolver.zipSupported) and not isBlank(context.modExtractFolder) then
            addCandidate(candidates, seen, M79Utils.joinPath(context.modExtractFolder, modName .. ".zip/" .. modRelative), "zipVariant")
        end
    elseif string.startsWith(string.lower(raw), "$mapdir$") then
        local relative = raw:sub(9):gsub("^/+", "")
        addCandidate(candidates, seen, M79Utils.joinPath(MPTPathResolver.resolveMapRoot(context), relative), "mapdir")
    elseif string.startsWith(string.lower(raw), "$data") then
        -- Packed dataS files can be loaded by GE even when fileExists returns
        -- false. Resolve them against the same base path used to source the
        -- GIANTS scripts and treat that result as usable without probing it.
        local gameBasePath = context.gamePath or EditorUtils.getGameBasePath()
        addCandidate(candidates, seen, M79Utils.joinPath(gameBasePath, raw:sub(2)), "gameData")
        local resolvedOk, resolvedFilename = pcall(Utils.getFilename, raw, gameBasePath)
        if resolvedOk then
            addCandidate(candidates, seen, resolvedFilename, "gameDataHelper")
        end
    elseif string.startsWith(string.lower(raw), "data/") or string.startsWith(string.lower(raw), "datas/") then
        local gameBasePath = context.gamePath or EditorUtils.getGameBasePath()
        addCandidate(candidates, seen, M79Utils.joinPath(gameBasePath, raw), "gameData")
    elseif not M79Utils.isAbsolutePath(raw) then
        if not isBlank(context.relativeBaseDirectory) then
            addCandidate(candidates, seen, M79Utils.joinPath(context.relativeBaseDirectory, raw), "relativeBaseDirectory")
        end
        local sourceRoot = MPTPathResolver.resolveSourceRoot(modName, context)
        if not isBlank(sourceRoot) then
            addCandidate(candidates, seen, M79Utils.joinPath(sourceRoot, raw), "sourceRoot")
        end
        addCandidate(candidates, seen, raw, "relativeDirect")
    end

    local mapping = context.storeItemsFilenameMapping
    if mapping ~= nil then
        local mapped = mapping[string.lower(raw)]
        addCandidate(candidates, seen, mapped, "storeItemsMapping")
    end

    for _, candidate in ipairs(candidates) do
        if candidate.strategy == "gameData" or fileExists(candidate.filename) then
            return candidate.filename, candidates, nil
        end
    end

    return nil, candidates, buildDiagnostic(rawFilename, candidates)
end

function MPTPathResolver.resolvePlaceableXml(entry, context)
    if entry == nil then
        return nil, {}, "Placeable entry is nil"
    end

    context = context or {}
    context.sourceType = entry.sourceType or context.sourceType
    context.modName = entry.modName or context.modName
    return MPTPathResolver.resolveFile(entry.filename or entry.xmlFilename, context)
end

local function readDeletedNodes(xmlId)
    local deletedNodes = {}
    local seen = {}
    local function add(path)
        if not isBlank(path) and not seen[path] then
            seen[path] = true
            table.insert(deletedNodes, path)
        end
    end

    local index = 0
    local key = string.format("placeable.deletedNodes.deletedNode(%d)", index)
    while hasXMLProperty(xmlId, key) do
        add(getXMLString(xmlId, key .. "#node"))
        index = index + 1
        key = string.format("placeable.deletedNodes.deletedNode(%d)", index)
    end

    index = 0
    key = string.format("placeable.parentFile.attributes.set(%d)", index)
    while hasXMLProperty(xmlId, key) do
        local path = getXMLString(xmlId, key .. "#path")
        if not isBlank(path) and path:find("placeable%.deletedNodes%.deletedNode") and path:find("#node", 1, true) then
            add(getXMLString(xmlId, key .. "#value"))
        end
        index = index + 1
        key = string.format("placeable.parentFile.attributes.set(%d)", index)
    end
    return deletedNodes
end

local function appendUnique(target, values)
    local seen = {}
    for _, value in ipairs(target) do
        seen[value] = true
    end
    for _, value in ipairs(values) do
        if not seen[value] then
            seen[value] = true
            table.insert(target, value)
        end
    end
end

function MPTPathResolver.resolvePlaceableDefinition(xmlFilename, context, state)
    context = context or {}
    state = state or {visited = {}, depth = 0, chain = {}}
    local normalizedXml = M79Utils.normalizeSlashes(xmlFilename)
    local visitKey = string.lower(normalizedXml)

    if state.depth > MPTPathResolver.MAX_PARENT_DEPTH then
        return nil, string.format("Parent-placeable depth exceeds %d at '%s'", MPTPathResolver.MAX_PARENT_DEPTH, normalizedXml)
    end
    if state.visited[visitKey] then
        return nil, string.format("Parent-placeable cycle detected at '%s'", normalizedXml)
    end
    state.visited[visitKey] = true
    table.insert(state.chain, normalizedXml)

    -- XMLFile.load automatically resolves placeable.parentFile and emits GE
    -- warnings for relative parent paths before this resolver can handle them.
    -- The low-level reader gives us the unmodified XML document instead.
    local xmlId = loadXMLFile("mptPlaceableDefinition", normalizedXml)
    if xmlId == nil or xmlId == 0 or not hasXMLProperty(xmlId, "placeable") then
        if xmlId ~= nil and xmlId ~= 0 then
            delete(xmlId)
        end
        return nil, "Invalid placeable XML: " .. normalizedXml
    end

    local displayName = getXMLString(xmlId, "placeable.storeData.name.de")
    if isBlank(displayName) then
        displayName = getXMLString(xmlId, "placeable.storeData.name.en")
    end
    if isBlank(displayName) then
        displayName = getXMLString(xmlId, "placeable.storeData.name")
    end
    local parentFilename = getXMLString(xmlId, "placeable.parentFile#xmlFilename")
    local deletedNodes = readDeletedNodes(xmlId)
    local rawI3DFilename = getXMLString(xmlId, "placeable.base.filename")
    delete(xmlId)

    local definition
    if not isBlank(parentFilename) then
        local parentContext = {}
        for key, value in pairs(context) do
            parentContext[key] = value
        end
        parentContext.relativeBaseDirectory = M79Utils.dirname(normalizedXml)
        local resolvedParent, _, parentResolveError = MPTPathResolver.resolveFile(parentFilename, parentContext)
        if resolvedParent == nil then
            return nil, parentResolveError
        end

        local parentState = {visited = state.visited, depth = state.depth + 1, chain = state.chain}
        definition, parentResolveError = MPTPathResolver.resolvePlaceableDefinition(resolvedParent, context, parentState)
        if definition == nil then
            return nil, parentResolveError
        end
        appendUnique(definition.deletedNodes, deletedNodes)
        definition.childXmlFilename = normalizedXml
        if not isBlank(displayName) then
            definition.displayName = displayName
        end
        return definition, nil
    end

    if isBlank(rawI3DFilename) then
        return nil, "placeable.base.filename not found in " .. normalizedXml
    end

    local i3dContext = {}
    for key, value in pairs(context) do
        i3dContext[key] = value
    end
    local sourceRoot = MPTPathResolver.resolveSourceRoot(context.modName, context)
    i3dContext.relativeBaseDirectory = sourceRoot ~= "" and sourceRoot or M79Utils.dirname(normalizedXml)
    local resolvedI3D, _, i3dResolveError = MPTPathResolver.resolveFile(rawI3DFilename, i3dContext)
    if resolvedI3D == nil then
        return nil, i3dResolveError
    end

    definition = {
        xmlFilename = normalizedXml,
        i3dFilename = resolvedI3D,
        displayName = displayName,
        deletedNodes = deletedNodes,
        inheritanceChain = state.chain
    }
    return definition, nil
end

function MPTPathResolver.applyDeletedNodes(i3dRoot, deletedNodePaths)
    local warnings = {}
    local nodesToDelete = {}
    for _, nodePath in ipairs(deletedNodePaths or {}) do
        local relativeNodePath = tostring(nodePath):match("^%d+>(.*)$") or tostring(nodePath)
        local node = EditorUtils.getNodeByIndexPath(relativeNodePath, i3dRoot)
        if node == nil or node == 0 then
            table.insert(warnings, string.format("deletedNodes path not found: %s", tostring(nodePath)))
        else
            table.insert(nodesToDelete, node)
        end
    end
    for _, node in ipairs(nodesToDelete) do
        if entityExists(node) then
            delete(node)
        end
    end
    return warnings
end

function MPTPathResolver.runZipCapabilityTest(placeableXmlFilename, context)
    local cacheKey = string.lower(M79Utils.normalizeSlashes(placeableXmlFilename or ""))
    if MPTPathResolver.zipCapabilityCache[cacheKey] ~= nil then
        return MPTPathResolver.zipCapabilityCache[cacheKey]
    end

    local result = {supported = false, filename = placeableXmlFilename, reason = nil}
    if isBlank(placeableXmlFilename) or not placeableXmlFilename:find(".zip/", 1, true) then
        result.reason = "Select a placeable XML path inside a ZIP archive"
    elseif not fileExists(placeableXmlFilename) then
        result.reason = "fileExists cannot access the ZIP path"
    else
        local testContext = {}
        for key, value in pairs(context or {}) do
            testContext[key] = value
        end
        testContext.sourceType = "mod"
        testContext.modRoot = M79Utils.normalizeSlashes(placeableXmlFilename):match("^(.*%.zip/)")
        local definition, err = MPTPathResolver.resolvePlaceableDefinition(placeableXmlFilename, testContext)
        if definition == nil then
            result.reason = err
        else
            local i3dRef, failedReason = createI3DReference(definition.i3dFilename, true)
            if failedReason == LoadI3DFailedReason.NONE then
                result.supported = true
                MPTPathResolver.zipSupported = true
                delete(i3dRef)
            else
                result.reason = "createI3DReference cannot load the I3D from the ZIP path"
            end
        end
    end

    MPTPathResolver.zipCapabilityCache[cacheKey] = result
    return result
end
