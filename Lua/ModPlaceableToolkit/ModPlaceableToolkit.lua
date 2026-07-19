-- Author:Morima79
-- Name:ModPlaceableToolkit
-- Namespace: local
-- Description:
-- Icon:iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAABHNCSVQICAgIfAhkiAAAAdpJREFUOI21kr1rk1EUxn/nzZsQIYNTyCBUJJi8i92cFKlkS7V7jNA9g4vp0D9ASvI/CGLGQoeaRagtdA2FCuGFNkMQGohgwI8Kyf04DmlDG4gUwbPcy+WcH895ngv/s1rwugX+X4f1e6mkg0JBW6CL+oIFw/752hokk+qAx4UCiyAy//BzfV0xBh2Pcd0u7TimHEV8cw6vyv3TU1kI+FWrKcZgj450OByK7O2p9146xSLlKNKv1uJBoiuQ4FLy+caGkkphDg/50OlIYn8f773kcjkenpzQjmPJhqE4VT7n8/6agvPNTU8iwWR7m3Ycy6N+XzOZjACqqsLF5WM2SzmKpG+Mdns9qYKEAHjPZGdHJgcHPJlMSCaTYq1FderbxSkrZ2f8Bu6WSgT5PPR6hAA7W1tyXK/zyhhEBGPMTGE6nabRaMx8qtVqvFldleVmE2AKqILUQa21+u79WxERFRF5+WJdnXMi956hqP44n2CtFUCrF/6FV1MwxkgYhjN3lpaWGAwGfDr6MlNkzJ1rsc8DkEAQRMbjMYA451i5fTwz3NplADcPSDJdgSAIBND0rTQAo9GISqVymQjGGHZ3d58CCcBdfogUUKzX68fcoJrN5gMgBuxN+v9afwDko+FPXNsnygAAAABJRU5ErkJgggBcAEMAqK5DAUkLAIBcAFIARQBHAEkAUwBUAFIAWQBcAFUAUwBFAFIAXABTAC0AMQAtADUALQAyADEALQAxADkAMgA3ADMAMwA5ADIAMwAtADEAMAAyADMAOQAzADYAMgAxADQALQAyADAANAA2ADIANwA4ADMAOQAxAC0AMQAwADAAMQBfAEMAbABhAHMAcwBlAHMAXABDAEwAUwBJAEQAXAB7ADkAYQBjADkAZgBiAGUAMQAtAGUAMABhADIALQA0AGEAZAA2AC0AYgA0AGUAZQAtAGUAMgAxADIAMAAxADMAZQBhADkAMQA3AH0AXABJAG4AUAByAG8AYwBTAGUAcgB2AGUAcgAzADIAAAAAAG1sWOJMLgAAAHYDAAAAAAYAAAAAAAAAAAAAAAAAAADJPd4AYgBpAG4AAAASAE4AMQAAAAAAT1iUWRAAZGF0YQAAOgAJAAQA774HVzZtbFjiTC4AAAB8AwAAAAAKAAAAAAAAAAAAAAAAAAAAv33kAGQAYQB0AGEAAAAUAE4AMQAAAAAAaFg8XxAAbWFwcwAAOgAJAAQA774HV1VtbFjjTC4AAADFJAUAAAAFAAAAAAAAAAAAAAAAAAAA3hGOAG0AYQBwAHMAAAAUAFAAMQ==
-- Hide: no
-- AlwaysLoaded: no
-- Version: 1.0.0

-- includes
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

    printError(string.format("ModPlaceableToolkit: required file '%s' not found", filename))
    return false
end

if not sourceToolkitFile("M79Utils.lua") then
    return
end
if not sourceToolkitFile("MPTPlaceablesCache.lua") then
    return
end
if not sourceToolkitFile("MPTPreviewManager.lua") then
    return
end
if not sourceToolkitFile("MPTPathResolver.lua") then
    return
end
if not sourceToolkitFile("MPTUI.lua") then
    return
end
if not sourceToolkitFile("MPTValidation.lua") then
    return
end

ModPlaceableToolkit = {}
ModPlaceableToolkit.WINDOW_WIDTH = 600
ModPlaceableToolkit.WINDOW_HEIGHT = -1

ModPlaceableToolkit.SETTINGS_PATH = getAppDataPath() .. "modPlaceableToolkit.xml"
ModPlaceableToolkit.MOD_GRP_NAME = "ModPlaceables"
ModPlaceableToolkit.TEMP_ROOT_NAME = MPTPreviewManager.TEMP_ROOT_NAME
ModPlaceableToolkit.PREVIEW_PREFIX = MPTPreviewManager.PREVIEW_PREFIX

-- GE closes the toolkit window before another user script starts. Keep only
-- the class globally accessible so Test.lua can create a windowless context.
_G["g_modPlaceableToolkitClass"] = ModPlaceableToolkit

function ModPlaceableToolkit.new()
    local self = setmetatable({}, { __index = ModPlaceableToolkit })

    self.window = nil

    if g_currentPlaceableToolkitDialog ~= nil then
        g_currentPlaceableToolkitDialog:close()
    end

    self.settings = {
        modExtractFolder = getAppDataPath() .. "GE_ModCache/",
        placeablesConfigFilename = "",
        lastPlaceableConfig = "",
        windowX = -1,
        windowY = -1,
        windowWidth = 1050,
        windowHeight = 1000
    }

    self.pendingUniqueIds = {}
    self.placeablesCache = {}
    self.placeablesByUniqueId = {}
    self.placeablesByRuntimeKey = {}
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    self.modNames = {}
    self.validationIssues = {}

    self:loadSettings()
    self:autoDetectPlaceablesConfigFilename()
    self:loadPlaceablesCache()
    self:loadAllPlaceablePreviews()

    self:generateUI()

    g_currentPlaceableToolkitDialog = self

    self.saveListener = addEventListener(HookType.ON_SAVE, self.onSave, self)

    return self
end

function ModPlaceableToolkit.newHeadless()
    local self = setmetatable({}, { __index = ModPlaceableToolkit })

    self.window = nil
    self.isHeadless = true
    self.settings = {
        modExtractFolder = getAppDataPath() .. "GE_ModCache/",
        placeablesConfigFilename = "",
        lastPlaceableConfig = "",
        windowX = -1,
        windowY = -1,
        windowWidth = 1050,
        windowHeight = 1000
    }
    self.pendingUniqueIds = {}
    self.placeablesCache = {}
    self.placeablesByUniqueId = {}
    self.placeablesByRuntimeKey = {}
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    self.modNames = {}
    self.validationIssues = {}

    self:loadSettings()
    self:autoDetectPlaceablesConfigFilename()
    self:loadPlaceablesCache()

    return self
end

function ModPlaceableToolkit:loadSettings()
    local xmlFile = XMLFile.loadIfExists("placeableToolkitSettings", ModPlaceableToolkit.SETTINGS_PATH)
    if xmlFile == nil then
        return
    end

    self.settings.modExtractFolder = xmlFile:getString("settings.modExtractFolder", self.settings.modExtractFolder)
    self.settings.placeablesConfigFilename = xmlFile:getString("settings.placeablesConfig", self.settings.placeablesConfigFilename)
    self.settings.lastPlaceableConfig = xmlFile:getString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)
    self.settings.windowX = xmlFile:getInt("settings.window#x", self.settings.windowX)
    self.settings.windowY = xmlFile:getInt("settings.window#y", self.settings.windowY)
    self.settings.windowWidth = xmlFile:getInt("settings.window#width", self.settings.windowWidth)
    self.settings.windowHeight = xmlFile:getInt("settings.window#height", self.settings.windowHeight)

    xmlFile:delete()
end

function ModPlaceableToolkit:findMapModDescFilename()
    local sceneFilename = getSceneFilename()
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

function ModPlaceableToolkit:autoDetectPlaceablesConfigFilename()
    local sceneFilename = getSceneFilename()
    local modDescFilename = self:findMapModDescFilename()
    if string.isNilOrWhitespace(modDescFilename) then
        return false
    end

    local xmlFile = XMLFile.load("mptModDesc", modDescFilename)
    if xmlFile == nil or not xmlFile:hasProperty("modDesc.maps") then
        if xmlFile ~= nil then
            xmlFile:delete()
        end
        return false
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
    if selectedCandidate == nil then
        printWarning(string.format("ModPlaceableToolkit: Could not uniquely match scene '%s' to a map in '%s'", tostring(sceneFilename), tostring(modDescFilename)))
        return false
    end

    self.settings.modDescFilename = modDescFilename
    self.settings.placeablesConfigFilename = selectedCandidate.filename
    self:saveSettings()

    print(string.format("ModPlaceableToolkit: detected placeables.xml for map '%s': %s", tostring(selectedCandidate.id), tostring(selectedCandidate.filename)))
    return true
end

function ModPlaceableToolkit:saveSettings()
    local xmlFile = XMLFile.create("placeableToolkitSettings", ModPlaceableToolkit.SETTINGS_PATH, "settings")
    if xmlFile == nil then
        return
    end

    xmlFile:setString("settings.modExtractFolder", self.settings.modExtractFolder)
    xmlFile:setString("settings.placeablesConfig", self.settings.placeablesConfigFilename)
    xmlFile:setString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)
    xmlFile:setInt("settings.window#x", self.settings.windowX)
    xmlFile:setInt("settings.window#y", self.settings.windowY)
    xmlFile:setInt("settings.window#width", self.settings.windowWidth)
    xmlFile:setInt("settings.window#height", self.settings.windowHeight)

    xmlFile:save()
    xmlFile:delete()
end

function ModPlaceableToolkit:generateLegacyUI()
    local frameRowSizer = UIRowLayoutSizer.new()
    self.window = UIWindow.new(frameRowSizer, "Mod-Placeable Toolkit")

    local borderSizer = UIRowLayoutSizer.new()
    UIPanel.new(frameRowSizer, borderSizer, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local rowSizer = UIRowLayoutSizer.new()
    UIPanel.new(borderSizer, rowSizer, -1, -1, ModPlaceableToolkit.WINDOW_WIDTH, ModPlaceableToolkit.WINDOW_HEIGHT, BorderDirection.ALL, 10, 1)

    local title = UILabel.new(rowSizer, "Map Placeables Config", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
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
    UIButton.new(rowSizer, "Create Placeable (Referenced)", function() self:createPlaceable(true) end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)
    UIButton.new(rowSizer, "Create Placeable (Imported)", function() self:createPlaceable(false) end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)

    -- =============================================================
    -- Mod Extension
    -- =============================================================
    title = UILabel.new(rowSizer, "Mod Extract Folder", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)

    local modExtractFolderColumnLayout = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, modExtractFolderColumnLayout, -1, -1, -1, -1, BorderDirection.BOTTOM, 10)
    self.modExtractFolderText = UITextArea.new(modExtractFolderColumnLayout, self.settings.modExtractFolder, TextAlignment.LEFT, true, false, -1, -1, -1, -1, BorderDirection.RIGHT, 5, 1)
    local onSelectModExtractFolder = function()
        local folder = openDirDialog(self.settings.modExtractFolder)
        self:setModExtractFolder(folder)
    end
    UIButton.new(modExtractFolderColumnLayout, "🗁", onSelectModExtractFolder, nil, -1, -1, 25, -1)
    local onClearModExtractFolder = function()
        self:setModExtractFolder(getAppDataPath() .. "GE_ModCache/")
    end
    UIButton.new(modExtractFolderColumnLayout, "X", onClearModExtractFolder, nil, -1, -1, 25, -1)

    -- Abschnitt Mod Placeables
    title = UILabel.new(rowSizer, "Mod Placeables", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)

    -- UIButton.new(columnSizer, "Extract Mod ZIP to Extract Folder", function() self:extractModZipToExtractFolder() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 2, 1)

    local columnSizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, columnSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    UIButton.new(columnSizer, "Import Mod Placeable XML (from Extract Folder)", function() self:importModPlaceableRefAndCreateEntry() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 2, 1)
    UIButton.new(columnSizer, "Load from placeable.xml", function() self:loadAllModPlaceablesFromXml() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 2, 1)

    columnSizer = UIColumnLayoutSizer.new()
    UIPanel.new(rowSizer, columnSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    UIButton.new(columnSizer, "Update selected Placeable in XML", function() self:updateSelectedModPlaceableInXml() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 2, 1)
    UIButton.new(columnSizer, "Update ModPlaceables Position/Rotation", function() self:updateModPlaceablesPosRot() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 2, 1)

    UIButton.new(rowSizer, "Clear Temporary Preview Nodes", function() self:clearTemporaryPreviewNodes(true) end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 10, 1)

    -- =============================================================
    -- Validate
    -- =============================================================
    title = UILabel.new(rowSizer, "Validate", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    title:setBold(true)
    UIHorizontalLine.new(rowSizer, -1, -1, -1, -1, BorderDirection.BOTTOM, 5)
    UIButton.new(rowSizer, "Validate Placeables", function() self:validatePlaceables() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)
    UIButton.new(rowSizer, "Validate Release State", function() self:validateNoTemporaryPreviewNodes() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)
    UIButton.new(rowSizer, "Check Dependencies", function() self:CheckDependencies() end, self, -1, -1, -1, -1, BorderDirection.BOTTOM, 15, 1)

    -- layout and show window
    self.window:setOnCloseCallback(function() self:onClose() end)
    self.window:showWindow()
end

function ModPlaceableToolkit:generateUI()
    self.ui = MPTUI.new(self)
    self.ui:buildWindow()
    self:printUIIssues()
end

function ModPlaceableToolkit:close()
    self.window:close()
end

function ModPlaceableToolkit:onClose()
    self:saveWindowGeometry()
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

function ModPlaceableToolkit:saveWindowGeometry()
    if self.window == nil then return end
    local windowX, windowY = self.window:getPosition()
    local windowWidth, windowHeight = self.window:getSize()
    if windowX ~= nil then self.settings.windowX = windowX end
    if windowY ~= nil then self.settings.windowY = windowY end
    if windowWidth ~= nil and windowWidth > 0 then self.settings.windowWidth = windowWidth end
    if windowHeight ~= nil and windowHeight > 0 then self.settings.windowHeight = windowHeight end
    self:saveSettings()
    print(string.format("ModPlaceableToolkit: saved window geometry %d x %d at %d, %d", self.settings.windowWidth, self.settings.windowHeight, self.settings.windowX, self.settings.windowY))
end

function ModPlaceableToolkit:setModExtractFolder(folder)
    if string.isNilOrWhitespace(folder) then
        return
    end

    self.settings.modExtractFolder = folder

    if self.modExtractFolderText ~= nil then
        self.modExtractFolderText:setValue(folder)
        self:saveSettings()
    end

    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:setPlaceableConfigFile(filepath)
    self.settings.placeablesConfigFilename = filepath

    if self.placeablesConfigFilenameText ~= nil then
        self.placeablesConfigFilenameText:setValue(filepath)
        self:saveSettings()
    end

    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:loadPlaceablesCache()
    local result, ok = MPTPlaceablesCache.load(self.settings.placeablesConfigFilename, {
        modExtractFolder = self.settings.modExtractFolder
    })

    self.placeablesCache = result.placeablesCache
    self.placeablesByUniqueId = result.placeablesByUniqueId
    self.placeablesByRuntimeKey = result.placeablesByRuntimeKey
    self.modNames = result.modNames
    self.validationIssues = result.validationIssues
    self:refreshPreviewNodeIndex()

    if self.ui ~= nil then
        self.ui:refreshWidgets()
    end

    return ok
end

function ModPlaceableToolkit:setUIStatus(message)
    self.lastUIStatus = message
    if self.ui ~= nil and self.ui.statusLabel ~= nil then
        self.ui.statusLabel:setText(message)
    end
    print("ModPlaceableToolkit: " .. tostring(message))
end

function ModPlaceableToolkit:printUIIssues()
    for _, issue in ipairs(self.validationIssues or {}) do
        local message = string.format("[%s] %s%s", tostring(issue.code), tostring(issue.message), issue.uniqueId ~= nil and (" | uniqueId=" .. tostring(issue.uniqueId)) or "")
        if issue.severity == "error" then printError("ModPlaceableToolkit: " .. message) else printWarning("ModPlaceableToolkit: " .. message) end
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.status ~= nil and not entry.status.previewLoaded and not entry.status.missingUniqueId and not entry.status.duplicateUniqueId and not entry.status.missingMod and not entry.status.missingXml then
            printWarning(string.format("ModPlaceableToolkit: [MISSING_PREVIEW] %s | uniqueId=%s", tostring(entry.filename), tostring(entry.uniqueId)))
        end
    end
end

function ModPlaceableToolkit:runReadOnlyValidation()
    local result = MPTValidation.scan(self)
    self.validationResult = result
    for _, issue in ipairs(result.issues) do
        local message = string.format("[%s] %s%s", issue.code, issue.message, issue.runtimeKey ~= nil and (" | " .. issue.runtimeKey) or "")
        if issue.severity == "error" then printError("ModPlaceableToolkit: " .. message) else printWarning("ModPlaceableToolkit: " .. message) end
    end
    local summary = string.format("Validation finished: %d errors, %d warnings", result.errors, result.warnings)
    self:setUIStatus(summary)
    if MessageBox ~= nil then MessageBox.show("ModPlaceableToolkit validation", summary .. "\n\nNo XML or Scenegraph changes were made.") end
    return result
end

function ModPlaceableToolkit:requestIssueRepair(issue)
    if issue == nil then return false end
    YesNoDialog.show("Repair validation issue?", string.format("[%s] %s\n\nApply this repair?", tostring(issue.code), tostring(issue.message)), function(yes)
        if not yes then return end
        if issue.code == "MISSING_PREVIEW" and issue.entry ~= nil then
            self:recreateModPlaceableNodeFromConfig(issue.entry)
            self:loadPlaceablesCache()
        elseif issue.code == "MISSING_DEPENDENCY" then
            self:CheckDependencies()
        else
            MessageBox.show("Repair unavailable", "This issue requires a manual or later dedicated repair.")
        end
    end)
    return true
end

function ModPlaceableToolkit:reloadFromUI()
    local ok = self:loadPlaceablesCache()
    self:printUIIssues()
    self:setUIStatus(ok and self.ui:getSummary() or "Reload failed; see validation issues")
    return ok
end

function ModPlaceableToolkit:openPlaceablesXmlFromUI()
    local filepath = openFileDialog(self.settings.placeablesConfigFilename, "Placeable XML File|*.xml")
    if string.isNilOrWhitespace(filepath) then return false end
    self:setPlaceableConfigFile(filepath)
    self:setUIStatus(self.ui:getSummary())
    return true
end

function ModPlaceableToolkit:selectPlaceableFromUI(runtimeKey)
    local node = self.previewNodesByRuntimeKey[runtimeKey]
    if node ~= nil and entityExists(node) then
        M79Utils.selectAndRefresh(node)
        self:setUIStatus("Selected placeable " .. tostring(runtimeKey))
        return true
    end
    self:setUIStatus("Placeable is not loaded: " .. tostring(runtimeKey))
    return false
end

function ModPlaceableToolkit:loadSelectedPreviewFromUI()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        self:setUIStatus("No placeable selected")
        return false
    end
    local ok, result = self:recreateModPlaceableNodeFromConfig(entry)
    self:refreshPreviewNodeIndex()
    if self.ui ~= nil then self.ui:refreshWidgets() end
    self:setUIStatus(ok and ("Preview loaded: " .. tostring(entry.uniqueId)) or ("Preview failed: " .. tostring(result)))
    return ok
end

function ModPlaceableToolkit:syncSelectedFromUI()
    local node = self.previewNodesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if node == nil or not entityExists(node) then
        self:setUIStatus("Selected preview is not loaded")
        return false
    end
    M79Utils.selectAndRefresh(node)
    local result, err = self:updateSelectedModPlaceableInXml()
    self:loadPlaceablesCache()
    self:setUIStatus(err == nil and "Selected preview synchronized" or tostring(err))
    return err == nil
end

function ModPlaceableToolkit:syncAllFromUI()
    self:updateModPlaceablesPosRot()
    self:loadPlaceablesCache()
    self:setUIStatus("All valid loaded previews synchronized")
    return true
end

function ModPlaceableToolkit:indexPreplacedSceneNodes()
    local sceneEntries = {}
    local function filenamesMatch(left, right)
        local normalizedLeft = string.lower(M79Utils.normalizeSlashes(left or ""))
        local normalizedRight = string.lower(M79Utils.normalizeSlashes(right or ""))
        if normalizedLeft == "" or normalizedRight == "" then return false end
        if normalizedLeft == normalizedRight then return true end
        return normalizedLeft:match("([^/]+)$") == normalizedRight:match("([^/]+)$")
    end
    local function visit(node)
        if node == nil or node == 0 or M79Utils.toBool(getUserAttribute(node, "mptTemporary")) then return end
        if getHasClassId(node, ClassIds.TRANSFORM_GROUP) and getUserAttribute(node, "onCreate") == "Placeable.onCreate" then
            table.insert(sceneEntries, {
                node = node,
                uniqueId = getUserAttribute(node, "uniqueId"),
                xmlFilename = getUserAttribute(node, "xmlFilename")
            })
        end
        for i = 0, getNumOfChildren(node) - 1 do visit(getChildAt(node, i)) end
    end
    visit(getRootNode())

    local usedNodes = {}
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.isPreplaced then
            local match = nil
            if not string.isNilOrWhitespace(entry.uniqueId) then
                for _, sceneEntry in ipairs(sceneEntries) do
                    if not usedNodes[sceneEntry.node] and sceneEntry.uniqueId == entry.uniqueId then match = sceneEntry; break end
                end
            end
            if match == nil and not string.isNilOrWhitespace(entry.filename) then
                for _, sceneEntry in ipairs(sceneEntries) do
                    if not usedNodes[sceneEntry.node] and filenamesMatch(sceneEntry.xmlFilename, entry.filename) then match = sceneEntry; break end
                end
            end
            if match ~= nil then
                usedNodes[match.node] = true
                entry.status.previewLoaded = true
                entry.sceneNode = match.node
                self.previewNodesByRuntimeKey[entry.runtimeKey] = match.node
                if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
                    self.previewNodesByUniqueId[entry.uniqueId] = match.node
                end
            end
        end
    end
end

function ModPlaceableToolkit:refreshPreviewNodeIndex()
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    for _, entry in ipairs(self.placeablesCache or {}) do
        entry.status.previewLoaded = false
        entry.sceneNode = nil
    end
    MPTPreviewManager.iteratePreviewNodes(function(node)
        local uniqueId = getUserAttribute(node, "uniqueId")
        local runtimeKey = getUserAttribute(node, "mptRuntimeKey")
        if not string.isNilOrWhitespace(uniqueId) and self.previewNodesByUniqueId[uniqueId] == nil then
            self.previewNodesByUniqueId[uniqueId] = node
        end
        if string.isNilOrWhitespace(runtimeKey) and not string.isNilOrWhitespace(uniqueId) then
            local cacheEntry = self.placeablesByUniqueId[uniqueId]
            runtimeKey = cacheEntry ~= nil and cacheEntry.runtimeKey or nil
        end
        if not string.isNilOrWhitespace(runtimeKey) and self.previewNodesByRuntimeKey[runtimeKey] == nil then
            self.previewNodesByRuntimeKey[runtimeKey] = node
            local cacheEntry = self.placeablesByRuntimeKey[runtimeKey]
            if cacheEntry ~= nil then cacheEntry.status.previewLoaded = true; cacheEntry.sceneNode = node end
        end
    end, true)
    self:indexPreplacedSceneNodes()
end

function ModPlaceableToolkit:validatePlaceables()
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
                M79Utils.selectAndRefresh(node)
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
                M79Utils.selectAndRefresh(node)
                printError("Placeables: Validation Error. Please fix the issue and rerun validation again!\n")
                return
            elseif getName(aiSplineNode) ~= "aiSplines" then
                MessageBox.show("Invalid AI Spline Node", string.format("The following preplaced placeable references to a \naiSplines index path '%s' but node does not match naming schema:\n\nName: %s\nPath: %s\n\nPlease adjust user attribute value 'aiSplines' or rename the node to 'aiSplines'!", aiSplineIndex, getName(node), nodePath))
                M79Utils.selectAndRefresh(node)
                printError("Placeables: Validation Error. Please fix the issue and rerun validation again!\n")
                return
            end
        end
    end

    self:validateModPlaceables()

    print("Placeables: Finished validation\n")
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
    for _, pendingUniqueId in ipairs(self.pendingUniqueIds) do
        existingUniqueIds[pendingUniqueId] = true
    end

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
    local uniqueId = Utils.getUniqueId(rootName, existingUniqueIds, name .. "_" .. #self.pendingUniqueIds)
    setUserAttribute(node, "uniqueId", UserAttributeType.STRING, uniqueId)

    return uniqueId
end

function ModPlaceableToolkit:createPlaceable(isReferenced)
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
        i3dFilename = gamePath .. i3dFilename:sub(2)
    else
        i3dFilename = M79Utils.joinPath(M79Utils.dirname(xmlFilename), i3dFilename)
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

    M79Utils.selectAndRefresh(rootNode)

    print(string.format("Created new placeable '%s'", name))
end

function ModPlaceableToolkit:addPendingConfigEntry(uniqueId)
    if table.find(self.pendingUniqueIds, uniqueId) ~= nil then
        return
    end

    table.insert(self.pendingUniqueIds, uniqueId)
end

function ModPlaceableToolkit:removeConfigEntry(uniqueId)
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
    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:onSave()
    self:saveToXML()
end

function ModPlaceableToolkit:saveToXML()
    if #self.pendingUniqueIds == 0 then
        return
    end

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

        print(string.format("    ModPlaceableToolkit: saved preplaced placeable '%s' to map config file", pendingUniqueId))
    end

    table.clear(self.pendingUniqueIds)

    xmlFile:save()
    xmlFile:delete()
    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:getPreplacedConfigEntries()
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

-- =============================================================
-- Mod Placeables (Map placeables.xml patching)
-- =============================================================

local function loadXmlAndImportI3dNode(toolkit, entry, placeableXmlAbs, modRoot)
    local context = {
        gamePath = gamePath,
        modExtractFolder = toolkit.settings.modExtractFolder,
        modDescFilename = toolkit.settings.modDescFilename,
        mapRoot = not string.isNilOrWhitespace(toolkit.settings.modDescFilename) and Utils.getDirectory(toolkit.settings.modDescFilename) or nil,
        modRoot = modRoot,
        modName = entry ~= nil and entry.modName or nil,
        sourceType = entry ~= nil and entry.sourceType or "mod",
        storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping
    }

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
        printError("ModPlaceableToolkit: " .. tostring(resolveError))
        return nil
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
        printError("ModPlaceableToolkit: " .. tostring(resolveError))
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
        printError("Error: I3D could not be loaded: " .. tostring(definition.i3dFilename))
        return nil
    end

    local warnings = MPTPathResolver.applyDeletedNodes(i3dRef, definition.deletedNodes)
    for _, warning in ipairs(warnings) do
        printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(resolvedXml)))
    end

    return i3dRef, definition.displayName, definition
end

local function updateUserAttrs(node, attrs)
    if node == nil then
        printError("Error: node is nil")
        return false
    end
    if attrs == nil then
        printError("Error: attrs is nil")
        return false
    end
    local uniqueId = getUserAttribute(node, "uniqueId")

    if uniqueId ~= attrs.uniqueId then
        printError("Error: attrs.uniqueId and node.uniqueId is not identical")
    end

    return MPTPreviewManager.applyPreviewAttributes(node, attrs)
end

local function createPreviewNode(i3dRef, attrs)
    if attrs == nil then
        printError("Error: attrs is nil")
        return nil
    end

    return MPTPreviewManager.createPreviewNode(attrs, i3dRef)
end

local function buildAttrsFromModNode(node)
    local uniqueId = getUserAttribute(node, "uniqueId")
    local modName  = getUserAttribute(node, "modName")
    local relXml   = getUserAttribute(node, "modPlaceableXml")

    if string.isNilOrWhitespace(uniqueId) or string.isNilOrWhitespace(modName) or string.isNilOrWhitespace(relXml) then
        M79Utils.selectAndRefresh(node)
        return nil, "Missing user attributes 'uniqueId', 'modName' or 'modPlaceableXml'"
    end

    local x, y, z    = getWorldTranslation(node)
    local rx, ry, rz = getWorldRotation(node)

    return {
        modName                     = modName,
        filename                    = M79Utils.buildModPlaceableFilename(modName, relXml),
        uniqueId                    = uniqueId,
        position                    = M79Utils.fmtPos(x, y, z),
        rotation                    = M79Utils.fmtRotDeg(rx, ry, rz),
        boughtWithFarmlandOverwrite = getUserAttribute(node, "boughtWithFarmlandOverwrite"),
        canBeDeletedOverwrite       = getUserAttribute(node, "canBeDeletedOverwrite"),
        farmId                      = tonumber(getUserAttribute(node, "farmId")),
        displayName                 = getUserAttribute(node, "displayName"),
        nameL10nKey                 = getUserAttribute(node, "nameL10nKey")
    }
end

-- Upsert in map/config placeables.xml by uniqueId using XMLFile. This is robust (no truncation on error) and matches the original toolkit approach.
function ModPlaceableToolkit:upsertPlaceableByUniqueIdXML(attrs, options)
    options = options or {}
    if attrs == nil then
        printError("Error: attrs is nil")
        return false
    end
    if string.isNilOrWhitespace(attrs.uniqueId) then
        printError("Error: Missing attrs.uniqueId, can't empty")
        return false
    end

    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placeables config file")
        return false
    end

    local changed = false
    local isNewEntry = false
    local ok, err = pcall(function()
        local foundKey = nil
        for _, key in xmlFile:iterator("placeables.placeable") do
            local configUniqueId = xmlFile:getString(key .. "#uniqueId")
            if configUniqueId ~= nil and configUniqueId == attrs.uniqueId then
                foundKey = key
                break
            end
        end

        if foundKey ~= nil then
            -- Eintrag existiert: nur Position/Rotation überschreiben (wie gewünscht)
            changed = xmlFile:getString(foundKey .. "#position") ~= attrs.position or xmlFile:getString(foundKey .. "#rotation") ~= attrs.rotation
            if changed then
                xmlFile:setString(foundKey .. "#position", attrs.position)
                xmlFile:setString(foundKey .. "#rotation", attrs.rotation)
            end
        else
            if options.existingOnly then error("No XML entry found for uniqueId " .. tostring(attrs.uniqueId)) end
            -- Eintrag existiert nicht: komplett neu anlegen (Attribute in fixer Reihenfolge)
            local n = xmlFile:getNumOfElements("placeables.placeable")
            foundKey = string.format("placeables.placeable(%d)", n)

            xmlFile:setString(foundKey .. "#modName", attrs.modName)
            xmlFile:setString(foundKey .. "#filename", attrs.filename)
            xmlFile:setString(foundKey .. "#uniqueId", attrs.uniqueId)
            xmlFile:setString(foundKey .. "#position", attrs.position)
            xmlFile:setString(foundKey .. "#rotation", attrs.rotation)
            changed = true
            isNewEntry = true
        end

        if isNewEntry or options.syncMetadata then
            M79Utils.setOptBool(xmlFile, foundKey, "boughtWithFarmlandOverwrite", attrs.boughtWithFarmlandOverwrite)
            M79Utils.setOptBool(xmlFile, foundKey, "canBeDeletedOverwrite", attrs.canBeDeletedOverwrite)
            M79Utils.setOptInt(xmlFile, foundKey, "farmId", attrs.farmId)
            M79Utils.setOptString(xmlFile, foundKey, "name", attrs.displayName)
            M79Utils.setOptString(xmlFile, foundKey, "nameL10nKey", attrs.nameL10nKey)
        end

        if changed or options.syncMetadata then xmlFile:save() end
    end)

    -- Always release the file handle
    xmlFile:delete()

    if not ok then
        printError("Error: Could not update placeables.xml: " .. tostring(err))
        return false
    end

    if not options.skipReload then self:loadPlaceablesCache() end
    return true, changed
end

local function buildTransformAttrsFromNode(node)
    local uniqueId = getUserAttribute(node, "uniqueId")
    if string.isNilOrWhitespace(uniqueId) then return nil, "Missing uniqueId; transform sync skipped" end
    local x, y, z = getWorldTranslation(node)
    local rx, ry, rz = getWorldRotation(node)
    return {
        uniqueId = uniqueId,
        position = M79Utils.fmtPos(x, y, z),
        rotation = M79Utils.fmtRotDeg(rx, ry, rz)
    }
end

local function existsWrapper(uid)
    if string.isNilOrWhitespace(uid) then
        printError("existsWrapper Error: uid is empty/nil")
    end

    local node = MPTPreviewManager.findByUniqueId(uid, true)
    return node ~= nil, node
end

-- Import alle Mod Placeables aus dem xml
function ModPlaceableToolkit:loadAllModPlaceablesFromXml()
    local entries = self:getModPlaceableConfigEntries()
    local loaded = 0
    local failures = {}

    for uid, entry in pairs(entries) do
        local ok, err = self:recreateModPlaceableNodeFromConfig(entry)
        if not ok then
            table.insert(failures, string.format("%s: %s", tostring(uid), tostring(err)))
        else
            loaded = loaded + 1
        end
    end

    print(string.format("ModPlaceableToolkit: Loaded %d previews; %d failed", loaded, #failures))
    for _, failure in ipairs(failures) do
        printError("ModPlaceableToolkit: " .. failure)
    end
end

-- Import Mod aus entpacktem Ordner
function ModPlaceableToolkit:importModPlaceableRefAndCreateEntry()
    -- Startordner ist der Entpack-Ordner (Setting)
    local extractRoot = M79Utils.normalizeSlashes(self.settings.modExtractFolder or (getAppDataPath() .. "GE_ModCache/"))
    if extractRoot:sub(-1) ~= "/" then extractRoot = extractRoot .. "/" end

    -- 1) direkt XML auswählen (damit man auch manuell entpackte Mods nutzen kann)
    local placeableXmlAbs = openFileDialog(extractRoot, "Placeable XML File|*.xml")
    if string.isNilOrWhitespace(placeableXmlAbs) then return end
    placeableXmlAbs = M79Utils.normalizeSlashes(placeableXmlAbs)

    -- 2) modName + relativer Pfad im Mod aus dem Dateipfad ableiten
    local relToExtract = M79Utils.makeRelativeToRoot(placeableXmlAbs, extractRoot) -- z.B. FS25_ModName/xml/garage.xml
    local modName, placeableXmlRel = M79Utils.splitFirstPathSegment(relToExtract)

    if string.isNilOrWhitespace(modName) or string.isNilOrWhitespace(placeableXmlRel) then
        printError("Konnte modName/relativen XML-Pfad nicht ableiten. Erwartet wird: <modExtractFolder>/<ModName>/.../file.xml")
        return
    end

    -- Load placeable xml and read I3D base filename
    local modRoot = extractRoot .. modName
    local i3dRef, dispName = loadXmlAndImportI3dNode(self, {
        filename = placeableXmlAbs,
        sourceType = "mod",
        modName = modName
    }, placeableXmlAbs, modRoot)
    if i3dRef == nil then
        return
    end

    if string.startsWith(dispName, "$l10n_") then
        -- Keine Translation keys übernehmen
        dispName = nil
    end

    -- uniqueId erzeugen (GIANTS-üblich: MD5-basiert)
    local existing = {}
    for uid, _ in pairs(self:getModPlaceableConfigEntries()) do existing[uid] = true end
    local uniqueId = Utils.getUniqueId(placeableXmlRel, existing, "placeable")

    -- wrapper node Attribute
    local attrs = {
        uniqueId                    = uniqueId,
        modName                     = modName,
        modPlaceableXml             = placeableXmlRel,
        xmlFilename                 = M79Utils.buildModPlaceableFilename(modName, placeableXmlRel),
        placeablesXmlIndex           = -1,
        sourceType                  = "mod",
        boughtWithFarmlandOverwrite = true,
        canBeDeletedOverwrite       = false,
        farmId                      = -1,
        displayName                 = dispName,
        nameL10nKey                 = ""
    }

    -- Create temporary preview wrapper
    local wrapper = createPreviewNode(i3dRef, attrs)
    if wrapper == nil then return end

    -- initial an Kamera-Position setzen (wie GIANTS-Toolkit)
    local x, y, z = localToWorld(getCamera(), 0, 0, -75)
    local dirX, dirY, dirZ = localDirectionToWorld(getCamera(), 0, 0, -1)
    local cx, cy, cz = getWorldTranslation(getCamera())

    local target = {}
    target.findTerrainPositionCallback = function(_, hitObjectId, hx, hy, hz, distance)
        x, y, z = hx, hy, hz
    end
    raycastAll(cx, cy, cz, dirX, dirY, dirZ, 500, "findTerrainPositionCallback", target, CollisionFlag.TERRAIN)
    setWorldTranslation(wrapper, x, y, z)

    M79Utils.selectAndRefresh(wrapper)

    -- 4) Eintrag in Ihre Map placeables.xml schreiben
    local attrs, err = buildAttrsFromModNode(wrapper)
    if attrs == nil then
        printError(err)
    else
        local ok = self:upsertPlaceableByUniqueIdXML(attrs)
        if ok then
            print("Created map placeable entry for mod placeable: " .. modName .. " - " .. placeableXmlRel)
            self:CheckDependencies()
        end
    end
end

-- Recreate a ModPlaceables reference node from an XML config entry
-- entry fields expected:
-- entry.uniqueId, entry.modName, entry.filename, entry.position, entry.rotation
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
        entry.status.previewLoaded = true
        entry.sceneNode = existing
        return true, existing
    end

    local modRoot = nil
    if entry.sourceType == "mod" and not string.isNilOrWhitespace(self.settings.modExtractFolder) and not string.isNilOrWhitespace(modName) then
        modRoot = M79Utils.joinPath(self.settings.modExtractFolder, modName)
    end
    local i3dRef, dispName = loadXmlAndImportI3dNode(self, entry, nil, modRoot)
    if i3dRef == nil then
        return false, "Placeable XML or I3D could not be loaded"
    end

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
        nameL10nKey                 = entry.nameL10nKey
    }

    local wrapper = createPreviewNode(i3dRef, attrs)
    if wrapper == nil then return false, "Preview wrapper could not be created" end

    local px, py, pz = M79Utils.parseVec3(entry.position)
    if px ~= nil then setWorldTranslation(wrapper, px, py, pz) end
    local rxDeg, ryDeg, rzDeg = M79Utils.parseVec3(entry.rotation)
    if rxDeg ~= nil then
        setWorldRotation(wrapper, M79Utils.degToRad(rxDeg), M79Utils.degToRad(ryDeg), M79Utils.degToRad(rzDeg))
    end

    entry.status.previewLoaded = true
    entry.sceneNode = wrapper
    self.previewNodesByRuntimeKey[entry.runtimeKey] = wrapper
    if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
        self.previewNodesByUniqueId[entry.uniqueId] = wrapper
    end
    print(string.format("ModPlaceableToolkit: loaded %s (%s)", tostring(entry.filename), entry.runtimeKey))
    return true, wrapper
end

function ModPlaceableToolkit:loadAllPlaceablePreviews()
    self:refreshPreviewNodeIndex()
    local loaded = 0
    local alreadyLoaded = 0
    local failed = 0
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.status.previewLoaded then
            alreadyLoaded = alreadyLoaded + 1
        else
            local ok, err = self:recreateModPlaceableNodeFromConfig(entry)
            if ok then loaded = loaded + 1 else failed = failed + 1; printError(string.format("ModPlaceableToolkit: [%s] %s", entry.runtimeKey, tostring(err))) end
        end
    end
    self:refreshPreviewNodeIndex()
    print(string.format("ModPlaceableToolkit: startup load finished: %d loaded, %d existing, %d failed", loaded, alreadyLoaded, failed))
    return {loaded = loaded, alreadyLoaded = alreadyLoaded, failed = failed}
end

-- Position/Rotation für alle ModPlaceables aktualisieren
function ModPlaceableToolkit:updateModPlaceablesPosRot()
    local previewEntries = MPTPreviewManager.collectPreviewNodes(true)
    local summary = {updated = 0, unchanged = 0, skipped = 0, failed = 0}
    if #previewEntries == 0 then
        printError("Error: No temporary or legacy ModPlaceable previews found")
        return summary
    end

    if #previewEntries > 1 then
        local backupFilename, backupError = MPTValidation.createXmlBackup(self.settings.placeablesConfigFilename)
        if backupFilename == nil then
            printError("ModPlaceableToolkit: Sync all aborted; backup failed: " .. tostring(backupError))
            summary.failed = #previewEntries
            return summary
        end
        print("ModPlaceableToolkit: XML backup created: " .. backupFilename)
    end

    for _, previewEntry in ipairs(previewEntries) do
        local attrs, attrError = buildTransformAttrsFromNode(previewEntry.node)
        if attrs == nil then
            summary.skipped = summary.skipped + 1
            printWarning("ModPlaceableToolkit: " .. tostring(attrError))
        else
            local ok, changed = self:upsertPlaceableByUniqueIdXML(attrs, {skipReload = true, existingOnly = true})
            if not ok then summary.failed = summary.failed + 1
            elseif changed then summary.updated = summary.updated + 1
            else summary.unchanged = summary.unchanged + 1 end
        end
    end

    self:loadPlaceablesCache()
    local message = string.format("Sync all: updated=%d unchanged=%d skipped=%d failed=%d", summary.updated, summary.unchanged, summary.skipped, summary.failed)
    print("ModPlaceableToolkit: " .. message)
    if MessageBox ~= nil then MessageBox.show("Placeable sync", message) end
    return summary
end

function ModPlaceableToolkit:clearTemporaryPreviewNodes(requireConfirmation)
    local temporaryRoot = MPTPreviewManager.getTemporaryRoot()
    local previewCount = #MPTPreviewManager.collectPreviewNodes(false)
    if temporaryRoot == nil then
        print("ModPlaceableToolkit: No temporary preview nodes to clear")
        return true
    end

    local clearNodes = function()
        if self.drawCallback ~= nil then
            removeDrawListener(self.drawCallback)
            self.drawCallback = nil
        end
        if self.drawListener ~= nil then
            removeDrawListener(self.drawListener)
            self.drawListener = nil
        end

        local ok, removedCount = MPTPreviewManager.clearTemporaryRoot()
        if not ok then
            printError(string.format("ModPlaceableToolkit: Refusing to delete unmarked node '%s'", ModPlaceableToolkit.TEMP_ROOT_NAME))
            return
        end

        self.previewNodesByUniqueId = {}
        self.previewNodesByRuntimeKey = {}
        self:loadPlaceablesCache()
        refreshViewport(true)
        print(string.format("ModPlaceableToolkit: Cleared %d temporary preview nodes", removedCount))
    end

    if requireConfirmation then
        YesNoDialog.show("Clear temporary previews?", string.format("Delete all %d temporary preview nodes?\n\nThe placeables.xml and real preplaced nodes will not be changed.", previewCount), function(yes)
            if yes then
                clearNodes()
            end
        end)
        return true
    end

    clearNodes()
    return true
end

function ModPlaceableToolkit:validateNoTemporaryPreviewNodes()
    for index = #self.validationIssues, 1, -1 do
        local code = self.validationIssues[index].code
        if code == "TEMP_PREVIEWS_PRESENT" or code == "LEGACY_PREVIEW_ROOT" then
            table.remove(self.validationIssues, index)
        end
    end

    local temporaryRoot = MPTPreviewManager.getTemporaryRoot()
    local temporaryCount = #MPTPreviewManager.collectPreviewNodes(false)
    local legacyRoot = MPTPreviewManager.getLegacyRoot()
    local isValid = true

    if temporaryRoot ~= nil then
        table.insert(self.validationIssues, {
            severity = "error",
            code = "TEMP_PREVIEWS_PRESENT",
            message = string.format("Temporary preview root with %d preview nodes must be cleared before release", temporaryCount)
        })
        printError(string.format("Release validation: Temporary preview root with %d preview nodes is still present", temporaryCount))
        isValid = false
    end

    if legacyRoot ~= nil then
        local legacyCount = 0
        for _, entry in ipairs(MPTPreviewManager.collectPreviewNodes(true)) do
            if entry.isLegacy then
                legacyCount = legacyCount + 1
            end
        end
        table.insert(self.validationIssues, {
            severity = "warning",
            code = "LEGACY_PREVIEW_ROOT",
            message = string.format("Legacy root '%s' contains %d preview nodes", ModPlaceableToolkit.MOD_GRP_NAME, legacyCount)
        })
        printWarning(string.format("Release validation: Legacy preview root '%s' is still present", ModPlaceableToolkit.MOD_GRP_NAME))
        isValid = false
    end

    if isValid then
        print("Release validation: No temporary or legacy preview nodes found")
    end
    return isValid
end

function ModPlaceableToolkit:updateSelectedModPlaceableInXml()
    local selNode = getSelection(0)
    if selNode == 0 or selNode == nil then
        printError("No node selected")
    end
    local attrs, err = buildTransformAttrsFromNode(selNode)
    if attrs == nil then
        printError(err)
        return false, err
    else
        local ok, changed = self:upsertPlaceableByUniqueIdXML(attrs, {existingOnly = true})
        if ok then
            MessageBox.show("Placeable updated", changed and "Transform updated in placeables.xml." or "Transform is already unchanged.")
            return true, nil, changed
        end
    end
    return false, "Could not update placeables.xml"
end

function ModPlaceableToolkit:removeModConfigEntry(uniqueId)
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placeables config file")
        return
    end

    for _, key in xmlFile:iterator("placeables.placeable") do
        local uid = xmlFile:getString(key .. "#uniqueId")
        local modName = xmlFile:getString(key .. "#modName")
        if uid ~= nil and uid == uniqueId and not string.isNilOrWhitespace(modName) then
            xmlFile:removeProperty(key)
            break
        end
    end

    xmlFile:save()
    xmlFile:delete()
    self:loadPlaceablesCache()
end

function ModPlaceableToolkit:getModPlaceableConfigEntries()
    if not self:loadPlaceablesCache() then
        printError("Error: Could not load map placeables config file")
        return {}
    end

    local entries = {}

    for _, entry in ipairs(self.placeablesCache) do
        if entry.sourceType == "mod" and not entry.isPreplaced and not string.isNilOrWhitespace(entry.modName) and not string.isNilOrWhitespace(entry.uniqueId) then
            if entries[entry.uniqueId] == nil then
                entries[entry.uniqueId] = entry
            else
                printError(string.format("Error: duplicate unique id found. Ignoring '%s'", entry.key))
            end
        end
    end

    return entries
end

-- ModPlaceables Validieren
function ModPlaceableToolkit:validateModPlaceables()
    print("\nPlaceables: Start MOD validation")

    -- 1) Collect new temporary previews and readable legacy previews
    local modNodesByUid = {}
    local duplicateUidNodes = {}
    local missingUidNodes = {}

    for _, previewEntry in ipairs(MPTPreviewManager.collectPreviewNodes(true)) do
        local node = previewEntry.node
        local uid  = getUserAttribute(node, "uniqueId")

        if string.isNilOrWhitespace(uid) then
            table.insert(missingUidNodes, node)
        else
            if modNodesByUid[uid] == nil then
                modNodesByUid[uid] = node
            else
                table.insert(duplicateUidNodes, node)
            end
        end
    end

    -- 2) Mod-Entries aus placeables.xml sammeln + Set aller uniqueIds (für neue IDs)
    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placeables config file")
        return
    end

    local modEntriesByUid = {}
    local allConfigUniqueIds = {}

    for _, key in xmlFile:iterator("placeables.placeable") do
        local uid = xmlFile:getString(key .. "#uniqueId")
        if uid ~= nil then
            allConfigUniqueIds[uid] = true
        end

        local modName = xmlFile:getString(key .. "#modName")
        if not string.isNilOrWhitespace(modName) and not string.isNilOrWhitespace(uid) then
            modEntriesByUid[uid] = {
                key = key,
                uniqueId = uid,
                modName = modName,
                filename = xmlFile:getString(key .. "#filename"),
                position = xmlFile:getString(key .. "#position"),
                rotation = xmlFile:getString(key .. "#rotation")
            }
        end
    end

    xmlFile:delete()

    -- Wichtig: auch Scene-UniqueIds als "belegt" markieren, nicht nur XML
    for uid, _ in pairs(modNodesByUid) do
        allConfigUniqueIds[uid] = true
    end

    -- 3) Scene -> XML: Node existiert, aber kein Mod-Entry in XML
    for uid, node in pairs(modNodesByUid) do
        if modEntriesByUid[uid] == nil then
            local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)

            YesNoDialog.show("Missing mod placeable entry", string.format("The following mod placeable exists in the map but not in placeables.xml:\nName: %s\nPath: %sDo you want to add it to placeables.xml?", getName(node), nodePath),
                function(yes)
                    if not yes then return end

                    local attrs, err = buildAttrsFromModNode(node)
                    if attrs == nil then
                        printError(err)
                    else
                        self:upsertPlaceableByUniqueIdXML(attrs)
                    end
                end
            )
        end
    end

    -- 4) XML -> Scene: Mod entry exists, but no preview node exists
    for uid, entry in pairs(modEntriesByUid) do
        if modNodesByUid[uid] == nil then
            YesNoDialog.show("Orphaned mod placeable entry", string.format("This mod placeable entry exists in placeables.xml but no preview node exists.\nModName: %s\nFilename: %s\nDo you want to recreate a temporary preview node?", tostring(entry.modName), tostring(entry.filename)),
                function(yes)
                    if yes then
                        local ok, result = self:recreateModPlaceableNodeFromConfig(entry)
                        if ok then
                            modNodesByUid[uid] = result
                            allConfigUniqueIds[uid] = true
                            MessageBox.show("Recreated", "Temporary preview node was recreated.")
                        else
                            MessageBox.show("Recreate failed", tostring(result))

                            -- optional: offer deletion if recreate fails
                            YesNoDialog.show("Remove config entry?", "Recreation failed. Do you want to remove this orphaned mod entry from placeables.xml?",
                                function(delYes)
                                    if delYes then
                                        self:removeModConfigEntry(uid)
                                    end
                                end
                            )
                        end
                    else
                        -- If user declines recreate, optionally offer deletion:
                        YesNoDialog.show("Remove config entry?", "Do you want to remove this orphaned mod entry from placeables.xml?",
                            function(delYes)
                                if delYes then
                                    self:removeModConfigEntry(uid)
                                end
                            end
                        )
                    end
                end
            )
        end
    end

    -- 5) Duplicate uniqueId in ModPlaceables
    for _, node in ipairs(duplicateUidNodes) do
        local uid = getUserAttribute(node, "uniqueId")
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)
        local original = modNodesByUid[uid]
        local originalPath = EditorUtils.getNodeIndexPath(getRootNode(), original)

        YesNoDialog.show("Duplicate mod placeable uniqueId", string.format("The following mod placeable uses a uniqueId that is already in use:\n\nName: %s\nPath: %s\nUniqueId: %s\n\nUsed by:\n\nName: %s\nPath: %s\n\nDo you want to assign a new uniqueId and create/update the config entry?", getName(node), nodePath, uid, getName(original), originalPath),
            function(yes)
                if not yes then return end

                local modName              = getUserAttribute(node, "modName")
                local relXml               = getUserAttribute(node, "modPlaceableXml")
                local seed                 = relXml or getName(node)

                local newUid               = Utils.getUniqueId(seed, allConfigUniqueIds, "placeable")
                allConfigUniqueIds[newUid] = true
                setUserAttribute(node, "uniqueId", UserAttributeType.STRING, newUid)

                if string.isNilOrWhitespace(modName) or string.isNilOrWhitespace(relXml) then
                    MessageBox.show("Missing attributes", "Cannot create config entry because 'modName' or 'modPlaceableXml' is missing on the node.")
                    M79Utils.selectAndRefresh(node)
                    return
                end

                local attrs, err = buildAttrsFromModNode(node)
                if attrs == nil then
                    printError(err)
                else
                    self:upsertPlaceableByUniqueIdXML(attrs)
                end
            end
        )
    end

    -- 6) Missing uniqueId in ModPlaceables
    for _, node in ipairs(missingUidNodes) do
        local nodePath = EditorUtils.getNodeIndexPath(getRootNode(), node)

        YesNoDialog.show("Missing mod placeable uniqueId", string.format("The following mod placeable has no uniqueId assigned:\n\nName: %s\nPath: %s\n\nDo you want to assign a uniqueId and create a config entry?", getName(node), nodePath),
            function(yes)
                if not yes then return end

                local modName              = getUserAttribute(node, "modName")
                local relXml               = getUserAttribute(node, "modPlaceableXml")
                local seed                 = relXml or getName(node)

                local newUid               = Utils.getUniqueId(seed, allConfigUniqueIds, "placeable")
                allConfigUniqueIds[newUid] = true
                setUserAttribute(node, "uniqueId", UserAttributeType.STRING, newUid)

                if string.isNilOrWhitespace(modName) or string.isNilOrWhitespace(relXml) then
                    MessageBox.show("Missing attributes", "Cannot create config entry because 'modName' or 'modPlaceableXml' is missing on the node.")
                    M79Utils.selectAndRefresh(node)
                    return
                end

                local attrs, err = buildAttrsFromModNode(node)
                if attrs == nil then
                    printError(err)
                else
                    self:upsertPlaceableByUniqueIdXML(attrs)
                end
            end
        )
    end

    print("Placeables: Finished MOD validation\n")
end

-- =========================================================
-- Funktion: CheckDependencies
-- - Jede modName in placeables.xml muss in modDesc.xml als <dependency> existieren
-- - Dependencies ohne Vorkommen in placeables.xml werden entfernt
-- =========================================================
function ModPlaceableToolkit:CheckDependencies()
    if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) then
        printError("CheckDependencies: placeablesConfigFilename ist nicht gesetzt.")
        return
    end

    -- 1) Required Mods aus placeables.xml sammeln
    local requiredMods = {}

    local cfg = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if cfg == nil then
        printError("CheckDependencies: Konnte placeables.xml nicht laden: " .. tostring(self.settings.placeablesConfigFilename))
        return
    end

    for _, key in cfg:iterator("placeables.placeable") do
        local modName = cfg:getString(key .. "#modName")
        if not string.isNilOrWhitespace(modName) then
            requiredMods[modName] = true
        end
    end

    cfg:delete()

    -- 2) modDesc.xml Pfad bestimmen (override möglich)
    local modDescFilename = self.settings.modDescFilename
    if string.isNilOrWhitespace(modDescFilename) then
        local p = M79Utils.normalizeSlashes(self.settings.placeablesConfigFilename)

        -- bevorzugt: alles vor "/maps/" nehmen => <modRoot>/modDesc.xml
        local modRoot = p:match("^(.-)/maps/")
        if not string.isNilOrWhitespace(modRoot) then
            modDescFilename = modRoot .. "/modDesc.xml"
        else
            -- fallback: 4 Ebenen hoch ( .../maps/mapEU/config/placeables.xml -> .../<modRoot>/ )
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

    -- 3) modDesc.xml laden
    local md = XMLFile.load("modDesc", modDescFilename)
    if md == nil then
        printError("CheckDependencies: Konnte modDesc.xml nicht laden: " .. tostring(modDescFilename))
        return
    end

    -- Dependency-Basis-Pfad (für Robustheit)
    local depRoot = "modDesc.dependencies"
    if not md:hasProperty(depRoot) and md:hasProperty("dependencies") then
        depRoot = "dependencies"
    end

    -- 4) Existierende Dependencies lesen (inkl. Key + Index)
    local existing = {}
    local depEntries = {}

    if md:hasProperty(depRoot) then
        for _, dkey in md:iterator(depRoot .. ".dependency") do
            local name = md:getString(dkey)
            if not string.isNilOrWhitespace(name) then
                existing[name] = (existing[name] or 0) + 1
                table.insert(depEntries, {
                    key = dkey,
                    name = name,
                    idx = tonumber(dkey:match("%((%d+)%)"))
                })
            end
        end
    end

    -- 5) Ungenutzte Dependencies nur melden und unverändert behalten
    local unused = {}
    for _, e in ipairs(depEntries) do
        if not requiredMods[e.name] then
            table.insert(unused, e.name)
        end
    end

    -- 6) Aktuellen Stand nach dem Löschen neu einlesen (für korrekten Append-Index)
    local currentSet = {}
    local count = 0

    if md:hasProperty(depRoot) then
        for _, dkey in md:iterator(depRoot .. ".dependency") do
            local name = md:getString(dkey)
            if not string.isNilOrWhitespace(name) then
                currentSet[name] = true
                count = count + 1
            end
        end
    end

    -- 7) Hinzufügen: fehlende requiredMods ans Ende hängen
    local added = 0
    for modName, _ in pairs(requiredMods) do
        if not currentSet[modName] then
            md:setString(string.format("%s.dependency(%d)", depRoot, count), modName)
            count = count + 1
            added = added + 1
        end
    end

    md:save()
    md:delete()

    for _, modName in ipairs(unused) do
        printWarning("CheckDependencies: Unused dependency retained: " .. tostring(modName))
    end
    print(string.format("CheckDependencies: modDesc.xml aktualisiert. Added=%d Unused=%d (%s)", added, #unused, modDescFilename))
    if MessageBox ~= nil then
        MessageBox.show("CheckDependencies", string.format("modDesc.xml Dependencies geprüft.\nHinzugefügt: %d\nUngenutzt (beibehalten): %d", added, #unused))
    end
end

ModPlaceableToolkit.new()


-- local function psSingleQuote(s)
--     -- PowerShell single-quoted string: ' wird als '' escaped
--     s = (s or ""):gsub("'", "''")
--     return "'" .. s .. "'"
-- end

-- local function extractZip(zipFile, destDir)
--     -- optional: Backslashes sind unter Windows unkritischer als /
--     zipFile = (zipFile or ""):gsub("/", "\\")
--     destDir = (destDir or ""):gsub("/", "\\")

--     local cmd = string.format(
--         'powershell -NoProfile -Command "New-Item -ItemType Directory -Force -Path %s | Out-Null; Expand-Archive -Force -LiteralPath %s -DestinationPath %s',
--         psSingleQuote(destDir),
--         psSingleQuote(zipFile),
--         psSingleQuote(destDir)
--     )

--     local ok = os.execute(cmd)
--     return ok == true or ok == 0
-- end

-- ZIP entpacken (Windows fallback). Wenn Ihre GE-Version eine Unzip-API bietet, bevorzugen.
-- local function extractZipIfPossible(zipFile, destDir)
--     zipFile = M79Utils.normalizeSlashes(zipFile)
--     destDir = M79Utils.normalizeSlashes(destDir)

--     -- mögliche GIANTS-Funktionsnamen (je nach Version)
--     local unzipFn =
--         (Files and (Files.unzip or Files.unzipFile or Files.extractZip or Files.extractArchive or Files.extract)) or nil

--     if unzipFn == nil then
--         printError("ZIP-Extraktion nicht verfügbar: In dieser GE-Version gibt es keine Files.*unzip* Funktion (und os.execute ist gesperrt). Bitte ZIP manuell entpacken.")
--         return false
--     end

--     local ok, err = pcall(unzipFn, zipFile, destDir)
--     if not ok then
--         printError(("ZIP-Extraktion fehlgeschlagen: %s"):format(tostring(err)))
--         return false
--     end

--     return true
-- end

-- Funktion 1: Mod auswählen und auspacken
-- function ModPlaceableToolkit:extractModZipToExtractFolder()
--     -- ZIP auswählen
--     local zipFile = openFileDialog(self.settings.modExtractFolder, "Mod ZIP|*.zip")
--     if string.isNilOrWhitespace(zipFile) then return end
--     zipFile = M79Utils.normalizeSlashes(zipFile)

--     -- Modname aus ZIP-Dateiname
--     local modName = zipFile:match("([^/]+)%.zip$") or "UNKNOWN_MOD"

--     -- Ziel: <modExtractFolder>/<modName>/
--     local destRoot = M79Utils.normalizeSlashes(self.settings.modExtractFolder or (getAppDataPath() .. "GE_ModCache/"))
--     if destRoot:sub(-1) ~= "/" then destRoot = destRoot .. "/" end
--     local destDir = destRoot .. modName

--     createFolder(destDir)

--     if extractZipIfPossible(zipFile, destDir) then
--         print(("Mod entpackt nach: %s"):format(destDir))
--     end
-- end
