-- Name: MPTFenceGateCatalog
-- Description: Discover available fence designs and gates from Basegame, map and extracted mods
-- Hide: yes
-- Version: 1.0.0

MPTFenceGateCatalog = {}

local isBlank = M79Utils.isBlank
local basegameTexts = nil
local basegameTextsLanguage = nil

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

local function getBasegameLanguageCode()
    if type(getLanguage) ~= "function" or type(getLanguageCode) ~= "function" then
        return "en"
    end
    local languageOk, language = pcall(getLanguage)
    if not languageOk then return "en" end
    local codeOk, languageCode = pcall(getLanguageCode, language)
    return codeOk and not isBlank(languageCode) and languageCode or "en"
end

local function loadBasegameTexts()
    if EditorUtils == nil or type(EditorUtils.getGameBasePath) ~= "function"
        or type(loadXMLFile) ~= "function" then
        return {}
    end
    local languageCode = getBasegameLanguageCode()
    if basegameTextsLanguage == languageCode and basegameTexts ~= nil then return basegameTexts end

    local gameRoot = EditorUtils.getGameBasePath()
    if isBlank(gameRoot) then return {} end
    local localizedFilename = M79Utils.joinPath(
        gameRoot,
        "dataS/l10n/l10n_" .. languageCode .. ".xml"
    )
    local candidates = {localizedFilename}
    if languageCode ~= "en" then
        local englishFilename = M79Utils.joinPath(gameRoot, "dataS/l10n/l10n_en.xml")
        candidates[#candidates + 1] = englishFilename
    end
    local loadedTexts = {}
    for _, filename in ipairs(candidates) do
        local loadOk, xmlId = pcall(loadXMLFile, "mptFenceGateBasegameL10n", filename)
        if loadOk and xmlId ~= nil and xmlId ~= 0 then
            local index = 0
            while hasXMLProperty(xmlId, string.format("l10n.elements.e(%d)", index)) do
                local key = string.format("l10n.elements.e(%d)", index)
                local textKey = getXMLString(xmlId, key .. "#k")
                local textValue = getXMLString(xmlId, key .. "#v")
                if not isBlank(textKey) and not isBlank(textValue) then
                    loadedTexts[textKey] = textValue
                end
                index = index + 1
            end
            MPTXmlTransaction.closeXml(xmlId)
            if next(loadedTexts) ~= nil then break end
        end
    end
    basegameTextsLanguage = languageCode
    basegameTexts = loadedTexts
    return basegameTexts
end

function MPTFenceGateCatalog.resolveBasegameLocalizedName(name)
    if isBlank(name) then return nil end
    local key = string.startsWith(name, "$l10n_") and name:sub(7) or name
    return loadBasegameTexts()[key]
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
    return MPTFenceGateCatalog.resolveBasegameLocalizedName(key)
end

local function resolveRelatedFilename(filename, sourceFilename, candidate)
    local normalized = M79Utils.normalizeSlashes(filename)
    if M79Utils.isAbsolutePath(normalized) then return normalized end
    local lower = string.lower(normalized)
    local _, modRelative = M79Utils.parseModDirFilename(normalized)
    if not isBlank(modRelative) then
        return MPTFenceGateCatalog.resolveStoreItemFilename(modRelative, candidate.assetRoot)
    elseif string.startsWith(lower, "$data") then
        return MPTFenceGateCatalog.resolveStoreItemFilename(normalized, EditorUtils.getGameBasePath())
    elseif string.startsWith(lower, "$mapdir$") then
        return MPTFenceGateCatalog.resolveStoreItemFilename(normalized, candidate.assetRoot)
    end
    return MPTFenceGateCatalog.resolveStoreItemFilename(normalized, Utils.getDirectory(sourceFilename))
end

local function readStoreDataLayer(xmlId, filename)
    local layer = {
        name = getXMLString(xmlId, "placeable.storeData.name"),
        nameDe = getXMLString(xmlId, "placeable.storeData.name.de"),
        nameEn = getXMLString(xmlId, "placeable.storeData.name.en"),
        image = getXMLString(xmlId, "placeable.storeData.image"),
        imageSourceFilename = filename
    }
    local setIndex = 0
    while hasXMLProperty(xmlId, string.format("placeable.parentFile.attributes.set(%d)", setIndex)) do
        local setKey = string.format("placeable.parentFile.attributes.set(%d)", setIndex)
        local path = string.lower(getXMLString(xmlId, setKey .. "#path") or ""):gsub("^%.", "")
        local value = getXMLString(xmlId, setKey .. "#value")
        if not isBlank(value) then
            if path == "placeable.storedata.name" or path == "storedata.name" then
                layer.name = value
            elseif path == "placeable.storedata.name.de" or path == "storedata.name.de" then
                layer.nameDe = value
            elseif path == "placeable.storedata.name.en" or path == "storedata.name.en" then
                layer.nameEn = value
            elseif path == "placeable.storedata.image" or path == "storedata.image" then
                layer.image = value
                layer.imageSourceFilename = filename
            end
        end
        setIndex = setIndex + 1
    end
    return layer, getXMLString(xmlId, "placeable.parentFile#xmlFilename")
        or getXMLString(xmlId, "placeable.parentFile#filename")
end

local function getInheritedStoreData(xmlId, filename, candidate)
    local result, parentFilename = readStoreDataLayer(xmlId, filename)
    local visited = {[normalizedKey(filename)] = true}
    local depth = 0
    while (isBlank(result.name) or isBlank(result.image)) and not isBlank(parentFilename) and depth < 8 do
        local resolvedParent = resolveRelatedFilename(parentFilename, filename, candidate)
        local parentKey = normalizedKey(resolvedParent)
        if isBlank(resolvedParent) or visited[parentKey] or not fileExists(resolvedParent) then break end
        visited[parentKey] = true
        local loadOk, parentXmlId = pcall(loadXMLFile, "mptFenceGateCatalogParent", resolvedParent)
        if not loadOk or parentXmlId == nil or parentXmlId == 0 then break end
        local parentLayer, nextParentFilename = readStoreDataLayer(parentXmlId, resolvedParent)
        if isBlank(result.name) then result.name = parentLayer.name end
        if isBlank(result.nameDe) then result.nameDe = parentLayer.nameDe end
        if isBlank(result.nameEn) then result.nameEn = parentLayer.nameEn end
        if isBlank(result.image) then
            result.image = parentLayer.image
            result.imageSourceFilename = parentLayer.imageSourceFilename
        end
        parentFilename = nextParentFilename
        filename = resolvedParent
        MPTXmlTransaction.closeXml(parentXmlId)
        depth = depth + 1
    end
    return result
end

local function getDisplayName(storeData, filename, customEnvironment)
    local name = resolveLocalizedName(storeData.name, customEnvironment)
        or storeData.nameDe
        or storeData.nameEn
    if isBlank(name) then
        name = M79Utils.normalizeSlashes(filename):match("([^/]+)%.xml$") or "Fence"
    end
    return name
end

local function getImageFilename(storeData, candidate)
    local raw = storeData.image
    if isBlank(raw) then return nil end
    local resolved = resolveRelatedFilename(raw, storeData.imageSourceFilename, candidate)
    if isBlank(resolved) then return nil end
    if fileExists(resolved) then return resolved end
    if string.endsWith(string.lower(resolved), ".png") then
        local compiledFilename = resolved:sub(1, -5) .. ".dds"
        if fileExists(compiledFilename) then return compiledFilename end
    end
    return nil
end

local function addFenceFile(result, seen, candidate, currentXml, catalogKind)
    if candidate == nil or isBlank(candidate.resolvedFilename) then return end
    if not fileExists(candidate.resolvedFilename) then return end
    local loadOk, xmlId = pcall(loadXMLFile, "mptFenceGateCatalog", candidate.resolvedFilename)
    if not loadOk or xmlId == nil or xmlId == 0 then return end
    if not hasXMLProperty(xmlId, "placeable") then
        MPTXmlTransaction.closeXml(xmlId)
        return
    end
    local storeData = getInheritedStoreData(xmlId, candidate.resolvedFilename, candidate)
    local fenceName = getDisplayName(storeData, candidate.resolvedFilename, candidate.modName)
    local fenceFilename = M79Utils.normalizeSlashes(candidate.resolvedFilename):match("([^/]+)%.xml$")
        or M79Utils.normalizeSlashes(candidate.resolvedFilename):match("([^/]+)$")
        or "Fence"
    local imageFilename = getImageFilename(storeData, candidate)
    local isCurrent = not isBlank(currentXml)
        and normalizedKey(candidate.resolvedFilename) == normalizedKey(currentXml)
    local defaultSegmentId = nil
    local segmentIndex = 0
    while hasXMLProperty(xmlId, string.format("placeable.fence.segment(%d)", segmentIndex)) do
        local key = string.format("placeable.fence.segment(%d)", segmentIndex)
        local className = getXMLString(xmlId, key .. "#class") or "FenceSegment"
        if className == "FenceGate" and catalogKind ~= "fences" then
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
                        fenceFilename = fenceFilename,
                        origin = origin,
                        currentDesign = isCurrent,
                        resolvedFilename = candidate.resolvedFilename,
                        placeableFilename = candidate.placeableFilename,
                        sourceType = candidate.sourceType,
                        modName = candidate.modName,
                        imageFilename = imageFilename,
                        label = string.format(
                            "[%s] %s (%.2f m) - %s [%s]",
                            origin,
                            id,
                            length,
                            fenceName,
                            fenceFilename
                        )
                    })
                end
            end
        elseif className ~= "FenceGate" and defaultSegmentId == nil then
            defaultSegmentId = getXMLString(xmlId, key .. "#id")
        end
        segmentIndex = segmentIndex + 1
    end
    if catalogKind == "fences" and not isBlank(defaultSegmentId) then
        local dedupeKey = normalizedKey(candidate.resolvedFilename)
        if not seen[dedupeKey] then
            seen[dedupeKey] = true
            table.insert(result, {
                id = defaultSegmentId,
                defaultSegmentId = defaultSegmentId,
                fenceName = fenceName,
                fenceFilename = fenceFilename,
                origin = candidate.origin,
                resolvedFilename = candidate.resolvedFilename,
                placeableFilename = candidate.placeableFilename,
                sourceType = candidate.sourceType,
                modName = candidate.modName,
                assetRoot = candidate.assetRoot,
                imageFilename = imageFilename,
                label = string.format(
                    "[%s] %s [%s]",
                    tostring(candidate.origin),
                    fenceName,
                    fenceFilename
                )
            })
        end
    end
    MPTXmlTransaction.closeXml(xmlId)
end

local function addRecursive(result, seen, root, sourceType, origin, modName, currentXml, catalogKind)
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
            }, currentXml, catalogKind)
        end
    end
end

local function addStoreItems(result, seen, filename, baseDirectory, origin, sourceType, currentXml, catalogKind)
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
            }, currentXml, catalogKind)
        end
    end
    xmlFile:delete()
end

local function addMapStoreItems(result, seen, toolkit, mapRoot, currentXml, catalogKind)
    local modDescFilename = toolkit.settings.modDescFilename
    local modDesc = not isBlank(modDescFilename) and XMLFile.loadIfExists("mptFenceGateMapModDesc", modDescFilename) or nil
    if modDesc == nil then return end
    addStoreItems(result, seen, modDescFilename, mapRoot, "Map", "map", currentXml, catalogKind)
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
                    currentXml,
                    catalogKind
                )
            end
            mapXml:delete()
        end
    end
    modDesc:delete()
end

local function collectCatalog(toolkit, entry, auxiliary, currentXml, catalogKind)
    catalogKind = catalogKind or "gates"
    local cacheKey = table.concat({
        catalogKind,
        normalizedKey(currentXml),
        tostring(auxiliary == true),
        normalizedKey(toolkit.settings.modDescFilename),
        normalizedKey(toolkit.settings.modExtractFolder)
    }, "|")
    local cacheName = catalogKind == "fences" and "fenceCatalogCache" or "fenceGateCatalogCache"
    toolkit[cacheName] = toolkit[cacheName] or {}
    if toolkit[cacheName][cacheKey] ~= nil then
        return toolkit[cacheName][cacheKey]
    end
    local result, seen = {}, {}
    local mapRoot = not isBlank(toolkit.settings.modDescFilename)
        and Utils.getDirectory(toolkit.settings.modDescFilename)
        or nil
    if entry ~= nil and not isBlank(currentXml) then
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
        }, currentXml, catalogKind)
    end
    if auxiliary then
        toolkit[cacheName][cacheKey] = result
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
            }, currentXml, catalogKind)
        end
    end

    local gameRoot = toolkit.gamePath
    local basegameStoreItems = MPTFenceGateCatalog.resolveStoreItemFilename("$dataS/storeItems.xml", gameRoot)
    if not isBlank(basegameStoreItems) then
        addStoreItems(result, seen, basegameStoreItems, gameRoot, "Basegame", "basegame", currentXml, catalogKind)
    end
    mapRoot = context.mapRoot
    if not isBlank(mapRoot) then
        addMapStoreItems(result, seen, toolkit, mapRoot, currentXml, catalogKind)
        addRecursive(result, seen, mapRoot, "map", "Map", nil, currentXml, catalogKind)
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
                    }, currentXml, catalogKind)
                end
            end
        end
    end
    table.sort(result, function(a, b)
        if a.currentDesign ~= b.currentDesign then return a.currentDesign end
        return string.lower(a.label) < string.lower(b.label)
    end)
    toolkit[cacheName][cacheKey] = result
    return result
end

function MPTFenceGateCatalog.collect(toolkit, entry, auxiliary, currentXml)
    return collectCatalog(toolkit, entry, auxiliary, currentXml, "gates")
end

function MPTFenceGateCatalog.collectFences(toolkit)
    return collectCatalog(toolkit, nil, false, nil, "fences")
end
