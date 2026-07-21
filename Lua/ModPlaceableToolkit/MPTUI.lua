-- Author: Morima79
-- Name: MPTUI
-- Description: Main window and read-only list model for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTUI = {}
MPTUI.__index = MPTUI
MPTUI.LIST_MINIMUM_HEIGHT = 780
MPTUI.WINDOW_FIXED_HEIGHT = 279
MPTUI.PATH_FIELD_MINIMUM_WIDTH = 650
MPTUI.WINDOW_PATH_FIELD_OFFSET = 161

MPTUI.STATUS_COLORS = {
    error = {0.85, 0.15, 0.15},
    warning = {0.9, 0.55, 0.1},
    ready = {0.1, 0.65, 0.2},
    selected = {0.15, 0.4, 0.9}
}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

function MPTUI.new(toolkit)
    local self = setmetatable({}, MPTUI)
    self.toolkit = toolkit
    self.sourceFilter = "all"
    self.sources = {}
    self.visibleEntries = {}
    self.selectedUniqueId = nil
    self:rebuildModel()
    return self
end

function MPTUI:getEntryStatus(entry)
    local status = entry.status or {}
    if status.missingUniqueId or status.duplicateUniqueId or status.missingMod or status.missingXml then
        return "error", "ERROR"
    end
    if not status.previewLoaded then
        return "warning", "NOT LOADED"
    end
    return "ready", "READY"
end

function MPTUI:matchesFilter(entry)
    if self.sourceFilter == "all" then
        return true
    elseif self.sourceFilter == "basegame" or self.sourceFilter == "map" then
        return entry.sourceType == self.sourceFilter
    end
    return entry.sourceType == "mod" and entry.modName == self.sourceFilter
end

function MPTUI:rebuildModel()
    self.sources = {
        {key = "all", label = "All"},
        {key = "basegame", label = "Basegame"},
        {key = "map", label = "Map"}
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
    table.sort(self.visibleEntries, function(a, b)
        local aName = a.displayName or a.uniqueId or a.filename or ""
        local bName = b.displayName or b.uniqueId or b.filename or ""
        return string.lower(aName) < string.lower(bName)
    end)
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

function MPTUI:formatEntry(entry)
    local _, statusLabel = self:getEntryStatus(entry)
    local name = entry.displayName or entry.nameL10nKey or ""
    if isBlank(name) then name = "(unnamed)" end
    local identity = not isBlank(entry.uniqueId) and entry.uniqueId or (tostring(entry.runtimeKey) .. " (temporary)")
    return string.format("%-10s | %s | %s | %s", statusLabel, name, identity, tostring(entry.filename or "-"))
end

function MPTUI:refreshWidgets(refreshSources)
    self.rebuildingWidgets = true
    self:rebuildModel()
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
        self.itemToEntry = {}
        for _, entry in ipairs(self.visibleEntries) do
            local itemId = self.placeableList:appendItem(self:formatEntry(entry), root)
            self.itemToEntry[tostring(itemId)] = entry
            local severity = self:getEntryStatus(entry)
            local color = MPTUI.STATUS_COLORS[severity]
            self.placeableList:setItemBackgroundColor(itemId, color[1], color[2], color[3])
        end
        self.placeableList:scrollToTop()
    end
    if self.statusLabel ~= nil then self.statusLabel:setText(self:getSummary()) end
    self.rebuildingWidgets = false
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
    self.selectedUniqueId = entry ~= nil and entry.uniqueId or nil
    self.selectedRuntimeKey = entry ~= nil and entry.runtimeKey or nil
    self.toolkit.selectedPlaceableUniqueId = self.selectedUniqueId
    self.toolkit.selectedPlaceableRuntimeKey = self.selectedRuntimeKey
    if not isBlank(self.selectedRuntimeKey) then self.toolkit:selectPlaceableFromUI(self.selectedRuntimeKey) end
end

function MPTUI:buildWindow()
    local owner = self.toolkit
    local frame = UIRowLayoutSizer.new()
    owner.window = UIWindow.new(frame, "Mod-Placeable Toolkit", true, false, owner.settings.windowX, owner.settings.windowY, owner.settings.windowWidth, owner.settings.windowHeight)
    local border = UIRowLayoutSizer.new()
    UIPanel.new(frame, border, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    local rows = UIRowLayoutSizer.new()
    UIPanel.new(border, rows, -1, -1, -1, -1, BorderDirection.ALL, 10, 1)

    local toolbar = UIGridSizer.new(4, 2, 4, 4)
    UIPanel.new(rows, toolbar, -1, -1, -1, 110, BorderDirection.BOTTOM, 8)
    UIButton.new(toolbar, "Reload XML", function() owner:reloadFromUI() end, owner)
    UIButton.new(toolbar, "Open XML", function() owner:openPlaceablesXmlFromUI() end, owner)
    UIButton.new(toolbar, "Load Preview", function() owner:loadSelectedPreviewFromUI() end, owner)
    UIButton.new(toolbar, "Sync selected", function() owner:syncSelectedFromUI() end, owner)
    UIButton.new(toolbar, "Sync all", function() owner:syncAllFromUI() end, owner)
    UIButton.new(toolbar, "Clear Preview Nodes", function() owner:clearTemporaryPreviewNodes(true) end, owner)
    UIButton.new(toolbar, "Validate", function() owner:runReadOnlyValidation() end, owner)
    UIButton.new(toolbar, "Dependencies", function() owner:CheckDependencies() end, owner)

    local settings = UIRowLayoutSizer.new()
    UIPanel.new(rows, settings, -1, -1, -1, 62, BorderDirection.BOTTOM, 8)
    local pathFieldWidth = math.max(MPTUI.PATH_FIELD_MINIMUM_WIDTH, (owner.settings.windowWidth or 1050) - MPTUI.WINDOW_PATH_FIELD_OFFSET)
    local xmlSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, xmlSettings, -1, -1, -1, 26, BorderDirection.BOTTOM, 3)
    owner.placeablesConfigFilenameText = UITextArea.new(xmlSettings, owner.settings.placeablesConfigFilename, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(xmlSettings, "Browse XML", function() owner:openPlaceablesXmlFromUI() end, owner, -1, -1, 120, -1)
    local extractSettings = UIColumnLayoutSizer.new()
    UIPanel.new(settings, extractSettings, -1, -1, -1, 26, BorderDirection.NONE, 0)
    owner.modExtractFolderText = UITextArea.new(extractSettings, owner.settings.modExtractFolder, TextAlignment.LEFT, true, false, -1, -1, pathFieldWidth, -1, BorderDirection.RIGHT, 5, 1)
    UIButton.new(extractSettings, "Extract Folder", function()
        local folder = openDirDialog(owner.settings.modExtractFolder)
        if not isBlank(folder) then owner:setModExtractFolder(folder) end
    end, owner, -1, -1, 120, -1)

    local lists = UIColumnLayoutSizer.new()
    -- UIWindow is fitted to its child layout. Account for the fixed controls,
    -- borders and title bar so the resulting outer size matches the saved size.
    local listHeight = math.max(MPTUI.LIST_MINIMUM_HEIGHT, (owner.settings.windowHeight or 1000) - MPTUI.WINDOW_FIXED_HEIGHT)
    UIPanel.new(rows, lists, -1, -1, -1, listHeight, BorderDirection.BOTTOM, 8, 1)
    self.sourceList = UIList.new(lists, -1, -1, 220, -1, BorderDirection.RIGHT, 5, 0)
    self.placeableList = UITree.new(lists, "Placeables", -1, -1, -1, -1, BorderDirection.NONE, 1, 1)
    self.sourceList:setOnChangeCallback(function() self:onSourceChanged() end, self)
    self.placeableList:setOnItemSelectCallback(function() self:onPlaceableChanged() end)

    local statusRow = UIColumnLayoutSizer.new()
    UIPanel.new(rows, statusRow, -1, -1, -1, 24, BorderDirection.NONE, 0)
    self.statusLabel = UILabel.new(statusRow, self:getSummary(), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.RIGHT, 8, 1)
    UIButton.new(statusRow, "Reset Window Size", function() owner:resetWindowGeometry() end, owner, -1, -1, 150, -1)
    self:refreshWidgets()
    owner.window:setOnCloseCallback(function() owner:onClose() end)
    owner.window:showWindow()
    local actualWidth, actualHeight = owner.window:getSize()
    print(string.format("ModPlaceableToolkit: requested window size %d x %d; initialized to %d x %d", owner.settings.windowWidth, owner.settings.windowHeight, actualWidth, actualHeight))
end
