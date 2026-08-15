-- Name: MPTFenceGateCatalog
-- Description: Discover available fence gates from the current fence, Basegame, map and extracted mods
-- Hide: yes
-- Version: 1.0.0

MPTFenceGateCatalog = {}

local isBlank = M79Utils.isBlank

local function normalizedKey(value)
    return string.lower(M79Utils.normalizeSlashes(value or ""))
end

function MPTFenceGateCatalog.resolveStoreItemFilename(filename, baseDirectory)
    if isBlank(filename) or isBlank(baseDirectory) then return nil end
    local normalized = M79Utils.normalizeSlashes(filename)
    if M79Utils.isAbsolutePath(normalized) then return normalized end
    local lower = string.lower(normalized)
    if string.startsWith(lower, "$datas/") or string.startsWith(lower, "$data/") then
        return M79Utils.joinPath(baseDirectory, normalized:sub(2))
    elseif string.startsWith(lower, "$mapdir$") then
        return M79Utils.joinPath(baseDirectory, normalized:sub(9):gsub("^/+", ""))
    end
    return M79Utils.joinPath(baseDirectory, normalized)
end

local function makeMapFilename(filename, mapRoot)
    local normalized = M79Utils.normalizeSlashes(filename)
    local root = M79Utils.ensureTrailingSlash(M79Utils.normalizeSlashes(mapRoot or ""))
    if root ~= "" and string.startsWith(string.lower(normalized), string.lower(root)) then
        return "$mapdir$" .. normalized:sub(#root + 1)
    end
    return normalized
end

local function makeModFilename(filename, modRoot, modName)
    local normalized = M79Utils.normalizeSlashes(filename)
    local root = M79Utils.ensureTrailingSlash(M79Utils.normalizeSlashes(modRoot or ""))
    if root ~= "" and not isBlank(modName)
        and string.startsWith(string.lower(normalized), string.lower(root)) then
        return "$moddir$" .. modName .. "/" .. normalized:sub(#root + 1)
    end
    return normalized
end

local function getRecursiveFilePath(file)
    if type(file) == "string" then return file end
    if type(file) == "table" and not file.isDirectory and not isBlank(file.path) then
        return file.path
    end
    return nil
end

local function resolveLocalizedName(name, customEnvironment)
    if isBlank(name) or not string.startsWith(name, "$l10n_") then return name end
    local key = name:sub(7)
    if g_i18n ~= nil and type(g_i18n.hasText) == "function" and type(g_i18n.getText) == "function" then
        local ok, hasText = pcall(g_i18n.hasText, g_i18n, key, customEnvironment)
        if ok and hasText then
            local textOk, text = pcall(g_i18n.getText, g_i18n, key, customEnvironment)
            if textOk and not isBlank(text) then return text end
        end
        ok, hasText = pcall(g_i18n.hasText, g_i18n, key)
        if ok and hasText then
            local textOk, text = pcall(g_i18n.getText, g_i18n, key)
            if textOk and not isBlank(text) then return text end
        end
    end
    return nil
end

local function getDisplayName(xmlId, filename, customEnvironment)
    local name = resolveLocalizedName(
        getXMLString(xmlId, "placeable.storeData.name"),
        customEnvironment
    ) or getXMLString(xmlId, "placeable.storeData.name.de")
        or getXMLString(xmlId, "placeable.storeData.name.en")
    if isBlank(name) then
        name = M79Utils.normalizeSlashes(filename):match("([^/]+)%.xml$") or "Fence"
    end
    return name
end

local function getImageFilename(xmlId, candidate)
    local raw = getXMLString(xmlId, "placeable.storeData.image")
    if isBlank(raw) then return nil end
    local normalized = M79Utils.normalizeSlashes(raw)
    if M79Utils.isAbsolutePath(normalized) then
        return fileExists(normalized) and normalized or nil
    end
    local baseDirectory = candidate.assetRoot
    if isBlank(baseDirectory) then baseDirectory = Utils.getDirectory(candidate.resolvedFilename) end
    local _, modRelative = M79Utils.parseModDirFilename(normalized)
    local lower = string.lower(normalized)
    local resolved = not isBlank(modRelative) and M79Utils.joinPath(baseDirectory, modRelative)
        or (string.startsWith(lower, "$data")
        and MPTFenceGateCatalog.resolveStoreItemFilename(normalized, EditorUtils.getGameBasePath())
        or MPTFenceGateCatalog.resolveStoreItemFilename(normalized, baseDirectory))
    return not isBlank(resolved) and fileExists(resolved) and resolved or nil
end

local function addFenceFile(result, seen, candidate, currentXml)
    if candidate == nil or isBlank(candidate.resolvedFilename) then return end
    if not fileExists(candidate.resolvedFilename) then return end
    local loadOk, xmlId = pcall(loadXMLFile, "mptFenceGateCatalog", candidate.resolvedFilename)
    if not loadOk or xmlId == nil or xmlId == 0 then return end
    if not hasXMLProperty(xmlId, "placeable") then
        MPTXmlTransaction.closeXml(xmlId)
        return
    end
    local fenceName = getDisplayName(xmlId, candidate.resolvedFilename, candidate.modName)
    local imageFilename = getImageFilename(xmlId, candidate)
    local isCurrent = normalizedKey(candidate.resolvedFilename) == normalizedKey(currentXml)
    local segmentIndex = 0
    while hasXMLProperty(xmlId, string.format("placeable.fence.segment(%d)", segmentIndex)) do
        local key = string.format("placeable.fence.segment(%d)", segmentIndex)
        if getXMLString(xmlId, key .. "#class") == "FenceGate" then
            local id = getXMLString(xmlId, key .. "#id")
            local length = getXMLFloat(xmlId, key .. ".gate#length")
            if not isBlank(id) and length ~= nil and length > 0 then
                local dedupeKey = normalizedKey(candidate.resolvedFilename) .. "#" .. string.lower(id)
                if not seen[dedupeKey] then
                    seen[dedupeKey] = true
                    local origin = isCurrent and "Current fence" or candidate.origin
                    table.insert(result, {
                        id = id,
                        length = length,
                        fenceName = fenceName,
                        origin = origin,
                        currentDesign = isCurrent,
                        resolvedFilename = candidate.resolvedFilename,
                        placeableFilename = candidate.placeableFilename,
                        sourceType = candidate.sourceType,
                        modName = candidate.modName,
                        imageFilename = imageFilename,
                        label = string.format("[%s] %s (%.2f m) - %s", origin, id, length, fenceName)
                    })
                end
            end
        end
        segmentIndex = segmentIndex + 1
    end
    MPTXmlTransaction.closeXml(xmlId)
end

local function addRecursive(result, seen, root, sourceType, origin, modName, currentXml)
    if isBlank(root) or not folderExists(root) or Files == nil or type(Files.getFilesRecursive) ~= "function" then return end
    local ok, files = pcall(Files.getFilesRecursive, root)
    if not ok or type(files) ~= "table" then return end
    for _, file in ipairs(files or {}) do
        local filename = getRecursiveFilePath(file)
        if filename ~= nil and string.endsWith(string.lower(filename), ".xml") then
            local placeableFilename = sourceType == "mod"
                and makeModFilename(filename, root, modName)
                or makeMapFilename(filename, root)
            addFenceFile(result, seen, {
                resolvedFilename = filename,
                placeableFilename = placeableFilename,
                sourceType = sourceType,
                origin = origin,
                modName = modName,
                assetRoot = root
            }, currentXml)
        end
    end
end

local function addStoreItems(result, seen, filename, baseDirectory, origin, sourceType, currentXml)
    local xmlFile = XMLFile.loadIfExists("mptFenceGateStoreItems", filename)
    if xmlFile == nil then return end
    local root = xmlFile:getRootName()
    local keyRoot = root == "storeItems" and "storeItems.storeItem" or (root .. ".storeItems.storeItem")
    for _, key in xmlFile:iterator(keyRoot) do
        local raw = xmlFile:getString(key .. "#xmlFilename")
        if not isBlank(raw) then
            local resolved = MPTFenceGateCatalog.resolveStoreItemFilename(raw, baseDirectory)
            local lowerRaw = string.lower(M79Utils.normalizeSlashes(raw))
            local candidateSourceType = sourceType
            local candidateOrigin = origin
            local placeableFilename = raw
            if string.startsWith(lowerRaw, "$data") then
                candidateSourceType = "basegame"
                candidateOrigin = "Basegame"
            elseif sourceType == "map" then
                placeableFilename = makeMapFilename(resolved, baseDirectory)
            end
            addFenceFile(result, seen, {
                resolvedFilename = resolved,
                placeableFilename = placeableFilename,
                sourceType = candidateSourceType,
                origin = candidateOrigin,
                assetRoot = baseDirectory
            }, currentXml)
        end
    end
    xmlFile:delete()
end

local function addMapStoreItems(result, seen, toolkit, mapRoot, currentXml)
    local modDescFilename = toolkit.settings.modDescFilename
    local modDesc = not isBlank(modDescFilename) and XMLFile.loadIfExists("mptFenceGateMapModDesc", modDescFilename) or nil
    if modDesc == nil then return end
    addStoreItems(result, seen, modDescFilename, mapRoot, "Map", "map", currentXml)
    for _, mapKey in modDesc:iterator("modDesc.maps.map") do
        local configFilename = MPTFenceGateCatalog.resolveStoreItemFilename(
            modDesc:getString(mapKey .. "#configFilename"),
            mapRoot
        )
        local mapXml = XMLFile.loadIfExists("mptFenceGateMapXml", configFilename)
        if mapXml ~= nil then
            local storeItems = mapXml:getString("map.storeItems#filename")
            if not isBlank(storeItems) then
                addStoreItems(
                    result,
                    seen,
                    MPTFenceGateCatalog.resolveStoreItemFilename(storeItems, mapRoot),
                    mapRoot,
                    "Map",
                    "map",
                    currentXml
                )
            end
            mapXml:delete()
        end
    end
    modDesc:delete()
end

function MPTFenceGateCatalog.collect(toolkit, entry, auxiliary, currentXml)
    local cacheKey = table.concat({
        normalizedKey(currentXml),
        tostring(auxiliary == true),
        normalizedKey(toolkit.settings.modDescFilename),
        normalizedKey(toolkit.settings.modExtractFolder)
    }, "|")
    toolkit.fenceGateCatalogCache = toolkit.fenceGateCatalogCache or {}
    if toolkit.fenceGateCatalogCache[cacheKey] ~= nil then
        return toolkit.fenceGateCatalogCache[cacheKey]
    end
    local result, seen = {}, {}
    local mapRoot = not isBlank(toolkit.settings.modDescFilename)
        and Utils.getDirectory(toolkit.settings.modDescFilename)
        or nil
    local currentModName = entry.modName
    if isBlank(currentModName) then currentModName = M79Utils.parseModDirFilename(entry.filename) end
    local currentAssetRoot = entry.sourceType == "basegame" and toolkit.gamePath
        or (entry.sourceType == "mod" and not isBlank(toolkit.settings.modExtractFolder) and not isBlank(currentModName)
        and M79Utils.joinPath(toolkit.settings.modExtractFolder, currentModName) or mapRoot)
    addFenceFile(result, seen, {
        resolvedFilename = currentXml,
        placeableFilename = entry.filename,
        sourceType = entry.sourceType,
        origin = "Current fence",
        modName = currentModName,
        assetRoot = currentAssetRoot
    }, currentXml)
    if auxiliary then
        toolkit.fenceGateCatalogCache[cacheKey] = result
        return result
    end

    local context = {
        gamePath = toolkit.gamePath,
        modExtractFolder = toolkit.settings.modExtractFolder,
        modDescFilename = toolkit.settings.modDescFilename,
        mapRoot = mapRoot
    }
    for _, otherEntry in ipairs(toolkit.placeablesCache or {}) do
        if otherEntry.isFence then
            local otherModName = otherEntry.modName
            if isBlank(otherModName) then otherModName = M79Utils.parseModDirFilename(otherEntry.filename) end
            local resolved = MPTPathResolver.resolvePlaceableXml(otherEntry, context)
            addFenceFile(result, seen, {
                resolvedFilename = resolved,
                placeableFilename = otherEntry.filename,
                sourceType = otherEntry.sourceType,
                origin = otherEntry.sourceType == "basegame" and "Basegame"
                    or (otherEntry.sourceType == "mod" and ("Mod: " .. tostring(otherModName or "unknown")) or "Map"),
                modName = otherModName,
                assetRoot = otherEntry.sourceType == "basegame" and toolkit.gamePath
                    or (otherEntry.sourceType == "mod" and not isBlank(otherModName)
                    and M79Utils.joinPath(toolkit.settings.modExtractFolder, otherModName) or mapRoot)
            }, currentXml)
        end
    end

    local gameRoot = toolkit.gamePath
    local basegameStoreItems = MPTFenceGateCatalog.resolveStoreItemFilename("$dataS/storeItems.xml", gameRoot)
    if not isBlank(basegameStoreItems) then
        addStoreItems(result, seen, basegameStoreItems, gameRoot, "Basegame", "basegame", currentXml)
    end
    mapRoot = context.mapRoot
    if not isBlank(mapRoot) then
        addMapStoreItems(result, seen, toolkit, mapRoot, currentXml)
        addRecursive(result, seen, mapRoot, "map", "Map", nil, currentXml)
    end
    local extractRoot = toolkit.settings.modExtractFolder
    if not isBlank(extractRoot) and folderExists(extractRoot) then
        local ok, files = pcall(Files.getFilesRecursive, extractRoot)
        if ok and type(files) == "table" then
            for _, file in ipairs(files or {}) do
                local filename = getRecursiveFilePath(file)
                if filename ~= nil and string.endsWith(string.lower(filename), ".xml") then
                    local normalized = M79Utils.normalizeSlashes(filename)
                    local relative = normalized:sub(#M79Utils.ensureTrailingSlash(M79Utils.normalizeSlashes(extractRoot)) + 1)
                    local modName = relative:match("^([^/]+)")
                    local modRoot = not isBlank(modName) and M79Utils.joinPath(extractRoot, modName) or extractRoot
                    addFenceFile(result, seen, {
                        resolvedFilename = filename,
                        placeableFilename = makeModFilename(filename, modRoot, modName),
                        sourceType = "mod",
                        origin = "Mod: " .. tostring(modName or "unknown"),
                        modName = modName,
                        assetRoot = modRoot
                    }, currentXml)
                end
            end
        end
    end
    table.sort(result, function(a, b)
        if a.currentDesign ~= b.currentDesign then return a.currentDesign end
        return string.lower(a.label) < string.lower(b.label)
    end)
    toolkit.fenceGateCatalogCache[cacheKey] = result
    return result
end
