-- Author:Morima79
-- Name:ModPlaceableToolkit
-- Namespace: local
-- Description:Manage and safely synchronize FS25 map placeables in GIANTS Editor
-- Icon:iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsIAAA7CARUoSoAAAAAZdEVYdFNvZnR3YXJlAFBhaW50Lk5FVCA1LjEuMTITAUd0AAAAuGVYSWZJSSoACAAAAAUAGgEFAAEAAABKAAAAGwEFAAEAAABSAAAAKAEDAAEAAAACAAAAMQECABEAAABaAAAAaYcEAAEAAABsAAAAAAAAAPJ2AQDoAwAA8nYBAOgDAABQYWludC5ORVQgNS4xLjEyAAADAACQBwAEAAAAMDIzMAGgAwABAAAAAQAAAAWgBAABAAAAlgAAAAAAAAACAAEAAgAEAAAAUjk4AAIABwAEAAAAMDEwMAAAAACDfy8cctDT3wAAAwFJREFUOE9tk29o1XUUxj/f7/3dP7t3927M7o1Jf5QmbCyhIosRtxsFJUYvxL2x0DfSKxkivRD1Iii+KZFQKtbYq6HQGCUZgToo1El3UYgYhhN1bWt3jqa7+3f/fn9PL7bZhB44cDic8/Cch3NgDSTZwq1bgZW8SVKfpF5JcYBiPh+QZNfOPIakwJr8o/mRkZmr27bp2vbtWhwdnZK04/96nyhIapb0w8ipU/o2EtEZqJyBynfxuO52d0vSgKSnniBZlSRpw/ydO3M/ZzLqg2o/uAHP04Dn6RtwfVC9snWrFsfGpiU9vTpr/xkaMitCuod37Yr/dflyORoKecYYq1oN1WpYY2w0FPLuXrhQ/m3PniTwBUApn7c2mU47SR+OnDz53mQuV4vX1YXlHMZaTCCwHNYi50hEIuGxwcHavZ6eTkkf1K1fXzOSYrM3btz7qaMjVSsWfYF1gFYNWoEBVpzzI01N9p1cbrR+06YWD+gdO3s2tVQsVsIQire0ENu4ES+RAP1HU52bY+H2bZbGx+38w4eV8f7+DW3Z7JcW+PX53bsXo5FIqAJ6+fRp3rx0iURbG8lMhmQ6TcPmzWQGB2k9dIgSqL6xMfTszp0F4Lo1xnxujLlvw2EMaGligsnz56k+esTVffsY2r+f2uIiUxcvUp2dxYAfiEQw1v5pjPnaSgo6X0HnL8sNRKNc7+oi3trKlgMHeP3oUYKJBDcPHsSLxRAY+T7y/RCANcZUY9avxfzK432DjY1c6erihb17eaazk2tHjhBOpcAY1vgrACtpx2iqpT384y9q/6rHeEGP8swMb5w4wf3eXv4+d46Ow4cpT0+DtVjAeh7GmGUC0Csf/xHk7cJL5Ztb3vfr/Ypr//QzV5qacsPHjrlcNuv8ctm9ePy4K+Xzrgh+6cEDfOcE4IExyaCgVIlEPUND5i2CXh2F4RyvZbMgUS0USKbThFMpXl1YCNQ1NxNety4EYCS9O76kT+arKj/XYCfr4XuBXb3vVcg5TGD554AgMGGM+f1fsxh/HcCMkIwAAAAASUVORK5CYII=
-- Hide: no
-- AlwaysLoaded: no
-- Version: 1.0.1

-- includes
source("editorUtils.lua")
source("ui/ProgressDialog.lua")
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/std.lua")
source(gamePath .. "dataS/scripts/shared/class.lua")
source(gamePath .. "dataS/scripts/misc/Logging.lua")
-- These GIANTS modules are not safe to source twice in the same GE Lua state.
-- Re-sourcing can replace their global table before the module fails, leaving
-- XMLFile.loadIfExists and related functions unavailable until GE restarts.
if XMLFile == nil then
    source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
end
if XMLManager == nil then
    source(gamePath .. "dataS/scripts/xml/XMLManager.lua")
end
if Files == nil then
    source(gamePath .. "dataS/scripts/Files.lua")
end
source(gamePath .. "dataS/scripts/io.lua")
source(gamePath .. "dataS/scripts/i3d/I3DManager.lua")
source(gamePath .. "dataS/scripts/CollisionFlag.lua")
source(gamePath .. "dataS/scripts/utils/Utils.lua")
local function getToolkitScriptDirectory()
    if debug == nil then
        return ""
    end

    local filename = nil
    if debug.info ~= nil then
        -- GIANTS Editor uses the Luau-style debug.info API.
        filename = debug.info(getToolkitScriptDirectory, "s")
    elseif debug.getinfo ~= nil then
        -- Fallback for standard Lua tooling outside the GIANTS Editor.
        local info = debug.getinfo(1, "S")
        filename = info ~= nil and info.source or nil
    end

    if filename == nil then
        return ""
    end

    filename = filename:gsub("^@", ""):gsub("\\", "/")
    return filename:match("^(.*)/[^/]*$") or ""
end

local toolkitScriptDirectory = getToolkitScriptDirectory()

local function sourceToolkitFile(filename)
    local candidates = {}
    if toolkitScriptDirectory ~= "" then
        table.insert(candidates, toolkitScriptDirectory .. "/" .. filename)
    end
    table.insert(candidates, "Lua/ModPlaceableToolkit/" .. filename)
    table.insert(candidates, filename)

    for _, candidate in ipairs(candidates) do
        if fileExists(candidate) then
            source(candidate)
            return true
        end
    end

    printError(string.format("[MPT] required file '%s' not found", filename))
    return false
end

if not sourceToolkitFile("MPTModules/M79Utils.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTDialog.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableMetadata.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableDetail.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceablesCache.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPreviewManager.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTDebugRenderer.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPathResolver.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFencePreview.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTRiceFieldPreview.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTUI.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTValidation.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTXmlTransaction.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceSegmentEditor.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceGateCatalog.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceCatalog.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceGateEditor.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableCreator.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTSavegameImporter.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableDeleter.lua") then
    return
end

ModPlaceableToolkit = {}
ModPlaceableToolkit.WINDOW_WIDTH = 600
ModPlaceableToolkit.WINDOW_HEIGHT = -1
ModPlaceableToolkit.DEFAULT_WINDOW_X = -1
ModPlaceableToolkit.DEFAULT_WINDOW_Y = -1
ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH = 1166
ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT = 1059
ModPlaceableToolkit.MAP_SETTINGS_VERSION = 5
ModPlaceableToolkit.MAP_SETTING_NAMES = {
    "modExtractFolder",
    "placeablesConfigFilename",
    "backupFolder",
    "lastPlaceableConfig",
    "lastSavegamePlaceablesConfig",
    "lastModPlaceableConfig",
    "lastPreplacedPlaceableConfig",
    "modDescFilename",
    "autoJump",
    "autoJumpFencePoints",
    "toolbarTab",
    "detailView",
    "dialogOffsetX",
    "dialogOffsetY",
    "windowX",
    "windowY",
    "windowWidth",
    "windowHeight"
}
ModPlaceableToolkit.MAP_SETTING_TYPES = {
    autoJump = "bool",
    autoJumpFencePoints = "bool",
    dialogOffsetX = "int",
    dialogOffsetY = "int",
    windowX = "int",
    windowY = "int",
    windowWidth = "int",
    windowHeight = "int"
}

ModPlaceableToolkit.SETTINGS_PATH = getAppDataPath() .. "modPlaceableToolkit.xml"
ModPlaceableToolkit.TEMP_ROOT_NAME = MPTPreviewManager.TEMP_ROOT_NAME
ModPlaceableToolkit.PREVIEW_PREFIX = MPTPreviewManager.PREVIEW_PREFIX

local function initializeToolkitState(self, isHeadless)
    self.window = nil
    self.isHeadless = isHeadless == true
    self.gamePath = gamePath
    self.settings = {
        modExtractFolder = getAppDataPath() .. "GE_ModCache/",
        placeablesConfigFilename = "",
        backupFolder = "",
        lastPlaceableConfig = "",
        lastSavegamePlaceablesConfig = "",
        lastModPlaceableConfig = "",
        lastPreplacedPlaceableConfig = "",
        modDescFilename = "",
        autoJump = false,
        autoJumpFencePoints = true,
        toolbarTab = "placeables",
        detailView = "automatic",
        dialogOffsetX = nil,
        dialogOffsetY = nil,
        windowX = ModPlaceableToolkit.DEFAULT_WINDOW_X,
        windowY = ModPlaceableToolkit.DEFAULT_WINDOW_Y,
        windowWidth = ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH,
        windowHeight = ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT
    }
    self.mapSettingsProfiles = {}
    self.placeablesCache = {}
    self.detailDrafts = {}
    self.placeablesByUniqueId = {}
    self.placeablesByRuntimeKey = {}
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    self.modNames = {}
    self.validationIssues = {}
    self.pendingScenegraphSelection = nil
    self.autoFenceTransformNode = nil
    self.autoFenceTransformSnapshot = nil
    self.autoFenceTransformStableFrames = 0
    self.autoFenceTransformUpdating = false
end

local function getDefaultMapSetting(settingName)
    if settingName == "modExtractFolder" then return getAppDataPath() .. "GE_ModCache/" end
    if settingName == "autoJump" then return false end
    if settingName == "autoJumpFencePoints" then return true end
    if settingName == "toolbarTab" then return "placeables" end
    if settingName == "detailView" then return "automatic" end
    if settingName == "windowX" then return ModPlaceableToolkit.DEFAULT_WINDOW_X end
    if settingName == "windowY" then return ModPlaceableToolkit.DEFAULT_WINDOW_Y end
    if settingName == "windowWidth" then return ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH end
    if settingName == "windowHeight" then return ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT end
    if settingName == "dialogOffsetX" or settingName == "dialogOffsetY" then return nil end
    return ""
end

local function getMapSettingXmlPath(key, settingName)
    local compactPaths = {
        dialogOffsetX = ".dialog#offsetX",
        dialogOffsetY = ".dialog#offsetY",
        windowX = ".window#x",
        windowY = ".window#y",
        windowWidth = ".window#width",
        windowHeight = ".window#height"
    }
    return key .. (compactPaths[settingName] or ("." .. settingName))
end

local function readMapSetting(xmlFile, key, settingName)
    local valueType = ModPlaceableToolkit.MAP_SETTING_TYPES[settingName]
    local defaultValue = getDefaultMapSetting(settingName)
    local settingPath = getMapSettingXmlPath(key, settingName)
    if valueType == "bool" then
        return xmlFile:getBool(settingPath, defaultValue)
    elseif valueType == "int" then
        return xmlFile:getInt(settingPath, defaultValue)
    end
    return xmlFile:getString(settingPath, defaultValue)
end

local function readMapSettingsProfiles(xmlFile)
    local profiles = {}
    for _, key in xmlFile:iterator("settings.maps.map") do
        local profile = {
            mapId = xmlFile:getString(key .. "#id", ""),
            sceneFilename = xmlFile:getString(key .. "#sceneFilename", "")
        }
        for _, settingName in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            profile[settingName] = readMapSetting(xmlFile, key, settingName)
        end
        table.insert(profiles, profile)
    end
    return profiles
end

local function writeMapSetting(xmlFile, key, settingName, value)
    local valueType = ModPlaceableToolkit.MAP_SETTING_TYPES[settingName]
    local settingPath = getMapSettingXmlPath(key, settingName)
    if valueType == "bool" then
        xmlFile:setBool(settingPath, value == true)
    elseif valueType == "int" then
        if value ~= nil then
            xmlFile:setInt(settingPath, value)
        end
    else
        xmlFile:setString(settingPath, value or "")
    end
end

function ModPlaceableToolkit:getSettingsSceneFilename()
    if not string.isNilOrWhitespace(self.settingsSceneFilenameOverride) then
        return self.settingsSceneFilenameOverride
    end
    return getSceneFilename()
end

function ModPlaceableToolkit.getMapSettingsSceneKey(sceneFilename)
    if string.isNilOrWhitespace(sceneFilename) then
        return nil
    end
    return string.lower(M79Utils.normalizeSlashes(sceneFilename))
end

function ModPlaceableToolkit:getCurrentMapSettingsIdentity()
    local sceneFilename = self:getSettingsSceneFilename()
    local sceneKey = ModPlaceableToolkit.getMapSettingsSceneKey(sceneFilename)
    if self.settingsMapIdOverride ~= nil then
        return self.settingsMapIdOverride, sceneFilename, sceneKey
    end

    local definition = self:resolveCurrentMapDefinition()
    local mapId = definition ~= nil and definition.candidate ~= nil and definition.candidate.id or nil
    return mapId, sceneFilename, sceneKey
end

function ModPlaceableToolkit:getCurrentMapDisplayName()
    local mapId, sceneFilename = self:getCurrentMapSettingsIdentity()
    if not string.isNilOrWhitespace(mapId) then
        return mapId
    end
    local normalizedSceneFilename = M79Utils.normalizeSlashes(sceneFilename or "")
    local sceneName = normalizedSceneFilename:match("([^/]+)%.i3d$") or normalizedSceneFilename:match("([^/]+)$")
    return not string.isNilOrWhitespace(sceneName) and sceneName or "Unknown Map"
end

function ModPlaceableToolkit:findMapSettingsProfile(mapId, sceneKey)
    if sceneKey ~= nil then
        for _, profile in ipairs(self.mapSettingsProfiles or {}) do
            if ModPlaceableToolkit.getMapSettingsSceneKey(profile.sceneFilename) == sceneKey then
                return profile
            end
        end
    end
    local normalizedMapId = not string.isNilOrWhitespace(mapId) and string.lower(mapId) or nil
    if normalizedMapId ~= nil then
        local unavailableMatches = {}
        for _, profile in ipairs(self.mapSettingsProfiles or {}) do
            if not string.isNilOrWhitespace(profile.mapId) and string.lower(profile.mapId) == normalizedMapId then
                if string.isNilOrWhitespace(profile.sceneFilename) or not fileExists(profile.sceneFilename) then
                    table.insert(unavailableMatches, profile)
                end
            end
        end
        if #unavailableMatches == 1 then
            return unavailableMatches[1]
        end
    end
    return nil
end

function ModPlaceableToolkit:updateCurrentMapSettingsProfile()
    local mapId, sceneFilename, sceneKey = self:getCurrentMapSettingsIdentity()
    if string.isNilOrWhitespace(mapId) and sceneKey == nil then
        return false
    end

    self.mapSettingsProfiles = self.mapSettingsProfiles or {}
    local profile = self:findMapSettingsProfile(mapId, sceneKey)
    if profile == nil then
        profile = {}
        table.insert(self.mapSettingsProfiles, profile)
    end
    profile.mapId = mapId or ""
    profile.sceneFilename = not string.isNilOrWhitespace(sceneFilename) and M79Utils.normalizeSlashes(sceneFilename) or ""
    for _, settingName in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
        profile[settingName] = self.settings[settingName]
    end
    return true
end

-- GE closes the toolkit window before another user script starts. Keep only
-- the class globally accessible so Test.lua can create a windowless context.
_G["g_modPlaceableToolkitClass"] = ModPlaceableToolkit

local function getPreviewLoadSessionKey(toolkit)
    local sceneFilename = toolkit:getSettingsSceneFilename()
    local configFilename = toolkit.settings ~= nil and toolkit.settings.placeablesConfigFilename or ""
    return string.lower(M79Utils.normalizeSlashes(tostring(sceneFilename or "")))
        .. "\n" .. string.lower(M79Utils.normalizeSlashes(tostring(configFilename or "")))
end

local function hasCompletePreviewNodeSet(toolkit)
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        local status = entry.status or {}
        local previewUnavailable = status.missingUniqueId or status.duplicateUniqueId
            or status.missingMod or status.missingXml
        if not status.previewLoaded and not previewUnavailable then
            return false
        end
        if status.previewLoaded and entry.hasHusbandryFence then
            local runtimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, true)
            local node = toolkit.previewNodesByRuntimeKey[runtimeKey]
            if node == nil or node == 0 or not entityExists(node) then
                return false
            end
        end
    end
    return true
end

local function finishPreviewLoad(toolkit, summary, refresh)
    if toolkit.ui ~= nil and not toolkit.ui:refreshAllEntries(true, true) then
        toolkit.ui:refreshWidgets(nil, true)
    end
    toolkit:printUIIssues()
    if refresh then refreshViewport(true) end
    local husbandry = summary.husbandryFences
    toolkit:setUIStatusSilent(string.format(
        "Previews loaded: %d placeables, %d husbandry fences, %d failed",
        summary.loaded,
        husbandry.loaded,
        summary.failed + husbandry.failed
    ))
end

function ModPlaceableToolkit.new()
    local self = setmetatable({}, { __index = ModPlaceableToolkit })

    initializeToolkitState(self, false)

    if g_currentPlaceableToolkitDialog ~= nil then
        g_currentPlaceableToolkitDialog:close()
    end

    self:loadSettings()
    self:configureDialogPosition()
    self:autoDetectPlaceablesConfigFilename()
    self:loadPlaceablesCache({syncScenegraphMetadata = true})

    self:generateUI()

    g_currentPlaceableToolkitDialog = self

    self.selectionSyncDrawListener = addDrawListener("mptScenegraphSelectionSync", self, self.updateSelectionFromScenegraph)
    self:updateSelectionFromScenegraph()

    local previewLoadSessionKey = getPreviewLoadSessionKey(self)
    local existingPreviewSession = _G["g_modPlaceableToolkitPreviewLoadSession"] == previewLoadSessionKey
        and hasCompletePreviewNodeSet(self)
    local backgroundStarted, backgroundError = false, nil
    if existingPreviewSession then
        print("[MPT] Reusing the complete preview set already present in the Scenegraph")
        self:setUIStatusSilent("Existing previews reused")
    else
        backgroundStarted, backgroundError = self:startPlaceablePreviewLoad({
            skipInitialIndexRefresh = true,
            title = "Loading Placeable Previews",
            onComplete = function()
                _G["g_modPlaceableToolkitPreviewLoadSession"] = previewLoadSessionKey
            end
        })
    end
    if not existingPreviewSession and not backgroundStarted then
        printWarning("[MPT] Background loading is unavailable; loading previews synchronously: " .. tostring(backgroundError))
        local summary = self:loadAllPlaceablePreviews({skipInitialIndexRefresh = true})
        _G["g_modPlaceableToolkitPreviewLoadSession"] = previewLoadSessionKey
        finishPreviewLoad(self, summary, false)
    end

    return self
end

function ModPlaceableToolkit.newHeadless()
    local self = setmetatable({}, { __index = ModPlaceableToolkit })

    initializeToolkitState(self, true)

    self:loadSettings()
    -- Headless contexts must not replace the global dialog callbacks of the
    -- active Toolkit window. Otherwise a later dialog movement can persist
    -- temporary test settings after the test settings path was restored.
    self:autoDetectPlaceablesConfigFilename()
    self:loadPlaceablesCache()

    return self
end

function ModPlaceableToolkit:configureDialogPosition()
    MPTDialog.configurePosition(
        self.settings.dialogOffsetX,
        self.settings.dialogOffsetY,
        function()
            if self.window ~= nil then
                local windowX, windowY = self.window:getPosition()
                local windowWidth, windowHeight = self.window:getSize()
                if windowX ~= nil and windowY ~= nil then
                    return windowX, windowY, windowWidth, windowHeight
                end
            end
            return self.settings.windowX, self.settings.windowY, self.settings.windowWidth, self.settings.windowHeight
        end,
        function(offsetX, offsetY)
            self.settings.dialogOffsetX = offsetX
            self.settings.dialogOffsetY = offsetY
            if self.window ~= nil then
                local windowX, windowY = self.window:getPosition()
                local windowWidth, windowHeight = self.window:getSize()
                if windowX ~= nil then self.settings.windowX = windowX end
                if windowY ~= nil then self.settings.windowY = windowY end
                if windowWidth ~= nil and windowWidth > 0 then self.settings.windowWidth = windowWidth end
                if windowHeight ~= nil and windowHeight > 0 then self.settings.windowHeight = windowHeight end
            end
            self:saveSettings()
        end
    )
end

function ModPlaceableToolkit:loadSettings()
    local xmlFile = XMLFile.loadIfExists("placeableToolkitSettings", ModPlaceableToolkit.SETTINGS_PATH)
    if xmlFile == nil then
        return
    end

    self.mapSettingsProfiles = readMapSettingsProfiles(xmlFile)

    local mapId, _, sceneKey = self:getCurrentMapSettingsIdentity()
    local currentProfile = self:findMapSettingsProfile(mapId, sceneKey)
    if currentProfile ~= nil then
        for _, settingName in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            self.settings[settingName] = currentProfile[settingName]
        end
        self.settings.lastPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastPlaceableConfig)
        self.settings.lastSavegamePlaceablesConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastSavegamePlaceablesConfig)
        self.settings.lastModPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastModPlaceableConfig)
        self.settings.lastPreplacedPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastPreplacedPlaceableConfig)
    end

    xmlFile:delete()
end

function ModPlaceableToolkit:findMapModDescFilename()
    local sceneFilename = self:getSettingsSceneFilename()
    if string.isNilOrWhitespace(sceneFilename) then
        return nil
    end

    local path = M79Utils.dirname(sceneFilename)
    local depth = 0
    local maxDepth = 8

    while not string.isNilOrWhitespace(path) and depth <= maxDepth do
        local modDescFilename = M79Utils.ensureTrailingSlash(path) .. "modDesc.xml"
        if fileExists(modDescFilename) then
            return modDescFilename
        end

        local parent = M79Utils.dirname(path)
        if string.isNilOrWhitespace(parent) or parent == path then
            break
        end

        path = parent
        depth = depth + 1
    end

    return nil
end

function ModPlaceableToolkit:resolveCurrentMapDefinition()
    local sceneFilename = self:getSettingsSceneFilename()
    local sceneKey = ModPlaceableToolkit.getMapSettingsSceneKey(sceneFilename)
    if self.currentMapDefinition ~= nil and self.currentMapDefinition.sceneKey == sceneKey then
        return self.currentMapDefinition
    end

    local modDescFilename = self:findMapModDescFilename()
    if string.isNilOrWhitespace(modDescFilename) then
        return nil
    end

    local xmlFile = XMLFile.load("mptModDesc", modDescFilename)
    if xmlFile == nil or not xmlFile:hasProperty("modDesc.maps") then
        if xmlFile ~= nil then
            xmlFile:delete()
        end
        return nil
    end

    local modDirectory = Utils.getDirectory(modDescFilename)
    local normalizedSceneFilename = string.lower(M79Utils.normalizeSlashes(sceneFilename))
    local candidates = {}
    local matchingCandidate = nil

    for _, key in xmlFile:iterator("modDesc.maps.map") do
        local relativePlaceablesFilename = xmlFile:getString(key .. "#defaultPlaceablesXMLFilename")
        if not string.isNilOrWhitespace(relativePlaceablesFilename) then
            local relativeConfigFilename = xmlFile:getString(key .. "#configFilename")
            local candidate = {
                id = xmlFile:getString(key .. "#id"),
                filename = Utils.getFilename(relativePlaceablesFilename, modDirectory),
                configFilename = not string.isNilOrWhitespace(relativeConfigFilename) and Utils.getFilename(relativeConfigFilename, modDirectory) or nil
            }
            table.insert(candidates, candidate)

            if not string.isNilOrWhitespace(candidate.configFilename) then
                local mapXmlFile = XMLFile.load("mptMapConfig", candidate.configFilename)
                if mapXmlFile ~= nil then
                    local relativeMapI3DFilename = mapXmlFile:getString("map.filename")
                    local mapI3DFilename = not string.isNilOrWhitespace(relativeMapI3DFilename) and Utils.getFilename(relativeMapI3DFilename, modDirectory) or nil
                    mapXmlFile:delete()

                    if not string.isNilOrWhitespace(mapI3DFilename) and string.lower(M79Utils.normalizeSlashes(mapI3DFilename)) == normalizedSceneFilename then
                        matchingCandidate = candidate
                    end
                end
            end
        end
    end

    xmlFile:delete()

    local selectedCandidate = matchingCandidate
    if selectedCandidate == nil and #candidates == 1 then
        selectedCandidate = candidates[1]
    end
    self.currentMapDefinition = {
        sceneKey = sceneKey,
        sceneFilename = sceneFilename,
        modDescFilename = modDescFilename,
        candidate = selectedCandidate
    }
    return self.currentMapDefinition
end

function ModPlaceableToolkit:autoDetectPlaceablesConfigFilename()
    local definition = self:resolveCurrentMapDefinition()
    if definition == nil then
        return false
    end
    local selectedCandidate = definition.candidate
    if selectedCandidate == nil then
        printWarning(string.format("[MPT] Could not uniquely match scene '%s' to a map in '%s'", tostring(definition.sceneFilename), tostring(definition.modDescFilename)))
        return false
    end

    self.settings.modDescFilename = definition.modDescFilename
    if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) or not fileExists(self.settings.placeablesConfigFilename) then
        self.settings.placeablesConfigFilename = selectedCandidate.filename
    end
    self:saveSettings()

    print(string.format("[MPT] configured placeables.xml for map '%s': %s", tostring(selectedCandidate.id), tostring(self.settings.placeablesConfigFilename)))
    return true
end

function ModPlaceableToolkit:saveSettings()
    local existingXml = XMLFile.loadIfExists("placeableToolkitSettingsMerge", ModPlaceableToolkit.SETTINGS_PATH)
    if existingXml ~= nil then
        -- Separate GE instances keep their own in-memory map profile. Reload
        -- the shared file immediately before writing so saving one map does
        -- not discard a profile that another instance wrote meanwhile.
        self.mapSettingsProfiles = readMapSettingsProfiles(existingXml)
        existingXml:delete()
    end
    self:updateCurrentMapSettingsProfile()

    local xmlFile = XMLFile.create("placeableToolkitSettings", ModPlaceableToolkit.SETTINGS_PATH, "settings")
    if xmlFile == nil then
        return
    end

    xmlFile:setInt("settings.maps#version", ModPlaceableToolkit.MAP_SETTINGS_VERSION)
    table.sort(self.mapSettingsProfiles, function(left, right)
        local leftKey = string.lower(tostring(left.mapId or "") .. "\n" .. tostring(left.sceneFilename or ""))
        local rightKey = string.lower(tostring(right.mapId or "") .. "\n" .. tostring(right.sceneFilename or ""))
        return leftKey < rightKey
    end)
    for index, profile in ipairs(self.mapSettingsProfiles) do
        local key = string.format("settings.maps.map(%d)", index - 1)
        xmlFile:setString(key .. "#id", profile.mapId or "")
        xmlFile:setString(key .. "#sceneFilename", profile.sceneFilename or "")
        for _, settingName in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            writeMapSetting(xmlFile, key, settingName, profile[settingName])
        end
    end

    xmlFile:save()
    xmlFile:delete()
end

function ModPlaceableToolkit:generateUI(treeState)
    self.ui = MPTUI.new(self)
    if treeState then self.ui.sourceFilter = treeState.sourceFilter end
    self.ui:buildWindow()
    if treeState then self.ui:restoreTreeState(treeState) end
end

function ModPlaceableToolkit:close()
    self.window:close()
end

function ModPlaceableToolkit:onClose()
    if self.ui and self.ui.detailWindow then self.ui.detailWindow:close() end
    if not self.detailClosing and (next(self.detailDrafts or {}) or self.detailPending) then
        self:saveWindowGeometry()
        self.detailClosing = true
        local treeState = self.ui and self.ui:captureTreeState()
        self.ui = nil
        MPTPlaceableDetail.guard(self, "closing", nil, function() self:onClose() end, function()
            self.detailClosing = nil
            self:generateUI(treeState)
            self.lastScenegraphSelectionCount = nil
            self:updateSelectionFromScenegraph()
        end)
        return
    end
    if self.previewLoadTask ~= nil then
        MPTDialog.cancelProgressTask(self.previewLoadTask)
        self.previewLoadTask = nil
    end
    if self.catalogLoadTask ~= nil then
        MPTDialog.cancelProgressTask(self.catalogLoadTask)
        self.catalogLoadTask = nil
    end
    if not self.skipWindowGeometrySave and not self.detailClosing then
        self:saveWindowGeometry()
    end
    local previewChanges = self:collectUnsavedPreviewChanges()
    local closeTemporaryFenceSections = function()
        local closedCount = self:closeTemporaryOpenedFenceSections()
        if closedCount > 0 then
            print(string.format("[MPT] Closed %d temporary opened fence section(s) while closing the toolkit", closedCount))
        end
    end
    local promptPreviewSave = function()
        local saveableCount = #previewChanges.transforms + #previewChanges.metadata + previewChanges.fencePointChangeCount
        if saveableCount > 0 then
            local prompt = string.format(
                "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) to placeables.xml?",
                #previewChanges.transforms,
                #previewChanges.metadata,
                previewChanges.fencePointChangeCount
            )
            MPTDialog.showYesNo("Save changes before closing?", prompt, function(saveChanges)
                if not saveChanges then
                    printWarning("[MPT] Toolkit closed with unsaved preview changes; preview nodes remain in the Scenegraph")
                    closeTemporaryFenceSections()
                    return
                end
                local saved, saveResult = self:saveUnsavedPreviewChanges(previewChanges, {suppressUIRefresh = true})
                if not saved then
                    printError("[MPT] Close save failed: " .. tostring(saveResult))
                    return
                end
                print(string.format(
                    "[MPT] Close save completed: %d placeable transform(s), %d metadata set(s), %d fence point(s)",
                    saveResult.transforms or 0,
                    saveResult.metadata or 0,
                    saveResult.fencePoints or 0
                ))
                closeTemporaryFenceSections()
            end)
        else
            closeTemporaryFenceSections()
        end
    end

    promptPreviewSave()
    if self.selectionSyncDrawListener ~= nil then
        removeDrawListener(self.selectionSyncDrawListener)
        self.selectionSyncDrawListener = nil
    end

    MPTDebugRenderer.disable(self)
    MPTFencePreview.removeDrawListener(self)
    MPTRiceFieldPreview.removeDrawListener(self)

    g_currentPlaceableToolkitDialog = nil
end

function ModPlaceableToolkit:resetWindowGeometry()
    self.settings.windowWidth = ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH
    self.settings.windowHeight = ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT
    self.skipWindowGeometrySave = true
    self:saveSettings()

    self:setUIStatusSilent("Window size reset; reopen the toolkit to apply the default size")
    print("[MPT] window size reset; reopen the toolkit to apply the default size")
    self:close()
end

function ModPlaceableToolkit:saveWindowGeometry()
    if self.window == nil then return end
    local windowX, windowY = self.window:getPosition()
    local windowWidth, windowHeight = self.window:getSize()
    if windowX ~= nil then self.settings.windowX = windowX end
    if windowY ~= nil then self.settings.windowY = windowY end
    if windowWidth ~= nil and windowWidth > 0 then self.settings.windowWidth = windowWidth end
    if windowHeight ~= nil and windowHeight > 0 then self.settings.windowHeight = windowHeight end
    self:saveSettings()
    print(string.format("[MPT] saved window geometry %d x %d at %d, %d", self.settings.windowWidth, self.settings.windowHeight, self.settings.windowX, self.settings.windowY))
end

function ModPlaceableToolkit:setModExtractFolder(folder)
    self.fenceGateCatalogCache = nil
    self.fenceCatalogCache = nil
    if string.isNilOrWhitespace(folder) then
        return
    end

    self.settings.modExtractFolder = M79Utils.ensureTrailingSlash(folder)

    if self.modExtractFolderText ~= nil then
        self.modExtractFolderText:setValue(self.settings.modExtractFolder)
        self:saveSettings()
    end

    self:loadPlaceablesCache()
    local exampleModName = self.modNames ~= nil and self.modNames[1] or nil
    if string.isNilOrWhitespace(exampleModName) then
        exampleModName = "<ModName>"
    end
    local expectedModFolder = self.settings.modExtractFolder .. exampleModName .. "/"
    local message = string.format("Mod folder example: %s", expectedModFolder)
    self:setUIStatusSilent(message)
    print("[MPT] " .. message)
end

function ModPlaceableToolkit:getBackupFolder()
    if not string.isNilOrWhitespace(self.settings.backupFolder) then
        return self.settings.backupFolder
    end
    return M79Utils.dirname(self.settings.placeablesConfigFilename)
end

function ModPlaceableToolkit:setBackupFolder(folder)
    if string.isNilOrWhitespace(folder) then
        return
    end

    self.settings.backupFolder = folder
    if self.backupFolderText ~= nil then
        self.backupFolderText:setValue(folder)
    end
    self:saveSettings()
end

function ModPlaceableToolkit:createPlaceablesXmlBackup(filename)
    local backupFilename, backupError, cleanup = MPTValidation.createXmlBackup(filename, {
        backupFolder = self:getBackupFolder(),
        maxBackups = 10
    })
    if backupFilename ~= nil and cleanup ~= nil then
        if cleanup.deleted > 0 then
            print(string.format("[MPT] removed %d old XML backup(s)", cleanup.deleted))
        end
        if cleanup.cleanupError ~= nil then
            printWarning("[MPT] backup cleanup incomplete: " .. tostring(cleanup.cleanupError))
        end
    end
    return backupFilename, backupError
end

function ModPlaceableToolkit:setPlaceableConfigFile(filepath)
    if MPTPlaceableDetail.guard(self, "changing XML", nil, function()
        self:setPlaceableConfigFile(filepath)
    end) then return false end
    MPTDebugRenderer.disable(self)
    self.settings.placeablesConfigFilename = filepath

    if self.placeablesConfigFilenameText ~= nil then
        self.placeablesConfigFilenameText:setValue(filepath)
        if string.isNilOrWhitespace(self.settings.backupFolder) and self.backupFolderText ~= nil then
            self.backupFolderText:setValue(self:getBackupFolder())
        end
        self:saveSettings()
    end

    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:loadPlaceablesCache(options)
    options = options or {}
    self.fenceGateCatalogCache = nil
    self.fenceCatalogCache = nil
    local result, ok = MPTPlaceablesCache.load(self.settings.placeablesConfigFilename, {
        modExtractFolder = self.settings.modExtractFolder
    })

    self.placeablesCache = result.placeablesCache
    self.placeablesByUniqueId = result.placeablesByUniqueId
    self.placeablesByRuntimeKey = result.placeablesByRuntimeKey
    self.modNames = result.modNames
    self.validationIssues = result.validationIssues
    local modTitleCache = {}
    for _, entry in ipairs(self.placeablesCache) do
        if entry.sourceType == "mod"
            and string.isNilOrWhitespace(entry.displayName)
            and string.isNilOrWhitespace(entry.nameL10nKey)
            and not string.isNilOrWhitespace(entry.modName) then
            local cachedTitle = modTitleCache[entry.modName]
            if cachedTitle == nil then
                local resolvedXml = MPTPathResolver.resolveFile(entry.filename, {
                    sourceType = entry.sourceType,
                    modName = entry.modName,
                    modExtractFolder = self.settings.modExtractFolder
                })
                if resolvedXml ~= nil then
                    cachedTitle = MPTPathResolver.resolveModDescTitleFromSource(resolvedXml)
                end
                modTitleCache[entry.modName] = cachedTitle or false
            end
            entry.fallbackDisplayName = cachedTitle ~= false and cachedTitle or nil
        end
    end
    if not options.suppressPreviewIndexRefresh then
        self:refreshPreviewNodeIndex({syncOptionalMetadata = options.syncScenegraphMetadata == true})
    end

    if self.ui ~= nil and not options.suppressUIRefresh then
        self.ui:refreshWidgets()
    end

    return ok
end

function ModPlaceableToolkit:setUIStatus(message)
    self:setUIStatusSilent(message)
    print("[MPT] " .. tostring(message))
end

function ModPlaceableToolkit:setUIStatusSilent(message)
    if self.detailMapChanged then message = tostring(message) .. " | Save map in GE" end
    self.lastUIStatus = message
    if self.ui ~= nil and self.ui.statusLabel ~= nil then
        self.ui.statusLabel:setText(message)
    end
end

function ModPlaceableToolkit:setUIError(message)
    local errorMessage = tostring(message)
    self:setUIStatusSilent(errorMessage)
    local errorPrinter = self.uiErrorPrinter or printError
    errorPrinter("[MPT] " .. errorMessage)
end

function ModPlaceableToolkit:addModPlaceableFromUI()
    return MPTPlaceableCreator.addModPlaceableFromUI(self)
end

local function selectFenceControlPoint(toolkit, entry, point)
    local pointNode = point ~= nil and point.node or nil
    if entry == nil or pointNode == nil or pointNode == 0 or not entityExists(pointNode) then
        return false
    end
    if toolkit.ui ~= nil then
        toolkit.ui:selectFromScenegraph(
            entry.runtimeKey,
            point.runtimeKey or entry.runtimeKey,
            point.index
        )
    end
    toolkit:selectScenegraphNodeFromUI(pointNode, true)
    return true
end

function ModPlaceableToolkit:loadCatalogWithProgress(title, text, collector, onComplete)
    local task, taskError = MPTDialog.runProgressTask({
        title = title,
        total = 1,
        text = text,
        delayUpdates = 2,
        step = function()
            return {
                completed = 1,
                done = true,
                text = "Catalog loaded",
                result = collector()
            }
        end,
        onComplete = function(items)
            self.catalogLoadTask = nil
            onComplete(items or {})
        end,
        onError = function(message)
            self.catalogLoadTask = nil
            self:setUIError(tostring(title) .. " failed: " .. tostring(message))
        end
    })
    if task == nil then
        self:setUIError(tostring(title) .. " failed: " .. tostring(taskError))
        return false
    end
    self.catalogLoadTask = task
    return true
end

function ModPlaceableToolkit:addFenceFromCatalogFromUI()
    return self:loadCatalogWithProgress(
        "Loading Fence Catalog",
        "Scanning Basegame, map and extracted-mod fences...",
        function() return MPTFenceCatalog.collect(self) end,
        function(fences)
            if #fences == 0 then
                self:setUIError("No Basegame, map or extracted-mod fences were found; verify the map sources or configure the Extracted Mods Folder")
                return
            end
            MPTDialog.showChoice(
                "Insert New Fence",
                "Select a fence. The list includes Basegame, map and extracted-mod fences.",
                fences,
                function(fence)
                    if fence == nil then
                        self:setUIStatus("Fence insertion cancelled")
                        return
                    end
                    local inserted, result = MPTPlaceableCreator.addFenceFromCatalog(self, fence)
                    if not inserted then
                        self:setUIError("Fence insertion failed: " .. tostring(result))
                        return
                    end
                    local endPoint = result.entry ~= nil and MPTFencePreview.findControlPointBySegmentSides(
                        result.entry.fenceControlPoints,
                        1,
                        nil
                    ) or nil
                    selectFenceControlPoint(self, result.entry, endPoint)
                    local dependencySummary = result.dependencySummary or {}
                    self:setUIStatus(string.format(
                        "Inserted fence %s from %s with initial %.3f m panel; backup: %s; dependencies added: %d",
                        tostring(fence.fenceName),
                        tostring(fence.origin),
                        result.initialFenceLength,
                        tostring(result.backupFilename),
                        dependencySummary.added or 0
                    ))
                    print(string.format(
                        "[MPT] inserted fence '%s' from %s as '%s'; backup: %s",
                        tostring(fence.fenceName),
                        tostring(fence.origin),
                        tostring(result.uniqueId),
                        tostring(result.backupFilename)
                    ))
                end,
                "Insert",
                "Cancel"
            )
        end
    )
end

function ModPlaceableToolkit:addReferencedPlaceableFromUI()
    return MPTPlaceableCreator.promptAddPreplacedPlaceable(self, true)
end

function ModPlaceableToolkit:addImportedPlaceableFromUI()
    return MPTPlaceableCreator.promptAddPreplacedPlaceable(self, false)
end

function ModPlaceableToolkit:convertSelectedPlaceableFromUI()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry and MPTPlaceableDetail.guard(self, "conversion", entry, function()
        self:convertSelectedPlaceableFromUI()
    end) then return end
    return MPTPlaceableCreator.promptConvertSelectedPlaceable(self)
end

function ModPlaceableToolkit:printUIIssues()
    for _, issue in ipairs(self.validationIssues or {}) do
        local message = string.format("[%s] %s%s", tostring(issue.code), tostring(issue.message), issue.uniqueId ~= nil and (" | uniqueId=" .. tostring(issue.uniqueId)) or "")
        if issue.severity == "error" then printError("[MPT] " .. message) else printWarning("[MPT] " .. message) end
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.status ~= nil and not entry.status.previewLoaded and not entry.status.missingUniqueId and not entry.status.duplicateUniqueId and not entry.status.missingMod and not entry.status.missingXml then
            printWarning(string.format("[MPT] [MISSING_PREVIEW] %s | uniqueId=%s", tostring(entry.filename), tostring(entry.uniqueId)))
        end
    end
end

function ModPlaceableToolkit:runReadOnlyValidation()
    local cacheLoaded = self:loadPlaceablesCache()
    local result = MPTValidation.scan(self)
    local husbandryFenceAnchorRepairs, husbandryFenceAnchorIssues = {}, {}
    if cacheLoaded then
        husbandryFenceAnchorRepairs, husbandryFenceAnchorIssues = self:scanHusbandryFenceAnchors()
    end
    result.husbandryFenceAnchorRepairs = husbandryFenceAnchorRepairs
    for _, issue in ipairs(husbandryFenceAnchorIssues) do
        table.insert(result.issues, issue)
        result.errors = result.errors + 1
    end
    local function reportAnchorMismatch(entry, side, current, expected)
        table.insert(result.issues, {
            severity = "warning",
            code = "HUSBANDRY_FENCE_" .. string.upper(side) .. "_MISMATCH",
            message = string.format(
                "Husbandry fence %s differs from the configured building anchor: XML='%s', building='%s'",
                side, tostring(current), tostring(expected)
            ),
            uniqueId = entry.uniqueId,
            runtimeKey = entry.runtimeKey,
            entry = entry
        })
        result.warnings = result.warnings + 1
    end
    for _, repair in ipairs(husbandryFenceAnchorRepairs) do
        if repair.startMismatch then reportAnchorMismatch(repair.entry, "start", repair.currentStart, repair.expectedStart) end
        if repair.endMismatch then reportAnchorMismatch(repair.entry, "end", repair.currentEnd, repair.expectedEnd) end
    end
    self.validationResult = result
    for _, issue in ipairs(result.issues) do
        local message = string.format("[%s] %s%s", issue.code, issue.message, issue.runtimeKey ~= nil and (" | " .. issue.runtimeKey) or "")
        if issue.severity == "error" then printError("[MPT] " .. message) else printWarning("[MPT] " .. message) end
    end
    local summary = string.format("Validation finished: %d errors, %d warnings", result.errors, result.warnings)
    self:setUIStatus(summary)
    if not cacheLoaded then
        return result
    elseif self:getMissingUniqueIdCount() > 0 then
        self:promptAddMissingUniqueIds(summary .. "\n\n")
    elseif result.preplacedSynchronization ~= nil and not result.preplacedSynchronization.isSynchronized then
        self:promptRepairPreplacedSynchronization(result.preplacedSynchronization)
    elseif #husbandryFenceAnchorRepairs > 0 then
        self:promptRepairHusbandryFenceAnchors(husbandryFenceAnchorRepairs)
    end
    return result
end

local function hasPreviewChanges(changes)
    return (changes.transforms ~= nil and #changes.transforms > 0)
        or (changes.metadata ~= nil and #changes.metadata > 0)
        or (changes.fencePointChangeCount or 0) > 0
end

local function needsPreviewSave(changes)
    return hasPreviewChanges(changes)
        or (changes.fenceTransformErrors ~= nil and #changes.fenceTransformErrors > 0)
end

function ModPlaceableToolkit:validateDataFromUI()
    local changes = self:collectUnsavedPreviewChanges()
    if not needsPreviewSave(changes) then
        return self:runReadOnlyValidation()
    end
    MPTDialog.showYesNo(
        "Save changes before validating?",
        string.format(
            "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) before Validate Data reloads the XML?\n\nYes: save and validate. No: cancel validation.",
            #changes.transforms,
            #changes.metadata,
            changes.fencePointChangeCount
        ),
        function(saveChanges)
            if not saveChanges then
                self:setUIStatus("Validation cancelled; preview changes remain unsaved")
                return
            end
            local saved, saveResult = self:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
            if not saved then
                self:setUIError("Validation cancelled: " .. tostring(saveResult))
                return
            end
            self:runReadOnlyValidation()
        end
    )
    return true
end

function ModPlaceableToolkit:repairPreplacedSceneXmlEntry(sceneEntry)
    local node = sceneEntry ~= nil and sceneEntry.node or nil
    if node == nil or node == 0 or not entityExists(node) then
        return false, "Preplaced Scenegraph object is no longer available"
    end
    if getUserAttribute(node, "onCreate") ~= "Placeable.onCreate" then
        return false, "Scenegraph object is no longer a preplaced Placeable.onCreate object"
    end
    local uniqueId = getUserAttribute(node, "uniqueId")
    if string.isNilOrWhitespace(uniqueId) or uniqueId ~= sceneEntry.uniqueId then
        return false, "Preplaced Scenegraph uniqueId changed after validation"
    end
    local values = MPTPlaceableMetadata.readPreplacedUserAttributes(node, {isPreplaced = true})
    if values == nil then return false, "Preplaced Scenegraph user attributes could not be read" end
    return MPTXmlTransaction.appendPreplacedEntries(
        self,
        self.settings.placeablesConfigFilename,
        {{uniqueId = uniqueId, values = values}}
    )
end

function ModPlaceableToolkit:deleteOrphanPreplacedSceneNode(sceneEntry)
    local node = sceneEntry ~= nil and sceneEntry.node or nil
    if node == nil or node == 0 or not entityExists(node) then
        return false, "Preplaced Scenegraph object is no longer available"
    end
    if getUserAttribute(node, "onCreate") ~= "Placeable.onCreate"
        or getUserAttribute(node, "uniqueId") ~= sceneEntry.uniqueId then
        return false, "Preplaced Scenegraph object changed after validation"
    end
    self.syncingSelectionFromToolkit = true
    clearSelection()
    self.syncingSelectionFromToolkit = false
    local ok, deleteError = pcall(delete, node)
    if not ok then return false, tostring(deleteError) end
    if entityExists(node) then return false, "Preplaced Scenegraph object still exists after deletion" end
    MPTDebugRenderer.invalidate(self)
    return true, {removed = 1}
end

function ModPlaceableToolkit:deleteOrphanPreplacedXmlEntry(entry)
    if entry == nil or string.isNilOrWhitespace(entry.uniqueId) then
        return false, "Preplaced XML entry has no uniqueId"
    end
    if (self.detailDrafts or {})[entry.uniqueId] then return false, "Resolve the pending detail draft first" end
    local plan, planError = MPTPlaceableDeleter.analyze(
        self.settings.placeablesConfigFilename,
        entry.uniqueId
    )
    if plan == nil then return false, planError end
    if not plan.targetEntry.isPreplaced then
        return false, "Validated XML entry is no longer marked as preplaced"
    end
    return MPTPlaceableDeleter.execute(self, plan)
end

function ModPlaceableToolkit:promptRepairPreplacedSynchronization(synchronization)
    local repairs = {}
    for _, sceneEntry in ipairs(synchronization.sceneWithoutXml or {}) do
        table.insert(repairs, {kind = "sceneWithoutXml", sceneEntry = sceneEntry})
    end
    for _, entry in ipairs(synchronization.xmlWithoutScene or {}) do
        table.insert(repairs, {kind = "xmlWithoutScene", entry = entry})
    end
    if #repairs == 0 then return false end

    local repairIndex = 0
    local function reportFailure(message)
        self:setUIError("Preplaced synchronization repair failed: " .. tostring(message))
        MPTDialog.showMessage("Preplaced repair failed", tostring(message))
    end
    local function finishRepairs()
        self:loadPlaceablesCache()
        local remaining = MPTValidation.scanPreplacedSynchronization(self)
        if remaining.isSynchronized then
            self:setUIStatus("Preplaced Scenegraph and map XML are synchronized")
        else
            self:setUIStatus(MPTValidation.formatPreplacedSynchronizationSummary(remaining))
        end
    end
    local processNext
    processNext = function()
        repairIndex = repairIndex + 1
        local repair = repairs[repairIndex]
        if repair == nil then
            finishRepairs()
            return
        end

        if repair.kind == "sceneWithoutXml" then
            local sceneEntry = repair.sceneEntry
            MPTDialog.showYesNo(
                "Repair missing preplaced XML entry?",
                string.format(
                    "The Scenegraph object '%s' has no matching isPreplaced entry in placeables.xml.\n\nUniqueId: %s\n\nYes: create the XML entry from the Scenegraph user attributes.\nNo: delete the Scenegraph object and all its children. Save the map to persist a deletion.",
                    tostring(sceneEntry.name or sceneEntry.node),
                    tostring(sceneEntry.uniqueId)
                ),
                function(addXmlEntry)
                    local ok, result
                    if addXmlEntry == true then
                        ok, result = self:repairPreplacedSceneXmlEntry(sceneEntry)
                        if ok then
                            print(string.format(
                                "[MPT] repaired preplaced XML entry '%s'; backup: %s",
                                tostring(sceneEntry.uniqueId),
                                tostring(result.backupFilename)
                            ))
                        end
                    elseif addXmlEntry == false then
                        ok, result = self:deleteOrphanPreplacedSceneNode(sceneEntry)
                        if ok then
                            printWarning(string.format(
                                "[MPT] deleted orphan preplaced Scenegraph object '%s'; save the map to persist this change",
                                tostring(sceneEntry.uniqueId)
                            ))
                        end
                    else
                        processNext()
                        return
                    end
                    if not ok then
                        reportFailure(result)
                        finishRepairs()
                        return
                    end
                    processNext()
                end
            )
            return
        end

        local entry = repair.entry
        MPTDialog.showYesNo(
            "Delete orphan preplaced XML entry?",
            string.format(
                "The isPreplaced XML entry '%s' has no matching Scenegraph object. It cannot be reconstructed because its geometry and transform are not stored in placeables.xml.\n\nDelete this XML entry? A backup is created before writing.",
                tostring(entry.uniqueId)
            ),
            function(deleteXmlEntry)
                if deleteXmlEntry then
                    local ok, result = self:deleteOrphanPreplacedXmlEntry(entry)
                    if ok then
                        print(string.format(
                            "[MPT] deleted orphan preplaced XML entry '%s'; backup: %s",
                            tostring(entry.uniqueId),
                            tostring(result.backupFilename)
                        ))
                    else
                        reportFailure(result)
                        finishRepairs()
                        return
                    end
                end
                processNext()
            end
        )
    end
    processNext()
    return true
end

function ModPlaceableToolkit:validatePreplacedSynchronizationForImport()
    local result = MPTValidation.scanPreplacedSynchronization(self)
    if result.isSynchronized then return true, result end
    return false, MPTValidation.formatPreplacedSynchronizationSummary(result) .. ". Run Validate Data to repair or remove orphan entries.", result
end

local function removePreviewDrawListeners(toolkit)
    MPTDebugRenderer.disable(toolkit)
    MPTFencePreview.removeDrawListener(toolkit)
    MPTRiceFieldPreview.removeDrawListener(toolkit)
    if toolkit.drawCallback ~= nil then
        removeDrawListener(toolkit.drawCallback)
        toolkit.drawCallback = nil
    end
    if toolkit.drawListener ~= nil then
        removeDrawListener(toolkit.drawListener)
        toolkit.drawListener = nil
    end
end

local function finishPreviewRebuild(toolkit)
    toolkit.rebuildingPreviews = false
    if toolkit.ui and toolkit.ui.refreshDetails then toolkit.ui:refreshDetails() end
end

local function resetPreviewSelection(toolkit)
    toolkit.syncingSelectionFromToolkit = true
    clearSelection()
    toolkit.syncingSelectionFromToolkit = false
    toolkit.lastScenegraphSelectionCount = 0
    toolkit.lastScenegraphSelectionNode = nil
    toolkit.pendingScenegraphSelection = nil
    toolkit.selectedPlaceableUniqueId = nil
    toolkit.selectedPlaceableRuntimeKey = nil
    if toolkit.ui ~= nil then
        toolkit.ui.selectedUniqueId = nil
        toolkit.ui.selectedRuntimeKey = nil
        toolkit.ui.selectedFencePointRuntimeKey = nil
        toolkit.ui.selectedFencePointIndex = nil
        toolkit.ui.selectedFenceGateRuntimeKey = nil
        toolkit.ui.selectedFenceGateSegmentIndex = nil
        toolkit.ui.placeableUniqueIdToRestore = nil
    end
end

function ModPlaceableToolkit:reloadFromUI(options)
    options = options or {}
    if not options.skipUnsavedCheck and MPTPlaceableDetail.guard(self, "reload", nil, function()
        self:reloadFromUI()
    end) then return end
    if not options.skipUnsavedCheck then
        local changes = self:collectUnsavedPreviewChanges()
        if hasPreviewChanges(changes) then
            local prompt = string.format(
                "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) before reloading XML data and rebuilding previews?",
                #changes.transforms,
                #changes.metadata,
                changes.fencePointChangeCount
            )
            MPTDialog.showYesNo("Save changes before reloading?", prompt, function(saveChanges)
                if saveChanges then
                    local saved, saveError = self:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
                    if not saved then
                        self:setUIError("Reload cancelled: " .. tostring(saveError))
                        return
                    end
                    self:reloadFromUI({skipUnsavedCheck = true})
                    return
                end
                MPTDialog.showYesNo(
                    "Discard unsaved changes?",
                    "Reload XML data, rebuild all previews and permanently discard the detected changes?",
                    function(discardChanges)
                        if discardChanges then
                            self:reloadFromUI({skipUnsavedCheck = true})
                        end
                    end
                )
            end)
            return true
        end
    end

    local selectedUniqueId = self.selectedPlaceableUniqueId
    local selectedRuntimeKey = self.selectedPlaceableRuntimeKey
    self.rebuildingPreviews = true
    resetPreviewSelection(self)
    removePreviewDrawListeners(self)

    local cleared, removedCount = MPTPreviewManager.clearTemporaryRoot()
    if not cleared then
        finishPreviewRebuild(self)
        self:setUIError(string.format("Reload failed; refusing to delete unmarked node '%s'", ModPlaceableToolkit.TEMP_ROOT_NAME))
        return false
    end

    MPTFencePreview.clearFenceDefinitionCache()
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    local cacheCallOk, cacheOk = pcall(self.loadPlaceablesCache, self, {
        suppressUIRefresh = true,
        suppressPreviewIndexRefresh = true,
        syncScenegraphMetadata = true
    })
    if not cacheCallOk or not cacheOk then
        if not cacheCallOk then
            printError("[MPT] Reload cache failed: " .. tostring(cacheOk))
        else
            self:printUIIssues()
        end
        self:refreshPreviewNodeIndex()
        if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
        finishPreviewRebuild(self)
        self:setUIStatusSilent("Reload failed; see console")
        refreshViewport(true)
        return false
    end

    local previewCallOk, previewSummary = pcall(self.loadAllPlaceablePreviews, self, {
        skipInitialIndexRefresh = true,
        finalIndexOptions = {syncOptionalMetadata = true}
    })
    if not previewCallOk then
        self:refreshPreviewNodeIndex({syncOptionalMetadata = true})
        if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
        finishPreviewRebuild(self)
        printError("[MPT] Reload preview rebuild failed: " .. tostring(previewSummary))
        self:setUIStatusSilent("Reload failed while rebuilding previews; see console")
        refreshViewport(true)
        return false
    end
    local husbandrySummary = previewSummary.husbandryFences
    local loaded = previewSummary.loaded + husbandrySummary.loaded
    local existing = previewSummary.alreadyLoaded + husbandrySummary.alreadyLoaded
    local failed = previewSummary.failed + husbandrySummary.failed
    if self.ui ~= nil then
        if not string.isNilOrWhitespace(selectedUniqueId) and self.placeablesByUniqueId[selectedUniqueId] ~= nil then
            self.ui.placeableUniqueIdToRestore = selectedUniqueId
        elseif not string.isNilOrWhitespace(selectedRuntimeKey) and self.placeablesByRuntimeKey[selectedRuntimeKey] ~= nil then
            self.ui.selectedRuntimeKey = selectedRuntimeKey
        end
        self.ui:refreshWidgets()
    end
    finishPreviewRebuild(self)
    self:printUIIssues()
    refreshViewport(true)
    print(string.format("[MPT] Reload removed %d previews", removedCount))
    self:setUIStatus(string.format("XML and previews reloaded: %d loaded, %d existing, %d failed", loaded, existing, failed))
    return failed == 0
end

function ModPlaceableToolkit:openPlaceablesXmlFromUI()
    local displayedPlaceablesFilename = MPTPlaceableCreator.getDisplayedPath(
        self,
        "placeablesConfigFilenameText",
        "placeablesConfigFilename"
    )
    local startPath = MPTPlaceableCreator.getDialogStartPath(
        self,
        "lastPlaceableConfig",
        MPTPlaceableCreator.getDialogDirectory(displayedPlaceablesFilename),
        MPTPlaceableCreator.getMapModRoot(self)
    )
    local filepath = openFileDialog(startPath, "Placeable XML File|*.xml")
    if string.isNilOrWhitespace(filepath) then return false end
    self.settings.lastPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(filepath)
    if self:setPlaceableConfigFile(filepath) == false then return false end
    self:saveSettings()
    self:setUIStatus(self.ui:getSummary())
    return true
end

function ModPlaceableToolkit:importSavegamePlaceablesFromUI()
    local targetFilename = MPTPlaceableCreator.getDisplayedPath(self, "placeablesConfigFilenameText", "placeablesConfigFilename")
    if string.isNilOrWhitespace(targetFilename) or not fileExists(targetFilename) then
        self:setUIError("Import Savegame failed: Map placeables XML is missing; select it with Browse XML first")
        MPTDialog.showMessage("Import Savegame failed", "Map placeables XML is missing; select it with Browse XML first")
        return false
    end
    if targetFilename ~= self.settings.placeablesConfigFilename then
        if self:setPlaceableConfigFile(targetFilename) == false then return false end
    end

    local startPath = MPTPlaceableCreator.getDialogStartPath(
        self,
        "lastSavegamePlaceablesConfig",
        MPTPlaceableCreator.getDialogDirectory(self.settings.lastSavegamePlaceablesConfig),
        MPTPlaceableCreator.getDialogDirectory(targetFilename)
    )
    local sourceFilename = openFileDialog(startPath, "Savegame Placeables XML|*.xml")
    if string.isNilOrWhitespace(sourceFilename) then return false end
    self.settings.lastSavegamePlaceablesConfig = MPTPlaceableCreator.getDialogDirectory(sourceFilename)
    self:saveSettings()

    if not self:loadPlaceablesCache() then
        self:setUIError("Import Savegame failed: Map placeables XML could not be reloaded")
        MPTDialog.showMessage("Import Savegame failed", "Map placeables XML could not be reloaded")
        return false
    end

    local plan, planError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    if plan == nil then
        self:setUIError("Import Savegame failed: " .. tostring(planError))
        MPTDialog.showMessage("Import Savegame failed", tostring(planError))
        return false
    end
    local synchronized, synchronizationError = self:validatePreplacedSynchronizationForImport()
    if not synchronized then
        self:setUIError("Import Savegame failed: " .. synchronizationError)
        MPTDialog.showMessage("Import Savegame failed", synchronizationError)
        return false
    end
    if plan.missingCount == 0 then
        self:setUIStatus(string.format("Savegame import: all %d placeables already exist", plan.sourceCount))
        return true
    end

    local overlapWarning = plan.existingCount == 0
        and "\n\nWarning: No savegame uniqueId currently exists in the map XML. Verify that the savegame belongs to this map."
        or ""
    MPTDialog.showYesNo("Import Savegame placeables?", string.format(
        "Import %d missing placeable(s) into the map XML?\n\nCurrent map entries: %d\nMap-only entries: %d\nSavegame entries: %d\nImport entries: %d%s\n\nA map XML backup is created before writing. Missing mod dependencies are updated after the import.",
        plan.missingCount,
        plan.targetCount,
        plan.mapOnlyCount,
        plan.sourceCount,
        plan.missingCount,
        overlapWarning
    ), function(yes)
        if not yes then return end
        local stillSynchronized, currentSynchronizationError = self:validatePreplacedSynchronizationForImport()
        if not stillSynchronized then
            self:setUIError("Import Savegame failed: " .. currentSynchronizationError)
            MPTDialog.showMessage("Import Savegame failed", currentSynchronizationError)
            return
        end
        local ok, result = MPTSavegameImporter.execute(self, plan)
        if not ok then
            self:setUIError("Import Savegame failed: " .. tostring(result))
            MPTDialog.showMessage("Import Savegame failed", tostring(result))
            return
        end
        self:reloadFromUI()
        local dependencyStatus = result.dependencySummary ~= nil
            and string.format(
                "; dependencies added: %d, removed: %d",
                result.dependencySummary.added,
                result.dependencySummary.removed or 0
            )
            or "; dependency update failed"
        self:setUIStatusSilent(string.format(
            "Imported %d savegame placeable(s); %d already existed%s",
            result.imported,
            result.existing,
            dependencyStatus
        ))
        print(string.format(
            "[MPT] imported %d savegame placeable(s); %d existing; backup: %s; dependencies added: %s; removed: %s",
            result.imported,
            result.existing,
            tostring(result.backupFilename),
            result.dependencySummary ~= nil
                and tostring(result.dependencySummary.added)
                or ("failed (" .. tostring(result.dependencyError) .. ")"),
            result.dependencySummary ~= nil
                and tostring(result.dependencySummary.removed or 0)
                or "n/a"
        ))
    end)
    return true
end

function ModPlaceableToolkit:selectPlaceableFromUI(runtimeKey)
    local node = self.previewNodesByRuntimeKey[runtimeKey]
    if node ~= nil and entityExists(node) then
        local entry = self.placeablesByRuntimeKey[runtimeKey]
        self:selectScenegraphNodeFromUI(node, true)
        local status = "Selected placeable " .. tostring(runtimeKey)
        if entry ~= nil and entry.isFence then
            status = "Fence preview selected: " .. tostring(runtimeKey)
        elseif entry ~= nil and entry.isRiceField then
            status = "RiceField preview selected (read-only): " .. tostring(runtimeKey)
        end
        self:setUIStatus(status)
        return true
    end
    self:setUIStatus("Placeable is not loaded: " .. tostring(runtimeKey))
    return false
end

function ModPlaceableToolkit:jumpCameraToNode(node)
    if node == nil or node == 0 or not entityExists(node) then
        return false
    end

    local ok, err = pcall(function()
        local centerX, centerY, centerZ
        local radius
        if M79Utils.toBool(getUserAttribute(node, "mptFencePreview")) then
            centerX, centerY, centerZ = getWorldTranslation(node)
            radius = 5
        else
            local minX, minY, minZ, maxX, maxY, maxZ = recursiveBBox(EditorUtils.getBBoxWorld, node)
            if minX == math.huge then
                minX, minY, minZ = getWorldTranslation(node)
                maxX, maxY, maxZ = minX, minY, minZ
            end

            centerX = (minX + maxX) * 0.5
            centerY = (minY + maxY) * 0.5
            centerZ = (minZ + maxZ) * 0.5
            local sizeX, sizeY, sizeZ = maxX - minX, maxY - minY, maxZ - minZ
            radius = math.max(math.sqrt(sizeX * sizeX + sizeY * sizeY + sizeZ * sizeZ) * 0.5, 1)
        end

        local camera = getCamera()
        local distance = (radius / math.tan(getFovY(camera) * 0.5)) * 1.3
        local forwardX, forwardY, forwardZ = localDirectionToWorld(camera, 0, 0, -1)
        local wasPlaying = getIsUpdateLoopPlaying()
        if not wasPlaying then startUpdateLoop() end
        local moved, moveError = pcall(
            setWorldTranslation,
            camera,
            centerX - forwardX * distance,
            centerY - forwardY * distance,
            centerZ - forwardZ * distance
        )
        if not wasPlaying then stopUpdateLoop() end
        if not moved then error(moveError, 0) end
        refreshViewport(true)
    end)
    if not ok then
        printWarning("[MPT] Jump to object failed: " .. tostring(err))
        return false
    end
    return true
end

local function isFenceJumpNode(node)
    return node ~= nil and node ~= 0 and entityExists(node)
        and (M79Utils.toBool(getUserAttribute(node, "mptFencePoint"))
            or M79Utils.toBool(getUserAttribute(node, "mptFenceGateControl"))
            or M79Utils.toBool(getUserAttribute(node, "mptFenceSeries")))
end

function ModPlaceableToolkit:jumpCameraToNodeIfEnabled(node)
    if self.settings.autoJump ~= true then return false end
    if isFenceJumpNode(node) and self.settings.autoJumpFencePoints == false then
        return false
    end
    return self:jumpCameraToNode(node)
end

function ModPlaceableToolkit:setAutoJump(enabled)
    self.settings.autoJump = enabled == true
    self:saveSettings()
    if self.settings.autoJump then
        local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
        self:jumpCameraToNodeIfEnabled(selectedNode)
    end
end

function ModPlaceableToolkit:setAutoJumpFencePoints(enabled)
    self.settings.autoJumpFencePoints = enabled == true
    self:saveSettings()
    if self.settings.autoJump and self.settings.autoJumpFencePoints then
        local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
        if isFenceJumpNode(selectedNode) then
            self:jumpCameraToNode(selectedNode)
        end
    end
end

function ModPlaceableToolkit:toggleDebugDraw()
    return MPTDebugRenderer.toggle(self)
end

local function getDeletionNeighbor(toolkit, entry)
    local function findNeighbor(entries)
        for index, candidate in ipairs(entries or {}) do
            if candidate == entry or candidate.runtimeKey == entry.runtimeKey then
                local neighbor = entries[index + 1] or entries[index - 1]
                if neighbor == nil then return nil end
                local fallbackIndex = neighbor.index
                if fallbackIndex ~= nil and entry.index ~= nil and fallbackIndex > entry.index then
                    fallbackIndex = fallbackIndex - 1
                end
                return {
                    uniqueId = neighbor.uniqueId,
                    runtimeKey = fallbackIndex ~= nil and ("placeable:" .. tostring(fallbackIndex)) or nil
                }
            end
        end
        return nil
    end

    local visibleNeighbor = toolkit.ui ~= nil and findNeighbor(toolkit.ui.visibleEntries) or nil
    return visibleNeighbor or findNeighbor(toolkit.placeablesCache)
end

local function refreshAfterPlaceableDeletion(toolkit, selectionTarget)
    toolkit.previewNodesByUniqueId = {}
    toolkit.previewNodesByRuntimeKey = {}
    local cacheCallOk, cacheOk = pcall(toolkit.loadPlaceablesCache, toolkit, {suppressUIRefresh = true})
    if not cacheCallOk or not cacheOk then
        if not cacheCallOk then
            printError("[MPT] Delete cache refresh failed: " .. tostring(cacheOk))
        else
            toolkit:printUIIssues()
        end
        if toolkit.ui ~= nil then toolkit.ui:refreshWidgets(nil, true) end
        refreshViewport(true)
        return false
    end
    if toolkit.ui ~= nil then
        if selectionTarget ~= nil and not string.isNilOrWhitespace(selectionTarget.uniqueId) then
            toolkit.ui.placeableUniqueIdToRestore = selectionTarget.uniqueId
        elseif selectionTarget ~= nil and not string.isNilOrWhitespace(selectionTarget.runtimeKey) then
            toolkit.ui.selectedRuntimeKey = selectionTarget.runtimeKey
        end
        toolkit.ui:refreshWidgets()
    end
    toolkit:printUIIssues()
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:deleteSelectedPlaceableFromUI(options)
    options = type(options) == "table" and options or {}
    local entry = options.entry or self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        self:setUIStatus("No placeable selected")
        return false
    end
    if entry.isPreplaced and (entry.sceneNode == nil or not entityExists(entry.sceneNode)) then
        self:setUIError("Delete failed: selected preplaced Scenegraph node is not available")
        return false
    end

    if MPTPlaceableDetail.guard(self, "deletion", entry, function()
        self:deleteSelectedPlaceableFromUI(options)
    end) then return end
    local plan, planError = MPTPlaceableDeleter.analyze(
        self.settings.placeablesConfigFilename,
        entry.uniqueId
    )
    if plan == nil then
        self:setUIError("Delete failed: " .. tostring(planError))
        MPTDialog.showMessage("Delete selected object failed", tostring(planError))
        return false
    end

    local name = M79Utils.getPlaceableDisplayName(entry)
    local selectionTarget = getDeletionNeighbor(self, entry)
    local preplacedWarning = entry.isPreplaced
        and "\n\nThe real preplaced Scenegraph node and all its children will also be deleted. Save the map to persist this Scenegraph change."
        or "\n\nThe temporary preview will be removed."
    local function deletePlaceable()
        if (self.detailDrafts or {})[entry.uniqueId] or self.placeablesByRuntimeKey[entry.runtimeKey] ~= entry then
            self:setUIError("Deletion cancelled: the target changed")
            return
        end
        resetPreviewSelection(self)
        local deleted, result = MPTPlaceableDeleter.execute(self, plan)
        if not deleted then
            self:setUIError("Delete failed: " .. tostring(result))
            MPTDialog.showMessage("Delete selected object failed", tostring(result))
            return
        end

        local previewsDeleted, previewDeleteResult = MPTPreviewManager.deletePreviewNodesByRuntimeKey(entry.runtimeKey)
        if not previewsDeleted then
            local restored, restoreError = MPTPlaceableDeleter.restoreBackup(
                result.backupFilename,
                plan.filename
            )
            refreshAfterPlaceableDeletion(self)
            local message = restored
                and ("Preview deletion failed; map XML was restored: " .. tostring(previewDeleteResult))
                or string.format(
                    "Preview deletion failed and XML rollback failed: %s; rollback: %s",
                    tostring(previewDeleteResult),
                    tostring(restoreError)
                )
            self:setUIError(message)
            MPTDialog.showMessage("Delete selected object failed", message)
            return
        end

        local nodeDeleted, nodeError = MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
        if not nodeDeleted then
            local restored, restoreError = MPTPlaceableDeleter.restoreBackup(
                result.backupFilename,
                plan.filename
            )
            refreshAfterPlaceableDeletion(self)
            local message = restored
                and ("Preplaced Scenegraph deletion failed; map XML was restored: " .. tostring(nodeError))
                or string.format(
                    "Preplaced Scenegraph deletion failed and XML rollback failed: %s; rollback: %s",
                    tostring(nodeError),
                    tostring(restoreError)
                )
            self:setUIError(message)
            MPTDialog.showMessage("Delete selected object failed", message)
            return
        end

        local refreshed = refreshAfterPlaceableDeletion(self, selectionTarget)
        if not refreshed then
            self:setUIError("Placeable was deleted, but the cache could not be refreshed; reload XML data manually")
            return
        end
        self:setUIStatusSilent(string.format("Deleted placeable '%s'", tostring(name)))
        print(string.format(
            "[MPT] deleted placeable '%s' (uniqueId=%s); removed %d preview node(s); backup: %s; dependencies removed: %s",
            tostring(name),
            tostring(entry.uniqueId),
            previewDeleteResult,
            tostring(result.backupFilename),
            result.dependencySummary ~= nil
                and tostring(result.dependencySummary.removed or 0)
                or (result.dependencyError ~= nil and ("failed (" .. tostring(result.dependencyError) .. ")") or "n/a")
        ))
    end
    if options.skipConfirmation then
        deletePlaceable()
    else
        MPTDialog.showYesNo("Delete selected object?", string.format(
            "Delete the complete selected placeable?\n\nName: %s\nUniqueId: %s\nXML entry: placeable(%d)%s\n\nA map XML backup is created before deletion.",
            tostring(name),
            tostring(entry.uniqueId),
            plan.targetEntry.index,
            preplacedWarning
        ), function(yes)
            if yes then deletePlaceable() end
        end)
    end
    return true
end

function ModPlaceableToolkit:retrySelectedPreviewFromUI()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        self:setUIStatus("No placeable selected")
        return false
    end
    local ok, result = self:recreateModPlaceableNodeFromConfig(entry)
    self:refreshPreviewNodeIndex()
    if self.ui ~= nil then
        self.ui:refreshEntry(entry, ok and (entry.isFence or entry.hasHusbandryFence))
    end
    if ok then
        self:setUIStatus("Preview available: " .. tostring(entry.uniqueId))
    else
        self:setUIError("Preview retry failed: " .. tostring(result))
    end
    return ok
end

function ModPlaceableToolkit:selectScenegraphNodeFromUI(node, refreshAttributePanels)
    if node == nil or node == 0 or not entityExists(node) then
        self:setUIError("Scenegraph selection failed: node is not available")
        return false
    end

    self.syncingSelectionFromToolkit = true
    local ok, selectionError = pcall(M79Utils.selectAndRefresh, node)
    self.syncingSelectionFromToolkit = false
    if not ok then
        self:setUIError("Scenegraph selection failed: " .. tostring(selectionError))
        return false
    end
    self.lastScenegraphSelectionCount = 1
    self.lastScenegraphSelectionNode = node
    if refreshAttributePanels then self:queueScenegraphNodeSelection(node) end
    return true
end

function ModPlaceableToolkit:queueScenegraphNodeSelection(node, frames)
    if node == nil or node == 0 or not entityExists(node) then
        self:setUIError("Scenegraph selection failed: node is not available")
        return false
    end

    self.pendingScenegraphSelection = {node = node, frames = frames or 2}
    return true
end

local function getFencePositionSnapshot(node)
    return string.format("%.6f %.6f %.6f", getTranslation(node))
end

local function getFenceTransformSnapshot(node)
    if node == nil or node == 0 or not entityExists(node) then return nil end
    local isFenceElement = M79Utils.toBool(getUserAttribute(node, "mptFencePoint"))
        or M79Utils.toBool(getUserAttribute(node, "mptFenceGateControl"))
        or M79Utils.toBool(getUserAttribute(node, "mptFenceSeries"))
        or M79Utils.toBool(getUserAttribute(node, "mptFencePreview"))
    if not isFenceElement then return nil end
    local rx, ry, rz = getRotation(node)
    local sx, sy, sz = getScale(node)
    return string.format(
        "%s|%.6f %.6f %.6f|%.6f %.6f %.6f",
        getFencePositionSnapshot(node), rx, ry, rz, sx, sy, sz
    )
end

function ModPlaceableToolkit:updateFencePreviewAfterTransform()
    if self.autoFenceTransformUpdating or self.rebuildingPreviews or self.ui == nil or self.ui.rebuildingWidgets then
        return
    end
    local node = getNumSelected() == 1 and getSelection(0) or nil
    local snapshot = getFenceTransformSnapshot(node)
    local opening = self.openedFenceTransformSnapshots
    self.openedFenceTransformSnapshots = nil
    if snapshot == nil then
        self.autoFenceTransformNode = nil
        self.autoFenceTransformSnapshot = nil
        self.autoFenceTransformStableFrames = 0
        return
    end
    if node ~= self.autoFenceTransformNode or opening ~= nil then
        self.autoFenceTransformNode = node
        self.autoFenceTransformSnapshot = opening and opening[node] or snapshot
        self.autoFenceTransformStableFrames = 0
    end
    if snapshot ~= self.autoFenceTransformSnapshot then
        self.autoFenceTransformSnapshot = snapshot
        self.autoFenceTransformStableFrames = 6
        return
    end
    if self.autoFenceTransformStableFrames <= 0 then return end
    self.autoFenceTransformStableFrames = self.autoFenceTransformStableFrames - 1
    if self.autoFenceTransformStableFrames > 0 then return end

    self.autoFenceTransformUpdating = true
    local callOk, updateResult = pcall(self.updateSelectedFencePreviewFromUI, self)
    self.autoFenceTransformUpdating = false
    if not callOk then
        printError("[MPT] Automatic fence preview update failed: " .. tostring(updateResult))
    end
    if node ~= nil and node ~= 0 and entityExists(node) then
        self.autoFenceTransformSnapshot = getFenceTransformSnapshot(node)
    else
        self.autoFenceTransformNode = nil
        self.autoFenceTransformSnapshot = nil
    end
end

function ModPlaceableToolkit:getToolkitSelectionTarget(node)
    local currentNode = node
    local depth = 0

    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) and depth < 256 do
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(currentNode, "runtimeKey")
        local uniqueId = MPTPreviewManager.getPreviewAttribute(currentNode, "uniqueId")
            or getUserAttribute(currentNode, "uniqueId")
        if not string.isNilOrWhitespace(runtimeKey) then
            local entryRuntimeKey = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
            if self.placeablesByRuntimeKey[entryRuntimeKey] ~= nil then
                if M79Utils.toBool(getUserAttribute(currentNode, "mptFencePoint")) then
                    local gateSegmentIndex = getUserAttribute(currentNode, "mptFenceGateSegment")
                    if gateSegmentIndex ~= nil then
                        return entryRuntimeKey, nil, nil, gateSegmentIndex
                    end
                    return entryRuntimeKey, runtimeKey, getUserAttribute(currentNode, "mptFencePointIndex")
                end
                if M79Utils.toBool(getUserAttribute(currentNode, "mptFenceGateControl")) then
                    return entryRuntimeKey, nil, nil, getUserAttribute(currentNode, "mptFenceGateSegment")
                end
                if M79Utils.toBool(getUserAttribute(currentNode, "mptFenceSeries")) then
                    return entryRuntimeKey, nil, nil, nil, getUserAttribute(currentNode, "mptFenceSeriesIndex")
                end
                return entryRuntimeKey, nil, nil
            end
        end

        if not string.isNilOrWhitespace(uniqueId) then
            local entry = self.placeablesByUniqueId[uniqueId]
            if entry ~= nil then
                return entry.runtimeKey, nil, nil
            end
        end

        currentNode = getParent(currentNode)
        depth = depth + 1
    end
    return nil, nil, nil
end

function ModPlaceableToolkit:updateSelectionFromScenegraph()
    if self.syncingSelectionFromToolkit or self.rebuildingPreviews or self.ui == nil or self.ui.rebuildingWidgets then
        return
    end

    ModPlaceableToolkit.updateFencePreviewAfterTransform(self)

    local selectionCount = getNumSelected()
    local node = selectionCount == 1 and getSelection(0) or nil
    if self.ui.updateFenceCoordinates then self.ui:updateFenceCoordinates(node) end
    local pending = self.pendingScenegraphSelection
    if pending ~= nil then
        local hasDifferentSelection = selectionCount > 1
            or (node ~= nil and node ~= 0 and node ~= pending.node and entityExists(node))
        if hasDifferentSelection or not entityExists(pending.node) then
            self.pendingScenegraphSelection = nil
        else
            if node ~= pending.node then self:selectScenegraphNodeFromUI(pending.node) end
            pending.frames = pending.frames - 1
            if pending.frames == 0 then
                self.pendingScenegraphSelection = nil
                -- GE can clear the selection while settling a preview rebuild.
                if type(refreshPanels) == "function" and getNumSelected() == 1 and getSelection(0) == pending.node then
                    -- GE can commit the old translation while refreshing a rotated point.
                    -- Protect only the synchronous panel update, never a later user edit.
                    node = pending.node
                    local point = M79Utils.toBool(getUserAttribute(node, "mptFencePoint"))
                    local x, y, z
                    if point then x, y, z = getTranslation(node) end
                    refreshPanels()
                    if point and entityExists(node) and getNumSelected() == 1 and getSelection(0) == node then
                        local px, py, pz = getTranslation(node)
                        if px ~= x or py ~= y or pz ~= z then
                            setTranslation(node, x, y, z)
                        end
                    end
                end
            end
            return
        end
    end
    if selectionCount == self.lastScenegraphSelectionCount and node == self.lastScenegraphSelectionNode then
        return
    end
    self.lastScenegraphSelectionCount = selectionCount
    self.lastScenegraphSelectionNode = node

    if node == nil or node == 0 or not entityExists(node) then
        self:clearSelectionFromScenegraph()
        return
    end

    if self.ui.parentNodeItems ~= nil and self.ui.parentNodeItems[tostring(node)] ~= nil then
        self.ui:selectFromScenegraph(nil, nil, nil, node)
        return
    end

    local runtimeKey, fencePointRuntimeKey, fencePointIndex, fenceGateSegmentIndex, fenceSeriesIndex = self:getToolkitSelectionTarget(node)
    if not string.isNilOrWhitespace(runtimeKey) then
        self.ui:selectFromScenegraph(runtimeKey, fencePointRuntimeKey, fencePointIndex, nil, fenceGateSegmentIndex, fenceSeriesIndex)
    else
        local synchronized = self.ui:selectFromScenegraph(nil, nil, nil, node)
        if not synchronized then
            self:clearSelectionFromScenegraph()
        end
    end
end

function ModPlaceableToolkit:clearSelectionFromScenegraph()
    self.selectedPlaceableUniqueId = nil
    self.selectedPlaceableRuntimeKey = nil
    if self.ui ~= nil then
        self.ui.selectedUniqueId = nil
        self.ui.selectedRuntimeKey = nil
        self.ui.selectedFencePointRuntimeKey = nil
        self.ui.selectedFencePointIndex = nil
        self.ui.selectedFenceGateRuntimeKey = nil
        self.ui.selectedFenceGateSegmentIndex = nil
        self.ui.selectedFenceSeriesRuntimeKey = nil
        self.ui.selectedFenceSeriesIndex = nil
        self.ui:updateOptionalBooleanControls(nil, nil)
        if self.ui.refreshDetails then self.ui:refreshDetails() end
    end
end

function ModPlaceableToolkit:getSelectedPreplacedEntry(node)
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry ~= nil and entry.isPreplaced then
        return entry
    end

    if node ~= nil and node ~= 0 and entityExists(node) then
        local uniqueId = getUserAttribute(node, "uniqueId")
        entry = not string.isNilOrWhitespace(uniqueId) and self.placeablesByUniqueId[uniqueId] or nil
        if entry ~= nil and entry.isPreplaced then
            return entry
        end
    end
    return nil
end

function ModPlaceableToolkit:syncSelectedPreplacedMetadata(entry, node, options)
    options = options or {}
    if entry == nil or string.isNilOrWhitespace(entry.uniqueId) then
        return false, "Selected preplaced placeable has no uniqueId"
    end
    if node == nil or node == 0 or not entityExists(node) then
        return false, "Selected preplaced Scenegraph node is not available"
    end

    local values = MPTPlaceableMetadata.readPreplacedUserAttributes(node, entry)
    if values == nil then
        return false, "Selected preplaced placeable metadata could not be read"
    end
    local saved, result = MPTXmlTransaction.savePreplacedMetadata(
        self,
        self.settings.placeablesConfigFilename,
        entry,
        values
    )
    if not saved then return false, result end
    if result.changed then self:loadPlaceablesCache({suppressUIRefresh = options.suppressUIRefresh}) end
    return true, nil, result.changed, result.backupFilename
end

function ModPlaceableToolkit:syncSelectedFromUI()
    local node = self.previewNodesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if node == nil or not entityExists(node) then
        self:setUIStatus("Selected preview is not loaded")
        return false
    end
    M79Utils.selectAndRefresh(node)
    local runtimeKey = self.selectedPlaceableRuntimeKey
    local result, err, _, savedMessage = self:updateSelectedModPlaceableInXml({suppressUIRefresh = true})
    if err == nil and self.ui ~= nil then
        local refreshedEntry = self.placeablesByRuntimeKey[runtimeKey]
        self.ui:refreshEntry(refreshedEntry, refreshedEntry ~= nil and (refreshedEntry.isFence or refreshedEntry.hasHusbandryFence))
    end
    if err == nil then
        if entityExists(node) then self:queueScenegraphNodeSelection(node) end
        self:setUIStatus(savedMessage or "Selected preview synchronized")
    else
        self:setUIStatusSilent(tostring(err))
    end
    return err == nil
end

local closeUnchangedFenceOpenings

function ModPlaceableToolkit:syncAllFromUI()
    local changes = self:collectUnsavedPreviewChanges()
    if not needsPreviewSave(changes) then
        local closed = closeUnchangedFenceOpenings(self)
        if closed ~= nil then return closed end
        self:setUIStatus("No changed placeable transforms, metadata or fence points found")
        return true
    end
    local saved, saveResult = self:saveUnsavedPreviewChanges(changes)
    if not saved then
        self:setUIError("Save all changes failed: " .. tostring(saveResult))
        return false
    end
    local message = string.format(
        "Saved all changes: %d placeable transform(s), %d metadata set(s), %d fence point(s), %d fence placeable(s) merged, %d additional XML transform entry/entries normalized",
        saveResult.transforms or 0,
        saveResult.metadata or 0,
        saveResult.fencePoints or 0,
        saveResult.mergedFencePlaceables or 0,
        saveResult.normalizedTransforms or 0
    )
    self:setUIStatus(message)
    return true
end

function ModPlaceableToolkit:getMissingUniqueIdCount()
    local count = 0
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.status ~= nil and entry.status.missingUniqueId then
            count = count + 1
        end
    end
    return count
end

function ModPlaceableToolkit:addMissingUniqueIds()
    local missingEntries = {}
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.status ~= nil and entry.status.missingUniqueId then
            table.insert(missingEntries, entry)
        end
    end
    if #missingEntries == 0 then
        return true, {added = 0, backupFilename = nil}
    end
    local saved, result = MPTXmlTransaction.addMissingUniqueIds(
        self,
        self.settings.placeablesConfigFilename,
        missingEntries
    )
    if not saved then return false, result end
    self:loadPlaceablesCache()
    return true, result
end

function ModPlaceableToolkit:promptAddMissingUniqueIds(messagePrefix)
    local missingCount = self:getMissingUniqueIdCount()
    if missingCount == 0 then
        self:setUIStatus("All placeables already have a uniqueId")
        return false
    end

    MPTDialog.showYesNo("Add missing unique IDs?", string.format("%sAdd a generated uniqueId to %d placeable entries?\n\nThe filename, position and rotation are verified and an XML backup is created first.", messagePrefix or "", missingCount), function(yes)
        if not yes then return end
        local ok, result = self:addMissingUniqueIds()
        if ok then
            self:setUIStatusSilent(string.format("Added %d missing unique IDs", result.added))
            print(string.format(
                "[MPT] added %d missing unique IDs; backup: %s",
                result.added,
                tostring(result.backupFilename)
            ))
        else
            self:setUIError("Adding unique IDs failed: " .. tostring(result))
            MPTDialog.showMessage("Unique IDs not changed", tostring(result))
        end
    end)
    return true
end

local function getPreplacedSceneEntry(node, insideTemporary)
    if node == nil or node == 0 or insideTemporary
        or not getHasClassId(node, ClassIds.TRANSFORM_GROUP) then
        return nil
    end
    local callback = getUserAttribute(node, "onCreate")
    local uniqueId = getUserAttribute(node, "uniqueId")
    local xmlFilename = getUserAttribute(node, "xmlFilename")
    if callback ~= "Placeable.onCreate"
        and string.isNilOrWhitespace(uniqueId)
        and string.isNilOrWhitespace(xmlFilename) then
        return nil
    end
    return {
        node = node,
        callback = callback,
        uniqueId = uniqueId,
        xmlFilename = xmlFilename
    }
end

function ModPlaceableToolkit:indexPreplacedSceneNodes(options, sceneEntries)
    options = options or {}
    local hasCollectedSceneEntries = sceneEntries ~= nil
    sceneEntries = sceneEntries or {}
    local sceneEntriesByUniqueId = {}
    local sceneEntriesByFilename = {}
    local nextUniqueIdCandidate = {}
    local nextFilenameCandidate = {}
    local function appendIndexed(index, key, sceneEntry)
        if string.isNilOrWhitespace(key) then return end
        local bucket = index[key]
        if bucket == nil then
            bucket = {}
            index[key] = bucket
        end
        table.insert(bucket, sceneEntry)
    end
    local function getFilenameKey(filename)
        local normalized = string.lower(M79Utils.normalizeSlashes(filename or ""))
        return normalized ~= "" and (normalized:match("([^/]+)$") or normalized) or nil
    end
    local function takeFirstUnused(candidates, usedNodes, nextCandidate, key)
        local candidateIndex = nextCandidate[key] or 1
        while candidates ~= nil and candidateIndex <= #candidates do
            local candidate = candidates[candidateIndex]
            candidateIndex = candidateIndex + 1
            nextCandidate[key] = candidateIndex
            if not usedNodes[candidate.node] then return candidate end
        end
        return nil
    end
    local function visit(node)
        if node == nil or node == 0 or M79Utils.toBool(getUserAttribute(node, "mptTemporary")) then return end
        local sceneEntry = getPreplacedSceneEntry(node, false)
        if sceneEntry ~= nil then table.insert(sceneEntries, sceneEntry) end
        for i = 0, getNumOfChildren(node) - 1 do visit(getChildAt(node, i)) end
    end
    if not hasCollectedSceneEntries then visit(getRootNode()) end
    for _, sceneEntry in ipairs(sceneEntries) do
        appendIndexed(sceneEntriesByUniqueId, sceneEntry.uniqueId, sceneEntry)
        appendIndexed(sceneEntriesByFilename, getFilenameKey(sceneEntry.xmlFilename), sceneEntry)
    end

    local usedNodes = {}
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.isPreplaced then
            local match = nil
            if not string.isNilOrWhitespace(entry.uniqueId) then
                match = takeFirstUnused(
                    sceneEntriesByUniqueId[entry.uniqueId],
                    usedNodes,
                    nextUniqueIdCandidate,
                    entry.uniqueId
                )
            end
            if match == nil and not string.isNilOrWhitespace(entry.filename) then
                local filenameKey = getFilenameKey(entry.filename)
                match = takeFirstUnused(
                    sceneEntriesByFilename[filenameKey],
                    usedNodes,
                    nextFilenameCandidate,
                    filenameKey
                )
            end
            if match ~= nil then
                usedNodes[match.node] = true
                entry.status.previewLoaded = true
                entry.sceneNode = match.node
                entry.ambiguousDetailNode = #(sceneEntriesByUniqueId[entry.uniqueId] or {}) > 1
                self.previewNodesByRuntimeKey[entry.runtimeKey] = match.node
                if options.syncOptionalMetadata then
                    MPTPlaceableMetadata.syncOptionalPreplacedUserAttributes(match.node, entry)
                end
                MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(match.node, entry)
                if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
                    self.previewNodesByUniqueId[entry.uniqueId] = match.node
                end
            end
        end
    end

    for _, sceneEntry in ipairs(sceneEntries) do
        if not usedNodes[sceneEntry.node] and sceneEntry.callback == "Placeable.onCreate" then
            MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(sceneEntry.node, {
                isPreplaced = true,
                filename = sceneEntry.xmlFilename,
                uniqueId = sceneEntry.uniqueId
            })
        end
    end
end

function ModPlaceableToolkit:refreshPreviewNodeIndex(options)
    options = options or {}
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    for _, entry in ipairs(self.placeablesCache or {}) do
        entry.status.previewLoaded = false
        entry.sceneNode = nil
    end
    local sceneEntries = {}
    local previewNodes = MPTPreviewManager.collectPreviewNodes(function(node, insideTemporary)
        local sceneEntry = getPreplacedSceneEntry(node, insideTemporary)
        if sceneEntry ~= nil then table.insert(sceneEntries, sceneEntry) end
    end)
    MPTPreviewManager.remapPreviewRuntimeKeys(self.placeablesByUniqueId, previewNodes)
    for _, preview in ipairs(previewNodes) do
        local node = preview.node
        local uniqueId = MPTPreviewManager.getPreviewAttribute(node, "uniqueId")
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey")
        if not string.isNilOrWhitespace(uniqueId) and self.previewNodesByUniqueId[uniqueId] == nil then
            self.previewNodesByUniqueId[uniqueId] = node
        end
        if string.isNilOrWhitespace(runtimeKey) and not string.isNilOrWhitespace(uniqueId) then
            local cacheEntry = self.placeablesByUniqueId[uniqueId]
            runtimeKey = cacheEntry ~= nil and cacheEntry.runtimeKey or nil
        end
        if not string.isNilOrWhitespace(runtimeKey) and self.previewNodesByRuntimeKey[runtimeKey] == nil then
            self.previewNodesByRuntimeKey[runtimeKey] = node
            local entryRuntimeKey, isAuxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
            local cacheEntry = self.placeablesByRuntimeKey[entryRuntimeKey]
            MPTPreviewManager.updatePreviewName(node, cacheEntry, isAuxiliary and " Fence" or "")
            if cacheEntry ~= nil and not isAuxiliary then cacheEntry.status.previewLoaded = true; cacheEntry.sceneNode = node end
            if cacheEntry ~= nil and cacheEntry.isRiceField and not isAuxiliary then
                local positioned, positionError = MPTRiceFieldPreview.apply(self, cacheEntry, node)
                if not positioned then
                    printWarning("[MPT] RiceField preview could not be positioned: " .. tostring(positionError))
                end
            end
            if M79Utils.toBool(getUserAttribute(node, "mptFencePreview")) then
                if not self.isHeadless then MPTFencePreview.ensureDrawListener(self) end
                local fenceEntry = self.placeablesByRuntimeKey[entryRuntimeKey]
                if fenceEntry ~= nil then
                    MPTFencePreview.restoreControlPoints(fenceEntry, node, isAuxiliary)
                end
            end
        end
    end
    self:indexPreplacedSceneNodes(options, sceneEntries)
    MPTDebugRenderer.invalidate(self)
end

function ModPlaceableToolkit:fillPreplacedNodes(node, preplacedNodes, duplicateUniqueIdNodes, missingUniqueIdsNodes)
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

        for i = 0, getNumOfChildren(node) - 1 do
            local child = getChildAt(node, i)
            self:fillPreplacedNodes(child, preplacedNodes, duplicateUniqueIdNodes, missingUniqueIdsNodes)
        end
    end
end

function ModPlaceableToolkit:createNewUniqueId(node)
    local existingUniqueIds = self:getPreplacedConfigEntries()
    local sceneNodes = {}
    local duplicateNodes = {}
    local missingNodes = {}
    self:fillPreplacedNodes(getRootNode(), sceneNodes, duplicateNodes, missingNodes)
    for uniqueId, _ in pairs(sceneNodes) do
        existingUniqueIds[uniqueId] = true
    end
    for _, duplicateNode in ipairs(duplicateNodes) do
        local duplicateUniqueId = getUserAttribute(duplicateNode, "uniqueId")
        if duplicateUniqueId ~= nil then
            existingUniqueIds[duplicateUniqueId] = true
        end
    end

    local rootName = getName(node)
    local name = string.trim(rootName)
    if not string.startsWith(name, "preplaced_") then
        name = string.format("preplaced_%s", name)
    end
    local uniqueId = Utils.getUniqueId(rootName, existingUniqueIds, name .. "_0")
    setUserAttribute(node, "uniqueId", UserAttributeType.STRING, uniqueId)

    return uniqueId
end

function ModPlaceableToolkit:getPreplacedConfigEntries()
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("[MPT] Could not load map placeable config file")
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
                    printError(string.format("[MPT] Duplicate uniqueId found; ignoring '%s'", key))
                end
            else
                printError(string.format("[MPT] Missing uniqueId for '%s'", key))
            end
        end
    end

    xmlFile:delete()
    return entries
end

-- =============================================================
-- Mod Placeables (Map placeables.xml patching)
-- =============================================================

local function buildResolverContext(toolkit, entry, modRoot)
    return {
        gamePath = gamePath,
        modExtractFolder = toolkit.settings.modExtractFolder,
        modDescFilename = toolkit.settings.modDescFilename,
        mapRoot = not string.isNilOrWhitespace(toolkit.settings.modDescFilename) and Utils.getDirectory(toolkit.settings.modDescFilename) or nil,
        modRoot = modRoot,
        modName = entry ~= nil and entry.modName or nil,
        sourceType = entry ~= nil and entry.sourceType or "mod",
        storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping
    }
end

local function resolveEntryDefinition(toolkit, entry, placeableXmlAbs, modRoot)
    local context = buildResolverContext(toolkit, entry, modRoot)

    local resolvedXml = placeableXmlAbs
    local resolveError = nil
    if string.isNilOrWhitespace(resolvedXml) or not fileExists(resolvedXml) then
        resolvedXml, _, resolveError = MPTPathResolver.resolvePlaceableXml(entry, context)
    end
    if string.isNilOrWhitespace(resolvedXml) then
        table.insert(toolkit.validationIssues, {
            severity = "error",
            code = "MISSING_XML",
            uniqueId = entry ~= nil and entry.uniqueId or nil,
            message = tostring(resolveError)
        })
        printError("[MPT] " .. tostring(resolveError))
        return nil, nil
    end

    local definition
    definition, resolveError = MPTPathResolver.resolvePlaceableDefinition(resolvedXml, context)
    if definition == nil then
        table.insert(toolkit.validationIssues, {
            severity = "error",
            code = "UNRESOLVED_I3D",
            uniqueId = entry ~= nil and entry.uniqueId or nil,
            message = tostring(resolveError)
        })
        printError("[MPT] " .. tostring(resolveError))
        return nil, nil
    end

    return definition, resolvedXml
end

local function getIndexedPreview(toolkit, runtimeKey)
    local node = toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[runtimeKey] or nil
    return node ~= nil and node ~= 0 and entityExists(node) and node or nil
end

function ModPlaceableToolkit:loadHusbandryFencePreviews(entries)
    local summary = {loaded = 0, alreadyLoaded = 0, failed = 0}
    for _, entry in ipairs(entries or self.placeablesCache or {}) do
        if entry.hasHusbandryFence then
            local auxiliaryRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, true)
            if getIndexedPreview(self, auxiliaryRuntimeKey) ~= nil then
                summary.alreadyLoaded = summary.alreadyLoaded + 1
            elseif entry.sceneNode == nil or not entityExists(entry.sceneNode) then
                summary.failed = summary.failed + 1
                printError(string.format("[MPT] [%s] Husbandry fence requires a loaded placeable scene node", entry.runtimeKey))
            else
                local context = buildResolverContext(self, entry, nil)
                local sceneXml = getUserAttribute(entry.sceneNode, "xmlFilename")
                local definitionEntry = not string.isNilOrWhitespace(sceneXml)
                    and MPTPathResolver.createEntryForSourceFilename(entry, sceneXml)
                    or entry
                local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml(definitionEntry, context)
                local definition, fenceXml, fenceError
                if resolvedPlaceableXml ~= nil then
                    definition, fenceXml, fenceError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
                else
                    fenceError = placeableResolveError
                end

                if definition == nil then
                    summary.failed = summary.failed + 1
                    printError(string.format("[MPT] [%s] Husbandry fence could not be resolved: %s", entry.runtimeKey, tostring(fenceError)))
                else
                    entry.husbandryFenceResolvedDefinition = definition
                    entry.husbandryFenceResolvedXmlFilename = fenceXml
                    local wrapper, warnings = MPTFencePreview.create(self, entry, fenceXml, definition, {
                        auxiliary = true,
                        runtimeKey = auxiliaryRuntimeKey,
                        segments = entry.husbandryFenceSegments,
                        parentNode = entry.sceneNode
                    })
                    if wrapper == nil then
                        summary.failed = summary.failed + 1
                        printError(string.format("[MPT] [%s] Husbandry fence could not be created: %s", entry.runtimeKey, table.concat(warnings or {}, "; ")))
                    else
                        summary.loaded = summary.loaded + 1
                        self.previewNodesByRuntimeKey[auxiliaryRuntimeKey] = wrapper
                        for _, warning in ipairs(warnings or {}) do
                            printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
                        end
                        print(string.format("[MPT] loaded husbandry fence with %d segments (%s)", #entry.husbandryFenceSegments, entry.runtimeKey))
                    end
                end
            end
        end
    end
    return summary
end

local function resolveFencePreviewEditContext(toolkit, entry, auxiliary)
    local runtimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, auxiliary)
    local wrapper = getIndexedPreview(toolkit, runtimeKey)
    if wrapper == nil or not entityExists(wrapper) then
        return nil, nil, nil, nil, "Fence preview is not loaded"
    end

    local definition, fenceXml, resolveError
    local options = {
        auxiliary = auxiliary,
        runtimeKey = runtimeKey,
        segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments,
        openedSeriesBreaks = not auxiliary and entry.fenceOpenedSeriesBreaks or nil
    }
    if auxiliary then
        definition = entry.husbandryFenceResolvedDefinition
        fenceXml = entry.husbandryFenceResolvedXmlFilename
        if definition == nil or string.isNilOrWhitespace(fenceXml) then
            local context = buildResolverContext(toolkit, entry, nil)
            local sceneXml = entry.sceneNode ~= nil and entityExists(entry.sceneNode) and getUserAttribute(entry.sceneNode, "xmlFilename") or nil
            local definitionEntry = not string.isNilOrWhitespace(sceneXml)
                and MPTPathResolver.createEntryForSourceFilename(entry, sceneXml)
                or entry
            local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml(definitionEntry, context)
            if resolvedPlaceableXml ~= nil then
                definition, fenceXml, resolveError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
                entry.husbandryFenceResolvedDefinition = definition
                entry.husbandryFenceResolvedXmlFilename = fenceXml
            else
                resolveError = placeableResolveError
            end
        end
    else
        definition = entry.resolvedDefinition
        fenceXml = entry.resolvedXmlFilename
        if definition == nil or string.isNilOrWhitespace(fenceXml) then
            definition, fenceXml = resolveEntryDefinition(toolkit, entry, nil, nil)
            entry.resolvedDefinition = definition
            entry.resolvedXmlFilename = fenceXml
        end
        if definition == nil then
            resolveError = "Fence XML or I3D could not be resolved"
        end
    end

    if definition == nil then
        return nil, nil, nil, nil, tostring(resolveError)
    end
    return wrapper, fenceXml, definition, options, nil
end

function ModPlaceableToolkit:scanHusbandryFenceAnchors()
    local repairs = {}
    local issues = {}
    local function addResolutionIssue(entry, message)
        table.insert(issues, {
            severity = "error",
            code = "HUSBANDRY_FENCE_ANCHOR_UNRESOLVED",
            message = tostring(message),
            uniqueId = entry.uniqueId,
            runtimeKey = entry.runtimeKey,
            entry = entry
        })
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        local status = entry.status or {}
        if entry.hasHusbandryFence
            and #(entry.husbandryFenceSegments or {}) > 0
            and not status.missingUniqueId
            and not status.duplicateUniqueId
            and not status.duplicateUniqueIdIdentity
            and not status.invalidFenceSegments
            and entry.sceneNode ~= nil
            and entityExists(entry.sceneNode) then
            local context = buildResolverContext(self, entry, nil)
            local sceneXml = getUserAttribute(entry.sceneNode, "xmlFilename")
            local definitionEntry = not string.isNilOrWhitespace(sceneXml)
                and MPTPathResolver.createEntryForSourceFilename(entry, sceneXml)
                or entry
            local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml(definitionEntry, context)
            if resolvedPlaceableXml ~= nil then
                local placeableDefinition, definitionError = MPTPathResolver.resolvePlaceableDefinition(resolvedPlaceableXml, context)
                local _, fenceXmlFilename, fenceResolveError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
                if placeableDefinition ~= nil and not string.isNilOrWhitespace(fenceXmlFilename) then
                    local expectedStart, expectedEnd, anchorError = MPTFencePreview.getHusbandryFenceAnchors(
                        entry.sceneNode,
                        placeableDefinition,
                        fenceXmlFilename
                    )
                    if expectedStart ~= nil and expectedEnd ~= nil then
                        local firstSegment = entry.husbandryFenceSegments[1]
                        local lastSegmentIndex = #entry.husbandryFenceSegments
                        local lastSegment = entry.husbandryFenceSegments[lastSegmentIndex]
                        local startMismatch = not MPTFencePreview.topologyPositionsMatch(firstSegment.start, expectedStart)
                        local endMismatch = not MPTFencePreview.topologyPositionsMatch(lastSegment["end"], expectedEnd)
                        if startMismatch or endMismatch then
                            local points = {}
                            if startMismatch then
                                table.insert(points, {
                                    afterSegmentIndex = 1,
                                    afterXmlPosition = firstSegment.start,
                                    xmlPosition = firstSegment.start,
                                    position = expectedStart
                                })
                            end
                            if endMismatch then
                                table.insert(points, {
                                    beforeSegmentIndex = lastSegmentIndex,
                                    beforeXmlPosition = lastSegment["end"],
                                    xmlPosition = lastSegment["end"],
                                    position = expectedEnd
                                })
                            end
                            table.insert(repairs, {
                                entry = entry,
                                startMismatch = startMismatch,
                                endMismatch = endMismatch,
                                currentStart = firstSegment.start,
                                currentEnd = lastSegment["end"],
                                expectedStart = expectedStart,
                                expectedEnd = expectedEnd,
                                group = {entry = entry, auxiliary = true, points = points}
                            })
                        end
                    else
                        addResolutionIssue(entry, "Husbandry fence building anchors could not be resolved: " .. tostring(anchorError))
                    end
                else
                    addResolutionIssue(entry, "Husbandry fence definition could not be resolved: " .. tostring(definitionError or fenceResolveError))
                end
            else
                addResolutionIssue(entry, "Husbandry placeable XML could not be resolved: " .. tostring(placeableResolveError))
            end
        end
    end
    return repairs, issues
end

function ModPlaceableToolkit:promptRepairHusbandryFenceAnchors(repairs)
    repairs = repairs or {}
    if #repairs == 0 then return false end
    local pointCount = 0
    local fenceGroups = {}
    for _, repair in ipairs(repairs) do
        pointCount = pointCount + #(repair.group.points or {})
        table.insert(fenceGroups, repair.group)
    end

    MPTDialog.showYesNo(
        "Correct husbandry fence anchors?",
        string.format(
            "Validation found %d husbandry fence endpoint(s) on %d placeable(s) that do not match the configured building anchors. Correct them now? A backup is created and the affected fence previews are rebuilt.",
            pointCount,
            #repairs
        ),
        function(yes)
            if not yes then return end
            local changes = self:collectUnsavedPreviewChanges()
            if hasPreviewChanges(changes) then
                self:setUIError("Husbandry fence anchor repair cancelled: save or discard the current preview changes, then run Validate Data again")
                return
            end

            local saved, result = MPTXmlTransaction.saveChanges(
                self,
                self.settings.placeablesConfigFilename,
                {},
                fenceGroups,
                {normalizeTransforms = false}
            )
            if not saved then
                self:setUIError("Husbandry fence anchor repair failed: " .. tostring(result))
                return
            end

            local selectedUniqueId = self.selectedPlaceableUniqueId
            self.syncingSelectionFromToolkit = true
            clearSelection()
            self.syncingSelectionFromToolkit = false
            local affectedEntries = {}
            for _, repair in ipairs(repairs) do
                table.insert(affectedEntries, {
                    uniqueId = repair.entry.uniqueId,
                    runtimeKey = repair.entry.runtimeKey
                })
                local auxiliaryRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(repair.entry.runtimeKey, true)
                MPTPreviewManager.deletePreviewNodesByRuntimeKey(auxiliaryRuntimeKey)
                self.previewNodesByRuntimeKey[auxiliaryRuntimeKey] = nil
            end
            self:loadPlaceablesCache({suppressUIRefresh = true})
            local entriesToReload = {}
            for _, identity in ipairs(affectedEntries) do
                local entry = not string.isNilOrWhitespace(identity.uniqueId) and self.placeablesByUniqueId[identity.uniqueId] or nil
                if entry == nil then entry = self.placeablesByRuntimeKey[identity.runtimeKey] end
                if entry ~= nil then table.insert(entriesToReload, entry) end
            end
            self:loadHusbandryFencePreviews(entriesToReload)
            MPTDebugRenderer.invalidate(self)
            if self.ui ~= nil then
                self.ui:refreshWidgets(true, true)
                if not string.isNilOrWhitespace(selectedUniqueId) then
                    self.ui:selectPlaceableByUniqueId(selectedUniqueId)
                end
            end
            self:setUIStatus(string.format(
                "Corrected %d husbandry fence endpoint(s); backup: %s",
                pointCount,
                tostring(result.backupFilename)
            ))
        end
    )
    return true
end

local function rebuildFencePreviewForEdit(toolkit, entry, wrapper, fenceXml, definition, options)
    options.rebuildControlPoints = true
    toolkit.rebuildingPreviews = true
    toolkit.syncingSelectionFromToolkit = true
    clearSelection()
    toolkit.syncingSelectionFromToolkit = false
    local callOk, rebuilt, result = pcall(MPTFencePreview.rebuildFromModel, entry, wrapper, fenceXml, definition, options)
    toolkit.rebuildingPreviews = false
    if not callOk then
        return false, rebuilt
    end
    return rebuilt, result
end

function ModPlaceableToolkit:closeTemporaryOpenedFenceSections()
    local closedCount = 0
    for _, entry in ipairs(self.placeablesCache or {}) do
        local openedBreaks = entry.fenceOpenedSeriesBreaks
        if openedBreaks ~= nil and next(openedBreaks) ~= nil then
            entry.fenceOpenedSeriesBreaks = nil
            local wrapper, fenceXml, definition, options = resolveFencePreviewEditContext(self, entry, false)
            if wrapper ~= nil then
                options.openedSeriesBreaks = nil
                local rebuilt, rebuildResult = rebuildFencePreviewForEdit(
                    self,
                    entry,
                    wrapper,
                    fenceXml,
                    definition,
                    options
                )
                if rebuilt then
                    closedCount = closedCount + 1
                else
                    entry.fenceOpenedSeriesBreaks = openedBreaks
                    printWarning(string.format(
                        "[MPT] Temporary opened fence section could not be closed: %s",
                        tostring(rebuildResult)
                    ))
                end
            else
                entry.fenceOpenedSeriesBreaks = openedBreaks
            end
        end
    end
    return closedCount
end

local function refreshSavedFenceGroups(toolkit, groups)
    for _, group in ipairs(groups or {}) do
        local liveEntry = toolkit.placeablesByRuntimeKey ~= nil and toolkit.placeablesByRuntimeKey[group.entry.runtimeKey] or nil
        local geometryCurrent = not group.rebuildControlPoints
            and MPTFencePreview.hasCurrentSavedGeometry(group.entry, group.auxiliary)
        if liveEntry == group.entry and not geometryCurrent then
            local wrapper, fenceXml, definition, options = resolveFencePreviewEditContext(toolkit, group.entry, group.auxiliary)
            if wrapper ~= nil then
                options.rebuildControlPoints = options.rebuildControlPoints or group.rebuildControlPoints == true
                if options.rebuildControlPoints then
                    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
                    local currentNode = selectedNode
                    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) do
                        if currentNode == wrapper then
                            toolkit.syncingSelectionFromToolkit = true
                            clearSelection()
                            toolkit.syncingSelectionFromToolkit = false
                            break
                        end
                        currentNode = getParent(currentNode)
                    end
                end
                local wasRebuildingPreviews = toolkit.rebuildingPreviews
                if options.rebuildControlPoints then toolkit.rebuildingPreviews = true end
                local rebuildCallOk, rebuilt, rebuildResult = pcall(
                    MPTFencePreview.rebuildFromModel,
                    group.entry,
                    wrapper,
                    fenceXml,
                    definition,
                    options
                )
                toolkit.rebuildingPreviews = wasRebuildingPreviews
                if not rebuildCallOk then
                    rebuildResult = rebuilt
                    rebuilt = false
                end
                if not rebuilt then
                    printWarning(string.format("[MPT] Saved fence preview could not be refreshed: %s", tostring(rebuildResult)))
                else
                    for _, warning in ipairs(rebuildResult or {}) do
                        printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
                    end
                end
            end
        end
    end
end

local function reloadFencePlaceableMergePreviews(toolkit, merges, includeSources)
    local cacheOk = toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    if not cacheOk then return false, "Merged fence cache could not be reloaded" end

    local uniqueIds = {}
    for _, merge in ipairs(merges or {}) do
        uniqueIds[merge.targetUniqueId] = true
        if includeSources then uniqueIds[merge.sourceUniqueId] = true end
    end
    for uniqueId in pairs(uniqueIds) do
        local entry = toolkit.placeablesByUniqueId[uniqueId]
        if entry == nil then
            return false, "Fence placeable could not be found after XML refresh: " .. tostring(uniqueId)
        end
        local existing = toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        if existing == nil or not entityExists(existing) then
            local recreated, recreateError = toolkit:recreateModPlaceableNodeFromConfig(entry)
            if not recreated then
                return false, string.format("Fence preview %s could not be rebuilt: %s", tostring(uniqueId), tostring(recreateError))
            end
        end
    end
    -- Cache reload remaps surviving nodes. Recreated fences register both keys directly.
    MPTDebugRenderer.invalidate(toolkit)
    if toolkit.ui ~= nil then toolkit.ui:refreshWidgets() end
    refreshViewport(true)
    return true, nil
end

local function finalizeFencePlaceableMerges(toolkit, merges, backupFilename)
    if #(merges or {}) == 0 then return true, nil end
    resetPreviewSelection(toolkit)
    local keys = {}
    for _, merge in ipairs(merges) do
        table.insert(keys, merge.targetRuntimeKey or "")
        table.insert(keys, merge.sourceRuntimeKey or "")
    end
    local deleted, deleteError = MPTPreviewManager.deletePreviewNodesByRuntimeKeys(keys)
    if not deleted then
        local restored, restoreError = MPTXmlTransaction.restoreBackup(backupFilename, toolkit.settings.placeablesConfigFilename)
        local reloadOk, reloadError = reloadFencePlaceableMergePreviews(toolkit, merges, true)
        return false, restored and string.format(
            "Fence preview deletion failed; map XML was restored: %s%s",
            tostring(deleteError),
            reloadOk and "" or "; preview restore failed: " .. tostring(reloadError)
        ) or string.format(
            "Fence preview deletion failed and XML rollback failed: %s; rollback: %s",
            tostring(deleteError),
            tostring(restoreError)
        )
    end

    local refreshed, refreshError = reloadFencePlaceableMergePreviews(toolkit, merges, false)
    if refreshed then return true, nil end

    local rollbackKeys = {}
    for _, merge in ipairs(merges) do
        local targetEntry = toolkit.placeablesByUniqueId ~= nil and toolkit.placeablesByUniqueId[merge.targetUniqueId] or nil
        if targetEntry ~= nil then
            table.insert(rollbackKeys, targetEntry.runtimeKey)
        end
    end
    MPTPreviewManager.deletePreviewNodesByRuntimeKeys(rollbackKeys)
    local restored, restoreError = MPTXmlTransaction.restoreBackup(backupFilename, toolkit.settings.placeablesConfigFilename)
    local restoredPreviews, restoredPreviewError = false, nil
    if restored then
        restoredPreviews, restoredPreviewError = reloadFencePlaceableMergePreviews(toolkit, merges, true)
    end
    if not restored then
        return false, string.format(
            "Merged fence preview refresh failed and XML rollback failed: %s; rollback: %s",
            tostring(refreshError),
            tostring(restoreError)
        )
    end
    return false, string.format(
        "Merged fence preview refresh failed; map XML was restored: %s%s",
        tostring(refreshError),
        restoredPreviews and "" or "; preview restore failed: " .. tostring(restoredPreviewError)
    )
end

local function captureFenceSaveSelection(toolkit)
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 or not entityExists(selectedNode) then
        return nil
    end
    local selectedSeries = M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))
    local selectedPoint = M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
    local selectedGate = M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
    if not selectedSeries and not selectedPoint and not selectedGate then return nil end
    local variantRuntimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(variantRuntimeKey) then return nil end
    local entryRuntimeKey, auxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(variantRuntimeKey)
    local selectedEntry = toolkit.placeablesByRuntimeKey[entryRuntimeKey]
    if selectedEntry == nil then
        return nil
    end
    local selection = {
        kind = selectedPoint and "point" or (selectedGate and "gate" or "series"),
        node = selectedNode,
        entryRuntimeKey = entryRuntimeKey,
        entryUniqueId = selectedEntry.uniqueId,
        variantRuntimeKey = variantRuntimeKey,
        auxiliary = auxiliary
    }
    if selectedPoint then
        selection.pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
        selection.beforeSegmentIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSegmentBefore"))
        selection.afterSegmentIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSegmentAfter"))
        if selection.pointIndex == nil then return nil end
    elseif selectedGate then
        selection.gateSegmentIndex = tonumber(getUserAttribute(selectedNode, "mptFenceGateSegment"))
        if selection.gateSegmentIndex == nil then return nil end
    else
        selection.seriesIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSeriesIndex"))
        selection.seriesKey = getUserAttribute(selectedNode, "mptFenceSeriesKey")
        if selection.seriesIndex == nil then return nil end
    end
    return selection
end

local function capturePlaceableRootSaveSelection(toolkit, entry, selectedNode)
    if entry == nil or selectedNode == nil or selectedNode == 0 or not entityExists(selectedNode) then
        return nil
    end
    local variantRuntimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local auxiliary = MPTPreviewManager.isHusbandryFenceRuntimeKey(variantRuntimeKey)
        and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
    local placeableNode = entry.isPreplaced and entry.sceneNode
        or (toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[entry.runtimeKey] or nil)
    if auxiliary then
        placeableNode = toolkit.previewNodesByRuntimeKey[variantRuntimeKey]
    end
    if placeableNode == nil or placeableNode == 0 or selectedNode ~= placeableNode then
        return nil
    end
    return {
        uniqueId = entry.uniqueId,
        runtimeKey = entry.runtimeKey,
        auxiliary = auxiliary
    }
end

local function restorePlaceableRootSaveSelection(toolkit, selection)
    if selection == nil then return false end
    local entry = toolkit.placeablesByUniqueId ~= nil and not string.isNilOrWhitespace(selection.uniqueId)
        and toolkit.placeablesByUniqueId[selection.uniqueId]
        or nil
    entry = entry or (toolkit.placeablesByRuntimeKey ~= nil and toolkit.placeablesByRuntimeKey[selection.runtimeKey] or nil)
    if entry == nil then return false end
    local node = entry.isPreplaced and entry.sceneNode
        or (toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[entry.runtimeKey] or nil)
    if selection.auxiliary then
        node = toolkit.previewNodesByRuntimeKey[MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, true)]
    end
    if node == nil or node == 0 or not entityExists(node) then return false end
    if toolkit.ui ~= nil then toolkit.ui:selectFromScenegraph(entry.runtimeKey) end
    toolkit:selectScenegraphNodeFromUI(node, true)
    return true
end

local function restoreFenceSaveSelection(toolkit, selection)
    if selection == nil then return false end
    local entry = toolkit.placeablesByUniqueId ~= nil and not string.isNilOrWhitespace(selection.entryUniqueId)
        and toolkit.placeablesByUniqueId[selection.entryUniqueId]
        or nil
    entry = entry or (toolkit.placeablesByRuntimeKey ~= nil
        and toolkit.placeablesByRuntimeKey[selection.entryRuntimeKey]
        or nil)
    if entry ~= nil then
        selection.entryRuntimeKey = entry.runtimeKey
        selection.variantRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, selection.auxiliary)
    end
    local points = entry ~= nil
        and (selection.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints)
        or nil
    if selection.kind == "point" then
        local point = MPTFencePreview.findControlPointBySegmentSides(
            points, selection.beforeSegmentIndex, selection.afterSegmentIndex
        )
        local pointNode = point ~= nil and point.node or nil
        if pointNode == nil or pointNode == 0 or not entityExists(pointNode) then
            printWarning(string.format(
                "[MPT] Saved fence-point selection could not be restored: %s / %s",
                tostring(selection.variantRuntimeKey),
                tostring(selection.pointIndex)
            ))
            return false
        end
        if getNumSelected() == 1 and getSelection(0) == pointNode then
            toolkit:queueScenegraphNodeSelection(pointNode)
        else
            selectFenceControlPoint(toolkit, entry, point)
            print(string.format(
                "[MPT] Restored fence-point selection: %s / %s",
                tostring(selection.variantRuntimeKey),
                tostring(point.name)
            ))
        end
        return true, not selection.removedSegment and {entry = entry, point = point} or nil
    end
    if selection.kind == "gate" then
        local _, gateNode = MPTFencePreview.resolveGateSelection(points, selection.gateSegmentIndex)
        if gateNode == nil or gateNode == 0 or not entityExists(gateNode) then
            printWarning(string.format(
                "[MPT] Saved fence-gate selection could not be restored: %s / %s",
                tostring(selection.variantRuntimeKey),
                tostring(selection.gateSegmentIndex)
            ))
            return false
        end
        if toolkit.ui ~= nil then
            toolkit.ui:selectFromScenegraph(
                selection.entryRuntimeKey,
                nil,
                nil,
                nil,
                selection.gateSegmentIndex
            )
        end
        toolkit:selectScenegraphNodeFromUI(gateNode, true)
        print(string.format(
            "[MPT] Restored fence-gate selection: %s / gate_%03d",
            tostring(selection.variantRuntimeKey),
            selection.gateSegmentIndex
        ))
        return true, {entry = entry, gateSegmentIndex = selection.gateSegmentIndex}
    end
    local seriesEntry, exactSeries
    if points ~= nil and points.series ~= nil then
        if selection.seriesKey == nil then
            seriesEntry = points.series[selection.seriesIndex]
        else
            local selectedSegments, selectedCount = {}, 0
            for segmentText in tostring(selection.seriesKey):gmatch("[^:]+") do
                local segmentIndex = tonumber(segmentText)
                if segmentIndex ~= nil then
                    selectedSegments[segmentIndex] = true
                    selectedCount = selectedCount + 1
                end
            end
            local overlaps = 0
            for _, candidate in ipairs(points.series) do
                local matching = 0
                for _, segmentIndex in ipairs(candidate.segmentIndices) do
                    if selectedSegments[segmentIndex] then matching = matching + 1 end
                end
                if matching > 0 then
                    overlaps = overlaps + 1
                    seriesEntry = candidate
                    exactSeries = matching == selectedCount and matching == #candidate.segmentIndices
                end
            end
            if overlaps ~= 1 then seriesEntry = nil end
        end
    end
    local seriesNode = seriesEntry ~= nil and seriesEntry.node or nil
    if seriesNode == nil or seriesNode == 0 or not entityExists(seriesNode) then
        printWarning(string.format(
            "[MPT] Saved fence-series selection could not be restored: %s / %s",
            tostring(selection.variantRuntimeKey),
            tostring(selection.seriesIndex)
        ))
        return false
    end
    if toolkit.ui ~= nil then
        toolkit.ui:selectFromScenegraph(
            selection.entryRuntimeKey,
            nil,
            nil,
            nil,
            nil,
            seriesEntry.index
        )
    end
    toolkit:selectScenegraphNodeFromUI(seriesNode, true)
    print(string.format(
        "[MPT] Restored fence-series selection: %s / fenceSeries_%03d",
        tostring(selection.variantRuntimeKey),
        seriesEntry.index
    ))
    return true, exactSeries and not selection.removedSegment and {entry = entry, series = seriesEntry} or nil
end

local function mapFenceSelectionSegments(selection, map)
    local function mapExisting(index)
        if index == nil then return nil end
        local mapped = map(index)
        if mapped == nil then selection.removedSegment = true end
        return mapped
    end
    selection.beforeSegmentIndex = mapExisting(selection.beforeSegmentIndex)
    selection.afterSegmentIndex = mapExisting(selection.afterSegmentIndex)
    selection.gateSegmentIndex = mapExisting(selection.gateSegmentIndex)
    if not string.isNilOrWhitespace(selection.seriesKey) then
        local parts = {}
        for segmentText in tostring(selection.seriesKey):gmatch("[^:]+") do
            local index = mapExisting(tonumber(segmentText))
            if index ~= nil then table.insert(parts, tostring(index)) end
        end
        selection.seriesKey = table.concat(parts, ":")
    end
end

local function remapFenceSaveSelectionForPlaceableMerges(selection, merges)
    if selection == nil then return end
    local function shiftSegmentReferences(merge, offset)
        mapFenceSelectionSegments(selection, function(index)
            if index == nil then return nil end
            local shifted = index + offset
            if merge.newIndexByOld ~= nil then return merge.newIndexByOld[shifted] end
            return shifted
        end)
    end
    for _, merge in ipairs(merges or {}) do
        if selection.entryUniqueId == merge.sourceUniqueId then
            selection.entryUniqueId = merge.targetUniqueId
            selection.entryRuntimeKey = merge.targetRuntimeKey
            selection.variantRuntimeKey = merge.targetRuntimeKey
            shiftSegmentReferences(merge, merge.sourcePlacement == "append" and (merge.targetSegmentCount or 0) or 0)
            return
        elseif selection.entryUniqueId == merge.targetUniqueId then
            selection.entryRuntimeKey = merge.targetRuntimeKey
            selection.variantRuntimeKey = merge.targetRuntimeKey
            shiftSegmentReferences(merge, merge.sourcePlacement == "prepend" and (merge.sourceSegmentCount or 0) or 0)
            return
        end
    end
end

local function remapSavedFenceSelection(selection, group, order)
    if selection == nil then return end
    local sameEntry = selection.entryUniqueId ~= nil and selection.entryUniqueId == group.entry.uniqueId
        or selection.entryRuntimeKey == group.entry.runtimeKey
    if not sameEntry or selection.auxiliary ~= (group.auxiliary == true) then return end
    mapFenceSelectionSegments(selection, function(originalIndex)
        if originalIndex == nil then return nil end
        local index = originalIndex
        for _, removal in ipairs(group.segmentRemovals or {}) do
            if removal.segmentIndex == originalIndex then return nil end
            if removal.segmentIndex < originalIndex then index = index - 1 end
        end
        if order ~= nil then return order.newIndexByOld[index] end
        return index
    end)
end

local function sanitizeFenceWrapperTransform(wrapper, auxiliary, restoreLocal)
    local reset, warning = MPTFencePreview.sanitizeWrapperTransform(wrapper, auxiliary, restoreLocal)
    if reset and not string.isNilOrWhitespace(warning) then
        printWarning("[MPT] " .. tostring(warning))
    end
    return reset
end

local function resetFenceControlPointTilts(entry, auxiliary)
    local pointResetCount = MPTFencePreview.resetControlPointTilts(entry, auxiliary)
    if pointResetCount > 0 then
        printWarning(string.format(
            "[MPT] Reset unsupported X/Z rotation on %d fence control point(s)",
            pointResetCount
        ))
    end
    local gateResetCount = MPTFencePreview.resetGateTilts(entry, auxiliary)
    if gateResetCount > 0 then
        printWarning(string.format(
            "[MPT] Reset unsupported rotation or scale on %d complete gate(s)",
            gateResetCount
        ))
    end
    return pointResetCount + gateResetCount
end

local function prepareFenceTransform(entry, wrapper, auxiliary, restoreLocal)
    sanitizeFenceWrapperTransform(wrapper, auxiliary, restoreLocal)
    MPTFencePreview.sanitizeSeriesTransforms(entry, auxiliary)
    resetFenceControlPointTilts(entry, auxiliary)
    MPTFencePreview.resetLockedControlPoints(entry, wrapper, auxiliary)
    return MPTFencePreview.getWholeFenceMove(entry, wrapper, auxiliary)
end

local function closeFenceBreaks(toolkit, entry, wrapper, fenceXml, definition, options, links)
    local previous = entry.fenceOpenedSeriesBreaks
    local remaining = {}
    for key, enabled in pairs(previous) do
        if not links[key] then remaining[key] = enabled end
    end
    options.openedSeriesBreaks = next(remaining) ~= nil and remaining or nil
    local rebuilt, result = rebuildFencePreviewForEdit(toolkit, entry, wrapper, fenceXml, definition, options)
    if not rebuilt then
        options.openedSeriesBreaks = previous
        pcall(MPTFencePreview.rebuildFromModel, entry, wrapper, fenceXml, definition, options)
        return false, result
    end
    entry.fenceOpenedSeriesBreaks = options.openedSeriesBreaks
    return true
end

-- A save without edits has no XML transaction to rebuild the closed joint.
-- Return nil when there is nothing in scope, otherwise report the rebuild result.
closeUnchangedFenceOpenings = function(toolkit, selectedEntry, seriesIndex)
    local entries = selectedEntry and {selectedEntry} or toolkit.placeablesCache or {}
    local count = 0
    for _, entry in ipairs(entries) do
        local links = entry.fenceOpenedSeriesBreaks
        if links and seriesIndex then
            local series = entry.fenceControlPoints.series[seriesIndex]
            local key = series and series.openedBreakKey
            links = key and links[key] and {[key] = true} or nil
        end
        if links and next(links) then
            local wrapper, xml, definition, options, reason = resolveFencePreviewEditContext(toolkit, entry, false)
            if not wrapper then
                toolkit:setUIError("Close fence section failed: " .. tostring(reason))
                return false
            end
            local selection = captureFenceSaveSelection(toolkit)
            local previous = {}
            for i = 0, getNumSelected() - 1 do table.insert(previous, getSelection(i)) end
            local ok, result = closeFenceBreaks(toolkit, entry, wrapper, xml, definition, options, links)
            if toolkit.ui then toolkit.ui:refreshEntry(entry, true) end
            if selection and selection.variantRuntimeKey == entry.runtimeKey then
                restoreFenceSaveSelection(toolkit, selection)
            else
                for _, node in ipairs(previous) do
                    if entityExists(node) then addSelection(node) end
                end
            end
            if not ok then
                toolkit:setUIError("Close fence section failed: " .. tostring(result))
                return false
            end
            for _ in pairs(links) do count = count + 1 end
        end
    end
    if count == 0 then return nil end
    toolkit:setUIStatus(string.format("Closed %d temporary fence opening(s); XML is unchanged", count))
    refreshViewport(true)
    return true
end

-- A snap back to the original XML coordinates leaves no transaction to
-- reconcile the topology. Only close links actually matched by the join pass.
local function reconcileSnappedOpenings(toolkit, entry, wrapper, fenceXml, definition, options)
    if options.joinedLinks == nil then return true end
    for key in pairs(options.joinedLinks) do
        if options.openedSeriesBreaks[key] then
            if #MPTFencePreview.getPendingXmlPoints(entry, false) > 0 then return true end
            local selection = captureFenceSaveSelection(toolkit)
            local ok, reason = closeFenceBreaks(toolkit, entry, wrapper, fenceXml, definition, options, options.joinedLinks)
            if toolkit.ui ~= nil then toolkit.ui:refreshEntry(entry, true) end
            restoreFenceSaveSelection(toolkit, selection)
            return ok, reason
        end
    end
    return true
end

function ModPlaceableToolkit:updateSelectedFencePreviewFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local selectedPoint = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
    local selectedFence = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
    local selectedGate = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
    local selectedSeries = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))
    if not selectedPoint and not selectedFence and not selectedGate and not selectedSeries then
        self:setUIStatus("Select one fence or fence control point first")
        return false
    end

    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local entryRuntimeKey, isAuxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
    local entry = self.placeablesByRuntimeKey[entryRuntimeKey]
    if entry == nil then
        self:setUIError("Fence entry could not be found")
        return false
    end

    local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, entry, isAuxiliary)
    if wrapper == nil then
        local message = "Fence preview update failed: " .. tostring(resolveError)
        if isAuxiliary or resolveError == "Fence preview is not loaded" then
            self:setUIError(message)
        else
            self:setUIStatusSilent(message)
        end
        return false
    end

    options.selectionNode = selectedNode
    local transformSelection = (self.autoFenceTransformUpdating or selectedGate) and captureFenceSaveSelection(self) or nil
    -- Sample world positions only after removing unsupported tilt and scale.
    local editedTransform = self.autoFenceTransformUpdating and getFenceTransformSnapshot(selectedNode) or nil
    -- On Tab GE commits rounded field values, even below the normal movement threshold.
    local wrapperEdit = self.autoFenceTransformUpdating and isAuxiliary and selectedNode == wrapper
    local wholeFenceMove, wholeFenceMoveError = prepareFenceTransform(entry, wrapper, isAuxiliary, wrapperEdit)
    if wholeFenceMoveError ~= nil then
        self:setUIError("Fence preview update failed: " .. tostring(wholeFenceMoveError))
        return false
    end
    -- A rejected local edit of the stall fence has no point movement to adopt.
    -- Resampling the rebuilt gate here can round its precise endpoints to millimetres.
    if wrapperEdit and wholeFenceMove == nil then
        self:queueScenegraphNodeSelection(wrapper, 1)
        self:setUIStatus("Stall fence transform restored; XML is unchanged")
        return true
    end
    if selectedSeries then
        local selectedSeriesIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSeriesIndex"))
        local movedPoints = MPTFencePreview.getMovedScenePoints(entry, isAuxiliary)
        local filteredMovedPoints = {}
        for _, moved in ipairs(movedPoints) do
            if moved.point.seriesIndex == selectedSeriesIndex then
                table.insert(filteredMovedPoints, moved)
            end
        end
        options.seriesIndex = selectedSeriesIndex
        options.movedPoints = filteredMovedPoints
    elseif selectedGate then
        local selectedGateSegment = tonumber(getUserAttribute(selectedNode, "mptFenceGateSegment"))
        local movedPoints = MPTFencePreview.getMovedScenePoints(entry, isAuxiliary)
        local filteredMovedPoints = {}
        for _, moved in ipairs(movedPoints) do
            if moved.point.gateSegmentIndex == selectedGateSegment then
                options.seriesIndex = options.seriesIndex or moved.point.seriesIndex
                table.insert(filteredMovedPoints, moved)
            end
        end
        options.movedPoints = filteredMovedPoints
    end
    local ok, result, changedPointCount, previewJoinedCount, previewFilledSegmentCount, previewRemovedSegmentCount
    if wholeFenceMove ~= nil then
        ok, result, changedPointCount = MPTFencePreview.adoptWholeFenceMove(
            self,
            entry,
            wrapper,
            fenceXml,
            definition,
            options,
            wholeFenceMove
        )
        if ok then
            local rebuilt, rebuildResult = MPTFencePreview.rebuildFromModel(entry, wrapper, fenceXml, definition, options)
            if not rebuilt then
                ok, result = false, rebuildResult
            else
                for _, warning in ipairs(rebuildResult or {}) do
                    table.insert(result, warning)
                end
            end
        end
    elseif selectedPoint then
        ok, result, changedPointCount, previewJoinedCount, previewFilledSegmentCount, previewRemovedSegmentCount = MPTFencePreview.updateSelectedPoint(self, entry, wrapper, fenceXml, definition, options)
    else
        ok, result, changedPointCount, previewJoinedCount, previewFilledSegmentCount, previewRemovedSegmentCount = MPTFencePreview.adoptMovedPoints(self, entry, wrapper, fenceXml, definition, options)
    end
    if ok then
        local closed, reason = reconcileSnappedOpenings(self, entry, wrapper, fenceXml, definition, options)
        if not closed then ok, result = false, reason end
    end
    if not ok then
        self:setUIError("Fence preview update failed: " .. tostring(result))
        return false
    end
    local gateCrossingWarning = nil
    for _, warning in ipairs(result or {}) do
        printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
        if string.startsWith(warning, "Blocked crossing over adjacent gate segment") then
            gateCrossingWarning = warning
        end
    end
    if self.ui ~= nil then self.ui:refreshFenceNodeReferences(entry, isAuxiliary) end
    if selectedGate then
        -- A rebuild replaces the gate node even if a rejected edit left the model unchanged.
        restoreFenceSaveSelection(self, transformSelection)
    elseif self.autoFenceTransformUpdating then
        if entityExists(selectedNode) then
            -- Adoption can reanchor a section or point after transform preparation.
            -- Refresh the final local values before GE commits the old field on Enter or blur.
            if editedTransform ~= getFenceTransformSnapshot(selectedNode) then
                self:queueScenegraphNodeSelection(selectedNode, 1)
            elseif getNumSelected() ~= 1 or getSelection(0) ~= selectedNode then
                self:queueScenegraphNodeSelection(selectedNode)
            end
        else
            restoreFenceSaveSelection(self, transformSelection)
        end
    end
    if gateCrossingWarning ~= nil then
        self:setUIStatus("Warning: " .. gateCrossingWarning)
    elseif (previewRemovedSegmentCount or 0) > 0 then
        self:setUIStatus(string.format(
            "Fence preview removed %d collapsed segment(s) between adjacent gates; XML is unchanged",
            previewRemovedSegmentCount
        ))
    elseif (previewFilledSegmentCount or 0) > 0 then
        self:setUIStatus(string.format(
            "Fence preview added %d pending segment(s) between separated adjacent gates; XML is unchanged",
            previewFilledSegmentCount
        ))
    elseif (previewJoinedCount or 0) > 0 then
        self:setUIStatus(string.format(
            "Fence preview snapped %d moved end-to-start connection(s) horizontally; XML is unchanged",
            previewJoinedCount
        ))
    else
        self:setUIStatus(string.format("Fence preview updated from %d moved point(s); XML is unchanged", changedPointCount or 0))
    end
    return true
end

local function savePendingEntryChanges(toolkit, entry, errorPrefix)
    local changes = toolkit:collectUnsavedPreviewChanges(entry.runtimeKey)
    if not needsPreviewSave(changes) then return true, nil end
    local saved, result = toolkit:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
    if not saved then
        toolkit:setUIError(errorPrefix .. tostring(result))
        return false
    end
    return true, result
end

local function resolveSelectedFenceEntry(toolkit, selectedNode)
    local pointRuntimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local entryRuntimeKey, auxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(pointRuntimeKey)
    local entry = not string.isNilOrWhitespace(entryRuntimeKey)
        and toolkit.placeablesByRuntimeKey[entryRuntimeKey]
        or nil
    if entry == nil then
        toolkit:setUIError("Fence entry could not be found")
        return nil
    end

    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    return entry, entryRuntimeKey, auxiliary, points
end

function ModPlaceableToolkit:editSelectedFencePointFromUI(operation)
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local selectedPoint = selectedNode ~= nil and selectedNode ~= 0
        and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
    local selectedGate = selectedNode ~= nil and selectedNode ~= 0
        and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
    local selectedSeries = selectedNode ~= nil and selectedNode ~= 0
        and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))
    if selectedNode == nil or selectedNode == 0
        or operation == "insert" and not selectedPoint and not selectedGate
        or operation == "delete" and not selectedPoint and not selectedGate and not selectedSeries then
        self:setUIError(operation == "insert"
            and "Select one editable fence control point or gate first"
            or "Select one fence point, gate or fence section first")
        return false
    end

    local entry, entryRuntimeKey, auxiliary, points = resolveSelectedFenceEntry(self, selectedNode)
    if entry == nil then return false end
    local gateSegmentIndex = selectedGate and tonumber(getUserAttribute(selectedNode, "mptFenceGateSegment")) or nil
    local pointIndex = selectedPoint and tonumber(getUserAttribute(selectedNode, "mptFencePointIndex")) or nil
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if selectedPoint and (point == nil or point.node ~= selectedNode) then
        self:setUIError("Selected fence point no longer matches the loaded preview; reload XML data")
        return false
    end

    local insertSegmentIndex = nil
    if operation == "insert" and selectedGate then
        point, insertSegmentIndex = MPTFencePreview.findGateInsertionPoint(points, gateSegmentIndex)
        if point == nil then
            self:setUIError("Selected gate has no adjacent normal fence segment that can be split")
            return false
        end
    end
    local seriesIndex = selectedSeries and tonumber(getUserAttribute(selectedNode, "mptFenceSeriesIndex")) or nil
    local selectedSeriesEntry = seriesIndex ~= nil and points ~= nil and points.series ~= nil
        and points.series[seriesIndex]
        or nil
    if MPTFenceSegmentEditor.shouldDeleteFencePlaceable(entry, auxiliary, operation) then
        self.selectedPlaceableUniqueId = entry.uniqueId
        self.selectedPlaceableRuntimeKey = entryRuntimeKey
        print(string.format(
            "[MPT] deleting fence placeable '%s' because its last fence element was selected",
            tostring(entry.uniqueId)
        ))
        return self:deleteSelectedPlaceableFromUI({
            entry = entry,
            skipConfirmation = true
        })
    end

    local saveOk, saveResult = savePendingEntryChanges(self, entry, "Fence changes could not be saved before the structure edit: ")
    if not saveOk then return false end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        if target == nil then
            self:setUIError("Fence was saved, but the selected element changed; select it again before editing")
            return false
        end
        entry = target.entry
        entryRuntimeKey = entry.runtimeKey
        points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
        point = target.point
        gateSegmentIndex = target.gateSegmentIndex
        selectedSeriesEntry = target.series
        if selectedGate and operation == "insert" then
            point, insertSegmentIndex = MPTFencePreview.findGateInsertionPoint(points, gateSegmentIndex)
            if point == nil then
                self:setUIError("Fence was saved, but the selected gate no longer has an adjacent fence segment")
                return false
            end
        end
    end

    local filename = self.settings.placeablesConfigFilename
    local plan, analyzeError
    if operation == "delete" and selectedGate then
        plan, analyzeError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, entry, auxiliary, {gateSegmentIndex}, "gate"
        )
    elseif operation == "delete" and selectedSeries then
        plan, analyzeError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename,
            entry,
            auxiliary,
            selectedSeriesEntry ~= nil and selectedSeriesEntry.segmentIndices or {},
            "section"
        )
    else
        plan, analyzeError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            auxiliary,
            point,
            operation,
            insertSegmentIndex
        )
    end
    if plan == nil then
        self:setUIError("Fence segment edit failed: " .. tostring(analyzeError))
        return false
    end
    local edited, result = MPTFenceSegmentEditor.execute(self, plan)
    if not edited then
        self:setUIError("Fence segment edit failed: " .. tostring(result))
        return false
    end

    self.selectedPlaceableUniqueId = entry.uniqueId
    self.selectedPlaceableRuntimeKey = entryRuntimeKey
    if auxiliary then
        entry.husbandryFenceSegments = result.segments
    else
        entry.fenceSegments = result.segments
    end
    local refreshedEntry = entry

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
        self,
        refreshedEntry,
        auxiliary
    )
    if wrapper == nil then
        self:setUIError("Fence XML was edited, but its preview could not be resolved: " .. tostring(resolveError))
        return false
    end
    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(
        self,
        refreshedEntry,
        wrapper,
        fenceXml,
        definition,
        rebuildOptions
    )
    if not rebuilt then
        self:setUIError("Fence XML was edited, but its preview could not be rebuilt: " .. tostring(rebuildResult))
        return false
    end
    for _, warning in ipairs(rebuildResult or {}) do
        printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
    end

    local refreshedPoints = refreshedEntry ~= nil
        and (auxiliary and refreshedEntry.husbandryFenceControlPoints or refreshedEntry.fenceControlPoints)
        or nil
    local refreshedPoint = refreshedPoints ~= nil
        and MPTFencePreview.findControlPointBySegmentSides(
            refreshedPoints,
            result.selectionBeforeSegmentIndex,
            result.selectionAfterSegmentIndex
        )
        or nil
    refreshedPoint = refreshedPoint or (refreshedPoints ~= nil
        and MPTFencePreview.findControlPointByPosition(refreshedPoints, result.selectionPosition)
        or nil)
    local selectionPointIndex = refreshedPoint ~= nil and refreshedPoint.index
        or (refreshedPoints ~= nil and math.min(result.selectionPointIndex, #refreshedPoints)
        or result.selectionPointIndex)
    refreshedPoint = refreshedPoint or (refreshedPoints ~= nil and refreshedPoints[selectionPointIndex] or nil)

    local selectionRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entryRuntimeKey, auxiliary)
    local selectedGateSegmentIndex = nil
    local selectedGateNode = nil
    local selectedSeries = nil
    if plan.selectionKind ~= nil and result.selectionSegmentIndex ~= nil and refreshedPoints ~= nil then
        selectedGateSegmentIndex, selectedGateNode = MPTFencePreview.resolveGateSelection(
            refreshedPoints,
            result.selectionSegmentIndex
        )
        if selectedGateNode == nil or selectedGateNode == 0 or not entityExists(selectedGateNode) then
            selectedGateSegmentIndex = nil
            selectedGateNode = nil
            selectedSeries = refreshedPoints.segmentSeries ~= nil
                and refreshedPoints.segmentSeries[result.selectionSegmentIndex]
                or nil
        end
    end
    if selectedGateNode == nil and (plan.selectionKind == nil or plan.selectionKind == "gate") then
        local fallbackGateSegmentIndex, fallbackGateNode = MPTFencePreview.resolveGateSelection(
            refreshedPoints,
            nil,
            refreshedPoint
        )
        if fallbackGateNode ~= nil then
            selectedGateSegmentIndex = fallbackGateSegmentIndex
            selectedGateNode = fallbackGateNode
            selectedSeries = nil
        end
    end

    local selectedNode = selectedGateNode
    if selectedNode == nil and selectedSeries ~= nil
        and selectedSeries.node ~= nil and entityExists(selectedSeries.node) then
        selectedNode = selectedSeries.node
    end
    if selectedNode == nil and refreshedPoint ~= nil
        and refreshedPoint.node ~= nil and entityExists(refreshedPoint.node) then
        selectedNode = refreshedPoint.node
    end

    if self.ui ~= nil then
        self.ui.selectedRuntimeKey = entryRuntimeKey
        self.ui.selectedFencePointRuntimeKey = selectedGateSegmentIndex == nil and selectedSeries == nil
            and selectionRuntimeKey or nil
        self.ui.selectedFencePointIndex = selectedGateSegmentIndex == nil and selectedSeries == nil
            and selectionPointIndex or nil
        self.ui.selectedFenceGateRuntimeKey = selectedGateSegmentIndex ~= nil and entryRuntimeKey or nil
        self.ui.selectedFenceGateSegmentIndex = selectedGateSegmentIndex
        self.ui.selectedFenceSeriesRuntimeKey = selectedSeries ~= nil and entryRuntimeKey or nil
        self.ui.selectedFenceSeriesIndex = selectedSeries ~= nil and selectedSeries.index or nil
        self.ui:refreshEntry(refreshedEntry, true)
    end
    if selectedNode ~= nil then
        if self.ui ~= nil then
            self.ui:selectFromScenegraph(
                entryRuntimeKey,
                selectedGateSegmentIndex == nil and selectedSeries == nil and selectionRuntimeKey or nil,
                selectedGateSegmentIndex == nil and selectedSeries == nil and selectionPointIndex or nil,
                nil,
                selectedGateSegmentIndex,
                selectedSeries ~= nil and selectedSeries.index or nil
            )
        end
        self:selectScenegraphNodeFromUI(selectedNode, true)
    end

    local action = operation == "insert" and ("inserted at " .. tostring(plan.pointKind) .. " point")
        or plan.deletionMode == "startRemove" and plan.coordinateUpdates ~= nil
            and "deleted at start point; neighbouring gate and its inner connection moved rigidly"
        or plan.deletionMode == "endRemove" and plan.coordinateUpdates ~= nil
            and "deleted at end point; neighbouring gate and its inner connection moved rigidly"
        or plan.deletionMode == "startRemove"
            and "deleted at start point; neighbouring joint moved to deleted segment's start position"
        or plan.deletionMode == "endRemove"
            and "deleted at end point; neighbouring joint moved to deleted segment's end position"
        or plan.selectionKind ~= nil and ("deleted selected " .. tostring(plan.selectionKind))
        or ("deleted at " .. tostring(plan.pointKind) .. " point")
    self:setUIStatus(string.format(
        "Fence segment %s; %d segment(s); backup: %s",
        action,
        result.segmentCount,
        tostring(result.backupFilename)
    ))
    print(string.format(
        "[MPT] Partially rebuilt fence preview '%s'; other previews were retained",
        MPTPreviewManager.getFencePreviewRuntimeKey(entryRuntimeKey, auxiliary)
    ))
    return true
end

function ModPlaceableToolkit:insertNewFenceSeriesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 then
        self:setUIError("Select one loaded normal fence element first")
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError("New fence sections can only be inserted into a loaded normal fence")
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    if entry == nil or not entry.isFence then
        self:setUIError("Selected element does not belong to a normal fence")
        return false
    end
    local uniqueId = entry.uniqueId
    local saveOk, saveResult = savePendingEntryChanges(self, entry, "Fence changes could not be saved before inserting a section: ")
    if not saveOk then return false end
    if saveResult ~= nil then
        local merges = saveResult.fencePlaceableMerges or {}
        for _, merge in ipairs(merges) do
            if merge.sourceUniqueId == uniqueId then
                uniqueId = merge.targetUniqueId
                break
            end
        end
        if not string.isNilOrWhitespace(uniqueId) then
            entry = self.placeablesByUniqueId[uniqueId]
        elseif #merges == 0 then
            entry = self.placeablesByRuntimeKey[runtimeKey]
        else
            entry = nil
        end
        if entry == nil or not entry.isFence then
            self:setUIError("Fence was saved, but its refreshed cache entry could not be found")
            return false
        end
    end

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(self, entry, false)
    if wrapper == nil then
        self:setUIError("Fence preview could not be resolved: " .. tostring(resolveError))
        return false
    end
    local segmentInfo, segmentError = MPTFencePreview.getDefaultSegmentInfo(fenceXml)
    if segmentInfo == nil then
        self:setUIError("Fence section insertion failed: " .. tostring(segmentError))
        return false
    end
    local x, y, z = MPTPlaceableCreator.getTerrainSpawnPosition()
    local startPosition = M79Utils.fmtPos(x, y, z)
    local endPosition = M79Utils.fmtPos(x + segmentInfo.panelLength, y, z)
    local plan, planError = MPTFenceSegmentEditor.analyzeAddSeries(
        self.settings.placeablesConfigFilename,
        entry,
        segmentInfo.id,
        startPosition,
        endPosition
    )
    if plan == nil then
        self:setUIError("Fence section insertion failed: " .. tostring(planError))
        return false
    end
    local inserted, result = MPTFenceSegmentEditor.execute(self, plan)
    if not inserted then
        self:setUIError("Fence section insertion failed: " .. tostring(result))
        return false
    end
    entry.fenceSegments = result.segments
    rebuildOptions.segments = result.segments
    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(self, entry, wrapper, fenceXml, definition, rebuildOptions)
    if not rebuilt then
        self:setUIError("Fence section was inserted, but its preview could not be rebuilt: " .. tostring(rebuildResult))
        return false
    end
    entry.status.previewLoaded = true
    entry.sceneNode = wrapper
    self.previewNodesByRuntimeKey[entry.runtimeKey] = wrapper
    self:refreshPreviewNodeIndex()
    MPTPreviewManager.hideAuxiliaryNodes(wrapper)
    local points = entry.fenceControlPoints
    local endPoint = points ~= nil
        and MPTFencePreview.findControlPointBySegmentSides(
            points,
            result.selectionBeforeSegmentIndex,
            result.selectionAfterSegmentIndex
        )
        or nil
    if self.ui ~= nil then
        self.ui.selectedRuntimeKey = entry.runtimeKey
        self.ui:refreshEntry(entry, true)
    end
    selectFenceControlPoint(self, entry, endPoint)
    self:setUIStatus(string.format(
        "Inserted new %.3f m fence section; %d segment(s); backup: %s",
        segmentInfo.panelLength,
        result.segmentCount,
        tostring(result.backupFilename)
    ))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:reverseSelectedFenceSeriesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries")) then
        self:setUIError("Select one normal fence section first")
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError("Only normal fence sections can be reversed")
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    local seriesIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSeriesIndex"))
    local points = entry ~= nil and entry.fenceControlPoints or nil
    local seriesEntry = seriesIndex ~= nil and points ~= nil and points.series ~= nil
        and points.series[seriesIndex]
        or nil
    if entry == nil or seriesEntry == nil or seriesEntry.valid == false then
        self:setUIError("Selected fence section is incomplete or ambiguous and cannot be reversed safely")
        return false
    end
    local saveOk, saveResult = savePendingEntryChanges(self, entry, "Fence changes could not be saved before reversing the section: ")
    if not saveOk then return false end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        if target == nil or target.series == nil or target.series.valid == false then
            self:setUIError("Fence was saved, but the selected section changed; select it again before reversing")
            return false
        end
        entry = target.entry
        seriesEntry = target.series
        seriesIndex = seriesEntry.index
    end
    local selectionSegmentIndex = seriesEntry.segmentIndices[1]

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
        self,
        entry,
        false
    )
    if wrapper == nil then
        self:setUIError("Fence section reversal failed: " .. tostring(resolveError))
        return false
    end
    local plan, planError = MPTFenceSegmentEditor.analyzeReverseSeries(
        self.settings.placeablesConfigFilename,
        entry,
        false,
        seriesEntry.segmentIndices,
        seriesIndex
    )
    if plan == nil then
        self:setUIError("Fence section reversal failed: " .. tostring(planError))
        return false
    end
    local reversed, result = MPTFenceSegmentEditor.execute(self, plan)
    if not reversed then
        self:setUIError("Fence section reversal failed: " .. tostring(result))
        return false
    end

    entry.fenceSegments = result.segments
    rebuildOptions.segments = result.segments
    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(self, entry, wrapper, fenceXml, definition, rebuildOptions)
    if not rebuilt then
        self:setUIError("Fence section was reversed, but its preview could not be rebuilt: " .. tostring(rebuildResult))
        return false
    end

    local refreshedSeries = entry.fenceControlPoints ~= nil
        and entry.fenceControlPoints.segmentSeries ~= nil
        and entry.fenceControlPoints.segmentSeries[result.newIndexByOld[selectionSegmentIndex]]
        or nil
    if refreshedSeries == nil then
        for _, candidate in ipairs(entry.fenceControlPoints ~= nil and entry.fenceControlPoints.series or {}) do
            if candidate.index == result.selectionSeriesIndex then
                refreshedSeries = candidate
                break
            end
        end
    end
    if self.ui ~= nil then
        self.ui.selectedRuntimeKey = entry.runtimeKey
        self.ui.selectedFencePointRuntimeKey = nil
        self.ui.selectedFencePointIndex = nil
        self.ui.selectedFenceGateRuntimeKey = nil
        self.ui.selectedFenceGateSegmentIndex = nil
        self.ui.selectedFenceSeriesRuntimeKey = entry.runtimeKey
        self.ui.selectedFenceSeriesIndex = refreshedSeries ~= nil and refreshedSeries.index or seriesIndex
        self.ui:refreshEntry(entry, true)
    end
    if refreshedSeries ~= nil and refreshedSeries.node ~= nil and entityExists(refreshedSeries.node) then
        if self.ui ~= nil then
            self.ui:selectFromScenegraph(entry.runtimeKey, nil, nil, nil, nil, refreshedSeries.index)
        end
        self:selectScenegraphNodeFromUI(refreshedSeries.node, true)
    end
    self:setUIStatus(string.format(
        "Reversed fence section %03d; %d segment(s); backup: %s",
        refreshedSeries ~= nil and refreshedSeries.index or seriesIndex,
        plan.reverseCount,
        tostring(result.backupFilename)
    ))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:openSelectedFenceSeriesAtPointFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        self:setUIError("Select one editable normal fence joint, start point or end point")
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError("Only normal fence sections can be opened or closed")
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    local pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
    local points = entry ~= nil and entry.fenceControlPoints or nil
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if point == nil or point.node ~= selectedNode then
        self:setUIError("Selected fence point no longer matches the loaded preview; reload XML data")
        return false
    end
    local seriesEntry = points.series ~= nil and points.series[point.seriesIndex] or nil
    local isBoundaryPoint = point.editable
        and (point.beforeSegmentIndex == nil and point.afterSegmentIndex ~= nil
            or point.beforeSegmentIndex ~= nil and point.afterSegmentIndex == nil)
    if isBoundaryPoint then
        if seriesEntry ~= nil and not string.isNilOrWhitespace(seriesEntry.openedBreakKey) then
            local changes = self:collectUnsavedPreviewChanges(entry.runtimeKey)
            if needsPreviewSave(changes) then
                self:setUIError("The temporary opening has other unsaved changes; save or reload the selected fence before closing the unchanged opening")
                return false
            end

            local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
                self,
                entry,
                false
            )
            if wrapper == nil then
                self:setUIError("Close fence section failed: " .. tostring(resolveError))
                return false
            end
            local endIndexText, startIndexText = seriesEntry.openedBreakKey:match("^(%d+):(%d+)$")
            local beforeSegmentIndex = tonumber(endIndexText)
            local afterSegmentIndex = tonumber(startIndexText)
            local rebuilt, rebuildResult = closeFenceBreaks(
                self, entry, wrapper, fenceXml, definition, rebuildOptions, {[seriesEntry.openedBreakKey] = true}
            )
            if not rebuilt then
                self:setUIError("Close fence section failed: " .. tostring(rebuildResult))
                return false
            end

            local closedJoint = MPTFencePreview.findControlPointBySegmentSides(
                entry.fenceControlPoints,
                beforeSegmentIndex,
                afterSegmentIndex
            )
            if self.ui ~= nil then
                self.ui.selectedRuntimeKey = entry.runtimeKey
                self.ui.selectedFencePointRuntimeKey = entry.runtimeKey
                self.ui.selectedFencePointIndex = closedJoint ~= nil and closedJoint.index or nil
                self.ui.selectedFenceGateRuntimeKey = nil
                self.ui.selectedFenceGateSegmentIndex = nil
                self.ui.selectedFenceSeriesRuntimeKey = nil
                self.ui.selectedFenceSeriesIndex = nil
                self.ui:refreshEntry(entry, true)
            end
            if closedJoint ~= nil and closedJoint.node ~= nil and entityExists(closedJoint.node) then
                if self.ui ~= nil then
                    self.ui:selectFromScenegraph(entry.runtimeKey, entry.runtimeKey, closedJoint.index)
                end
                self:selectScenegraphNodeFromUI(closedJoint.node, true)
            end
            self:setUIStatus(string.format(
                "Closed temporary fence opening at segment connection %d -> %d; XML is unchanged",
                beforeSegmentIndex or 0,
                afterSegmentIndex or 0
            ))
            refreshViewport(true)
            return true
        end

        local candidate, closeError = MPTFencePreview.findSeriesJoinCandidate(points, point)
        if candidate == nil then
            self:setUIError("Close fence section failed: " .. tostring(closeError))
            return false
        end
        local targetX, targetY, targetZ = M79Utils.parseVec3(candidate.position)
        local pointX, pointY, pointZ = M79Utils.parseVec3(point.position)
        if targetX == nil or pointX == nil then
            self:setUIError("Close fence section failed: A boundary point has invalid coordinates")
            return false
        end
        local alreadySnapped = math.abs(targetX - pointX) < 0.001
            and math.abs(targetY - pointY) < 0.001
            and math.abs(targetZ - pointZ) < 0.001
        if not alreadySnapped then
            if point.gateSegmentIndex ~= nil
                and (point.gateSeriesBoundary or point.gateRecoveryBoundary) then
                local gateNode = getParent(point.node)
                if gateNode == nil or gateNode == 0
                    or not M79Utils.toBool(getUserAttribute(gateNode, "mptFenceGateControl")) then
                    self:setUIError("Close fence section failed: The selected gate boundary has no complete gate transform")
                    return false
                end
                local gateX, gateY, gateZ = getWorldTranslation(gateNode)
                setWorldTranslation(
                    gateNode,
                    gateX + targetX - pointX,
                    gateY + targetY - pointY,
                    gateZ + targetZ - pointZ
                )
            else
                setWorldTranslation(point.node, targetX, targetY, targetZ)
            end
            if not self:updateSelectedFencePreviewFromUI() then return false end
        end
        self:setUIStatus("Fence boundaries are snapped end-to-start in the preview; save changes to persist the closed section")
        refreshViewport(true)
        return true
    end

    local linkKey, openError = MPTFencePreview.getOpenedSeriesBreak(points, point)
    if linkKey == nil then
        self:setUIError("Open fence section failed: " .. tostring(openError))
        return false
    end

    local changes = self:collectUnsavedPreviewChanges(entry.runtimeKey)
    if needsPreviewSave(changes) then
        self:setUIError("Save or reload the selected fence changes before opening a closed section")
        return false
    end

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
        self,
        entry,
        false
    )
    if wrapper == nil then
        self:setUIError("Open fence section failed: " .. tostring(resolveError))
        return false
    end
    local previousBreaks = entry.fenceOpenedSeriesBreaks
    local openedBreaks = {}
    for existingKey, enabled in pairs(previousBreaks or {}) do openedBreaks[existingKey] = enabled end
    openedBreaks[linkKey] = true
    entry.fenceOpenedSeriesBreaks = openedBreaks
    rebuildOptions.openedSeriesBreaks = openedBreaks
    local beforeSegmentIndex = point.beforeSegmentIndex
    local afterSegmentIndex = point.afterSegmentIndex

    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(self, entry, wrapper, fenceXml, definition, rebuildOptions)
    if not rebuilt then
        entry.fenceOpenedSeriesBreaks = previousBreaks
        rebuildOptions.openedSeriesBreaks = previousBreaks
        pcall(MPTFencePreview.rebuildFromModel, entry, wrapper, fenceXml, definition, rebuildOptions)
        self:setUIError("Open fence section failed: " .. tostring(rebuildResult))
        return false
    end

    -- Either new boundary can move before the first draw tick. Keep both
    -- initial transforms for that tick only, before exposing the selection.
    local opening = {}
    local openedEndPoint = nil
    for _, candidate in ipairs(entry.fenceControlPoints or {}) do
        local isEnd = candidate.beforeSegmentIndex == beforeSegmentIndex and candidate.afterSegmentIndex == nil
        local isStart = candidate.afterSegmentIndex == afterSegmentIndex and candidate.beforeSegmentIndex == nil
        if isEnd then openedEndPoint = candidate end
        if (isEnd or isStart) and candidate.node ~= nil then
            opening[candidate.node] = getFenceTransformSnapshot(candidate.node)
        end
    end
    self.openedFenceTransformSnapshots = opening
    if self.ui ~= nil then
        self.ui.selectedRuntimeKey = entry.runtimeKey
        self.ui.selectedFencePointRuntimeKey = entry.runtimeKey
        self.ui.selectedFencePointIndex = openedEndPoint ~= nil and openedEndPoint.index or nil
        self.ui.selectedFenceGateRuntimeKey = nil
        self.ui.selectedFenceGateSegmentIndex = nil
        self.ui.selectedFenceSeriesRuntimeKey = nil
        self.ui.selectedFenceSeriesIndex = nil
        self.ui:refreshEntry(entry, true)
    end
    if openedEndPoint ~= nil and openedEndPoint.node ~= nil and entityExists(openedEndPoint.node) then
        if self.ui ~= nil then
            self.ui:selectFromScenegraph(entry.runtimeKey, entry.runtimeKey, openedEndPoint.index)
        end
        self:selectScenegraphNodeFromUI(openedEndPoint.node, true)
    end
    self:setUIStatus(string.format(
        "Opened fence section at segment connection %d -> %d; move one of the two coincident boundary points before saving",
        beforeSegmentIndex,
        afterSegmentIndex
    ))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:insertGateAtSelectedPointFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        self:setUIError("Select one editable fence control point first")
        return false
    end

    local entry, entryRuntimeKey, auxiliary, points = resolveSelectedFenceEntry(self, selectedNode)
    if entry == nil then return false end
    local pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if point == nil or point.node ~= selectedNode or not point.editable or point.gateSegmentIndex ~= nil then
        self:setUIError("Select one editable non-gate fence control point first")
        return false
    end
    local saveOk, saveResult = savePendingEntryChanges(self, entry, "Fence changes could not be saved before inserting a gate: ")
    if not saveOk then return false end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        point = target ~= nil and target.point or nil
        selectedNode = point ~= nil and point.node or nil
        if point == nil or not point.editable or point.gateSegmentIndex ~= nil
            or selectedNode == nil or not entityExists(selectedNode) then
            self:setUIError("Fence was saved, but the selected control point changed; select it again before inserting a gate")
            return false
        end
        entry = target.entry
        entryRuntimeKey = entry.runtimeKey
        self:selectScenegraphNodeFromUI(selectedNode)
    end

    local wrapper, fenceXml, _, _, resolveError = resolveFencePreviewEditContext(self, entry, auxiliary)
    if wrapper == nil then
        self:setUIError("Fence gate catalog could not resolve the selected fence: " .. tostring(resolveError))
        return false
    end
    local function showGateCatalog(gates)
        if #gates == 0 then
            self:setUIError(auxiliary
                and "The current husbandry-fence design defines no compatible gates; husbandry fences only use gates from their own fence XML"
                or "No compatible fence gates were found; verify the fence sources and configure the Extracted Mods Folder for mod gates")
            return
        end

        local scopeText = auxiliary
            and "Select a gate from the current husbandry-fence design."
            or "Select a gate. The list includes the current fence, Basegame, map and extracted-mod fences."
        MPTDialog.showChoice("Insert Gate at Point", scopeText, gates, function(gate)
        if gate == nil then
            self:setUIStatus("Gate insertion cancelled")
            return
        end
        if getNumSelected() ~= 1 or getSelection(0) ~= selectedNode then
            self:setUIError("Fence selection changed while the gate dialog was open; insert cancelled")
            return
        end
        local plan, analyzeError = MPTFenceGateEditor.analyze(
            self.settings.placeablesConfigFilename,
            entry,
            auxiliary,
            point,
            gate
        )
        if plan == nil then
            self:setUIError("Fence gate insertion failed: " .. tostring(analyzeError))
            return
        end
        local inserted, result = MPTFenceGateEditor.execute(self, plan)
        if not inserted then
            self:setUIError("Fence gate insertion failed: " .. tostring(result))
            return
        end

        local dependencySummary, dependencyError = nil, nil
        if gate.sourceType == "mod" and not gate.currentDesign then
            dependencySummary, dependencyError = MPTXmlTransaction.updateDependencies(self)
        end
        if auxiliary then entry.husbandryFenceSegments = result.segments else entry.fenceSegments = result.segments end
        local currentWrapper, currentFenceXml, currentDefinition, rebuildOptions, rebuildError = resolveFencePreviewEditContext(
            self, entry, auxiliary
        )
        if currentWrapper == nil then
            self:setUIError("Gate was inserted, but the edited fence preview could not be resolved: " .. tostring(rebuildError))
            return
        end
        local rebuilt, rebuildResult = rebuildFencePreviewForEdit(
            self,
            entry,
            currentWrapper,
            currentFenceXml,
            currentDefinition,
            rebuildOptions
        )
        if not rebuilt then
            self:setUIError("Gate was inserted, but the edited fence preview could not be rebuilt: " .. tostring(rebuildResult))
            return
        end

        local selectedEntry = entry
        if not gate.currentDesign then
            local cacheResult, cacheOk = MPTPlaceablesCache.load(self.settings.placeablesConfigFilename, {
                modExtractFolder = self.settings.modExtractFolder
            })
            local newEntry = cacheOk and cacheResult.placeablesByUniqueId[result.selectedUniqueId] or nil
            if newEntry == nil then
                self:setUIError("Foreign gate was inserted, but its new placeable cache entry could not be loaded")
                return
            end
            table.insert(self.placeablesCache, newEntry)
            self.placeablesByUniqueId[newEntry.uniqueId] = newEntry
            self.placeablesByRuntimeKey[newEntry.runtimeKey] = newEntry
            local previewLoaded, previewError = self:recreateModPlaceableNodeFromConfig(newEntry)
            if not previewLoaded then
                self:setUIError("Foreign gate was inserted, but its preview could not be loaded: " .. tostring(previewError))
                return
            end
            selectedEntry = newEntry
        end
        self:refreshPreviewNodeIndex()
        self.selectedPlaceableUniqueId = selectedEntry.uniqueId
        self.selectedPlaceableRuntimeKey = selectedEntry.runtimeKey
        if selectedEntry ~= nil and self.ui ~= nil then
            self.ui.selectedRuntimeKey = selectedEntry.runtimeKey
            self.ui.selectedFencePointRuntimeKey = nil
            self.ui.selectedFencePointIndex = nil
            self.ui.selectedFenceGateRuntimeKey = selectedEntry.runtimeKey
            self.ui.selectedFenceGateSegmentIndex = result.gateSegmentIndex
            self.ui.selectedFenceSeriesRuntimeKey = nil
            self.ui.selectedFenceSeriesIndex = nil
            self.ui:refreshEntry(entry, true)
            if selectedEntry ~= entry then
                self.ui:appendEntry(selectedEntry)
            end
            self.ui:selectFromScenegraph(selectedEntry.runtimeKey, nil, nil, nil, result.gateSegmentIndex)
            local selectedGateNode = nil
            local selectedGateItem = self.ui.placeableList ~= nil and self.ui.placeableList:getSelectedItem() or nil
            local selectedGate = selectedGateItem ~= nil
                and self.ui.itemToFenceGate[tostring(selectedGateItem)]
                or nil
            if selectedGate ~= nil
                and tonumber(selectedGate.segmentIndex) == tonumber(result.gateSegmentIndex)
                and selectedGate.node ~= nil and entityExists(selectedGate.node) then
                selectedGateNode = selectedGate.node
            end
            local selectedGatePoints = auxiliary and gate.currentDesign
                and selectedEntry.husbandryFenceControlPoints
                or selectedEntry.fenceControlPoints
            for _, gatePoint in ipairs(selectedGateNode == nil and selectedGatePoints or {}) do
                if tonumber(gatePoint.gateSegmentIndex) == tonumber(result.gateSegmentIndex) then
                    selectedGateNode = gatePoint.gateNode
                    break
                end
            end
            if selectedGateNode ~= nil and entityExists(selectedGateNode) then
                self:selectScenegraphNodeFromUI(selectedGateNode, true)
            else
                self:setUIError(string.format(
                    "Gate was inserted, but gate_%03d could not be selected in the rebuilt preview",
                    tonumber(result.gateSegmentIndex) or 0
                ))
                return
            end
        end
        refreshViewport(true)
        local dependencyText = dependencySummary ~= nil
            and string.format("; dependencies added: %d", dependencySummary.added or 0)
            or (dependencyError ~= nil and ("; dependency update failed: " .. tostring(dependencyError)) or "")
        self:setUIStatus(string.format(
            "Inserted gate %s from %s; backup: %s%s",
            tostring(gate.id),
            tostring(gate.origin),
            tostring(result.backupFilename),
            dependencyText
        ))
        end, "Insert", "Cancel")
    end
    return self:loadCatalogWithProgress(
        "Loading Gate Catalog",
        auxiliary
            and "Scanning the current husbandry-fence design..."
            or "Scanning the current fence, Basegame, map and extracted-mod gates...",
        function() return MPTFenceGateCatalog.collect(self, entry, auxiliary, fenceXml) end,
        showGateCatalog
    )
end

local function prepareFencePointGroups(toolkit, groups)
    local ambiguousPoints = {}
    local preparedGroups = {}
    for _, group in ipairs(groups or {}) do
        local pendingPoints = group.points or MPTFencePreview.getPendingXmlPoints(group.entry, group.auxiliary)
        if #pendingPoints > 0 then
            local closesTemporaryOpen = not group.auxiliary
                and group.entry.fenceOpenedSeriesBreaks ~= nil
                and next(group.entry.fenceOpenedSeriesBreaks) ~= nil
            local joinedSeriesCount = MPTFencePreview.preparePendingSeriesJoins(
                group.entry,
                group.auxiliary,
                pendingPoints,
                ambiguousPoints
            )
            if joinedSeriesCount > 0 then
                print(string.format(
                    "[MPT] Joined %d moved fence-series connection(s) with 0.500 m horizontal tolerance",
                    joinedSeriesCount
                ))
            end
            local adjacentGateFills, adjacentGateFillError, adjacentGateRemovals = MPTFencePreview.preparePendingAdjacentGateFills(
                group.entry,
                group.auxiliary,
                pendingPoints,
                group.entry.resolvedXmlFilename
            )
            if adjacentGateFills == nil then
                return nil, nil, string.format(
                    "%s: %s",
                    tostring(group.entry.runtimeKey),
                    tostring(adjacentGateFillError)
                )
            end
            local resultSegments = nil
            if #(adjacentGateRemovals or {}) > 0 then
                local removalIndices = {}
                for _, removal in ipairs(adjacentGateRemovals) do
                    removalIndices[removal.segmentIndex] = true
                end
                resultSegments = {}
                for segmentIndex, segment in ipairs(group.entry.fenceSegments or {}) do
                    if not removalIndices[segmentIndex] then table.insert(resultSegments, segment) end
                end
            end
            table.insert(preparedGroups, {
                entry = group.entry,
                auxiliary = group.auxiliary,
                points = pendingPoints,
                segmentInsertions = adjacentGateFills,
                segmentRemovals = adjacentGateRemovals,
                resultSegments = resultSegments,
                rebuildControlPoints = joinedSeriesCount > 0 or closesTemporaryOpen
                    or #adjacentGateFills > 0 or #(adjacentGateRemovals or {}) > 0,
                closesTemporaryOpen = closesTemporaryOpen
            })
        end
    end
    local fencePlaceableMerges = MPTFencePreview.preparePendingFencePlaceableJoins(
        toolkit,
        preparedGroups,
        ambiguousPoints
    )
    if #fencePlaceableMerges > 0 then
        print(string.format(
            "[MPT] Prepared %d matching fence-placeable merge(s) with 0.500 m horizontal tolerance",
            #fencePlaceableMerges
        ))
    end
    local warning = MPTFencePreview.joinWarning(ambiguousPoints)
    if warning then printWarning("[MPT] " .. warning) end

    local totalPoints = 0
    for _, group in ipairs(preparedGroups) do
        local gateTranslationsValid, gateTranslationError = MPTFencePreview.validatePendingGateTranslations(
            group.entry,
            group.auxiliary,
            group.points
        )
        if not gateTranslationsValid then
            return nil, nil, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(gateTranslationError))
        end
        totalPoints = totalPoints + #(group.points or {})
        if #fencePlaceableMerges > 0 then group.rebuildControlPoints = true end
    end
    return preparedGroups, totalPoints, nil, fencePlaceableMerges
end

local function reconcileSavedFenceGroups(toolkit, preparedGroups, transaction, fenceSaveSelection)
    local fenceOrder = transaction.writeResult ~= nil and transaction.writeResult.fenceOrder or {}

    for _, group in ipairs(preparedGroups) do
        MPTFencePreview.markPointsSaved(group.points)
        if #(group.segmentInsertions or {}) > 0 then group.entry.fencePendingAdjacentGateFills = nil end
        if #(group.segmentRemovals or {}) > 0 then
            group.entry.fencePendingAdjacentGateRemovals = nil
            group.entry.fenceSegments = group.resultSegments
        end
        local root = M79Utils.getFenceSegmentRoot(group.entry.key, group.auxiliary)
        local order = fenceOrder[root]
        remapSavedFenceSelection(fenceSaveSelection, group, order)
        if order ~= nil and order.positionChanged then
            group.rebuildControlPoints = true
            if group.auxiliary then
                group.entry.husbandryFenceSegments = order.segments
            else
                group.entry.fenceSegments = order.segments
            end
        end
        if group.closesTemporaryOpen then group.entry.fenceOpenedSeriesBreaks = nil end
    end
    local completedMerges = transaction.writeResult ~= nil and transaction.writeResult.fencePlaceableMerges or {}
    if #completedMerges > 0 then
        local finalized, finalizeError = finalizeFencePlaceableMerges(toolkit, completedMerges, transaction.backupFilename)
        if not finalized then return false, finalizeError end
    else
        refreshSavedFenceGroups(toolkit, preparedGroups)
    end
    return true, completedMerges
end

function ModPlaceableToolkit:saveFencePointGroupsToXml(groups, fenceSaveSelection)
    local preparedGroups, totalPoints, prepareError, fencePlaceableMerges = prepareFencePointGroups(self, groups)
    if preparedGroups == nil then return false, prepareError end
    if totalPoints == 0 then
        return true, {saved = 0, groups = 0, backupFilename = nil}
    end

    local filename = self.settings.placeablesConfigFilename
    if string.isNilOrWhitespace(filename) or not fileExists(filename) then
        return false, "Configured placeables.xml does not exist"
    end

    local saved, transaction = MPTXmlTransaction.saveChanges(self, filename, {}, preparedGroups, {
        fencePlaceableMerges = fencePlaceableMerges
    })
    if not saved then return false, "Could not save fence points: " .. tostring(transaction) end

    local reconciled, completedMerges = reconcileSavedFenceGroups(self, preparedGroups, transaction, fenceSaveSelection)
    if not reconciled then return false, completedMerges end
    return true, {
        saved = totalPoints,
        groups = #preparedGroups,
        backupFilename = transaction.backupFilename,
        insertedFenceSegments = transaction.writeResult ~= nil and transaction.writeResult.fenceSegments or 0,
        removedFenceSegments = transaction.writeResult ~= nil and transaction.writeResult.removedFenceSegments or 0,
        fencePlaceableMerges = completedMerges
    }
end

function ModPlaceableToolkit:saveFencePointsToXml(entry, auxiliary, fenceSaveSelection)
    return self:saveFencePointGroupsToXml({
        {entry = entry, auxiliary = auxiliary}
    }, fenceSaveSelection)
end

function ModPlaceableToolkit:promptSaveSelectedFencePoints()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local fenceSaveSelection = captureFenceSaveSelection(self)
    local selectedPoint = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
    local selectedFence = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
    local selectedGate = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
    local selectedSeries = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))
    local selectedSeriesIndex = selectedSeries and getUserAttribute(selectedNode, "mptFenceSeriesIndex") or nil
    if not selectedPoint and not selectedFence and not selectedGate and not selectedSeries then
        self:setUIStatus("Select one fence or fence control point first")
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) then
        self:setUIError("Selected fence point has no runtime key")
        return false
    end
    local entryRuntimeKey, auxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
    local entry = self.placeablesByRuntimeKey[entryRuntimeKey]
    if entry == nil then
        self:setUIError("Fence entry could not be found")
        return false
    end
    local wrapper = self.previewNodesByRuntimeKey[runtimeKey]
    local placeableSaveSelection = selectedFence and capturePlaceableRootSaveSelection(self, entry, selectedNode) or nil
    local wholeFenceMove, wholeFenceMoveError = prepareFenceTransform(entry, wrapper, auxiliary)
    if wholeFenceMoveError ~= nil then
        self:setUIError("Fence save failed: " .. tostring(wholeFenceMoveError))
        return false
    end
    local pendingPoints = MPTFencePreview.getPendingXmlPoints(entry, auxiliary)
    local movedPoints = wholeFenceMove == nil and MPTFencePreview.getMovedScenePoints(entry, auxiliary) or {}
    -- A topology rebuild replaces the entire preview, including sibling sections.
    local unchanged = wholeFenceMove == nil and #pendingPoints == 0 and #movedPoints == 0
    if selectedSeriesIndex ~= nil and wholeFenceMove == nil then
        local filteredPending = {}
        for _, point in ipairs(pendingPoints) do
            if point.seriesIndex == selectedSeriesIndex then table.insert(filteredPending, point) end
        end
        pendingPoints = filteredPending
        local filteredMoved = {}
        for _, moved in ipairs(movedPoints) do
            if moved.point.seriesIndex == selectedSeriesIndex then table.insert(filteredMoved, moved) end
        end
        movedPoints = filteredMoved
    end
    local changedPoints = {}
    for _, point in ipairs(pendingPoints) do changedPoints[point] = true end
    for _, moved in ipairs(movedPoints) do changedPoints[moved.point] = true end
    if wholeFenceMove ~= nil then
        local wholeFencePoints = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
        for _, point in ipairs(wholeFencePoints or {}) do changedPoints[point] = true end
    end
    local changedPointCount = 0
    for _ in pairs(changedPoints) do changedPointCount = changedPointCount + 1 end
    if changedPointCount == 0 then
        if unchanged and not auxiliary then
            local closed = closeUnchangedFenceOpenings(self, entry, selectedSeriesIndex)
            if closed ~= nil then return closed end
        end
        self:setUIStatus("No changed fence points found")
        return true
    end

    if #movedPoints > 0 then
        local adopted, adoptError = self:adoptMovedFencePoints({
            movedScenePointCount = #movedPoints,
            movedFenceGroups = {
                {entry = entry, auxiliary = auxiliary, movedPoints = movedPoints, seriesIndex = selectedSeriesIndex}
            }
        })
        if not adopted then
            self:setUIError("Fence point adoption failed: " .. tostring(adoptError))
            return false
        end
    end
    if wholeFenceMove ~= nil then
        local adopted, adoptError = self:adoptMovedWholeFences({
            movedWholeFenceGroups = {
                {entry = entry, auxiliary = auxiliary, wrapper = wrapper, move = wholeFenceMove}
            }
        })
        if not adopted then
            self:setUIError("Complete fence movement failed: " .. tostring(adoptError))
            return false
        end
    end
    local ok, result
    if selectedSeriesIndex ~= nil and wholeFenceMove == nil then
        local selectedSeriesPoints = {}
        for _, point in ipairs(MPTFencePreview.getPendingXmlPoints(entry, auxiliary)) do
            if point.seriesIndex == selectedSeriesIndex then table.insert(selectedSeriesPoints, point) end
        end
        ok, result = self:saveFencePointGroupsToXml({
            {entry = entry, auxiliary = auxiliary, points = selectedSeriesPoints}
        }, fenceSaveSelection)
    else
        ok, result = self:saveFencePointsToXml(entry, auxiliary, fenceSaveSelection)
    end
    if not ok then
        self:setUIError("Fence point save failed: " .. tostring(result))
        return false
    end
    local completedMerges = result.fencePlaceableMerges or {}
    if #completedMerges == 0 then
        self:loadPlaceablesCache({suppressUIRefresh = true})
        if self.ui ~= nil then
            local refreshedEntry = self.placeablesByRuntimeKey[entryRuntimeKey]
            self.ui:refreshEntry(refreshedEntry, refreshedEntry ~= nil and (refreshedEntry.isFence or refreshedEntry.hasHusbandryFence))
        end
    end
    remapFenceSaveSelectionForPlaceableMerges(fenceSaveSelection, completedMerges)
    restoreFenceSaveSelection(self, fenceSaveSelection)
    restorePlaceableRootSaveSelection(self, placeableSaveSelection)
    if #completedMerges > 0 then
        self:setUIStatus(string.format(
            "Saved %d fence point(s) to placeables.xml; merged %d fence placeable(s)",
            result.saved,
            #completedMerges
        ))
    else
        self:setUIStatus(string.format("Saved %d fence point(s) to placeables.xml", result.saved))
    end
    print(string.format("[MPT] Fence point backup: %s", tostring(result.backupFilename)))
    return true
end

function ModPlaceableToolkit:saveSelectedChangesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode ~= nil and selectedNode ~= 0
        and (M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))) then
        return self:promptSaveSelectedFencePoints()
    end
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry ~= nil and entry.hasHusbandryFence then
        local placeableSaveSelection = capturePlaceableRootSaveSelection(self, entry, selectedNode)
        local entryUniqueId = entry.uniqueId
        local entryRuntimeKey = entry.runtimeKey
        local saveOk, saveResult = savePendingEntryChanges(self, entry, "Save selected stall changes failed: ")
        if not saveOk then return false end
        if saveResult ~= nil then
            self:setUIStatus(string.format(
                "Saved selected stall: %d placeable transform(s), %d metadata set(s), %d fence point(s)",
                saveResult.transforms or 0,
                saveResult.metadata or 0,
                saveResult.fencePoints or 0
            ))
            local refreshedEntry = not string.isNilOrWhitespace(entryUniqueId)
                and self.placeablesByUniqueId[entryUniqueId]
                or nil
            refreshedEntry = refreshedEntry or self.placeablesByRuntimeKey[entryRuntimeKey]
            if self.ui ~= nil then
                self.ui:refreshEntry(refreshedEntry, refreshedEntry ~= nil and refreshedEntry.hasHusbandryFence)
            end
            restorePlaceableRootSaveSelection(self, placeableSaveSelection)
            return true
        end
    end
    if entry and selectedNode and selectedNode == self.previewNodesByRuntimeKey[entry.runtimeKey]
        and not entry.isRiceField and not entry.isFence then
        local ok, result = savePendingEntryChanges(self, entry, "Save selected changes failed: ")
        if ok then self:setUIStatus(result and "Selected placeable saved" or "No selected changes") end
        return ok
    end
    return self:syncSelectedFromUI()
end

function ModPlaceableToolkit:getSelectedPlaceableAttributeTarget()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        return nil, nil, "No placeable selected"
    end
    if string.isNilOrWhitespace(entry.uniqueId) then
        return nil, nil, "Selected placeable has no uniqueId"
    end
    local node = entry.isPreplaced and entry.sceneNode or self.previewNodesByRuntimeKey[entry.runtimeKey]
    if node == nil or node == 0 or not entityExists(node) then
        return nil, nil, "Selected placeable is not loaded"
    end
    return entry, node, nil
end

function ModPlaceableToolkit:updateSelectedOptionalBooleanAttribute(field, present, value)
    if field ~= "boughtWithFarmlandOverwrite" and field ~= "canBeDeletedOverwrite" then
        return false, "Unsupported optional Boolean attribute: " .. tostring(field)
    end
    local entry, node, targetError = self:getSelectedPlaceableAttributeTarget()
    if entry == nil then
        self:setUIError(targetError)
        return false, targetError
    end

    local values = MPTPlaceableMetadata.readEntryValues(entry)
    if present then
        values[field] = M79Utils.toBool(value)
    else
        values[field] = nil
    end
    values.uniqueId = entry.uniqueId

    local xmlChanged = MPTPlaceableMetadata.fieldDiffersFromEntry(
        entry,
        field,
        values[field]
    )
    local backupFilename = nil
    if xmlChanged then
        local saved, transaction = MPTXmlTransaction.saveChanges(self, self.settings.placeablesConfigFilename, {{
            entry = entry,
            node = node,
            attrs = values,
            existingOnly = true,
            syncMetadata = true,
            metadataOnly = true,
            metadataField = field
        }}, {}, {normalizeTransforms = false})
        if not saved then
            local message = field .. " update failed: " .. tostring(transaction)
            self:setUIError(message)
            return false, transaction
        end
        backupFilename = transaction.backupFilename
    end

    local userAttributeName = MPTPlaceableMetadata.getScenegraphUserAttributeName(
        field,
        entry.isPreplaced
    )
    if present then
        setUserAttribute(node, userAttributeName, UserAttributeType.BOOLEAN, M79Utils.toBool(value))
    elseif getUserAttribute(node, userAttributeName) ~= nil then
        removeUserAttribute(node, userAttributeName)
    end

    if xmlChanged then
        self:loadPlaceablesCache({suppressUIRefresh = true})
        if self.ui ~= nil then
            local refreshedEntry = self.placeablesByRuntimeKey[entry.runtimeKey]
            self.ui:refreshEntry(refreshedEntry, refreshedEntry ~= nil and (refreshedEntry.isFence or refreshedEntry.hasHusbandryFence))
            self.ui:updateOptionalBooleanControls(refreshedEntry, node)
        end
    elseif self.ui ~= nil then
        self.ui:updateOptionalBooleanControls(entry, node)
    end
    if getNumSelected() == 1 and getSelection(0) == node and entityExists(node) then
        self:queueScenegraphNodeSelection(node)
    end

    local action = present
        and string.format("set to %s", tostring(M79Utils.toBool(value)))
        or "removed"
    local message = string.format(
        "%s %s for %s%s",
        field,
        action,
        tostring(entry.uniqueId),
        xmlChanged and "; XML updated" or "; XML unchanged"
    )
    self:setUIStatus(message)
    print("[MPT] " .. message)
    if backupFilename ~= nil then
        print("[MPT] XML backup created: " .. tostring(backupFilename))
    end
    return true, {xmlChanged = xmlChanged, backupFilename = backupFilename}
end

local function loadXmlAndImportI3dNode(toolkit, entry, placeableXmlAbs, modRoot)
    local definition, resolvedXml = resolveEntryDefinition(toolkit, entry, placeableXmlAbs, modRoot)
    if definition == nil then
        return nil
    end

    local i3dRef, failedReason = createI3DReference(definition.i3dFilename, true)
    if failedReason ~= LoadI3DFailedReason.NONE then
        table.insert(toolkit.validationIssues, {
            severity = "error",
            code = "UNRESOLVED_I3D",
            uniqueId = entry ~= nil and entry.uniqueId or nil,
            message = "I3D could not be loaded: " .. tostring(definition.i3dFilename)
        })
        printError("[MPT] I3D could not be loaded: " .. tostring(definition.i3dFilename))
        return nil
    end

    local warnings = MPTPathResolver.applyDeletedNodes(i3dRef, definition.deletedNodes, definition.i3dMappings)
    for _, warning in ipairs(warnings) do
        printWarning(string.format("[MPT] %s (%s)", warning, tostring(resolvedXml)))
    end

    return i3dRef, definition.displayName, definition, resolvedXml
end

local function createPreviewNode(i3dRef, attrs)
    if attrs == nil then
        printError("[MPT] Preview attributes are missing")
        return nil
    end

    return MPTPreviewManager.createPreviewNode(attrs, i3dRef)
end

local function buildTransformAttrsFromNode(node, entry)
    if M79Utils.toBool(getUserAttribute(node, "mptFencePreview")) then
        return nil, "Fence preview geometry cannot be synchronized as a placeable transform"
    end
    if M79Utils.toBool(getUserAttribute(node, "mptRiceFieldPreview")) then
        return nil, "RiceField preview uses world-space field coordinates and cannot be synchronized as a placeable transform"
    end
    local uniqueId = MPTPreviewManager.getPreviewAttribute(node, "uniqueId")
    if string.isNilOrWhitespace(uniqueId) then return nil, "Missing uniqueId; transform sync skipped" end
    local x, y, z = getWorldTranslation(node)
    local rx, ry, rz = getWorldRotation(node)
    local attrs = MPTPlaceableMetadata.readUserAttributes(
        node,
        MPTPreviewManager.getPreviewAttribute(node, "sourceType"),
        entry
    ) or {}
    attrs.uniqueId = uniqueId
    attrs.position = M79Utils.fmtPos(x, y, z)
    attrs.rotation = M79Utils.fmtRotDeg(rx, ry, rz)
    return attrs
end

-- Import all mod placeables from the XML file.
function ModPlaceableToolkit:recreateModPlaceableNodeFromConfig(entry)
    if entry == nil then
        return false, "Missing entry"
    end
    if string.isNilOrWhitespace(entry.runtimeKey) then
        entry.runtimeKey = string.format("placeable:%s", tostring(entry.index or "unknown"))
    end

    local modName, relPlaceableXml = M79Utils.parseModDirFilename(entry.filename)
    if string.isNilOrWhitespace(modName) then modName = entry.modName end
    if entry.sourceType ~= "mod" then relPlaceableXml = nil end

    local existing = self.previewNodesByRuntimeKey[entry.runtimeKey]
    if existing ~= nil and entityExists(existing) then
        if entry.isRiceField then
            local positioned, positionError = MPTRiceFieldPreview.apply(self, entry, existing)
            if not positioned then
                return false, positionError
            end
        end
        entry.status.previewLoaded = true
        entry.sceneNode = existing
        MPTPreviewManager.hideAuxiliaryNodes(existing)
        return true, existing
    end

    local modRoot = nil
    if entry.sourceType == "mod" and not string.isNilOrWhitespace(self.settings.modExtractFolder) and not string.isNilOrWhitespace(modName) then
        modRoot = M79Utils.joinPath(self.settings.modExtractFolder, modName)
    end

    if entry.isFence then
        local definition, resolvedXml = resolveEntryDefinition(self, entry, nil, modRoot)
        if definition == nil then
            return false, "Fence XML or I3D could not be resolved"
        end
        entry.resolvedDefinition = definition
        entry.resolvedXmlFilename = resolvedXml
        if not string.isNilOrWhitespace(definition.displayName) and not string.startsWith(definition.displayName, "$l10n_") and string.isNilOrWhitespace(entry.displayName) then
            entry.displayName = definition.displayName
        end
        local wrapper, warnings = MPTFencePreview.create(self, entry, resolvedXml, definition)
        if wrapper == nil then
            return false, warnings ~= nil and table.concat(warnings, "; ") or "Fence preview could not be created"
        end
        for _, warning in ipairs(warnings or {}) do
            printWarning(string.format("[MPT] %s (%s)", warning, tostring(resolvedXml)))
        end
        entry.status.previewLoaded = true
        entry.sceneNode = wrapper
        MPTPreviewManager.hideAuxiliaryNodes(wrapper)
        self.previewNodesByRuntimeKey[entry.runtimeKey] = wrapper
        if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
            self.previewNodesByUniqueId[entry.uniqueId] = wrapper
        end
        print(string.format("[MPT] loaded fence %s with %d segments (%s)", tostring(entry.filename), #entry.fenceSegments, entry.runtimeKey))
        return true, wrapper
    end

    local i3dRef, dispName, definition, resolvedXml = loadXmlAndImportI3dNode(self, entry, nil, modRoot)
    if i3dRef == nil then
        return false, "Placeable XML or I3D could not be loaded"
    end
    entry.resolvedDefinition = definition
    entry.resolvedXmlFilename = resolvedXml

    if not string.isNilOrWhitespace(dispName) and not string.startsWith(dispName, "$l10n_") then
        if string.isNilOrWhitespace(entry.displayName) then entry.displayName = dispName end
    end
    if entry.farmId == nil then entry.farmId = -1 end

    local attrs = {
        runtimeKey                  = entry.runtimeKey,
        uniqueId                    = entry.uniqueId,
        modName                     = modName,
        modPlaceableXml             = relPlaceableXml,
        xmlFilename                 = entry.filename,
        placeablesXmlIndex           = entry.index,
        sourceType                  = entry.sourceType or "mod",
        boughtWithFarmlandOverwrite = entry.boughtWithFarmlandOverwrite,
        canBeDeletedOverwrite       = entry.canBeDeletedOverwrite,
        farmId                      = entry.farmId,
        displayName                 = entry.displayName,
        nameL10nKey                 = entry.nameL10nKey,
        customImageFilename         = entry.customImageFilename,
        xmlMetadata                 = entry.xmlMetadata
    }

    local wrapper = createPreviewNode(i3dRef, attrs)
    if wrapper == nil then return false, "Preview wrapper could not be created" end

    if entry.isRiceField then
        local positioned, positionError = MPTRiceFieldPreview.apply(self, entry, wrapper)
        if not positioned then
            delete(wrapper)
            return false, positionError
        end
        local pumpLoaded, pumpError = MPTRiceFieldPreview.ensurePumpPreview(wrapper, definition, entry)
        if not pumpLoaded then
            printWarning("[MPT] RiceField pump preview could not be loaded: " .. tostring(pumpError))
        end
    else
        local px, py, pz = M79Utils.parseVec3(entry.position)
        if px ~= nil then setWorldTranslation(wrapper, px, py, pz) end
        local rxDeg, ryDeg, rzDeg = M79Utils.parseVec3(entry.rotation)
        if rxDeg ~= nil then
            setWorldRotation(wrapper, M79Utils.degToRad(rxDeg), M79Utils.degToRad(ryDeg), M79Utils.degToRad(rzDeg))
        end
    end
    entry.loadedDynamicPartSummary = MPTPreviewManager.loadDynamicallyLoadedParts(wrapper, definition, definition.xmlFilename)
    MPTPreviewManager.hideAuxiliaryNodes(wrapper)

    entry.status.previewLoaded = true
    entry.sceneNode = wrapper
    self.previewNodesByRuntimeKey[entry.runtimeKey] = wrapper
    if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
        self.previewNodesByUniqueId[entry.uniqueId] = wrapper
    end
    print(string.format("[MPT] loaded %s (%s)", tostring(entry.filename), entry.runtimeKey))
    return true, wrapper
end

local function createPreviewLoadSummary()
    return {
        loaded = 0,
        alreadyLoaded = 0,
        failed = 0,
        husbandryFences = {loaded = 0, alreadyLoaded = 0, failed = 0},
        dynamicallyLoadedParts = {loaded = 0, alreadyLoaded = 0, filtered = 0, failed = 0}
    }
end

local function addPreviewLoadSummary(target, source)
    for key in pairs(target) do
        target[key] = target[key] + (source[key] or 0)
    end
end

local function processDynamicPartsForEntry(toolkit, entry, summary)
    if entry.loadedDynamicPartSummary ~= nil then
        addPreviewLoadSummary(summary.dynamicallyLoadedParts, entry.loadedDynamicPartSummary)
        entry.loadedDynamicPartSummary = nil
        return
    end
    if entry.sceneNode == nil or not entityExists(entry.sceneNode) then return end

    local definitionEntry = entry
    if entry.isPreplaced then
        local sceneXmlFilename = getUserAttribute(entry.sceneNode, "xmlFilename")
        if not string.isNilOrWhitespace(sceneXmlFilename) then
            definitionEntry = MPTPathResolver.createEntryForSourceFilename(entry, sceneXmlFilename)
        end
    end
    if not string.isNilOrWhitespace(definitionEntry.filename) then
        local definition = definitionEntry == entry and entry.resolvedDefinition or nil
        local resolvedXml = definitionEntry == entry and entry.resolvedXmlFilename or nil
        if definition == nil or string.isNilOrWhitespace(resolvedXml) then
            definition, resolvedXml = resolveEntryDefinition(toolkit, definitionEntry, nil, nil)
            if definitionEntry == entry then
                entry.resolvedDefinition = definition
                entry.resolvedXmlFilename = resolvedXml
            end
        end
        if definition ~= nil then
            if entry.isRiceField then
                local pumpLoaded, pumpError = MPTRiceFieldPreview.ensurePumpPreview(entry.sceneNode, definition, entry)
                if not pumpLoaded then
                    printWarning("[MPT] RiceField pump preview could not be loaded: " .. tostring(pumpError))
                end
            end
            addPreviewLoadSummary(
                summary.dynamicallyLoadedParts,
                MPTPreviewManager.loadDynamicallyLoadedParts(entry.sceneNode, definition, resolvedXml)
            )
        end
    end
    MPTPreviewManager.hideAuxiliaryNodes(entry.sceneNode)
end

function ModPlaceableToolkit:createPlaceablePreviewLoadState(options)
    options = options or {}
    if not options.skipInitialIndexRefresh then self:refreshPreviewNodeIndex() end
    local entries = self.placeablesCache or {}
    local husbandryEntries = {}
    local preplacedEntries = {}
    for _, entry in ipairs(entries) do
        if entry.hasHusbandryFence then table.insert(husbandryEntries, entry) end
        if entry.isPreplaced then table.insert(preplacedEntries, entry) end
    end
    return {
        entries = entries,
        husbandryEntries = husbandryEntries,
        preplacedEntries = preplacedEntries,
        finalIndexOptions = options.finalIndexOptions,
        phase = "placeables",
        index = 1,
        summary = createPreviewLoadSummary(),
        totalUnits = #entries * 2 + #husbandryEntries + 1
    }
end

function ModPlaceableToolkit:stepPlaceablePreviewLoad(state)
    local entries = state.entries
    if state.phase == "placeables" then
        local entry = entries[state.index]
        if entry == nil then
            state.phase = "index"
            state.index = 1
            return self:stepPlaceablePreviewLoad(state)
        end
        if entry.isPreplaced then
            -- A preplaced XML entry may intentionally omit #filename because
            -- its source XML belongs to the matching Scenegraph node. Defer it
            -- until the single index pass below instead of creating a temporary
            -- preview from an empty cache filename.
        elseif entry.status.previewLoaded then
            state.summary.alreadyLoaded = state.summary.alreadyLoaded + 1
        else
            local ok, err = self:recreateModPlaceableNodeFromConfig(entry)
            if ok then
                state.summary.loaded = state.summary.loaded + 1
            else
                state.summary.failed = state.summary.failed + 1
                printError(string.format("[MPT] [%s] %s", entry.runtimeKey, tostring(err)))
            end
        end
        local current = state.index
        state.index = state.index + 1
        return {
            completed = 1,
            text = string.format("Loading placeable previews %d / %d (%s)", current, #entries, tostring(entry.runtimeKey))
        }
    end

    if state.phase == "index" then
        self:refreshPreviewNodeIndex(state.finalIndexOptions)
        for _, entry in ipairs(state.preplacedEntries or {}) do
            if entry.status ~= nil and entry.status.previewLoaded then
                state.summary.alreadyLoaded = state.summary.alreadyLoaded + 1
            else
                state.summary.failed = state.summary.failed + 1
                printError(string.format(
                    "[MPT] [%s] Preplaced Scenegraph node could not be matched",
                    tostring(entry.runtimeKey)
                ))
            end
        end
        state.phase = "dynamicParts"
        state.index = 1
        return {completed = 1, text = "Indexing loaded and preplaced nodes"}
    end

    if state.phase == "dynamicParts" then
        local firstIndex = state.index
        local processed = 0
        while state.index <= #entries and processed < 5 do
            processDynamicPartsForEntry(self, entries[state.index], state.summary)
            state.index = state.index + 1
            processed = processed + 1
        end
        if processed == 0 then
            state.phase = "husbandryFences"
            state.index = 1
            return self:stepPlaceablePreviewLoad(state)
        end
        return {
            completed = processed,
            text = string.format("Loading dynamic parts %d / %d", math.min(firstIndex + processed - 1, #entries), #entries)
        }
    end

    if state.phase == "husbandryFences" then
        local entry = state.husbandryEntries[state.index]
        if entry == nil then
            state.phase = "finalize"
            return self:stepPlaceablePreviewLoad(state)
        end
        addPreviewLoadSummary(state.summary.husbandryFences, self:loadHusbandryFencePreviews({entry}))
        local current = state.index
        state.index = state.index + 1
        return {
            completed = 1,
            text = string.format("Loading husbandry fences %d / %d", current, #state.husbandryEntries)
        }
    end

    local summary = state.summary
    print(string.format("[MPT] startup load finished: %d loaded, %d existing, %d failed", summary.loaded, summary.alreadyLoaded, summary.failed))
    print(string.format("[MPT] husbandry fences: %d loaded, %d existing, %d failed", summary.husbandryFences.loaded, summary.husbandryFences.alreadyLoaded, summary.husbandryFences.failed))
    print(string.format("[MPT] dynamically loaded parts: %d loaded, %d existing, %d filtered, %d failed", summary.dynamicallyLoadedParts.loaded, summary.dynamicallyLoadedParts.alreadyLoaded, summary.dynamicallyLoadedParts.filtered, summary.dynamicallyLoadedParts.failed))
    state.phase = "done"
    return {completed = 0, text = "Placeable previews loaded", done = true, result = summary}
end

function ModPlaceableToolkit:loadAllPlaceablePreviews(options)
    local state = self:createPlaceablePreviewLoadState(options)
    while state.phase ~= "done" do
        local stepResult = self:stepPlaceablePreviewLoad(state)
        if stepResult.done then return stepResult.result end
    end
    return state.summary
end

function ModPlaceableToolkit:startPlaceablePreviewLoad(options)
    options = options or {}
    local state = self:createPlaceablePreviewLoadState(options)
    self.rebuildingPreviews = true
    local task, taskError = MPTDialog.runProgressTask({
        title = options.title or "Loading Placeable Previews",
        total = state.totalUnits,
        text = "Preparing placeable previews...",
        delayUpdates = 2,
        step = function()
            return self:stepPlaceablePreviewLoad(state)
        end,
        onComplete = function(summary)
            self.previewLoadTask = nil
            finishPreviewRebuild(self)
            finishPreviewLoad(self, summary, true)
            if options.onComplete ~= nil then options.onComplete(summary) end
        end,
        onError = function(message)
            self.previewLoadTask = nil
            finishPreviewRebuild(self)
            self:refreshPreviewNodeIndex()
            if self.ui ~= nil and not self.ui:refreshAllEntries(true, true) then
                self.ui:refreshWidgets(nil, true)
            end
            printError("[MPT] Background preview load failed: " .. tostring(message))
            self:setUIStatusSilent("Preview loading failed; see console")
            refreshViewport(true)
            if options.onError ~= nil then options.onError(message) end
        end
    })
    if task == nil then
        finishPreviewRebuild(self)
        return false, taskError
    end
    self.previewLoadTask = task
    return true, task
end

function ModPlaceableToolkit:collectUnsavedPreviewChanges(runtimeKeyFilter)
    local changes = {
        transforms = {},
        metadata = {},
        pendingFenceGroups = {},
        movedFenceGroups = {},
        movedWholeFenceGroups = {},
        fenceTransformErrors = {},
        pendingFencePointCount = 0,
        movedScenePointCount = 0,
        movedWholeFenceCount = 0,
        fencePointChangeCount = 0
    }
    local changedFencePoints = {}
    local function collectPreviewChange(node)
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey")
        local auxiliary = M79Utils.toBool(getUserAttribute(node, "mptAuxiliaryPreview"))
        local entry = not auxiliary and not string.isNilOrWhitespace(runtimeKey) and self.placeablesByRuntimeKey[runtimeKey] or nil
        if entry ~= nil and not entry.isFence and not entry.isRiceField then
            local difference = MPTValidation.getTransformDifference(entry, node)
            if difference ~= nil and difference.changed then
                table.insert(changes.transforms, {entry = entry, node = node})
            end
            if MPTPlaceableDetail.sceneChanged(entry, node) then
                table.insert(changes.metadata, {entry = entry, node = node})
            end
        end
    end

    local entries = self.placeablesCache or {}
    if string.isNilOrWhitespace(runtimeKeyFilter) then
        MPTPreviewManager.iteratePreviewNodes(collectPreviewChange)
    else
        local entry = self.placeablesByRuntimeKey[runtimeKeyFilter]
        if entry == nil then return changes end
        entries = {entry}
        local node = self.previewNodesByRuntimeKey[runtimeKeyFilter]
        if node ~= nil and node ~= 0 and entityExists(node)
            and M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly"))
            and MPTPreviewManager.getPreviewAttribute(node, "runtimeKey") == runtimeKeyFilter then
            collectPreviewChange(node)
        end
    end
    for _, entry in ipairs(entries) do
        local node = entry.isPreplaced and entry.sceneNode or nil
        if node ~= nil and node ~= 0 and entityExists(node) and not string.isNilOrWhitespace(entry.uniqueId) then
            if MPTPlaceableDetail.sceneChanged(entry, node) then
                table.insert(changes.metadata, {entry = entry, node = node})
            end
        end
    end
    for _, entry in ipairs(entries) do
        local variants = {
            {enabled = entry.isFence, auxiliary = false},
            {enabled = entry.hasHusbandryFence, auxiliary = true}
        }
        for _, variant in ipairs(variants) do
            if variant.enabled then
                local variantRuntimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, variant.auxiliary)
                local wrapper = self.previewNodesByRuntimeKey[variantRuntimeKey]
                local wholeFenceMove, transformError = prepareFenceTransform(entry, wrapper, variant.auxiliary)
                if transformError ~= nil then
                    table.insert(changes.fenceTransformErrors, {
                        entry = entry,
                        auxiliary = variant.auxiliary,
                        message = transformError
                    })
                elseif wholeFenceMove ~= nil then
                    changes.movedWholeFenceCount = changes.movedWholeFenceCount + 1
                    table.insert(changes.movedWholeFenceGroups, {
                        entry = entry,
                        auxiliary = variant.auxiliary,
                        wrapper = wrapper,
                        move = wholeFenceMove
                    })
                    local wholeFencePoints = variant.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
                    for _, point in ipairs(wholeFencePoints or {}) do
                        changedFencePoints[point] = true
                    end
                end
                local movedPoints = wholeFenceMove == nil and MPTFencePreview.getMovedScenePoints(entry, variant.auxiliary) or {}
                if #movedPoints > 0 then
                    changes.movedScenePointCount = changes.movedScenePointCount + #movedPoints
                    table.insert(changes.movedFenceGroups, {
                        entry = entry,
                        auxiliary = variant.auxiliary,
                        movedPoints = movedPoints
                    })
                    for _, moved in ipairs(movedPoints) do
                        changedFencePoints[moved.point] = true
                    end
                end
                local pendingPoints = MPTFencePreview.getPendingXmlPoints(entry, variant.auxiliary)
                if #pendingPoints > 0 then
                    changes.pendingFencePointCount = changes.pendingFencePointCount + #pendingPoints
                    table.insert(changes.pendingFenceGroups, {
                        entry = entry,
                        auxiliary = variant.auxiliary,
                        points = pendingPoints
                    })
                    for _, point in ipairs(pendingPoints) do
                        changedFencePoints[point] = true
                    end
                end
            end
        end
    end
    for _ in pairs(changedFencePoints) do
        changes.fencePointChangeCount = changes.fencePointChangeCount + 1
    end
    MPTPlaceableDetail.includeDrafts(self, changes, runtimeKeyFilter)
    return changes
end

function ModPlaceableToolkit:adoptMovedFencePoints(changes)
    local adoptedPointCount = 0
    for _, group in ipairs(changes.movedFenceGroups or {}) do
        local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, group.entry, group.auxiliary)
        if wrapper == nil then
            return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(resolveError))
        end
        sanitizeFenceWrapperTransform(wrapper, group.auxiliary)
        options.seriesIndex = group.seriesIndex
        -- Save builds one spatial index after all groups have adopted their moves.
        options.deferPlaceableJoins = true
        options.movedPoints = group.movedPoints
        resetFenceControlPointTilts(group.entry, group.auxiliary)
        MPTFencePreview.resetLockedControlPoints(group.entry, wrapper, group.auxiliary)
        local adopted, warnings, changedPointCount = MPTFencePreview.adoptMovedPoints(
            self,
            group.entry,
            wrapper,
            fenceXml,
            definition,
            options
        )
        if not adopted then
            return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(warnings))
        end
        local allowedPoints = {}
        for _, moved in ipairs(group.movedPoints or {}) do
            allowedPoints[moved.point] = true
            if moved.point.gateSegmentIndex ~= nil then
                local points = group.auxiliary and group.entry.husbandryFenceControlPoints or group.entry.fenceControlPoints
                local partner = points ~= nil and points[moved.point.gatePartnerPointIndex] or nil
                if partner ~= nil then allowedPoints[partner] = true end
            end
        end
        local allowedPointCount = 0
        for _ in pairs(allowedPoints) do allowedPointCount = allowedPointCount + 1 end
        if (changedPointCount or 0) > allowedPointCount then
            return false, string.format(
                "%s: Refusing to adopt %d fence points from %d detected candidate(s)",
                tostring(group.entry.runtimeKey),
                changedPointCount or 0,
                allowedPointCount
            )
        end
        for _, warning in ipairs(warnings or {}) do
            printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
        end
        local closed, reason = reconcileSnappedOpenings(self, group.entry, wrapper, fenceXml, definition, options)
        if not closed then return false, tostring(reason) end
        adoptedPointCount = adoptedPointCount + (changedPointCount or 0)
    end
    return true, adoptedPointCount
end

function ModPlaceableToolkit:adoptMovedWholeFences(changes)
    local adoptedPointCount = 0
    for _, group in ipairs(changes.movedWholeFenceGroups or {}) do
        local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, group.entry, group.auxiliary)
        if wrapper == nil then
            return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(resolveError))
        end
        options.selectionNode = group.wrapper
        local adopted, warnings, changedPointCount = MPTFencePreview.adoptWholeFenceMove(
            self,
            group.entry,
            wrapper,
            fenceXml,
            definition,
            options,
            group.move
        )
        if not adopted then
            return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(warnings))
        end
        adoptedPointCount = adoptedPointCount + (changedPointCount or 0)
        for _, warning in ipairs(warnings or {}) do
            printWarning(string.format("[MPT] %s (%s)", warning, tostring(fenceXml)))
        end
    end
    return true, adoptedPointCount
end

local function refreshAdoptedFenceChanges(toolkit, changes, adoptedGroups)
    local refreshed = {}
    for _, group in ipairs(adoptedGroups) do
        local runtimeKey = group.entry.runtimeKey
        if refreshed[runtimeKey] == nil then
            refreshed[runtimeKey] = toolkit:collectUnsavedPreviewChanges(runtimeKey)
        end
    end
    for _, field in ipairs({"pendingFenceGroups", "movedWholeFenceGroups", "fenceTransformErrors"}) do
        local groups = {}
        for _, group in ipairs(changes[field] or {}) do
            if refreshed[group.entry.runtimeKey] == nil then table.insert(groups, group) end
        end
        for _, group in ipairs(adoptedGroups) do
            local partial = refreshed[group.entry.runtimeKey]
            for _, item in ipairs(partial[field] or {}) do table.insert(groups, item) end
            partial[field] = nil
        end
        changes[field] = groups
    end
end

function ModPlaceableToolkit:saveUnsavedPreviewChanges(changes, options)
    if changes.detailError then return false, changes.detailError end
    if self.detailPending then return false, "XML saved, retry editor sync in Placeable details" end
    options = options or {}
    local fenceSaveSelection = captureFenceSaveSelection(self)
    local placeableSaveSelection
    if fenceSaveSelection == nil and not options.suppressUIRefresh and getNumSelected() == 1 then
        local node = getSelection(0)
        local entry = self.placeablesByRuntimeKey[self:getToolkitSelectionTarget(node)]
        placeableSaveSelection = capturePlaceableRootSaveSelection(self, entry, node)
    end
    if #(changes.fenceTransformErrors or {}) > 0 then
        local firstError = changes.fenceTransformErrors[1]
        return false, string.format("%s: %s", tostring(firstError.entry.runtimeKey), tostring(firstError.message))
    end
    local adoptedFencePoints = 0
    if changes.movedScenePointCount > 0 then
        local adopted, adoptResult = self:adoptMovedFencePoints(changes)
        if not adopted then
            return false, "Moved fence points could not be adopted: " .. tostring(adoptResult)
        end
        adoptedFencePoints = adoptResult or 0
        refreshAdoptedFenceChanges(self, changes, changes.movedFenceGroups)
    end
    local adoptedWholeFencePoints = 0
    if #(changes.movedWholeFenceGroups or {}) > 0 then
        local adopted, adoptResult = self:adoptMovedWholeFences(changes)
        if not adopted then
            return false, "Complete fence movement could not be adopted: " .. tostring(adoptResult)
        end
        adoptedWholeFencePoints = adoptResult or 0
        refreshAdoptedFenceChanges(self, changes, changes.movedWholeFenceGroups)
    end

    if #(changes.fenceTransformErrors or {}) > 0 then
        local firstError = changes.fenceTransformErrors[1]
        return false, string.format("%s: %s", tostring(firstError.entry.runtimeKey), tostring(firstError.message))
    end

    local placeableChanges = {}
    local placeableChangesByRuntimeKey = {}
    local function addPlaceableChange(change, transformChanged, metadataChanged)
        local runtimeKey = change.entry.runtimeKey
        local combined = placeableChangesByRuntimeKey[runtimeKey]
        if combined == nil then
            combined = {
                entry = change.entry,
                node = change.node,
                transformChanged = false,
                metadataChanged = false
            }
            placeableChangesByRuntimeKey[runtimeKey] = combined
            table.insert(placeableChanges, combined)
        end
        combined.transformChanged = combined.transformChanged or transformChanged
        combined.metadataChanged = combined.metadataChanged or metadataChanged
    end
    for _, transform in ipairs(changes.transforms or {}) do
        addPlaceableChange(transform, true, false)
    end
    for _, metadata in ipairs(changes.metadata or {}) do
        addPlaceableChange(metadata, false, true)
    end

    for _, placeableChange in ipairs(placeableChanges) do
        local attrs
        if placeableChange.entry.isPreplaced then
            attrs = MPTPlaceableMetadata.readPreplacedUserAttributes(placeableChange.node, placeableChange.entry)
            if attrs == nil then return false, "Preplaced metadata could not be read" end
            attrs.uniqueId = placeableChange.entry.uniqueId
            placeableChange.metadataOnly = true
        else
            local attrError
            attrs, attrError = buildTransformAttrsFromNode(placeableChange.node, placeableChange.entry)
            if attrs == nil then return false, tostring(attrError) end
        end
        placeableChange.attrs = attrs
        placeableChange.existingOnly = true
        placeableChange.syncMetadata = true
        local ready, reason = MPTPlaceableDetail.prepare(self, placeableChange, false)
        if not ready then return false, reason end
    end

    local hasTransforms = false
    for index = #placeableChanges, 1, -1 do
        local change = placeableChanges[index]
        if change.transformChanged then hasTransforms = true
        elseif #change.metadataFields == 0 then
            if change.draft then self.detailDrafts[change.entry.uniqueId] = nil end
            table.remove(placeableChanges, index)
        end
    end

    local preparedFenceGroups, preparedFencePointCount, prepareError, fencePlaceableMerges = prepareFencePointGroups(
        self,
        changes.pendingFenceGroups
    )
    if preparedFenceGroups == nil then
        return false, "Fence points could not be prepared: " .. tostring(prepareError)
    end
    if #placeableChanges == 0 and preparedFencePointCount == 0 then
        local _, fenceEditTarget = restoreFenceSaveSelection(self, fenceSaveSelection)
        return true, {
            fenceEditTarget = fenceEditTarget,
            transforms = 0,
            metadata = 0,
            normalizedTransforms = 0,
            fencePoints = 0,
            mergedFencePlaceables = 0,
            adoptedFencePoints = adoptedFencePoints,
            adoptedWholeFencePoints = adoptedWholeFencePoints
        }
    end

    local saved, transaction = MPTXmlTransaction.saveChanges(
        self,
        self.settings.placeablesConfigFilename,
        placeableChanges,
        preparedFenceGroups,
        {fencePlaceableMerges = fencePlaceableMerges, normalizeTransforms = hasTransforms}
    )
    if not saved then return false, transaction end

    local synced, syncError = MPTPlaceableDetail.finish(self, placeableChanges)
    if not synced then return false, syncError end
    local reconciled, completedMerges = reconcileSavedFenceGroups(self, preparedFenceGroups, transaction, fenceSaveSelection)
    if not reconciled then return false, completedMerges end
    if #completedMerges == 0 and (hasTransforms or preparedFencePointCount > 0) then
        self:loadPlaceablesCache({suppressUIRefresh = options.suppressUIRefresh})
    end
    remapFenceSaveSelectionForPlaceableMerges(fenceSaveSelection, completedMerges)
    local _, fenceEditTarget = restoreFenceSaveSelection(self, fenceSaveSelection)
    restorePlaceableRootSaveSelection(self, placeableSaveSelection)

    local writeResult = transaction.writeResult or {}
    local savedTransforms = writeResult.transforms or 0
    local savedMetadata = writeResult.metadata or 0
    local normalizedTransformEntries = writeResult.normalizedTransforms or 0
    local savedFencePoints = writeResult.fencePoints or 0
    local insertedFenceSegments = writeResult.fenceSegments or 0
    local removedFenceSegments = writeResult.removedFenceSegments or 0
    local backupFilename = transaction.backupFilename
    print(string.format(
        "[MPT] Saved one atomic XML transaction with %d changed preview transform(s), %d changed metadata set(s), %d fence point(s) from %d fence(s), %d inserted and %d removed fence segment(s), %d merged fence placeable(s), and %d additional normalized transform entry/entries; backup: %s",
        savedTransforms,
        savedMetadata,
        savedFencePoints,
        #preparedFenceGroups,
        insertedFenceSegments,
        removedFenceSegments,
        #completedMerges,
        normalizedTransformEntries,
        tostring(backupFilename)
    ))
    return true, {
        transforms = savedTransforms,
        metadata = savedMetadata,
        normalizedTransforms = normalizedTransformEntries,
        fencePoints = savedFencePoints,
        insertedFenceSegments = insertedFenceSegments,
        removedFenceSegments = removedFenceSegments,
        mergedFencePlaceables = #completedMerges,
        fencePlaceableMerges = completedMerges,
        fenceEditTarget = fenceEditTarget,
        adoptedFencePoints = adoptedFencePoints,
        adoptedWholeFencePoints = adoptedWholeFencePoints,
        backupFilename = backupFilename,
        transformBackupFilename = #placeableChanges > 0 and backupFilename or nil,
        fenceBackupFilename = #preparedFenceGroups > 0 and backupFilename or nil
    }
end

function ModPlaceableToolkit:clearTemporaryPreviewNodes(requireConfirmation, onComplete)
    if MPTPlaceableDetail.guard(self, "clearing previews", nil, function()
        self:clearTemporaryPreviewNodes(requireConfirmation, onComplete)
    end, function()
        if onComplete then onComplete(false, "Cancelled") end
    end) then return nil, "pending" end
    local function finish(success, result)
        if type(onComplete) == "function" then
            local callbackOk, callbackError = pcall(onComplete, success, result)
            if not callbackOk then
                printWarning("[MPT] Clear completion callback failed: " .. tostring(callbackError))
            end
        end
        return success, result
    end
    local temporaryRoot = MPTPreviewManager.getTemporaryRoot()
    local previewCount = #MPTPreviewManager.collectPreviewNodes()
    if temporaryRoot == nil and previewCount == 0 then
        print("[MPT] No temporary preview nodes to clear")
        self:setUIStatusSilent("No temporary previews to clear")
        return finish(true, 0)
    end

    local clearNodes = function()
        self.rebuildingPreviews = true
        resetPreviewSelection(self)
        removePreviewDrawListeners(self)

        local ok, removedCount = MPTPreviewManager.clearTemporaryRoot()
        if not ok then
            finishPreviewRebuild(self)
            local message = string.format("Refusing to delete unmarked node '%s'", ModPlaceableToolkit.TEMP_ROOT_NAME)
            self:setUIError(message)
            return finish(false, message)
        end

        _G["g_modPlaceableToolkitPreviewLoadSession"] = nil

        self.previewNodesByUniqueId = {}
        self.previewNodesByRuntimeKey = {}
        local cacheCallOk, cacheOk = pcall(self.loadPlaceablesCache, self, {suppressUIRefresh = true})
        if not cacheCallOk or not cacheOk then
            if not cacheCallOk then
                printError("[MPT] Clear cache reload failed: " .. tostring(cacheOk))
            else
                self:printUIIssues()
            end
            self:refreshPreviewNodeIndex()
            if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
            finishPreviewRebuild(self)
            local message = "Previews cleared, but XML reload failed; see console"
            self:setUIStatusSilent(message)
            refreshViewport(true)
            return finish(false, message)
        end
        if self.ui ~= nil and not self.ui:refreshAllEntries(true) then
            self.ui:refreshWidgets(nil, true)
        end
        finishPreviewRebuild(self)
        refreshViewport(true)
        self:setUIStatusSilent(string.format("Cleared %d temporary previews", removedCount))
        print(string.format("[MPT] Cleared %d temporary preview nodes", removedCount))
        return finish(true, removedCount)
    end

    local changes = self:collectUnsavedPreviewChanges()

    local saveChangesAndClear = function()
        local saved, saveError = self:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
        if not saved then
            local message = "Clear cancelled: " .. tostring(saveError)
            self:setUIError(message)
            return finish(false, message)
        end
        return clearNodes()
    end

    if requireConfirmation then
        if hasPreviewChanges(changes) then
            local prompt = string.format(
                "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) before clearing %d temporary previews?\n\nYes: save and clear. No: discard changes and clear.",
                #changes.transforms,
                #changes.metadata,
                changes.fencePointChangeCount,
                previewCount
            )
            self:setUIStatusSilent("Clear awaiting save decision")
            MPTDialog.showYesNo("Save changes before clearing?", prompt, function(saveChanges)
                if saveChanges then
                    saveChangesAndClear()
                else
                    clearNodes()
                end
            end)
            return nil, "pending"
        end
        return clearNodes()
    end

    return clearNodes()
end

function ModPlaceableToolkit:updateSelectedModPlaceableInXml(options)
    options = options or {}
    local selNode = getSelection(0)
    if selNode == 0 or selNode == nil then
        printError("[MPT] No node selected")
        return false, "No node selected"
    end
    local preplacedEntry = self:getSelectedPreplacedEntry(selNode)
    if preplacedEntry ~= nil then
        local ok, syncError, changed, backupFilename = self:syncSelectedPreplacedMetadata(preplacedEntry, selNode, options)
        if not ok then
            printError("[MPT] Preplaced metadata sync failed: " .. tostring(syncError))
            return false, syncError
        end
        local values = MPTPlaceableMetadata.readPreplacedUserAttributes(selNode, preplacedEntry) or {}
        local message = changed
            and string.format("Saved preplaced metadata: boughtWithFarmlandOverwrite=%s customImageFilename=%s (uniqueId=%s); position and rotation unchanged", tostring(values.boughtWithFarmlandOverwrite), tostring(values.customImageFilename), tostring(preplacedEntry.uniqueId))
            or string.format("No XML changes: preplaced metadata is already unchanged for %s; position and rotation unchanged", tostring(preplacedEntry.uniqueId))
        if backupFilename ~= nil then
            print("[MPT] XML backup created: " .. backupFilename)
        end
        return true, nil, changed, message
    end
    local uniqueId = MPTPreviewManager.getPreviewAttribute(selNode, "uniqueId")
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil or entry.uniqueId ~= uniqueId then
        entry = self.placeablesByUniqueId[uniqueId]
    end
    local attrs, err = buildTransformAttrsFromNode(selNode, entry)
    if attrs == nil then
        printError("[MPT] " .. tostring(err))
        return false, err
    end
    if entry == nil then
        return false, "Selected preview is missing from the XML cache; reload before saving"
    end

    local saved, transaction = MPTXmlTransaction.saveChanges(self, self.settings.placeablesConfigFilename, {{
        entry = entry,
        attrs = attrs,
        requireUniqueId = true,
        syncMetadata = true
    }}, nil, {skipUnchangedWrite = true})
    if not saved then
        local message = "Could not update placeables.xml: " .. tostring(transaction)
        printError("[MPT] " .. message)
        return false, message
    end
    self:loadPlaceablesCache({suppressUIRefresh = options.suppressUIRefresh})
    print("[MPT] XML backup created: " .. transaction.backupFilename)

    local writeResult = transaction.writeResult
    local changed = writeResult.transforms > 0
    local metadataChanged = writeResult.metadata > 0
    local normalizedEntryCount = writeResult.normalizedTransforms
    local message = (changed or metadataChanged)
        and string.format("Saved placeable: transformChanged=%s metadataChanged=%s position=%s rotation=%s (uniqueId=%s); normalized %d additional XML transform entry/entries", tostring(changed), tostring(metadataChanged), tostring(attrs.position), tostring(attrs.rotation), tostring(attrs.uniqueId), normalizedEntryCount)
        or (normalizedEntryCount > 0
            and string.format("Selected transform unchanged; normalized %d XML transform entry/entries", normalizedEntryCount)
            or string.format("No XML changes: placeable transform and metadata are already unchanged (uniqueId=%s)", tostring(attrs.uniqueId)))
    return true, nil, changed or metadataChanged, message
end

function ModPlaceableToolkit:CheckDependencies(options)
    options = options or {}
    local removableModNames = options.removableModNames or {}
    if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) then
        printError("[MPT] CheckDependencies: placeablesConfigFilename ist nicht gesetzt.")
        return nil
    end

    -- 1) Collect required mods from placeables.xml.
    local requiredMods = {}

    local cfg = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if cfg == nil then
        printError("[MPT] CheckDependencies: Konnte placeables.xml nicht laden: " .. tostring(self.settings.placeablesConfigFilename))
        return nil
    end

    for _, key in cfg:iterator("placeables.placeable") do
        local modName = cfg:getString(key .. "#modName")
        if not string.isNilOrWhitespace(modName) then
            requiredMods[modName] = true
        end
    end

    cfg:delete()

    -- Keep dependencies used by vehicles in the adjacent vehicles.xml and add
    -- any that are missing. A mod can provide both vehicles and placeables.
    local vehiclesConfigFilename = options.vehiclesConfigFilename
    if string.isNilOrWhitespace(vehiclesConfigFilename) then
        vehiclesConfigFilename = M79Utils.dirname(self.settings.placeablesConfigFilename) .. "/vehicles.xml"
    end
    vehiclesConfigFilename = M79Utils.normalizeSlashes(vehiclesConfigFilename)
    if fileExists(vehiclesConfigFilename) then
        local vehicles = XMLFile.load("vehicleConfig", vehiclesConfigFilename)
        if vehicles == nil then
            printError("[MPT] CheckDependencies: Konnte vehicles.xml nicht laden: " .. tostring(vehiclesConfigFilename))
            return nil
        end
        for _, key in vehicles:iterator("vehicles.vehicle") do
            local modName = vehicles:getString(key .. "#modName")
            if not string.isNilOrWhitespace(modName) then
                requiredMods[modName] = true
            end
        end
        vehicles:delete()
    end

    -- 2) Resolve the modDesc.xml path, using the override when provided.
    local modDescFilename = self.settings.modDescFilename
    if string.isNilOrWhitespace(modDescFilename) then
        local p = M79Utils.normalizeSlashes(self.settings.placeablesConfigFilename)

        -- Use the directory before "/maps/" as the mod root.
        local modRoot = p:match("^(.-)/maps/")
        if not string.isNilOrWhitespace(modRoot) then
            modDescFilename = modRoot .. "/modDesc.xml"
        else
            -- Fall back to moving four directories up from placeables.xml.
            local up = p
            for i = 1, 4 do
                up = M79Utils.dirname(up)
            end
            modDescFilename = M79Utils.normalizeSlashes(up) .. "/modDesc.xml"
        end
    end

    modDescFilename = M79Utils.normalizeSlashes(modDescFilename)
    local ownModName = M79Utils.dirname(modDescFilename):match("([^/]+)$")
    if not string.isNilOrWhitespace(ownModName) then
        requiredMods[ownModName] = nil
    end

    -- 3) Load modDesc.xml.
    local md = XMLFile.load("modDesc", modDescFilename)
    if md == nil then
        printError("[MPT] CheckDependencies: Konnte modDesc.xml nicht laden: " .. tostring(modDescFilename))
        return nil
    end

    -- Find the dependency element under either supported XML root.
    local depRoot = "modDesc.dependencies"
    if not md:hasProperty(depRoot) and md:hasProperty("dependencies") then
        depRoot = "dependencies"
    end

    -- 4) Read existing dependencies in their original order.
    local depEntries = {}

    if md:hasProperty(depRoot) then
        for _, dkey in md:iterator(depRoot .. ".dependency") do
            local name = md:getString(dkey)
            table.insert(depEntries, {
                key = dkey,
                name = name
            })
        end
    end

    -- 5) Keep existing dependencies except duplicates, the map mod itself,
    --    and explicitly removable placeable mods that are no longer required.
    --    Other dependencies may still be needed, for example by vehicles.xml.
    local desiredDependencies = {}
    local desiredSet = {}
    local removedNames = {}
    for _, e in ipairs(depEntries) do
        local shouldKeep = not string.isNilOrWhitespace(e.name)
            and e.name ~= ownModName
            and not desiredSet[e.name]
            and (requiredMods[e.name] or not removableModNames[e.name])
        if shouldKeep then
            desiredSet[e.name] = true
            table.insert(desiredDependencies, e.name)
        else
            table.insert(removedNames, tostring(e.name or ""))
        end
    end

    -- 6) Append missing dependencies in sorted order.
    local missing = {}
    for modName, _ in pairs(requiredMods) do
        if not desiredSet[modName] then
            table.insert(missing, modName)
        end
    end
    table.sort(missing)

    for _, modName in ipairs(missing) do
        desiredSet[modName] = true
        table.insert(desiredDependencies, modName)
    end

    local added = #missing
    local removed = #removedNames
    if added > 0 or removed > 0 then
        for index = #depEntries, 1, -1 do
            md:removeProperty(depEntries[index].key)
        end
        for index, modName in ipairs(desiredDependencies) do
            md:setString(string.format("%s.dependency(%d)", depRoot, index - 1), modName)
        end
        md:save()
    end
    md:delete()

    if not options.suppressMessage then
        self:setUIStatusSilent(string.format("Dependencies updated: %d added, %d removed", added, removed))
    end
    print(string.format("[MPT] CheckDependencies: modDesc.xml abgeglichen. Added=%d Removed=%d (%s)", added, removed, modDescFilename))
    return {added = added, removed = removed, unused = removed, filename = modDescFilename}
end

ModPlaceableToolkit.new()
