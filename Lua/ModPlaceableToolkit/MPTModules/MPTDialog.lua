-- Author: Morima79
-- Name: MPTDialog
-- Description: Consistently sized toolkit message and confirmation dialogs
-- Hide: yes
-- Version: 1.0.0

MPTDialog = {}

MPTDialog.CONTENT_WIDTH = 720
MPTDialog.CONTENT_PADDING = 15
MPTDialog.TEXT_WIDTH = MPTDialog.CONTENT_WIDTH - MPTDialog.CONTENT_PADDING * 2
MPTDialog.WRAP_COLUMNS = 92
MPTDialog.BUTTON_WIDTH = 100
MPTDialog.BUTTON_HEIGHT = 24
MPTDialog.BUTTON_GAP = 10
MPTDialog.LINE_HEIGHT = 18
MPTDialog.WINDOW_VERTICAL_OVERHEAD = 90
MPTDialog.offsetX = nil
MPTDialog.offsetY = nil
MPTDialog.anchorProvider = nil
MPTDialog.savePositionCallback = nil
MPTDialog.deferredCallbackIndex = 0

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

function MPTDialog.resolvePosition(wrappedText, windowX, windowY)
    if windowX ~= nil and windowY ~= nil then return windowX, windowY end
    local anchorX, anchorY, anchorWidth, anchorHeight = getAnchorGeometry()
    if anchorX == nil then return windowX or -1, windowY or -1 end
    if MPTDialog.offsetX ~= nil and MPTDialog.offsetY ~= nil then
        return anchorX + MPTDialog.offsetX, anchorY + MPTDialog.offsetY
    end

    local _, lineCount = string.gsub(wrappedText, "\n", "\n")
    lineCount = lineCount + 1
    local estimatedHeight = lineCount * MPTDialog.LINE_HEIGHT + MPTDialog.WINDOW_VERTICAL_OVERHEAD
    local centeredX = anchorX + math.max(20, ((anchorWidth or MPTDialog.CONTENT_WIDTH) - MPTDialog.CONTENT_WIDTH) * 0.5)
    local centeredY = anchorY + math.max(20, ((anchorHeight or estimatedHeight) - estimatedHeight) * 0.5)
    return centeredX, centeredY
end

local function createDialog(title, text, buttons, closeValue, callback, windowX, windowY)
    local wrappedText = MPTDialog.wrapText(text)
    local initialX, initialY = MPTDialog.resolvePosition(wrappedText, windowX, windowY)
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
    UIPanel.new(frame, background, -1, -1, MPTDialog.CONTENT_WIDTH, -1, BorderDirection.NONE, 0, 1)

    local border = UIRowLayoutSizer.new()
    local backgroundPanel = UIPanel.new(background, border, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)
    backgroundPanel:setBackgroundColor(1, 1, 1, 1)

    local textSizer = UIRowLayoutSizer.new()
    UIPanel.new(border, textSizer, -1, -1, -1, -1, BorderDirection.ALL, MPTDialog.CONTENT_PADDING, 1)
    UILabel.new(
        textSizer,
        wrappedText,
        true,
        TextAlignment.LEFT,
        VerticalAlignment.TOP,
        -1,
        -1,
        MPTDialog.TEXT_WIDTH,
        -1,
        BorderDirection.NONE,
        0,
        1
    )

    UIHorizontalLine.new(background, -1, -1, -1, -1, BorderDirection.BOTTOM, 0, 0)

    local buttonSizer = UIColumnLayoutSizer.new()
    UIPanel.new(background, buttonSizer, -1, -1, MPTDialog.CONTENT_WIDTH, -1, BorderDirection.ALL, 10, 0)
    UILabel.new(buttonSizer, "", false, TextAlignment.LEFT, VerticalAlignment.TOP, -1, -1, -1, -1, BorderDirection.NONE, 0, 1)

    local completed = false
    local function rememberPosition()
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
    local function complete(value)
        if completed then return end
        completed = true
        rememberPosition()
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
            MPTDialog.BUTTON_WIDTH,
            MPTDialog.BUTTON_HEIGHT,
            index < #buttons and BorderDirection.RIGHT or BorderDirection.NONE,
            index < #buttons and MPTDialog.BUTTON_GAP or 0,
            0
        )
    end
    window:setOnCloseCallback(function()
        if completed then return end
        completed = true
        rememberPosition()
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
    return createDialog(
        title or "Mod-Placeable Toolkit",
        text,
        {
            {text = yesText or "Yes", value = true},
            {text = noText or "No", value = false}
        },
        nil,
        callback,
        windowX,
        windowY
    )
end
