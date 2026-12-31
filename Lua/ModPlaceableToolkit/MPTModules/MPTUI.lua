-- Author: Morima79
-- Name: MPTUI
-- Description: Main window and read-only list model for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTUI = {}
MPTUI.__index = MPTUI
MPTUI.LIST_MINIMUM_HEIGHT = 780
MPTUI.WINDOW_FIXED_HEIGHT = 190
MPTUI.TOOLBAR_WIDTH = 230
MPTUI.TOOLBAR_BUTTON_HEIGHT = 29
MPTUI.PATH_FIELD_MINIMUM_WIDTH = 650
MPTUI.WINDOW_PATH_FIELD_OFFSET = 174
MPTUI.PATH_LABEL_WIDTH = 170
MPTUI.MOD_EXTRACT_FOLDER_LABEL = MPTLocalization.text("modFolder")
MPTUI.TOOLBAR_TABS = {
    {key = "placeables", label = MPTLocalization.text("objects"), color = {0.86, 0.96, 0.86}},
    {key = "fence", label = MPTLocalization.text("fence"), color = {0.88, 0.78, 0.62}},
    {key = "advanced", label = MPTLocalization.text("advanced"), color = {1, 0.93, 0.82}}
}
MPTUI.TOOLBAR_TAB_INACTIVE_COLOR = {0.88, 0.88, 0.88}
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
    self.rootItems = {}
    self.rowState = {}
    self.deferredRows = {}
    self.selectedUniqueId = nil
    self.activeToolbarTab = MPTUI.normalizeToolbarTab(toolkit.settings ~= nil and toolkit.settings.toolbarTab or nil)
    self:rebuildModel()
    return self
end

function MPTUI:getEntryStatus(entry)
    local status = entry.status or {}
    if status.duplicateUniqueId or status.duplicateUniqueIdIdentity
        or status.missingMod or status.missingXml or status.invalidFenceSegments then
        return "error", MPTLocalization.text("error")
    end
    if entry.ambiguousDetailNode then
        return "error", MPTLocalization.text("ambiguousStatus")
    end
    if status.missingUniqueId then
        return "warning", MPTLocalization.text("missingId")
    end
    if not status.previewLoaded then
        return "warning", MPTLocalization.text("unloaded")
    end
    return "ready", MPTLocalization.text("ready")
end

function MPTUI:matchesFilter(entry)
    if self.sourceFilter == "all" then
        return true
    elseif self.sourceFilter == "fences" then
        return entry.isFence or entry.hasHusbandryFence
    elseif self.sourceFilter == "basegame" or self.sourceFilter == "map" then
        return entry.sourceType == self.sourceFilter
    end
    return entry.sourceType == "mod" and (entry.effectiveModName or entry.modName) == self.sourceFilter
end

local function resolveGroups(toolkit)
    local groups = toolkit.placeableGroups
    if not groups then return nil, toolkit.groupWarning end
    if toolkit.settings and toolkit.settings.showGroups then return groups end
end

function MPTUI:rebuildModel()
    self.sources = {
        {key = "all", label = MPTLocalization.text("all")},
        {key = "basegame", label = MPTLocalization.sourceLabel("basegame")},
        {key = "map", label = MPTLocalization.sourceLabel("map")},
        {key = "fences", label = MPTLocalization.text("fences")}
    }
    for _, modName in ipairs(self.toolkit.modNames or {}) do
        table.insert(self.sources, {key = modName, label = modName})
    end

    local selectedIndex
    for index, source in ipairs(self.sources) do
        if source.key == self.sourceFilter then
            selectedIndex = index
            break
        end
    end
    -- A reload can remove the selected mod from the available sources.
    if not selectedIndex then self.sourceFilter = "all" end

    self.groups, self.groupWarning = resolveGroups(self.toolkit)
    self.comments, self.hasCommentGroups = {}, false
    if self.toolkit.settings and self.toolkit.settings.showComments then
        for _, node in ipairs(self.toolkit.placeableNodes or {}) do
            if node.kind == "comment" then
                self.comments[#self.comments + 1] = node
                if node.group then self.hasCommentGroups = true end
            end
        end
    end
    self.visibleEntries = {}
    for _, entry in ipairs(self.toolkit.placeablesCache or {}) do
        if self:matchesFilter(entry) then
            table.insert(self.visibleEntries, entry)
        end
    end
    return selectedIndex or 1
end

function MPTUI:setFilter(filterKey, refreshSources)
    self.sourceFilter = filterKey or "all"
    self:refreshWidgets(refreshSources)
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
    return MPTLocalization.text("summary", "total", #(self.toolkit.placeablesCache or {}),
        "previews", previews, "errors", errors, "warnings", warnings)
end

function MPTUI:getSourceListTitle()
    return MPTLocalization.text("sources", "count", #self.sources)
end

function MPTUI:getPlaceableListTitle()
    return MPTLocalization.text("objectCount", "visible", #self.visibleEntries, "total", #(self.toolkit.placeablesCache or {}))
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
    local severity, statusLabel = self:getEntryStatus(entry)
    local filename = getDisplayFilename(entry)
    local name = M79Utils.getPlaceableDisplayName(entry)
    local entryType = entry.isFence and MPTLocalization.text("typeFence")
        or (entry.hasHusbandryFence and MPTLocalization.text("typeStall")
        or (entry.isRiceField and MPTLocalization.text("typeRice")
        or (entry.isPreplaced and MPTLocalization.text("typePreplaced") or MPTLocalization.text("typeObject"))))
    return string.format("[%03d] [%s] %-10s | %s | %s", tonumber(entry.index) or 0, entryType, statusLabel, name, tostring(filename)), severity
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

local function syncEntryRow(self, entry, item, parent, root)
    local key = entry.runtimeKey
    local label, severity = self:formatEntry(entry)
    local color = entry.isFence and severity == "ready" and "fence" or severity
    local row = self.rowState[key]
    if not item then
        item = self.placeableList:appendItem(label, parent)
        if parent == root then self.rootItems[#self.rootItems + 1] = item
        else self.itemParents[tostring(item)] = parent end
        self.entryRootItems[key] = item
        local group = self.groups and self.groups[entry.index]
        row = {groupKey = group and group.key, index = entry.index, fence = entry.isFence, stall = entry.hasHusbandryFence}
        self.rowState[key] = row
    elseif row.label ~= label then
        self.placeableList:setItemText(item, label)
    end
    if row.color ~= color then
        if color == "fence" then setFenceItemBackgroundColor(self.placeableList, item)
        else setStatusItemBackgroundColor(self.placeableList, item, severity) end
    end
    row.label, row.color = label, color
    self.itemToEntry[tostring(item)] = entry
    return item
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
    if self.itemParents ~= nil then self.itemParents[itemKey] = nil end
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
    self.itemParents = self.itemParents or {}
    local pointParent = itemId
    if entry.hasHusbandryFence and entry.husbandryFenceControlPoints ~= nil then
        pointParent = self.placeableList:appendItem(MPTLocalization.text("fence"), itemId)
        self.itemParents[tostring(pointParent)] = itemId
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
        local id = string.format("%03d", seriesEntry.index)
        local seriesLabel = seriesEntry.closed and MPTLocalization.text("closedSection", "id", id)
            or MPTLocalization.text("section", "id", id)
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
        self.itemParents[tostring(seriesItem)] = pointParent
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
                self.itemParents[tostring(gateItem)] = itemParent
                setFenceItemBackgroundColor(self.placeableList, gateItem)
                if restore ~= nil
                    and restore.entry
                    and entry.runtimeKey == restore.gateRuntimeKey
                    and point.gateSegmentIndex == restore.gateSegmentIndex then
                    itemToRestore = gateItem
                end
            end
        else
            local label = point.editable and point.name or MPTLocalization.text("locked", "name", point.name)
            local pointItem = self.placeableList:appendItem(label, itemParent)
            self.itemToEntry[tostring(pointItem)] = entry
            self.itemToFenceGate[tostring(pointItem)] = nil
            self.itemToFenceSeries[tostring(pointItem)] = nil
            self.itemToFencePoint[tostring(pointItem)] = point
            self.fencePointItems[getFencePointItemKey(point.runtimeKey, point.index)] = pointItem
            self.itemParents[tostring(pointItem)] = itemParent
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

local function refreshListLabels(ui, includeSources)
    if ui.statusLabel then ui.statusLabel:setText(ui:getSummary()) end
    if includeSources and ui.sourceListLabel then ui.sourceListLabel:setText(ui:getSourceListTitle()) end
    if ui.placeableListLabel then ui.placeableListLabel:setText(ui:getPlaceableListTitle()) end
end

local function selectTreeItem(ui, item)
    local parents = ui.itemParents or {}
    local parent = parents[tostring(item)]
    while parent do
        ui.placeableList:expandItem(parent)
        parent = parents[tostring(parent)]
    end
    ui.placeableList:setSelectedItem(item)
end

function MPTUI:refreshEntry(entry, rebuildFenceItems, modelIsCurrent, deferLabels, collapseFenceRoot)
    if entry == nil or self.placeableList == nil then return false end
    self.fencePointParents = self.fencePointParents or {}
    self.fenceRootItems = self.fenceRootItems or {}
    if not modelIsCurrent then self:rebuildModel() end
    if self.groups ~= self.renderedGroups or (self.toolkit.settings and self.toolkit.settings.showComments
        and self.renderedNodes ~= self.toolkit.placeableNodes) then
        if modelIsCurrent then return false end
        self:refreshWidgets(true, true)
        return self.entryRootItems[entry.runtimeKey] ~= nil
    end
    local itemId = self.entryRootItems ~= nil and self.entryRootItems[entry.runtimeKey] or nil
    if self.deferredRows[entry.runtimeKey] then return true end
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
    syncEntryRow(self, entry, itemId)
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
        selectTreeItem(self, itemToRestore)
    end
    if not deferLabels then
        refreshListLabels(self)
    end
    self.rebuildingWidgets = false
    if restoreEntry then self:refreshDetails() end
    return true
end

-- Keep only direct children. GE deletes their descendants with them, and
-- querying the first child repeatedly is expensive on large, flat trees.
local function appendTreeRow(ui, root, parent, label)
    local item = ui.placeableList:appendItem(label, parent)
    if parent == root then ui.rootItems[#ui.rootItems + 1] = item end
    return item
end

function MPTUI:appendEntry(entry)
    if entry == nil or self.placeableList == nil or entry.isPreplaced then return false end
    if self.deferredRows[entry.runtimeKey] or (self.entryRootItems and self.entryRootItems[entry.runtimeKey]) then
        return self:refreshEntry(entry, entry.isFence or entry.hasHusbandryFence)
    end

    self:rebuildModel()
    if #self.comments > 0 or self.groups ~= self.renderedGroups or (self.groups and self.groups[entry.index]) then
        self:refreshWidgets(true, true)
        return self.entryRootItems[entry.runtimeKey] ~= nil
    end
    if not self:matchesFilter(entry) then return false end
    self.rebuildingWidgets = true
    self.itemToEntry = self.itemToEntry or {}
    self.itemToFencePoint = self.itemToFencePoint or {}
    self.fencePointItems = self.fencePointItems or {}
    self.itemToFenceGate = self.itemToFenceGate or {}
    self.fenceGateItems = self.fenceGateItems or {}
    self.itemToFenceSeries = self.itemToFenceSeries or {}
    self.fenceSeriesItems = self.fenceSeriesItems or {}
    self.itemParents = self.itemParents or {}
    self.entryRootItems = self.entryRootItems or {}
    self.fenceRootItems = self.fenceRootItems or {}
    self.fencePointParents = self.fencePointParents or {}

    local root = self.placeableList:getRootItem()
    local itemId = syncEntryRow(self, entry, nil, root, root)
    self.renderedKeys = nil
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
        selectTreeItem(self, restoredFenceItem)
    elseif self.selectedRuntimeKey == entry.runtimeKey then
        self.placeableList:setSelectedItem(itemId)
    end
    refreshListLabels(self)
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
    refreshListLabels(self)
    return true
end

local function refreshGroupControl(ui)
    if not ui.groupPanel then return end
    local warning = ui.groupWarning and tostring(ui.groupWarning)
    ui.groupPanel:setVisible(ui.toolkit.placeableGroups ~= nil or ui.hasCommentGroups or warning ~= nil)
    ui.groupCheckbox:setVisible(not warning)
    ui.groupHint:setVisible(warning ~= nil)
    if warning and warning ~= ui.lastGroupWarning then
        printWarning("[MPT] " .. warning)
    end
    ui.lastGroupWarning = warning
end

local function appendGroup(ui, group, root)
    if not group then return root end
    local item = ui.groupItems[group.key]
    if not item then
        item = appendTreeRow(ui, root, root, group.name)
        ui.groupItems[group.key] = item
        ui.itemToGroup[tostring(item)] = group.key
        if ui.groupFolds[group.key] == false then
            ui.pendingGroups[group.key] = {placeholder = ui.placeableList:appendItem("…", item)}
        end
    end
    return item
end

-- Deferred groups keep the XML order of comments and objects, but resolve
-- object keys against the current cache when the group is first opened.
local function appendMember(ui, root, parent, entry, comment, restore)
    if comment then
        local item = appendTreeRow(ui, root, parent, MPTPlaceableGroups.commentLabel(comment.text))
        ui.itemToComment[tostring(item)], ui.commentItems[comment.key] = comment, item
        if parent ~= root then ui.itemParents[tostring(item)] = parent end
        return item
    end
    local item = syncEntryRow(ui, entry, nil, parent, root)
    local pointParent, selected = appendFenceItems(ui, entry, item, restore)
    if entry.isFence or entry.hasHusbandryFence then
        local fenceRoot = entry.hasHusbandryFence and item or pointParent
        ui.fenceRootItems[entry.runtimeKey] = fenceRoot
        ui.placeableList:collapseItem(fenceRoot)
    end
    return selected or item
end

local function addMember(ui, root, group, entry, comment, restore)
    local parent = appendGroup(ui, group, root)
    local pending = group and ui.pendingGroups[group.key]
    if not pending then return appendMember(ui, root, parent, entry, comment, restore) end
    local key = comment and comment.key or entry.runtimeKey
    pending[#pending + 1] = comment or key
    ui.deferredRows[key] = group.key
    if entry then
        ui.rowState[key] = {groupKey = group.key, index = entry.index, fence = entry.isFence, stall = entry.hasHusbandryFence}
    end
end

local function populateGroup(ui, key, target, restore)
    local pending = ui.pendingGroups[key]
    if not pending then return end
    local parent = ui.groupItems[key]
    local root = ui.placeableList:getRootItem()
    local selected
    for _, member in ipairs(pending) do
        local comment = type(member) == "table" and member or nil
        local id = comment and comment.key or member
        local entry = not comment and ui.toolkit.placeablesByRuntimeKey[id]
        local item = appendMember(ui, root, parent, entry, comment, id == target and restore or nil)
        if id == target then selected = item end
        ui.deferredRows[id] = nil
    end
    ui.placeableList:removeItem(pending.placeholder)
    ui.pendingGroups[key] = nil
    ui.groupFolds[key] = true
    return selected
end

local function revealGroup(ui, key)
    if not key or not ui.pendingGroups[key] or ui.rebuildingWidgets then return end
    ui.rebuildingWidgets = true
    local ok, err = pcall(populateGroup, ui, key)
    ui.rebuildingWidgets = false
    if not ok then
        ui.renderedKeys = nil
        error(err, 0)
    end
end

-- Compare the rendered order, including group boundaries. A reload may
-- replace entry tables without changing their rows or native selection.
local function reuseTree(self)
    local keys = self.renderedKeys
    if not keys or #keys ~= #self.visibleEntries or not isBlank(self.placeableUniqueIdToRestore)
        or self.renderedGrouped ~= (self.groups ~= nil)
        or self.renderedComments ~= #self.comments
        or (#self.comments > 0 and (self.toolkit.placeableNodes ~= self.renderedNodes
            or self.renderedCommentGroups ~= self.toolkit.settings.showGroups)) then return false end
    for i, entry in ipairs(self.visibleEntries) do
        if keys[i] ~= entry.runtimeKey then return false end
        local group = self.groups and self.groups[entry.index]
        local row = self.rowState[entry.runtimeKey]
        if not row or row.groupKey ~= (group and group.key) or row.index ~= entry.index
            or row.fence ~= entry.isFence or row.stall ~= entry.hasHusbandryFence then return false end
        if not self.deferredRows[entry.runtimeKey] and (self.fenceLayouts[entry.runtimeKey] or entry.fenceControlPoints or entry.husbandryFenceControlPoints)
            and not reuseFenceItems(self, entry) then return false end
    end
    local selected = self.placeableList:getSelectedItem()
    local current = self.itemToEntry[tostring(selected)]
    if (current and current.runtimeKey) ~= self.selectedRuntimeKey then return false end
    for _, entry in ipairs(self.visibleEntries) do
        local item = self.entryRootItems[entry.runtimeKey]
        if item then syncEntryRow(self, entry, item) end
    end
    return true
end

local function rebuildTree(self, refreshSources, visible)
    local sourceIndex = self:rebuildModel()
    refreshGroupControl(self)
    self.renderedGroups = self.groups
    local selectedComment = self.itemToComment and self.itemToComment[tostring(self.placeableList:getSelectedItem())]
    local restoreComment = selectedComment and self.renderedNodes == self.toolkit.placeableNodes and selectedComment.key
    local itemToRestore = nil
    local placeableUniqueIdToRestore = self.placeableUniqueIdToRestore
    local placeableRuntimeKeyToRestore = isBlank(placeableUniqueIdToRestore) and self.selectedRuntimeKey or nil
    local target
    local restore = {
        entry = true,
        pointRuntimeKey = placeableRuntimeKeyToRestore and self.selectedFencePointRuntimeKey,
        pointIndex = self.selectedFencePointIndex,
        gateRuntimeKey = placeableRuntimeKeyToRestore and self.selectedFenceGateRuntimeKey,
        gateSegmentIndex = self.selectedFenceGateSegmentIndex,
        seriesRuntimeKey = placeableRuntimeKeyToRestore and self.selectedFenceSeriesRuntimeKey,
        seriesIndex = self.selectedFenceSeriesIndex
    }
    if refreshSources ~= false and self.sourceChoice then
        local labels = {}
        for index, source in ipairs(self.sources) do labels[index] = source.label end
        -- UIChoice takes a zero-based selection but returns a one-based value.
        self.sourceChoice:setChoices(labels, sourceIndex - 1)
    end
    if self.placeableList ~= nil then
        if reuseTree(self) then return nil, false, true end
        self.renderedKeys = nil
        if visible then self.placeableList:setVisible(false) end
        local root = self.placeableList:getRootItem()
        for i, item in ipairs(self.rootItems) do
            if item then self.placeableList:removeItem(item) end
            self.rootItems[i] = false
        end
        self.rootItems, self.rowState = {}, {}
        local keys = {}
        self.foldStates = {}
        self.itemToEntry = {}
        self.itemToFencePoint = {}
        self.fencePointItems = {}
        self.itemToFenceGate = {}
        self.fenceGateItems = {}
        self.itemToFenceSeries = {}
        self.fenceSeriesItems = {}
        self.itemParents = {}
        self.entryRootItems = {}
        self.fenceRootItems = {}
        self.fencePointParents = {}
        self.fenceLayouts = {}
        self.groupItems, self.itemToGroup = {}, {}
        self.pendingGroups, self.deferredRows = {}, {}
        self.groupFolds = self.groupFolds or {}
        self.itemToComment, self.commentItems = {}, {}
        local cursor = 1
        local function appendComments(before)
            while self.comments[cursor] and self.comments[cursor].before <= before do
                local node = self.comments[cursor]
                local grouped = not self.groupWarning and self.toolkit.settings.showGroups
                addMember(self, root, grouped and node.group, nil, node)
                cursor = cursor + 1
            end
        end
        for _, entry in ipairs(self.visibleEntries) do
            keys[#keys + 1] = entry.runtimeKey
            appendComments(entry.index)
            local group = self.groups and self.groups[entry.index]
            local restoreEntry = self:matchesRestoreTarget(entry, placeableUniqueIdToRestore, placeableRuntimeKeyToRestore)
            local item = addMember(self, root, group, entry, nil, restoreEntry and restore or nil)
            if restoreEntry then
                itemToRestore = item
                target = entry.runtimeKey
            end
        end
        appendComments(math.huge)
        target = restoreComment or target
        local deferred = self.deferredRows[target]
        if deferred then itemToRestore = populateGroup(self, deferred, target, restore) end
        for key, item in pairs(self.groupItems) do
            if self.groupFolds[key] == false then self.placeableList:collapseItem(item) end
        end
        self.renderedKeys = keys
        self.renderedNodes = self.toolkit.placeableNodes
        self.renderedGrouped = self.groups ~= nil
        self.renderedComments = #self.comments
        self.renderedCommentGroups = self.toolkit.settings and self.toolkit.settings.showGroups
        if restoreComment and self.commentItems[restoreComment] then
            return self.commentItems[restoreComment], true
        end
    end
    return itemToRestore
end

function MPTUI:refreshWidgets(refreshSources, suppressSelectionChange)
    local tree = self.placeableList
    local visible = tree and tree:isVisible()
    self.rebuildingWidgets = true
    local ok, itemToRestore, restoreComment, reused = pcall(rebuildTree, self, refreshSources, visible)
    if visible and not reused then tree:setVisible(true) end
    if not ok then
        self.rebuildingWidgets = false
        error(itemToRestore, 0)
    end
    -- GE can scroll to the restored selection once the tree is visible again.
    if restoreComment then
        selectTreeItem(self, itemToRestore)
    elseif itemToRestore ~= nil then
        tree:setSelectedItem(itemToRestore)
    elseif tree and not reused then
        tree:scrollToTop()
    end
    refreshListLabels(self, true)
    self.rebuildingWidgets = false
    self.placeableUniqueIdToRestore = nil
    self:refreshDetails()
    if (itemToRestore ~= nil or (reused and self.selectedRuntimeKey)) and not suppressSelectionChange then
        self:onPlaceableChanged()
    end
end

function MPTUI:selectFromScenegraph(runtimeKey, fencePointRuntimeKey, fencePointIndex, _, fenceGateSegmentIndex, fenceSeriesIndex)
    local itemToSelect = nil
    local entry = not isBlank(runtimeKey) and self.toolkit.placeablesByRuntimeKey[runtimeKey] or nil

    if entry ~= nil then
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

        revealGroup(self, self.deferredRows[runtimeKey])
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
    selectTreeItem(self, itemToSelect)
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

-- Respect the source filter and the map's comment visibility setting.
function MPTUI:selectOrderedRow(key)
    revealGroup(self, self.deferredRows[key])
    local item = self.commentItems[key] or self.entryRootItems[key]
    if key == nil then item = self.placeableList:getRootItem() end
    if not item then return false end
    self.rebuildingWidgets = true
    selectTreeItem(self, item)
    self.rebuildingWidgets = false
    self:onPlaceableChanged()
    return true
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
    local source = self.sources[self.sourceChoice:getValue()]
    if source and source.key ~= self.sourceFilter then
        self:setFilter(source.key, false)
    end
end

function MPTUI:onPlaceableChanged()
    if self.rebuildingWidgets then return end
    local itemId = self.placeableList:getSelectedItem()
    local comment = self.itemToComment and self.itemToComment[tostring(itemId)]
    if comment then
        self.toolkit.pendingScenegraphSelection = nil
        self.toolkit:clearSelectionFromScenegraph()
        self:updateFenceCoordinates(nil)
        self.toolkit:setUIStatusSilent(comment.text)
        return
    end
    if itemId and self.itemToGroup and self.itemToGroup[tostring(itemId)] then
        self.toolkit:clearSelectionFromScenegraph()
        return
    end
    local entry = itemId ~= nil and self.itemToEntry[tostring(itemId)] or nil
    local fencePoint = itemId ~= nil and self.itemToFencePoint[tostring(itemId)] or nil
    local fenceGate = itemId ~= nil and self.itemToFenceGate[tostring(itemId)] or nil
    local fenceSeries = itemId ~= nil and self.itemToFenceSeries ~= nil and self.itemToFenceSeries[tostring(itemId)] or nil
    self.selectedUniqueId = entry ~= nil and entry.uniqueId or nil
    self.selectedRuntimeKey = entry ~= nil and entry.runtimeKey or nil
    self.toolkit.selectedPlaceableUniqueId = self.selectedUniqueId
    self.toolkit.selectedPlaceableRuntimeKey = self.selectedRuntimeKey
    local selectedNode = nil
    if fenceSeries ~= nil and fenceSeries.node ~= nil and entityExists(fenceSeries.node) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = fenceSeries.runtimeKey
        self.selectedFenceSeriesIndex = fenceSeries.index
        self.toolkit:selectScenegraphNodeFromUI(fenceSeries.node, true)
        selectedNode = fenceSeries.node
        self.toolkit:setUIStatus(MPTLocalization.text("sectionSelected", "name", string.format("fenceSeries_%03d", fenceSeries.index)))
    elseif fenceGate ~= nil and fenceGate.node ~= nil and entityExists(fenceGate.node) then
        self.selectedFencePointRuntimeKey = nil
        self.selectedFencePointIndex = nil
        self.selectedFenceGateRuntimeKey = fenceGate.runtimeKey
        self.selectedFenceGateSegmentIndex = fenceGate.segmentIndex
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectScenegraphNodeFromUI(fenceGate.node, true)
        selectedNode = fenceGate.node
        self.toolkit:setUIStatus(MPTLocalization.text("gateSelected", "name", string.format("gate_%03d", fenceGate.segmentIndex)))
    elseif fencePoint ~= nil and fencePoint.node ~= nil and entityExists(fencePoint.node) then
        self.selectedFencePointRuntimeKey = fencePoint.runtimeKey
        self.selectedFencePointIndex = fencePoint.index
        self.selectedFenceGateRuntimeKey = nil
        self.selectedFenceGateSegmentIndex = nil
        self.selectedFenceSeriesRuntimeKey = nil
        self.selectedFenceSeriesIndex = nil
        self.toolkit:selectScenegraphNodeFromUI(fencePoint.node, true)
        selectedNode = fencePoint.node
        self.toolkit:setUIStatus(fencePoint.editable and MPTLocalization.text("pointSelected", "name", fencePoint.name)
            or MPTLocalization.text("lockedSelected", "name", fencePoint.name))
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
    self:refreshDetails()
    self.toolkit:jumpCameraToNodeIfEnabled(selectedNode)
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

local function createCoordinateFields(parent, title, px)
    UILabel.new(parent, title, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, px(24), BorderDirection.TOP, 6)
    local fields = {}
    for _, key in ipairs({"vector", "x", "y", "z"}) do
        local row = UIColumnLayoutSizer.new()
        UIPanel.new(parent, row, -1, -1, -1, px(25), BorderDirection.BOTTOM, 2)
        local label = key == "vector" and "XYZ" or key:upper()
        UILabel.new(row, label, false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, px(32), -1, BorderDirection.RIGHT, 3)
        -- GE disables selection in native read-only fields. Keep the text selectable
        -- and restore any edit immediately without ever writing to the point model.
        local field = UITextArea.new(row, "", TextAlignment.LEFT, false, false, -1, -1, px(150), -1, BorderDirection.NONE, 0, 1)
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

local choices = {MPTLocalization.text("unset"), MPTLocalization.text("no"), MPTLocalization.text("yes")}
-- GE 10.0.14 takes a zero-based default but returns a one-based selection.
local indices = {unset = 0, ["false"] = 1, ["true"] = 2}

local function detailRoot(ui)
    local item = ui.placeableList:getSelectedItem()
    local entry = ui.itemToEntry and ui.itemToEntry[tostring(item)]
    if entry and ui.entryRootItems[entry.runtimeKey] == item and ui.selectedRuntimeKey == entry.runtimeKey then
        -- A partial tree refresh can leave the row pointing at the previous cache.
        -- Never follow a recycled runtime key to a different placeable.
        local current = ui.toolkit.placeablesByRuntimeKey[entry.runtimeKey]
        if current and current.uniqueId == entry.uniqueId and current.filename == entry.filename
            and current.modName == entry.modName and current.isPreplaced == entry.isPreplaced then
            return current
        end
    end
end

local function editableRoot(ui, entry, draft)
    local t = ui.toolkit
    if t.detailPending then return nil, MPTLocalization.text("pending") end
    if t.previewLoadTask or t.rebuildingPreviews then return nil, MPTLocalization.text("loading") end
    local node, reason = MPTPlaceableDetail.target(t, entry, draft)
    if not node then return nil, reason end
    if detailRoot(ui) ~= entry or getNumSelected() ~= 1 or getSelection(0) ~= node then
        return nil, MPTLocalization.text("matching")
    end
    return node
end

local function detailStatus(reason, dirty)
    if reason then return tostring(reason) end
    return dirty and MPTLocalization.text("dirty") or MPTLocalization.text("clean")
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
    local sourceLabel = entry and MPTLocalization.sourceLabel(entry.sourceType)
    panel.title:setText(entry and (sourceLabel .. " / " .. M79Utils.getPlaceableDisplayName(entry)) or MPTLocalization.text("details"))
    panel.id:setText(entry and tostring(entry.uniqueId or MPTLocalization.text("noId")) or MPTLocalization.text("selectRoot"))
    panel.status:setText(detailStatus(reason, draft))
    local differs, imageDiffers = false, false
    panel.hint:setText(entry and entry.isPreplaced and MPTLocalization.text("mapHint") or MPTLocalization.text("fieldsHint"))
    for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local key = def.field
        local enabled = node ~= nil and MPTPlaceableMetadata.canEdit(entry, key)
        local mismatch = enabled and MPTPlaceableMetadata.nodeDiffers(entry, def, node)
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
        control:setEnabled(enabled)
    end
    local imageEnabled = node ~= nil and MPTPlaceableMetadata.canEdit(entry, "customImageFilename")
    panel.browse:setEnabled(imageEnabled)
    panel.remove:setEnabled(imageEnabled and (entry.xmlMetadata.customImageElementExists or panel.imagePath ~= ""))
    panel.reset:setEnabled(draft ~= nil and not t.detailPending)
    panel.save:setEnabled(t.detailPending ~= nil or (node ~= nil and draft ~= nil))
    if entry and entry.xmlMetadata.customImageElementExists and panel.imagePath == "" then
        panel.hint:setText(draft and draft.edits.customImageFilename and MPTLocalization.text("removeHint") or MPTLocalization.text("emptyImage"))
    end
    if differs then
        panel.hint:setText(imageDiffers and MPTLocalization.text("imageDiffers") or MPTLocalization.text("differs"))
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
    elseif not MPTPlaceableDetail.set(draft, key, input) then return ui:refreshDetails() end
    t.detailRevision = (t.detailRevision or 0) + 1
    t.detailDrafts[entry.uniqueId] = next(draft.edits) and draft or nil
    local dirty = next(draft.edits) ~= nil
    p.reset:setEnabled(dirty)
    p.save:setEnabled(dirty)
    p.status:setText(detailStatus(nil, dirty))
end

local function browseImage(ui)
    local t, p = ui.toolkit, ui.detailPanel
    local entry = p.entry
    if not p.node or not MPTPlaceableMetadata.canEdit(entry, "customImageFilename") then return end
    local snapshot = MPTPlaceableDetail.begin(t, entry, p.node)
    local roots = MPTPlaceableDetail.imageRoots(t, entry)
    if not roots[1] then return t:setUIError(MPTLocalization.text("mapMissing")) end
    local start = MPTPlaceableDetail.imageStart(t, p.imagePath, roots[1].directory)
    local selected = openFileDialog(start, MPTLocalization.text("imageFilter"))
    if isBlank(selected) then return end
    if editableRoot(ui, entry, snapshot) ~= snapshot.node then return t:setUIError(MPTLocalization.text("targetChanged")) end
    local relative, err = MPTPlaceableDetail.imageReference(selected, roots, fileExists)
    if not relative then return t:setUIError(err) end
    t.lastImageFolder = M79Utils.dirname(selected)
    editDetail(ui, "customImageFilename", relative)
    local draft = t.detailDrafts[entry.uniqueId]
    if draft then draft.imageFile = selected end
    ui:refreshDetails()
end

local function buildDetails(ui, parent, px)
    -- Leave room for both action rows in a 672-unit high GE work area.
    local p, t = {labels = {}}, ui.toolkit
    ui.detailPanel = p
    local function label(text)
        return UILabel.new(parent, text, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, px(300), px(20), BorderDirection.BOTTOM, 1)
    end
    p.title, p.id, p.status, p.hint = label(MPTLocalization.text("details")), label(""), label(""), label("")
    for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
        local key = def.field
        p.labels[key] = label(key)
        if def.optionalUserAttribute then
            local choice = UIChoice.new(parent, choices, 0, -1, -1, -1, px(27), BorderDirection.BOTTOM, 2)
            p[key] = choice
            choice:setOnChangeCallback(function()
                editDetail(ui, key, MPTPlaceableDetail.booleanOptions[choice:getValue()])
            end)
        else
            local field = UITextArea.new(parent, "", TextAlignment.LEFT, false, false, -1, -1, -1, px(27), BorderDirection.BOTTOM, 2)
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
        UIPanel.new(parent, row, -1, -1, -1, px(30), BorderDirection.BOTTOM, 2)
        return UIButton.new(row, left, first, t, -1, -1, -1, px(28), BorderDirection.RIGHT, 4, 1),
            UIButton.new(row, right, second, t, -1, -1, -1, px(28), BorderDirection.NONE, 0, 1)
    end
    p.browse, p.remove = actions(MPTLocalization.text("browseImage"), MPTLocalization.text("removeImage"), function() browseImage(ui) end, function()
        editDetail(ui, "customImageFilename", "", true)
        ui:refreshDetails()
    end)
    p.reset, p.save = actions(MPTLocalization.text("reset"), MPTLocalization.text("saveMetadata"), function()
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
        if ok then t:setUIStatus(MPTLocalization.text("synced"))
        else t:setUIError(tostring(reason)) end
    end)
    ui:refreshDetails()
end

local detailViews = {"automatic", "integrated", "separate"}

local function applyDetailView(ui, width)
    local settings = ui.toolkit.settings
    local integrated = settings.detailView == "integrated"
        or (settings.detailView ~= "separate" and width >= ui.integratedDetailWidth)
    if ui.detailsIntegrated == integrated then return end
    ui.detailsIntegrated = integrated
    if integrated and ui.detailWindow then ui.detailWindow:close() end
    ui.detailColumn:setVisible(integrated)
    ui.detailButton:setVisible(not integrated)
    if not ui.detailWindow then ui.detailPanel = integrated and ui.inlineDetails or nil end
    ui:refreshDetails()
end

local function addDetailPanel(ui, lists, left, px)
    ui.integratedDetailWidth = px(1080)
    local right = UIRowLayoutSizer.new()
    ui.detailColumn = UIPanel.new(lists, right, -1, -1, px(360), -1, BorderDirection.LEFT, 10, 0)
    buildDetails(ui, right, px)
    ui.inlineDetails = ui.detailPanel
    ui.detailButton = UIButton.new(left, MPTLocalization.text("details") .. "...", function()
        if ui.detailWindow then return end
        local frame = UIRowLayoutSizer.new()
        local window = UIWindow.new(frame, MPTLocalization.text("details"), true, false, -1, -1, px(400), px(560))
        ui.detailWindow = window
        local rows = UIRowLayoutSizer.new()
        UIPanel.new(frame, rows, -1, -1, px(360), px(530), BorderDirection.ALL, 10, 1)
        buildDetails(ui, rows, px)
        window:setOnCloseCallback(function() ui.detailPanel, ui.detailWindow = nil, nil end)
        window:showWindow()
    end, ui.toolkit, -1, -1, -1, px(28))
    applyDetailView(ui, ui.toolkit.settings.windowWidth)
end

-- GE exposes fold events, but no getter. Native item handles expire on close.
local treeGroups = {"entryRootItems", "fencePointParents", "fenceSeriesItems"}

function MPTUI:captureTreeState()
    local state = {sourceFilter = self.sourceFilter, groupFolds = self.groupFolds}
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
local function windowBounds(settings)
    -- GE sizes text at process startup. A later Windows scale change can instead
    -- scale the whole window. Measure a native label, not the desktop resolution.
    local rows = UIRowLayoutSizer.new()
    local probe = UIWindow.new(rows, "Layout", true, false, 0, 0, 1, 1)
    UIPanel.new(rows, UIRowLayoutSizer.new(), -1, -1, 500, 300, BorderDirection.NONE, 0)
    probe:fit()
    local outerWidth, base = probe:getSize()
    -- Modal windows fit to their content when shown. Convert saved outer
    -- sizes back to client sizes using this same native frame measurement.
    MPTDialog.frameWidth, MPTDialog.frameHeight = outerWidth - 500, base - 300
    UILabel.new(rows, "XYZ", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.NONE, 0)
    probe:fit()
    local _, measured = probe:getSize()
    UIPanel.new(rows, UIRowLayoutSizer.new(), -1, -1, 10000, 10000, BorderDirection.NONE, 0, 1)
    probe:fit()
    local width, height = probe:getSize()
    probe:close()
    -- A normal line is 18-19 units. Round to the nearest quarter step.
    local scale = math.max(1, math.floor((measured - base) * 4 / 18.5 + 0.5) / 4)
    local function px(value) return math.floor(value * scale + 0.5) end
    local x, y = settings.windowX, settings.windowY
    local w = math.max(settings.windowWidth, px(MPTUI.PATH_FIELD_MINIMUM_WIDTH + MPTUI.TOOLBAR_WIDTH + MPTUI.WINDOW_PATH_FIELD_OFFSET))
    local h = math.max(settings.windowHeight, px(MPTUI.LIST_MINIMUM_HEIGHT + MPTUI.WINDOW_FIXED_HEIGHT))
    -- Keep GE's default placement and explicit secondary-monitor offsets.
    if x == -1 and y == -1 then
        if w > width or h > height then x, y = 0, 0 end
    elseif x < 0 or y < 0 then
        return x, y, w, h, px
    end
    if x >= 0 and y >= 0 then
        x, y = math.max(0, math.min(x, width - w)), math.max(0, math.min(y, height - h))
    end
    return x, y, math.min(width, w), math.min(height, h), px
end

function MPTUI:buildWindow()
    local owner = self.toolkit
    local frame = UIRowLayoutSizer.new()
    local x, y, width, height, px = windowBounds(owner.settings)
    MPTDialog.px = px
    print(string.format("[MPT] layout target %d x %d at %d%% text scale", width, height, px(100)))
    owner.window = UIWindow.new(frame, "Mod-Placeable Toolkit", true, false, x, y, width, height)
    -- The saved startup size must not become the minimum size on the next open.
    owner.window:enableAutoMinSize(false)
    local border = UIRowLayoutSizer.new()
    UIPanel.new(frame, border, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local layout = UIColumnLayoutSizer.new()
    UIPanel.new(border, layout, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)

    local toolbar = UIRowLayoutSizer.new()
    UIPanel.new(layout, toolbar, -1, -1, px(MPTUI.TOOLBAR_WIDTH), -1, BorderDirection.RIGHT, 8)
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
        px(26),
        BorderDirection.BOTTOM,
        5
    )
    self.mapNameLabel:setBold(true)

    local function addButtonGroup(parent, title, color, actions, borderDirection)
        local group = UIRowLayoutSizer.new()
        local panel = UIPanel.new(parent, group, -1, -1, -1, -1, borderDirection, 8)
        local heading = UILabel.new(group, title, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, px(22), BorderDirection.BOTTOM, 3)
        for _, action in ipairs(actions) do
            if action.spacingBefore ~= nil and action.spacingBefore > 0 then
                local spacer = UIRowLayoutSizer.new()
                UIPanel.new(group, spacer, -1, -1, -1, action.spacingBefore, BorderDirection.NONE, 0)
            end
            local button = UIButton.new(group, action.label, action.callback, owner, -1, -1, -1, px(MPTUI.TOOLBAR_BUTTON_HEIGHT), BorderDirection.BOTTOM, 3)
            local buttonColor = action.color or color
            button:setBackgroundColor(buttonColor[1], buttonColor[2], buttonColor[3], 1)
            if action.ownerField ~= nil then owner[action.ownerField] = button end
        end
        return panel, heading
    end

    addButtonGroup(toolbar, MPTLocalization.text("data"), MPTUI.BUTTON_GROUP_COLORS.data, {
        {label = MPTLocalization.text("reload"), callback = function() owner:reloadFromUI() end},
        {label = MPTLocalization.text("validate"), callback = function() owner:validateDataFromUI() end},
        {
            label = MPTLocalization.text("clear"),
            callback = function() owner:clearTemporaryPreviewNodes(true) end,
            color = MPTUI.BUTTON_GROUP_COLORS.all
        }
    }, BorderDirection.BOTTOM)

    addButtonGroup(toolbar, MPTLocalization.text("save"), MPTUI.BUTTON_GROUP_COLORS.selected, {
        {label = MPTLocalization.text("saveSelection"), callback = function() owner:saveSelectedChangesFromUI() end},
        {
            label = MPTLocalization.text("saveAll"),
            callback = function() owner:syncAllFromUI() end,
            color = MPTUI.BUTTON_GROUP_COLORS.all
        }
    }, BorderDirection.BOTTOM)

    local tabBar = UIColumnLayoutSizer.new()
    UIPanel.new(toolbar, tabBar, -1, -1, -1, px(MPTUI.TOOLBAR_BUTTON_HEIGHT), BorderDirection.BOTTOM, 8)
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
            px(MPTUI.TOOLBAR_BUTTON_HEIGHT),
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
    addButtonGroup(placeablesTab, MPTLocalization.text("add"), MPTUI.BUTTON_GROUP_COLORS.data, {
        {label = MPTLocalization.text("addMod"), callback = function() owner:addModPlaceableFromUI() end},
        {label = MPTLocalization.text("reference"), callback = function() owner:addReferencedPlaceableFromUI() end},
        {label = MPTLocalization.text("import"), callback = function() owner:addImportedPlaceableFromUI() end},
        {label = MPTLocalization.text("savegame"), callback = function() owner:importSavegamePlaceablesFromUI() end}
    }, BorderDirection.BOTTOM)
    addButtonGroup(placeablesTab, MPTLocalization.text("selected"), MPTUI.BUTTON_GROUP_COLORS.selected, {
        {label = MPTLocalization.text("retry"), callback = function() owner:retrySelectedPreviewFromUI() end},
        {label = MPTLocalization.text("convert"), callback = function() owner:convertSelectedPlaceableFromUI() end},
        {
            label = MPTLocalization.text("delete"),
            callback = function() owner:deleteSelectedPlaceableFromUI() end,
            color = MPTUI.BUTTON_GROUP_COLORS.delete,
            spacingBefore = MPTUI.DELETE_BUTTON_TOP_SPACING
        }
    }, BorderDirection.NONE)

    local fenceTab = createToolbarTab("fence")
    local switchRow = UIColumnLayoutSizer.new()
    local switchPanel = UIPanel.new(fenceTab, switchRow, -1, -1, -1, px(MPTUI.TOOLBAR_BUTTON_HEIGHT), BorderDirection.BOTTOM, 3)
    self.panelLengthCheckbox = UICheckBox.new(fenceTab, MPTLocalization.text("autoPanelLength"), -1, -1, -1, px(22))
    self.panelLengthCheckbox:setValue(owner.settings.autoPanelLength ~= false)
    self.panelLengthCheckbox:setOnChangeCallback(function()
        owner.settings.autoPanelLength = self.panelLengthCheckbox:getValue()
        owner:saveSettings()
    end)
    local editing, heading = addButtonGroup(fenceTab, MPTLocalization.text("editFence"), MPTUI.BUTTON_GROUP_COLORS.fence, {
        {label = MPTLocalization.text("insertFence"), callback = function() owner:addFenceFromCatalogFromUI() end},
        {label = MPTLocalization.text("insertSection"), callback = function() owner:insertNewFenceSeriesFromUI() end},
        {label = MPTLocalization.text("insertSegment"), callback = function() owner:editSelectedFencePointFromUI("insert") end},
        {label = MPTLocalization.text("insertGate"), callback = function() owner:insertGateAtSelectedPointFromUI() end},
        {label = MPTLocalization.text("preview"), callback = function() owner:updateSelectedFencePreviewFromUI() end},
        {label = MPTLocalization.text("reverse"), callback = function() owner:reverseSelectedFenceSeriesFromUI() end},
        {label = MPTLocalization.text("openClose"), callback = function() owner:openSelectedFenceSeriesAtPointFromUI() end},
        {
            label = MPTLocalization.text("deleteSegment"),
            callback = function() owner:editSelectedFencePointFromUI("delete") end,
            color = MPTUI.BUTTON_GROUP_COLORS.delete,
            spacingBefore = MPTUI.DELETE_BUTTON_TOP_SPACING
        }
    }, BorderDirection.NONE)

    local positions = UIRowLayoutSizer.new()
    local coordinates = UIPanel.new(fenceTab, positions, -1, -1, -1, -1, BorderDirection.NONE, 0)
    self.pointFields = createCoordinateFields(positions, MPTLocalization.text("modelPosition"), px)
    self.gateEndFields = createCoordinateFields(positions, MPTLocalization.text("gateEnd"), px)

    -- The toolbar needs about 900 logical pixels for all actions and both gate ends.
    local compact, showCoordinates = nil, false
    local editButton, coordinateButton
    local function updateFenceLayout()
        switchPanel:setVisible(compact)
        heading:setVisible(not compact)
        editing:setVisible(not compact or not showCoordinates)
        coordinates:setVisible(not compact or showCoordinates)
        editButton:setEnabled(showCoordinates)
        coordinateButton:setEnabled(not showCoordinates)
        if owner.window:isVisible(true) then owner.window:refresh() end
    end
    local function addSwitch(label, show)
        return UIButton.new(switchRow, label, function()
            showCoordinates = show
            updateFenceLayout()
        end, owner, -1, -1, -1, px(MPTUI.TOOLBAR_BUTTON_HEIGHT), BorderDirection.NONE, 0, 1)
    end
    editButton = addSwitch(MPTLocalization.text("editing"), false)
    coordinateButton = addSwitch(MPTLocalization.text("coordinates"), true)
    local function applyFenceHeight(h)
        local small = h < px(955)
        if compact == small then return end
        compact = small
        updateFenceLayout()
    end

    local advancedTab = createToolbarTab("advanced")
    local viewIndex = 0
    for index, mode in ipairs(detailViews) do
        if owner.settings.detailView == mode then viewIndex = index - 1 end
    end
    UILabel.new(advancedTab, MPTLocalization.text("detailView"), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, px(22))
    local view = UIChoice.new(advancedTab, {MPTLocalization.text("automatic"), MPTLocalization.text("integrated"), MPTLocalization.text("separate")},
        viewIndex, -1, -1, -1, px(26), BorderDirection.BOTTOM, 8)
    view:setOnChangeCallback(function()
        owner.settings.detailView = detailViews[view:getValue()] or "automatic"
        applyDetailView(self, owner.window:getSize())
        owner.window:refresh()
        owner:saveSettings()
    end)
    addButtonGroup(advancedTab, MPTLocalization.text("tools"), MPTUI.BUTTON_GROUP_COLORS.all, {
        {label = MPTLocalization.text("terrainLevel"), callback = function() owner:levelTerrainFromUI(false) end},
        {label = MPTLocalization.text("terrainUndo"), callback = function() owner:levelTerrainFromUI(true) end},
        {label = MPTLocalization.text("editGroups"), callback = function() owner:editGroups() end},
        {label = MPTLocalization.text("dependencies"), callback = function() owner:CheckDependencies() end},
        {label = MPTLocalization.text("addIds"), callback = function() owner:promptAddMissingUniqueIds() end},
        {
            label = MPTLocalization.text("debugOff"),
            callback = function() owner:toggleDebugDraw() end,
            color = {0.9, 0.5, 0.5},
            ownerField = "debugDrawButton"
        },
        {label = MPTLocalization.text("resetSize"), callback = function() owner:resetWindowGeometry() end}
    }, BorderDirection.NONE)

    self:setToolbarTab(self.activeToolbarTab, false)

    local toolbarSpacer = UIRowLayoutSizer.new()
    UIPanel.new(toolbar, toolbarSpacer, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)

    local settings = UIRowLayoutSizer.new()
    UIPanel.new(rows, settings, -1, -1, -1, px(91), BorderDirection.BOTTOM, 8)
    local pathFieldWidth = math.max(px(MPTUI.PATH_FIELD_MINIMUM_WIDTH) - px(MPTUI.PATH_LABEL_WIDTH), width - px(MPTUI.TOOLBAR_WIDTH) - px(MPTUI.WINDOW_PATH_FIELD_OFFSET) - px(MPTUI.PATH_LABEL_WIDTH))
    local xmlSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, xmlSettings, -1, -1, -1, px(26), BorderDirection.BOTTOM, 3)
    UILabel.new(xmlSettings, MPTLocalization.text("mapXml"), false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, px(MPTUI.PATH_LABEL_WIDTH), -1, BorderDirection.RIGHT, 5)
    owner.placeablesConfigFilenameText = UITextArea.new(xmlSettings, owner.settings.placeablesConfigFilename, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(xmlSettings, MPTLocalization.text("browseXml"), function() owner:openPlaceablesXmlFromUI() end, owner, -1, -1, px(120), -1)
    local extractSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, extractSettings, -1, -1, -1, px(26), BorderDirection.NONE, 0)
    UILabel.new(extractSettings, MPTUI.MOD_EXTRACT_FOLDER_LABEL, false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, px(MPTUI.PATH_LABEL_WIDTH), -1, BorderDirection.RIGHT, 5)
    owner.modExtractFolderText = UITextArea.new(extractSettings, owner.settings.modExtractFolder, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(extractSettings, MPTLocalization.text("selectFolder"), function()
        local folder = openDirDialog(owner.settings.modExtractFolder)
        if not isBlank(folder) then owner:setModExtractFolder(folder) end
    end, owner, -1, -1, px(120), -1)
    local backupSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, backupSettings, -1, -1, -1, px(26), BorderDirection.NONE, 0)
    UILabel.new(backupSettings, MPTLocalization.text("backup"), false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, px(MPTUI.PATH_LABEL_WIDTH), -1, BorderDirection.RIGHT, 5)
    owner.backupFolderText = UITextArea.new(backupSettings, owner:getBackupFolder(), TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(backupSettings, MPTLocalization.text("chooseBackup"), function()
        local folder = openDirDialog(owner:getBackupFolder())
        if not isBlank(folder) then owner:setBackupFolder(folder) end
    end, owner, -1, -1, px(120), -1)

    local lists = UIColumnLayoutSizer.new()
    -- UIWindow is fitted to its child layout. Account for the fixed controls,
    -- borders and title bar so the resulting outer size matches the saved size.
    local listHeight = math.max(1, height - px(MPTUI.WINDOW_FIXED_HEIGHT))
    UIPanel.new(rows, lists, -1, -1, -1, listHeight, BorderDirection.BOTTOM, 8, 1)
    local sourceRow = UIColumnLayoutSizer.new()
    local left = UIRowLayoutSizer.new()
    UIPanel.new(lists, left, -1, -1, px(390), -1, BorderDirection.NONE, 0, 1)
    UIPanel.new(left, sourceRow, -1, -1, -1, px(28), BorderDirection.BOTTOM, 5, 0)
    self.sourceListLabel = UILabel.new(sourceRow, self:getSourceListTitle(), false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, -1, -1, BorderDirection.RIGHT, 8)
    self.sourceChoice = UIChoice.new(sourceRow, {}, 0, -1, -1, -1, px(27), BorderDirection.NONE, 0, 1)
    local groupRow = UIColumnLayoutSizer.new()
    self.groupPanel = UIPanel.new(sourceRow, groupRow, -1, -1, px(120), -1, BorderDirection.LEFT, 6, 0)
    self.groupCheckbox = UICheckBox.new(groupRow, MPTLocalization.text("xmlGroups"), -1, -1, -1, -1)
    self.groupCheckbox:setValue(owner.settings.showGroups == true)
    self.groupCheckbox:setOnChangeCallback(function()
        owner.settings.showGroups = self.groupCheckbox:getValue()
        self:refreshWidgets(false, true)
        owner:saveSettings()
    end)
    self.groupHint = UILabel.new(groupRow, MPTLocalization.text("groupsInactive"), false, TextAlignment.LEFT, VerticalAlignment.CENTER)
    UIButton.new(sourceRow, MPTLocalization.text("groupShortcut"), function() owner:editGroups() end,
        owner, -1, -1, px(88), px(27), BorderDirection.LEFT, px(4))
    local placeableColumn = UIRowLayoutSizer.new()
    UIPanel.new(left, placeableColumn, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local placeableHeader = UIColumnLayoutSizer.new()
    UIPanel.new(placeableColumn, placeableHeader, -1, -1, -1, px(24), BorderDirection.BOTTOM, 3)
    self.placeableListLabel = UILabel.new(placeableHeader, self:getPlaceableListTitle(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.RIGHT, 5, 1)
    self.commentCheckbox = UICheckBox.new(placeableHeader, MPTLocalization.text("xmlComments"), -1, -1, -1, -1)
    self.commentCheckbox:setValue(owner.settings.showComments == true)
    self.commentCheckbox:setOnChangeCallback(function()
        owner.settings.showComments = self.commentCheckbox:getValue()
        self:refreshWidgets(false, true)
        owner:saveSettings()
    end)
    local jumpToSizer = UIRowLayoutSizer.new()
    local jumpToPanel = UIPanel.new(placeableHeader, jumpToSizer, -1, -1, px(115), -1, BorderDirection.ALL, 3)
    jumpToPanel:setBackgroundColor(0.82, 0.9, 1, 1)
    self.jumpToCheckbox = UICheckBox.new(jumpToSizer, MPTLocalization.text("jump"), -1, -1, -1, -1)
    self.jumpToCheckbox:setValue(owner.settings.autoJump == true)
    self.jumpToCheckbox:setOnChangeCallback(function()
        owner:setAutoJump(self.jumpToCheckbox:getValue())
    end)
    local fencePointJumpSizer = UIRowLayoutSizer.new()
    local fencePointJumpPanel = UIPanel.new(placeableHeader, fencePointJumpSizer, -1, -1, px(155), -1, BorderDirection.ALL, 3)
    fencePointJumpPanel:setBackgroundColor(0.88, 0.78, 0.62, 1)
    self.fencePointJumpCheckbox = UICheckBox.new(fencePointJumpSizer, MPTLocalization.text("jumpFence"), -1, -1, -1, -1)
    self.fencePointJumpCheckbox:setValue(owner.settings.autoJumpFencePoints ~= false)
    self.fencePointJumpCheckbox:setOnChangeCallback(function()
        owner:setAutoJumpFencePoints(self.fencePointJumpCheckbox:getValue())
    end)
    self.placeableList = UITree.new(placeableColumn, MPTLocalization.text("objects"), -1, -1, -1, -1, BorderDirection.NONE, 1, 1)
    self.rootItems, self.renderedKeys = {}, nil
    self.sourceChoice:setOnChangeCallback(function() self:onSourceChanged() end)
    self.foldStates = {}
    self.placeableList:setOnItemFoldStateChangedCallback(function(item, expanded)
        self.foldStates[tostring(item)] = expanded
        local key = self.itemToGroup and self.itemToGroup[tostring(item)]
        if key and not self.rebuildingWidgets then
            self.groupFolds[key] = expanded
            if expanded then revealGroup(self, key) end
        end
    end)
    self.placeableList:setOnItemSelectCallback(function() self:onPlaceableChanged() end)

    addDetailPanel(self, lists, left, px)
    local statusRow = UIColumnLayoutSizer.new()
    UIPanel.new(rows, statusRow, -1, -1, -1, px(24), BorderDirection.NONE, 0)
    self.statusLabel = UILabel.new(statusRow, self:getSummary(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    self:refreshWidgets()
    owner.window:setOnCloseCallback(function() owner:onClose() end)
    applyFenceHeight(height)
    owner.window:showWindow()
    -- GE may include hidden controls in the initial frame. Fit once to the work
    -- area before choosing the final layout, never on user resize or tab change.
    local _, initialHeight = owner.window:getSize()
    if initialHeight > height then owner.window:fit() end
    local actualWidth, actualHeight = owner.window:getSize()
    applyDetailView(self, actualWidth)
    applyFenceHeight(actualHeight)
    owner.window:setOnResizeCallback(function(width, height)
        if width > 0 then applyDetailView(self, width) end
        if height and height > 0 then applyFenceHeight(height) end
    end)
    print(string.format("[MPT] requested window size %d x %d; initialized to %d x %d", owner.settings.windowWidth, owner.settings.windowHeight, actualWidth, actualHeight))
end
