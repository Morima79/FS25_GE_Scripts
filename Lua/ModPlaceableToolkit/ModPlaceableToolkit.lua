-- Author:Morima79
-- Name:ModPlaceableToolkit
-- Namespace: local
-- Description:Manage and safely synchronize FS25 map placeables in GIANTS Editor
-- Icon:iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAAXNSR0IArs4c6QAAAARnQU1BAACxjwv8YQUAAAAJcEhZcwAADsIAAA7CARUoSoAAAAAZdEVYdFNvZnR3YXJlAFBhaW50Lk5FVCA1LjEuMTITAUd0AAAAuGVYSWZJSSoACAAAAAUAGgEFAAEAAABKAAAAGwEFAAEAAABSAAAAKAEDAAEAAAACAAAAMQECABEAAABaAAAAaYcEAAEAAABsAAAAAAAAAPJ2AQDoAwAA8nYBAOgDAABQYWludC5ORVQgNS4xLjEyAAADAACQBwAEAAAAMDIzMAGgAwABAAAAAQAAAAWgBAABAAAAlgAAAAAAAAACAAEAAgAEAAAAUjk4AAIABwAEAAAAMDEwMAAAAACDfy8cctDT3wAAAwFJREFUOE9tk29o1XUUxj/f7/3dP7t3927M7o1Jf5QmbCyhIosRtxsFJUYvxL2x0DfSKxkivRD1Iii+KZFQKtbYq6HQGCUZgToo1El3UYgYhhN1bWt3jqa7+3f/fn9PL7bZhB44cDic8/Cch3NgDSTZwq1bgZW8SVKfpF5JcYBiPh+QZNfOPIakwJr8o/mRkZmr27bp2vbtWhwdnZK04/96nyhIapb0w8ipU/o2EtEZqJyBynfxuO52d0vSgKSnniBZlSRpw/ydO3M/ZzLqg2o/uAHP04Dn6RtwfVC9snWrFsfGpiU9vTpr/xkaMitCuod37Yr/dflyORoKecYYq1oN1WpYY2w0FPLuXrhQ/m3PniTwBUApn7c2mU47SR+OnDz53mQuV4vX1YXlHMZaTCCwHNYi50hEIuGxwcHavZ6eTkkf1K1fXzOSYrM3btz7qaMjVSsWfYF1gFYNWoEBVpzzI01N9p1cbrR+06YWD+gdO3s2tVQsVsIQire0ENu4ES+RAP1HU52bY+H2bZbGx+38w4eV8f7+DW3Z7JcW+PX53bsXo5FIqAJ6+fRp3rx0iURbG8lMhmQ6TcPmzWQGB2k9dIgSqL6xMfTszp0F4Lo1xnxujLlvw2EMaGligsnz56k+esTVffsY2r+f2uIiUxcvUp2dxYAfiEQw1v5pjPnaSgo6X0HnL8sNRKNc7+oi3trKlgMHeP3oUYKJBDcPHsSLxRAY+T7y/RCANcZUY9avxfzK432DjY1c6erihb17eaazk2tHjhBOpcAY1vgrACtpx2iqpT384y9q/6rHeEGP8swMb5w4wf3eXv4+d46Ow4cpT0+DtVjAeh7GmGUC0Csf/xHk7cJL5Ztb3vfr/Ypr//QzV5qacsPHjrlcNuv8ctm9ePy4K+Xzrgh+6cEDfOcE4IExyaCgVIlEPUND5i2CXh2F4RyvZbMgUS0USKbThFMpXl1YCNQ1NxNety4EYCS9O76kT+arKj/XYCfr4XuBXb3vVcg5TGD554AgMGGM+f1fsxh/HcCMkIwAAAAASUVORK5CYII=
-- Hide: no
-- AlwaysLoaded: no
-- Version: 1.0.0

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
            return true, candidate
        end
    end

    printError(string.format("[MPT] required file '%s' not found", filename))
    return false
end

if not sourceToolkitFile("MPTModules/M79Utils.lua") then
    return
end
local loadedLocalization, localizationPath = sourceToolkitFile("MPTModules/MPTLocalization.lua")
if not loadedLocalization then return end
MPTLocalization.initialize(localizationPath:match("^(.*)MPTModules/") or "")

if not sourceToolkitFile("MPTModules/MPTDialog.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableMetadata.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableDetail.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableOrder.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableGroups.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTGroupEditor.lua") then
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
if not sourceToolkitFile("MPTModules/MPTFenceDefinition.lua") then return end
if not sourceToolkitFile("MPTModules/MPTPreviewLoad.lua") then return end
if not sourceToolkitFile("MPTModules/MPTFenceDrawing.lua") then return end
if not sourceToolkitFile("MPTModules/MPTFenceTopology.lua") then return end
if not sourceToolkitFile("MPTModules/MPTFencePanels.lua") then return end
if not sourceToolkitFile("MPTModules/MPTTerrain.lua") then return end
if not sourceToolkitFile("MPTModules/MPTFencePreview.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTRiceFieldPreview.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTUI.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFileOperations.lua") then return end
if not sourceToolkitFile("MPTModules/MPTDependencies.lua") then return end
if not sourceToolkitFile("MPTModules/MPTValidation.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTXmlTransaction.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceSegmentEditor.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceCatalog.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTFenceGateEditor.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTModArchive.lua") then return end
if not sourceToolkitFile("MPTModules/MPTPlaceableCreator.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTSavegameImporter.lua") then
    return
end
if not sourceToolkitFile("MPTModules/MPTPlaceableDeleter.lua") then
    return
end

-- GE runs menu scripts in a local namespace. Sourced modules cannot
-- resolve this class by name, so pass it to every method installer.
local ModPlaceableToolkit = {}
if not sourceToolkitFile("MPTModules/MPTPreviewIndex.lua") then return end
if not sourceToolkitFile("MPTModules/MPTConfiguration.lua") then return end
if not sourceToolkitFile("MPTModules/MPTSettings.lua") then return end
MPTPreviewIndex.install(ModPlaceableToolkit)
MPTConfiguration.install(ModPlaceableToolkit)
MPTSettings.install(ModPlaceableToolkit)
ModPlaceableToolkit.TEMP_ROOT_NAME = MPTPreviewManager.TEMP_ROOT_NAME
ModPlaceableToolkit.PREVIEW_PREFIX = MPTPreviewManager.PREVIEW_PREFIX

local function initializeToolkitState(self, isHeadless)
    self.window = nil
    self.isHeadless = isHeadless == true
    self.gamePath = gamePath
    self.settings = ModPlaceableToolkit.defaultMapSettings()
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
    toolkit:setUIStatusSilent(MPTLocalization.text("previews", "count", summary.loaded,
        "fences", husbandry.loaded, "failed", summary.failed + husbandry.failed))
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
        self:setUIStatusSilent(MPTLocalization.text("reuse"))
    else
        backgroundStarted, backgroundError = self:startPlaceablePreviewLoad({
            skipInitialIndexRefresh = true,
            title = MPTLocalization.text("loadObjects"),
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

local function printPreviewWarnings(warnings, filename, statusCode)
    local selected
    for _, warning in ipairs(warnings or {}) do
        printWarning(string.format("[MPT] %s (%s)", tostring(warning), tostring(filename)))
        if statusCode and type(warning) == "table" and warning.code == statusCode then selected = warning end
    end
    return selected
end

local function fenceCreationFailure(warnings)
    -- A failed create returns a single cause in the warnings array.
    return warnings and warnings[1] or MPTLocalization.message("createFencePreview")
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

function ModPlaceableToolkit:generateUI(treeState)
    self.ui = MPTUI.new(self)
    if treeState then
        self.ui.sourceFilter = treeState.sourceFilter
        self.ui.groupFolds = treeState.groupFolds
    end
    self.ui:buildWindow()
    if treeState then self.ui:restoreTreeState(treeState) end
end

function ModPlaceableToolkit:close()
    self.window:close()
end

local function finishToolkitClose(self)
    if self.selectionSyncDrawListener ~= nil then
        removeDrawListener(self.selectionSyncDrawListener)
        self.selectionSyncDrawListener = nil
    end

    MPTDebugRenderer.disable(self)
    MPTFencePreview.removeDrawListener(self)
    MPTRiceFieldPreview.removeDrawListener(self)

    if g_currentPlaceableToolkitDialog == self then g_currentPlaceableToolkitDialog = nil end
end

function ModPlaceableToolkit:onClose()
    if self.closed then return end
    if self.ui and self.ui.detailWindow then self.ui.detailWindow:close() end
    if not self.detailClosing and (next(self.detailDrafts or {}) or self.detailPending) then
        self:saveWindowGeometry()
        self.detailClosing = true
        local treeState = self.ui and self.ui:captureTreeState()
        self.ui = nil
        MPTPlaceableDetail.guard(self, MPTLocalization.text("beforeClosing"), nil, function() self:onClose() end, function()
            self.detailClosing = nil
            self:generateUI(treeState)
            self.lastScenegraphSelectionCount = nil
            self:updateSelectionFromScenegraph()
        end)
        return
    end
    self.closed = true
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
    -- A standalone XML is session-only. Its preview IDs may also exist in the
    -- original map, so leaving them in the scene could transfer edits on reopen.
    if self.sessionMapXml then
        self.ui = nil
        self:clearTemporaryPreviewNodes(true, function(cleared, reason)
            if cleared then
                finishToolkitClose(self)
            else
                self.closed, self.detailClosing = false, nil
                self:generateUI()
                self:setUIError(reason)
            end
        end)
        return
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
            local prompt = MPTLocalization.text("confirmSaveXml",
                "objects", #previewChanges.transforms,
                "metadata", #previewChanges.metadata,
                "points", previewChanges.fencePointChangeCount)
            MPTDialog.showYesNo(MPTLocalization.text("saveBeforeClose"), prompt, function(saveChanges)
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
    finishToolkitClose(self)
end

function ModPlaceableToolkit:setModExtractFolder(folder)
    MPTFenceCatalog.invalidate(self)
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
    local expectedModFolder = self.settings.modExtractFolder .. exampleModName
    local message = MPTLocalization.text("folderExample", "path", expectedModFolder)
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

function ModPlaceableToolkit:loadPlaceablesCache(options)
    options = options or {}
    self.resourceCatalog = nil
    local result, ok = options.prepared, true
    if not result then
        result, ok = MPTPlaceablesCache.load(self.settings.placeablesConfigFilename, {
            modExtractFolder = self.settings.modExtractFolder, readGroups = true
        })
    end
    if not ok then
        self.validationIssues = result.validationIssues
        return false
    end
    self.placeableGroups, self.groupWarning = result.groups, result.groupWarning
    self.placeableNodes = result.placeableNodes
    self.placeableLayoutXml = result.placeableLayoutXml

    self.placeablesCache = result.placeablesCache
    self.placeablesByUniqueId = result.placeablesByUniqueId
    self.placeablesByRuntimeKey = result.placeablesByRuntimeKey
    self.modNames = result.modNames
    self.validationIssues = result.validationIssues
    self.modTitles = self.modTitles or {}
    local titles = self.modTitles
    local attempted = {}
    for _, entry in ipairs(self.placeablesCache) do
        local name = entry.effectiveModName
        if entry.sourceType == "mod" and not string.isNilOrWhitespace(name)
            and string.isNilOrWhitespace(entry.displayName) and string.isNilOrWhitespace(entry.nameL10nKey) then
            if not titles[name] and not attempted[name] then
                attempted[name] = true
                local root = MPTPathResolver.resolveModRoot(name, self.settings)
                local desc = M79Utils.joinPath(root, "modDesc.xml")
                if root ~= "" and fileExists(desc) then
                    titles[name] = MPTPathResolver.resolveModDescTitleFromSource(desc)
                end
            end
            entry.fallbackDisplayName = titles[name]
        end
    end
    local scene
    if not options.suppressPreviewIndexRefresh then
        scene = self:refreshPreviewNodeIndex({syncOptionalMetadata = options.syncScenegraphMetadata == true})
    end

    if self.ui ~= nil and not options.suppressUIRefresh then
        self.ui:refreshWidgets()
    end

    return ok, scene
end

function ModPlaceableToolkit:setUIStatus(message)
    self:setUIStatusSilent(message)
    print("[MPT] " .. tostring(message))
end

function ModPlaceableToolkit:setUIStatusSilent(message)
    message = tostring(message)
    if self.detailMapChanged then message = MPTLocalization.text("saveMapHint", "status", message) end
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
                text = MPTLocalization.text("catalogLoaded"),
                result = collector()
            }
        end,
        onComplete = function(items)
            self.catalogLoadTask = nil
            onComplete(items or {})
        end,
        onError = function(message)
            self.catalogLoadTask = nil
            self:setUIError(MPTLocalization.text("taskFailed", "title", title, "reason", message))
        end
    })
    if task == nil then
        self:setUIError(MPTLocalization.text("taskFailed", "title", title, "reason", taskError))
        return false
    end
    self.catalogLoadTask = task
    return true
end

function ModPlaceableToolkit:addFenceFromCatalogFromUI()
    local current = MPTDialog.captureContext(self)
    return self:loadCatalogWithProgress(
        MPTLocalization.text("loadingFences"),
        MPTLocalization.text("scanFences"),
        function() return MPTFenceCatalog.collect(self) end,
        function(fences)
            if #fences == 0 then
                self:setUIError(MPTLocalization.text("noFences"))
                return
            end
            MPTDialog.showChoice(
                MPTLocalization.text("insertFence"),
                MPTLocalization.text("chooseFence"),
                fences,
                function(fence)
                    if fence == nil then
                        self:setUIStatus(MPTLocalization.text("insertFenceCancelled"))
                        return
                    end
                    if not current() then return self:setUIError(MPTLocalization.text("stale")) end
                    local inserted, result = MPTPlaceableCreator.addFenceFromCatalog(self, fence)
                    if not inserted then
                        self:setUIError(MPTLocalization.text("insertFenceFailed", "reason", result))
                        return
                    end
                    local endPoint = result.entry ~= nil and MPTFencePreview.findControlPointBySegmentSides(
                        result.entry.fenceControlPoints,
                        1,
                        nil
                    ) or nil
                    selectFenceControlPoint(self, result.entry, endPoint)
                    local dependencySummary = result.dependencySummary or {}
                    self:setUIStatus(MPTLocalization.text("fenceInserted",
                        "name", tostring(fence.fenceName),
                        "source", tostring(fence.origin),
                        "length", string.format("%.3f", result.initialFenceLength),
                        "backup", tostring(result.backupFilename),
                        "count", dependencySummary.added or 0))
                    if result.dependencyError ~= nil then
                        self:setUIError(MPTLocalization.text("dependencyPartial", "reason", result.dependencyError))
                    end
                    print(string.format(
                        "[MPT] inserted fence '%s' from %s as '%s'; backup: %s",
                        tostring(fence.fenceName),
                        tostring(fence.origin),
                        tostring(result.uniqueId),
                        tostring(result.backupFilename)
                    ))
                end,
                MPTLocalization.text("insert"),
                MPTLocalization.text("cancel")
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
    if entry and MPTPlaceableDetail.guard(self, MPTLocalization.text("beforeConversion"), entry, function()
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

local function fenceEntryLabel(entry)
    local name = M79Utils.getPlaceableDisplayName(entry):gsub("%s+", " ")
    return string.format("[%03d] %s", entry.index, name)
end

local function anchorCorrection(current, expected)
    local x, y, z = M79Utils.parseVec3(current)
    local tx, ty, tz = M79Utils.parseVec3(expected)
    if not (x and y and z and tx and ty and tz) then return MPTLocalization.text("unknown") end
    local dx, dz = (tx - x) * 100, (tz - z) * 100
    local function signed(cm)
        if math.abs(cm) < 0.05 then return "0.0" end
        return string.format("%+.1f", cm)
    end
    local text = string.format("%.1f cm (X %s / Z %s)", math.sqrt(dx * dx + dz * dz),
        signed(dx), signed(dz))
    if MPTLocalization.languageCode == "de" then text = text:gsub("%.", ",") end
    return text
end

function ModPlaceableToolkit:runReadOnlyValidation()
    local cacheLoaded, scene = self:loadPlaceablesCache()
    local result = MPTValidation.scan(self, scene, cacheLoaded)
    local husbandryFenceAnchorRepairs, husbandryFenceAnchorIssues = {}, {}
    if cacheLoaded then
        husbandryFenceAnchorRepairs, husbandryFenceAnchorIssues = self:scanHusbandryFenceAnchors()
    end
    local safeRepairs = {}
    result.husbandryFenceAnchorRepairs = safeRepairs
    for _, issue in ipairs(husbandryFenceAnchorIssues) do
        table.insert(result.issues, issue)
        result.errors = result.errors + 1
    end
    local function reportAnchorMismatch(entry, side, current, expected)
        table.insert(result.issues, {
            severity = "warning",
            code = "HUSBANDRY_FENCE_" .. string.upper(side) .. "_MISMATCH",
            message = MPTLocalization.message("anchorMismatch",
                "stall", fenceEntryLabel(entry),
                "side", side == "start" and MPTLocalization.text("startPoint") or MPTLocalization.text("endPoint"),
                "delta", anchorCorrection(current, expected),
                "xml", tostring(current),
                "building", tostring(expected)),
            uniqueId = entry.uniqueId,
            runtimeKey = entry.runtimeKey,
            entry = entry
        })
        result.warnings = result.warnings + 1
    end
    for _, repair in ipairs(husbandryFenceAnchorRepairs) do
        if repair.manual then
            table.insert(result.issues, {severity="warning", code="HUSBANDRY_FENCE_MANUAL",
                entry=repair.entry, runtimeKey=repair.entry.runtimeKey, uniqueId=repair.entry.uniqueId,
                message=MPTLocalization.message("anchorManual", "name", fenceEntryLabel(repair.entry))})
            result.warnings = result.warnings + 1
        else
            table.insert(safeRepairs, repair)
        end
        if repair.startMismatch then reportAnchorMismatch(repair.entry, "start", repair.currentStart, repair.expectedStart) end
        if repair.endMismatch then reportAnchorMismatch(repair.entry, "end", repair.currentEnd, repair.expectedEnd) end
    end
    local panelGroups, panelCount = {}, 0
    if cacheLoaded then panelGroups, panelCount = self:scanFencePanels(result) end
    self.validationResult = result
    for _, issue in ipairs(result.issues) do
        local message = string.format("[%s] %s%s", issue.code, tostring(issue.message), issue.runtimeKey ~= nil and (" | " .. issue.runtimeKey) or "")
        if issue.severity == "error" then printError("[MPT] " .. message) else printWarning("[MPT] " .. message) end
    end
    local summary = MPTLocalization.text("validationResult", "errors", result.errors, "warnings", result.warnings)
    self:setUIStatus(summary)
    if not cacheLoaded then
        return result
    elseif self:getMissingUniqueIdCount() > 0 then
        self:promptAddMissingUniqueIds(summary .. "\n\n")
    elseif result.modelIdRepair then
        self:promptRepairModelId(result.modelIdRepair)
    elseif result.hasAmbiguousNodes then
        -- Never offer to delete an apparent XML orphan while its possible
        -- Scenegraph roots still lack an unambiguous callback.
        return result
    elseif result.preplacedSynchronization ~= nil and not result.preplacedSynchronization.isSynchronized then
        self:promptRepairPreplacedSynchronization(result.preplacedSynchronization)
    elseif #safeRepairs > 0 then
        self:promptRepairHusbandryFenceAnchors(safeRepairs)
    elseif panelCount > 0 then
        self:promptRepairFencePanels(panelGroups, panelCount)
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

function ModPlaceableToolkit:hasPendingGroupChanges()
    return self.previewLoadTask or self.rebuildingPreviews or self.detailPending or next(self.detailDrafts or {})
        or needsPreviewSave(self:collectUnsavedPreviewChanges())
end

function ModPlaceableToolkit:editGroups()
    if self:hasPendingGroupChanges() then
        self:setUIError(MPTLocalization.text("groupPending"))
        return
    end
    MPTGroupEditor.open(self)
end

function ModPlaceableToolkit:validateDataFromUI()
    local changes = self:collectUnsavedPreviewChanges()
    if not needsPreviewSave(changes) then
        return self:runReadOnlyValidation()
    end
    MPTDialog.showYesNo(
        MPTLocalization.text("saveBeforeValidation"),
        MPTLocalization.text("validationPrompt",
            "objects", #changes.transforms,
            "metadata", #changes.metadata,
            "points", changes.fencePointChangeCount),
        function(saveChanges)
            if not saveChanges then
                self:setUIStatus(MPTLocalization.text("validationSkipped"))
                return
            end
            local saved, saveResult = self:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
            if not saved then
                self:setUIError(MPTLocalization.text("validationCancelled", "reason", saveResult))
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
        return false, MPTLocalization.message("preplacedGone")
    end
    if getUserAttribute(node, "onCreate") ~= "Placeable.onCreate" then
        return false, MPTLocalization.message("preplacedType")
    end
    local uniqueId = getUserAttribute(node, "uniqueId")
    if string.isNilOrWhitespace(uniqueId) or uniqueId ~= sceneEntry.uniqueId then
        return false, MPTLocalization.message("preplacedIdChanged")
    end
    local values = MPTPlaceableMetadata.readPreplacedUserAttributes(node, {isPreplaced = true})
    if values == nil then return false, MPTLocalization.message("preplacedAttributes") end
    return MPTXmlTransaction.appendPreplacedEntries(
        self,
        self.settings.placeablesConfigFilename,
        {{uniqueId = uniqueId, values = values}}
    )
end

function ModPlaceableToolkit:deleteOrphanPreplacedSceneNode(sceneEntry)
    local entry = {isPreplaced = true, sceneNode = sceneEntry and sceneEntry.node, uniqueId = sceneEntry and sceneEntry.uniqueId}
    local valid, reason = MPTPlaceableDeleter.checkSceneNode(entry)
    if not valid then return false, reason end
    self.syncingSelectionFromToolkit = true
    clearSelection()
    self.syncingSelectionFromToolkit = false
    local deleted, err = MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
    if not deleted then return false, err end
    MPTDebugRenderer.invalidate(self)
    return true, {removed = 1}
end

function ModPlaceableToolkit:deleteOrphanPreplacedXmlEntry(entry)
    if entry == nil or string.isNilOrWhitespace(entry.uniqueId) then
        return false, MPTLocalization.message("preplacedIdMissing")
    end
    if (self.detailDrafts or {})[entry.uniqueId] then return false, MPTLocalization.message("pendingDraft") end
    local plan, planError = MPTPlaceableDeleter.analyze(
        self.settings.placeablesConfigFilename,
        entry.uniqueId
    )
    if plan == nil then return false, planError end
    if not plan.targetEntry.isPreplaced then
        return false, MPTLocalization.message("preplacedFlagChanged")
    end
    return MPTPlaceableDeleter.execute(self, plan)
end

function ModPlaceableToolkit:promptRepairModelId(repair)
    MPTDialog.showYesNo(MPTLocalization.text("modelIdTitle"),
        MPTLocalization.text("modelIdPrompt", "id", repair.id, "nodes", repair.labels), function(yes)
            if not yes then return end
            if not MPTValidation.repairModelId(self, repair) then
                self:setUIError(MPTLocalization.text("modelIdChanged"))
                return
            end
            self.detailMapChanged = true
            self.validationResult = nil
            if not self:loadPlaceablesCache() then
                self:setUIError(MPTLocalization.text("mapReloadFailed"))
                return
            end
            self:setUIStatus(MPTLocalization.text("modelIdDone"))
        end)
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

    local path = self.settings.placeablesConfigFilename
    local repairIndex = 0
    local function reportFailure(message)
        self:setUIError(MPTLocalization.text("repairSyncFailed", "reason", message))
        MPTDialog.showMessage(MPTLocalization.text("repairFailed"), tostring(message))
    end
    local function finishRepairs()
        local loaded = self:loadPlaceablesCache()
        if not loaded then return reportFailure(MPTLocalization.text("mapReloadFailed")) end
        local remaining = MPTValidation.scanPreplacedSynchronization(self)
        if remaining.isSynchronized then
            self:setUIStatus(MPTLocalization.text("preplacedSynced"))
        else
            self:setUIStatus(MPTValidation.formatPreplacedSynchronizationSummary(remaining))
        end
    end
    local function stillOrphan(repair)
        if self.settings.placeablesConfigFilename == path then
            local current, loaded = MPTPlaceablesCache.load(path)
            if loaded then
                local sync = MPTValidation.scanPreplacedSynchronization(current)
                local previous = repair.entry or repair.sceneEntry
                for _, item in ipairs(sync[repair.kind]) do
                    if item.uniqueId == previous.uniqueId and item.node == previous.node
                        and item.filename == previous.filename and item.xmlFilename == previous.xmlFilename then return true end
                end
            end
        end
        reportFailure(MPTLocalization.text("stale"))
        return false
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
                MPTLocalization.text("repairMissing"),
                MPTLocalization.text("repairPrompt", "name", tostring(sceneEntry.name or sceneEntry.node), "id", tostring(sceneEntry.uniqueId)),
                function(addXmlEntry)
                    if addXmlEntry ~= nil and not stillOrphan(repair) then return end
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
            MPTLocalization.text("deleteOrphan"),
            MPTLocalization.text("orphanPrompt", "id", tostring(entry.uniqueId)),
            function(deleteXmlEntry)
                if deleteXmlEntry then
                    if not stillOrphan(repair) then return end
                    local ok, result = self:deleteOrphanPreplacedXmlEntry(entry)
                    if ok and result.dependencyError then
                        reportFailure(MPTLocalization.text("dependencyPartial", "reason", result.dependencyError))
                        finishRepairs()
                        return
                    elseif ok then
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
    return false, MPTLocalization.message("repairHint", "summary", MPTValidation.formatPreplacedSynchronizationSummary(result)), result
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
    local path = options.switchPath
    local prepared, external = options.prepared, false
    if not prepared then
        prepared, external = MPTConfiguration.prepare(self, path or self.settings.placeablesConfigFilename, not path)
    end
    if not prepared then return false end
    if path and external and options.confirmedExternal ~= path then
        local current = MPTDialog.captureContext(self)
        MPTDialog.showYesNo(MPTLocalization.text("openExternalXml"),
            MPTLocalization.text("externalXmlPrompt", "path", path), function(yes)
                if not yes then return end
                if not current() then self:setUIError(MPTLocalization.text("stale")) return end
                -- Re-read the file and its owning mod after the asynchronous dialog.
                self:reloadFromUI({switchPath=path, confirmedExternal=path})
            end)
        return false
    end
    if options.expectedXml and prepared.placeableLayoutXml ~= options.expectedXml then
        self:setUIError(MPTLocalization.text("groupStale"))
        return false
    end
    if not options.skipUnsavedCheck then
        local function retry(skip)
            return self:reloadFromUI({switchPath = path, confirmedExternal = options.confirmedExternal,
                skipUnsavedCheck = skip, orderKeys = options.orderKeys,
                expectedXml = options.expectedXml})
        end
        local question = path and MPTLocalization.text("beforeChangingXml") or MPTLocalization.text("beforeReload")
        if MPTPlaceableDetail.guard(self, question, nil, function() retry(false) end) then return false end
        local changes = self:collectUnsavedPreviewChanges()
        if needsPreviewSave(changes) then
            MPTConfiguration.confirmReload(self, changes, function() retry(true) end)
            return not path
        end
    end
    if path then return MPTConfiguration.switch(self, path, prepared, external) end

    local selectedUniqueId = self.selectedPlaceableUniqueId
    local selectedRuntimeKey = self.selectedPlaceableRuntimeKey
    if options.prepared then selectedUniqueId, selectedRuntimeKey = nil, nil end
    if options.orderKeys then
        selectedRuntimeKey = options.orderKeys[selectedRuntimeKey]
        selectedUniqueId = nil
    end
    self.rebuildingPreviews = true
    resetPreviewSelection(self)
    removePreviewDrawListeners(self)

    local cleared, removedCount = MPTPreviewManager.clearTemporaryRoot()
    if not cleared then
        finishPreviewRebuild(self)
        self:setUIError(MPTLocalization.text("reloadUnmarked", "name", ModPlaceableToolkit.TEMP_ROOT_NAME))
        return false
    end

    MPTFenceCatalog.invalidate(self)
    self.previewNodesByUniqueId = {}
    self.previewNodesByRuntimeKey = {}
    local cacheCallOk, cacheOk = pcall(self.loadPlaceablesCache, self, {
        prepared = prepared,
        suppressUIRefresh = true,
        suppressPreviewIndexRefresh = true,
        syncScenegraphMetadata = true
    })
    if not cacheCallOk or not cacheOk or (options.expectedXml and self.placeableLayoutXml ~= options.expectedXml) then
        if not cacheCallOk then
            printError("[MPT] Reload cache failed: " .. tostring(cacheOk))
        else
            self:printUIIssues()
        end
        self:refreshPreviewNodeIndex()
        if self.ui ~= nil then self.ui:refreshWidgets(nil, true) end
        finishPreviewRebuild(self)
        self:setUIStatusSilent(MPTLocalization.text("reloadFailed"))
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
        self:setUIStatusSilent(MPTLocalization.text("rebuildFailed"))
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
    if failed == 0 then self.orderReloadRequired = nil end
    print(string.format("[MPT] Reload removed %d previews", removedCount))
    self:setUIStatus(MPTLocalization.text("reloadResult",
        "loaded", loaded,
        "existing", existing,
        "failed", failed))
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
    local filepath = openFileDialog(startPath, MPTLocalization.text("xmlFilter"))
    if string.isNilOrWhitespace(filepath) then return false end
    return self:setPlaceableConfigFile(filepath)
end

local function reportImportFailure(toolkit, reason)
    toolkit:setUIError(MPTLocalization.text("importError", "reason", reason))
    MPTDialog.showMessage(MPTLocalization.text("importFailed"), tostring(reason))
end

function ModPlaceableToolkit:importSavegamePlaceablesFromUI()
    local targetFilename = MPTPlaceableCreator.getDisplayedPath(self, "placeablesConfigFilenameText", "placeablesConfigFilename")
    if string.isNilOrWhitespace(targetFilename) or not fileExists(targetFilename) then
        reportImportFailure(self, MPTLocalization.text("selectMapXml"))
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
    local sourceFilename = openFileDialog(startPath, MPTLocalization.text("savegameFilter"))
    if string.isNilOrWhitespace(sourceFilename) then return false end
    self.settings.lastSavegamePlaceablesConfig = MPTPlaceableCreator.getDialogDirectory(sourceFilename)
    self:saveSettings()

    if not self:loadPlaceablesCache() then
        reportImportFailure(self, MPTLocalization.text("mapReloadFailed"))
        return false
    end

    local plan, planError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
    if plan == nil then
        reportImportFailure(self, planError)
        return false
    end
    local synchronized, synchronizationError = self:validatePreplacedSynchronizationForImport()
    if not synchronized then
        reportImportFailure(self, synchronizationError)
        return false
    end
    if plan.missingCount == 0 then
        self:setUIStatus(MPTLocalization.text("alreadyImported", "count", plan.sourceCount))
        return true
    end

    local overlapWarning = plan.existingCount == 0
        and MPTLocalization.text("importWarning")
        or ""
    MPTDialog.showYesNo(MPTLocalization.text("importTitle"), MPTLocalization.text("importPrompt",
        "count", plan.missingCount,
        "current", plan.targetCount,
        "mapOnly", plan.mapOnlyCount,
        "savegame", plan.sourceCount,
        "missing", plan.missingCount,
        "warning", overlapWarning), function(yes)
        if not yes then return end
        if self.settings.placeablesConfigFilename ~= targetFilename then
            return reportImportFailure(self, MPTLocalization.text("stale"))
        end
        local stillSynchronized, currentSynchronizationError = self:validatePreplacedSynchronizationForImport()
        if not stillSynchronized then
            reportImportFailure(self, currentSynchronizationError)
            return
        end
        local ok, result = MPTSavegameImporter.execute(self, plan)
        if not ok then
            reportImportFailure(self, result)
            return
        end
        self:reloadFromUI()
        local dependencyStatus = result.dependencySummary ~= nil
            and MPTLocalization.text("dependenciesChanged", "added", result.dependencySummary.added, "removed", result.dependencySummary.removed or 0)
            or MPTLocalization.text("dependenciesFailed")
        self:setUIStatusSilent(MPTLocalization.text("importResult",
            "count", result.imported,
            "existing", result.existing,
            "dependencies", dependencyStatus))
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
        local status = MPTLocalization.text("selectedObject", "id", tostring(runtimeKey))
        if entry ~= nil and entry.isFence then
            status = MPTLocalization.text("selectedFence", "id", tostring(runtimeKey))
        elseif entry ~= nil and entry.isRiceField then
            status = MPTLocalization.text("selectedRice", "id", tostring(runtimeKey))
        end
        self:setUIStatus(status)
        return true
    end
    self:setUIStatus(MPTLocalization.text("unavailable", "id", tostring(runtimeKey)))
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
        self:setUIStatus(MPTLocalization.text("none"))
        return false
    end
    if entry.isPreplaced and (entry.sceneNode == nil or not entityExists(entry.sceneNode)) then
        self:setUIError(MPTLocalization.text("deleteUnavailable"))
        return false
    end

    local validTarget, targetError = MPTPlaceableDeleter.checkSceneNode(entry)
    if not validTarget then
        self:setUIError(targetError)
        return false
    end
    if MPTPlaceableDetail.guard(self, MPTLocalization.text("beforeDeletion"), entry, function()
        self:deleteSelectedPlaceableFromUI(options)
    end) then return end
    local plan, planError = MPTPlaceableDeleter.analyze(
        self.settings.placeablesConfigFilename,
        entry.uniqueId
    )
    if plan == nil then
        self:setUIError(MPTLocalization.text("deleteError", "reason", planError))
        MPTDialog.showMessage(MPTLocalization.text("deleteFailed"), tostring(planError))
        return false
    end

    local name = M79Utils.getPlaceableDisplayName(entry)
    local selectionTarget = getDeletionNeighbor(self, entry)
    local preplacedWarning = entry.isPreplaced
        and MPTLocalization.text("deletePermanent")
        or MPTLocalization.text("deleteTemporary")
    local function deletePlaceable()
        if self.settings.placeablesConfigFilename ~= plan.filename or (self.detailDrafts or {})[entry.uniqueId]
            or self.placeablesByRuntimeKey[entry.runtimeKey] ~= entry then
            self:setUIError(MPTLocalization.text("deleteStale"))
            return
        end
        local valid, reason = MPTPlaceableDeleter.checkSceneNode(entry)
        if not valid or plan.targetEntry.isPreplaced ~= (entry.isPreplaced == true) then
            self:setUIError(reason or MPTLocalization.message("preplacedFlagChanged"))
            return
        end
        resetPreviewSelection(self)
        local deleted, result = MPTPlaceableDeleter.execute(self, plan, true, entry)
        if not deleted then
            self:setUIError(MPTLocalization.text("deleteError", "reason", result))
            MPTDialog.showMessage(MPTLocalization.text("deleteFailed"), tostring(result))
            return
        end

        local previewsDeleted, previewDeleteResult = MPTPreviewManager.deletePreviewNodesByRuntimeKey(entry.runtimeKey)
        if not previewsDeleted then
            local restored, restoreError = MPTXmlTransaction.restoreBackup(
                result.backupFilename,
                plan.filename
            )
            refreshAfterPlaceableDeletion(self)
            local message = restored
                and (MPTLocalization.text("deletePreviewRestored", "reason", previewDeleteResult))
                or MPTLocalization.text("deletePreviewRollback", "error", tostring(previewDeleteResult), "rollback", tostring(restoreError))
            self:setUIError(message)
            MPTDialog.showMessage(MPTLocalization.text("deleteFailed"), message)
            return
        end

        local nodeDeleted, nodeError = MPTPlaceableDeleter.deletePreplacedSceneNode(entry)
        if not nodeDeleted then
            local restored, restoreError = MPTXmlTransaction.restoreBackup(
                result.backupFilename,
                plan.filename
            )
            refreshAfterPlaceableDeletion(self)
            local message = restored
                and (MPTLocalization.text("deleteNodeRestored", "reason", nodeError))
                or MPTLocalization.text("deleteNodeRollback", "error", tostring(nodeError), "rollback", tostring(restoreError))
            self:setUIError(message)
            MPTDialog.showMessage(MPTLocalization.text("deleteFailed"), message)
            return
        end

        MPTPlaceableDeleter.finishDependencies(self, plan, result)
        local refreshed = refreshAfterPlaceableDeletion(self, selectionTarget)
        if not refreshed then
            self:setUIError(MPTLocalization.text("deleteCache"))
            return
        end
        self:setUIStatusSilent(MPTLocalization.text("deleted", "name", tostring(name)))
        if result.dependencyError ~= nil then
            self:setUIError(MPTLocalization.text("dependencyPartial", "reason", result.dependencyError))
        end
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
        MPTDialog.showYesNo(MPTLocalization.text("deleteTitle"), MPTLocalization.text("deletePrompt",
            "name", tostring(name),
            "id", tostring(entry.uniqueId),
            "index", plan.targetEntry.index,
            "details", preplacedWarning), function(yes)
            if yes then deletePlaceable() end
        end)
    end
    return true
end

function ModPlaceableToolkit:retrySelectedPreviewFromUI()
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    if entry == nil then
        self:setUIStatus(MPTLocalization.text("none"))
        return false
    end
    local ok, result = self:recreateModPlaceableNodeFromConfig(entry)
    self:refreshPreviewNodeIndex()
    if self.ui ~= nil then
        self.ui:refreshEntry(entry, ok and (entry.isFence or entry.hasHusbandryFence))
    end
    if ok then
        self:setUIStatus(MPTLocalization.text("previewAvailable", "id", entry.uniqueId))
    else
        self:setUIError(MPTLocalization.text("previewRetryFailed", "reason", result))
    end
    return ok
end

function ModPlaceableToolkit:selectScenegraphNodeFromUI(node, refreshAttributePanels)
    if node == nil or node == 0 or not entityExists(node) then
        self:setUIError(MPTLocalization.text("nodeUnavailable"))
        return false
    end

    self.syncingSelectionFromToolkit = true
    local ok, selectionError = pcall(M79Utils.selectAndRefresh, node)
    self.syncingSelectionFromToolkit = false
    if not ok then
        self:setUIError(MPTLocalization.text("nodeSelectFailed", "reason", selectionError))
        return false
    end
    self.lastScenegraphSelectionCount = 1
    self.lastScenegraphSelectionNode = node
    if refreshAttributePanels then self:queueScenegraphNodeSelection(node) end
    return true
end

function ModPlaceableToolkit:queueScenegraphNodeSelection(node, frames)
    if node == nil or node == 0 or not entityExists(node) then
        self:setUIError(MPTLocalization.text("nodeUnavailable"))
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

    local runtimeKey, fencePointRuntimeKey, fencePointIndex, fenceGateSegmentIndex, fenceSeriesIndex = self:getToolkitSelectionTarget(node)
    if not string.isNilOrWhitespace(runtimeKey) then
        self.ui:selectFromScenegraph(runtimeKey, fencePointRuntimeKey, fencePointIndex, nil, fenceGateSegmentIndex, fenceSeriesIndex)
    else
        self:clearSelectionFromScenegraph()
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
        return false, MPTLocalization.message("selectionMissingId")
    end
    if node == nil or node == 0 or not entityExists(node) then
        return false, MPTLocalization.message("selectionMissingNode")
    end

    if getUserAttribute(node, "uniqueId") ~= entry.uniqueId or (entry.sceneNode and entry.sceneNode ~= node)
        or entry.ambiguousDetailNode or (entry.status and entry.status.duplicateUniqueId) then
        return false, MPTLocalization.message("preplacedMismatch")
    end
    local values = MPTPlaceableMetadata.readPreplacedUserAttributes(node, entry)
    if values == nil then
        return false, MPTLocalization.message("selectionMetadata")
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
        self:setUIStatus(MPTLocalization.text("selectionUnloaded"))
        return false
    end
    M79Utils.selectAndRefresh(node)
    local runtimeKey = self.selectedPlaceableRuntimeKey
    local _, err, _, savedMessage = self:updateSelectedModPlaceableInXml({suppressUIRefresh = true})
    if err == nil and self.ui ~= nil then
        local refreshedEntry = self.placeablesByRuntimeKey[runtimeKey]
        self.ui:refreshEntry(refreshedEntry, refreshedEntry ~= nil and (refreshedEntry.isFence or refreshedEntry.hasHusbandryFence))
    end
    if err == nil then
        if entityExists(node) then self:queueScenegraphNodeSelection(node) end
        self:setUIStatus(savedMessage or MPTLocalization.text("selectionSynced"))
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
        if closed == false then return false end
    end
    local saved, saveResult = self:saveUnsavedPreviewChanges(changes, {terrainEntries=self.placeablesCache})
    if not saved then
        self:setUIError(MPTLocalization.text("saveAllError", "reason", saveResult))
        return false
    end
    if not saveResult.backupFilename and saveResult.fencePoints == 0 then
        self:setUIStatus(MPTLocalization.text("noChanges"))
        return true
    end
    local message = MPTLocalization.text("saveResult",
        "objects", saveResult.transforms or 0,
        "metadata", saveResult.metadata or 0,
        "points", saveResult.fencePoints or 0,
        "merged", saveResult.mergedFencePlaceables or 0,
        "normalized", saveResult.normalizedTransforms or 0)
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
        self:setUIStatus(MPTLocalization.text("idsComplete"))
        return false
    end

    local targetCache = self.placeablesCache
    MPTDialog.showYesNo(MPTLocalization.text("addIdsTitle"), MPTLocalization.text("addIdsPrompt", "prefix", messagePrefix or "", "count", missingCount), function(yes)
        if not yes then return end
        if self.placeablesCache ~= targetCache then return self:setUIError(MPTLocalization.text("stale")) end
        local ok, result = self:addMissingUniqueIds()
        if ok then
            self:setUIStatusSilent(MPTLocalization.text("idsAdded", "count", result.added))
            print(string.format(
                "[MPT] added %d missing unique IDs; backup: %s",
                result.added,
                tostring(result.backupFilename)
            ))
        else
            self:setUIError(MPTLocalization.text("idsFailed", "reason", result))
            MPTDialog.showMessage(MPTLocalization.text("idsUnchanged"), tostring(result))
        end
    end)
    return true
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

function ModPlaceableToolkit:createNewUniqueId(node, sourceName)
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

    local rootName = sourceName or getName(node)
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
        modName = entry ~= nil and (entry.effectiveModName or entry.modName) or nil,
        sourceType = entry ~= nil and entry.sourceType or "mod",
        storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping
    }
end

local function resolveEntryDefinition(toolkit, entry, placeableXmlAbs, modRoot, definitionCache)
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
            message = resolveError
        })
        printError("[MPT] " .. tostring(resolveError))
        return nil, nil
    end

    local definition
    definition, resolveError = MPTPathResolver.resolvePlaceableDefinition(resolvedXml, context, nil, definitionCache)
    if definition == nil then
        table.insert(toolkit.validationIssues, {
            severity = "error",
            code = "UNRESOLVED_I3D",
            uniqueId = entry ~= nil and entry.uniqueId or nil,
            message = resolveError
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

function ModPlaceableToolkit:loadHusbandryFencePreviews(entries, definitionCache)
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
                local definitionEntry = MPTPathResolver.getSceneDefinitionEntry(entry)
                local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml(definitionEntry, context)
                local definition, fenceXml, fenceError
                if resolvedPlaceableXml ~= nil then
                    definition, fenceXml, fenceError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context, definitionCache)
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
                        printError(string.format("[MPT] [%s] Husbandry fence could not be created: %s", entry.runtimeKey, tostring(fenceCreationFailure(warnings))))
                    else
                        summary.loaded = summary.loaded + 1
                        self.previewNodesByRuntimeKey[auxiliaryRuntimeKey] = wrapper
                        printPreviewWarnings(warnings, fenceXml)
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
        return nil, nil, nil, nil, MPTLocalization.message("fenceUnloaded")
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
            local definitionEntry = MPTPathResolver.getSceneDefinitionEntry(entry)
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
            resolveError = MPTLocalization.message("fenceResources")
        end
    end

    if definition == nil then
        return nil, nil, nil, nil, resolveError
    end
    return wrapper, fenceXml, definition, options, nil
end

local function horizontalAnchorDistance(a, b)
    local x, _, z = M79Utils.parseVec3(a)
    local u, _, w = M79Utils.parseVec3(b)
    if not x or not u then return math.huge end
    return math.sqrt((x-u)^2 + (z-w)^2)
end

-- Only X/Z come from the anchor. Keep XML height when no terrain is available.
local function anchorTarget(current, expected)
    local x, _, z = expected:match("^(%S+)%s+(%S+)%s+(%S+)$")
    local y = current:match("^%s*%S+%s+(%S+)")
    return x .. " " .. y .. " " .. z
end

function ModPlaceableToolkit:scanHusbandryFenceAnchors()
    local repairs = {}
    local issues = {}
    local function addResolutionIssue(entry, message)
        table.insert(issues, {
            severity = "error",
            code = "HUSBANDRY_FENCE_ANCHOR_UNRESOLVED",
            message = message,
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
            and not status.invalidFenceSegments then
            local context = buildResolverContext(self, entry, nil)
            local definitionEntry = MPTPathResolver.getSceneDefinitionEntry(entry)
            local resolvedPlaceableXml, _, placeableResolveError = MPTPathResolver.resolvePlaceableXml(definitionEntry, context)
            if resolvedPlaceableXml ~= nil then
                local placeableDefinition, definitionError = MPTPathResolver.resolvePlaceableDefinition(resolvedPlaceableXml, context)
                local _, fenceXmlFilename, fenceResolveError = MPTPathResolver.resolveHusbandryFence(resolvedPlaceableXml, context)
                if placeableDefinition ~= nil and not string.isNilOrWhitespace(fenceXmlFilename) then
                    local expectedStart, expectedEnd, anchorError = MPTFencePreview.readHusbandryAnchors(
                        entry,
                        placeableDefinition,
                        fenceXmlFilename
                    )
                    if expectedStart ~= nil and expectedEnd ~= nil then
                        local firstSegment = entry.husbandryFenceSegments[1]
                        local lastSegmentIndex = #entry.husbandryFenceSegments
                        local lastSegment = entry.husbandryFenceSegments[lastSegmentIndex]
                        local startDistance = horizontalAnchorDistance(firstSegment.start, expectedStart)
                        local endDistance = horizontalAnchorDistance(lastSegment["end"], expectedEnd)
                        local startMismatch, endMismatch = startDistance >= 0.01, endDistance >= 0.01
                        if startMismatch or endMismatch then
                            local points = {}
                            if startMismatch then
                                table.insert(points, {
                                    afterSegmentIndex = 1,
                                    afterXmlPosition = firstSegment.start,
                                    xmlPosition = firstSegment.start,
                                    position = anchorTarget(firstSegment.start, expectedStart)
                                })
                            end
                            if endMismatch then
                                table.insert(points, {
                                    beforeSegmentIndex = lastSegmentIndex,
                                    beforeXmlPosition = lastSegment["end"],
                                    xmlPosition = lastSegment["end"],
                                    position = anchorTarget(lastSegment["end"], expectedEnd)
                                })
                            end
                            table.insert(repairs, {
                                entry = entry,
                                manual = startDistance > 0.5 or endDistance > 0.5
                                    or #MPTFencePanels.husbandryBreaks(entry.husbandryFenceSegments, placeableDefinition.husbandryFence) > 0,
                                startMismatch = startMismatch,
                                endMismatch = endMismatch,
                                currentStart = firstSegment.start,
                                currentEnd = lastSegment["end"],
                                expectedStart = expectedStart,
                                expectedEnd = expectedEnd,
                                group = {entry = entry, auxiliary = true, points = points, checkRepairLayout = true}
                            })
                        end
                    else
                        addResolutionIssue(entry, MPTLocalization.text("anchorResolve", "reason", anchorError))
                    end
                else
                    addResolutionIssue(entry, MPTLocalization.text("designResolve", "reason", definitionError or fenceResolveError))
                end
            else
                addResolutionIssue(entry, MPTLocalization.text("stallResolve", "reason", placeableResolveError))
            end
        end
    end
    return repairs, issues
end

function ModPlaceableToolkit:promptRepairHusbandryFenceAnchors(repairs)
    repairs = repairs or {}
    if #repairs == 0 then return false end
    local pointCount = 0
    local fenceGroups, labels = {}, {}
    local path, cache = self.settings.placeablesConfigFilename, self.placeablesCache
    -- Leave room for the buttons at large text scales. Every endpoint is logged above.
    local remainingLines = 12
    for _, repair in ipairs(repairs) do
        local label = fenceEntryLabel(repair.entry)
        local _, breaks = MPTDialog.wrapText(label):gsub("\n", "")
        remainingLines = remainingLines - breaks - 1
        if remainingLines >= 0 then table.insert(labels, label) end
        pointCount = pointCount + #(repair.group.points or {})
        table.insert(fenceGroups, repair.group)
    end

    if #labels < #repairs then
        table.insert(labels, MPTLocalization.text("moreStallsInLog", "count", #repairs - #labels))
    end
    MPTDialog.showYesNo(
        MPTLocalization.text("repairAnchorsTitle"),
        MPTLocalization.text("repairAnchorsPrompt", "points", pointCount, "objects", #repairs,
            "stalls", table.concat(labels, "\n")),
        function(yes)
            if not yes then return end
            if path ~= self.settings.placeablesConfigFilename or cache ~= self.placeablesCache then
                self:setUIError(MPTLocalization.text("stale"))
                return
            end
            local changes = self:collectUnsavedPreviewChanges()
            if hasPreviewChanges(changes) then
                self:setUIError(MPTLocalization.text("repairAnchorsCancelled"))
                return
            end

            MPTFencePreview.alignSaveGroups(fenceGroups)
            local saved, result = MPTXmlTransaction.saveChanges(
                self,
                self.settings.placeablesConfigFilename,
                {},
                fenceGroups,
                {normalizeTransforms = false}
            )
            if not saved then
                self:setUIError(MPTLocalization.text("repairAnchorsFailed", "reason", result))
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
                if entry and entry.sceneNode and entityExists(entry.sceneNode) then
                    table.insert(entriesToReload, entry)
                end
            end
            self:loadHusbandryFencePreviews(entriesToReload)
            MPTDebugRenderer.invalidate(self)
            if self.ui ~= nil then
                self.ui:refreshWidgets(true, true)
                if not string.isNilOrWhitespace(selectedUniqueId) then
                    self.ui:selectPlaceableByUniqueId(selectedUniqueId)
                end
            end
            self:setUIStatus(MPTLocalization.text("anchorsRepaired", "count", pointCount, "backup", tostring(result.backupFilename)))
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
                    printPreviewWarnings(rebuildResult, fenceXml)
                end
            end
        end
    end
end

function ModPlaceableToolkit:scanFencePanels(result)
    local groups, count = {}, 0
    local terrain = getChild(getRootNode(), "terrain")
    local function scan(entry, segments, auxiliary)
        if not segments or #segments == 0 then return end
        if (auxiliary and entry.husbandryFenceSegmentChainValid == false)
            or (not auxiliary and entry.fenceSegmentChainValid == false) then return end
        local context = buildResolverContext(self, entry, nil)
        local source = auxiliary and MPTPathResolver.getSceneDefinitionEntry(entry) or entry
        local xml, _, reason = MPTPathResolver.resolvePlaceableXml(source, context)
        local definition
        if xml and auxiliary then
            local fence
            definition, xml, reason, fence = MPTPathResolver.resolveHusbandryFence(xml, context)
            for _, gap in ipairs(MPTFencePanels.husbandryBreaks(segments, fence)) do
                table.insert(result.issues, {severity="warning", code="HUSBANDRY_FENCE_BREAK",
                    entry=entry, runtimeKey=entry.runtimeKey, uniqueId=entry.uniqueId,
                    message=MPTLocalization.message("stallBreak", "name", fenceEntryLabel(entry),
                        "first", gap.index, "second", gap.index+1, "mm", math.floor(gap.distance*1000+0.5))})
                result.warnings = result.warnings + 1
            end
            if MPTFencePanels.hasOpenStubs(segments, fence) then
                table.insert(result.issues, {severity="warning", code="HUSBANDRY_FENCE_OPEN_STUBS",
                    entry=entry, runtimeKey=entry.runtimeKey, uniqueId=entry.uniqueId,
                    message=MPTLocalization.message("openStubs", "name", fenceEntryLabel(entry))})
                result.warnings = result.warnings + 1
            end
            entry.husbandryFenceResolvedXmlFilename = xml
        elseif xml then
            definition, reason = MPTPathResolver.resolvePlaceableDefinition(xml, context)
            entry.resolvedXmlFilename = xml
        end
        local data
        if definition then data, reason = MPTFenceDefinition.readFenceData(xml, definition.i3dMappings) end
        if not data then
            table.insert(result.issues, {severity="warning", code="FENCE_PANEL_UNRESOLVED", entry=entry,
                runtimeKey=entry.runtimeKey, message=MPTLocalization.message("panelUnresolved",
                    "name", fenceEntryLabel(entry), "reason", reason or MPTLocalization.text("unknown"))})
            result.warnings = result.warnings + 1
            return
        end
        MPTTerrain.scan(terrain, entry, segments, data, result, fenceEntryLabel(entry))
        count = count + MPTFencePanels.scan(entry, auxiliary, segments, data, result, groups, terrain)
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        scan(entry, entry.fenceSegments, false)
        scan(entry, entry.husbandryFenceSegments, true)
    end
    return groups, count
end

function ModPlaceableToolkit:promptRepairFencePanels(groups, count)
    local path, cache = self.settings.placeablesConfigFilename, self.placeablesCache
    local names = {}
    for i, group in ipairs(groups) do
        if i > 8 then break end
        table.insert(names, fenceEntryLabel(group.entry))
    end
    MPTDialog.showYesNo(MPTLocalization.text("panelTitle"),
        MPTLocalization.text("panelPrompt", "count", count, "names", table.concat(names, "\n")),
        function(yes)
            if not yes then return end
            if path ~= self.settings.placeablesConfigFilename or cache ~= self.placeablesCache then
                self:setUIError(MPTLocalization.text("stale"))
                return
            end
            if self:hasPendingGroupChanges() then
                self:setUIError(MPTLocalization.text("repairAnchorsCancelled"))
                return
            end
            MPTFencePreview.alignSaveGroups(groups)
            local ok, transaction = MPTXmlTransaction.saveChanges(self, path, {}, groups, {normalizeTransforms=false})
            if not ok then
                self:setUIError(MPTLocalization.text("panelFailed", "reason", transaction))
                return
            end
            for _, group in ipairs(groups) do
                local root = M79Utils.getFenceSegmentRoot(group.entry.key, group.auxiliary)
                local segments = transaction.writeResult.fenceOrder[root].segments
                if group.auxiliary then group.entry.husbandryFenceSegments = segments
                else group.entry.fenceSegments = segments end
            end
            refreshSavedFenceGroups(self, groups)
            MPTDebugRenderer.invalidate(self)
            if self.ui then self.ui:refreshWidgets(true, true) end
            self:setUIStatus(MPTLocalization.text("panelsRepaired", "count", count, "backup", transaction.backupFilename))
        end)
end

local function reloadFencePlaceableMergePreviews(toolkit, merges, includeSources)
    local cacheOk = toolkit:loadPlaceablesCache({suppressUIRefresh = true})
    if not cacheOk then return false, MPTLocalization.message("mergeCache") end

    local uniqueIds = {}
    for _, merge in ipairs(merges or {}) do
        uniqueIds[merge.targetUniqueId] = true
        if includeSources then uniqueIds[merge.sourceUniqueId] = true end
    end
    for uniqueId in pairs(uniqueIds) do
        local entry = toolkit.placeablesByUniqueId[uniqueId]
        if entry == nil then
            return false, MPTLocalization.message("fenceAfterRefresh", "id", uniqueId)
        end
        local existing = toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        if existing == nil or not entityExists(existing) then
            local recreated, recreateError = toolkit:recreateModPlaceableNodeFromConfig(entry)
            if not recreated then
                return false, MPTLocalization.message("fenceRebuild", "id", tostring(uniqueId), "error", recreateError)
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
        if not restored then
            return false, MPTLocalization.message("fenceDeleteRollback", "error", deleteError, "rollback", restoreError)
        end
        return false, MPTLocalization.message("fenceDeleteRestored", "error", deleteError,
            "details", reloadOk and "" or MPTLocalization.message("restorePreviewError", "reason", reloadError))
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
        return false, MPTLocalization.message("mergeRollback", "error", refreshError, "rollback", restoreError)
    end
    return false, MPTLocalization.message("mergeRestored", "error", refreshError,
        "details", restoredPreviews and "" or MPTLocalization.message("restorePreviewError", "reason", restoredPreviewError))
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
    if reset and warning ~= nil then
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
                toolkit:setUIError(MPTLocalization.text("closeSectionError", "reason", reason))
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
                toolkit:setUIError(MPTLocalization.text("closeSectionError", "reason", result))
                return false
            end
            for _ in pairs(links) do count = count + 1 end
        end
    end
    if count == 0 then return nil end
    toolkit:setUIStatus(MPTLocalization.text("closedOpenings", "count", count))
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
        self:setUIStatus(MPTLocalization.text("selectFence"))
        return false
    end

    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local entryRuntimeKey, isAuxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
    local entry = self.placeablesByRuntimeKey[entryRuntimeKey]
    if entry == nil then
        self:setUIError(MPTLocalization.text("missingFence"))
        return false
    end

    local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, entry, isAuxiliary)
    if wrapper == nil then
        local message = MPTLocalization.text("updateFenceError", "reason", resolveError)
        if isAuxiliary or (type(resolveError) == "table" and resolveError.code == "fenceUnloaded") then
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
        self:setUIError(MPTLocalization.text("updateFenceError", "reason", wholeFenceMoveError))
        return false
    end
    -- A rejected local edit of the stall fence has no point movement to adopt.
    -- Resampling the rebuilt gate here can round its precise endpoints to millimetres.
    if wrapperEdit and wholeFenceMove == nil then
        self:queueScenegraphNodeSelection(wrapper, 1)
        self:setUIStatus(MPTLocalization.text("stallRestored"))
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
        options.movingSeries = true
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
        self:setUIError(MPTLocalization.text("updateFenceError", "reason", result))
        return false
    end
    local gateCrossingWarning = printPreviewWarnings(result, fenceXml, "gateCross")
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
        self:setUIStatus(MPTLocalization.text("warning", "reason", gateCrossingWarning))
    elseif options.panelStatus then
        self:setUIStatus(options.panelStatus)
    elseif (previewRemovedSegmentCount or 0) > 0 then
        self:setUIStatus(MPTLocalization.text("previewRemoved", "count", previewRemovedSegmentCount))
    elseif (previewFilledSegmentCount or 0) > 0 then
        self:setUIStatus(MPTLocalization.text("previewAdded", "count", previewFilledSegmentCount))
    elseif (previewJoinedCount or 0) > 0 then
        self:setUIStatus(MPTLocalization.text("previewSnapped", "count", previewJoinedCount))
    else
        self:setUIStatus(MPTLocalization.text("previewMoved", "count", changedPointCount or 0))
    end
    return true
end

local function savePendingEntryChanges(toolkit, entry, align)
    local changes = toolkit:collectUnsavedPreviewChanges(entry.runtimeKey)
    if not needsPreviewSave(changes) and not align then return true, nil end
    return toolkit:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true, terrainEntries=align and {entry} or nil})
end

local function resolveSelectedFenceEntry(toolkit, selectedNode)
    local pointRuntimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    local entryRuntimeKey, auxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(pointRuntimeKey)
    local entry = not string.isNilOrWhitespace(entryRuntimeKey)
        and toolkit.placeablesByRuntimeKey[entryRuntimeKey]
        or nil
    if entry == nil then
        toolkit:setUIError(MPTLocalization.text("missingFence"))
        return nil
    end

    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    return entry, entryRuntimeKey, auxiliary, points
end

function ModPlaceableToolkit:terrainSelection(node, terrain)
    if M79Utils.toBool(getUserAttribute(node, "mptFenceGateControl")) then
        local entry, _, auxiliary, points = resolveSelectedFenceEntry(self, node)
        if not entry then return end
        local index = tonumber(getUserAttribute(node, "mptFenceGateSegment"))
        local _, gate = MPTFencePreview.resolveGateSelection(points, index)
        if gate ~= node then return end
        local _, xml, definition, options = resolveFencePreviewEditContext(self, entry, auxiliary)
        if not definition then return end
        local segment = options.segments[index]
        local data = MPTFenceDefinition.readFenceData(xml, definition.i3dMappings)
        local info = data and segment and data[segment.id]
        if not info or info.class ~= "FenceGate" then return end
        local areas, x, z = MPTTerrain.gateArea(node, info)
        if areas then
            return areas, getTerrainHeightAtWorldPos(terrain,x,0,z), fenceEntryLabel(entry).." / "..segment.id
        end
        return
    end
    for _, entry in ipairs(self.placeablesCache or {}) do
        if node == entry.sceneNode or node == getIndexedPreview(self, entry.runtimeKey) then
            local source = getUserAttribute(node, "xmlFilename")
            local lookup = not M79Utils.isBlank(source) and MPTPathResolver.createEntryForSourceFilename(entry,source) or entry
            local definition = entry.resolvedDefinition or resolveEntryDefinition(self,lookup,nil,nil)
            if not definition then return end
            local areas, target = MPTTerrain.objectAreas(node, definition)
            return areas, target, fenceEntryLabel(entry)
        end
    end
end

function ModPlaceableToolkit:levelTerrainFromUI(undo)
    local node, plan, prompt, title
    if undo then
        plan = self.terrainUndo
        if not plan then return self:setUIError(MPTLocalization.text("terrainNoUndo")) end
        title = MPTLocalization.text("terrainUndo")
        prompt = MPTLocalization.text("terrainRevert", "name", plan.name)
    else
        local terrain = getChild(getRootNode(),"terrain")
        if not terrain or terrain == 0 then return self:setUIError(MPTLocalization.text("terrainInvalid")) end
        node = getNumSelected() == 1 and getSelection(0) or nil
        if not node or node == 0 then return self:setUIError(MPTLocalization.text("terrainSelect")) end
        local areas, target, name = self:terrainSelection(node, terrain)
        if not areas or #areas == 0 then return self:setUIError(MPTLocalization.text("terrainSelect")) end
        plan = MPTTerrain.plan(terrain, areas, target)
        if not plan then return self:setUIError(MPTLocalization.text("terrainInvalid")) end
        if #plan.cells == 0 then return self:setUIStatus(MPTLocalization.text("terrainNone")) end
        plan.name = name
        title = MPTLocalization.text("terrainLevel")
        prompt = MPTLocalization.text("terrainConfirm", "name", name, "height", string.format("%.3f",target),
            "count", #plan.cells, "delta", string.format("%.3f",plan.delta))
    end
    MPTDialog.showYesNo(title, prompt, function(yes)
        if not yes then return end
        if (undo and self.terrainUndo ~= plan) or (node and (not entityExists(node)
            or getNumSelected() ~= 1 or getSelection(0) ~= node
            or not MPTTerrain.matchesSelection(plan, self:terrainSelection(node, plan.terrain))))
            or not MPTTerrain.apply(plan, undo) then
            return self:setUIError(MPTLocalization.text("terrainConflict"))
        end
        if undo then self.terrainUndo = nil else self.terrainUndo = plan end
        self:setUIStatus(MPTLocalization.text("terrainDone"))
    end)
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
            and MPTLocalization.text("selectPointGate")
            or MPTLocalization.text("selectPart"))
        return false
    end

    local entry, entryRuntimeKey, auxiliary, points = resolveSelectedFenceEntry(self, selectedNode)
    if entry == nil then return false end
    local gateSegmentIndex = selectedGate and tonumber(getUserAttribute(selectedNode, "mptFenceGateSegment")) or nil
    local pointIndex = selectedPoint and tonumber(getUserAttribute(selectedNode, "mptFencePointIndex")) or nil
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if selectedPoint and (point == nil or point.node ~= selectedNode) then
        self:setUIError(MPTLocalization.text("stalePoint"))
        return false
    end

    local insertSegmentIndex = nil
    if operation == "insert" and selectedGate then
        point, insertSegmentIndex = MPTFencePreview.findGateInsertionPoint(points, gateSegmentIndex)
        if point == nil then
            self:setUIError(MPTLocalization.text("noSplit"))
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

    local saveOk, saveResult = savePendingEntryChanges(self, entry)
    if not saveOk then
        self:setUIError(MPTLocalization.text("beforeEditError", "reason", saveResult))
        return false
    end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        if target == nil then
            self:setUIError(MPTLocalization.text("reselectElement"))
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
                self:setUIError(MPTLocalization.text("gateDetached"))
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
        self:setUIError(MPTLocalization.text("editFailed", "reason", analyzeError))
        return false
    end
    local edited, result = MPTFenceSegmentEditor.execute(self, plan)
    if not edited then
        self:setUIError(MPTLocalization.text("editFailed", "reason", result))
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
        self:setUIError(MPTLocalization.text("editResolve", "reason", resolveError))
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
        self:setUIError(MPTLocalization.text("editRebuild", "reason", rebuildResult))
        return false
    end
    printPreviewWarnings(rebuildResult, fenceXml)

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

    local pointLabel = plan.pointKind == "start" and MPTLocalization.text("startPoint")
        or plan.pointKind == "end" and MPTLocalization.text("endPoint") or MPTLocalization.text("jointPoint")
    local action = operation == "insert" and MPTLocalization.text("pointInserted", "point", pointLabel)
        or plan.deletionMode == "startRemove" and plan.coordinateUpdates ~= nil
            and MPTLocalization.text("startGateMoved")
        or plan.deletionMode == "endRemove" and plan.coordinateUpdates ~= nil
            and MPTLocalization.text("endGateMoved")
        or plan.deletionMode == "startRemove"
            and MPTLocalization.text("startJointMoved")
        or plan.deletionMode == "endRemove"
            and MPTLocalization.text("endJointMoved")
        or plan.selectionKind ~= nil and (plan.selectionKind == "gate" and MPTLocalization.text("gateDeleted") or MPTLocalization.text("sectionDeleted"))
        or MPTLocalization.text("pointDeleted", "point", pointLabel)
    self:setUIStatus(MPTLocalization.text("segmentResult",
        "action", action,
        "count", result.segmentCount,
        "backup", tostring(result.backupFilename)))
    print(string.format(
        "[MPT] Partially rebuilt fence preview '%s'; other previews were retained",
        MPTPreviewManager.getFencePreviewRuntimeKey(entryRuntimeKey, auxiliary)
    ))
    return true
end

function ModPlaceableToolkit:insertNewFenceSeriesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 then
        self:setUIError(MPTLocalization.text("selectNormal"))
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError(MPTLocalization.text("insertNormal"))
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    if entry == nil or not entry.isFence then
        self:setUIError(MPTLocalization.text("notNormal"))
        return false
    end
    local uniqueId = entry.uniqueId
    local saveOk, saveResult = savePendingEntryChanges(self, entry)
    if not saveOk then
        self:setUIError(MPTLocalization.text("beforeSectionError", "reason", saveResult))
        return false
    end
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
            self:setUIError(MPTLocalization.text("missingAfterSave"))
            return false
        end
    end

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(self, entry, false)
    if wrapper == nil then
        self:setUIError(MPTLocalization.text("resolvePreview", "reason", resolveError))
        return false
    end
    local segmentInfo, segmentError = MPTFenceDefinition.getDefaultSegmentInfo(fenceXml)
    if segmentInfo == nil then
        self:setUIError(MPTLocalization.text("sectionInsertError", "reason", segmentError))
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
        self:setUIError(MPTLocalization.text("sectionInsertError", "reason", planError))
        return false
    end
    local inserted, result = MPTFenceSegmentEditor.execute(self, plan)
    if not inserted then
        self:setUIError(MPTLocalization.text("sectionInsertError", "reason", result))
        return false
    end
    entry.fenceSegments = result.segments
    rebuildOptions.segments = result.segments
    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(self, entry, wrapper, fenceXml, definition, rebuildOptions)
    if not rebuilt then
        self:setUIError(MPTLocalization.text("sectionPreviewError", "reason", rebuildResult))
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
    self:setUIStatus(MPTLocalization.text("sectionAdded",
        "length", string.format("%.3f", segmentInfo.panelLength),
        "count", result.segmentCount,
        "backup", tostring(result.backupFilename)))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:reverseSelectedFenceSeriesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries")) then
        self:setUIError(MPTLocalization.text("selectNormalSection"))
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError(MPTLocalization.text("reverseNormal"))
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    local seriesIndex = tonumber(getUserAttribute(selectedNode, "mptFenceSeriesIndex"))
    local points = entry ~= nil and entry.fenceControlPoints or nil
    local seriesEntry = seriesIndex ~= nil and points ~= nil and points.series ~= nil
        and points.series[seriesIndex]
        or nil
    if entry == nil or seriesEntry == nil or seriesEntry.valid == false then
        self:setUIError(MPTLocalization.text("ambiguousSection"))
        return false
    end
    local saveOk, saveResult = savePendingEntryChanges(self, entry)
    if not saveOk then
        self:setUIError(MPTLocalization.text("beforeReverseError", "reason", saveResult))
        return false
    end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        if target == nil or target.series == nil or target.series.valid == false then
            self:setUIError(MPTLocalization.text("reverseReselect"))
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
        self:setUIError(MPTLocalization.text("reverseFailed", "reason", resolveError))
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
        self:setUIError(MPTLocalization.text("reverseFailed", "reason", planError))
        return false
    end
    local reversed, result = MPTFenceSegmentEditor.execute(self, plan)
    if not reversed then
        self:setUIError(MPTLocalization.text("reverseFailed", "reason", result))
        return false
    end

    entry.fenceSegments = result.segments
    rebuildOptions.segments = result.segments
    local rebuilt, rebuildResult = rebuildFencePreviewForEdit(self, entry, wrapper, fenceXml, definition, rebuildOptions)
    if not rebuilt then
        self:setUIError(MPTLocalization.text("reversePreview", "reason", rebuildResult))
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
    self:setUIStatus(MPTLocalization.text("reversed",
        "section", string.format("%03d", refreshedSeries ~= nil and refreshedSeries.index or seriesIndex),
        "count", plan.reverseCount,
        "backup", tostring(result.backupFilename)))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:openSelectedFenceSeriesAtPointFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        self:setUIError(MPTLocalization.text("selectBoundary"))
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) or MPTPreviewManager.isHusbandryFenceRuntimeKey(runtimeKey) then
        self:setUIError(MPTLocalization.text("openNormal"))
        return false
    end
    local entry = self.placeablesByRuntimeKey[runtimeKey]
    local pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
    local points = entry ~= nil and entry.fenceControlPoints or nil
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if point == nil or point.node ~= selectedNode then
        self:setUIError(MPTLocalization.text("stalePoint"))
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
                self:setUIError(MPTLocalization.text("openingDirty"))
                return false
            end

            local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
                self,
                entry,
                false
            )
            if wrapper == nil then
                self:setUIError(MPTLocalization.text("closeSectionError", "reason", resolveError))
                return false
            end
            local endIndexText, startIndexText = seriesEntry.openedBreakKey:match("^(%d+):(%d+)$")
            local beforeSegmentIndex = tonumber(endIndexText)
            local afterSegmentIndex = tonumber(startIndexText)
            local rebuilt, rebuildResult = closeFenceBreaks(
                self, entry, wrapper, fenceXml, definition, rebuildOptions, {[seriesEntry.openedBreakKey] = true}
            )
            if not rebuilt then
                self:setUIError(MPTLocalization.text("closeSectionError", "reason", rebuildResult))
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
            self:setUIStatus(MPTLocalization.text("closedConnection", "from", beforeSegmentIndex or 0, "to", afterSegmentIndex or 0))
            refreshViewport(true)
            return true
        end

        local candidate, closeError = MPTFencePreview.findSeriesJoinCandidate(points, point)
        if candidate == nil then
            self:setUIError(MPTLocalization.text("closeSectionError", "reason", closeError))
            return false
        end
        local targetX, targetY, targetZ = M79Utils.parseVec3(candidate.position)
        local pointX, pointY, pointZ = M79Utils.parseVec3(point.position)
        if targetX == nil or pointX == nil then
            self:setUIError(MPTLocalization.text("invalidBoundary"))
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
                    self:setUIError(MPTLocalization.text("invalidGateBoundary"))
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
        self:setUIStatus(MPTLocalization.text("snapped"))
        refreshViewport(true)
        return true
    end

    local linkKey, openError = MPTFencePreview.getOpenedSeriesBreak(points, point)
    if linkKey == nil then
        self:setUIError(MPTLocalization.text("openFailed", "reason", openError))
        return false
    end

    local changes = self:collectUnsavedPreviewChanges(entry.runtimeKey)
    if needsPreviewSave(changes) then
        self:setUIError(MPTLocalization.text("beforeOpen"))
        return false
    end

    local wrapper, fenceXml, definition, rebuildOptions, resolveError = resolveFencePreviewEditContext(
        self,
        entry,
        false
    )
    if wrapper == nil then
        self:setUIError(MPTLocalization.text("openFailed", "reason", resolveError))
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
        self:setUIError(MPTLocalization.text("openFailed", "reason", rebuildResult))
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
    self:setUIStatus(MPTLocalization.text("openedConnection", "from", beforeSegmentIndex, "to", afterSegmentIndex))
    refreshViewport(true)
    return true
end

function ModPlaceableToolkit:insertGateAtSelectedPointFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0
        or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        self:setUIError(MPTLocalization.text("selectEditable"))
        return false
    end

    local entry, entryRuntimeKey, auxiliary, points = resolveSelectedFenceEntry(self, selectedNode)
    if entry == nil then return false end
    local pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
    local point = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if point == nil or point.node ~= selectedNode or not point.editable or point.gateSegmentIndex ~= nil then
        self:setUIError(MPTLocalization.text("selectNonGate"))
        return false
    end
    local saveOk, saveResult = savePendingEntryChanges(self, entry)
    if not saveOk then
        self:setUIError(MPTLocalization.text("beforeGateError", "reason", saveResult))
        return false
    end
    if saveResult ~= nil then
        local target = saveResult.fenceEditTarget
        point = target ~= nil and target.point or nil
        selectedNode = point ~= nil and point.node or nil
        if point == nil or not point.editable or point.gateSegmentIndex ~= nil
            or selectedNode == nil or not entityExists(selectedNode) then
            self:setUIError(MPTLocalization.text("gateReselect"))
            return false
        end
        entry = target.entry
        entryRuntimeKey = entry.runtimeKey
        self:selectScenegraphNodeFromUI(selectedNode)
    end

    local wrapper, fenceXml, definition, _, resolveError = resolveFencePreviewEditContext(self, entry, auxiliary)
    if wrapper == nil then
        self:setUIError(MPTLocalization.text("catalogResolve", "reason", resolveError))
        return false
    end
    local current = MPTDialog.captureContext(self)
    local function showGateCatalog(gates)
        if #gates == 0 then
            self:setUIError(auxiliary
                and MPTLocalization.text("noStallGates")
                or MPTLocalization.text("noGates"))
            return
        end

        local scopeText = auxiliary
            and MPTLocalization.text("pickStallGate")
            or MPTLocalization.text("pickGate")
        MPTDialog.showChoice(MPTLocalization.text("insertGate"), scopeText, gates, function(gate)
        if gate == nil then
            self:setUIStatus(MPTLocalization.text("gateCancelled"))
            return
        end
        if not current() or getNumSelected() ~= 1 or getSelection(0) ~= selectedNode then
            self:setUIError(MPTLocalization.text("gateStale"))
            return
        end
        local data
        if self.settings.autoPanelLength ~= false then
            data = MPTFenceDefinition.readFenceData(fenceXml, definition.i3dMappings)
        end
        local plan, analyzeError = MPTFenceGateEditor.analyze(
            self.settings.placeablesConfigFilename,
            entry,
            auxiliary,
            point,
            gate,
            data,
            getChild(getRootNode(), "terrain")
        )
        if plan == nil then
            self:setUIError(MPTLocalization.text("gateFailed", "reason", analyzeError))
            return
        end
        local inserted, result = MPTFenceGateEditor.execute(self, plan)
        if not inserted then
            self:setUIError(MPTLocalization.text("gateFailed", "reason", result))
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
            self:setUIError(MPTLocalization.text("gateResolve", "reason", rebuildError))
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
            self:setUIError(MPTLocalization.text("gatePreview", "reason", rebuildResult))
            return
        end

        local selectedEntry = entry
        if not gate.currentDesign then
            local cacheResult, cacheOk = MPTPlaceablesCache.load(self.settings.placeablesConfigFilename, {
                modExtractFolder = self.settings.modExtractFolder
            })
            local newEntry = cacheOk and cacheResult.placeablesByUniqueId[result.selectedUniqueId] or nil
            if newEntry == nil then
                self:setUIError(MPTLocalization.text("foreignCache"))
                return
            end
            table.insert(self.placeablesCache, newEntry)
            self.placeablesByUniqueId[newEntry.uniqueId] = newEntry
            self.placeablesByRuntimeKey[newEntry.runtimeKey] = newEntry
            local previewLoaded, previewError = self:recreateModPlaceableNodeFromConfig(newEntry)
            if not previewLoaded then
                self:setUIError(MPTLocalization.text("foreignPreview", "reason", previewError))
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
                self:setUIError(MPTLocalization.text("gateSelection", "index", string.format("%03d", tonumber(result.gateSegmentIndex) or 0)))
                return
            end
        end
        refreshViewport(true)
        local dependencyText = dependencySummary ~= nil
            and MPTLocalization.text("dependenciesAdded", "count", dependencySummary.added or 0)
            or (dependencyError ~= nil and (MPTLocalization.text("dependencyError", "reason", dependencyError)) or "")
        self:setUIStatus(MPTLocalization.text("gateAdded",
            "gate", tostring(gate.id),
            "source", tostring(gate.origin),
            "backup", tostring(result.backupFilename),
            "details", dependencyText))
        end, MPTLocalization.text("insert"), MPTLocalization.text("cancel"))
    end
    return self:loadCatalogWithProgress(
        MPTLocalization.text("loadGates"),
        auxiliary
            and MPTLocalization.text("scanStall")
            or MPTLocalization.text("scanGates"),
        function() return MPTFenceCatalog.collectGates(self, entry, auxiliary, fenceXml) end,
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
                return nil, nil, MPTLocalization.message("identityError",
                    "id", group.entry.runtimeKey, "reason", adjacentGateFillError)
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
    if warning then printWarning("[MPT] " .. tostring(warning)) end

    local totalPoints = 0
    for _, group in ipairs(preparedGroups) do
        local gateTranslationsValid, gateTranslationError = MPTFencePreview.validatePendingGateTranslations(
            group.entry,
            group.auxiliary,
            group.points
        )
        if not gateTranslationsValid then
            return nil, nil, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", gateTranslationError)
        end
        totalPoints = totalPoints + #(group.points or {})
        if #fencePlaceableMerges > 0 then group.rebuildControlPoints = true end
    end
    return preparedGroups, totalPoints, nil, fencePlaceableMerges
end

local function reconcileSavedFenceGroups(toolkit, preparedGroups, transaction, fenceSaveSelection)
    local fenceOrder = transaction.writeResult ~= nil and transaction.writeResult.fenceOrder or {}

    for _, group in ipairs(preparedGroups) do
        local segments = group.auxiliary and group.entry.husbandryFenceSegments or group.entry.fenceSegments
        for _, point in ipairs(group.points) do
            if point.beforeSegmentIndex then segments[point.beforeSegmentIndex]["end"] = point.position end
            if point.afterSegmentIndex then segments[point.afterSegmentIndex].start = point.position end
        end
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

function ModPlaceableToolkit:saveFencePointGroupsToXml(groups, fenceSaveSelection, terrainEntries)
    local preparedGroups, totalPoints, prepareError, fencePlaceableMerges = prepareFencePointGroups(self, groups)
    if preparedGroups == nil then return false, prepareError end
    totalPoints = totalPoints + MPTFencePreview.alignSaveGroups(preparedGroups, terrainEntries, fencePlaceableMerges)
    if totalPoints == 0 then
        return true, {saved = 0, groups = 0, backupFilename = nil}
    end

    local filename = self.settings.placeablesConfigFilename
    if string.isNilOrWhitespace(filename) or not fileExists(filename) then
        return false, MPTLocalization.message("configuredMissing")
    end

    local saved, transaction = MPTXmlTransaction.saveChanges(self, filename, {}, preparedGroups, {
        fencePlaceableMerges = fencePlaceableMerges
    })
    if not saved then return false, MPTLocalization.message("savePointsFailed", "reason", transaction) end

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

function ModPlaceableToolkit:saveFencePointsToXml(entry, auxiliary, fenceSaveSelection, align)
    return self:saveFencePointGroupsToXml({
        {entry = entry, auxiliary = auxiliary}
    }, fenceSaveSelection, align and {entry} or nil)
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
        self:setUIStatus(MPTLocalization.text("selectFence"))
        return false
    end
    local runtimeKey = MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey")
    if string.isNilOrWhitespace(runtimeKey) then
        self:setUIError(MPTLocalization.text("pointKey"))
        return false
    end
    local entryRuntimeKey, auxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
    local entry = self.placeablesByRuntimeKey[entryRuntimeKey]
    if entry == nil then
        self:setUIError(MPTLocalization.text("missingFence"))
        return false
    end
    local wrapper = self.previewNodesByRuntimeKey[runtimeKey]
    local placeableSaveSelection = selectedFence and capturePlaceableRootSaveSelection(self, entry, selectedNode) or nil
    local wholeFenceMove, wholeFenceMoveError = prepareFenceTransform(entry, wrapper, auxiliary)
    if wholeFenceMoveError ~= nil then
        self:setUIError(MPTLocalization.text("saveFenceFailed", "reason", wholeFenceMoveError))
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
    if changedPointCount == 0 and not selectedFence then
        if unchanged and not auxiliary then
            local closed = closeUnchangedFenceOpenings(self, entry, selectedSeriesIndex)
            if closed ~= nil then return closed end
        end
        self:setUIStatus(MPTLocalization.text("pointsUnchanged"))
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
            self:setUIError(MPTLocalization.text("adoptError", "reason", adoptError))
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
            self:setUIError(MPTLocalization.text("moveError", "reason", adoptError))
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
        ok, result = self:saveFencePointsToXml(entry, auxiliary, fenceSaveSelection, selectedFence)
    end
    if not ok then
        self:setUIError(MPTLocalization.text("pointSaveError", "reason", result))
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
        self:setUIStatus(MPTLocalization.text("pointsMerged", "points", result.saved, "merged", #completedMerges))
    else
        self:setUIStatus(MPTLocalization.text("pointsSaved", "points", result.saved))
    end
    print(string.format("[MPT] Fence point backup: %s", tostring(result.backupFilename)))
    return true
end

function ModPlaceableToolkit:saveSelectedChangesFromUI()
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local entry = self.placeablesByRuntimeKey[self.selectedPlaceableRuntimeKey]
    local selectedRoot = entry and selectedNode and selectedNode == self.previewNodesByRuntimeKey[entry.runtimeKey]
    local saveRootMetadata = selectedRoot and entry.isFence and
        ((self.detailDrafts and self.detailDrafts[entry.uniqueId]) or MPTPlaceableDetail.sceneChanged(entry, selectedNode))
    if selectedNode ~= nil and selectedNode ~= 0 and not saveRootMetadata
        and (M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePreview"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceGateControl"))
            or M79Utils.toBool(getUserAttribute(selectedNode, "mptFenceSeries"))) then
        return self:promptSaveSelectedFencePoints()
    end
    if entry ~= nil and entry.hasHusbandryFence then
        local placeableSaveSelection = capturePlaceableRootSaveSelection(self, entry, selectedNode)
        local entryUniqueId = entry.uniqueId
        local entryRuntimeKey = entry.runtimeKey
        local saveOk, saveResult = savePendingEntryChanges(self, entry, true)
        if not saveOk then
            self:setUIError(MPTLocalization.text("stallSaveError", "reason", saveResult))
            return false
        end
        if saveResult ~= nil then
            self:setUIStatus(MPTLocalization.text("stallSaved",
                "objects", saveResult.transforms or 0,
                "metadata", saveResult.metadata or 0,
                "points", saveResult.fencePoints or 0))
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
    if selectedRoot then
        local ok, result = savePendingEntryChanges(self, entry, entry.isFence)
        if not ok then
            self:setUIError(MPTLocalization.text("selectionSaveError", "reason", result))
            return false
        end
        self:setUIStatus(result and MPTLocalization.text("saved") or MPTLocalization.text("unchanged"))
        return true
    end
    return self:syncSelectedFromUI()
end

local function loadXmlAndImportI3dNode(toolkit, entry, placeableXmlAbs, modRoot, definitionCache)
    local definition, resolvedXml = resolveEntryDefinition(toolkit, entry, placeableXmlAbs, modRoot, definitionCache)
    if definition == nil then
        return nil
    end

    local i3dRef, failedReason = createI3DReference(definition.i3dFilename, true)
    if failedReason ~= LoadI3DFailedReason.NONE then
        table.insert(toolkit.validationIssues, {
            severity = "error",
            code = "UNRESOLVED_I3D",
            uniqueId = entry ~= nil and entry.uniqueId or nil,
            message = MPTLocalization.message("i3dError", "path", definition.i3dFilename)
        })
        printError("[MPT] I3D could not be loaded: " .. tostring(definition.i3dFilename))
        return nil
    end

    local warnings = MPTPathResolver.applyDeletedNodes(i3dRef, definition.deletedNodes, definition.i3dMappings)
    printPreviewWarnings(warnings, resolvedXml)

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
        return nil, MPTLocalization.message("fenceGeometry")
    end
    if M79Utils.toBool(getUserAttribute(node, "mptRiceFieldPreview")) then
        return nil, MPTLocalization.message("riceGeometry")
    end
    local uniqueId = MPTPreviewManager.getPreviewAttribute(node, "uniqueId")
    if string.isNilOrWhitespace(uniqueId) then return nil, MPTLocalization.message("skipTransform") end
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
function ModPlaceableToolkit:recreateModPlaceableNodeFromConfig(entry, definitionCache)
    if entry == nil then
        return false, MPTLocalization.message("missingEntry")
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
        local definition, resolvedXml = resolveEntryDefinition(self, entry, nil, modRoot, definitionCache)
        if definition == nil then
            return false, MPTLocalization.message("fenceResources")
        end
        entry.resolvedDefinition = definition
        entry.resolvedXmlFilename = resolvedXml
        if not string.isNilOrWhitespace(definition.displayName) and not string.startsWith(definition.displayName, "$l10n_") and string.isNilOrWhitespace(entry.displayName) then
            entry.displayName = definition.displayName
        end
        local wrapper, warnings = MPTFencePreview.create(self, entry, resolvedXml, definition)
        if wrapper == nil then
            return false, fenceCreationFailure(warnings)
        end
        printPreviewWarnings(warnings, resolvedXml)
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

    local i3dRef, dispName, definition, resolvedXml = loadXmlAndImportI3dNode(self, entry, nil, modRoot, definitionCache)
    if i3dRef == nil then
        return false, MPTLocalization.message("objectResources")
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
    if wrapper == nil then return false, MPTLocalization.message("createWrapper") end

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

MPTPreviewLoad.install(
    ModPlaceableToolkit, finishPreviewLoad, finishPreviewRebuild, resolveEntryDefinition)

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
        if MPTPreviewManager.matchesEntry(node, entry, false) then
            local difference = not entry.isFence and not entry.isRiceField and MPTValidation.getTransformDifference(entry, node)
            if difference and difference.changed then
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
            return false, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", resolveError)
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
            return false, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", warnings)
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
            return false, MPTLocalization.message("rejectPoints",
                "id", tostring(group.entry.runtimeKey),
                "points", changedPointCount or 0,
                "candidates", allowedPointCount)
        end
        printPreviewWarnings(warnings, fenceXml)
        local closed, reason = reconcileSnappedOpenings(self, group.entry, wrapper, fenceXml, definition, options)
        if not closed then return false, reason end
        adoptedPointCount = adoptedPointCount + (changedPointCount or 0)
    end
    return true, adoptedPointCount
end

function ModPlaceableToolkit:adoptMovedWholeFences(changes)
    local adoptedPointCount = 0
    for _, group in ipairs(changes.movedWholeFenceGroups or {}) do
        local wrapper, fenceXml, definition, options, resolveError = resolveFencePreviewEditContext(self, group.entry, group.auxiliary)
        if wrapper == nil then
            return false, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", resolveError)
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
            return false, MPTLocalization.message("identityError", "id", group.entry.runtimeKey, "reason", warnings)
        end
        adoptedPointCount = adoptedPointCount + (changedPointCount or 0)
        printPreviewWarnings(warnings, fenceXml)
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
    if self.detailPending then return false, MPTLocalization.message("syncHint") end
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
        return false, MPTLocalization.message("identityError", "id", firstError.entry.runtimeKey, "reason", firstError.message)
    end
    local adoptedFencePoints = 0
    if changes.movedScenePointCount > 0 then
        local adopted, adoptResult = self:adoptMovedFencePoints(changes)
        if not adopted then
            return false, MPTLocalization.message("adoptMoved", "reason", adoptResult)
        end
        adoptedFencePoints = adoptResult or 0
        refreshAdoptedFenceChanges(self, changes, changes.movedFenceGroups)
    end
    local adoptedWholeFencePoints = 0
    if #(changes.movedWholeFenceGroups or {}) > 0 then
        local adopted, adoptResult = self:adoptMovedWholeFences(changes)
        if not adopted then
            return false, MPTLocalization.message("adoptMovement", "reason", adoptResult)
        end
        adoptedWholeFencePoints = adoptResult or 0
        refreshAdoptedFenceChanges(self, changes, changes.movedWholeFenceGroups)
    end

    if #(changes.fenceTransformErrors or {}) > 0 then
        local firstError = changes.fenceTransformErrors[1]
        return false, MPTLocalization.message("identityError", "id", firstError.entry.runtimeKey, "reason", firstError.message)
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
            if attrs == nil then return false, MPTLocalization.message("readPreplaced") end
            attrs.uniqueId = placeableChange.entry.uniqueId
            placeableChange.metadataOnly = true
        elseif placeableChange.entry.isFence or placeableChange.entry.isRiceField then
            if placeableChange.transformChanged then return false, MPTLocalization.message("geometryRoot") end
            attrs = {uniqueId = placeableChange.entry.uniqueId}
        else
            local attrError
            attrs, attrError = buildTransformAttrsFromNode(placeableChange.node, placeableChange.entry)
            if attrs == nil then return false, attrError end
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
        return false, MPTLocalization.message("preparePoints", "reason", prepareError)
    end
    preparedFencePointCount = preparedFencePointCount + MPTFencePreview.alignSaveGroups(preparedFenceGroups, options.terrainEntries, fencePlaceableMerges)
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
    if MPTPlaceableDetail.guard(self, MPTLocalization.text("beforeClearingPreviews"), nil, function()
        self:clearTemporaryPreviewNodes(requireConfirmation, onComplete)
    end, function()
        if onComplete then onComplete(false, MPTLocalization.text("cancelled")) end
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
        self:setUIStatusSilent(MPTLocalization.text("nothingToClear"))
        return finish(true, 0)
    end

    local clearNodes = function()
        self.rebuildingPreviews = true
        resetPreviewSelection(self)
        removePreviewDrawListeners(self)

        local ok, removedCount = MPTPreviewManager.clearTemporaryRoot()
        if not ok then
            finishPreviewRebuild(self)
            local message = MPTLocalization.text("unmarked", "name", ModPlaceableToolkit.TEMP_ROOT_NAME)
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
            local message = MPTLocalization.text("clearReload")
            self:setUIStatusSilent(message)
            refreshViewport(true)
            return finish(false, message)
        end
        if self.ui ~= nil and not self.ui:refreshAllEntries(true) then
            self.ui:refreshWidgets(nil, true)
        end
        finishPreviewRebuild(self)
        refreshViewport(true)
        self:setUIStatusSilent(MPTLocalization.text("cleared", "count", removedCount))
        print(string.format("[MPT] Cleared %d temporary preview nodes", removedCount))
        return finish(true, removedCount)
    end

    local changes = self:collectUnsavedPreviewChanges()

    local saveChangesAndClear = function()
        local saved, saveError = self:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
        if not saved then
            local message = MPTLocalization.text("clearCancelled", "reason", saveError)
            self:setUIError(message)
            return finish(false, message)
        end
        return clearNodes()
    end

    if requireConfirmation then
        if hasPreviewChanges(changes) then
            local prompt = MPTLocalization.text("clearPrompt",
                "objects", #changes.transforms,
                "metadata", #changes.metadata,
                "points", changes.fencePointChangeCount,
                "count", previewCount)
            self:setUIStatusSilent(MPTLocalization.text("clearWaiting"))
            MPTDialog.showYesNo(MPTLocalization.text("saveBeforeClear"), prompt, function(saveChanges)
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
        return false, MPTLocalization.message("noNode")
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
            and MPTLocalization.text("savedPreplaced",
                "value", tostring(values.boughtWithFarmlandOverwrite),
                "image", tostring(values.customImageFilename),
                "id", tostring(preplacedEntry.uniqueId))
            or MPTLocalization.text("unchangedPreplaced", "id", tostring(preplacedEntry.uniqueId))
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
    if not MPTPreviewManager.matchesEntry(selNode, entry, false)
        or self.previewNodesByRuntimeKey[entry.runtimeKey] ~= selNode then
        return false, MPTLocalization.message("previewMismatch")
    end
    local attrs, err = buildTransformAttrsFromNode(selNode, entry)
    if attrs == nil then
        printError("[MPT] " .. tostring(err))
        return false, err
    end
    if entry == nil then
        return false, MPTLocalization.message("missingPreviewCache")
    end

    local saved, transaction = MPTXmlTransaction.saveChanges(self, self.settings.placeablesConfigFilename, {{
        entry = entry,
        attrs = attrs,
        requireUniqueId = true,
        syncMetadata = true
    }}, nil, {skipUnchangedWrite = true})
    if not saved then
        local message = MPTLocalization.message("xmlUpdate", "reason", transaction)
        printError("[MPT] " .. tostring(message))
        return false, message
    end
    self:loadPlaceablesCache({suppressUIRefresh = options.suppressUIRefresh})
    print("[MPT] XML backup created: " .. transaction.backupFilename)

    local writeResult = transaction.writeResult
    local changed = writeResult.transforms > 0
    local metadataChanged = writeResult.metadata > 0
    local normalizedEntryCount = writeResult.normalizedTransforms
    local message = (changed or metadataChanged)
        and MPTLocalization.text("savedObject",
            "transform", tostring(changed),
            "metadata", tostring(metadataChanged),
            "position", tostring(attrs.position),
            "rotation", tostring(attrs.rotation),
            "id", tostring(attrs.uniqueId),
            "normalized", normalizedEntryCount)
        or (normalizedEntryCount > 0
            and MPTLocalization.text("normalized", "count", normalizedEntryCount)
            or MPTLocalization.text("objectUnchanged", "id", tostring(attrs.uniqueId)))
    return true, nil, changed or metadataChanged, message
end

function ModPlaceableToolkit:CheckDependencies(options)
    local result, reason = MPTDependencies.update(self, options)
    if result == nil and not (options and options.suppressMessage) then
        self:setUIError(reason or MPTLocalization.message("noDependencyResult"))
    end
    return result, reason
end

ModPlaceableToolkit.new()
