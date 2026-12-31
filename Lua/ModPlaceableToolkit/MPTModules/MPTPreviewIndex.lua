-- Name: MPTPreviewIndex
-- Description: Reconcile temporary previews and preplaced map objects in one scene traversal
-- Hide: yes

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
        name = getName(node),
        callback = callback,
        uniqueId = uniqueId,
        xmlFilename = xmlFilename
    }
end

MPTPreviewIndex = {}

local function appendIndexed(index, key, sceneEntry)
    if string.isNilOrWhitespace(key) then return end
    local bucket = index[key]
    if bucket == nil then
        bucket = {}
        index[key] = bucket
    end
    table.insert(bucket, sceneEntry)
end

-- Read only. Never promote a missing callback during a write preflight.
function MPTPreviewIndex.sceneById(sceneEntries, rootNode)
    local entries = sceneEntries or {}
    local function visit(node)
        if node == nil or node == 0 or M79Utils.toBool(getUserAttribute(node, "mptTemporary")) then return end
        local sceneEntry = getPreplacedSceneEntry(node, false)
        if sceneEntry ~= nil then table.insert(entries, sceneEntry) end
        for i = 0, getNumOfChildren(node) - 1 do visit(getChildAt(node, i)) end
    end
    if not sceneEntries then visit(rootNode or getRootNode()) end
    local byId = {}
    for _, candidate in ipairs(entries) do
        if candidate.callback == "Placeable.onCreate" or M79Utils.isBlank(candidate.callback) then
            appendIndexed(byId, candidate.uniqueId, candidate)
        end
    end
    return byId, entries
end

function MPTPreviewIndex.checkTarget(entry, byId)
    local status = entry.status or {}
    if entry.ambiguousDetailNode or status.duplicateUniqueId or status.duplicateUniqueIdIdentity then
        return false, MPTLocalization.message("ambiguous")
    end
    byId = byId or MPTPreviewIndex.sceneById()
    local candidates = byId[entry.uniqueId] or {}
    if #candidates > 1 then return false, MPTLocalization.message("ambiguous") end
    if #candidates ~= 1 or candidates[1].node ~= entry.sceneNode or candidates[1].callback ~= "Placeable.onCreate" then
        return false, MPTLocalization.message("preplacedChanged")
    end
    return true
end

function MPTPreviewIndex.install(ModPlaceableToolkit)
    function ModPlaceableToolkit:indexPreplacedSceneNodes(options, sceneEntries)
        options = options or {}
        local sceneEntriesByUniqueId, entries = MPTPreviewIndex.sceneById(sceneEntries)
        local sceneEntriesByFilename = {}
        local nextUniqueIdCandidate = {}
        local nextFilenameCandidate = {}
        local function getFilenameKey(filename)
            local normalized = string.lower(M79Utils.normalizeSlashes(filename or ""))
            return normalized ~= "" and normalized or nil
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
        for _, sceneEntry in ipairs(entries) do
            if sceneEntry.callback == "Placeable.onCreate" or M79Utils.isBlank(sceneEntry.callback) then
                if string.isNilOrWhitespace(sceneEntry.uniqueId) then
                    appendIndexed(sceneEntriesByFilename, getFilenameKey(sceneEntry.xmlFilename), sceneEntry)
                end
            end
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
                    local candidates = sceneEntriesByUniqueId[entry.uniqueId] or {}
                    entry.ambiguousDetailNode = #candidates > 1
                    self.previewNodesByRuntimeKey[entry.runtimeKey] = match.node
                    if not entry.ambiguousDetailNode then
                        if options.syncOptionalMetadata then
                            MPTPlaceableMetadata.syncOptionalPreplacedUserAttributes(match.node, entry)
                        end
                        MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(match.node, entry)
                    end
                    -- Validation consumes this same snapshot after missing attributes were filled.
                    if M79Utils.isBlank(match.callback) then match.callback = getUserAttribute(match.node, "onCreate") end
                    if M79Utils.isBlank(match.uniqueId) then match.uniqueId = getUserAttribute(match.node, "uniqueId") end
                    if not string.isNilOrWhitespace(entry.uniqueId) and self.previewNodesByUniqueId[entry.uniqueId] == nil then
                        self.previewNodesByUniqueId[entry.uniqueId] = match.node
                    end
                end
            end
        end

        for _, sceneEntry in ipairs(entries) do
            if not usedNodes[sceneEntry.node] and sceneEntry.callback == "Placeable.onCreate"
                and #(sceneEntriesByUniqueId[sceneEntry.uniqueId] or {}) <= 1 then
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
            entry.ambiguousDetailNode = nil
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
            if string.isNilOrWhitespace(runtimeKey) and not string.isNilOrWhitespace(uniqueId) then
                local cacheEntry = self.placeablesByUniqueId[uniqueId]
                runtimeKey = cacheEntry ~= nil and cacheEntry.runtimeKey or nil
            end
            local entryRuntimeKey, isAuxiliary = MPTPreviewManager.splitFencePreviewRuntimeKey(runtimeKey)
            local cacheEntry = self.placeablesByRuntimeKey[entryRuntimeKey]
            if runtimeKey and not self.previewNodesByRuntimeKey[runtimeKey]
                and MPTPreviewManager.matchesEntry(node, cacheEntry, isAuxiliary) then
                self.previewNodesByRuntimeKey[runtimeKey] = node
                if not isAuxiliary and not string.isNilOrWhitespace(uniqueId) and not self.previewNodesByUniqueId[uniqueId] then
                    self.previewNodesByUniqueId[uniqueId] = node
                end
                MPTPreviewManager.updatePreviewName(node, cacheEntry, isAuxiliary and " Fence" or "")
                if not isAuxiliary then cacheEntry.status.previewLoaded = true; cacheEntry.sceneNode = node end
                if cacheEntry.isRiceField and not isAuxiliary then
                    local positioned, positionError = MPTRiceFieldPreview.apply(self, cacheEntry, node)
                    if not positioned then
                        printWarning("[MPT] RiceField preview could not be positioned: " .. tostring(positionError))
                    end
                end
                if M79Utils.toBool(getUserAttribute(node, "mptFencePreview")) then
                    if not self.isHeadless then MPTFencePreview.ensureDrawListener(self) end
                    MPTFencePreview.restoreControlPoints(cacheEntry, node, isAuxiliary)
                end
            end
        end
        self:indexPreplacedSceneNodes(options, sceneEntries)
        MPTDebugRenderer.invalidate(self)
        return sceneEntries
    end
end
