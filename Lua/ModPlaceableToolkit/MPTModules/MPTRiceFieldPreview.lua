-- Author: Morima79
-- Name: MPTRiceFieldPreview
-- Description: Read-only world-space previews for placeables.xml rice fields
-- Hide: yes
-- Version: 1.0.1

MPTRiceFieldPreview = {}
MPTRiceFieldPreview.PUMP_NODE_NAME = "riceFieldPump"

local function isValidNode(node)
    return node ~= nil and node ~= 0 and entityExists(node)
end

local function getCurveOrientation(vertices)
    local signedArea = 0
    for vertexIndex, vertex in ipairs(vertices or {}) do
        local nextVertex = vertices[vertexIndex % #vertices + 1]
        signedArea = signedArea + vertex.x * nextVertex.z - nextVertex.x * vertex.z
    end
    return signedArea < 0 and -1 or 1
end

local function getPumpNodeName(fieldIndex)
    if fieldIndex == nil or fieldIndex == 1 then
        return MPTRiceFieldPreview.PUMP_NODE_NAME
    end
    return string.format("%s_%03d", MPTRiceFieldPreview.PUMP_NODE_NAME, fieldIndex)
end

function MPTRiceFieldPreview.getPumpPreview(wrapper, fieldIndex)
    if not isValidNode(wrapper) then
        return nil
    end
    local propsNode = getChild(wrapper, "props")
    if not isValidNode(propsNode) then
        return nil
    end
    local pumpNode = getChild(propsNode, getPumpNodeName(fieldIndex))
    return isValidNode(pumpNode) and pumpNode or nil
end

function MPTRiceFieldPreview.ensurePumpPreview(wrapper, definition, entry)
    local pump = definition ~= nil and definition.riceFieldPump or nil
    if pump == nil or string.isNilOrWhitespace(pump.filename) then
        return false, pump ~= nil and pump.resolveError or "RiceField pump filename is missing"
    end

    local propsNode = getChild(wrapper, "props")
    if not isValidNode(propsNode) then
        return false, "RiceField preview has no props group"
    end

    local fieldCount = entry ~= nil and #(entry.riceFields or {}) or 1
    local firstPumpNode = nil
    for fieldIndex = 1, fieldCount do
        local anchor = entry ~= nil and MPTRiceFieldPreview.getAnchor(entry, fieldIndex) or nil
        if entry ~= nil and anchor == nil then
            return false, string.format("RiceField field %d has no valid first edge", fieldIndex)
        end

        local pumpNode = MPTRiceFieldPreview.getPumpPreview(wrapper, fieldIndex)
        if pumpNode == nil then
            local loadedRoot, _, failedReason = loadSharedI3DFile(pump.filename, false, false)
            if not isValidNode(loadedRoot) or failedReason ~= LoadI3DFailedReason.NONE then
                if isValidNode(loadedRoot) then
                    delete(loadedRoot)
                end
                return false, "RiceField pump I3D could not be loaded: " .. tostring(pump.filename)
            end

            pumpNode = createTransformGroup(getPumpNodeName(fieldIndex))
            link(propsNode, pumpNode)
            link(pumpNode, loadedRoot)
            setTranslation(loadedRoot, 0, 0, 0)
            setRotation(loadedRoot, 0, 0, 0)
            removeFromPhysics(loadedRoot)
            setUserAttribute(pumpNode, "mptTemporary", UserAttributeType.BOOLEAN, true)
            setUserAttribute(pumpNode, "mptRiceFieldPumpPreview", UserAttributeType.BOOLEAN, true)
            setUserAttribute(pumpNode, "mptRiceFieldPumpFilename", UserAttributeType.STRING, pump.filename)
            setUserAttribute(pumpNode, "mptRiceFieldFieldIndex", UserAttributeType.INTEGER, fieldIndex)
            setLockedGroup(pumpNode, true)
            if type(excludeFromSave) == "function" then
                excludeFromSave(pumpNode, true)
            end
        end
        if anchor ~= nil then
            setWorldTranslation(pumpNode, anchor.x, anchor.y, anchor.z)
            setWorldRotation(pumpNode, 0, anchor.rotationY, 0)
        end
        firstPumpNode = firstPumpNode or pumpNode
    end
    return true, firstPumpNode
end

function MPTRiceFieldPreview.getAnchor(entry, fieldIndex)
    local field = entry ~= nil and entry.riceFields ~= nil and entry.riceFields[fieldIndex or 1] or nil
    local first = field ~= nil and field.vertices ~= nil and field.vertices[1] or nil
    local second = field ~= nil and field.vertices ~= nil and field.vertices[2] or nil
    if first == nil or second == nil or type(field.worldHeight) ~= "number" then
        return nil
    end
    return {
        x = (first.x + second.x) / 2,
        y = field.worldHeight,
        z = (first.z + second.z) / 2,
        rotationY = -math.pi / 2
            + MathUtil.getYRotationFromDirection(second.x - first.x, second.z - first.z)
            + (getCurveOrientation(field.vertices) == -1 and math.pi or 0)
    }
end

function MPTRiceFieldPreview.apply(toolkit, entry, wrapper)
    if entry == nil or not entry.isRiceField or not isValidNode(wrapper) then
        return false, "RiceField entry or preview wrapper is invalid"
    end
    local anchor = MPTRiceFieldPreview.getAnchor(entry, 1)
    if anchor == nil then
        return false, "RiceField has no valid first field edge"
    end

    setWorldTranslation(wrapper, anchor.x, anchor.y, anchor.z)
    setWorldRotation(wrapper, 0, anchor.rotationY, 0)
    setUserAttribute(wrapper, "mptRiceFieldPreview", UserAttributeType.BOOLEAN, true)
    setUserAttribute(wrapper, "mptPreviewReadOnly", UserAttributeType.BOOLEAN, true)
    setUserAttribute(wrapper, "mptRiceFieldAnchor", UserAttributeType.STRING, M79Utils.fmtPos(anchor.x, anchor.y, anchor.z))
    setUserAttribute(wrapper, "mptRiceFieldRotationY", UserAttributeType.FLOAT, math.deg(anchor.rotationY))
    setLockedGroup(wrapper, true)
    if toolkit ~= nil and not toolkit.isHeadless then
        MPTRiceFieldPreview.ensureDrawListener(toolkit)
    end
    return true, anchor
end

local function drawField(field)
    if field == nil or type(field.worldHeight) ~= "number" or field.vertices == nil or #field.vertices < 2 then
        return
    end
    local y = field.worldHeight + 0.05
    local r, g, b = 0.25, 1, 0.45
    for vertexIndex, vertex in ipairs(field.vertices) do
        local nextVertex = field.vertices[vertexIndex % #field.vertices + 1]
        drawDebugLine(vertex.x, y, vertex.z, r, g, b, nextVertex.x, y, nextVertex.z, r, g, b, false)
    end
end

function MPTRiceFieldPreview.draw(toolkit)
    local entry = toolkit.placeablesByRuntimeKey ~= nil and toolkit.placeablesByRuntimeKey[toolkit.selectedPlaceableRuntimeKey] or nil
    if entry == nil or not entry.isRiceField then
        return
    end
    for _, field in ipairs(entry.riceFields or {}) do
        drawField(field)
    end

    local anchor = MPTRiceFieldPreview.getAnchor(entry)
    if anchor ~= nil then
        local size = 1.5
        local r, g, b = 1, 0.75, 0.1
        drawDebugLine(anchor.x - size, anchor.y, anchor.z, r, g, b, anchor.x + size, anchor.y, anchor.z, r, g, b, false)
        drawDebugLine(anchor.x, anchor.y, anchor.z - size, r, g, b, anchor.x, anchor.y, anchor.z + size, r, g, b, false)
        drawDebugLine(anchor.x, anchor.y, anchor.z, r, g, b, anchor.x, anchor.y + 2, anchor.z, r, g, b, false)
    end
end

function MPTRiceFieldPreview.ensureDrawListener(toolkit)
    if toolkit.riceFieldDrawListener == nil then
        toolkit.riceFieldDrawListener = addDrawListener("mptRiceFieldPreviewDraw", toolkit, MPTRiceFieldPreview.draw)
    end
end

function MPTRiceFieldPreview.removeDrawListener(toolkit)
    if toolkit.riceFieldDrawListener ~= nil then
        removeDrawListener(toolkit.riceFieldDrawListener)
        toolkit.riceFieldDrawListener = nil
    end
end
