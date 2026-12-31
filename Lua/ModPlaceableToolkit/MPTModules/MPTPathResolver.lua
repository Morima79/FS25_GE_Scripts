-- Author: Morima79
-- Name: MPTPathResolver
-- Description: Path and parent-placeable resolution for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTPathResolver = {
    MAX_PARENT_DEPTH = 16
}

local isBlank = M79Utils.isBlank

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
    local lines = {}
    for _, candidate in ipairs(candidates) do
        table.insert(lines, string.format("- [%s] %s", candidate.strategy, candidate.filename))
    end
    return MPTLocalization.message("pathNotFound", "path", rawFilename, "paths", table.concat(lines, "\n"))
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

-- GE exposes ZIP members under the archive stem, but folderExists returns false.
function MPTPathResolver.hasModRoot(root, checkFolder, checkFile)
    if isBlank(root) then return false end
    checkFolder = checkFolder or folderExists
    checkFile = checkFile or fileExists
    return (checkFolder and checkFolder(root))
        or checkFile(M79Utils.joinPath(root, "modDesc.xml"))
end

-- getModInstallPath() points to the editor profile. Look for the game profile
-- under Windows Documents, including redirected roots used by GE scripts.
function MPTPathResolver.defaultModsFolder()
    local appData = M79Utils.normalizeSlashes(getAppDataPath())
    local home = appData:match("^(.-)/[Aa]pp[Dd]ata/")
    local suffix = "/My Games/FarmingSimulator2025/mods/"
    local standard = home and (home .. "/Documents" .. suffix) or ""
    if standard ~= "" and folderExists(standard) then return standard end
    local config = XMLFile.loadIfExists("mptEditorPaths", appData .. "editor.xml")
    if config then
        local paths = config:getString("editor.script_dirs#paths", "")
        config:delete()
        for path in M79Utils.normalizeSlashes(paths):gmatch("[^;]+") do
            local parent = path:gsub("/+$", "")
            while parent:find("/", 1, true) do
                if folderExists(parent .. suffix) then return parent .. suffix end
                parent = parent:match("^(.*)/[^/]*$")
            end
        end
    end
    return standard
end

local function matchesModRoot(context, name)
    if isBlank(context.modRoot) then return false end
    if isBlank(name) then return true end
    local owner = context.modName
    if isBlank(owner) then
        owner = M79Utils.normalizeSlashes(context.modRoot):match("([^/]+)/?$")
    end
    return owner ~= nil and owner:lower() == name:lower()
end

local function switchMod(context, name)
    if not matchesModRoot(context, name) then context.modRoot = nil end
    context.sourceType = "mod"
    context.modName = name
end

function MPTPathResolver.resolveModRoot(modName, context)
    if context ~= nil and matchesModRoot(context, modName) and MPTPathResolver.hasModRoot(context.modRoot) then
        return M79Utils.ensureTrailingSlash(context.modRoot)
    end

    if context ~= nil and not isBlank(context.modExtractFolder) and not isBlank(modName) then
        return M79Utils.ensureTrailingSlash(M79Utils.joinPath(context.modExtractFolder, modName))
    end
    if not isBlank(modName) and g_modNameToDirectory ~= nil and not isBlank(g_modNameToDirectory[modName]) then
        return M79Utils.ensureTrailingSlash(g_modNameToDirectory[modName])
    end

    return ""
end

function MPTPathResolver.resolveModDescTitleFromSource(sourceFilename)
    if isBlank(sourceFilename) then
        return nil, nil
    end

    local directory = M79Utils.dirname(sourceFilename)
    local modDescFilename = nil
    local depth = 0
    while not isBlank(directory) and depth <= 8 do
        local candidate = M79Utils.joinPath(directory, "modDesc.xml")
        if fileExists(candidate) then
            modDescFilename = candidate
            break
        end
        local parent = M79Utils.dirname(directory)
        if isBlank(parent) or parent == directory then
            break
        end
        directory = parent
        depth = depth + 1
    end
    if modDescFilename == nil then
        return nil, nil
    end

    local xmlFile = XMLFile.load("mptModDescTitle", modDescFilename)
    if xmlFile == nil then
        return nil, modDescFilename
    end
    local title = xmlFile:getString("modDesc.title.de")
        or xmlFile:getString("modDesc.title.en")
        or xmlFile:getString("modDesc.title")
    xmlFile:delete()
    return not isBlank(title) and title or nil, modDescFilename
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
        return nil, candidates, MPTLocalization.message("emptyFilename")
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
        if matchesModRoot(context, modName) then
            addCandidate(candidates, seen, M79Utils.joinPath(context.modRoot, modRelative), "modRoot")
        end
        if not isBlank(context.modExtractFolder) then
            addCandidate(candidates, seen, M79Utils.joinPath(M79Utils.joinPath(context.modExtractFolder, modName), modRelative), "modExtractFolder")
        end
        if g_modNameToDirectory ~= nil and not isBlank(g_modNameToDirectory[modName]) then
            addCandidate(candidates, seen, M79Utils.joinPath(g_modNameToDirectory[modName], modRelative), "g_modNameToDirectory")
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
        if context.sourceType == "basegame" then
            local gameBasePath = context.gamePath or EditorUtils.getGameBasePath()
            addCandidate(candidates, seen, M79Utils.joinPath(gameBasePath, raw), "gameData")
        else
            -- Unprefixed data/ paths inside map and mod XML files are relative
            -- to that source root. Only explicit $data paths address the game.
            local sourceRoot = MPTPathResolver.resolveSourceRoot(modName, context)
            if not isBlank(sourceRoot) then
                addCandidate(candidates, seen, M79Utils.joinPath(sourceRoot, raw), "sourceRoot")
            end
            if not isBlank(context.relativeBaseDirectory) then
                addCandidate(candidates, seen, M79Utils.joinPath(context.relativeBaseDirectory, raw), "relativeBaseDirectory")
            end
        end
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

function MPTPathResolver.createEntryForSourceFilename(entry, filename)
    local result = {}
    for key, value in pairs(entry or {}) do
        result[key] = value
    end
    result.filename = filename

    local normalized = M79Utils.normalizeSlashes(filename or "")
    local lower = string.lower(normalized)
    local modName, modRelative = M79Utils.parseModDirFilename(normalized)
    if not isBlank(modRelative) then
        result.sourceType = "mod"
        result.modName = modName
    elseif string.startsWith(lower, "$data") or string.startsWith(lower, "data/") then
        -- Scenegraph xmlFilename values without $data still identify official
        -- game placeables. Map- and mod-local data/ references are classified
        -- from their containing XML instead and retain source-root priority.
        result.sourceType = "basegame"
        result.modName = nil
    elseif string.startsWith(lower, "$mapdir$") then
        result.sourceType = "map"
        result.modName = nil
    end
    return result
end

-- Preplaced stalls can have only a uniqueId in placeables.xml.
function MPTPathResolver.getSceneDefinitionEntry(entry)
    local node = entry.sceneNode
    if node ~= nil and node ~= 0 and entityExists(node) then
        local source = getUserAttribute(node, "xmlFilename")
        if not isBlank(source) then
            return MPTPathResolver.createEntryForSourceFilename(entry, source)
        end
    end
    return entry
end

function MPTPathResolver.resolvePlaceableXml(entry, context)
    if entry == nil then
        return nil, {}, MPTLocalization.message("entryNil")
    end

    context = context or {}
    local filename = entry.filename or entry.xmlFilename
    local normalized = M79Utils.normalizeSlashes(filename or "")
    local lower = string.lower(normalized)
    local embeddedModName, modRelative = M79Utils.parseModDirFilename(normalized)
    if not isBlank(modRelative) then
        switchMod(context, embeddedModName)
    elseif string.startsWith(lower, "$data") then
        context.sourceType = "basegame"
        context.modName = nil
    elseif string.startsWith(lower, "$mapdir$") then
        context.sourceType = "map"
        context.modName = nil
    else
        context.sourceType = entry.sourceType or context.sourceType
        if context.sourceType == "mod" then
            switchMod(context, entry.modName or context.modName)
        else
            context.modName = entry.modName
        end
    end
    return MPTPathResolver.resolveFile(filename, context)
end

function MPTPathResolver.resolveHusbandryFence(placeableXmlFilename, context, cache)
    if isBlank(placeableXmlFilename) then
        return nil, nil, MPTLocalization.message("xmlFilename")
    end

    local placeableDefinition, placeableError = MPTPathResolver.resolvePlaceableDefinition(placeableXmlFilename, context, nil, cache)
    if placeableDefinition == nil then
        return nil, nil, placeableError
    end
    local husbandryFence = placeableDefinition.husbandryFence
    if husbandryFence == nil or isBlank(husbandryFence.rawFilename) then
        return nil, nil, MPTLocalization.message("stallNotConfigured", "path", placeableXmlFilename)
    end

    local fenceContext = {}
    for key, value in pairs(context or {}) do fenceContext[key] = value end
    fenceContext.relativeBaseDirectory = M79Utils.dirname(husbandryFence.sourceXmlFilename or placeableXmlFilename)
    local resolvedFenceXml, _, resolveError = MPTPathResolver.resolveFile(husbandryFence.rawFilename, fenceContext)
    if resolvedFenceXml == nil then
        return nil, nil, resolveError
    end

    local modName, relative = M79Utils.parseModDirFilename(husbandryFence.rawFilename)
    if not isBlank(relative) then switchMod(fenceContext, modName) end
    local definition, definitionError = MPTPathResolver.resolvePlaceableDefinition(resolvedFenceXml, fenceContext, nil, cache)
    if definition == nil then
        return nil, nil, definitionError
    end
    return definition, resolvedFenceXml, nil, husbandryFence, placeableDefinition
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

local function readI3DMappings(xmlId)
    local mappings = {}
    local index = 0
    local key = string.format("placeable.i3dMappings.i3dMapping(%d)", index)
    while hasXMLProperty(xmlId, key) do
        local id = getXMLString(xmlId, key .. "#id")
        local nodePath = getXMLString(xmlId, key .. "#node")
        if not isBlank(id) and not isBlank(nodePath) then
            mappings[id] = nodePath
        end
        index = index + 1
        key = string.format("placeable.i3dMappings.i3dMapping(%d)", index)
    end
    return mappings
end

local function mergeMappings(target, source)
    for id, nodePath in pairs(source or {}) do
        target[id] = nodePath
    end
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

local function appendDynamicallyLoadedParts(target, values)
    for _, value in ipairs(values or {}) do
        value.index = #target
        table.insert(target, value)
    end
end

local function readDynamicallyLoadedParts(xmlId, xmlFilename, context)
    local parts = {}
    local index = 0
    local key = string.format("placeable.dynamicallyLoadedParts.dynamicallyLoadedPart(%d)", index)
    while hasXMLProperty(xmlId, key) do
        local rawFilename = getXMLString(xmlId, key .. "#filename")
        local partContext = {}
        for contextKey, value in pairs(context or {}) do
            partContext[contextKey] = value
        end
        partContext.relativeBaseDirectory = M79Utils.dirname(xmlFilename)

        local resolvedFilename, _, resolveError = MPTPathResolver.resolveFile(rawFilename, partContext)
        table.insert(parts, {
            index = index,
            key = key,
            rawFilename = rawFilename,
            filename = resolvedFilename,
            resolveError = resolveError,
            node = getXMLString(xmlId, key .. "#node") or "0",
            linkNode = getXMLString(xmlId, key .. "#linkNode") or "0>",
            position = getXMLString(xmlId, key .. "#position"),
            rotationNode = getXMLString(xmlId, key .. "#rotationNode"),
            rotation = getXMLString(xmlId, key .. "#rotation"),
            shaderParameterName = getXMLString(xmlId, key .. "#shaderParameterName"),
            shaderParameter = getXMLString(xmlId, key .. "#shaderParameter")
        })

        index = index + 1
        key = string.format("placeable.dynamicallyLoadedParts.dynamicallyLoadedPart(%d)", index)
    end
    return parts
end

local function readRiceFieldPump(xmlId, xmlFilename, context)
    local rawFilename = getXMLString(xmlId, "placeable.riceField.pump#filename")
    if isBlank(rawFilename) then
        return nil
    end

    local pumpContext = {}
    for contextKey, value in pairs(context or {}) do
        pumpContext[contextKey] = value
    end
    pumpContext.relativeBaseDirectory = M79Utils.dirname(xmlFilename)
    local resolvedFilename, _, resolveError = MPTPathResolver.resolveFile(rawFilename, pumpContext)
    return {
        rawFilename = rawFilename,
        filename = resolvedFilename,
        resolveError = resolveError
    }
end

local function readHusbandryFence(xmlId, xmlFilename)
    local rootKey = "placeable.husbandry.fence"
    local rawFilename = getXMLString(xmlId, rootKey .. "#xmlFilename")
    if isBlank(rawFilename) then
        return nil
    end

    local sections = {}
    local sectionIndex = 0
    local sectionKey = string.format("%s.sections.section(%d)", rootKey, sectionIndex)
    while hasXMLProperty(xmlId, sectionKey) do
        local nodes = {}
        local nodeIndex = 0
        local nodeKey = string.format("%s.node(%d)", sectionKey, nodeIndex)
        while hasXMLProperty(xmlId, nodeKey) do
            local nodeName = getXMLString(xmlId, nodeKey .. "#node")
            if not isBlank(nodeName) then
                table.insert(nodes, nodeName)
            end
            nodeIndex = nodeIndex + 1
            nodeKey = string.format("%s.node(%d)", sectionKey, nodeIndex)
        end
        table.insert(sections, {
            index = sectionIndex,
            segmentId = getXMLString(xmlId, sectionKey .. "#segmentId"),
            customizable = getXMLBool(xmlId, sectionKey .. "#customizable") == true,
            isReversed = getXMLBool(xmlId, sectionKey .. "#isReversed") == true,
            nodes = nodes
        })
        sectionIndex = sectionIndex + 1
        sectionKey = string.format("%s.sections.section(%d)", rootKey, sectionIndex)
    end

    return {
        rawFilename = rawFilename,
        sourceXmlFilename = xmlFilename,
        sections = sections
    }
end

local function readPlaceableDefinition(xmlFilename, context, state)
    context = context or {}
    state = state or {visited = {}, depth = 0, chain = {}}
    local normalizedXml = M79Utils.normalizeSlashes(xmlFilename)
    local visitKey = string.lower(normalizedXml)

    if state.depth > MPTPathResolver.MAX_PARENT_DEPTH then
        return nil, MPTLocalization.message("parentDepth", "depth", MPTPathResolver.MAX_PARENT_DEPTH, "path", normalizedXml)
    end
    if state.visited[visitKey] then
        return nil, MPTLocalization.message("parentCycle", "path", normalizedXml)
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
        return nil, MPTLocalization.message("invalidObjectXml", "path", normalizedXml)
    end

    local displayName = getXMLString(xmlId, "placeable.storeData.name.de")
    if isBlank(displayName) then
        displayName = getXMLString(xmlId, "placeable.storeData.name.en")
    end
    if isBlank(displayName) then
        displayName = getXMLString(xmlId, "placeable.storeData.name")
    end
    -- A parent store template needs the game's localized child parameters.
    -- Leave the mod title fallback intact instead of copying placeholders to GE.
    if displayName and displayName:find("%s", 1, true) then displayName = nil end
    local parentFilename = getXMLString(xmlId, "placeable.parentFile#xmlFilename")
    local deletedNodes = readDeletedNodes(xmlId)
    local i3dMappings = readI3DMappings(xmlId)
    local dynamicallyLoadedParts = readDynamicallyLoadedParts(xmlId, normalizedXml, context)
    local riceFieldPump = readRiceFieldPump(xmlId, normalizedXml, context)
    local husbandryFence = readHusbandryFence(xmlId, normalizedXml)
    local levelAreas = {}
    while true do
        local area = string.format("placeable.leveling.levelAreas.levelArea(%d)", #levelAreas)
        if not hasXMLProperty(xmlId, area) then break end
        table.insert(levelAreas, {startNode=getXMLString(xmlId, area .. "#startNode"),
            widthNode=getXMLString(xmlId, area .. "#widthNode"), heightNode=getXMLString(xmlId, area .. "#heightNode")})
    end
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

        local parentMod, relative = M79Utils.parseModDirFilename(parentFilename)
        if not isBlank(relative) then
            switchMod(parentContext, parentMod)
        elseif parentFilename:lower():match("^%$data") then
            parentContext.sourceType, parentContext.modName, parentContext.modRoot = "basegame", nil, nil
        elseif parentFilename:lower():match("^%$mapdir%$") then
            parentContext.sourceType, parentContext.modName, parentContext.modRoot = "map", nil, nil
        end
        local parentState = {visited = state.visited, depth = state.depth + 1, chain = state.chain}
        definition, parentResolveError = readPlaceableDefinition(resolvedParent, parentContext, parentState)
        if definition == nil then
            return nil, parentResolveError
        end
        appendUnique(definition.deletedNodes, deletedNodes)
        mergeMappings(definition.i3dMappings, i3dMappings)
        appendDynamicallyLoadedParts(definition.dynamicallyLoadedParts, dynamicallyLoadedParts)
        if riceFieldPump ~= nil then
            definition.riceFieldPump = riceFieldPump
        end
        if husbandryFence ~= nil then
            definition.husbandryFence = husbandryFence
        end
        if #levelAreas > 0 then definition.levelAreas = levelAreas end
        definition.childXmlFilename = normalizedXml
        if not isBlank(displayName) then
            definition.displayName = displayName
        end
        return definition, nil
    end

    if isBlank(rawI3DFilename) then
        return nil, MPTLocalization.message("filenameMissing", "path", normalizedXml)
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
        i3dMappings = i3dMappings,
        dynamicallyLoadedParts = dynamicallyLoadedParts,
        riceFieldPump = riceFieldPump,
        husbandryFence = husbandryFence,
        levelAreas = levelAreas,
        inheritanceChain = state.chain
    }
    return definition, nil
end

-- Definition tables are mutable on preview entries. Keep the template private
-- to one load and never cache failures or partial inheritance chains.
local function copyDefinition(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, item in pairs(value) do copy[key] = copyDefinition(item) end
    return copy
end

function MPTPathResolver.resolvePlaceableDefinition(xmlFilename, context, state, cache)
    if not cache or state then return readPlaceableDefinition(xmlFilename, context, state) end
    context = context or {}
    local key = table.concat({
        M79Utils.normalizeSlashes(xmlFilename), context.sourceType or "", context.modName or "",
        context.modRoot or "", context.modExtractFolder or "", context.mapRoot or "",
        context.modDescFilename or "", context.gamePath or "", context.relativeBaseDirectory or "",
        tostring(context.storeItemsFilenameMapping)
    }, "|")
    if cache[key] then return copyDefinition(cache[key]) end
    local definition, reason = readPlaceableDefinition(xmlFilename, context)
    if definition then cache[key] = copyDefinition(definition) end
    return definition, reason
end

local function resolveNodePath(i3dRoot, nodePath)
    local relativeNodePath = tostring(nodePath):match("^%d+>(.*)$") or tostring(nodePath)
    if relativeNodePath == "" and tostring(nodePath):find(">", 1, true) ~= nil then
        return i3dRoot
    end
    if relativeNodePath == ""
        or relativeNodePath:match("^%d") == nil
        or relativeNodePath:match("%d$") == nil
        or relativeNodePath:find("[^%d>|]") ~= nil
        or relativeNodePath:find("[>|][>|]") ~= nil then
        return nil
    end

    local node = i3dRoot
    for indexText in relativeNodePath:gmatch("%d+") do
        local index = tonumber(indexText)
        if node == nil or node == 0 or index == nil or index < 0 or index >= getNumOfChildren(node) then
            return nil
        end
        node = getChildAt(node, index)
    end
    return node
end

function MPTPathResolver.resolveI3DNode(i3dRoot, nodePath, i3dMappings)
    if i3dRoot == nil or i3dRoot == 0 or isBlank(nodePath) then
        return nil
    end
    local resolvedPath = i3dMappings ~= nil and i3dMappings[nodePath] or nil
    return resolveNodePath(i3dRoot, resolvedPath or nodePath)
end

local function collectSkinnedMeshBones(i3dRoot)
    local bones = {}
    local function visit(node)
        if getHasClassId(node, ClassIds.SHAPE) and getShapeIsSkinned(node) then
            for boneIndex = 0, getNumOfShapeBones(node) - 1 do
                bones[getShapeBone(node, boneIndex)] = node
            end
        end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            visit(getChildAt(node, childIndex))
        end
    end
    visit(i3dRoot)
    return bones
end

function MPTPathResolver.applyDeletedNodes(i3dRoot, deletedNodePaths, i3dMappings)
    local warnings = {}
    local nodesToDelete = {}
    local bones = collectSkinnedMeshBones(i3dRoot)
    for _, nodePath in ipairs(deletedNodePaths or {}) do
        local resolvedPath = i3dMappings ~= nil and i3dMappings[nodePath] or nil
        local node = resolveNodePath(i3dRoot, resolvedPath or nodePath)
        if node == nil or node == 0 then
            table.insert(warnings, MPTLocalization.message("deletedPath", "path", tostring(nodePath)))
        elseif bones[node] ~= nil and bones[node] ~= node then
            table.insert(warnings, MPTLocalization.message("deletedBone", "bone", getName(node), "mesh", getName(bones[node])))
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
