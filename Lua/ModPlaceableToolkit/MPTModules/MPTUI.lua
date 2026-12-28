-- Author: Morima79
-- Name: MPTUI
-- Description: Main window and read-only list model for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.1

MPTUI = {}
MPTUI.__index = MPTUI
MPTUI.LIST_MINIMUM_HEIGHT = 780
MPTUI.WINDOW_FIXED_HEIGHT = 190
MPTUI.TOOLBAR_WIDTH = 230
MPTUI.TOOLBAR_BUTTON_HEIGHT = 29
MPTUI.PATH_FIELD_MINIMUM_WIDTH = 650
MPTUI.WINDOW_PATH_FIELD_OFFSET = 174
MPTUI.PATH_LABEL_WIDTH = 170
MPTUI.MOD_EXTRACT_FOLDER_LABEL = "Extracted Mod Folder"
MPTUI.TOOLBAR_TABS = {
    {key = "placeables", label = "Placeables", color = {0.86, 0.96, 0.86}},
    {key = "fence", label = "Fence", color = {0.88, 0.78, 0.62}},
    {key = "advanced", label = "Advanced", color = {1, 0.93, 0.82}}
}
MPTUI.TOOLBAR_TAB_INACTIVE_COLOR = {0.88, 0.88, 0.88}
MPTUI.OPTIONAL_BOOLEAN_ATTRIBUTES = {
    {field = "boughtWithFarmlandOverwrite"},
    {field = "canBeDeletedOverwrite"}
}

MPTUI.STATUS_COLORS = {
    error = {1, 0.84, 0.84},
    warning = {1, 0.94, 0.76},
    ready = {0.84, 0.96, 0.84},
    selected = {0.82, 0.9, 1}
}

MPTUI.BUTTON_GROUP_COLORS = {
    data = {0.86, 0.92, 1},
    selected = {0.86, 0.96, 0.86},
    fence = {0.88, 0.78, 0.62},
    all = {1, 0.93, 0.82},
    delete = {1, 0.7, 0.32}
}
MPTUI.DELETE_BUTTON_TOP_SPACING = 8

MPTUI.FENCE_ROW_COLOR = MPTUI.BUTTON_GROUP_COLORS.fence

local isBlank = M79Utils.isBlank

function MPTUI.normalizeToolbarTab(tabKey)
    for _, tab in ipairs(MPTUI.TOOLBAR_TABS) do
        if tab.key == tabKey then return tabKey end
    end
    return MPTUI.TOOLBAR_TABS[1].key
end

local function setFenceItemBackgroundColor(list, item)
    local color = MPTUI.FENCE_ROW_COLOR
    list:setItemBackgroundColor(item, color[1], color[2], color[3])
end

local function getFencePointItemKey(runtimeKey, pointIndex)
    return tostring(runtimeKey) .. "#" .. tostring(pointIndex)
end

local function getFenceGateItemKey(runtimeKey, segmentIndex)
    return tostring(runtimeKey) .. "#gate#" .. tostring(segmentIndex)
end

local function getFenceSeriesItemKey(runtimeKey, seriesIndex)
    return tostring(runtimeKey) .. "#series#" .. tostring(seriesIndex)
end

local function resolveFenceGateNode(point)
    local gateNode = point ~= nil and point.gateNode or nil
    if gateNode ~= nil and gateNode ~= 0 and entityExists(gateNode) then
        return gateNode
    end
    local pointNode = point ~= nil and point.node or nil
    if pointNode ~= nil and pointNode ~= 0 and entityExists(pointNode) then
        local parent = getParent(pointNode)
        if parent ~= nil and parent ~= 0
            and entityExists(parent)
            and M79Utils.toBool(getUserAttribute(parent, "mptFenceGateControl")) then
            return parent
        end
    end
    return nil
end

local function setStatusItemBackgroundColor(list, item, severity)
    local color = MPTUI.STATUS_COLORS[severity]
    list:setItemBackgroundColor(item, color[1], color[2], color[3])
end

function MPTUI.new(toolkit)
    local self = setmetatable({}, MPTUI)
    self.toolkit = toolkit
    self.sourceFilter = "all"
    self.sources = {}
    self.visibleEntries = {}
    self.selectedUniqueId = nil
    self.activeToolbarTab = MPTUI.normalizeToolbarTab(toolkit.settings ~= nil and toolkit.settings.toolbarTab or nil)
    self:rebuildModel()
    return self
end

function MPTUI:getEntryStatus(entry)
    local status = entry.status or {}
    if status.duplicateUniqueId or status.duplicateUniqueIdIdentity
        or status.missingMod or status.missingXml or status.invalidFenceSegments then
        return "error", "ERROR"
    end
    if status.missingUniqueId then
        return "warning", "MISSING ID"
    end
    if not status.previewLoaded then
        return "warning", "NOT LOADED"
    end
    return "ready", "READY"
end

function MPTUI:matchesFilter(entry)
    if self.sourceFilter == "all" then
        return true
    elseif self.sourceFilter == "fences" then
        return entry.isFence or entry.hasHusbandryFence
    elseif self.sourceFilter == "basegame" or self.sourceFilter == "map" then
        return entry.sourceType == self.sourceFilter
    end
    return entry.sourceType == "mod" and entry.modName == self.sourceFilter
end

function MPTUI:rebuildModel()
    self.sources = {
        {key = "all", label = "All"},
        {key = "basegame", label = "Basegame"},
        {key = "map", label = "Map"},
        {key = "fences", label = "Fences"}
    }
    for _, modName in ipairs(self.toolkit.modNames or {}) do
        table.insert(self.sources, {key = modName, label = modName})
    end

    self.visibleEntries = {}
    for _, entry in ipairs(self.toolkit.placeablesCache or {}) do
        if self:matchesFilter(entry) then
            table.insert(self.visibleEntries, entry)
        end
    end
end

function MPTUI:setFilter(filterKey)
    self.sourceFilter = filterKey or "all"
    self:rebuildModel()
end

function MPTUI:getSummary()
    local previews = 0
    local errors = 0
    local warnings = 0
    for _, entry in ipairs(self.toolkit.placeablesCache or {}) do
        local severity = self:getEntryStatus(entry)
        if entry.status ~= nil and entry.status.previewLoaded then previews = previews + 1 end
        if severity == "error" then errors = errors + 1 end
        if severity == "warning" then warnings = warnings + 1 end
    end
    return string.format("Status: %d entries | %d previews | %d errors | %d warnings", #(self.toolkit.placeablesCache or {}), previews, errors, warnings)
end

function MPTUI:getSourceListTitle()
    return string.format("Sources (%d)", #self.sources)
end

function MPTUI:getPlaceableListTitle()
    return string.format("Placeables (%d / %d)", #self.visibleEntries, #(self.toolkit.placeablesCache or {}))
end

local function getDisplayFilename(entry)
    local filename = entry.filename
    if isBlank(filename) and entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
        filename = getUserAttribute(entry.sceneNode, "xmlFilename")
    end
    if isBlank(filename) then filename = "-" end
    return filename
end

function MPTUI:formatEntry(entry)
    local _, statusLabel = self:getEntryStatus(entry)
    local filename = getDisplayFilename(entry)
    local name = M79Utils.getPlaceableDisplayName(entry)
    local entryType = entry.isFence and "FENCE"
        or (entry.hasHusbandryFence and "STALL"
        or (entry.isRiceField and "RICE FIELD"
        or (entry.isPreplaced and "PREPLACED" or "PLACEABLE")))
    return string.format("[%03d] [%s] %-10s | %s | %s", tonumber(entry.index) or 0, entryType, statusLabel, name, tostring(filename))
end

function MPTUI:matchesRestoreTarget(entry, uniqueId, runtimeKey)
    if entry == nil then
        return false
    end
    if not isBlank(uniqueId) then
        return entry.uniqueId == uniqueId
    end
    return not isBlank(runtimeKey) and entry.runtimeKey == runtimeKey
end

local function updateEntryItemAppearance(self, item, entry)
    self.placeableList:setItemText(item, self:formatEntry(entry))
    local severity = self:getEntryStatus(entry)
    if entry.isFence and severity == "ready" then
        setFenceItemBackgroundColor(self.placeableList, item)
    else
        setStatusItemBackgroundColor(self.placeableList, item, severity)
    end
end

local clearFenceChildMappings
clearFenceChildMappings = function(self, item)
    local itemKey = tostring(item)
    for childIndex = self.placeableList:getNumOfChildItems(item) - 1, 0, -1 do
        clearFenceChildMappings(self, self.placeableList:getChildItemAt(item, childIndex))
    end
    local point = self.itemToFencePoint[itemKey]
    if point ~= nil then
        self.fencePointItems[getFencePointItemKey(point.runtimeKey, point.index)] = nil
    end
    local gate = self.itemToFenceGate[itemKey]
    if gate ~= nil then
        self.fenceGateItems[getFenceGateItemKey(gate.runtimeKey, gate.segmentIndex)] = nil
    end
    local seriesEntry = self.itemToFenceSeries ~= nil and self.itemToFenceSeries[itemKey] or nil
    if seriesEntry ~= nil then
        self.fenceSeriesItems[getFenceSeriesItemKey(seriesEntry.runtimeKey, seriesEntry.index)] = nil
    end
    self.itemToEntry[itemKey] = nil
    self.itemToFencePoint[itemKey] = nil
    self.itemToFenceGate[itemKey] = nil
    if self.fenceItemParents ~= nil then self.fenceItemParents[itemKey] = nil end
    if self.itemToFenceSeries ~= nil then self.itemToFenceSeries[itemKey] = nil end
end

-- UITree has no arbitrary scroll offset API. Keep the native rows when their
-- ordering, parentage and labels match, even if the preview nodes were replaced.
local function fenceLayout(entry)
    local points = entry.isFence and entry.fenceControlPoints or entry.husbandryFenceControlPoints
    if not points then return nil end
    local layout = {entry.isFence and "fence" or "stall"}
    for _, series in ipairs(points.series or {}) do
        layout[#layout + 1] = "s" .. series.index .. (series.closed and "c" or "o")
    end
    for _, point in ipairs(points) do
        local gate = point.gateSegmentIndex and resolveFenceGateNode(point)
        local row = gate and ("g" .. point.gateSegmentIndex)
            or ("p" .. tostring(point.runtimeKey) .. ":" .. point.index .. ":" .. point.name .. (point.editable and "+" or "-"))
        layout[#layout + 1] = (point.seriesIndex or 0) .. ":" .. row
    end
    return table.concat(layout, "|")
end

local function reuseFenceItems(self, entry)
    local key = entry.runtimeKey
    local previous = self.fenceLayouts and self.fenceLayouts[key]
    if not previous or previous ~= fenceLayout(entry) then return false end
    local points = entry.isFence and entry.fenceControlPoints or entry.husbandryFenceControlPoints
    local parent = self.fencePointParents[key]
    if parent then self.itemToEntry[tostring(parent)] = entry end
    for _, series in ipairs(points.series or {}) do
        local id = tostring(self.fenceSeriesItems[getFenceSeriesItemKey(key, series.index)])
        local mapped = self.itemToFenceSeries[id]
        mapped.key, mapped.node = series.key, series.node
        self.itemToEntry[id] = entry
    end
    for _, point in ipairs(points) do
        local gate = point.gateSegmentIndex and resolveFenceGateNode(point)
        local id
        if gate then
            id = tostring(self.fenceGateItems[getFenceGateItemKey(key, point.gateSegmentIndex)])
            self.itemToFenceGate[id].node = gate
        else
            id = tostring(self.fencePointItems[getFencePointItemKey(point.runtimeKey, point.index)])
            self.itemToFencePoint[id] = point
        end
        self.itemToEntry[id] = entry
    end
    return true
end

local function appendFenceItems(self, entry, itemId, restore)
    self.fenceLayouts = self.fenceLayouts or {}
    self.fenceLayouts[entry.runtimeKey] = fenceLayout(entry)
    self.itemToFenceSeries = self.itemToFenceSeries or {}
    self.fenceSeriesItems = self.fenceSeriesItems or {}
    self.fenceItemParents = self.fenceItemParents or {}
    local pointParent = itemId
    if entry.hasHusbandryFence and entry.husbandryFenceControlPoints ~= nil then
        pointParent = self.placeableList:appendItem("Fence", itemId)
        self.fenceItemParents[tostring(pointParent)] = itemId
        self.itemToEntry[tostring(pointParent)] = entry
        setFenceItemBackgroundColor(self.placeableList, pointParent)
    end
    if entry.isFence or pointParent ~= itemId then
        self.fencePointParents[entry.runtimeKey] = pointParent
    end
    local points = entry.isFence and entry.fenceControlPoints or entry.husbandryFenceControlPoints
    local itemToRestore = nil
    local seriesParents = {}
    for _, seriesEntry in ipairs(points ~= nil and points.series or {}) do
        local seriesLabel = string.format(
            "Zaunabs. %03d%s",
            seriesEntry.index,
            seriesEntry.closed and " (geschlossen)" or ""
        )
        local seriesItem = self.placeableList:appendItem(seriesLabel, pointParent)
        local mappedSeries = {
            runtimeKey = entry.runtimeKey,
            index = seriesEntry.index,
            key = seriesEntry.key,
            node = seriesEntry.node
        }
        self.itemToEntry[tostring(seriesItem)] = entry
        self.itemToFencePoint[tostring(seriesItem)] = nil
        self.itemToFenceGate[tostring(seriesItem)] = nil
        self.itemToFenceSeries[tostring(seriesItem)] = mappedSeries
        self.fenceSeriesItems[getFenceSeriesItemKey(entry.runtimeKey, seriesEntry.index)] = seriesItem
        self.fenceItemParents[tostring(seriesItem)] = pointParent
        seriesParents[seriesEntry.index] = seriesItem
        setFenceItemBackgroundColor(self.placeableList, seriesItem)
        if restore ~= nil and restore.entry
            and entry.runtimeKey == restore.seriesRuntimeKey
            and seriesEntry.index == restore.seriesIndex then
            itemToRestore = seriesItem
        end
    end
    for _, point in ipairs(points or {}) do
        local itemParent = seriesParents[point.seriesIndex] or pointParent
        local gateNode = point.gateSegmentIndex ~= nil and resolveFenceGateNode(point) or nil
        if gateNode ~= nil then
            local gateKey = getFenceGateItemKey(entry.runtimeKey, point.gateSegmentIndex)
            if self.fenceGateItems[gateKey] == nil then
                local gateItem = self.placeableList:appendItem(string.format("gate_%03d", point.gateSegmentIndex), itemParent)
                local gate = {
                    runtimeKey = entry.runtimeKey,
                    segmentIndex = point.gateSegmentIndex,
                    node = gateNode
                }
                self.itemToEntry[tostring(gateItem)] = entry
                self.itemToFencePoint[tostring(gateItem)] = nil
                self.itemToFenceSeries[tostring(gateItem)] = nil
                self.itemToFenceGate[tostring(gateItem)] = gate
                self.fenceGateItems[gateKey] = gateItem
                self.fenceItemParents[tostring(gateItem)] = itemParent
                setFenceItemBackgroundColor(self.placeableList, gateItem)
                if restore ~= nil
                    and restore.entry
                    and entry.runtimeKey == restore.gateRuntimeKey
                    and point.gateSegmentIndex == restore.gateSegmentIndex then
                    itemToRestore = gateItem
                end
            end
        else
            local label = point.editable and point.name or (point.name .. " [LOCKED]")
            local pointItem = self.placeableList:appendItem(label, itemParent)
            self.itemToEntry[tostring(pointItem)] = entry
            self.itemToFenceGate[tostring(pointItem)] = nil
            self.itemToFenceSeries[tostring(pointItem)] = nil
            self.itemToFencePoint[tostring(pointItem)] = point
            self.fencePointItems[getFencePointItemKey(point.runtimeKey, point.index)] = pointItem
            self.fenceItemParents[tostring(pointItem)] = itemParent
            setFenceItemBackgroundColor(self.placeableList, pointItem)
            if restore ~= nil
                and restore.entry
                and not isBlank(restore.pointRuntimeKey)
                and point.runtimeKey == restore.pointRuntimeKey
                and point.index == restore.pointIndex then
                itemToRestore = pointItem
            end
        end
    end
    for _, seriesItem in pairs(seriesParents) do
        self.placeableList:collapseItem(seriesItem)
    end
    return pointParent, itemToRestore
end

function MPTUI:refreshEntry(entry, rebuildFenceItems, modelIsCurrent, deferLabels, collapseFenceRoot)
    if entry == nil or self.placeableList == nil then return false end
    self.fencePointParents = self.fencePointParents or {}
    self.fenceRootItems = self.fenceRootItems or {}
    if not modelIsCurrent then self:rebuildModel() end
    local itemId = self.entryRootItems ~= nil and self.entryRootItems[entry.runtimeKey] or nil
    if itemId == nil or not self:matchesFilter(entry) then return false end

    local restoreEntry = self.selectedRuntimeKey == entry.runtimeKey
    local restore = {
        entry = restoreEntry,
        pointRuntimeKey = self.selectedFencePointRuntimeKey,
        pointIndex = self.selectedFencePointIndex,
        gateRuntimeKey = self.selectedFenceGateRuntimeKey,
        gateSegmentIndex = self.selectedFenceGateSegmentIndex,
        seriesRuntimeKey = self.selectedFenceSeriesRuntimeKey,
        seriesIndex = self.selectedFenceSeriesIndex
    }
    local itemToRestore = nil

    self.rebuildingWidgets = true
    self.itemToEntry[tostring(itemId)] = entry
    updateEntryItemAppearance(self, itemId, entry)
    if rebuildFenceItems and (collapseFenceRoot or not reuseFenceItems(self, entry)) then
        itemToRestore = restoreEntry and itemId or nil
        local pointParent = self.fencePointParents[entry.runtimeKey]
        if pointParent == itemId then
            for childIndex = self.placeableList:getNumOfChildItems(itemId) - 1, 0, -1 do
                local childItem = self.placeableList:getChildItemAt(itemId, childIndex)
                clearFenceChildMappings(self, childItem)
                self.placeableList:removeItem(childItem)
            end
        elseif pointParent ~= nil then
            clearFenceChildMappings(self, pointParent)
            self.placeableList:removeItem(pointParent)
        end
        self.fencePointParents[entry.runtimeKey] = nil
        local pointParent, restoredFenceItem = appendFenceItems(self, entry, itemId, restore)
        if entry.isFence or entry.hasHusbandryFence then
            local collapseItem = entry.hasHusbandryFence and itemId or pointParent
            self.fenceRootItems[entry.runtimeKey] = collapseItem
            if collapseFenceRoot and collapseItem ~= nil then
                -- UITree expands a parent when children are appended. Restore
                -- the intended initial state before a selected child opens its
                -- own parent path below.
                self.placeableList:collapseItem(collapseItem)
            end
        end
        if restoredFenceItem ~= nil then itemToRestore = restoredFenceItem end
    end
    if itemToRestore ~= nil then
        local parentItem = self.fenceItemParents ~= nil and self.fenceItemParents[tostring(itemToRestore)] or nil
        while parentItem ~= nil do
            self.placeableList:expandItem(parentItem)
            parentItem = self.fenceItemParents[tostring(parentItem)]
        end
        self.placeableList:setSelectedItem(itemToRestore)
    end
    if not deferLabels then
        if self.statusLabel ~= nil then self.statusLabel:setText(self:getSummary()) end
        if self.placeableListLabel ~= nil then self.placeableListLabel:setText(self:getPlaceableListTitle()) end
    end
    self.rebuildingWidgets = false
    if restoreEntry then self:refreshDetails() end
    return true
end

function MPTUI:appendEntry(entry)
    if entry == nil or self.placeableList == nil or entry.isPreplaced then return false end
    if self.entryRootItems ~= nil and self.entryRootItems[entry.runtimeKey] ~= nil then
        return self:refreshEntry(entry, entry.isFence or entry.hasHusbandryFence)
    end

    self:rebuildModel()
    if not self:matchesFilter(entry) then return false end
    self.rebuildingWidgets = true
    self.itemToEntry = self.itemToEntry or {}
    self.itemToFencePoint = self.itemToFencePoint or {}
    self.fencePointItems = self.fencePointItems or {}
    self.itemToFenceGate = self.itemToFenceGate or {}
    self.fenceGateItems = self.fenceGateItems or {}
    self.itemToFenceSeries = self.itemToFenceSeries or {}
    self.fenceSeriesItems = self.fenceSeriesItems or {}
    self.fenceItemParents = self.fenceItemParents or {}
    self.entryRootItems = self.entryRootItems or {}
    self.fenceRootItems = self.fenceRootItems or {}
    self.fencePointParents = self.fencePointParents or {}

    local root = self.placeableList:getRootItem()
    local itemId = self.placeableList:appendItem(self:formatEntry(entry), root)
    self.itemToEntry[tostring(itemId)] = entry
    self.entryRootItems[entry.runtimeKey] = itemId
    updateEntryItemAppearance(self, itemId, entry)
    local pointParent, restoredFenceItem = appendFenceItems(self, entry, itemId, {
        entry = self.selectedRuntimeKey == entry.runtimeKey,
        pointRuntimeKey = self.selectedFencePointRuntimeKey,
        pointIndex = self.selectedFencePointIndex,
        gateRuntimeKey = self.selectedFenceGateRuntimeKey,
        gateSegmentIndex = self.selectedFenceGateSegmentIndex,
        seriesRuntimeKey = self.selectedFenceSeriesRuntimeKey,
        seriesIndex = self.selectedFenceSeriesIndex
    })
    if entry.isFence or entry.hasHusbandryFence then
        local collapseItem = entry.hasHusbandryFence and itemId or pointParent
        self.fenceRootItems[entry.runtimeKey] = collapseItem
        self.placeableList:collapseItem(collapseItem)
    end
    if restoredFenceItem ~= nil then
        local parentItem = self.fenceItemParents[tostring(restoredFenceItem)]
        while parentItem ~= nil do
            self.placeableList:expandItem(parentItem)
            parentItem = self.fenceItemParents[tostring(parentItem)]
        end
        self.placeableList:setSelectedItem(restoredFenceItem)
    elseif self.selectedRuntimeKey == entry.runtimeKey then
        self.placeableList:setSelectedItem(itemId)
    end
    if self.statusLabel ~= nil then self.statusLabel:setText(self:getSummary()) end
    if self.placeableListLabel ~= nil then self.placeableListLabel:setText(self:getPlaceableListTitle()) end
    self.rebuildingWidgets = false
    return true
end

function MPTUI:refreshAllEntries(rebuildFenceItems, collapseFenceRoots)
    self:rebuildModel()
    for _, entry in ipairs(self.visibleEntries) do
        if not self:refreshEntry(
            entry,
            rebuildFenceItems and (entry.isFence or entry.hasHusbandryFence),
            true,
            true,
            collapseFenceRoots
        ) then
            return false
        end
    end
    if self.statusLabel ~= nil then self.statusLabel:setText(self:getSummary()) end
    if self.placeableListLabel ~= nil then self.placeableListLabel:setText(self:getPlaceableListTitle()) end
    return true
end

function MPTUI:refreshWidgets(refreshSources, suppressSelectionChange)
    self.rebuildingWidgets = true
    self:rebuildModel()
    local itemToRestore = nil
    local placeableUniqueIdToRestore = self.placeableUniqueIdToRestore
    local placeableRuntimeKeyToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedRuntimeKey or nil
    local fencePointRuntimeKeyToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFencePointRuntimeKey or nil
    local fencePointIndexToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFencePointIndex or nil
    local fenceGateRuntimeKeyToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFenceGateRuntimeKey or nil
    local fenceGateSegmentIndexToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFenceGateSegmentIndex or nil
    local fenceSeriesRuntimeKeyToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFenceSeriesRuntimeKey or nil
    local fenceSeriesIndexToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedFenceSeriesIndex or nil
    if refreshSources ~= false and self.sourceList ~= nil then
        self.sourceList:clear()
        for index, source in ipairs(self.sources) do
            self.sourceList:appendItem(source.label)
            if source.key == self.sourceFilter then self.sourceList:setSelectedItem(index - 1) end
        end
    end
    if self.placeableList ~= nil then
        local root = self.placeableList:getRootItem()
        while self.placeableList:getNumOfChildItems(root) > 0 do
            self.placeableList:removeItem(self.placeableList:getChildItemAt(root, 0))
        end
        self.foldStates = {}
        self.itemToEntry = {}
        self.itemToFencePoint = {}
        self.fencePointItems = {}
        self.itemToFenceGate = {}
        self.fenceGateItems = {}
        self.itemToFenceSeries = {}
        self.fenceSeriesItems = {}
        self.fenceItemParents = {}
        self.itemToParentNode = {}
        self.entryRootItems = {}
        self.fenceRootItems = {}
        self.fencePointParents = {}
        self.fenceLayouts = {}
        self.parentNodeItems = {}
        for _, entry in ipairs(self.visibleEntries) do
            local itemParent = root
            if entry.isPreplaced and entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
                local parentNode = getParent(entry.sceneNode)
                if parentNode ~= nil and parentNode ~= 0 and entityExists(parentNode) then
                    local parentKey = tostring(parentNode)
                    itemParent = self.parentNodeItems[parentKey]
                    if itemParent == nil then
                        local parentName = getName(parentNode)
                        if isBlank(parentName) then parentName = "Scenegraph Parent " .. parentKey end
                        itemParent = self.placeableList:appendItem(parentName, root)
                        self.parentNodeItems[parentKey] = itemParent
                        self.itemToParentNode[tostring(itemParent)] = parentNode
                    end
                end
            end

            local itemId = self.placeableList:appendItem(self:formatEntry(entry), itemParent)
            self.itemToEntry[tostring(itemId)] = entry
            self.entryRootItems[entry.runtimeKey] = itemId
            local restoreEntry = self:matchesRestoreTarget(entry, placeableUniqueIdToRestore, placeableRuntimeKeyToRestore)
            if restoreEntry then
                itemToRestore = itemId
            end
            updateEntryItemAppearance(self, itemId, entry)
            local pointParent, restoredFenceItem = appendFenceItems(self, entry, itemId, {
                entry = restoreEntry,
                pointRuntimeKey = fencePointRuntimeKeyToRestore,
                pointIndex = fencePointIndexToRestore,
                gateRuntimeKey = fenceGateRuntimeKeyToRestore,
                gateSegmentIndex = fenceGateSegmentIndexToRestore,
                seriesRuntimeKey = fenceSeriesRuntimeKeyToRestore,
                seriesIndex = fenceSeriesIndexToRestore
            })
            if restoredFenceItem ~= nil then itemToRestore = restoredFenceItem end
            if entry.isFence or entry.hasHusbandryFence then
                local collapseItem = entry.hasHusbandryFence and itemId or pointParent
                self.fenceRootItems[entry.runtimeKey] = collapseItem
                self.placeableList:collapseItem(collapseItem)
            end
        end
        if itemToRestore ~= nil then
            self.placeableList:setSelectedItem(itemToRestore)
        else
            self.placeableList:scrollToTop()
        end
    end
    if self.statusLabel ~= nil then self.statusLabel:setText(self:getSummary()) end
    if self.sourceListLabel ~= nil then self.sourceListLabel:setText(self:getSourceListTitle()) end
    if self.placeableListLabel ~= nil then self.placeableListLabel:setText(self:getPlaceableListTitle()) end
    self.rebuildingWidgets = false
    self.placeableUniqueIdToRestore = nil
    self:refreshDetails()
    if itemToRestore ~= nil and not suppressSelectionChange then
        self:onPlaceableChanged()
    end
end

function MPTUI:selectFromScenegraph(runtimeKey, fencePointRuntimeKey, fencePointIndex, parentNode, fenceGateSegmentIndex, fenceSeriesIndex)
    local itemToSelect = nil
    local entry = not isBlank(runtimeKey) and self.toolkit.placeablesByRuntimeKey[runtimeKey] or nil

    if parentNode ~= nil then
        itemToSelect = self.parentNodeItems ~= nil and self.parentNodeItems[tostring(parentNode)] or nil
        if itemToSelect == nil then
            for _, candidate in ipairs(self.toolkit.placeablesCache or {}) do
                if candidate.isPreplaced
                    and candidate.sceneNode ~= nil
                    and entityExists(candidate.sceneNode)
                    and getParent(candidate.sceneNode) == parentNode then
                    self.sourceFilter = "all"
                    self:refreshWidgets(true, true)
                    itemToSelect = self.parentNodeItems ~= nil and self.parentNodeItems[tostring(parentNode)] or nil
                    break
                end
            end
        end
    elseif entry ~= nil then
        if not self:matchesFilter(entry) then
            self.sourceFilter = "all"
            self.selectedRuntimeKey = runtimeKey
            self.selectedFencePointRuntimeKey = fencePointRuntimeKey
            self.selectedFencePointIndex = fencePointIndex
            self.selectedFenceGateRuntimeKey = fenceGateSegmentIndex ~= nil and runtimeKey or nil
            self.selectedFenceGateSegmentIndex = fenceGateSegmentIndex
            self.selectedFenceSeriesRuntimeKey = fenceSeriesIndex ~= nil and runtimeKey or nil
            self.selectedFenceSeriesIndex = fenceSeriesIndex
            self:refreshWidgets(true, true)
        end

        if fenceSeriesIndex ~= nil then
            itemToSelect = self.fenceSeriesItems ~= nil
                and self.fenceSeriesItems[getFenceSeriesItemKey(runtimeKey, fenceSeriesIndex)]
                or nil
        elseif fenceGateSegmentIndex ~= nil then
            itemToSelect = self.fenceGateItems ~= nil
                and self.fenceGateItems[getFenceGateItemKey(runtimeKey, fenceGateSegmentIndex)]
                or nil
        elseif not isBlank(fencePointRuntimeKey) then
            itemToSelect = self.fencePointItems ~= nil
                and self.fencePointItems[getFencePointItemKey(fencePointRuntimeKey, fencePointIndex)]
                or nil
        else
            itemToSelect = self.entryRootItems ~= nil and self.entryRootItems[runtimeKey] or nil
        end
    end

    if itemToSelect == nil or self.placeableList == nil then
        return false
    end

    self.rebuildingWidgets = true
    local parentItem = self.fenceItemParents ~= nil and self.fenceItemParents[tostring(itemToSelect)] or nil
    while parentItem ~= nil do
        self.placeableList:expandItem(parentItem)
        parentItem = self.fenceItemParents[tostring(parentItem)]
    end
    self.placeableList:setSelectedItem(itemToSelect)
    self.rebuildingWidgets = false

    self.selectedUniqueId = entry ~= nil and entry.uniqueId or nil
    self.selectedRuntimeKey = entry ~= nil and entry.runtimeKey or nil
    self.selectedFencePointRuntimeKey = fencePointRuntimeKey
    self.selectedFencePointIndex = fencePointIndex
    self.selectedFenceGateRuntimeKey = fenceGateSegmentIndex ~= nil and runtimeKey or nil
    self.selectedFenceGateSegmentIndex = fenceGateSegmentIndex
    self.selectedFenceSeriesRuntimeKey = fenceSeriesIndex ~= nil and runtimeKey or nil
    self.selectedFenceSeriesIndex = fenceSeriesIndex
    self.toolkit.selectedPlaceableUniqueId = self.selectedUniqueId
    self.toolkit.selectedPlaceableRuntimeKey = self.selectedRuntimeKey
    local selectedNode = nil
    if entry ~= nil then
        if entry.isPreplaced then
            selectedNode = entry.sceneNode
        elseif self.toolkit.previewNodesByRuntimeKey ~= nil then
            selectedNode = self.toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        end
    end
    self:updateOptionalBooleanControls(entry, selectedNode)
    self:refreshDetails()
    return true
end

function MPTUI:refreshFenceNodeReferences(entry, auxiliary)
    if entry == nil then return 0 end
    local refreshed = 0
    local visitedSegments = {}
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    for _, point in ipairs(points or {}) do
        if point.gateSegmentIndex ~= nil then
            local gateNode = resolveFenceGateNode(point)
            if gateNode ~= nil then point.gateNode = gateNode end
            if not visitedSegments[point.gateSegmentIndex] then
                visitedSegments[point.gateSegmentIndex] = true
                local itemId = self.fenceGateItems ~= nil
                    and self.fenceGateItems[getFenceGateItemKey(entry.runtimeKey, point.gateSegmentIndex)]
                    or nil
                local gate = itemId ~= nil and self.itemToFenceGate[tostring(itemId)] or nil
                if gate ~= nil and gateNode ~= nil then
                    gate.node = gateNode
                    refreshed = refreshed + 1
                end
            end
        end
    end
    return refreshed
end

function MPTUI:selectPlaceableByUniqueId(uniqueId)
    if isBlank(uniqueId) then
        return false
    end
    self.sourceFilter = "all"
    self.placeableUniqueIdToRestore = uniqueId
    self:refreshWidgets(true)
    return self.selectedUniqueId == uniqueId
end

function MPTUI:onSourceChanged()
    if self.rebuildingWidgets then return end
    local index = self.sourceList:getSelectedItem()
    local source = index ~= nil and self.sources[index + 1] or nil
    self:setFilter(source ~= nil and source.key or "all")
    self:refreshWidgets(false)
end

function MPTUI:onPlaceableChanged()
    if self.rebuildingWidgets then return end
    local itemId = self.placeableList:getSelectedItem()
    local entry = itemId ~= nil and self.itemToEntry[tostring(itemId)] or nil
    local fencePoint = itemId ~= nil and self.itemToFencePoint[tostring(itemId)] or nil
    local fenceGate = itemId ~= nil and self.itemToFenceGate[tostring(itemId)] or nil
    local fenceSeries = itemId ~= nil and self.itemToFenceSeries ~= nil and self.itemToFenceSeries[tostring(itemId)] or nil
    local parentNode = itemId ~= nil and self.itemToParentNode[tostring(itemId)] or nil
    self.selectedUniqueId = entry ~= nil and entry.uniqueId or nil
    self.selectedRuntimeKey = entry ~= nil and entry.runtimeKey or nil
    self.toolkit.selectedPlaceableUniqueId = self.selectedUniqueId
    self.toolkit.selectedPlaceableRuntimeKey = self.selectedRuntimeKey
    local selectedNode = nil
    if parentNode ~= nil and entityExists(parentNode) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectScenegraphNodeFromUI(parentNode)
        selectedNode = parentNode
    elseif fenceSeries ~= nil and fenceSeries.node ~= nil and entityExists(fenceSeries.node) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = fenceSeries.runtimeKey
        self.selectedFenceSeriesIndex = fenceSeries.index
        self.toolkit:selectScenegraphNodeFromUI(fenceSeries.node, true)
        selectedNode = fenceSeries.node
        self.toolkit:setUIStatus("Zaunabschnitt ausgewählt: " .. string.format("fenceSeries_%03d", fenceSeries.index))
    elseif fenceGate ~= nil and fenceGate.node ~= nil and entityExists(fenceGate.node) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = fenceGate.runtimeKey
        self.selectedFenceGateSegmentIndex = fenceGate.segmentIndex
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectScenegraphNodeFromUI(fenceGate.node, true)
        selectedNode = fenceGate.node
        self.toolkit:setUIStatus("Fence gate selected: " .. string.format("gate_%03d", fenceGate.segmentIndex))
    elseif fencePoint ~= nil and fencePoint.node ~= nil and entityExists(fencePoint.node) then
        self.selectedFencePointRuntimeKey = fencePoint.runtimeKey
        self.selectedFencePointIndex = fencePoint.index
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectScenegraphNodeFromUI(fencePoint.node, true)
        selectedNode = fencePoint.node
        self.toolkit:setUIStatus(fencePoint.editable and ("Fence point selected: " .. fencePoint.name) or ("Locked fence point selected: " .. fencePoint.name))
    elseif not isBlank(self.selectedRuntimeKey) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectPlaceableFromUI(self.selectedRuntimeKey)
        selectedNode = self.toolkit.previewNodesByRuntimeKey ~= nil
            and self.toolkit.previewNodesByRuntimeKey[self.selectedRuntimeKey]
            or nil
    end
    self:updateFenceCoordinates(selectedNode)
    local attributeNode = nil
    if entry ~= nil then
        if entry.isPreplaced then
            attributeNode = entry.sceneNode
        elseif self.toolkit.previewNodesByRuntimeKey ~= nil then
            attributeNode = self.toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        end
    end
    self:updateOptionalBooleanControls(entry, attributeNode)
    self:refreshDetails()
    self.toolkit:jumpCameraToNodeIfEnabled(selectedNode)
end

function MPTUI:updateOptionalBooleanControl(field, checkbox, entry, node)
    if checkbox == nil then
        return
    end
    local value = false
    if entry ~= nil and node ~= nil and node ~= 0 and entityExists(node) then
        local userAttributeName = MPTPlaceableMetadata.getScenegraphUserAttributeName(
            field,
            entry.isPreplaced
        )
        local userValue = getUserAttribute(node, userAttributeName)
        if userValue ~= nil then
            value = M79Utils.toBool(userValue)
        end
    end
    checkbox:setValue(value)
end

function MPTUI:getSelectedOptionalBooleanAttribute()
    local selectedIndex = self.optionalBooleanAttributeChoice ~= nil
        and tonumber(self.optionalBooleanAttributeChoice:getValue())
        or 1
    return MPTUI.OPTIONAL_BOOLEAN_ATTRIBUTES[selectedIndex] or MPTUI.OPTIONAL_BOOLEAN_ATTRIBUTES[1]
end

function MPTUI:getSelectedEntryAndAttributeNode()
    local entry = self.toolkit.placeablesByRuntimeKey ~= nil
        and self.toolkit.placeablesByRuntimeKey[self.selectedRuntimeKey]
        or nil
    local node = nil
    if entry ~= nil then
        if entry.isPreplaced then
            node = entry.sceneNode
        elseif self.toolkit.previewNodesByRuntimeKey ~= nil then
            node = self.toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
        end
    end
    return entry, node
end

function MPTUI:refreshOptionalBooleanEditor()
    local entry, node = self:getSelectedEntryAndAttributeNode()
    self:updateOptionalBooleanControls(entry, node)
end

function MPTUI:updateOptionalBooleanControls(entry, node)
    if self.optionalBooleanValueCheckbox ~= nil then
        local attribute = self:getSelectedOptionalBooleanAttribute()
        self:updateOptionalBooleanControl(attribute.field, self.optionalBooleanValueCheckbox, entry, node)
        return
    end
    self:updateOptionalBooleanControl(
        "boughtWithFarmlandOverwrite",
        self.boughtWithFarmlandOverwriteCheckbox,
        entry,
        node
    )
    self:updateOptionalBooleanControl(
        "canBeDeletedOverwrite",
        self.canBeDeletedOverwriteCheckbox,
        entry,
        node
    )
end

local function setCoordinateValues(fields, position)
    position = position or ""
    if fields.position == position then return end
    local x, y, z = position:match("^%s*(%S+)%s+(%S+)%s+(%S+)%s*$")
    fields.values = {vector = position, x = x or "", y = y or "", z = z or ""}
    for key, value in pairs(fields.values) do fields[key]:setValue(value) end
    fields.position = position
end

-- Cache only the selection keys, so a model replacement cannot leave stale point references.
-- Never infer XML coordinates from a terrain-projected node or its local transform.
function MPTUI:updateFenceCoordinates(node)
    if self.activeToolbarTab ~= "fence" or self.pointFields == nil then return end
    local selection = self.coordinateSelection
    if selection == nil or selection.node ~= node then
        selection = {node = node}
        self.coordinateSelection = selection
        if node ~= nil and node ~= 0 and entityExists(node) then
            local key, pointKey, index, gate = self.toolkit:getToolkitSelectionTarget(node)
            if index or gate then
                selection.key = key
                selection.index = tonumber(index)
                selection.gate = tonumber(gate)
                selection.auxiliary = pointKey and MPTPreviewManager.isHusbandryFenceRuntimeKey(pointKey)
            end
        end
    end
    local entry = selection.key and self.toolkit.placeablesByRuntimeKey[selection.key]
    local point, gate
    if entry and selection.gate then
        -- A shared post may be offset from the actual gate end by a millimetre.
        local segments = entry.isFence and entry.fenceSegments or entry.husbandryFenceSegments
        gate = segments and segments[selection.gate]
    elseif entry then
        local points = selection.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
        point = points and points[selection.index]
    end
    setCoordinateValues(self.pointFields, gate and gate.start or point and point.position)
    setCoordinateValues(self.gateEndFields, gate and gate["end"])
end

local function createCoordinateFields(parent, title)
    UILabel.new(parent, title, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, 24, BorderDirection.TOP, 6)
    local fields = {}
    for _, key in ipairs({"vector", "x", "y", "z"}) do
        local row = UIColumnLayoutSizer.new()
        UIPanel.new(parent, row, -1, -1, -1, 25, BorderDirection.BOTTOM, 2)
        local label = key == "vector" and "XYZ" or key:upper()
        UILabel.new(row, label, false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, 32, -1, BorderDirection.RIGHT, 3)
        -- GE disables selection in native read-only fields. Keep the text selectable
        -- and restore any edit immediately without ever writing to the point model.
        local field = UITextArea.new(row, "", TextAlignment.LEFT, false, false, -1, -1, 150, -1, BorderDirection.NONE, 0, 1)
        fields[key] = field
        field:setOnChangeCallback(function()
            local value = fields.values and fields.values[key] or ""
            if field:getValue() ~= value then field:setValue(value) end
        end)
    end
    return fields
end

function MPTUI:setToolbarTab(tabKey, persist)
    local normalizedTab = MPTUI.normalizeToolbarTab(tabKey)
    self.activeToolbarTab = normalizedTab
    for _, tab in ipairs(MPTUI.TOOLBAR_TABS) do
        local active = tab.key == normalizedTab
        local panel = self.toolbarTabPanels ~= nil and self.toolbarTabPanels[tab.key] or nil
        if panel ~= nil then panel:setVisible(active) end
        local button = self.toolbarTabButtons ~= nil and self.toolbarTabButtons[tab.key] or nil
        if button ~= nil then
            local color = active and tab.color or MPTUI.TOOLBAR_TAB_INACTIVE_COLOR
            button:setBackgroundColor(color[1], color[2], color[3], 1)
        end
    end
    if self.toolkit.settings ~= nil then
        self.toolkit.settings.toolbarTab = normalizedTab
    end
    if persist and self.pointFields then
        self:updateFenceCoordinates(getNumSelected() == 1 and getSelection(0) or nil)
    end
    if persist and self.toolkit.saveSettings ~= nil then
        self.toolkit:saveSettings()
    end
    local window = self.toolkit.window
    if window ~= nil and window:isVisible(true) then
        -- Refresh newly visible controls without fitting back to the startup size.
        window:refresh()
    end
    return normalizedTab
end

local choices = {"Not set", "No (false)", "Yes (true)"}
-- GE 10.0.14 takes a zero-based default but returns a one-based selection.
local indices = {unset = 0, ["false"] = 1, ["true"] = 2}

local function detailRoot(ui)
    local item = ui.placeableList:getSelectedItem()
    local entry = ui.itemToEntry and ui.itemToEntry[tostring(item)]
    if entry and ui.entryRootItems[entry.runtimeKey] == item and ui.selectedRuntimeKey == entry.runtimeKey then
        return entry
    end
end

local function editableRoot(ui, entry, draft)
    local t = ui.toolkit
    if t.detailPending then return nil, "XML saved, editor sync pending" end
    if t.previewLoadTask or t.rebuildingPreviews then return nil, "Loading previews" end
    local node, reason = MPTPlaceableDetail.target(t, entry, draft)
    if not node then return nil, reason end
    if detailRoot(ui) ~= entry or getNumSelected() ~= 1 or getSelection(0) ~= node then
        return nil, "Select one matching placeable root"
    end
    return node
end

function MPTUI:refreshDetails()
    local panel = self.detailPanel
    if not panel or self.fillingDetails then return end
    local t, entry = self.toolkit, detailRoot(self)
    local draft = entry and t.detailDrafts[entry.uniqueId]
    local node, reason = editableRoot(self, entry, draft)
    local data = draft or (entry and MPTPlaceableDetail.open(MPTPlaceableMetadata, entry))
    self.fillingDetails = true
    panel.entry, panel.node = entry, node
    panel.title:setText(entry and (tostring(entry.sourceType) .. " / " .. M79Utils.getPlaceableDisplayName(entry)) or "Placeable details")
    panel.id:setText(entry and tostring(entry.uniqueId or "Missing unique ID") or "Select a placeable root")
    panel.status:setText(reason or (draft and "Unsaved metadata" or "No pending edits"))
    local differs, imageDiffers = false, false
    panel.hint:setText(entry and entry.isPreplaced and "Booleans and image also affect the map" or "Only changed fields are saved")
    for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local key = def.field
        local mismatch = node and MPTPlaceableMetadata.nodeDiffers(entry, def, node)
        panel.labels[key]:setText(key .. (mismatch and " *" or ""))
        if mismatch then
            differs = true
            if key == "customImageFilename" then imageDiffers = true end
        end
        local control = panel[key]
        local value = data and (data.edits[key] or {}).value or nil
        if value == nil then value = data and data.controls[key] or "" end
        if def.optionalUserAttribute then
            control:setChoices(choices, indices[value] or 0)
        else
            if key == "customImageFilename" then panel.imagePath = value end
            if control:getValue() ~= value then control:setValue(value) end
        end
        control:setEnabled(node ~= nil or key == "customImageFilename")
    end
    panel.browse:setEnabled(node ~= nil)
    panel.remove:setEnabled(node ~= nil and (entry.xmlMetadata.customImageElementExists or panel.imagePath ~= ""))
    panel.reset:setEnabled(draft ~= nil and not t.detailPending)
    panel.save:setEnabled(t.detailPending ~= nil or (node ~= nil and draft ~= nil))
    if entry and entry.xmlMetadata.customImageElementExists and panel.imagePath == "" then
        panel.hint:setText(draft and draft.edits.customImageFilename and "Image marked for removal" or "Empty image element")
    end
    if differs then
        panel.hint:setText(imageDiffers and "* GE differs. Save image in XML for FS." or "* GE differs from XML. Check node.")
    end
    self.fillingDetails = false
end

local function editDetail(ui, key, input, remove)
    if ui.fillingDetails or input == nil then return end
    local t, p = ui.toolkit, ui.detailPanel
    local entry = p.entry
    if not entry then return end
    local draft = t.detailDrafts[entry.uniqueId]
    local node = editableRoot(ui, entry, draft)
    if not node or node ~= p.node then return ui:refreshDetails() end
    draft = draft or MPTPlaceableDetail.begin(t, entry, node)
    if not remove and input == draft.controls[key] then draft.edits[key] = nil
    else MPTPlaceableDetail.set(draft, key, input) end
    t.detailRevision = (t.detailRevision or 0) + 1
    t.detailDrafts[entry.uniqueId] = next(draft.edits) and draft or nil
    local dirty = next(draft.edits) ~= nil
    p.reset:setEnabled(dirty)
    p.save:setEnabled(dirty)
    p.status:setText(dirty and "Unsaved metadata" or "No pending edits")
end

local function browseImage(ui)
    local t, p = ui.toolkit, ui.detailPanel
    local entry = p.entry
    if not entry or not p.node then return end
    local snapshot = MPTPlaceableDetail.begin(t, entry, p.node)
    local roots = MPTPlaceableDetail.imageRoots(t, entry)
    if not roots[1] then return t:setUIError("Cannot resolve map package") end
    local start = MPTPlaceableDetail.imageStart(t, p.imagePath, roots[1].directory)
    local selected = openFileDialog(start, "DDS image|*.dds|PNG image|*.png")
    if isBlank(selected) then return end
    if editableRoot(ui, entry, snapshot) ~= snapshot.node then return t:setUIError("Image target changed") end
    local relative, err = MPTPlaceableDetail.imageReference(selected, roots, fileExists)
    if not relative then return t:setUIError(err) end
    t.lastImageFolder = M79Utils.dirname(selected)
    editDetail(ui, "customImageFilename", relative)
    local draft = t.detailDrafts[entry.uniqueId]
    if draft then draft.imageFile = selected end
    ui:refreshDetails()
end

local function buildDetails(ui, parent)
    -- Leave room for both action rows in a 672-unit high GE work area.
    local p, t = {labels = {}}, ui.toolkit
    ui.detailPanel = p
    local function label(text)
        return UILabel.new(parent, text, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, 300, 20, BorderDirection.BOTTOM, 1)
    end
    p.title, p.id, p.status, p.hint = label("Placeable details"), label(""), label(""), label("")
    for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local key = def.field
        p.labels[key] = label(key)
        if def.optionalUserAttribute then
            local choice = UIChoice.new(parent, choices, 0, -1, -1, -1, 27, BorderDirection.BOTTOM, 2)
            p[key] = choice
            choice:setOnChangeCallback(function()
                editDetail(ui, key, MPTPlaceableDetail.booleanOptions[choice:getValue()])
            end)
        else
            local field = UITextArea.new(parent, "", TextAlignment.LEFT, false, false, -1, -1, -1, 27, BorderDirection.BOTTOM, 2)
            p[key] = field
            field:setOnChangeCallback(function()
                if ui.fillingDetails then return end
                if key == "customImageFilename" then
                    if field:getValue() ~= p.imagePath then field:setValue(p.imagePath or "") end
                else editDetail(ui, key, field:getValue()) end
            end)
        end
    end
    local function actions(left, right, first, second)
        local row = UIColumnLayoutSizer.new()
        UIPanel.new(parent, row, -1, -1, -1, 30, BorderDirection.BOTTOM, 2)
        return UIButton.new(row, left, first, t, -1, -1, -1, 28, BorderDirection.RIGHT, 4, 1),
            UIButton.new(row, right, second, t, -1, -1, -1, 28, BorderDirection.NONE, 0, 1)
    end
    p.browse, p.remove = actions("Browse image", "Remove image", function() browseImage(ui) end, function()
        editDetail(ui, "customImageFilename", "", true)
        ui:refreshDetails()
    end)
    p.reset, p.save = actions("Reset", "Save metadata", function()
        if p.entry and p.entry == detailRoot(ui) and p.entry.uniqueId then
            t.detailDrafts[p.entry.uniqueId] = nil
            t.detailRevision = (t.detailRevision or 0) + 1
        end
        ui:refreshDetails()
    end, function()
        if not t.detailPending and (not p.node or editableRoot(ui, p.entry, t.detailDrafts[p.entry.uniqueId]) ~= p.node) then
            return ui:refreshDetails()
        end
        local ok, reason = MPTPlaceableDetail.save(t, p.entry)
        ui:refreshDetails()
        if ok then t:setUIStatus("Metadata synchronized")
        else t:setUIError(tostring(reason)) end
    end)
    ui:refreshDetails()
end

local detailViews = {"automatic", "integrated", "separate"}

local function applyDetailView(ui, width)
    local settings = ui.toolkit.settings
    local integrated = settings.detailView == "integrated"
        or (settings.detailView ~= "separate" and width >= 1080)
    if ui.detailsIntegrated == integrated then return end
    ui.detailsIntegrated = integrated
    if integrated and ui.detailWindow then ui.detailWindow:close() end
    ui.detailColumn:setVisible(integrated)
    ui.detailButton:setVisible(not integrated)
    if not ui.detailWindow then ui.detailPanel = integrated and ui.inlineDetails or nil end
    ui:refreshDetails()
end

local function addDetailPanel(ui, lists, left)
    local right = UIRowLayoutSizer.new()
    ui.detailColumn = UIPanel.new(lists, right, -1, -1, 360, -1, BorderDirection.LEFT, 10, 0)
    buildDetails(ui, right)
    ui.inlineDetails = ui.detailPanel
    ui.detailButton = UIButton.new(left, "Placeable details...", function()
        if ui.detailWindow then return end
        local frame = UIRowLayoutSizer.new()
        local window = UIWindow.new(frame, "Placeable details", true, false, -1, -1, 400, 560)
        ui.detailWindow = window
        local rows = UIRowLayoutSizer.new()
        UIPanel.new(frame, rows, -1, -1, 360, 530, BorderDirection.ALL, 10, 1)
        buildDetails(ui, rows)
        window:setOnCloseCallback(function() ui.detailPanel, ui.detailWindow = nil, nil end)
        window:showWindow()
    end, ui.toolkit, -1, -1, -1, 28)
    applyDetailView(ui, ui.toolkit.settings.windowWidth)
end

-- GE exposes fold events, but no getter. Native item handles expire on close.
local treeGroups = {"parentNodeItems", "entryRootItems", "fencePointParents", "fenceSeriesItems"}

function MPTUI:captureTreeState()
    local state = {sourceFilter = self.sourceFilter}
    for _, group in ipairs(treeGroups) do
        state[group] = {}
        for key, item in pairs(self[group] or {}) do
            state[group][key] = self.foldStates[tostring(item)]
        end
    end
    return state
end

function MPTUI:restoreTreeState(state)
    for _, group in ipairs(treeGroups) do
        for key, expanded in pairs(state[group]) do
            local item = self[group][key]
            if item then
                if expanded then self.placeableList:expandItem(item)
                else self.placeableList:collapseItem(item) end
            end
        end
    end
end

-- GE clamps fitted sizes to the work area but leaves saved offsets untouched.
-- Fit an invisible sizer since UIWindow has no screen query or position setter.
local function windowOrigin(settings)
    local x, y = settings.windowX, settings.windowY
    -- Negative desktop coordinates can refer to a secondary display.
    if x < 0 or y < 0 then return x, y end
    local rows = UIRowLayoutSizer.new()
    local probe = UIWindow.new(rows, "Layout", true, false, 0, 0, 10000, 10000)
    UIPanel.new(rows, UIRowLayoutSizer.new(), -1, -1, 10000, 10000, BorderDirection.NONE, 0, 1)
    probe:fit()
    local width, height = probe:getSize()
    probe:close()
    local minHeight = MPTUI.LIST_MINIMUM_HEIGHT + MPTUI.WINDOW_FIXED_HEIGHT
    return math.max(0, math.min(x, width - math.max(settings.windowWidth, MPTUI.PATH_FIELD_MINIMUM_WIDTH + MPTUI.TOOLBAR_WIDTH + MPTUI.WINDOW_PATH_FIELD_OFFSET))),
        math.max(0, math.min(y, height - math.max(settings.windowHeight, minHeight)))
end

function MPTUI:buildWindow()
    local owner = self.toolkit
    local frame = UIRowLayoutSizer.new()
    local x, y = windowOrigin(owner.settings)
    owner.window = UIWindow.new(frame, "Mod-Placeable Toolkit", true, false, x, y, owner.settings.windowWidth, owner.settings.windowHeight)
    -- The saved startup size must not become the minimum size on the next open.
    owner.window:enableAutoMinSize(false)
    local border = UIRowLayoutSizer.new()
    UIPanel.new(frame, border, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local layout = UIColumnLayoutSizer.new()
    UIPanel.new(border, layout, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)

    local toolbar = UIRowLayoutSizer.new()
    UIPanel.new(layout, toolbar, -1, -1, MPTUI.TOOLBAR_WIDTH, -1, BorderDirection.RIGHT, 8)
    local rows = UIRowLayoutSizer.new()
    UIPanel.new(layout, rows, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)

    self.mapNameLabel = UILabel.new(
        toolbar,
        owner:getCurrentMapDisplayName(),
        false,
        TextAlignment.LEFT,
        VerticalAlignment.TOP,
        -1,
        -1,
        -1,
        26,
        BorderDirection.BOTTOM,
        5
    )
    self.mapNameLabel:setBold(true)

    local function addButtonGroup(parent, title, color, actions, borderDirection)
        local group = UIRowLayoutSizer.new()
        UIPanel.new(parent, group, -1, -1, -1, -1, borderDirection, 8)
        UILabel.new(group, title, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, 22, BorderDirection.BOTTOM, 3)
        for _, action in ipairs(actions) do
            if action.spacingBefore ~= nil and action.spacingBefore > 0 then
                local spacer = UIRowLayoutSizer.new()
                UIPanel.new(group, spacer, -1, -1, -1, action.spacingBefore, BorderDirection.NONE, 0)
            end
            local button = UIButton.new(group, action.label, action.callback, owner, -1, -1, -1, MPTUI.TOOLBAR_BUTTON_HEIGHT, BorderDirection.BOTTOM, 3)
            local buttonColor = action.color or color
            button:setBackgroundColor(buttonColor[1], buttonColor[2], buttonColor[3], 1)
            if action.ownerField ~= nil then owner[action.ownerField] = button end
        end
        return group
    end

    addButtonGroup(toolbar, "Data", MPTUI.BUTTON_GROUP_COLORS.data, {
        {label = "Reload XML Data", callback = function() owner:reloadFromUI() end},
        {label = "Validate Data", callback = function() owner:validateDataFromUI() end},
        {
            label = "Clear All Previews",
            callback = function() owner:clearTemporaryPreviewNodes(true) end,
            color = MPTUI.BUTTON_GROUP_COLORS.all
        }
    }, BorderDirection.BOTTOM)

    addButtonGroup(toolbar, "Save", MPTUI.BUTTON_GROUP_COLORS.selected, {
        {label = "Save Selected Changes", callback = function() owner:saveSelectedChangesFromUI() end},
        {
            label = "Save All Changes",
            callback = function() owner:syncAllFromUI() end,
            color = MPTUI.BUTTON_GROUP_COLORS.all
        }
    }, BorderDirection.BOTTOM)

    local tabBar = UIColumnLayoutSizer.new()
    UIPanel.new(toolbar, tabBar, -1, -1, -1, MPTUI.TOOLBAR_BUTTON_HEIGHT, BorderDirection.BOTTOM, 8)
    self.toolbarTabButtons = {}
    self.toolbarTabPanels = {}
    for tabIndex, tab in ipairs(MPTUI.TOOLBAR_TABS) do
        local tabKey = tab.key
        local borderDirection = tabIndex < #MPTUI.TOOLBAR_TABS and BorderDirection.RIGHT or BorderDirection.NONE
        local borderSize = tabIndex < #MPTUI.TOOLBAR_TABS and 2 or 0
        self.toolbarTabButtons[tabKey] = UIButton.new(
            tabBar,
            tab.label,
            function() self:setToolbarTab(tabKey, true) end,
            owner,
            -1,
            -1,
            -1,
            MPTUI.TOOLBAR_BUTTON_HEIGHT,
            borderDirection,
            borderSize,
            1
        )
    end

    local function createToolbarTab(tabKey)
        local tabSizer = UIRowLayoutSizer.new()
        self.toolbarTabPanels[tabKey] = UIPanel.new(
            toolbar,
            tabSizer,
            -1,
            -1,
            -1,
            -1,
            BorderDirection.NONE,
            0
        )
        return tabSizer
    end

    local placeablesTab = createToolbarTab("placeables")
    addButtonGroup(placeablesTab, "Add Placeable", MPTUI.BUTTON_GROUP_COLORS.data, {
        {label = "Add Mod Placeable", callback = function() owner:addModPlaceableFromUI() end},
        {label = "Add Placeable (Reference)", callback = function() owner:addReferencedPlaceableFromUI() end},
        {label = "Add Placeable (Import)", callback = function() owner:addImportedPlaceableFromUI() end},
        {label = "Import Savegame", callback = function() owner:importSavegamePlaceablesFromUI() end}
    }, BorderDirection.BOTTOM)
    addButtonGroup(placeablesTab, "Selected Placeable", MPTUI.BUTTON_GROUP_COLORS.selected, {
        {label = "Retry Selected Preview", callback = function() owner:retrySelectedPreviewFromUI() end},
        {label = "Convert Placeable", callback = function() owner:convertSelectedPlaceableFromUI() end},
        {
            label = "Delete Selected Object",
            callback = function() owner:deleteSelectedPlaceableFromUI() end,
            color = MPTUI.BUTTON_GROUP_COLORS.delete,
            spacingBefore = MPTUI.DELETE_BUTTON_TOP_SPACING
        }
    }, BorderDirection.NONE)

    local fenceTab = createToolbarTab("fence")
    addButtonGroup(fenceTab, "Fence Editing", MPTUI.BUTTON_GROUP_COLORS.fence, {
        {label = "Insert New Fence", callback = function() owner:addFenceFromCatalogFromUI() end},
        {label = "Insert New Fence Section", callback = function() owner:insertNewFenceSeriesFromUI() end},
        {label = "Insert Segment at Point", callback = function() owner:editSelectedFencePointFromUI("insert") end},
        {label = "Insert Gate at Point", callback = function() owner:insertGateAtSelectedPointFromUI() end},
        {label = "Update Fence Preview", callback = function() owner:updateSelectedFencePreviewFromUI() end},
        {label = "Reverse Fence Section", callback = function() owner:reverseSelectedFenceSeriesFromUI() end},
        {label = "Open/Close Fence at Point", callback = function() owner:openSelectedFenceSeriesAtPointFromUI() end},
        {
            label = "Delete Segment at Point",
            callback = function() owner:editSelectedFencePointFromUI("delete") end,
            color = MPTUI.BUTTON_GROUP_COLORS.delete,
            spacingBefore = MPTUI.DELETE_BUTTON_TOP_SPACING
        }
    }, BorderDirection.NONE)

    self.pointFields = createCoordinateFields(fenceTab, "Model position / gate start")
    self.gateEndFields = createCoordinateFields(fenceTab, "Gate end")

    local advancedTab = createToolbarTab("advanced")
    local viewIndex = 0
    for index, mode in ipairs(detailViews) do
        if owner.settings.detailView == mode then viewIndex = index - 1 end
    end
    UILabel.new(advancedTab, "Detail view", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, 22)
    local view = UIChoice.new(advancedTab, {"Automatic", "Integrated", "Separate window"},
        viewIndex, -1, -1, -1, 26, BorderDirection.BOTTOM, 8)
    view:setOnChangeCallback(function()
        owner.settings.detailView = detailViews[view:getValue()] or "automatic"
        applyDetailView(self, owner.window:getSize())
        owner.window:refresh()
        owner:saveSettings()
    end)
    local attributeGroup = UIRowLayoutSizer.new()
    UIPanel.new(advancedTab, attributeGroup, -1, -1, -1, -1, BorderDirection.BOTTOM, 8)
    UILabel.new(attributeGroup, "Optional Attribute", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, 22, BorderDirection.BOTTOM, 3)
    local attributeLabels = {}
    for _, attribute in ipairs(MPTUI.OPTIONAL_BOOLEAN_ATTRIBUTES) do
        table.insert(attributeLabels, attribute.field)
    end
    self.optionalBooleanAttributeChoice = UIChoice.new(
        attributeGroup,
        attributeLabels,
        0,
        -1,
        -1,
        -1,
        26,
        BorderDirection.BOTTOM,
        3
    )
    self.optionalBooleanValueCheckbox = UICheckBox.new(attributeGroup, "Value is true", -1, -1, -1, 24)
    self.boughtWithFarmlandOverwriteCheckbox = self.optionalBooleanValueCheckbox
    self.canBeDeletedOverwriteCheckbox = self.optionalBooleanValueCheckbox
    self.optionalBooleanAttributeChoice:setOnChangeCallback(function()
        self:refreshOptionalBooleanEditor()
    end)
    local setAttributeButton = UIButton.new(attributeGroup, "Add / Update Attribute", function()
        local attribute = self:getSelectedOptionalBooleanAttribute()
        owner:updateSelectedOptionalBooleanAttribute(
            attribute.field,
            true,
            M79Utils.toBool(self.optionalBooleanValueCheckbox:getValue())
        )
    end, owner, -1, -1, -1, MPTUI.TOOLBAR_BUTTON_HEIGHT, BorderDirection.BOTTOM, 3)
    setAttributeButton:setBackgroundColor(MPTUI.BUTTON_GROUP_COLORS.selected[1], MPTUI.BUTTON_GROUP_COLORS.selected[2], MPTUI.BUTTON_GROUP_COLORS.selected[3], 1)
    local deleteAttributeButton = UIButton.new(attributeGroup, "Delete Attribute", function()
        local attribute = self:getSelectedOptionalBooleanAttribute()
        owner:updateSelectedOptionalBooleanAttribute(attribute.field, false, false)
    end, owner, -1, -1, -1, MPTUI.TOOLBAR_BUTTON_HEIGHT)
    deleteAttributeButton:setBackgroundColor(MPTUI.BUTTON_GROUP_COLORS.selected[1], MPTUI.BUTTON_GROUP_COLORS.selected[2], MPTUI.BUTTON_GROUP_COLORS.selected[3], 1)

    addButtonGroup(advancedTab, "Tools", MPTUI.BUTTON_GROUP_COLORS.all, {
        {label = "Update Dependencies", callback = function() owner:CheckDependencies() end},
        {label = "Add Missing Unique IDs", callback = function() owner:promptAddMissingUniqueIds() end},
        {
            label = "Debug Draw: Off",
            callback = function() owner:toggleDebugDraw() end,
            color = {0.9, 0.5, 0.5},
            ownerField = "debugDrawButton"
        },
        {label = "Reset Window Size", callback = function() owner:resetWindowGeometry() end}
    }, BorderDirection.NONE)

    self:setToolbarTab(self.activeToolbarTab, false)

    local toolbarSpacer = UIRowLayoutSizer.new()
    UIPanel.new(toolbar, toolbarSpacer, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)

    local settings = UIRowLayoutSizer.new()
    UIPanel.new(rows, settings, -1, -1, -1, 91, BorderDirection.BOTTOM, 8)
    local pathFieldWidth = math.max(MPTUI.PATH_FIELD_MINIMUM_WIDTH - MPTUI.PATH_LABEL_WIDTH, (owner.settings.windowWidth or 1050) - MPTUI.TOOLBAR_WIDTH - MPTUI.WINDOW_PATH_FIELD_OFFSET - MPTUI.PATH_LABEL_WIDTH)
    local xmlSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, xmlSettings, -1, -1, -1, 26, BorderDirection.BOTTOM, 3)
    UILabel.new(xmlSettings, "Map placeables XML", false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, MPTUI.PATH_LABEL_WIDTH, -1, BorderDirection.RIGHT, 5)
    owner.placeablesConfigFilenameText = UITextArea.new(xmlSettings, owner.settings.placeablesConfigFilename, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(xmlSettings, "Browse XML", function() owner:openPlaceablesXmlFromUI() end, owner, -1, -1, 120, -1)
    local extractSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, extractSettings, -1, -1, -1, 26, BorderDirection.NONE, 0)
    UILabel.new(extractSettings, MPTUI.MOD_EXTRACT_FOLDER_LABEL, false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, MPTUI.PATH_LABEL_WIDTH, -1, BorderDirection.RIGHT, 5)
    owner.modExtractFolderText = UITextArea.new(extractSettings, owner.settings.modExtractFolder, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(extractSettings, "Select Mod Folder", function()
        local folder = openDirDialog(owner.settings.modExtractFolder)
        if not isBlank(folder) then owner:setModExtractFolder(folder) end
    end, owner, -1, -1, 120, -1)
    local backupSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, backupSettings, -1, -1, -1, 26, BorderDirection.NONE, 0)
    UILabel.new(backupSettings, "Backup folder", false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, MPTUI.PATH_LABEL_WIDTH, -1, BorderDirection.RIGHT, 5)
    owner.backupFolderText = UITextArea.new(backupSettings, owner:getBackupFolder(), TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(backupSettings, "Backup Folder", function()
        local folder = openDirDialog(owner:getBackupFolder())
        if not isBlank(folder) then owner:setBackupFolder(folder) end
    end, owner, -1, -1, 120, -1)

    local lists = UIColumnLayoutSizer.new()
    -- UIWindow is fitted to its child layout. Account for the fixed controls,
    -- borders and title bar so the resulting outer size matches the saved size.
    local listHeight = math.max(MPTUI.LIST_MINIMUM_HEIGHT, (owner.settings.windowHeight or 1000) - MPTUI.WINDOW_FIXED_HEIGHT)
    UIPanel.new(rows, lists, -1, -1, -1, listHeight, BorderDirection.BOTTOM, 8, 1)
    local sourceColumn = UIRowLayoutSizer.new()
    local left = UIRowLayoutSizer.new()
    UIPanel.new(lists, left, -1, -1, 390, -1, BorderDirection.NONE, 0, 1)
    UIPanel.new(left, sourceColumn, -1, -1, -1, 126, BorderDirection.BOTTOM, 5, 0)
    self.sourceListLabel = UILabel.new(sourceColumn, self:getSourceListTitle(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, 24, BorderDirection.BOTTOM, 3)
    self.sourceList = UIList.new(sourceColumn, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local placeableColumn = UIRowLayoutSizer.new()
    UIPanel.new(left, placeableColumn, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local placeableHeader = UIColumnLayoutSizer.new()
    UIPanel.new(placeableColumn, placeableHeader, -1, -1, -1, 24, BorderDirection.BOTTOM, 3)
    self.placeableListLabel = UILabel.new(placeableHeader, self:getPlaceableListTitle(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.RIGHT, 5, 1)
    local jumpToSizer = UIRowLayoutSizer.new()
    local jumpToPanel = UIPanel.new(placeableHeader, jumpToSizer, -1, -1, 115, -1, BorderDirection.ALL, 3)
    jumpToPanel:setBackgroundColor(0.82, 0.9, 1, 1)
    self.jumpToCheckbox = UICheckBox.new(jumpToSizer, "Jump to", -1, -1, -1, -1)
    self.jumpToCheckbox:setValue(owner.settings.autoJump == true)
    self.jumpToCheckbox:setOnChangeCallback(function()
        owner:setAutoJump(self.jumpToCheckbox:getValue())
    end)
    local fencePointJumpSizer = UIRowLayoutSizer.new()
    local fencePointJumpPanel = UIPanel.new(placeableHeader, fencePointJumpSizer, -1, -1, 155, -1, BorderDirection.ALL, 3)
    fencePointJumpPanel:setBackgroundColor(0.88, 0.78, 0.62, 1)
    self.fencePointJumpCheckbox = UICheckBox.new(fencePointJumpSizer, "Jump Fence Points", -1, -1, -1, -1)
    self.fencePointJumpCheckbox:setValue(owner.settings.autoJumpFencePoints ~= false)
    self.fencePointJumpCheckbox:setOnChangeCallback(function()
        owner:setAutoJumpFencePoints(self.fencePointJumpCheckbox:getValue())
    end)
    self.placeableList = UITree.new(placeableColumn, "Placeables", -1, -1, -1, -1, BorderDirection.NONE, 1, 1)
    self.sourceList:setOnChangeCallback(function() self:onSourceChanged() end, self)
    self.foldStates = {}
    self.placeableList:setOnItemFoldStateChangedCallback(function(item, expanded)
        self.foldStates[tostring(item)] = expanded
    end)
    self.placeableList:setOnItemSelectCallback(function() self:onPlaceableChanged() end)

    addDetailPanel(self, lists, left)
    local statusRow = UIColumnLayoutSizer.new()
    UIPanel.new(rows, statusRow, -1, -1, -1, 24, BorderDirection.NONE, 0)
    self.statusLabel = UILabel.new(statusRow, self:getSummary(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    self:refreshWidgets()
    owner.window:setOnCloseCallback(function() owner:onClose() end)
    owner.window:showWindow()
    local actualWidth, actualHeight = owner.window:getSize()
    applyDetailView(self, actualWidth)
    owner.window:setOnResizeCallback(function(width)
        if width > 0 then applyDetailView(self, width) end
    end)
    print(string.format("[MPT] requested window size %d x %d; initialized to %d x %d", owner.settings.windowWidth, owner.settings.windowHeight, actualWidth, actualHeight))
end
