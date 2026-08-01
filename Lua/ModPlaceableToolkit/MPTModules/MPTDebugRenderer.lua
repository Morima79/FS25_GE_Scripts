-- Author: Morima79
-- Name: MPTDebugRenderer
-- Description: Optional OBB, fence and transform debug rendering for loaded placeables
-- Hide: yes
-- Version: 1.0.0

MPTDebugRenderer = {}

MPTDebugRenderer.DISABLED_COLOR = {0.9, 0.5, 0.5, 1}
MPTDebugRenderer.ENABLED_COLOR = {0.5, 0.9, 0.5, 1}

local function isValidNode(node)
    return node ~= nil and node ~= 0 and entityExists(node)
end

local function areNumbers(...)
    for index = 1, select("#", ...) do
        if type(select(index, ...)) ~= "number" then
            return false
        end
    end
    return true
end

local function isDebugNode(entry, node)
    if not isValidNode(node) then return false end
    if entry ~= nil and entry.isPreplaced then return true end
    return M79Utils.toBool(getUserAttribute(node, "mptTemporary"))
        and M79Utils.toBool(getUserAttribute(node, "mptPreviewOnly"))
end

local function computeNodeOBB(node, geometryRoot)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge

    local function visit(current)
        if not isValidNode(current) then return end
        if current ~= node
            and (getName(current) == MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME
                or M79Utils.toBool(getUserAttribute(current, "mptDynamicallyLoadedParts"))) then
            return
        end
        if getHasClassId(current, ClassIds.SHAPE) and getVisibility(current) and not getIsNonRenderable(current) then
            local x0, y0, z0, x1, y1, z1 = EditorUtils.getBBoxCustom(current, node)
            if x0 ~= nil and x0 < math.huge then
                minX, minY, minZ = math.min(minX, x0), math.min(minY, y0), math.min(minZ, z0)
                maxX, maxY, maxZ = math.max(maxX, x1), math.max(maxY, y1), math.max(maxZ, z1)
            end
        end
        for index = 0, getNumOfChildren(current) - 1 do
            visit(getChildAt(current, index))
        end
    end

    visit(geometryRoot or node)
    if minX == math.huge then return nil end

    return {
        minX, minY, minZ,
        maxX, minY, minZ,
        maxX, minY, maxZ,
        minX, minY, maxZ,
        minX, maxY, minZ,
        maxX, maxY, minZ,
        maxX, maxY, maxZ,
        minX, maxY, maxZ
    }, (minX + maxX) * 0.5, maxY, (minZ + maxZ) * 0.5
end

local function createLabelBackgroundOverlay()
    if createImageOverlay == nil
        or setOverlayUVs == nil
        or setOverlayColor == nil
        or getEditorDirectory == nil then
        return nil
    end

    local filename = M79Utils.normalizeSlashes(
        getEditorDirectory() .. "/shared/blueNoise/hdr_r_64x64_0.dds"
    )
    local overlay = createImageOverlay(filename)
    if overlay == nil or overlay == 0 then
        return nil
    end

    -- Stretch one opaque texel from a bundled, mip-compiled 2D texture.
    setOverlayUVs(overlay, 0.5, 0.16, 0.5, 0.16, 0.5, 0.16, 0.5, 0.16)
    setOverlayColor(overlay, 0, 0, 0, 0.8)
    return overlay
end

local function renderLabelAtWorldPosition(worldX, worldY, worldZ, text, backgroundOverlay)
    local screenX, screenY, depth = project(worldX, worldY, worldZ)
    if not areNumbers(screenX, screenY, depth)
        or screenX <= -1 or screenX >= 2
        or screenY <= -1 or screenY >= 2
        or depth > 1 then
        return
    end

    local fontSize = 0.015
    local label = tostring(text)
    local width = getTextWidth(fontSize, label)
    local height = getTextHeight(fontSize, label)
    local paddingX, paddingTop, paddingBottom = 0.004, 0.002, 0.004
    if screenX + width * 0.5 < 0
        or screenX - width * 0.5 > 1
        or screenY + height < 0
        or screenY > 1 then
        return
    end

    if backgroundOverlay ~= nil and backgroundOverlay ~= 0 and renderOverlay ~= nil then
        renderOverlay(
            backgroundOverlay,
            screenX - width * 0.5 - paddingX,
            screenY - paddingBottom,
            width + paddingX * 2,
            height + paddingTop + paddingBottom
        )
    end
    setTextAlignment(RenderText.ALIGN_CENTER)
    setTextBold(false)
    setTextColor(1, 1, 1, 1)
    renderText(screenX, screenY, fontSize, label)
    setTextAlignment(RenderText.ALIGN_LEFT)
    setTextColor(1, 1, 1, 1)
end

local function drawBox(node, points, r, g, b)
    local world = {}
    for index = 1, 24, 3 do
        local x, y, z = localToWorld(node, points[index], points[index + 1], points[index + 2])
        table.insert(world, {x, y, z})
    end

    local edges = {
        {1, 2}, {2, 3}, {3, 4}, {4, 1},
        {5, 6}, {6, 7}, {7, 8}, {8, 5},
        {1, 5}, {2, 6}, {3, 7}, {4, 8}
    }
    for _, edge in ipairs(edges) do
        local a, c = world[edge[1]], world[edge[2]]
        drawDebugLine(a[1], a[2], a[3], r, g, b, c[1], c[2], c[3], r, g, b, true)
    end
end

local function updateButton(toolkit)
    local button = toolkit ~= nil and toolkit.debugDrawButton or nil
    if button == nil then return end
    local enabled = toolkit.debugDrawListener ~= nil
    local color = enabled and MPTDebugRenderer.ENABLED_COLOR or MPTDebugRenderer.DISABLED_COLOR
    pcall(function()
        button:setBackgroundColor(color[1], color[2], color[3], color[4])
        if button.setText ~= nil then
            button:setText(enabled and "Debug Draw: On" or "Debug Draw: Off")
        end
    end)
end

function MPTDebugRenderer.invalidate(toolkit)
    if toolkit ~= nil then
        toolkit.debugDrawCache = nil
    end
end

function MPTDebugRenderer.getGeometryRoot(entry, node)
    if not isValidNode(node) then
        return nil
    end
    if entry ~= nil and entry.isPreplaced then
        local placeableNode = getChild(node, "placeable")
        return isValidNode(placeableNode) and placeableNode or nil
    end
    return node
end

function MPTDebugRenderer.buildCache(toolkit)
    local cache = {}
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        local node = entry.isPreplaced and entry.sceneNode
            or (toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[entry.runtimeKey] or nil)
        local drawFence = entry.isFence or entry.hasHusbandryFence
        local points, labelX, labelY, labelZ = nil, nil, nil, nil
        if not entry.isFence and isDebugNode(entry, node) then
            local geometryRoot = MPTDebugRenderer.getGeometryRoot(entry, node)
            if isValidNode(geometryRoot) then
                points, labelX, labelY, labelZ = computeNodeOBB(node, geometryRoot)
            end
        end
        if points ~= nil or drawFence then
            local xmlX, xmlY, xmlZ = nil, nil, nil
            local drawPositionDelta = not entry.isFence
                and not entry.isRiceField
                and not entry.isPreplaced
            if drawPositionDelta then
                xmlX, xmlY, xmlZ = M79Utils.parseVec3(entry.position)
                drawPositionDelta = areNumbers(xmlX, xmlY, xmlZ)
            end
            table.insert(cache, {
                uniqueId = entry.uniqueId,
                runtimeKey = entry.runtimeKey,
                label = M79Utils.getPlaceableDisplayName(entry),
                entry = entry,
                node = node,
                points = points,
                labelX = labelX,
                labelY = labelY,
                labelZ = labelZ,
                xmlX = xmlX,
                xmlY = xmlY,
                xmlZ = xmlZ,
                drawPositionDelta = drawPositionDelta,
                drawFence = drawFence
            })
        end
    end
    toolkit.debugDrawCache = cache
    return cache
end

function MPTDebugRenderer.draw(toolkit)
    if toolkit == nil or toolkit.debugDrawListener == nil then return end
    local ok, err = pcall(function()
        local cache = toolkit.debugDrawCache or MPTDebugRenderer.buildCache(toolkit)
        local selectedRuntimeKey = toolkit.selectedPlaceableRuntimeKey
        for _, item in ipairs(cache) do
            if item.points ~= nil and isDebugNode(item.entry, item.node) then
                local selected = item.runtimeKey == selectedRuntimeKey
                local r, g, b = selected and 0 or 1, selected and 1 or 0, 0
                drawBox(item.node, item.points, r, g, b)

                if item.drawPositionDelta then
                    local currentX, currentY, currentZ = getWorldTranslation(item.node)
                    if areNumbers(item.xmlX, item.xmlY, item.xmlZ, currentX, currentY, currentZ) then
                        drawDebugPoint(item.xmlX, item.xmlY, item.xmlZ, 1, 1, 0, 1, false)
                        drawDebugPoint(currentX, currentY, currentZ, 1, 0.5, 0, 1, false)
                        drawDebugLine(
                            item.xmlX, item.xmlY, item.xmlZ, 1, 1, 0,
                            currentX, currentY, currentZ, 1, 0.5, 0,
                            false
                        )
                    end
                end

            end
            if item.drawFence and item.runtimeKey ~= selectedRuntimeKey then
                MPTFencePreview.drawEntry(toolkit, item.entry)
            end
        end
        for _, item in ipairs(cache) do
            if item.points ~= nil and isDebugNode(item.entry, item.node) then
                local labelX, labelY, labelZ = localToWorld(item.node, item.labelX, item.labelY, item.labelZ)
                if areNumbers(labelX, labelY, labelZ) then
                    renderLabelAtWorldPosition(
                        labelX,
                        labelY,
                        labelZ,
                        item.label,
                        toolkit.debugLabelBackgroundOverlay
                    )
                end
            end
        end
    end)
    if not ok then
        printWarning("ModPlaceableToolkit: Debug Draw disabled after a render error: " .. tostring(err))
        MPTDebugRenderer.disable(toolkit)
    end
end

function MPTDebugRenderer.disable(toolkit)
    if toolkit == nil then return end
    if toolkit.debugDrawListener ~= nil then
        local listener = toolkit.debugDrawListener
        toolkit.debugDrawListener = nil
        local removed, removeError = pcall(removeDrawListener, listener)
        if not removed then
            printWarning("ModPlaceableToolkit: Debug Draw listener removal failed: " .. tostring(removeError))
        end
    end
    if toolkit.debugLabelBackgroundOverlay ~= nil then
        local overlay = toolkit.debugLabelBackgroundOverlay
        toolkit.debugLabelBackgroundOverlay = nil
        if overlay ~= 0 then
            delete(overlay)
        end
    end
    toolkit.debugDrawCache = nil
    updateButton(toolkit)
end

function MPTDebugRenderer.enable(toolkit)
    if toolkit == nil or toolkit.debugDrawListener ~= nil then return true end
    local ok, cacheOrError = pcall(MPTDebugRenderer.buildCache, toolkit)
    if not ok then
        printWarning("ModPlaceableToolkit: Debug Draw cache could not be built: " .. tostring(cacheOrError))
        return false
    end
    if #cacheOrError == 0 then
        printWarning("ModPlaceableToolkit: Debug Draw found no loaded placeable geometry")
        return false
    end
    toolkit.debugLabelBackgroundOverlay = createLabelBackgroundOverlay()

    local listenerAdded, listenerOrError = pcall(
        addDrawListener,
        "mptPlaceableDebugDraw",
        toolkit,
        MPTDebugRenderer.draw
    )
    if not listenerAdded or listenerOrError == nil then
        if toolkit.debugLabelBackgroundOverlay ~= nil then
            delete(toolkit.debugLabelBackgroundOverlay)
            toolkit.debugLabelBackgroundOverlay = nil
        end
        printWarning("ModPlaceableToolkit: Debug Draw listener could not be registered: " .. tostring(listenerOrError))
        return false
    end
    toolkit.debugDrawListener = listenerOrError
    updateButton(toolkit)
    print(string.format("ModPlaceableToolkit: Debug Draw enabled for %d loaded placeable(s)", #cacheOrError))
    return true
end

function MPTDebugRenderer.toggle(toolkit)
    if toolkit ~= nil and toolkit.debugDrawListener ~= nil then
        MPTDebugRenderer.disable(toolkit)
        print("ModPlaceableToolkit: Debug Draw disabled")
        return false
    end
    return MPTDebugRenderer.enable(toolkit)
end
