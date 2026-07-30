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

if not sourceToolkitFile("MPTModules/M79Utils.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableMetadata.lua") then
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
        backupFolder = "",
        lastPlaceableConfig = "",
        lastSavegamePlaceablesConfig = "",
        lastModPlaceableConfig = "",
        lastPreplacedPlaceableConfig = "",
        autoJump = false,
        windowX = ModPlaceableToolkit.DEFAULT_WINDOW_X,
        windowY = ModPlaceableToolkit.DEFAULT_WINDOW_Y,
        windowWidth = ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH,
        windowHeight = ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT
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
    self.selectionSyncDrawListener = addDrawListener("mptScenegraphSelectionSync", self, self.updateSelectionFromScenegraph)
    self:updateSelectionFromScenegraph()

    return self
end

function ModPlaceableToolkit.newHeadless()
    local self = setmetatable({}, { __index = ModPlaceableToolkit })

    self.window = nil
    self.isHeadless = true
    self.settings = {
        modExtractFolder = getAppDataPath() .. "GE_ModCache/",
        placeablesConfigFilename = "",
        backupFolder = "",
        lastPlaceableConfig = "",
        lastSavegamePlaceablesConfig = "",
        lastModPlaceableConfig = "",
        lastPreplacedPlaceableConfig = "",
        autoJump = false,
        windowX = ModPlaceableToolkit.DEFAULT_WINDOW_X,
        windowY = ModPlaceableToolkit.DEFAULT_WINDOW_Y,
        windowWidth = ModPlaceableToolkit.DEFAULT_WINDOW_WIDTH,
        windowHeight = ModPlaceableToolkit.DEFAULT_WINDOW_HEIGHT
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
    self.settings.backupFolder = xmlFile:getString("settings.backupFolder", self.settings.backupFolder)
    self.settings.lastPlaceableConfig = xmlFile:getString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)
    self.settings.lastPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastPlaceableConfig)
    self.settings.lastSavegamePlaceablesConfig = xmlFile:getString("settings.lastSavegamePlaceablesConfig", self.settings.lastSavegamePlaceablesConfig)
    self.settings.lastSavegamePlaceablesConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastSavegamePlaceablesConfig)
    self.settings.lastModPlaceableConfig = xmlFile:getString("settings.lastModPlaceableConfig", self.settings.lastModPlaceableConfig)
    self.settings.lastModPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastModPlaceableConfig)
    self.settings.lastPreplacedPlaceableConfig = xmlFile:getString("settings.lastPreplacedPlaceableConfig", self.settings.lastPreplacedPlaceableConfig)
    self.settings.lastPreplacedPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(self.settings.lastPreplacedPlaceableConfig)
    self.settings.autoJump = xmlFile:getBool("settings.autoJump", self.settings.autoJump)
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
    xmlFile:setString("settings.backupFolder", self.settings.backupFolder)
    xmlFile:setString("settings.lastPlaceableConfig", self.settings.lastPlaceableConfig)
    xmlFile:setString("settings.lastSavegamePlaceablesConfig", self.settings.lastSavegamePlaceablesConfig)
    xmlFile:setString("settings.lastModPlaceableConfig", self.settings.lastModPlaceableConfig)
    xmlFile:setString("settings.lastPreplacedPlaceableConfig", self.settings.lastPreplacedPlaceableConfig)
    xmlFile:setBool("settings.autoJump", self.settings.autoJump == true)
    xmlFile:setInt("settings.window#x", self.settings.windowX)
    xmlFile:setInt("settings.window#y", self.settings.windowY)
    xmlFile:setInt("settings.window#width", self.settings.windowWidth)
    xmlFile:setInt("settings.window#height", self.settings.windowHeight)

    xmlFile:save()
    xmlFile:delete()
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
    if not self.skipWindowGeometrySave then
        self:saveWindowGeometry()
    end
    local previewChanges = self:collectUnsavedPreviewChanges()
    local promptPreviewSave = function()
        local saveableCount = #previewChanges.transforms + #previewChanges.metadata + previewChanges.fencePointChangeCount
        if saveableCount > 0 then
            local prompt = string.format(
                "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) to placeables.xml?",
                #previewChanges.transforms,
                #previewChanges.metadata,
                previewChanges.fencePointChangeCount
            )
            YesNoDialog.show("Save changes before closing?", prompt, function(saveChanges)
                if not saveChanges then
                    printWarning("ModPlaceableToolkit: Toolkit closed with unsaved preview changes; preview nodes remain in the Scenegraph")
                    return
                end
                local saved, saveResult = self:saveUnsavedPreviewChanges(previewChanges, {suppressUIRefresh = true})
                if not saved then
                    printError("ModPlaceableToolkit: Close save failed: " .. tostring(saveResult))
                    return
                end
                print(string.format(
                    "ModPlaceableToolkit: Close save completed: %d placeable transform(s), %d metadata set(s), %d fence point(s)",
                    saveResult.transforms or 0,
                    saveResult.metadata or 0,
                    saveResult.fencePoints or 0
                ))
            end)
        end
    end

    if #self.pendingUniqueIds > 0 then
        YesNoDialog.show("Unsaved preplaced placeables?", string.format("Do you want to save them to '%s'?", self.settings.placeablesConfigFilename), function(yes)
            if yes then
                self:saveToXML()
            end
            promptPreviewSave()
        end)
    else
        promptPreviewSave()
    end

    if self.saveListener ~= nil then
        removeEventListener(HookType.ON_SAVE, self.saveListener)
        self.saveListener = nil
    end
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

    local closeToolkit = function()
        self:close()
    end
    if MessageBox ~= nil then
        MessageBox.show("Window size reset", "The Mod-Placeable Toolkit will close now. Reopen it to apply the default window size.", closeToolkit)
    else
        closeToolkit()
    end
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
            print(string.format("ModPlaceableToolkit: removed %d old XML backup(s)", cleanup.deleted))
        end
        if cleanup.cleanupError ~= nil then
            printWarning("ModPlaceableToolkit: backup cleanup incomplete: " .. tostring(cleanup.cleanupError))
        end
    end
    return backupFilename, backupError
end

function ModPlaceableToolkit:setPlaceableConfigFile(filepath)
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
            local title = modTitleCache[entry.modName]
            if title == nil then
                local resolvedXml = MPTPathResolver.resolveFile(entry.filename, {
                    sourceType = entry.sourceType,
                    modName = entry.modName,
                    modExtractFolder = self.settings.modExtractFolder
                })
                title = resolvedXml ~= nil and MPTPathResolver.resolveModDescTitleFromSource(resolvedXml) or nil
                if title ~= nil then
                    modTitleCache[entry.modName] = title
                end
            end
            entry.fallbackDisplayName = title
        end
    end
    self:refreshPreviewNodeIndex()

    if self.ui ~= nil and not options.suppressUIRefresh then
        self.ui:refreshWidgets()
    end

    return ok
end

function ModPlaceableToolkit:setUIStatus(message)
    self:setUIStatusSilent(message)
    print("ModPlaceableToolkit: " .. tostring(message))
end

function ModPlaceableToolkit:setUIStatusSilent(message)
    self.lastUIStatus = message
    if self.ui ~= nil and self.ui.statusLabel ~= nil then
        self.ui.statusLabel:setText(message)
    end
end

function ModPlaceableToolkit:setUIError(message)
    local errorMessage = tostring(message)
    self:setUIStatusSilent(errorMessage)
    local errorPrinter = self.uiErrorPrinter or printError
    errorPrinter("ModPlaceableToolkit: " .. errorMessage)
end

function ModPlaceableToolkit:addModPlaceableFromUI()
    return MPTPlaceableCreator.addModPlaceableFromUI(self)
end

function ModPlaceableToolkit:addReferencedPlaceableFromUI()
    return MPTPlaceableCreator.promptAddPreplacedPlaceable(self, true)
end

function ModPlaceableToolkit:addImportedPlaceableFromUI()
    return MPTPlaceableCreator.promptAddPreplacedPlaceable(self, false)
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
    if self:getMissingUniqueIdCount() > 0 then
        self:promptAddMissingUniqueIds(summary .. "\n\n")
    elseif MessageBox ~= nil then
        MessageBox.show("ModPlaceableToolkit validation", summary .. "\n\nNo XML or Scenegraph changes were made.")
    end
    return result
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

local function resetPreviewSelection(toolkit)
    toolkit.syncingSelectionFromToolkit = true
    clearSelection()
    toolkit.syncingSelectionFromToolkit = false
    toolkit.lastScenegraphSelectionCount = 0
    toolkit.lastScenegraphSelectionNode = nil
    toolkit.selectedPlaceableUniqueId = nil
    toolkit.selectedPlaceableRuntimeKey = nil
    if toolkit.ui ~= nil then
        toolkit.ui.selectedUniqueId = nil
        toolkit.ui.selectedRuntimeKey = nil
        toolkit.ui.selectedFencePointRuntimeKey = nil
        toolkit.ui.selectedFencePointIndex = nil
        toolkit.ui.placeableUniqueIdToRestore = nil
    end
end

function ModPlaceableToolkit:reloadFromUI()
    local selectedUniqueId = self.selectedPlaceableUniqueId
    local selectedRuntimeKey = self.selectedPlaceableRuntimeKey
    self.rebuildingPreviews = true
    resetPreviewSelection(self)
    removePreviewDrawListeners(self)

    local cleared, removedCount = MPTPreviewManager.clearTemporaryRoot()
    if not cleared then
        self.rebuildingPreviews = false
        self:setUIError(string.format("Reload failed; refusing to delete unmarked node '%s'", ModPlaceableToolkit.TEMP_ROOT_NAME))
        return false
    end

    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    local cacheCallOk, cacheOk = pcall(self.loadPlaceablesCache, self, {suppressUIRefresh = true})
    if not cacheCallOk or not cacheOk then
        if not cacheCallOk then
            printError("ModPlaceableToolkit: Reload cache failed: " .. tostring(cacheOk))
        else
            self:printUIIssues()
        end
        self:refreshPreviewNodeIndex()
        if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
        self.rebuildingPreviews = false
        self:setUIStatusSilent("Reload failed; see console")
        refreshViewport(true)
        return false
    end

    local previewCallOk, previewSummary = pcall(self.loadAllPlaceablePreviews, self)
    if not previewCallOk then
        self:refreshPreviewNodeIndex()
        if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
        self.rebuildingPreviews = false
        printError("ModPlaceableToolkit: Reload preview rebuild failed: " .. tostring(previewSummary))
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
    self.rebuildingPreviews = false
    self:printUIIssues()
    refreshViewport(true)
    print(string.format("ModPlaceableToolkit: Reload removed %d previews", removedCount))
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
    self:setPlaceableConfigFile(filepath)
    self:saveSettings()
    self:setUIStatus(self.ui:getSummary())
    return true
end

function ModPlaceableToolkit:importSavegamePlaceablesFromUI()
    local targetFilename = MPTPlaceableCreator.getDisplayedPath(self, "placeablesConfigFilenameText", "placeablesConfigFilename")
    if string.isNilOrWhitespace(targetFilename) or not fileExists(targetFilename) then
        self:setUIError("Import Savegame failed: Map placeables XML is missing")
        if MessageBox ~= nil then MessageBox.show("Import Savegame failed", "Map placeables XML is missing") end
        return false
    end
    if targetFilename ~= self.settings.placeablesConfigFilename then
        self:setPlaceableConfigFile(targetFilename)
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

    local plan, planError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    if plan == nil then
        self:setUIError("Import Savegame failed: " .. tostring(planError))
        if MessageBox ~= nil then MessageBox.show("Import Savegame failed", tostring(planError)) end
        return false
    end
    if plan.missingCount == 0 then
        self:setUIStatus(string.format("Savegame import: all %d placeables already exist", plan.sourceCount))
        return true
    end

    local overlapWarning = plan.existingCount == 0
        and "\n\nWarning: No savegame uniqueId currently exists in the map XML. Verify that the savegame belongs to this map."
        or ""
    YesNoDialog.show("Import Savegame placeables?", string.format(
        "Import %d missing placeable(s) into the map XML?\n\nCurrent map entries: %d\nMap-only entries: %d\nSavegame entries: %d\nImport entries: %d%s\n\nA map XML backup is created before writing. Missing mod dependencies are updated after the import.",
        plan.missingCount,
        plan.targetCount,
        plan.mapOnlyCount,
        plan.sourceCount,
        plan.missingCount,
        overlapWarning
    ), function(yes)
        if not yes then return end
        local ok, result = MPTSavegameImporter.execute(self, plan)
        if not ok then
            self:setUIError("Import Savegame failed: " .. tostring(result))
            if MessageBox ~= nil then MessageBox.show("Import Savegame failed", tostring(result)) end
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
            "ModPlaceableToolkit: imported %d savegame placeable(s); %d existing; backup: %s; dependencies added: %s; removed: %s",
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
        self:selectScenegraphNodeFromUI(node)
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
        local minX, minY, minZ, maxX, maxY, maxZ = recursiveBBox(EditorUtils.getBBoxWorld, node)
        if minX == math.huge then
            minX, minY, minZ = getWorldTranslation(node)
            maxX, maxY, maxZ = minX, minY, minZ
        end

        local centerX = (minX + maxX) * 0.5
        local centerY = (minY + maxY) * 0.5
        local centerZ = (minZ + maxZ) * 0.5
        local sizeX, sizeY, sizeZ = maxX - minX, maxY - minY, maxZ - minZ
        local radius = math.max(math.sqrt(sizeX * sizeX + sizeY * sizeY + sizeZ * sizeZ) * 0.5, 1)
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
        printWarning("ModPlaceableToolkit: Jump to object failed: " .. tostring(err))
        return false
    end
    return true
end

function ModPlaceableToolkit:setAutoJump(enabled)
    self.settings.autoJump = enabled == true
    self:saveSettings()
end

function ModPlaceableToolkit:toggleDebugDraw()
    return MPTDebugRenderer.toggle(self)
end

function ModPlaceableToolkit:deleteSelectedPlaceableFromUI()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        self:setUIStatus("No placeable selected")
        return false
    end
    if entry.isPreplaced and (entry.sceneNode == nil or not entityExists(entry.sceneNode)) then
        self:setUIError("Delete failed: selected preplaced Scenegraph node is not available")
        return false
    end

    local plan, planError = MPTPlaceableDeleter.analyze(
        self.settings.placeablesConfigFilename,
        entry.uniqueId
    )
    if plan == nil then
        self:setUIError("Delete failed: " .. tostring(planError))
        if MessageBox ~= nil then MessageBox.show("Delete selected object failed", tostring(planError)) end
        return false
    end

    local name = M79Utils.getPlaceableDisplayName(entry)
    local preplacedWarning = entry.isPreplaced
        and "\n\nThe real preplaced Scenegraph node and all its children will also be deleted. Save the map to persist this Scenegraph change."
        or "\n\nThe temporary preview will be removed."
    YesNoDialog.show("Delete selected object?", string.format(
        "Delete the complete selected placeable?\n\nName: %s\nUniqueId: %s\nXML entry: placeable(%d)%s\n\nA map XML backup is created before deletion.",
        tostring(name),
        tostring(entry.uniqueId),
        plan.targetEntry.index,
        preplacedWarning
    ), function(yes)
        if not yes then return end
        resetPreviewSelection(self)
        local deleted, result = MPTPlaceableDeleter.execute(self, plan)
        if not deleted then
            self:setUIError("Delete failed: " .. tostring(result))
            if MessageBox ~= nil then MessageBox.show("Delete selected object failed", tostring(result)) end
            return
        end

        local nodeDeleted, nodeError = MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
        if not nodeDeleted then
            local restored, restoreError = MPTPlaceableDeleter.restoreBackup(
                result.backupFilename,
                plan.filename
            )
            self:reloadFromUI()
            local message = restored
                and ("Preplaced Scenegraph deletion failed; map XML was restored: " .. tostring(nodeError))
                or string.format(
                    "Preplaced Scenegraph deletion failed and XML rollback failed: %s; rollback: %s",
                    tostring(nodeError),
                    tostring(restoreError)
                )
            self:setUIError(message)
            if MessageBox ~= nil then MessageBox.show("Delete selected object failed", message) end
            return
        end

        self:reloadFromUI()
        self:setUIStatusSilent(string.format("Deleted placeable '%s'", tostring(name)))
        print(string.format(
            "ModPlaceableToolkit: deleted placeable '%s' (uniqueId=%s); backup: %s; dependencies removed: %s",
            tostring(name),
            tostring(entry.uniqueId),
            tostring(result.backupFilename),
            result.dependencySummary ~= nil
                and tostring(result.dependencySummary.removed or 0)
                or (result.dependencyError ~= nil and ("failed (" .. tostring(result.dependencyError) .. ")") or "n/a")
        ))
    end)
    return true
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
    if ok then
        self:setUIStatus("Preview loaded: " .. tostring(entry.uniqueId))
    else
        self:setUIError("Preview failed: " .. tostring(result))
    end
    return ok
end

function ModPlaceableToolkit:selectScenegraphNodeFromUI(node)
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
    return true
end

function ModPlaceableToolkit:getToolkitSelectionTarget(node)
    local currentNode = node
    local depth = 0
    local auxiliarySuffix = ":husbandryFence"

    while currentNode ~= nil and currentNode ~= 0 and entityExists(currentNode) and depth < 256 do
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(currentNode, "runtimeKey")
        local uniqueId = MPTPreviewManager.getPreviewAttribute(currentNode, "uniqueId")
            or getUserAttribute(currentNode, "uniqueId")
        if M79Utils.toBool(getUserAttribute(currentNode, "mptFencePoint")) and not string.isNilOrWhitespace(runtimeKey) then
            local entryRuntimeKey = string.endsWith(runtimeKey, auxiliarySuffix)
                and string.sub(runtimeKey, 1, #runtimeKey - #auxiliarySuffix)
                or runtimeKey
            if self.placeablesByRuntimeKey[entryRuntimeKey] ~= nil then
                return entryRuntimeKey, runtimeKey, getUserAttribute(currentNode, "mptFencePointIndex")
            end
        end

        if not string.isNilOrWhitespace(runtimeKey) then
            local entryRuntimeKey = string.endsWith(runtimeKey, auxiliarySuffix)
                and string.sub(runtimeKey, 1, #runtimeKey - #auxiliarySuffix)
                or runtimeKey
            if self.placeablesByRuntimeKey[entryRuntimeKey] ~= nil then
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

    local selectionCount = getNumSelected()
    local node = selectionCount == 1 and getSelection(0) or nil
    if selectionCount == self.lastScenegraphSelectionCount and node == self.lastScenegraphSelectionNode then
        return
    end
    self.lastScenegraphSelectionCount = selectionCount
    self.lastScenegraphSelectionNode = node

    if node == nil or node == 0 or not entityExists(node) then return end

    if self.ui.parentNodeItems ~= nil and self.ui.parentNodeItems[tostring(node)] ~= nil then
        self.ui:selectFromScenegraph(nil, nil, nil, node)
        return
    end

    local runtimeKey, fencePointRuntimeKey, fencePointIndex = self:getToolkitSelectionTarget(node)
    if not string.isNilOrWhitespace(runtimeKey) then
        self.ui:selectFromScenegraph(runtimeKey, fencePointRuntimeKey, fencePointIndex)
    else
        self.ui:selectFromScenegraph(nil, nil, nil, node)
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

function ModPlaceableToolkit:syncSelectedPreplacedMetadata(entry, node)
    if entry == nil or string.isNilOrWhitespace(entry.uniqueId) then
        return false, "Selected preplaced placeable has no uniqueId"
    end
    if node == nil or node == 0 or not entityExists(node) then
        return false, "Selected preplaced Scenegraph node is not available"
    end

    local boughtWithFarmlandOverwrite = getUserAttribute(node, "boughtWithFarmlandOverwrite")
    if boughtWithFarmlandOverwrite == nil then
        return false, "Selected preplaced placeable has no boughtWithFarmlandOverwrite user attribute"
    end
    boughtWithFarmlandOverwrite = M79Utils.toBool(boughtWithFarmlandOverwrite)

    local filename = self.settings.placeablesConfigFilename
    local function readState(xmlName)
        local xmlFile = XMLFile.load(xmlName, filename)
        if xmlFile == nil then
            return nil, "Could not load map placeables XML"
        end
        local state = nil
        local matches = 0
        for _, key in xmlFile:iterator("placeables.placeable") do
            if xmlFile:getString(key .. "#uniqueId") == entry.uniqueId then
                matches = matches + 1
                state = {
                    key = key,
                    isPreplaced = xmlFile:getBool(key .. "#isPreplaced", false),
                    position = xmlFile:getString(key .. "#position"),
                    rotation = xmlFile:getString(key .. "#rotation"),
                    boughtWithFarmlandOverwrite = xmlFile:getBool(key .. "#boughtWithFarmlandOverwrite")
                }
            end
        end
        xmlFile:delete()
        if state == nil then
            return nil, "No XML entry found for uniqueId " .. tostring(entry.uniqueId)
        end
        if matches ~= 1 then
            return nil, "uniqueId is not unique in placeables.xml: " .. tostring(entry.uniqueId)
        end
        if not state.isPreplaced then
            return nil, "Selected XML entry is not marked as preplaced"
        end
        return state, nil
    end

    local before, stateError = readState("mptPreplacedMetadataBefore")
    if before == nil then
        return false, stateError
    end
    if (before.boughtWithFarmlandOverwrite == true) == boughtWithFarmlandOverwrite then
        return true, nil, false, nil
    end

    local backupFilename, backupError = self:createPlaceablesXmlBackup(filename)
    if backupFilename == nil then
        return false, "Backup failed: " .. tostring(backupError)
    end

    local verified, verifyError = readState("mptPreplacedMetadataVerified")
    if verified == nil then
        return false, verifyError
    end
    if verified.key ~= before.key
        or verified.position ~= before.position
        or verified.rotation ~= before.rotation
        or verified.boughtWithFarmlandOverwrite ~= before.boughtWithFarmlandOverwrite then
        return false, "Preplaced XML state changed while the backup was created"
    end

    local xmlFile = XMLFile.load("mptPreplacedMetadataWrite", filename)
    if xmlFile == nil then
        return false, "Could not reopen map placeables XML after backup"
    end
    M79Utils.setOptBool(xmlFile, verified.key, "boughtWithFarmlandOverwrite", boughtWithFarmlandOverwrite)
    local saveOk, saveResult = pcall(function()
        return xmlFile:save()
    end)
    xmlFile:delete()
    if not saveOk or saveResult == false then
        return false, "Could not save boughtWithFarmlandOverwrite: " .. tostring(saveResult)
    end

    local after, afterError = readState("mptPreplacedMetadataAfter")
    if after == nil then
        return false, afterError
    end
    if after.position ~= before.position or after.rotation ~= before.rotation then
        return false, "Preplaced position or rotation changed unexpectedly"
    end
    if (after.boughtWithFarmlandOverwrite == true) ~= boughtWithFarmlandOverwrite then
        return false, "boughtWithFarmlandOverwrite could not be verified"
    end

    self:loadPlaceablesCache()
    return true, nil, true, backupFilename
end

function ModPlaceableToolkit:syncSelectedFromUI()
    local node = self.previewNodesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if node == nil or not entityExists(node) then
        self:setUIStatus("Selected preview is not loaded")
        return false
    end
    M79Utils.selectAndRefresh(node)
    local result, err, _, savedMessage = self:updateSelectedModPlaceableInXml()
    self:loadPlaceablesCache()
    if err == nil then
        self:setUIStatus(savedMessage or "Selected preview synchronized")
    else
        self:setUIStatusSilent(tostring(err))
    end
    return err == nil
end

function ModPlaceableToolkit:syncAllFromUI()
    local changes = self:collectUnsavedPreviewChanges()
    if #changes.transforms == 0 and #changes.metadata == 0 and changes.fencePointChangeCount == 0 and #changes.fenceTransformErrors == 0 then
        self:setUIStatus("No changed placeable transforms, metadata or fence points found")
        return true
    end
    local saved, saveResult = self:saveUnsavedPreviewChanges(changes)
    if not saved then
        self:setUIError("Save all changes failed: " .. tostring(saveResult))
        return false
    end
    local message = string.format(
        "Saved all changes: %d placeable transform(s), %d metadata set(s), %d fence point(s), %d additional XML transform entry/entries normalized",
        saveResult.transforms or 0,
        saveResult.metadata or 0,
        saveResult.fencePoints or 0,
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

local function cachedEntryStillMatches(xmlFile, entry)
    if entry == nil or string.isNilOrWhitespace(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, "XML entry no longer exists: " .. tostring(entry ~= nil and entry.key or nil)
    end
    if not string.isNilOrWhitespace(xmlFile:getString(entry.key .. "#uniqueId")) then
        return false, "XML entry already has a uniqueId: " .. tostring(entry.key)
    end

    local attributes = {"filename", "position", "rotation"}
    for _, attribute in ipairs(attributes) do
        local currentValue = xmlFile:getString(entry.key .. "#" .. attribute)
        if currentValue ~= entry[attribute] then
            return false, string.format("XML entry changed at %s#%s", entry.key, attribute)
        end
    end
    return true, nil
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

    local function verifyEntries()
        local xmlFile = XMLFile.load("mptVerifyMissingUniqueIds", self.settings.placeablesConfigFilename)
        if xmlFile == nil then return false, "Could not load map placeables XML" end
        for _, entry in ipairs(missingEntries) do
            local matches, matchError = cachedEntryStillMatches(xmlFile, entry)
            if not matches then
                xmlFile:delete()
                return false, matchError
            end
        end
        xmlFile:delete()
        return true, nil
    end

    local verified, verifyError = verifyEntries()
    if not verified then return false, verifyError end

    local backupFilename, backupError = self:createPlaceablesXmlBackup(self.settings.placeablesConfigFilename)
    if backupFilename == nil then return false, "Backup failed: " .. tostring(backupError) end

    verified, verifyError = verifyEntries()
    if not verified then return false, verifyError end

    local xmlFile = XMLFile.load("mptAddMissingUniqueIds", self.settings.placeablesConfigFilename)
    if xmlFile == nil then return false, "Could not reload map placeables XML" end
    local existingUniqueIds = {}
    for _, key in xmlFile:iterator("placeables.placeable") do
        local uniqueId = xmlFile:getString(key .. "#uniqueId")
        if not string.isNilOrWhitespace(uniqueId) then existingUniqueIds[uniqueId] = true end
    end

    for _, entry in ipairs(missingEntries) do
        local matches, matchError = cachedEntryStillMatches(xmlFile, entry)
        if not matches then
            xmlFile:delete()
            return false, matchError
        end
        local identity = table.concat({entry.filename or "", entry.position or "", entry.rotation or "", entry.key}, "|")
        local uniqueId = Utils.getUniqueId(identity, existingUniqueIds, "placeable")
        xmlFile:setString(entry.key .. "#uniqueId", uniqueId)
        existingUniqueIds[uniqueId] = true
    end
    xmlFile:save()
    xmlFile:delete()
    self:loadPlaceablesCache()
    return true, {added = #missingEntries, backupFilename = backupFilename}
end

function ModPlaceableToolkit:promptAddMissingUniqueIds(messagePrefix)
    local missingCount = self:getMissingUniqueIdCount()
    if missingCount == 0 then
        if MessageBox ~= nil then MessageBox.show("Unique IDs", "All placeables already have a uniqueId.") end
        return false
    end

    YesNoDialog.show("Add missing unique IDs?", string.format("%sAdd a generated uniqueId to %d placeable entries?\n\nThe filename, position and rotation are verified and an XML backup is created first.", messagePrefix or "", missingCount), function(yes)
        if not yes then return end
        local ok, result = self:addMissingUniqueIds()
        if ok then
            local message = string.format("Added %d unique IDs.\n\nBackup: %s", result.added, tostring(result.backupFilename))
            self:setUIStatus(string.format("Added %d missing unique IDs", result.added))
            if MessageBox ~= nil then MessageBox.show("Unique IDs added", message) end
        else
            self:setUIError("Adding unique IDs failed: " .. tostring(result))
            if MessageBox ~= nil then MessageBox.show("Unique IDs not changed", tostring(result)) end
        end
    end)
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
                if not string.isNilOrWhitespace(entry.customImageFilename) then
                    setUserAttribute(match.node, "customImageFilename", UserAttributeType.STRING, entry.customImageFilename)
                end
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
    MPTPreviewManager.iteratePreviewNodes(function(node, isLegacy)
        local uniqueId = isLegacy and getUserAttribute(node, "uniqueId")
            or MPTPreviewManager.getPreviewAttribute(node, "uniqueId")
        local runtimeKey = isLegacy and getUserAttribute(node, "mptRuntimeKey")
            or MPTPreviewManager.getPreviewAttribute(node, "runtimeKey")
        if not string.isNilOrWhitespace(uniqueId) and self.previewNodesByUniqueId[uniqueId] == nil then
            self.previewNodesByUniqueId[uniqueId] = node
        end
        if string.isNilOrWhitespace(runtimeKey) and not string.isNilOrWhitespace(uniqueId) then
            local cacheEntry = self.placeablesByUniqueId[uniqueId]
            runtimeKey = cacheEntry ~= nil and cacheEntry.runtimeKey or nil
        end
        if not string.isNilOrWhitespace(runtimeKey) and self.previewNodesByRuntimeKey[runtimeKey] == nil then
            self.previewNodesByRuntimeKey[runtimeKey] = node
            local auxiliarySuffix = ":husbandryFence"
            local isAuxiliary = string.endsWith(runtimeKey, auxiliarySuffix)
            local entryRuntimeKey = isAuxiliary and string.sub(runtimeKey, 1, #runtimeKey - #auxiliarySuffix) or runtimeKey
            local cacheEntry = self.placeablesByRuntimeKey[entryRuntimeKey]
            MPTPreviewManager.updatePreviewName(node, cacheEntry, isAuxiliary and " Fence" or "")
            if cacheEntry ~= nil and not isAuxiliary then cacheEntry.status.previewLoaded = true; cacheEntry.sceneNode = node end
            if cacheEntry ~= nil and cacheEntry.isRiceField and not isAuxiliary then
                local positioned, positionError = MPTRiceFieldPreview.apply(self, cacheEntry, node)
                if not positioned then
                    printWarning("ModPlaceableToolkit: RiceField preview could not be positioned: " .. tostring(positionError))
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
    end, true)
    self:indexPreplacedSceneNodes()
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

function ModPlaceableToolkit:addPendingConfigEntry(uniqueId)
    if table.find(self.pendingUniqueIds, uniqueId) ~= nil then
        return
    end

    table.insert(self.pendingUniqueIds, uniqueId)
end

function ModPlaceableToolkit:onSave()
    self:saveToXML()
end

function ModPlaceableToolkit:saveToXML()
    if #self.pendingUniqueIds == 0 then
        return
    end

    local backupFilename, backupError = self:createPlaceablesXmlBackup(self.settings.placeablesConfigFilename)
    if backupFilename == nil then
        printError("ModPlaceableToolkit: pending preplaced save aborted; backup failed: " .. tostring(backupError))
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
        printError("ModPlaceableToolkit: " .. tostring(resolveError))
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
        printError("ModPlaceableToolkit: " .. tostring(resolveError))
        return nil, nil
    end

    return definition, resolvedXml
end

local function findAuxiliaryPreview(runtimeKey)
    local found = nil
    MPTPreviewManager.iteratePreviewNodes(function(node)
        if found == nil and M79Utils.toBool(getUserAttribute(node, "mptAuxiliaryPreview")) and MPTPreviewManager.getPreviewAttribute(node, "runtimeKey") == runtimeKey then
            found = node
        end
    end, false)
    return found
end

function ModPlaceableToolkit:loadHusbandryFencePreviews()
    local summary = {loaded = 0, alreadyLoaded = 0, failed = 0}
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.hasHusbandryFence then
            local auxiliaryRuntimeKey = entry.runtimeKey .. ":husbandryFence"
            if findAuxiliaryPreview(auxiliaryRuntimeKey) ~= nil then
                summary.alreadyLoaded = summary.alreadyLoaded + 1
            elseif not entry.isPreplaced or entry.sceneNode == nil or not entityExists(entry.sceneNode) then
                summary.failed = summary.failed + 1
                printError(string.format("ModPlaceableToolkit: [%s] Husbandry fence requires a matched preplaced scene node", entry.runtimeKey))
            else
                local context = buildResolverContext(self, entry, nil)
                local sceneXml = getUserAttribute(entry.sceneNode, "xmlFilename")
                local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml({
                    filename = not string.isNilOrWhitespace(sceneXml) and sceneXml or entry.filename,
                    sourceType = entry.sourceType,
                    modName = entry.modName
                }, context)
                local definition, fenceXml, fenceError
                if resolvedPlaceableXml ~= nil then
                    definition, fenceXml, fenceError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
                else
                    fenceError = placeableResolveError
                end

                if definition == nil then
                    summary.failed = summary.failed + 1
                    printError(string.format("ModPlaceableToolkit: [%s] Husbandry fence could not be resolved: %s", entry.runtimeKey, tostring(fenceError)))
                else
                    local wrapper, warnings = MPTFencePreview.create(self, entry, fenceXml, definition, {
                        auxiliary = true,
                        runtimeKey = auxiliaryRuntimeKey,
                        segments = entry.husbandryFenceSegments
                    })
                    if wrapper == nil then
                        summary.failed = summary.failed + 1
                        printError(string.format("ModPlaceableToolkit: [%s] Husbandry fence could not be created: %s", entry.runtimeKey, table.concat(warnings or {}, "; ")))
                    else
                        summary.loaded = summary.loaded + 1
                        for _, warning in ipairs(warnings or {}) do
                            printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(fenceXml)))
                        end
                        print(string.format("ModPlaceableToolkit: loaded husbandry fence with %d segments (%s)", #entry.husbandryFenceSegments, entry.runtimeKey))
                    end
                end
            end
        end
    end
    return summary
end

local function resolveFencePreviewEditContext(toolkit, entry, auxiliary)
    local runtimeKey = auxiliary and (entry.runtimeKey .. ":husbandryFence") or entry.runtimeKey
    local wrapper = auxiliary and findAuxiliaryPreview(runtimeKey) or toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
    if wrapper == nil or not entityExists(wrapper) then
        return nil, nil, nil, nil, "Fence preview is not loaded"
    end

    local definition, fenceXml, resolveError
    local options = {
        auxiliary = auxiliary,
        runtimeKey = runtimeKey,
        segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
    }
    if auxiliary then
        local context = buildResolverContext(toolkit, entry, nil)
        local sceneXml = entry.sceneNode ~= nil and entityExists(entry.sceneNode) and getUserAttribute(entry.sceneNode, "xmlFilename") or nil
        local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml({
            filename = not string.isNilOrWhitespace(sceneXml) and sceneXml or entry.filename,
            sourceType = entry.sourceType,
            modName = entry.modName
        }, context)
        if resolvedPlaceableXml ~= nil then
            definition, fenceXml, resolveError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
        else
            resolveError = placeableResolveError
        end
    else
        definition, fenceXml = resolveEntryDefinition(toolkit, entry, nil, nil)
        if definition == nil then
            resolveError = "Fence XML or I3D could not be resolved"
        end
    end

    if definition == nil then
        return nil, nil, nil, nil, tostring(resolveError)
    end
    return wrapper, fenceXml, definition, options, nil
end

function ModPlaceableToolkit:updateSelectedFencePreviewFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        self:setUIStatus("Select one fence control point first")
        return false
    end

    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local auxiliarySuffix = ":husbandryFence"
    local isAuxiliary = not string.isNilOrWhitespace(runtimeKey) and string.endsWith(runtimeKey, auxiliarySuffix)
    local entryRuntimeKey = isAuxiliary and string.sub(runtimeKey, 1, #runtimeKey - #auxiliarySuffix) or runtimeKey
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

    local ok, result, changedPointCount = MPTFencePreview.updateSelectedPoint(self, entry, wrapper, fenceXml, definition, options)
    if not ok then
        self:setUIError("Fence preview update failed: " .. tostring(result))
        return false
    end
    for _, warning in ipairs(result or {}) do
        printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(fenceXml)))
    end
    if self.ui ~= nil then
        self.ui:refreshWidgets(false)
    end
    self:setUIStatus(string.format("Fence preview updated from %d moved point(s); XML is unchanged", changedPointCount or 0))
    return true
end

local function verifyFenceEntryIdentity(xmlFile, entry)
    if entry == nil or string.isNilOrWhitespace(entry.key) or not xmlFile:hasProperty(entry.key) then
        return false, "The cached placeable XML entry no longer exists"
    end
    if not string.isNilOrWhitespace(entry.uniqueId) then
        if xmlFile:getString(entry.key .. "#uniqueId") ~= entry.uniqueId then
            return false, "The placeable uniqueId no longer matches the cached XML entry"
        end
        return true
    end
    for _, attribute in ipairs({"filename", "position", "rotation"}) do
        local expected = entry[attribute]
        if not string.isNilOrWhitespace(expected) and xmlFile:getString(entry.key .. "#" .. attribute) ~= expected then
            return false, "The placeable " .. attribute .. " no longer matches the cached XML entry"
        end
    end
    return true
end

local function verifyFencePointXmlState(xmlFile, entry, auxiliary, pendingPoints)
    local identityOk, identityError = verifyFenceEntryIdentity(xmlFile, entry)
    if not identityOk then
        return false, identityError
    end

    local segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
    local segmentRoot = auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"
    for _, point in ipairs(pendingPoints) do
        local beforeIndex = point.beforeSegmentIndex
        local afterIndex = point.afterSegmentIndex
        local beforeSegment = beforeIndex ~= nil and segments[beforeIndex] or nil
        local afterSegment = afterIndex ~= nil and segments[afterIndex] or nil
        if beforeSegment == nil and afterSegment == nil then
            return false, "A changed fence point no longer has an adjacent segment"
        end

        if beforeIndex ~= nil and beforeSegment == nil then
            return false, "The previous fence segment no longer exists in the cache"
        end
        if afterIndex ~= nil and afterSegment == nil then
            return false, "The next fence segment no longer exists in the cache"
        end
        if beforeSegment ~= nil then
            local beforeKey = string.format("%s%s(%d)", entry.key, segmentRoot, beforeIndex - 1)
            if not xmlFile:hasProperty(beforeKey) then
                return false, "The previous fence segment no longer exists in placeables.xml"
            end
            if xmlFile:getString(beforeKey .. "#id") ~= beforeSegment.id then
                return false, "The previous fence segment ID changed in placeables.xml"
            end
            if xmlFile:getString(beforeKey .. "#end") ~= point.xmlPosition then
                return false, "Fence point coordinates changed externally; reload before saving"
            end
        end
        if afterSegment ~= nil then
            local afterKey = string.format("%s%s(%d)", entry.key, segmentRoot, afterIndex - 1)
            if not xmlFile:hasProperty(afterKey) then
                return false, "The next fence segment no longer exists in placeables.xml"
            end
            if xmlFile:getString(afterKey .. "#id") ~= afterSegment.id then
                return false, "The next fence segment ID changed in placeables.xml"
            end
            if xmlFile:getString(afterKey .. "#start") ~= point.xmlPosition then
                return false, "Fence point coordinates changed externally; reload before saving"
            end
        end
    end
    return true
end

function ModPlaceableToolkit:saveFencePointGroupsToXml(groups)
    local preparedGroups = {}
    local totalPoints = 0
    for _, group in ipairs(groups or {}) do
        local pendingPoints = group.points or MPTFencePreview.getPendingXmlPoints(group.entry, group.auxiliary)
        if #pendingPoints > 0 then
            local gateTranslationsValid, gateTranslationError = MPTFencePreview.validatePendingGateTranslations(group.entry, group.auxiliary, pendingPoints)
            if not gateTranslationsValid then
                return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(gateTranslationError))
            end
            table.insert(preparedGroups, {
                entry = group.entry,
                auxiliary = group.auxiliary,
                points = pendingPoints
            })
            totalPoints = totalPoints + #pendingPoints
        end
    end
    if totalPoints == 0 then
        return true, {saved = 0, groups = 0, backupFilename = nil}
    end

    local filename = self.settings.placeablesConfigFilename
    if string.isNilOrWhitespace(filename) or not fileExists(filename) then
        return false, "Configured placeables.xml does not exist"
    end

    local function verifyAllGroups(xmlFile)
        for _, group in ipairs(preparedGroups) do
            local verified, verifyError = verifyFencePointXmlState(xmlFile, group.entry, group.auxiliary, group.points)
            if not verified then
                return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(verifyError))
            end
        end
        return true, nil
    end

    local verifyXml = XMLFile.load("mptVerifyFencePointGroups", filename)
    if verifyXml == nil then
        return false, "Could not load placeables.xml for fence-point verification"
    end
    local verified, verifyError = verifyAllGroups(verifyXml)
    verifyXml:delete()
    if not verified then
        return false, verifyError
    end

    local backupFilename, backupError = self:createPlaceablesXmlBackup(filename)
    if backupFilename == nil then
        return false, "Backup failed: " .. tostring(backupError)
    end

    local xmlFile = XMLFile.load("mptSaveFencePointGroups", filename)
    if xmlFile == nil then
        return false, "Could not reopen placeables.xml after backup: " .. backupFilename
    end
    local reverified, reverifyError = verifyAllGroups(xmlFile)
    if not reverified then
        xmlFile:delete()
        return false, tostring(reverifyError) .. "\nBackup: " .. backupFilename
    end

    local ok, saveError = pcall(function()
        for _, group in ipairs(preparedGroups) do
            local segmentRoot = group.auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"
            for _, point in ipairs(group.points) do
                if point.beforeSegmentIndex ~= nil then
                    local beforeKey = string.format("%s%s(%d)", group.entry.key, segmentRoot, point.beforeSegmentIndex - 1)
                    xmlFile:setString(beforeKey .. "#end", point.position)
                end
                if point.afterSegmentIndex ~= nil then
                    local afterKey = string.format("%s%s(%d)", group.entry.key, segmentRoot, point.afterSegmentIndex - 1)
                    xmlFile:setString(afterKey .. "#start", point.position)
                end
            end
        end
        local saveResult = xmlFile:save()
        if saveResult == false then
            error("XMLFile.save returned false")
        end
    end)
    xmlFile:delete()
    if not ok then
        return false, "Could not save fence points: " .. tostring(saveError) .. "\nBackup: " .. backupFilename
    end

    local resultXml = XMLFile.load("mptVerifySavedFencePointGroups", filename)
    if resultXml == nil then
        return false, "Could not verify saved fence points\nBackup: " .. backupFilename
    end
    local persisted = true
    for _, group in ipairs(preparedGroups) do
        local segmentRoot = group.auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment"
        for _, point in ipairs(group.points) do
            if point.beforeSegmentIndex ~= nil then
                local beforeKey = string.format("%s%s(%d)", group.entry.key, segmentRoot, point.beforeSegmentIndex - 1)
                if resultXml:getString(beforeKey .. "#end") ~= point.position then
                    persisted = false
                    break
                end
            end
            if point.afterSegmentIndex ~= nil then
                local afterKey = string.format("%s%s(%d)", group.entry.key, segmentRoot, point.afterSegmentIndex - 1)
                if resultXml:getString(afterKey .. "#start") ~= point.position then
                    persisted = false
                    break
                end
            end
            if point.beforeSegmentIndex == nil and point.afterSegmentIndex == nil then
                persisted = false
                break
            end
        end
        if not persisted then break end
    end
    resultXml:delete()
    if not persisted then
        return false, "Saved fence point verification failed\nBackup: " .. backupFilename
    end

    for _, group in ipairs(preparedGroups) do
        MPTFencePreview.markPointsSaved(group.points)
    end
    return true, {
        saved = totalPoints,
        groups = #preparedGroups,
        backupFilename = backupFilename
    }
end

function ModPlaceableToolkit:saveFencePointsToXml(entry, auxiliary)
    return self:saveFencePointGroupsToXml({
        {entry = entry, auxiliary = auxiliary}
    })
end

function ModPlaceableToolkit:promptSaveSelectedFencePoints()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local selectedPoint = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
    local selectedFence = selectedNode ~= nil and selectedNode ~= 0 and M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
    if not selectedPoint and not selectedFence then
        self:setUIStatus("Select one fence or fence control point first")
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) then
        self:setUIError("Selected fence point has no runtime key")
        return false
    end
    local auxiliarySuffix = ":husbandryFence"
    local auxiliary = string.endsWith(runtimeKey, auxiliarySuffix)
    local entryRuntimeKey = auxiliary and string.sub(runtimeKey, 1, #runtimeKey - #auxiliarySuffix) or runtimeKey
    local entry = self.placeablesByRuntimeKey[entryRuntimeKey]
    if entry == nil then
        self:setUIError("Fence entry could not be found")
        return false
    end
    local wrapper = self.previewNodesByRuntimeKey[runtimeKey]
    local wholeFenceMove, wholeFenceMoveError = MPTFencePreview.getWholeFenceMove(
        wrapper,
        auxiliary,
        auxiliary and entry.husbandryFenceSegmentChainValid or entry.fenceSegmentChainValid
    )
    if wholeFenceMoveError ~= nil then
        self:setUIError("Fence save failed: " .. tostring(wholeFenceMoveError))
        return false
    end
    local pendingPoints = MPTFencePreview.getPendingXmlPoints(entry, auxiliary)
    local movedPoints = MPTFencePreview.getMovedScenePoints(entry, auxiliary)
    local changedPoints = {}
    for _, point in ipairs(pendingPoints) do changedPoints[point] = true end
    for _, moved in ipairs(movedPoints) do changedPoints[moved.point] = true end
    if wholeFenceMove ~= nil then
        for _, point in ipairs(entry.fenceControlPoints or {}) do changedPoints[point] = true end
    end
    local changedPointCount = 0
    for _ in pairs(changedPoints) do changedPointCount = changedPointCount + 1 end
    if changedPointCount == 0 then
        self:setUIStatus("No changed fence points found")
        return true
    end

    local wholeFenceText = wholeFenceMove ~= nil and "\n\nThe complete normal fence translation will be applied to every segment." or ""
    YesNoDialog.show("Save fence points?", string.format("Save %d changed fence point(s) to placeables.xml?%s\n\nMoved points are adopted automatically. Original coordinates are verified and an XML backup is created first.", changedPointCount, wholeFenceText), function(yes)
        if not yes then return end
        if #movedPoints > 0 then
            local adopted, adoptError = self:adoptMovedFencePoints({
                movedScenePointCount = #movedPoints,
                movedFenceGroups = {
                    {entry = entry, auxiliary = auxiliary, movedPoints = movedPoints}
                }
            })
            if not adopted then
                self:setUIError("Fence point adoption failed: " .. tostring(adoptError))
                return
            end
        end
        if wholeFenceMove ~= nil then
            local adopted, adoptError = self:adoptMovedWholeFences({
                movedWholeFenceGroups = {
                    {entry = entry, auxiliary = false, wrapper = wrapper, move = wholeFenceMove}
                }
            })
            if not adopted then
                self:setUIError("Complete fence movement failed: " .. tostring(adoptError))
                return
            end
        end
        local ok, result = self:saveFencePointsToXml(entry, auxiliary)
        if not ok then
            self:setUIError("Fence point save failed: " .. tostring(result))
            return
        end
        self:loadPlaceablesCache()
        self:setUIStatus(string.format("Saved %d fence point(s) to placeables.xml", result.saved))
        print(string.format("ModPlaceableToolkit: Fence point backup: %s", tostring(result.backupFilename)))
    end)
    return true
end

function ModPlaceableToolkit:saveSelectedChangesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode ~= nil and selectedNode ~= 0
        and (M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))) then
        return self:promptSaveSelectedFencePoints()
    end
    return self:syncSelectedFromUI()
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
        printError("Error: I3D could not be loaded: " .. tostring(definition.i3dFilename))
        return nil
    end

    local warnings = MPTPathResolver.applyDeletedNodes(i3dRef, definition.deletedNodes, definition.i3dMappings)
    for _, warning in ipairs(warnings) do
        printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(resolvedXml)))
    end

    return i3dRef, definition.displayName, definition
end

local function createPreviewNode(i3dRef, attrs)
    if attrs == nil then
        printError("Error: attrs is nil")
        return nil
    end

    return MPTPreviewManager.createPreviewNode(attrs, i3dRef)
end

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
    local normalizedPosition = M79Utils.normalizeVec3(attrs.position)
    local normalizedRotation = M79Utils.normalizeVec3(attrs.rotation)
    if normalizedPosition == nil or normalizedRotation == nil then
        printError("Error: Position or rotation is not a valid three-component vector")
        return false
    end

    local xmlFile = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if xmlFile == nil then
        printError("Error: Could not load map placeables config file")
        return false
    end

    local changed = false
    local isNewEntry = false
    local metadataChanged = false
    local normalizedEntryCount = 0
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
            local currentPosition = M79Utils.normalizeVec3(xmlFile:getString(foundKey .. "#position"))
            local currentRotation = M79Utils.normalizeVec3(xmlFile:getString(foundKey .. "#rotation"))
            changed = currentPosition ~= normalizedPosition or currentRotation ~= normalizedRotation
            if changed then
                xmlFile:setString(foundKey .. "#position", normalizedPosition)
                xmlFile:setString(foundKey .. "#rotation", normalizedRotation)
            end
        else
            if options.existingOnly then error("No XML entry found for uniqueId " .. tostring(attrs.uniqueId)) end
            -- Eintrag existiert nicht: komplett neu anlegen (Attribute in fixer Reihenfolge)
            local n = xmlFile:getNumOfElements("placeables.placeable")
            foundKey = string.format("placeables.placeable(%d)", n)

            xmlFile:setString(foundKey .. "#modName", attrs.modName)
            xmlFile:setString(foundKey .. "#filename", attrs.filename)
            xmlFile:setString(foundKey .. "#uniqueId", attrs.uniqueId)
            xmlFile:setString(foundKey .. "#position", normalizedPosition)
            xmlFile:setString(foundKey .. "#rotation", normalizedRotation)
            changed = true
            isNewEntry = true
        end

        if isNewEntry or options.syncMetadata then
            metadataChanged = MPTPlaceableMetadata.writeXml(xmlFile, foundKey, attrs)
        end

        for _, key in xmlFile:iterator("placeables.placeable") do
            local positionPath = key .. "#position"
            local rotationPath = key .. "#rotation"
            local currentPosition = xmlFile:getString(positionPath)
            local currentRotation = xmlFile:getString(rotationPath)
            local formattedPosition = M79Utils.normalizeVec3(currentPosition)
            local formattedRotation = M79Utils.normalizeVec3(currentRotation)
            if formattedPosition ~= nil and formattedRotation ~= nil
                and (currentPosition ~= formattedPosition or currentRotation ~= formattedRotation) then
                xmlFile:setString(positionPath, formattedPosition)
                xmlFile:setString(rotationPath, formattedRotation)
                normalizedEntryCount = normalizedEntryCount + 1
            end
        end

        if changed or metadataChanged or normalizedEntryCount > 0 then xmlFile:save() end
    end)

    -- Always release the file handle
    xmlFile:delete()

    if not ok then
        printError("Error: Could not update placeables.xml: " .. tostring(err))
        return false
    end

    if not options.skipReload then self:loadPlaceablesCache() end
    return true, changed, normalizedEntryCount, metadataChanged
end

local function buildTransformAttrsFromNode(node)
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
    local attrs = MPTPlaceableMetadata.readUserAttributes(node, MPTPreviewManager.getPreviewAttribute(node, "sourceType")) or {}
    attrs.uniqueId = uniqueId
    attrs.position = M79Utils.fmtPos(x, y, z)
    attrs.rotation = M79Utils.fmtRotDeg(rx, ry, rz)
    return attrs
end

-- Import alle Mod Placeables aus dem xml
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
        if not string.isNilOrWhitespace(definition.displayName) and not string.startsWith(definition.displayName, "$l10n_") and string.isNilOrWhitespace(entry.displayName) then
            entry.displayName = definition.displayName
        end
        local wrapper, warnings = MPTFencePreview.create(self, entry, resolvedXml, definition)
        if wrapper == nil then
            return false, warnings ~= nil and table.concat(warnings, "; ") or "Fence preview could not be created"
        end
        for _, warning in ipairs(warnings or {}) do
            printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(resolvedXml)))
        end
        entry.status.previewLoaded = true
        entry.sceneNode = wrapper
        self.previewNodesByRuntimeKey[entry.runtimeKey] = wrapper
        if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
            self.previewNodesByUniqueId[entry.uniqueId] = wrapper
        end
        print(string.format("ModPlaceableToolkit: loaded fence %s with %d segments (%s)", tostring(entry.filename), #entry.fenceSegments, entry.runtimeKey))
        return true, wrapper
    end

    local i3dRef, dispName, definition = loadXmlAndImportI3dNode(self, entry, nil, modRoot)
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
        local pumpLoaded, pumpError = MPTRiceFieldPreview.ensurePumpPreview(wrapper, definition)
        if not pumpLoaded then
            printWarning("ModPlaceableToolkit: RiceField pump preview could not be loaded: " .. tostring(pumpError))
        end
    else
        local px, py, pz = M79Utils.parseVec3(entry.position)
        if px ~= nil then setWorldTranslation(wrapper, px, py, pz) end
        local rxDeg, ryDeg, rzDeg = M79Utils.parseVec3(entry.rotation)
        if rxDeg ~= nil then
            setWorldRotation(wrapper, M79Utils.degToRad(rxDeg), M79Utils.degToRad(ryDeg), M79Utils.degToRad(rzDeg))
        end
    end
    MPTPreviewManager.loadDynamicallyLoadedParts(wrapper, definition, definition.xmlFilename)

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
    local dynamicallyLoadedParts = {loaded = 0, alreadyLoaded = 0, filtered = 0, failed = 0}
    for _, entry in ipairs(self.placeablesCache or {}) do
        if entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
            local definitionEntry = entry
            if entry.isPreplaced then
                local sceneXmlFilename = getUserAttribute(entry.sceneNode, "xmlFilename")
                if not string.isNilOrWhitespace(sceneXmlFilename) then
                    definitionEntry = {}
                    for key, value in pairs(entry) do
                        definitionEntry[key] = value
                    end
                    definitionEntry.filename = sceneXmlFilename
                end
            end
            if not string.isNilOrWhitespace(definitionEntry.filename) then
                local definition, resolvedXml = resolveEntryDefinition(self, definitionEntry, nil, nil)
                if definition ~= nil then
                    local partSummary = MPTPreviewManager.loadDynamicallyLoadedParts(entry.sceneNode, definition, resolvedXml)
                    dynamicallyLoadedParts.loaded = dynamicallyLoadedParts.loaded + partSummary.loaded
                    dynamicallyLoadedParts.alreadyLoaded = dynamicallyLoadedParts.alreadyLoaded + partSummary.alreadyLoaded
                    dynamicallyLoadedParts.filtered = dynamicallyLoadedParts.filtered + partSummary.filtered
                    dynamicallyLoadedParts.failed = dynamicallyLoadedParts.failed + partSummary.failed
                end
            end
        end
    end
    local husbandryFences = self:loadHusbandryFencePreviews()
    self:refreshPreviewNodeIndex()
    print(string.format("ModPlaceableToolkit: startup load finished: %d loaded, %d existing, %d failed", loaded, alreadyLoaded, failed))
    print(string.format("ModPlaceableToolkit: husbandry fences: %d loaded, %d existing, %d failed", husbandryFences.loaded, husbandryFences.alreadyLoaded, husbandryFences.failed))
    print(string.format("ModPlaceableToolkit: dynamically loaded parts: %d loaded, %d existing, %d filtered, %d failed", dynamicallyLoadedParts.loaded, dynamicallyLoadedParts.alreadyLoaded, dynamicallyLoadedParts.filtered, dynamicallyLoadedParts.failed))
    return {loaded = loaded, alreadyLoaded = alreadyLoaded, failed = failed, husbandryFences = husbandryFences, dynamicallyLoadedParts = dynamicallyLoadedParts}
end

-- Position/Rotation für alle ModPlaceables aktualisieren
function ModPlaceableToolkit:updateModPlaceablesPosRot()
    local previewEntries = MPTPreviewManager.collectPreviewNodes(true)
    local summary = {updated = 0, unchanged = 0, normalized = 0, skipped = 0, failed = 0}
    if #previewEntries == 0 then
        printError("Error: No temporary or legacy ModPlaceable previews found")
        return summary
    end

    if #previewEntries > 0 then
        local backupFilename, backupError = self:createPlaceablesXmlBackup(self.settings.placeablesConfigFilename)
        if backupFilename == nil then
            printError("ModPlaceableToolkit: Sync all aborted; backup failed: " .. tostring(backupError))
            summary.failed = #previewEntries
            return summary
        end
        print("ModPlaceableToolkit: XML backup created: " .. backupFilename)
    end

    for _, previewEntry in ipairs(previewEntries) do
        if M79Utils.toBool(getUserAttribute(previewEntry.node, "mptFencePreview")) then
            summary.skipped = summary.skipped + 1
        else
            local attrs, attrError = buildTransformAttrsFromNode(previewEntry.node)
            if attrs == nil then
                summary.skipped = summary.skipped + 1
                printWarning("ModPlaceableToolkit: " .. tostring(attrError))
            else
                local ok, changed, normalizedEntryCount, metadataChanged = self:upsertPlaceableByUniqueIdXML(attrs, {
                    skipReload = true,
                    existingOnly = true,
                    syncMetadata = true
                })
                if not ok then summary.failed = summary.failed + 1
                elseif changed or metadataChanged then summary.updated = summary.updated + 1
                else summary.unchanged = summary.unchanged + 1 end
                summary.normalized = summary.normalized + (normalizedEntryCount or 0)
            end
        end
    end

    self:loadPlaceablesCache()
    local message = string.format("Sync all: updated=%d unchanged=%d additionallyNormalized=%d skipped=%d failed=%d", summary.updated, summary.unchanged, summary.normalized, summary.skipped, summary.failed)
    print("ModPlaceableToolkit: " .. message)
    return summary
end

function ModPlaceableToolkit:collectUnsavedPreviewChanges()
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
    for _, preview in ipairs(MPTPreviewManager.collectPreviewNodes(false)) do
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(preview.node, "runtimeKey")
        local auxiliary = M79Utils.toBool(getUserAttribute(preview.node, "mptAuxiliaryPreview"))
        local entry = not auxiliary and not string.isNilOrWhitespace(runtimeKey) and self.placeablesByRuntimeKey[runtimeKey] or nil
        if entry ~= nil and not entry.isFence and not entry.isRiceField then
            local difference = MPTValidation.getTransformDifference(entry, preview.node)
            if difference ~= nil and difference.changed then
                table.insert(changes.transforms, {entry = entry, node = preview.node})
            end
            if MPTPlaceableMetadata.differsFromEntry(entry, preview.node) then
                table.insert(changes.metadata, {entry = entry, node = preview.node})
            end
        end
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        local variants = {
            {enabled = entry.isFence, auxiliary = false},
            {enabled = entry.hasHusbandryFence, auxiliary = true}
        }
        for _, variant in ipairs(variants) do
            if variant.enabled then
                local variantRuntimeKey = variant.auxiliary and (entry.runtimeKey .. ":husbandryFence") or entry.runtimeKey
                local wrapper = self.previewNodesByRuntimeKey[variantRuntimeKey]
                local wholeFenceMove, transformError = MPTFencePreview.getWholeFenceMove(
                    wrapper,
                    variant.auxiliary,
                    variant.auxiliary and entry.husbandryFenceSegmentChainValid or entry.fenceSegmentChainValid
                )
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
                        auxiliary = false,
                        wrapper = wrapper,
                        move = wholeFenceMove
                    })
                    for _, point in ipairs(entry.fenceControlPoints or {}) do
                        changedFencePoints[point] = true
                    end
                end
                local movedPoints = MPTFencePreview.getMovedScenePoints(entry, variant.auxiliary)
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
    return changes
end

function ModPlaceableToolkit:adoptMovedFencePoints(changes)
    local adoptedPointCount = 0
    for _, group in ipairs(changes.movedFenceGroups or {}) do
        local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, group.entry, group.auxiliary)
        if wrapper == nil then
            return false, string.format("%s: %s", tostring(group.entry.runtimeKey), tostring(resolveError))
        end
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
        adoptedPointCount = adoptedPointCount + (changedPointCount or 0)
        for _, warning in ipairs(warnings or {}) do
            printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(fenceXml)))
        end
    end
    return true, adoptedPointCount
end

function ModPlaceableToolkit:adoptMovedWholeFences(changes)
    local adoptedPointCount = 0
    for _, group in ipairs(changes.movedWholeFenceGroups or {}) do
        if group.auxiliary then
            return false, "Whole-fence movement is only supported for normal newFence fences"
        end
        local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, group.entry, false)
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
            printWarning(string.format("ModPlaceableToolkit: %s (%s)", warning, tostring(fenceXml)))
        end
    end
    return true, adoptedPointCount
end

function ModPlaceableToolkit:saveUnsavedPreviewChanges(changes, options)
    options = options or {}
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
        changes = self:collectUnsavedPreviewChanges()
    end
    local adoptedWholeFencePoints = 0
    if changes.movedWholeFenceCount > 0 then
        local adopted, adoptResult = self:adoptMovedWholeFences(changes)
        if not adopted then
            return false, "Complete fence movement could not be adopted: " .. tostring(adoptResult)
        end
        adoptedWholeFencePoints = adoptResult or 0
        changes = self:collectUnsavedPreviewChanges()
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

    local savedTransforms = 0
    local savedMetadata = 0
    local normalizedTransformEntries = 0
    local transformBackupFilename = nil
    if #placeableChanges > 0 then
        local backupFilename, backupError = self:createPlaceablesXmlBackup(self.settings.placeablesConfigFilename)
        if backupFilename == nil then
            return false, "Placeable backup failed: " .. tostring(backupError)
        end
        transformBackupFilename = backupFilename
        for _, placeableChange in ipairs(placeableChanges) do
            local attrs, attrError = buildTransformAttrsFromNode(placeableChange.node)
            if attrs == nil then
                return false, tostring(attrError)
            end
            local updated, changed, normalizedEntryCount, metadataChanged = self:upsertPlaceableByUniqueIdXML(attrs, {
                skipReload = true,
                existingOnly = true,
                syncMetadata = true
            })
            if not updated then
                return false, "Placeable could not be written: " .. tostring(placeableChange.entry.runtimeKey)
            end
            if changed then savedTransforms = savedTransforms + 1 end
            if metadataChanged then savedMetadata = savedMetadata + 1 end
            normalizedTransformEntries = normalizedTransformEntries + (normalizedEntryCount or 0)
        end
    end
    local savedFencePoints = 0
    local fenceBackupFilename = nil
    if #changes.pendingFenceGroups > 0 then
        local saved, saveResult = self:saveFencePointGroupsToXml(changes.pendingFenceGroups)
        if not saved then
            return false, "Fence points could not be saved: " .. tostring(saveResult)
        end
        savedFencePoints = saveResult.saved or 0
        fenceBackupFilename = saveResult.backupFilename
    end
    if #placeableChanges > 0 or #changes.pendingFenceGroups > 0 then
        self:loadPlaceablesCache({suppressUIRefresh = options.suppressUIRefresh})
    end
    if transformBackupFilename ~= nil then
        print(string.format(
            "ModPlaceableToolkit: Saved %d changed preview transform(s) and %d changed metadata set(s), normalized %d additional XML transform entry/entries; backup: %s",
            savedTransforms,
            savedMetadata,
            normalizedTransformEntries,
            transformBackupFilename
        ))
    end
    if fenceBackupFilename ~= nil then
        print(string.format(
            "ModPlaceableToolkit: Saved %d fence point(s) from %d fence(s); backup: %s",
            savedFencePoints,
            #changes.pendingFenceGroups,
            fenceBackupFilename
        ))
    end
    return true, {
        transforms = savedTransforms,
        metadata = savedMetadata,
        normalizedTransforms = normalizedTransformEntries,
        fencePoints = savedFencePoints,
        adoptedFencePoints = adoptedFencePoints,
        adoptedWholeFencePoints = adoptedWholeFencePoints,
        transformBackupFilename = transformBackupFilename,
        fenceBackupFilename = fenceBackupFilename
    }
end

function ModPlaceableToolkit:clearTemporaryPreviewNodes(requireConfirmation)
    local temporaryRoot = MPTPreviewManager.getTemporaryRoot()
    local previewCount = #MPTPreviewManager.collectPreviewNodes(false)
    if temporaryRoot == nil then
        print("ModPlaceableToolkit: No temporary preview nodes to clear")
        return true
    end

    local clearNodes = function()
        self.rebuildingPreviews = true
        resetPreviewSelection(self)
        removePreviewDrawListeners(self)

        local ok, removedCount = MPTPreviewManager.clearTemporaryRoot()
        if not ok then
            self.rebuildingPreviews = false
            self:setUIError(string.format("Refusing to delete unmarked node '%s'", ModPlaceableToolkit.TEMP_ROOT_NAME))
            return
        end

        self.previewNodesByUniqueId = {}
        self.previewNodesByRuntimeKey = {}
        local cacheCallOk, cacheOk = pcall(self.loadPlaceablesCache, self, {suppressUIRefresh = true})
        if not cacheCallOk or not cacheOk then
            if not cacheCallOk then
                printError("ModPlaceableToolkit: Clear cache reload failed: " .. tostring(cacheOk))
            else
                self:printUIIssues()
            end
            self:refreshPreviewNodeIndex()
            if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
            self.rebuildingPreviews = false
            self:setUIStatusSilent("Previews cleared, but XML reload failed; see console")
            refreshViewport(true)
            return
        end
        if self.ui ~= nil then
            self.ui:refreshWidgets()
        end
        self.rebuildingPreviews = false
        refreshViewport(true)
        print(string.format("ModPlaceableToolkit: Cleared %d temporary preview nodes", removedCount))
    end

    local changes = self:collectUnsavedPreviewChanges()

    local saveChangesAndClear = function()
        local saved, saveError = self:saveUnsavedPreviewChanges(changes)
        if not saved then
            local message = "Clear cancelled: " .. tostring(saveError)
            self:setUIError(message)
            return
        end
        clearNodes()
    end

    if requireConfirmation then
        if #changes.transforms > 0 or #changes.metadata > 0 or changes.fencePointChangeCount > 0 then
            local prompt = string.format(
                "Save %d changed placeable transform(s), %d changed metadata set(s) and %d changed fence point(s) before clearing %d temporary previews?",
                #changes.transforms,
                #changes.metadata,
                changes.fencePointChangeCount,
                previewCount
            )
            YesNoDialog.show("Save changes before clearing?", prompt, function(saveChanges)
                if saveChanges then
                    saveChangesAndClear()
                    return
                end
                YesNoDialog.show(
                    "Discard unsaved changes?",
                    "Delete all temporary previews and permanently discard the detected changes?",
                    function(discardChanges)
                        if discardChanges then clearNodes() end
                    end
                )
            end)
            return true
        end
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

function ModPlaceableToolkit:updateSelectedModPlaceableInXml()
    local selNode = getSelection(0)
    if selNode == 0 or selNode == nil then
        printError("No node selected")
        return false, "No node selected"
    end
    local preplacedEntry = self:getSelectedPreplacedEntry(selNode)
    if preplacedEntry ~= nil then
        local ok, syncError, changed, backupFilename = self:syncSelectedPreplacedMetadata(preplacedEntry, selNode)
        if not ok then
            printError("ModPlaceableToolkit: Preplaced metadata sync failed: " .. tostring(syncError))
            return false, syncError
        end
        local boughtWithFarmlandOverwrite = M79Utils.toBool(getUserAttribute(selNode, "boughtWithFarmlandOverwrite"))
        local message = changed
            and string.format("Saved preplaced metadata: boughtWithFarmlandOverwrite=%s (uniqueId=%s); position and rotation unchanged", tostring(boughtWithFarmlandOverwrite), tostring(preplacedEntry.uniqueId))
            or string.format("No XML changes: boughtWithFarmlandOverwrite is already %s for preplaced %s; position and rotation unchanged", tostring(boughtWithFarmlandOverwrite), tostring(preplacedEntry.uniqueId))
        if backupFilename ~= nil then
            print("ModPlaceableToolkit: XML backup created: " .. backupFilename)
        end
        return true, nil, changed, message
    end
    local attrs, err = buildTransformAttrsFromNode(selNode)
    if attrs == nil then
        printError(err)
        return false, err
    else
        local backupFilename, backupError = self:createPlaceablesXmlBackup(self.settings.placeablesConfigFilename)
        if backupFilename == nil then
            local message = "Backup failed: " .. tostring(backupError)
            printError("ModPlaceableToolkit: selected transform sync aborted; " .. message)
            return false, message
        end
        local ok, changed, normalizedEntryCount, metadataChanged = self:upsertPlaceableByUniqueIdXML(attrs, {
            existingOnly = true,
            syncMetadata = true
        })
        if ok then
            print("ModPlaceableToolkit: XML backup created: " .. backupFilename)
            local message = (changed or metadataChanged)
                and string.format("Saved placeable: transformChanged=%s metadataChanged=%s position=%s rotation=%s (uniqueId=%s); normalized %d additional XML transform entry/entries", tostring(changed), tostring(metadataChanged), tostring(attrs.position), tostring(attrs.rotation), tostring(attrs.uniqueId), normalizedEntryCount or 0)
                or ((normalizedEntryCount or 0) > 0
                    and string.format("Selected transform unchanged; normalized %d XML transform entry/entries", normalizedEntryCount)
                    or string.format("No XML changes: placeable transform and metadata are already unchanged (uniqueId=%s)", tostring(attrs.uniqueId)))
            return true, nil, changed or metadataChanged, message
        end
    end
    return false, "Could not update placeables.xml"
end

function ModPlaceableToolkit:CheckDependencies(options)
    options = options or {}
    if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) then
        printError("CheckDependencies: placeablesConfigFilename ist nicht gesetzt.")
        return nil
    end

    -- 1) Required Mods aus placeables.xml sammeln
    local requiredMods = {}

    local cfg = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if cfg == nil then
        printError("CheckDependencies: Konnte placeables.xml nicht laden: " .. tostring(self.settings.placeablesConfigFilename))
        return nil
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
        return nil
    end

    -- Dependency-Basis-Pfad (für Robustheit)
    local depRoot = "modDesc.dependencies"
    if not md:hasProperty(depRoot) and md:hasProperty("dependencies") then
        depRoot = "dependencies"
    end

    -- 4) Existierende Dependencies in ihrer bisherigen Reihenfolge lesen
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

    -- 5) Benötigte bestehende Dependencies behalten; ungenutzte und doppelte entfernen
    local desiredDependencies = {}
    local desiredSet = {}
    local removedNames = {}
    for _, e in ipairs(depEntries) do
        if not string.isNilOrWhitespace(e.name) and requiredMods[e.name] and not desiredSet[e.name] then
            desiredSet[e.name] = true
            table.insert(desiredDependencies, e.name)
        else
            table.insert(removedNames, tostring(e.name or ""))
        end
    end

    -- 6) Fehlende Dependencies deterministisch am Ende ergänzen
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

    print(string.format("CheckDependencies: modDesc.xml abgeglichen. Added=%d Removed=%d (%s)", added, removed, modDescFilename))
    if not options.suppressMessage and MessageBox ~= nil then
        MessageBox.show("CheckDependencies", string.format("modDesc.xml Dependencies abgeglichen.\nHinzugefügt: %d\nEntfernt: %d", added, removed))
    end
    return {added = added, removed = removed, unused = removed, filename = modDescFilename}
end

ModPlaceableToolkit.new()
