-- Name: MPTPreviewLoad
-- Description: Incremental and synchronous preview loading
-- Hide: yes

MPTPreviewLoad = {}

function MPTPreviewLoad.install(
    ModPlaceableToolkit, finishPreviewLoad, finishPreviewRebuild, resolveEntryDefinition)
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

    local function processDynamicPartsForEntry(toolkit, entry, summary, definitionCache)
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
                definition, resolvedXml = resolveEntryDefinition(toolkit, definitionEntry, nil, nil, definitionCache)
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
            definitionCache = {},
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
                local ok, err = self:recreateModPlaceableNodeFromConfig(entry, state.definitionCache)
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
                text = MPTLocalization.text("loadingObjects",
                    "current", current,
                    "total", #entries,
                    "id", tostring(entry.runtimeKey))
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
            return {completed = 1, text = MPTLocalization.text("indexNodes")}
        end

        if state.phase == "dynamicParts" then
            local firstIndex = state.index
            local processed = 0
            while state.index <= #entries and processed < 5 do
                processDynamicPartsForEntry(self, entries[state.index], state.summary, state.definitionCache)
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
                text = MPTLocalization.text("loadingParts", "current", math.min(firstIndex + processed - 1, #entries), "total", #entries)
            }
        end

        if state.phase == "husbandryFences" then
            local entry = state.husbandryEntries[state.index]
            if entry == nil then
                state.phase = "finalize"
                return self:stepPlaceablePreviewLoad(state)
            end
            addPreviewLoadSummary(state.summary.husbandryFences, self:loadHusbandryFencePreviews({entry}, state.definitionCache))
            local current = state.index
            state.index = state.index + 1
            return {
                completed = 1,
                text = MPTLocalization.text("loadingStalls", "current", current, "total", #state.husbandryEntries)
            }
        end

        local summary = state.summary
        print(string.format("[MPT] startup load finished: %d loaded, %d existing, %d failed", summary.loaded, summary.alreadyLoaded, summary.failed))
        print(string.format("[MPT] husbandry fences: %d loaded, %d existing, %d failed", summary.husbandryFences.loaded, summary.husbandryFences.alreadyLoaded, summary.husbandryFences.failed))
        print(string.format("[MPT] dynamically loaded parts: %d loaded, %d existing, %d filtered, %d failed", summary.dynamicallyLoadedParts.loaded, summary.dynamicallyLoadedParts.alreadyLoaded, summary.dynamicallyLoadedParts.filtered, summary.dynamicallyLoadedParts.failed))
        state.phase = "done"
        return {completed = 0, text = MPTLocalization.text("previewsDone"), done = true, result = summary}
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
            title = options.title or MPTLocalization.text("loadObjects"),
            total = state.totalUnits,
            text = MPTLocalization.text("preparing"),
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
                self:setUIStatusSilent(MPTLocalization.text("loadingFailed"))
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
end
