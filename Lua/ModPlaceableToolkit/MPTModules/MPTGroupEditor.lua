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

-- UIList selects off-screen rows without scrolling. Use the same flat tree
-- for both previews and keep native item handles out of the draft.
local function previewList(rows, width)
    local tree = UITree.new(rows, "", -1, -1, width, MPTDialog.px(243), BorderDirection.NONE, 0, 1)
    local root = tree:getRootItem()
    local list, items, indices = {tree = tree}, {}, {}
    function list:clear()
        indices = {}
        for i = #items, 1, -1 do
            tree:removeItem(items[i])
            items[i] = nil
        end
    end
    function list:append(label, changed)
        local item = tree:appendItem(label, root)
        indices[tostring(item)] = #items
        items[#items + 1] = item
        if changed then tree:setItemBackgroundColor(item, 0.8, 0.93, 0.99) end
    end
    function list:getSelectedItem()
        return indices[tostring(tree:getSelectedItem())]
    end
    function list:setSelectedItem(index)
        if not items[index + 1] then return end
        tree:expandItem(root)
        tree:setSelectedItem(items[index + 1])
        if index == 0 then tree:scrollToTop()
        elseif index == #items - 1 then tree:scrollToBottom() end
    end
    return list
end

-- Keep unconfirmed input separate from the shared order draft. The same
-- scrollable field shows the complete text for a deletion confirmation.
local function commentDialog(parent, operation, section, text, apply)
    local px = MPTDialog.px
    local removing = operation == "delete"
    local title = removing and MPTLocalization.text("commentRemove")
        or operation == "edit" and MPTLocalization.text("commentChange") or MPTLocalization.text("commentNew")
    local x, y = parent:getPosition()
    local frame = UIRowLayoutSizer.new()
    local window = UIWindow.new(frame, title, true, true, x + px(35), y + px(45))
    local rows = UIRowLayoutSizer.new()
    UIPanel.new(frame, rows, -1, -1, px(560), -1, BorderDirection.ALL, px(12), 1)
    UILabel.new(rows, section, false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, px(560), px(30))
    local input = UITextArea.new(rows, text, TextAlignment.LEFT, removing, true,
        -1, -1, px(560), px(155), BorderDirection.NONE, 0, 1)
    local status = UILabel.new(rows, "", true, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, px(560), px(48))
    local buttons = UIColumnLayoutSizer.new()
    UIPanel.new(rows, buttons, -1, -1, px(560), -1)
    local function close() window:close() end
    local function accept()
        local result, reason = apply(input:getValue())
        if result then return close() end
        status:setText(MPTDialog.wrapText(tostring(reason), 70))
        window:refresh()
    end
    UIButton.new(buttons, removing and MPTLocalization.text("commentDelete") or MPTLocalization.text("commentApply"),
        accept, nil, -1, -1, -1, px(30), BorderDirection.RIGHT, px(6), 1)
    UIButton.new(buttons, MPTLocalization.text("cancel"), close, nil, -1, -1, -1, px(30), BorderDirection.NONE, 0, 1)
    window:fit()
    window:showWindow()
end

local function positionLabel(position)
    return position and string.format("%03d", position) or "–"
end

-- Share the dialog's list and save button. Only the order draft knows how
-- to move nodes. Widget indices are zero-based, choice values one-based.
local function orderControls(owner, window, row, list, save, action, show, close, initialKey)
    local px = MPTDialog.px
    local targetRow = row(MPTLocalization.text("orderTo"))
    local destination = UIChoice.new(targetRow, {}, 0, -1, -1, -1, px(27), BorderDirection.NONE, 0, 1)
    local controls, draft, view, active, rendering, full, previous = {}
    local function current()
        return view and view.rows[(list:getSelectedItem() or -1) + 1]
    end
    local function update()
        if not active or rendering then return end
        local selected = current()
        local up, down = selected and selected.canMoveUp, selected and selected.canMoveDown
        controls.first:setEnabled(up == true)
        controls.up:setEnabled(up == true)
        controls.down:setEnabled(down == true)
        controls.last:setEnabled(down == true)
        local live = selected ~= nil and not selected.deleted
        local comment = selected ~= nil and selected.kind == "comment"
        controls.section:setEnabled(live and destination:getValue() - 1 ~= selected.section)
        controls.before:setEnabled(live)
        controls.after:setEnabled(live)
        controls.append:setEnabled(view ~= nil)
        controls.edit:setEnabled(comment and live)
        controls.delete:setEnabled(comment)
        controls.delete:setText(selected and selected.deleted and MPTLocalization.text("commentRestore")
            or MPTLocalization.text("commentDelete"))
        controls.reset:setEnabled(view ~= nil and (view.changed or view.hasDeleted == true))
        action:setEnabled(not view or not view.changed)
        save:setEnabled(view ~= nil and view.changed)
        previous:setValue(selected and (selected.deleted and selected.text or selected.originalText) or "")
        full:setValue(selected and not selected.deleted and selected.text or "")
        if view then show(view.changed and MPTLocalization.text("orderPending") or MPTLocalization.text("orderHint")) end
    end
    local function sectionName(section)
        local name = section.name ~= "" and section.name or MPTLocalization.text("groupFree")
        return string.format("[%02d] %s", section.section, name)
    end
    local function render(result, key)
        rendering, view = true, result
        list:clear()
        local focus = 0
        for i, entry in ipairs(view.rows) do
            local changed = entry.edited or entry.deleted or entry.originalPosition ~= entry.position
                or entry.originalSection ~= entry.section
            local label = entry.kind == "comment" and MPTPlaceableGroups.commentLabel(entry.text)
                or M79Utils.getPlaceableDisplayName(owner.placeablesCache[entry.originalIndex + 1])
            local section = sectionName(view.sections[entry.section])
            if entry.originalPosition and entry.originalSection ~= entry.section then
                section = sectionName(view.sections[entry.originalSection]) .. " → " .. section
            end
            if entry.deleted then label = MPTLocalization.text("commentDeleted") .. " · " .. label end
            list:append(string.format("%s%s → %s    |    %s    |    %s",
                changed and "*  " or "    ", positionLabel(entry.originalPosition),
                positionLabel(entry.position), label, section), changed)
            if entry.key == key then focus = i - 1 end
        end
        if #view.rows > 0 then list:setSelectedItem(focus) end
        rendering = false
        update()
    end
    local function move(operation)
        local selected = current()
        if not selected and operation ~= "reset" then return end
        local result, reason
        if operation == "reset" then
            result, reason = draft:reset()
        else
            result, reason = draft:move(selected.key, operation, destination:getValue() - 1)
        end
        if not result then return show(reason) end
        render(result, selected and selected.key or initialKey)
    end
    local function add(line, operation, label, size, handler)
        controls[operation] = UIButton.new(line, label, function() (handler or move)(operation) end, nil,
            -1, -1, size or -1, px(27), BorderDirection.LEFT, px(4), size and 0 or 1)
    end
    add(targetRow, "section", MPTLocalization.text("orderMove"), px(135))
    local line = row(MPTLocalization.text("orderPosition"))
    add(line, "first", MPTLocalization.text("orderFirst"))
    add(line, "up", MPTLocalization.text("orderUp"))
    add(line, "down", MPTLocalization.text("orderDown"))
    add(line, "last", MPTLocalization.text("orderLast"))
    add(line, "reset", MPTLocalization.text("reset"))
    local function change(operation)
        local selected = current()
        local key = selected and selected.key
        local target = destination:getValue() - 1
        local function apply(text)
            local result, reason = draft:comment(operation, key, text, target)
            if result then render(result, result.focus) end
            return result, reason
        end
        if operation == "delete" and selected.deleted then
            operation = "restore"
            local restored, reason = apply()
            if not restored then show(reason) end
            return
        end
        local section = operation == "append" and target or selected.section
        local existing = operation == "edit" or operation == "delete"
        commentDialog(window, operation, sectionName(view.sections[section]), existing and selected.text or "", apply)
    end
    local comments = row(MPTLocalization.text("xmlComment"))
    add(comments, "before", MPTLocalization.text("commentBefore"), nil, change)
    add(comments, "after", MPTLocalization.text("commentAfter"), nil, change)
    add(comments, "append", MPTLocalization.text("commentAppend"), nil, change)
    add(comments, "edit", MPTLocalization.text("commentEdit"), nil, change)
    add(comments, "delete", MPTLocalization.text("commentDelete"), nil, change)
    local fields = row(MPTLocalization.text("commentOld") .. " → " .. MPTLocalization.text("commentCurrent"), 60)
    local function display()
        return UITextArea.new(fields, "", TextAlignment.LEFT, true, true,
            -1, -1, -1, px(58), BorderDirection.LEFT, px(4), 1)
    end
    previous, full = display(), display()
    list.tree:setOnItemSelectCallback(update)
    destination:setOnChangeCallback(update)
    local function configure(enabled)
        active = enabled
        if not active then return end
        draft, view = nil, nil
        list:clear()
        local reason
        draft, reason = MPTPlaceableGroups.beginEdit(owner, "order")
        if draft then view, reason = draft:preview() end
        if not view then update() return show(reason) end
        local labels = {}
        for i = 0, #view.sections do labels[i + 1] = sectionName(view.sections[i]) end
        destination:setChoices(labels, 0)
        render(view, initialKey)
    end
    local function commit()
        if not view or not view.changed then return end
        local selected = current()
        local saved, result = draft:save()
        if not saved then return show(result) end
        close()
        if result.reloadError then return owner:setUIError(tostring(result.reloadError)) end
        owner.ui:refreshWidgets(false, true)
        if not selected or not selected.targetKey or not owner.ui:selectOrderedRow(selected.targetKey) then
            owner.ui:selectOrderedRow(nil)
        end
        owner:setUIStatus(MPTLocalization.text("orderSaved"))
    end
    return configure, commit
end

function MPTGroupEditor.open(owner)
    local draft, errorText = MPTPlaceableGroups.beginEdit(owner)
    if not draft then return owner:setUIError(tostring(errorText)) end
    local ui = owner.ui
    local comment = ui.itemToComment[tostring(ui.placeableList:getSelectedItem())]
    local onlyComments = draft.count == 0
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
        panelHeight = math.max(px(525), h - MPTDialog.frameHeight - 2 * padding)
        window:enableAutoMinSize(false)
    end
    UIPanel.new(frame, rows, -1, -1, panelWidth, panelHeight, BorderDirection.ALL, padding, 1)
    local parent = rows
    local function row(label, height)
        local line = UIColumnLayoutSizer.new()
        UIPanel.new(parent, line, -1, -1, width, px(height or 29), BorderDirection.BOTTOM, px(4))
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
    if onlyComments then labels, actions = {}, {} end
    local orderIndex = #labels + 1
    labels[orderIndex], actions[orderIndex] = MPTLocalization.text("orderMode"), "order"
    local initial = (comment or onlyComments) and orderIndex - 1 or (active and 1 or 0)
    local action = choice(MPTLocalization.text("groupAction"), labels, initial)
    local groupRows, orderRows = UIRowLayoutSizer.new(), UIRowLayoutSizer.new()
    local groupPanel = UIPanel.new(rows, groupRows, -1, -1, width, px(132))
    local orderPanel = UIPanel.new(rows, orderRows, -1, -1, width, px(165))
    parent = groupRows
    local target = choice(MPTLocalization.text("groupSection"), sections, (active or 1) - 1)
    local name = UITextArea.new(row(MPTLocalization.text("groupName")), "", TextAlignment.LEFT, false, false,
        -1, -1, -1, px(27), BorderDirection.NONE, 0, 1)
    local first = choice(MPTLocalization.text("groupFirst"), objects, focus)
    local last = choice(MPTLocalization.text("groupLast"), objects, focus)
    local list = previewList(rows, width)
    local status = UILabel.new(rows, "", true, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, width, px(48), BorderDirection.TOP, px(6))
    local buttons = UIColumnLayoutSizer.new()
    UIPanel.new(rows, buttons, -1, -1, width, -1)
    local pending, save, closed, setFirst, setLast, previewButton
    local ordering, configureOrder, commitOrder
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
            list:append((changed and "*  " or "    ") .. object .. "    |    " .. old .. (changed and "  ->  " .. new or ""), changed)
            if changed then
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
        if ordering then return end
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
        ordering = mode == "order"
        pending = nil
        groupPanel:setVisible(not ordering)
        orderPanel:setVisible(ordering)
        setFirst:setVisible(not ordering)
        setLast:setVisible(not ordering)
        previewButton:setVisible(not ordering)
        list.tree:setItemText(list.tree:getRootItem(), ordering and MPTLocalization.text("orderColumns") or MPTLocalization.text("groupColumns"))
        configureOrder(ordering)
        if ordering then return end
        render(nil)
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
    previewButton = button(MPTLocalization.text("groupPreview"), function()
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
        if ordering then return commitOrder() end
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
    parent = orderRows
    configureOrder, commitOrder = orderControls(owner, window, row, list, save, action, show, close,
        comment and comment.key or ui.selectedRuntimeKey or ("placeable:" .. focus))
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
