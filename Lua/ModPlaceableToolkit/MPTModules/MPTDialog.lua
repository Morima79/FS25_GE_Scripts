-- Author: Morima79
-- Name: MPTDialog
-- Description: Consistently sized toolkit message and confirmation dialogs
-- Hide: yes
-- Version: 1.0.0

MPTDialog = {}
-- Until the main window measures the GE font, dimensions use the default scale.
MPTDialog.px = function(value) return value end

MPTDialog.CONTENT_WIDTH = 720
MPTDialog.CONTENT_PADDING = 15
MPTDialog.TEXT_WIDTH = MPTDialog.CONTENT_WIDTH - MPTDialog.CONTENT_PADDING * 2
MPTDialog.WRAP_COLUMNS = 92
MPTDialog.BUTTON_WIDTH = 100
MPTDialog.BUTTON_HEIGHT = 24
MPTDialog.BUTTON_GAP = 10
MPTDialog.LINE_HEIGHT = 18
MPTDialog.WINDOW_VERTICAL_OVERHEAD = 90
MPTDialog.CHOICE_LIST_HEIGHT = 560
MPTDialog.CHOICE_IMAGE_SIZE = 512
MPTDialog.CHOICE_IMAGE_GAP = 10
MPTDialog.offsetX = nil
MPTDialog.offsetY = nil
MPTDialog.anchorProvider = nil
MPTDialog.savePositionCallback = nil
MPTDialog.deferredCallbackIndex = 0
MPTDialog.progressTaskIndex = 0
MPTDialog.activeProgressTask = nil
MPTDialog.choicePreviewIndex = 0
MPTDialog.activeChoiceWindow = nil

function MPTDialog.configurePosition(offsetX, offsetY, anchorProvider, savePositionCallback)
    MPTDialog.offsetX = offsetX
    MPTDialog.offsetY = offsetY
    MPTDialog.anchorProvider = anchorProvider
    MPTDialog.savePositionCallback = savePositionCallback
end

local function splitLongToken(token, maximumLength)
    local parts = {}
    local remaining = token
    while #remaining > maximumLength do
        local splitAt = maximumLength
        for index = maximumLength, math.max(1, maximumLength - 24), -1 do
            local character = string.sub(remaining, index, index)
            if character == "/" or character == "\\" or character == "_"
                or character == "-" or character == "." or character == ":" then
                splitAt = index
                break
            end
        end
        table.insert(parts, string.sub(remaining, 1, splitAt))
        remaining = string.sub(remaining, splitAt + 1)
    end
    if remaining ~= "" then table.insert(parts, remaining) end
    return parts
end

local function wrapLine(line, maximumLength)
    if line == "" then return {""} end
    local tokens = {}
    for token in string.gmatch(line, "%S+") do
        local tokenParts = splitLongToken(token, maximumLength)
        for _, tokenPart in ipairs(tokenParts) do table.insert(tokens, tokenPart) end
    end
    if #tokens == 0 then return {""} end

    local lines = {}
    local current = ""
    for _, token in ipairs(tokens) do
        local candidate = current == "" and token or current .. " " .. token
        if #candidate <= maximumLength then
            current = candidate
        else
            if current ~= "" then table.insert(lines, current) end
            current = token
        end
    end
    if current ~= "" then table.insert(lines, current) end
    return lines
end

function MPTDialog.wrapText(text, maximumLength)
    local normalized = tostring(text or ""):gsub("\r\n", "\n"):gsub("\r", "\n")
    local wrapped = {}
    local lineStart = 1
    while true do
        local newlineStart = string.find(normalized, "\n", lineStart, true)
        local line = newlineStart ~= nil
            and string.sub(normalized, lineStart, newlineStart - 1)
            or string.sub(normalized, lineStart)
        for _, wrappedLine in ipairs(wrapLine(line, maximumLength or MPTDialog.WRAP_COLUMNS)) do
            table.insert(wrapped, wrappedLine)
        end
        if newlineStart == nil then break end
        lineStart = newlineStart + 1
    end
    return table.concat(wrapped, "\n")
end

local function canOfferChoiceImage(filename)
    if M79Utils.isBlank(filename) then return false end
    local normalized = M79Utils.normalizeSlashes(filename)
    local lower = string.lower(normalized)
    local supportedExtension = string.endsWith(lower, ".png") or string.endsWith(lower, ".dds")
    return supportedExtension
        and fileExists(normalized)
        and type(createImageOverlay) == "function"
        and type(renderOverlay) == "function"
        and type(addDrawListener) == "function"
end

local function createSolidColorOverlay(red, green, blue, alpha)
    if type(createImageOverlay) ~= "function"
        or type(setOverlayUVs) ~= "function"
        or type(setOverlayColor) ~= "function"
        or type(getEditorDirectory) ~= "function" then
        return nil
    end
    local filename = M79Utils.normalizeSlashes(
        getEditorDirectory() .. "/shared/blueNoise/ldr_rgba_64x64.dds"
    )
    local overlay = createImageOverlay(filename)
    if overlay == nil or overlay == 0 then return nil end
    -- GE uses the DDS V axis bottom-up. This addresses the neutral, opaque
    -- texel at image coordinate 37/60 instead of the cyan texel at 37/3.
    local texelU, texelV = 0.5859375, 0.0546875
    setOverlayUVs(overlay, texelU, texelV, texelU, texelV, texelU, texelV, texelU, texelV)
    setOverlayColor(overlay, red, green, blue, alpha)
    return overlay
end

local function deleteOverlay(overlay)
    if overlay ~= nil and overlay ~= 0 then delete(overlay) end
end

local function createChoiceImagePreview(filename)
    if not canOfferChoiceImage(filename) then return nil end
    local overlay = createImageOverlay(M79Utils.normalizeSlashes(filename))
    if overlay == nil or overlay == 0 then return nil end

    MPTDialog.choicePreviewIndex = MPTDialog.choicePreviewIndex + 1
    local state = {
        overlay = overlay,
        backgroundOverlay = createSolidColorOverlay(1, 1, 1, 1),
        borderOverlay = createSolidColorOverlay(0.05, 0.05, 0.05, 0.95),
        listener = nil
    }
    state.draw = function(self)
        if self.overlay == nil or self.overlay == 0 then return end
        local screenWidth = tonumber(g_screenWidth) or 1920
        local screenHeight = tonumber(g_screenHeight) or 1080
        if screenWidth <= 0 then screenWidth = 1920 end
        if screenHeight <= 0 then screenHeight = 1080 end
        -- FS25 store images are normally 512 x 512 pixels. Render them at
        -- their native width instead of shrinking them to at most 256 pixels.
        local sizePixels = MPTDialog.CHOICE_IMAGE_SIZE
        local width = sizePixels / screenWidth
        local height = width
        local x = 1 - width - 0.02
        local y = 1 - height - 0.02
        local borderX = 8 / screenWidth
        local borderY = 8 / screenHeight
        local paddingX = 4 / screenWidth
        local paddingY = 4 / screenHeight
        if self.borderOverlay ~= nil then
            renderOverlay(self.borderOverlay, x - borderX, y - borderY,
                width + borderX * 2, height + borderY * 2)
        end
        if self.backgroundOverlay ~= nil then
            renderOverlay(self.backgroundOverlay, x - paddingX, y - paddingY,
                width + paddingX * 2, height + paddingY * 2)
        end
        renderOverlay(self.overlay, x, y, width, height)
    end
    state.listener = addDrawListener(
        "mptChoiceImagePreview" .. tostring(MPTDialog.choicePreviewIndex),
        state,
        state.draw
    )
    if state.listener == nil then
        deleteOverlay(state.borderOverlay)
        deleteOverlay(state.backgroundOverlay)
        deleteOverlay(state.overlay)
        return nil
    end
    return state
end

local function deleteChoiceImagePreview(state)
    if state == nil then return end
    if state.listener ~= nil then
        removeDrawListener(state.listener)
        state.listener = nil
    end
    deleteOverlay(state.borderOverlay)
    deleteOverlay(state.backgroundOverlay)
    deleteOverlay(state.overlay)
    state.borderOverlay = nil
    state.backgroundOverlay = nil
    state.overlay = nil
end

local function getAnchorGeometry()
    if MPTDialog.anchorProvider == nil then return nil end
    local ok, anchorX, anchorY, anchorWidth, anchorHeight = pcall(MPTDialog.anchorProvider)
    if not ok or anchorX == nil or anchorY == nil then return nil end
    return anchorX, anchorY, anchorWidth, anchorHeight
end

local function deferCallback(callback, value)
    if callback == nil then return end
    MPTDialog.deferredCallbackIndex = MPTDialog.deferredCallbackIndex + 1
    local state = {listener = nil, remainingDraws = 2}
    state.run = function(self)
        self.remainingDraws = self.remainingDraws - 1
        if self.remainingDraws > 0 then return end
        if self.listener ~= nil then
            removeDrawListener(self.listener)
            self.listener = nil
        end
        callback(value)
    end
    state.listener = addDrawListener(
        "mptDialogDeferredClose" .. tostring(MPTDialog.deferredCallbackIndex),
        state,
        state.run
    )
    if state.listener == nil then callback(value) end
end

function MPTDialog.resolvePosition(wrappedText, windowX, windowY, contentWidth)
    if windowX ~= nil and windowY ~= nil then return windowX, windowY end
    local anchorX, anchorY, anchorWidth, anchorHeight = getAnchorGeometry()
    if anchorX == nil then return windowX or -1, windowY or -1 end
    if MPTDialog.offsetX ~= nil and MPTDialog.offsetY ~= nil then
        return anchorX + MPTDialog.offsetX, anchorY + MPTDialog.offsetY
    end

    local _, lineCount = string.gsub(wrappedText, "\n", "\n")
    lineCount = lineCount + 1
    local estimatedHeight = MPTDialog.px(lineCount * MPTDialog.LINE_HEIGHT + MPTDialog.WINDOW_VERTICAL_OVERHEAD)
    contentWidth = contentWidth or MPTDialog.px(MPTDialog.CONTENT_WIDTH)
    local centeredX = anchorX + math.max(20, ((anchorWidth or contentWidth) - contentWidth) * 0.5)
    local centeredY = anchorY + math.max(20, ((anchorHeight or estimatedHeight) - estimatedHeight) * 0.5)
    return centeredX, centeredY
end

local function resolveProgressPosition()
    local anchorX, anchorY, anchorWidth, anchorHeight = getAnchorGeometry()
    if anchorX == nil then return -1, -1 end
    return anchorX + math.max(20, ((anchorWidth or 400) - 400) * 0.5),
        anchorY + math.max(20, ((anchorHeight or 110) - 110) * 0.5)
end

local function closeProgressTask(task, succeeded, result)
    if task == nil or task.completed then return end
    task.completed = true
    if task.listener ~= nil then
        removeUpdateListener(task.listener)
        task.listener = nil
    end
    if task.dialog ~= nil then
        task.closingDialog = true
        task.dialog:close()
        task.dialog = nil
        task.closingDialog = false
    end
    if task.startedUpdateLoop and getIsUpdateLoopPlaying() then
        stopUpdateLoop()
    end
    if MPTDialog.activeProgressTask == task then
        MPTDialog.activeProgressTask = nil
    end
    local callback = succeeded and task.onComplete or task.onError
    if callback ~= nil then callback(result) end
end

function MPTDialog.runProgressTask(options)
    options = options or {}
    if MPTDialog.activeProgressTask ~= nil then
        return nil, MPTLocalization.text("progressBusy")
    end
    if type(options.step) ~= "function" then
        return nil, MPTLocalization.text("progressCallback")
    end

    local x, y = resolveProgressPosition()
    local dialog = ProgressDialog.show(options.title or "Mod-Placeable Toolkit", x, y)
    local task = {
        dialog = dialog,
        total = math.max(tonumber(options.total) or 1, 1),
        completedUnits = 0,
        remainingDelayUpdates = math.max(tonumber(options.delayUpdates) or 2, 0),
        step = options.step,
        onComplete = options.onComplete,
        onError = options.onError,
        listener = nil,
        completed = false,
        closingDialog = false,
        pendingCompletionResult = nil,
        startedUpdateLoop = not getIsUpdateLoopPlaying()
    }
    dialog:setProgress(0, options.text or options.title or "Mod-Placeable Toolkit")
    if dialog.window ~= nil then
        dialog.window:setOnCloseCallback(function()
            if not task.closingDialog then
                task.dialog = nil
                closeProgressTask(task, false, MPTLocalization.text("progressCancelled"))
            end
        end)
    end

    task.update = function(self)
        if self.completed then return end
        if self.pendingCompletionResult ~= nil then
            closeProgressTask(self, true, self.pendingCompletionResult)
            return
        end
        if self.remainingDelayUpdates > 0 then
            self.remainingDelayUpdates = self.remainingDelayUpdates - 1
            return
        end
        local ok, stepResult = pcall(self.step)
        if not ok then
            closeProgressTask(self, false, stepResult)
            return
        end
        if stepResult == nil then stepResult = {} end
        if type(stepResult) ~= "table" then
            closeProgressTask(self, false, MPTLocalization.text("invalidStep"))
            return
        end
        self.completedUnits = math.min(self.total, self.completedUnits + math.max(tonumber(stepResult.completed) or 0, 0))
        local percent = self.completedUnits / self.total * 100
        self.dialog:setProgress(stepResult.done and 100 or percent, stepResult.text)
        if stepResult.done then
            self.pendingCompletionResult = stepResult.result or {}
        end
    end

    MPTDialog.progressTaskIndex = MPTDialog.progressTaskIndex + 1
    task.listener = addUpdateListener(
        "mptProgressTask" .. tostring(MPTDialog.progressTaskIndex),
        task,
        task.update
    )
    if task.listener == nil then
        task.closingDialog = true
        dialog:close()
        return nil, MPTLocalization.text("listenerFailed")
    end
    MPTDialog.activeProgressTask = task
    if task.startedUpdateLoop then startUpdateLoop() end
    return task, nil
end

function MPTDialog.cancelProgressTask(task)
    task = task or MPTDialog.activeProgressTask
    if task == nil or task.completed then return false end
    closeProgressTask(task, false, MPTLocalization.text("progressCancelled"))
    return true
end

local function rememberPosition(window)
    local currentX, currentY = window:getPosition()
    if currentX == nil or currentY == nil then return end
    local anchorX, anchorY = getAnchorGeometry()
    if anchorX ~= nil and anchorY ~= nil then
        MPTDialog.offsetX = currentX - anchorX
        MPTDialog.offsetY = currentY - anchorY
        if MPTDialog.savePositionCallback ~= nil then
            MPTDialog.savePositionCallback(MPTDialog.offsetX, MPTDialog.offsetY)
        end
    end
end

local function createDialog(title, text, buttons, closeValue, callback, windowX, windowY, contentWidth)
    local px = MPTDialog.px
    contentWidth = contentWidth or MPTDialog.CONTENT_WIDTH
    local textWidth = contentWidth - 2 * MPTDialog.CONTENT_PADDING
    local wrappedText = MPTDialog.wrapText(text, math.floor(MPTDialog.WRAP_COLUMNS * textWidth / MPTDialog.TEXT_WIDTH))
    contentWidth, textWidth = px(contentWidth), px(textWidth)
    local initialX, initialY = MPTDialog.resolvePosition(wrappedText, windowX, windowY, contentWidth)
    local frame = UIRowLayoutSizer.new()
    local window = UIWindow.new(
        frame,
        title or "Mod-Placeable Toolkit",
        false,
        true,
        initialX,
        initialY
    )

    local background = UIRowLayoutSizer.new()
    UIPanel.new(frame, background, -1, -1, contentWidth, -1, BorderDirection.NONE, 0, 1)

    local border = UIRowLayoutSizer.new()
    local backgroundPanel = UIPanel.new(background, border, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    backgroundPanel:setBackgroundColor(1, 1, 1, 1)

    local textSizer = UIRowLayoutSizer.new()
    UIPanel.new(border, textSizer, -1, -1, -1, -1, BorderDirection.ALL, px(MPTDialog.CONTENT_PADDING), 1)
    UILabel.new(
        textSizer,
        wrappedText,
        true,
        TextAlignment.LEFT,
        VerticalAlignment.TOP,
        -1,
        -1,
        textWidth,
        -1,
        BorderDirection.NONE,
        0,
        1
    )

    UIHorizontalLine.new(background, -1, -1, -1, -1, BorderDirection.BOTTOM, 0, 0)

    local buttonSizer = UIColumnLayoutSizer.new()
    UIPanel.new(background, buttonSizer, -1, -1, contentWidth, -1, BorderDirection.ALL, px(10), 0)
    UILabel.new(buttonSizer, "", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)

    local completed = false
    local function complete(value)
        if completed then return end
        completed = true
        rememberPosition(window)
        window:close()
        if callback ~= nil then callback(value) end
    end
    for index, button in ipairs(buttons) do
        local buttonText = button.text
        local buttonValue = button.value
        UIButton.new(
            buttonSizer,
            buttonText,
            function() complete(buttonValue) end,
            nil,
            -1,
            -1,
            px(button.width or MPTDialog.BUTTON_WIDTH),
            px(MPTDialog.BUTTON_HEIGHT),
            index < #buttons and BorderDirection.RIGHT or BorderDirection.NONE,
            index < #buttons and px(MPTDialog.BUTTON_GAP) or 0,
            0
        )
    end
    window:setOnCloseCallback(function()
        if completed then return end
        completed = true
        rememberPosition(window)
        window:close()
        deferCallback(callback, closeValue)
    end)

    window:fit()
    window:refresh()
    window:showWindow()
    return window
end

function MPTDialog.showMessage(title, text, callback, windowX, windowY)
    assert(callback == nil or type(callback) == "function")
    return createDialog(
        title or "Mod-Placeable Toolkit",
        text,
        {{text = "OK", value = true}},
        true,
        callback,
        windowX,
        windowY
    )
end

function MPTDialog.showYesNo(title, text, callback, yesText, noText, windowX, windowY)
    assert(callback == nil or type(callback) == "function")
    print(string.format(
        "[MPT] Question [%s] %s (%s / %s)",
        tostring(title or "Mod-Placeable Toolkit"),
        tostring(text),
        tostring(yesText or MPTLocalization.text("confirmYes")),
        tostring(noText or MPTLocalization.text("confirmNo"))
    ))
    return createDialog(
        title or "Mod-Placeable Toolkit",
        text,
        {
            {text = yesText or MPTLocalization.text("confirmYes"), value = true},
            {text = noText or MPTLocalization.text("confirmNo"), value = false}
        },
        nil,
        callback,
        windowX,
        windowY
    )
end

function MPTDialog.showSaveDiscardCancel(title, text, callback, saveText, discardText)
    return createDialog(title, text, {
        {text = saveText or MPTLocalization.text("save"), value = "save", width = 140},
        {text = discardText or MPTLocalization.text("discard"), value = "discard", width = 160},
        {text = MPTLocalization.text("cancel"), value = "cancel"}
    }, "cancel", callback, nil, nil, 480)
end

-- Choices are non-modal. Never apply an old selection to a reloaded XML or a different map.
function MPTDialog.captureContext(toolkit)
    local settings, cache = toolkit.settings, toolkit.placeablesCache
    local path, map, mods = settings.placeablesConfigFilename, settings.modDescFilename, settings.modExtractFolder
    return function()
        return not toolkit.closed and toolkit.placeablesCache == cache
            and toolkit.settings.placeablesConfigFilename == path and toolkit.settings.modDescFilename == map
            and toolkit.settings.modExtractFolder == mods
    end
end

function MPTDialog.showChoice(title, text, choices, callback, selectText, cancelText, windowX, windowY)
    assert(type(choices) == "table")
    assert(callback == nil or type(callback) == "function")
    if MPTDialog.activeChoiceWindow ~= nil then
        MPTDialog.activeChoiceWindow:close()
    end
    MPTDialog.activeChoiceWindow = nil
    local choiceLabels = {}
    for _, choice in ipairs(choices) do
        table.insert(choiceLabels, tostring(choice.label or choice))
    end
    print(string.format(
        "[MPT] Question [%s] %s (Choices: %s)",
        tostring(title or "Mod-Placeable Toolkit"),
        tostring(text),
        table.concat(choiceLabels, "; ")
    ))
    local px = MPTDialog.px
    local wrappedText = MPTDialog.wrapText(text)
    local initialX, initialY = MPTDialog.resolvePosition(wrappedText, windowX, windowY)
    local frame = UIRowLayoutSizer.new()
    -- The choice window must stay non-modal so GE keeps executing draw listeners.
    -- PNG and DDS store icons use the same engine viewport renderer.
    local window = UIWindow.new(frame, title or "Mod-Placeable Toolkit", false, false, initialX, initialY)
    local rows = UIRowLayoutSizer.new()
    local panel = UIPanel.new(frame, rows, -1, -1, px(MPTDialog.CONTENT_WIDTH), -1, BorderDirection.NONE, 0, 1)
    panel:setBackgroundColor(1, 1, 1, 1)
    UILabel.new(rows, wrappedText, true, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1,
        px(MPTDialog.TEXT_WIDTH), -1, BorderDirection.ALL, px(MPTDialog.CONTENT_PADDING), 0)
    local hasChoiceImages = false
    for _, choice in ipairs(choices) do
        if type(choice) == "table" and canOfferChoiceImage(choice.imageFilename) then
            hasChoiceImages = true
            break
        end
    end
    local choiceSizer = UIRowLayoutSizer.new()
    UIPanel.new(rows, choiceSizer, -1, -1, px(MPTDialog.TEXT_WIDTH), -1,
        BorderDirection.ALL, px(MPTDialog.CONTENT_PADDING), 1)
    local imageHint = nil
    if hasChoiceImages then
        imageHint = UILabel.new(choiceSizer, MPTLocalization.text("iconViewport"), true,
            TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1,
            px(MPTDialog.TEXT_WIDTH), px(MPTDialog.LINE_HEIGHT),
            BorderDirection.BOTTOM, px(MPTDialog.CHOICE_IMAGE_GAP))
    end
    local list = UIList.new(choiceSizer, -1, -1, px(MPTDialog.TEXT_WIDTH), MPTDialog.CHOICE_LIST_HEIGHT)
    for _, choice in ipairs(choices) do
        list:appendItem(tostring(choice.label or choice))
    end
    local imagePreview = nil
    local function updateChoiceImage()
        if imageHint == nil then return end
        deleteChoiceImagePreview(imagePreview)
        imagePreview = nil
        local index = list:getSelectedItem()
        local choice = choices[(index or -1) + 1]
        local sourceFilename = type(choice) == "table" and choice.imageFilename or nil
        imagePreview = createChoiceImagePreview(sourceFilename)
        imageHint:setText(imagePreview ~= nil
            and MPTLocalization.text("iconViewport")
            or MPTLocalization.text("noIcon"))
        if canOfferChoiceImage(sourceFilename) and imagePreview == nil then
            printWarning(string.format(
                "[MPT] Store icon could not be shown in the viewport (%s)",
                tostring(sourceFilename)
            ))
        end
        window:refresh()
    end
    list:setOnChangeCallback(updateChoiceImage)
    if #choices > 0 then
        list:setSelectedItem(0)
        updateChoiceImage()
    end

    local buttons = UIColumnLayoutSizer.new()
    UIPanel.new(rows, buttons, -1, -1, px(MPTDialog.CONTENT_WIDTH), -1, BorderDirection.ALL, px(10), 0)
    UILabel.new(buttons, "", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1,
        BorderDirection.NONE, 0, 1)
    local completed = false
    local function complete(value, deferred)
        if completed then return end
        completed = true
        deleteChoiceImagePreview(imagePreview)
        imagePreview = nil
        rememberPosition(window)
        if MPTDialog.activeChoiceWindow == window then MPTDialog.activeChoiceWindow = nil end
        window:close()
        if deferred then
            deferCallback(callback, value)
        elseif callback ~= nil then
            callback(value)
        end
    end
    UIButton.new(buttons, selectText or MPTLocalization.text("select"), function()
        local index = list:getSelectedItem()
        complete(index ~= nil and choices[index + 1] or nil)
    end, nil, -1, -1, px(MPTDialog.BUTTON_WIDTH), px(MPTDialog.BUTTON_HEIGHT),
        BorderDirection.RIGHT, px(MPTDialog.BUTTON_GAP), 0)
    UIButton.new(buttons, cancelText or MPTLocalization.text("cancel"), function() complete(nil) end, nil,
        -1, -1, px(MPTDialog.BUTTON_WIDTH), px(MPTDialog.BUTTON_HEIGHT))
    window:setOnCloseCallback(function() complete(nil, true) end)
    window:fit()
    window:refresh()
    MPTDialog.activeChoiceWindow = window
    window:showWindow()
    return window
end
