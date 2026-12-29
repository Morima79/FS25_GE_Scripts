-- Name: MPTSettings
-- Description: Map profiles, path detection and window settings for ModPlaceableToolkit
-- Hide: yes

MPTSettings = {}

function MPTSettings.install(ModPlaceableToolkit)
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
        "autoPanelLength",
        "showGroups",
        "showComments",
        "toolbarTab",
        "detailView",
        "dialogOffsetX",
        "dialogOffsetY",
        "windowX",
        "windowY",
        "windowWidth",
        "windowHeight",
        "groupWindowX",
        "groupWindowY",
        "groupWindowWidth",
        "groupWindowHeight"
    }
    ModPlaceableToolkit.MAP_SETTING_TYPES = {
        autoJump = "bool",
        autoJumpFencePoints = "bool",
        autoPanelLength = "bool",
        showGroups = "bool",
        showComments = "bool",
        dialogOffsetX = "int",
        dialogOffsetY = "int",
        windowX = "int",
        windowY = "int",
        windowWidth = "int",
        windowHeight = "int",
        groupWindowX = "int",
        groupWindowY = "int",
        groupWindowWidth = "int",
        groupWindowHeight = "int"
    }

    local settingsFilename = "modPlaceableToolkit.xml"

    -- GE returns its versioned user directory. Keep profiles in a sibling
    -- directory so every editor version for this Windows user sees the same file.
    local function sharedSettingsPath(editorFolder)
        local parent = M79Utils.dirname(M79Utils.normalizeSlashes(editorFolder):gsub("/+$", ""))
        if M79Utils.isBlank(parent) then return nil end
        return M79Utils.joinPath(parent, "ModPlaceableToolkit/" .. settingsFilename)
    end

    local defaultSettingsPath = sharedSettingsPath(getAppDataPath())
    ModPlaceableToolkit.SETTINGS_PATH = defaultSettingsPath

    function ModPlaceableToolkit.prepareSettings(editorFolder)
        local path = sharedSettingsPath(editorFolder)
        if not path or fileExists(path) then return path end
        local directory = M79Utils.dirname(path)
        if not folderExists(directory) then
            createFolder(directory)
            if not folderExists(directory) then return nil end
        end
        local legacy = M79Utils.joinPath(editorFolder, settingsFilename)
        if fileExists(legacy) then
            local xml = XMLFile.load("mptLegacySettings", legacy)
            if not xml then return nil end
            local valid = xml:getRootName() == "settings"
            xml:delete()
            -- Preserve every map and unknown fields. Never replace another
            -- session's settings or remove the previous GE version's copy.
            if not valid or not MPTFileOperations.copyVerified(legacy, path, false) then return nil end
        end
        return path
    end

    local defaultModsFolder
    local function getDefaultMapSetting(settingName)
        if settingName == "modExtractFolder" then
            defaultModsFolder = defaultModsFolder or MPTPathResolver.defaultModsFolder()
            return defaultModsFolder
        end
        if settingName == "autoJump" or settingName == "showGroups" or settingName == "showComments" then return false end
        if settingName == "autoJumpFencePoints" or settingName == "autoPanelLength" then return true end
        if settingName == "toolbarTab" then return "placeables" end
        if settingName == "detailView" then return "automatic" end
        if settingName == "windowX" then return ModPlaceableToolkit.DEFAULT_WINDOW_X end
        if settingName == "windowY" then return ModPlaceableToolkit.DEFAULT_WINDOW_Y end
        if settingName == "windowWidth" then return ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH end
        if settingName == "windowHeight" then return ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT end
        if ModPlaceableToolkit.MAP_SETTING_TYPES[settingName] == "int" then return nil end
        return ""
    end

    function ModPlaceableToolkit.defaultMapSettings()
        local settings = {}
        for _, name in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            settings[name] = getDefaultMapSetting(name)
        end
        return settings
    end

    local function getMapSettingXmlPath(key, settingName)
        local compactPaths = {
            dialogOffsetX = ".dialog#offsetX",
            dialogOffsetY = ".dialog#offsetY",
            windowX = ".window#x",
            windowY = ".window#y",
            windowWidth = ".window#width",
            windowHeight = ".window#height",
            groupWindowX = ".groupWindow#x",
            groupWindowY = ".groupWindow#y",
            groupWindowWidth = ".groupWindow#width",
            groupWindowHeight = ".groupWindow#height"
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
        local value = xmlFile:getString(settingPath, defaultValue)
        if settingName == "modExtractFolder" then
            local legacy = getAppDataPath() .. "GE_ModCache/"
            if M79Utils.isBlank(value) or (value == legacy and not folderExists(legacy)) then
                return defaultValue
            end
        end
        return value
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
        return not string.isNilOrWhitespace(sceneName) and sceneName or MPTLocalization.text("unknownMap")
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

    -- Keep local edits separate from a freshly read profile. Changing the
    -- window size in one editor must not revert another editor's folder.
    local function profileValue(self, name)
        if name == "placeablesConfigFilename" and self.sessionMapXml then return self.sessionMapXml end
        return self.settings[name]
    end

    local function rememberSettings(self)
        local id, _, sceneKey = self:getCurrentMapSettingsIdentity()
        local baseline = {mapId=id, sceneKey=sceneKey}
        for _, name in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            baseline[name] = profileValue(self, name)
        end
        self.settingsBaseline = baseline
    end

    function ModPlaceableToolkit:updateCurrentMapSettingsProfile()
        local mapId, sceneFilename, sceneKey = self:getCurrentMapSettingsIdentity()
        if string.isNilOrWhitespace(mapId) and sceneKey == nil then
            return false
        end

        self.mapSettingsProfiles = self.mapSettingsProfiles or {}
        local profile = self:findMapSettingsProfile(mapId, sceneKey)
        local baseline = profile and self.settingsBaseline
        if baseline and (baseline.mapId ~= mapId or baseline.sceneKey ~= sceneKey) then baseline = nil end
        if profile == nil then
            profile = {}
            table.insert(self.mapSettingsProfiles, profile)
        end
        profile.mapId = mapId or ""
        profile.sceneFilename = not string.isNilOrWhitespace(sceneFilename) and M79Utils.normalizeSlashes(sceneFilename) or ""
        for _, settingName in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
            local value = profileValue(self, settingName)
            if not baseline or value ~= baseline[settingName] then
                profile[settingName] = value
            end
        end
        return true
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
        local path = ModPlaceableToolkit.SETTINGS_PATH
        -- Isolated test sessions explicitly override SETTINGS_PATH.
        if path == defaultSettingsPath then
            local ok, prepared = pcall(ModPlaceableToolkit.prepareSettings, getAppDataPath())
            if not ok or not prepared then
                self.settingsLoadFailed = true
                printWarning("[MPT] " .. MPTLocalization.text("settingsMigration", "path", tostring(path)))
                return false
            end
        end
        self.settingsLoadFailed = nil
        if not fileExists(path) then
            rememberSettings(self)
            return true
        end
        local xmlFile = XMLFile.load("placeableToolkitSettings", path)
        if not xmlFile or xmlFile:getRootName() ~= "settings" then
            if xmlFile then xmlFile:delete() end
            self.settingsLoadFailed = true
            printWarning("[MPT] " .. MPTLocalization.text("settingsMigration", "path", path))
            return false
        end
        self.mapSettingsProfiles = readMapSettingsProfiles(xmlFile)
        xmlFile:delete()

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

        rememberSettings(self)
        return true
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
        if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) or not fileExists(self.settings.placeablesConfigFilename)
            or not MPTDependencies.owner(self.settings.placeablesConfigFilename, definition.modDescFilename) then
            self.settings.placeablesConfigFilename = selectedCandidate.filename
        end
        self:saveSettings()

        print(string.format("[MPT] configured placeables.xml for map '%s': %s", tostring(selectedCandidate.id), tostring(self.settings.placeablesConfigFilename)))
        return true
    end

    local function writeProfiles(self, xmlFile)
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

        return saveXMLFileToMemory(xmlFile.handle)
    end

    local function saveProfiles(self)
        if self.settingsLoadFailed then
            return false, MPTLocalization.text("settingsMigration", "path", tostring(ModPlaceableToolkit.SETTINGS_PATH))
        end
        local path = ModPlaceableToolkit.SETTINGS_PATH
        local files = MPTFileOperations
        local exists = fileExists(path)
        local key = files.newSuffix()
        local original = exists and files.hash(path, key)
        if exists then
            local existing = XMLFile.load("placeableToolkitSettingsMerge", path)
            if not existing then return false end
            local ok, profiles = pcall(function()
                if existing:getRootName() == "settings" then return readMapSettingsProfiles(existing) end
            end)
            existing:delete()
            if not ok or not profiles or not original then return false end
            self.mapSettingsProfiles = profiles
        end
        -- Compare the fresh disk profile, including its path after a map move.
        -- Another editor may have added profiles since our previous save.
        if exists then
            local id, scene, sceneKey = self:getCurrentMapSettingsIdentity()
            local current = self:findMapSettingsProfile(id, sceneKey)
            if current and current.mapId == (id or "") and current.sceneFilename == M79Utils.normalizeSlashes(scene) then
                local unchanged = true
                for _, name in ipairs(ModPlaceableToolkit.MAP_SETTING_NAMES) do
                    if current[name] ~= profileValue(self, name) then unchanged = false break end
                end
                if unchanged then return true end
            end
        end
        if not self:updateCurrentMapSettingsProfile() then return false end
        local xml = XMLFile.create("placeableToolkitSettings", path, "settings")
        if not xml then return false end
        local ok, text = pcall(writeProfiles, self, xml)
        xml:delete()
        if not ok or type(text) ~= "string" or text == "" then return false end

        return files.withStage(text, function(stage)
            local check = XMLFile.load("mptCheckSettings", stage)
            if not check then return false end
            local valid = check:getInt("settings.maps#version") == ModPlaceableToolkit.MAP_SETTINGS_VERSION
                and check:getNumOfElements("settings.maps.map") == #self.mapSettingsProfiles
            check:delete()
            if not valid then return false end
            local backup = path .. "." .. key .. ".tmp"
            if exists then
                if fileExists(backup) or not files.copyVerified(path, backup, false) then return false end
                if files.hash(backup, key) ~= original or not files.sameContents(path, backup) then
                    deleteFile(backup)
                    return false, MPTLocalization.message("changedDuringBackup")
                end
            elseif fileExists(path) then
                return false, MPTLocalization.message("changedDuringBackup")
            end
            if not files.copyVerified(stage, path, exists) then
                if exists then return false, MPTLocalization.message("unsafeRecovery", "path", backup) end
                return false
            end
            if exists then deleteFile(backup) end
            return true
        end)
    end

    function ModPlaceableToolkit:saveSettings()
        local ok, saved, reason = pcall(saveProfiles, self)
        if ok and saved then
            rememberSettings(self)
            return true
        end
        local message = MPTLocalization.text("settingsFailure", "reason",
            tostring(not ok and saved or reason or MPTLocalization.message("settingsInvalid")))
        printWarning("[MPT] " .. message)
        if self.ui then self:setUIError(message) end
        return false, message
    end

    function ModPlaceableToolkit:resetWindowGeometry()
        self.settings.windowWidth = ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH
        self.settings.windowHeight = ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT
        self.skipWindowGeometrySave = true
        self:saveSettings()

        self:setUIStatusSilent(MPTLocalization.text("sizeReset"))
        print("[MPT] window size reset; reopen the toolkit to apply the default size")
        self:close()
    end

    function ModPlaceableToolkit:saveWindowGeometry(window, prefix)
        window = window or self.window
        prefix = prefix or "window"
        if window == nil then return end
        local x, y = window:getPosition()
        local width, height = window:getSize()
        if not width or not height or width <= 0 or height <= 0 then return end
        if x ~= nil then self.settings[prefix .. "X"] = x end
        if y ~= nil then self.settings[prefix .. "Y"] = y end
        self.settings[prefix .. "Width"] = width
        self.settings[prefix .. "Height"] = height
        self:saveSettings()
        print(string.format("[MPT] saved %s geometry %d x %d at %s, %s", prefix, width, height, tostring(x), tostring(y)))
    end
end
