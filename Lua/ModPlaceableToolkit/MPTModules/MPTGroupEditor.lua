-- Author: Morima79
-- Name: MPTGroupEditor
-- Description: Placeable group operations and membership preview
-- Hide: yes
-- Version: 1.0.0

-- One operation per immutable XML snapshot. All member indices are zero-based.
MPTGroupEditor = {}

local function section(draft, ordinal)
    local marker, following = draft.markers[ordinal], draft.markers[ordinal + 1]
    if marker and marker.name ~= "" and following and marker.before < following.before then
        return {first = marker.before, last = following.before - 1, name = marker.name}
    end
end

local function plan(draft, action, ordinal, first, last, name)
    local invalid = MPTLocalization.message("groupBadEdit")
    local markers = draft.markers
    local current = section(draft, ordinal)
    if action ~= "create" and not current then return nil, invalid end
    if action == "create" or action == "rename" or action == "split" then
        if not name or name:find("[%c]") then return nil, invalid end
        name = name:match("^%s*(.-)%s*$")
        if name == "" then return nil, MPTLocalization.message("groupNameHint") end
    end
    local previous, following = markers[ordinal - 1], markers[ordinal + 1]
    local adjacent = previous and previous.name ~= ""
    if action == "rename" then
        if name == current.name then return nil, MPTLocalization.message("groupNoChange") end
        return {{marker = ordinal, name = name}}
    elseif action == "split" then
        if first <= current.first or first > current.last then return nil, MPTLocalization.message("groupSplitHint") end
        return {{before = first, name = name}}
    elseif action == "dissolve" then
        local edits = {adjacent and {marker = ordinal, name = ""} or {marker = ordinal, remove = true}}
        if following.name == "" then edits[2] = {marker = ordinal + 1, remove = true} end
        return edits
    end
    if first < 0 or last >= draft.count or first > last then return nil, MPTLocalization.message("groupRange") end
    local stop = last + 1
    local conflict = MPTLocalization.message("groupOverlap")
    if action == "create" then
        local edits = {{before = first, name = name}}
        if draft.groups[first] then return nil, conflict end
        for _, marker in ipairs(markers) do
            if marker.before > first and marker.before < stop then return nil, conflict end
            if marker.before == stop then return edits end
        end
        edits[2] = {before = stop, name = ""}
        return edits
    end
    if action ~= "resize" then return nil, invalid end
    if first == current.first and last == current.last then return nil, MPTLocalization.message("groupNoChange") end
    local explicit = following.name == ""
    local nextMarker = markers[ordinal + (explicit and 2 or 1)]
    if first > current.last or last < current.first or (previous and first < previous.before)
        or (adjacent and first < current.first) or (nextMarker and stop > nextMarker.before) then
        return nil, conflict
    end
    local edits = {}
    if first ~= current.first then
        if adjacent then table.insert(edits, {before = current.first, name = ""}) end
        table.insert(edits, {marker = ordinal, before = first})
    end
    if last ~= current.last then
        if nextMarker and stop == nextMarker.before then
            table.insert(edits, {marker = ordinal + 1, remove = true})
        else
            table.insert(edits, {marker = explicit and ordinal + 1 or nil, before = stop, name = ""})
        end
    end
    return edits
end

function MPTGroupEditor.preview(draft, action, ordinal, first, last, name)
    local edits, reason = plan(draft, action, ordinal, first, last, name)
    if not edits then return nil, reason end
    local groups, failure = draft:preview(edits)
    if not groups then return nil, failure end
    return {edits = edits, groups = groups}
end

local function describe(group)
    if not group then return MPTLocalization.text("groupFree") end
    return string.format("[%03d] %s", group.first, group.name)
end

-- GE modal dialogs return after the button callback. Closing the window,
-- including a deferred close callback, never authorizes a merge.
function MPTGroupEditor.confirmMerges(groups, merges)
    for _, merge in ipairs(merges) do
        local source, target = groups[merge.sourceIndex], groups[merge.targetIndex]
        if source ~= target then
            local confirmed = false
            MPTDialog.showYesNo(MPTLocalization.text("groupMergeTitle"),
                MPTLocalization.text("groupMergeQuestion",
                    "source", merge.sourceIndex, "from", describe(source),
                    "target", merge.targetIndex, "to", describe(target)),
                function(answer) confirmed = answer == true end)
            if not confirmed then return false end
        end
    end
    return true
end

local function refreshTree(ui, draft, selected)
    local groups = ui.toolkit.placeableGroups or {}
    local folds, restore = {}, nil
    for i = 0, draft.count - 1 do
        local old, new = draft.groups[i], groups[i]
        if old and new then
            folds[new.key] = ui.groupFolds[old.key]
            if old.key == selected and not restore then restore = new.key end
        end
    end
    ui.groupFolds = folds
    ui:refreshWidgets(false, true)
    if restore and ui.groupItems[restore] then ui.placeableList:setSelectedItem(ui.groupItems[restore]) end
end

function MPTGroupEditor.open(owner)
    local draft, errorText = MPTPlaceableGroups.beginEdit(owner)
    if not draft then return owner:setUIError(tostring(errorText)) end
    if draft.count == 0 then return owner:setUIError(MPTLocalization.text("groupEmpty")) end
    local ui = owner.ui
    local selected = ui.itemToGroup[tostring(ui.placeableList:getSelectedItem())]
    local objects, sections, ordinals = {}, {}, {}
    local focus, active = 0, nil
    for i, entry in ipairs(owner.placeablesCache) do
        objects[i] = string.format("[%03d] %s", entry.index, M79Utils.getPlaceableDisplayName(entry))
        if ui.selectedRuntimeKey and entry.runtimeKey == ui.selectedRuntimeKey then focus = entry.index end
    end
    for i in ipairs(draft.markers) do
        local range = section(draft, i)
        if range then
            table.insert(sections, string.format("[%03d - %03d] %s", range.first, range.last, range.name))
            table.insert(ordinals, i)
            if selected == draft.groups[range.first].key or (not selected and focus >= range.first and focus <= range.last) then
                active = #sections
                if selected then focus = range.first end
            end
        end
    end
    local px = MPTDialog.px
    local width = px(760)
    local frame = UIRowLayoutSizer.new()
    local settings = owner.settings
    local x, y = owner.window:getPosition()
    local w, h = settings.groupWindowWidth, settings.groupWindowHeight
    local window = UIWindow.new(frame, MPTLocalization.text("editGroups"), true, true,
        settings.groupWindowX or x + px(25), settings.groupWindowY or y + px(35))
    local rows = UIRowLayoutSizer.new()
    local padding = px(12)
    local panelWidth, panelHeight = width, -1
    if w and h and w > 0 and h > 0 then
        panelWidth = math.max(width, w - MPTDialog.frameWidth - 2 * padding)
        -- Keep the controls usable after a DPI change or a very small resize.
        panelHeight = math.max(px(492), h - MPTDialog.frameHeight - 2 * padding)
        window:enableAutoMinSize(false)
    end
    UIPanel.new(frame, rows, -1, -1, panelWidth, panelHeight, BorderDirection.ALL, padding, 1)
    local function row(label)
        local line = UIColumnLayoutSizer.new()
        UIPanel.new(rows, line, -1, -1, width, px(29), BorderDirection.BOTTOM, px(4))
        UILabel.new(line, label, false, TextAlignment.LEFT, VerticalAlignment.CENTER, -1, -1, px(130), px(27))
        return line
    end
    local function choice(label, values, index)
        return UIChoice.new(row(label), values, index, -1, -1, -1, px(27), BorderDirection.NONE, 0, 1)
    end
    local actions = {"create", "rename", "split", "resize", "dissolve"}
    local labels = {MPTLocalization.text("groupCreate")}
    if #sections > 0 then
        labels[2], labels[3] = MPTLocalization.text("groupRename"), MPTLocalization.text("groupSplit")
        labels[4], labels[5] = MPTLocalization.text("groupResize"), MPTLocalization.text("groupDissolve")
    end
    local action = choice(MPTLocalization.text("groupAction"), labels, active and 1 or 0)
    local target = choice(MPTLocalization.text("groupSection"), sections, (active or 1) - 1)
    local name = UITextArea.new(row(MPTLocalization.text("groupName")), "", TextAlignment.LEFT, false, false,
        -1, -1, -1, px(27), BorderDirection.NONE, 0, 1)
    local first = choice(MPTLocalization.text("groupFirst"), objects, focus)
    local last = choice(MPTLocalization.text("groupLast"), objects, focus)
    UILabel.new(rows, MPTLocalization.text("groupColumns"), false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, width, px(23))
    local list = UIList.new(rows, -1, -1, width, px(220), BorderDirection.NONE, 0, 1)
    local status = UILabel.new(rows, "", true, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, width, px(48), BorderDirection.TOP, px(6))
    local buttons = UIColumnLayoutSizer.new()
    UIPanel.new(rows, buttons, -1, -1, width, -1)
    local pending, save, closed, setFirst, setLast
    local function show(message)
        status:setText(MPTDialog.wrapText(tostring(message), 95))
        window:refresh()
    end
    local function render(groups, resizing)
        list:clear()
        local count, start = 0, nil
        for i, object in ipairs(objects) do
            local old = describe(draft.groups[i - 1])
            local new = groups and describe(groups[i - 1]) or old
            local retained = resizing and draft.groups[i - 1] and groups[i - 1]
            local changed = old ~= new and not retained
            if retained then old = new end
            local item = list:appendItem((changed and "*  " or "    ") .. object .. "    |    " .. old .. (changed and "  ->  " .. new or ""))
            if changed then
                list:setItemBackgroundColor(item, 0.8, 0.93, 0.99)
                count, start = count + 1, start or i - 1
            end
        end
        list:setSelectedItem(start or focus)
        return count
    end
    local function inputs()
        return {actions[action:getValue()], ordinals[target:getValue()] or 0, first:getValue() - 1, last:getValue() - 1, name:getValue()}
    end
    local function invalidate()
        if pending then
            local selectedRow = list:getSelectedItem()
            render(nil)
            if selectedRow and selectedRow >= 0 then list:setSelectedItem(selectedRow) end
        end
        pending = nil
        save:setEnabled(false)
        show(MPTLocalization.text("groupPreviewHint"))
    end
    local function configure()
        local mode, ordinal = actions[action:getValue()], ordinals[target:getValue()] or 0
        local range = section(draft, ordinal)
        local create, split, resize = mode == "create", mode == "split", mode == "resize"
        target:setEnabled(not create)
        name:setEnabled(create or split or mode == "rename")
        local canSetFirst, canSetLast = create or split or resize, create or resize
        first:setEnabled(canSetFirst)
        setFirst:setEnabled(canSetFirst)
        last:setEnabled(canSetLast)
        setLast:setEnabled(canSetLast)
        name:setValue(mode == "rename" and range.name or "")
        local from = create and focus or range.first
        if split then
            from = focus > range.first and focus <= range.last and focus or math.min(range.last, range.first + 1)
        end
        first:setChoices(objects, from)
        last:setChoices(objects, create and focus or range.last)
        invalidate()
    end
    local function close()
        if closed then return end
        closed = true
        owner:saveWindowGeometry(window, "groupWindow")
        window:close()
    end
    local function button(label, callback)
        return UIButton.new(buttons, label, callback, nil, -1, -1, -1, px(30), BorderDirection.RIGHT, px(6), 1)
    end
    local function useSelection(field)
        local index = list:getSelectedItem()
        if not index or not objects[index + 1] then return end
        field:setChoices(objects, index)
        invalidate()
    end
    setFirst = button(MPTLocalization.text("groupSetFirst"), function() useSelection(first) end)
    setLast = button(MPTLocalization.text("groupSetLast"), function() useSelection(last) end)
    button(MPTLocalization.text("groupPreview"), function()
        invalidate()
        local values = inputs()
        local result, reason = MPTGroupEditor.preview(draft, values[1], values[2], values[3], values[4], values[5])
        if not result then return show(reason) end
        local count = render(result.groups, values[1] == "resize")
        pending = {values = values, edits = result.edits}
        save:setEnabled(count > 0)
        show(MPTLocalization.text("groupChanges", "count", count, "total", draft.count))
    end)
    save = button(MPTLocalization.text("save"), function()
        if not pending then return end
        for i, value in ipairs(inputs()) do
            if pending.values[i] ~= value then return invalidate() end
        end
        save:setEnabled(false)
        local saved, result = draft:save(pending.edits)
        if not saved then return show(result) end
        close()
        refreshTree(ui, draft, selected)
        owner:setUIStatus(MPTLocalization.text("groupSaved"))
    end)
    button(MPTLocalization.text("cancel"), close)
    render(nil)
    configure()
    action:setOnChangeCallback(configure)
    target:setOnChangeCallback(configure)
    name:setOnChangeCallback(invalidate)
    first:setOnChangeCallback(invalidate)
    last:setOnChangeCallback(invalidate)
    window:setOnCloseCallback(close)
    window:fit()
    window:showWindow()
end
