-- Author: Morima79
-- Name: MPTFencePreview
-- Description: Temporary newFence and husbandry-fence geometry previews for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTFencePreview = {}

local isBlank = M79Utils.isBlank

local function addWarning(warnings, message)
    table.insert(warnings, message)
end

local function readFenceData(xmlFilename, i3dMappings)
    local xmlFile = XMLFile.load("mptFenceDefinition", xmlFilename)
    if xmlFile == nil then
        return nil, "Could not load fence XML: " .. tostring(xmlFilename)
    end

    local fenceData = {}
    local segmentIndex = 0
    local segmentKey = string.format("placeable.fence.segment(%d)", segmentIndex)
    while xmlFile:hasProperty(segmentKey) do
        local id = xmlFile:getString(segmentKey .. "#id")
        local className = xmlFile:getString(segmentKey .. "#class") or "FenceSegment"
        if not isBlank(id) then
            if className == "FenceGate" then
                local nodeName = xmlFile:getString(segmentKey .. ".gate#node")
                fenceData[id] = {
                    class = className,
                    nodeName = nodeName,
                    nodePath = not isBlank(nodeName) and i3dMappings[nodeName] or nil,
                    length = xmlFile:getFloat(segmentKey .. ".gate#length") or 2
                }
            else
                local data = {
                    class = "FenceSegment",
                    poles = {},
                    panels = {},
                    maxScale = xmlFile:getFloat(segmentKey .. ".panels#maxScale") or 1.3
                }

                local poleIndex = 0
                local poleKey = string.format("%s.poles.pole(%d)", segmentKey, poleIndex)
                while xmlFile:hasProperty(poleKey) do
                    local nodeName = xmlFile:getString(poleKey .. "#node")
                    local nodePath = not isBlank(nodeName) and i3dMappings[nodeName] or nil
                    if not isBlank(nodePath) then
                        table.insert(data.poles, {nodeName = nodeName, nodePath = nodePath})
                    end
                    poleIndex = poleIndex + 1
                    poleKey = string.format("%s.poles.pole(%d)", segmentKey, poleIndex)
                end

                local panelIndex = 0
                local panelKey = string.format("%s.panels.panel(%d)", segmentKey, panelIndex)
                while xmlFile:hasProperty(panelKey) do
                    local nodeName = xmlFile:getString(panelKey .. "#node")
                    local nodePath = not isBlank(nodeName) and i3dMappings[nodeName] or nil
                    if not isBlank(nodePath) then
                        table.insert(data.panels, {
                            nodeName = nodeName,
                            nodePath = nodePath,
                            length = xmlFile:getFloat(panelKey .. "#length") or 2
                        })
                    end
                    panelIndex = panelIndex + 1
                    panelKey = string.format("%s.panels.panel(%d)", segmentKey, panelIndex)
                end
                fenceData[id] = data
            end
        end
        segmentIndex = segmentIndex + 1
        segmentKey = string.format("placeable.fence.segment(%d)", segmentIndex)
    end

    xmlFile:delete()
    return fenceData, nil
end

local function createFenceCache(i3dFilename, parent)
    local cache = createTransformGroup("mptFenceCache")
    link(parent, cache)
    local i3dRoot = loadI3DFile(i3dFilename)
    if i3dRoot == nil or i3dRoot == 0 then
        delete(cache)
        return nil
    end
    link(cache, i3dRoot)
    return cache
end

local function cloneMappedNode(cache, nodePath, target)
    if cache == nil or cache == 0 or isBlank(nodePath) then
        return nil
    end
    local node = getChildAt(cache, 0)
    if node == nil or node == 0 then
        return nil
    end
    for indexText in tostring(nodePath):gmatch("%d+") do
        local index = tonumber(indexText)
        if index == nil or index < 0 or index >= getNumOfChildren(node) then
            return nil
        end
        node = getChildAt(node, index)
        if node == nil or node == 0 then
            return nil
        end
    end
    local clonedNode = clone(node, false, false, true)
    link(target, clonedNode)
    return clonedNode
end

local function applyYOffsetRecursive(node, yOffset)
    if node == nil or node == 0 then
        return
    end
    if getHasClassId(node, ClassIds.SHAPE) then
        local ok, numMaterials = pcall(getNumOfMaterials, node)
        if ok then
            for materialIndex = 0, numMaterials - 1 do
                pcall(setShaderParameter, node, "yOffset", yOffset, 0, 0, 0, false, materialIndex)
            end
        end
    end
    for childIndex = 0, getNumOfChildren(node) - 1 do
        applyYOffsetRecursive(getChildAt(node, childIndex), yOffset)
    end
end

local function getTerrainNode()
    local root = getRootNode()
    if root == nil or root == 0 then
        return nil
    end
    local terrain = getChild(root, "terrain")
    if terrain == nil or terrain == 0 then
        return nil
    end
    return terrain
end

local function resolveTerrainHeight(terrainNode, x, z, fallbackHeight, sampler)
    if terrainNode == nil or terrainNode == 0 then
        return fallbackHeight
    end
    sampler = sampler or getTerrainHeightAtWorldPos
    if type(sampler) ~= "function" then
        return fallbackHeight
    end
    local ok, height = pcall(sampler, terrainNode, x, 0, z)
    if ok and type(height) == "number" then
        return height
    end
    return fallbackHeight
end

MPTFencePreview.resolveTerrainHeight = resolveTerrainHeight

local function chooseVariant(values, index)
    if values == nil or #values == 0 then
        return nil
    end
    return values[((index - 1) % #values) + 1]
end

local function positionsMatch(a, b)
    local ax, ay, az = M79Utils.parseVec3(a)
    local bx, by, bz = M79Utils.parseVec3(b)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.001
        and math.abs(ay - by) < 0.001
        and math.abs(az - bz) < 0.001
end

local function vectorMatches(ax, ay, az, bx, by, bz)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.001
        and math.abs(ay - by) < 0.001
        and math.abs(az - bz) < 0.001
end

local function captureWrapperTransform(wrapper, auxiliary)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return false
    end
    if isBlank(getUserAttribute(wrapper, "mptFenceOriginalTranslation")) then
        local x, y, z = getTranslation(wrapper)
        local rx, ry, rz = getRotation(wrapper)
        local sx, sy, sz = getScale(wrapper)
        setUserAttribute(wrapper, "mptFenceOriginalTranslation", UserAttributeType.STRING, M79Utils.fmtPos(x, y, z))
        setUserAttribute(wrapper, "mptFenceOriginalRotation", UserAttributeType.STRING, M79Utils.fmtPos(rx, ry, rz))
        setUserAttribute(wrapper, "mptFenceOriginalScale", UserAttributeType.STRING, M79Utils.fmtPos(sx, sy, sz))
    end
    setUserAttribute(wrapper, "mptFenceWholeMoveAllowed", UserAttributeType.BOOLEAN, auxiliary ~= true)
    return true
end

local function getWrapperOriginalTranslation(wrapper)
    if wrapper == nil or wrapper == 0 then
        return 0, 0, 0
    end
    local x, y, z = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalTranslation"))
    if x == nil then
        return 0, 0, 0
    end
    return x, y, z
end

local function setWrapperOriginalTranslation(wrapper, x, y, z)
    setUserAttribute(wrapper, "mptFenceOriginalTranslation", UserAttributeType.STRING, M79Utils.fmtPos(x, y, z))
end

local function setWrapperOriginalRotation(wrapper, x, y, z)
    setUserAttribute(wrapper, "mptFenceOriginalRotation", UserAttributeType.STRING, M79Utils.fmtPos(x, y, z))
end

local function getFenceAnchor(segments)
    local firstSegment = segments ~= nil and segments[1] or nil
    if firstSegment == nil then
        return nil
    end
    local x, y, z = M79Utils.parseVec3(firstSegment.start)
    local endX, _, endZ = M79Utils.parseVec3(firstSegment["end"])
    if x == nil or endX == nil then
        return nil
    end
    return {
        x = x,
        y = y,
        z = z,
        rotationY = math.atan2(endX - x, endZ - z)
    }
end

MPTFencePreview.getFenceAnchor = getFenceAnchor

local function toWrapperLocalPosition(value, anchorX, anchorY, anchorZ, rotationY)
    local x, y, z = M79Utils.parseVec3(value)
    if x == nil then
        return nil
    end
    local dx, dz = x - anchorX, z - anchorZ
    local cosY, sinY = math.cos(rotationY or 0), math.sin(rotationY or 0)
    return dx * cosY - dz * sinY, y - anchorY, dx * sinY + dz * cosY
end

MPTFencePreview.toWrapperLocalPosition = toWrapperLocalPosition

local function toWorldPosition(x, y, z, anchorX, anchorY, anchorZ, rotationY)
    local cosY, sinY = math.cos(rotationY or 0), math.sin(rotationY or 0)
    return anchorX + x * cosY + z * sinY, anchorY + y, anchorZ - x * sinY + z * cosY
end

MPTFencePreview.toWorldPosition = toWorldPosition

function MPTFencePreview.getWholeFenceMove(wrapper, auxiliary, segmentChainValid)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return nil, nil
    end
    captureWrapperTransform(wrapper, auxiliary)

    local originalX, originalY, originalZ = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalTranslation"))
    local originalRx, originalRy, originalRz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalRotation"))
    local originalSx, originalSy, originalSz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalScale"))
    if originalX == nil or originalRx == nil or originalSx == nil then
        return nil, "The stored original fence-wrapper transform is invalid"
    end
    local x, y, z = getTranslation(wrapper)
    local rx, ry, rz = getRotation(wrapper)
    local sx, sy, sz = getScale(wrapper)
    local translationChanged = not vectorMatches(x, y, z, originalX, originalY, originalZ)
    local rotationChanged = not vectorMatches(rx, ry, rz, originalRx, originalRy, originalRz)
    local scaleChanged = not vectorMatches(sx, sy, sz, originalSx, originalSy, originalSz)
    if not translationChanged and not rotationChanged and not scaleChanged then
        return nil, nil
    end
    if auxiliary then
        return nil, "Whole-fence movement is only supported for normal newFence fences"
    end
    if rotationChanged or scaleChanged then
        return nil, "A complete fence may only be translated; rotation and scale must remain unchanged"
    end
    if segmentChainValid == false then
        return nil, "The complete fence cannot be moved because its segment chain is invalid"
    end
    return {
        x = x - originalX,
        y = y - originalY,
        z = z - originalZ,
        originalX = originalX,
        originalY = originalY,
        originalZ = originalZ,
        observedX = x,
        observedY = y,
        observedZ = z
    }, nil
end

local function positionKey(value)
    local x, y, z = M79Utils.parseVec3(value)
    if x == nil then
        return nil
    end
    return string.format("%.3f|%.3f|%.3f", x, y, z)
end

local function buildControlPoints(segments, fenceData, runtimeKey, options)
    options = options or {}
    local allowOpenEnds = options.allowOpenEnds == true
    local allowGatePoints = options.allowGatePoints == true
    local endpointCounts = {}
    for _, segment in ipairs(segments) do
        for _, value in ipairs({segment.start, segment["end"]}) do
            local key = positionKey(value)
            if key ~= nil then
                endpointCounts[key] = (endpointCounts[key] or 0) + 1
            end
        end
    end

    local points = {}
    local function addPoint(kind, value, beforeIndex, afterIndex, editable, isGatePoint)
        local pointIndex = #points + 1
        table.insert(points, {
            index = pointIndex,
            name = string.format("%s_%03d_%s", isGatePoint and "gatePoint" or "fencePoint", pointIndex, kind),
            kind = kind,
            isGatePoint = isGatePoint == true,
            position = value,
            xmlPosition = value,
            beforeSegmentIndex = beforeIndex,
            afterSegmentIndex = afterIndex,
            editable = editable == true,
            runtimeKey = runtimeKey
        })
    end

    if #segments > 0 then
        local firstData = fenceData[segments[1].id]
        addPoint("start", segments[1].start, nil, 1, allowOpenEnds, firstData ~= nil and firstData.class == "FenceGate")
    end
    for segmentIndex = 1, #segments - 1 do
        local segment = segments[segmentIndex]
        local nextSegment = segments[segmentIndex + 1]
        local data = fenceData[segment.id]
        local nextData = fenceData[nextSegment.id]
        local connected = positionsMatch(segment["end"], nextSegment.start)
        local key = positionKey(segment["end"])
        local isGatePoint = (data ~= nil and data.class == "FenceGate") or (nextData ~= nil and nextData.class == "FenceGate")
        local editable = connected
            and key ~= nil
            and endpointCounts[key] == 2
            and data ~= nil
            and nextData ~= nil
            and (allowGatePoints or not isGatePoint)
        addPoint(editable and "joint" or "locked", segment["end"], segmentIndex, connected and segmentIndex + 1 or nil, editable, isGatePoint)
        if not connected then
            addPoint("start", nextSegment.start, nil, segmentIndex + 1, false, nextData ~= nil and nextData.class == "FenceGate")
        end
    end
    if #segments > 0 then
        local lastData = fenceData[segments[#segments].id]
        addPoint("end", segments[#segments]["end"], #segments, nil, allowOpenEnds, lastData ~= nil and lastData.class == "FenceGate")
    end

    if allowGatePoints then
        local gatePairs = {}
        local gateMemberships = {}
        for segmentIndex, segment in ipairs(segments) do
            local data = fenceData[segment.id]
            if data ~= nil and data.class == "FenceGate" then
                local startPoint = nil
                local endPoint = nil
                for _, point in ipairs(points) do
                    if point.afterSegmentIndex == segmentIndex then
                        startPoint = point
                    end
                    if point.beforeSegmentIndex == segmentIndex then
                        endPoint = point
                    end
                end
                gatePairs[segmentIndex] = {startPoint = startPoint, endPoint = endPoint}
                if startPoint ~= nil then
                    gateMemberships[startPoint.index] = (gateMemberships[startPoint.index] or 0) + 1
                end
                if endPoint ~= nil then
                    gateMemberships[endPoint.index] = (gateMemberships[endPoint.index] or 0) + 1
                end
            end
        end
        for gateSegmentIndex, pair in pairs(gatePairs) do
            local startPoint = pair.startPoint
            local endPoint = pair.endPoint
            local pairIsEditable = startPoint ~= nil
                and endPoint ~= nil
                and startPoint.editable
                and endPoint.editable
                and gateMemberships[startPoint.index] == 1
                and gateMemberships[endPoint.index] == 1
            if pairIsEditable then
                startPoint.gateSegmentIndex = gateSegmentIndex
                startPoint.gatePartnerPointIndex = endPoint.index
                endPoint.gateSegmentIndex = gateSegmentIndex
                endPoint.gatePartnerPointIndex = startPoint.index
            else
                if startPoint ~= nil then
                    startPoint.editable = false
                    startPoint.kind = "locked"
                    startPoint.name = string.format("gatePoint_%03d_locked", startPoint.index)
                end
                if endPoint ~= nil then
                    endPoint.editable = false
                    endPoint.kind = "locked"
                    endPoint.name = string.format("gatePoint_%03d_locked", endPoint.index)
                end
            end
        end
    end
    return points
end

MPTFencePreview.buildControlPoints = buildControlPoints

local function translatePosition(value, move)
    local x, y, z = M79Utils.parseVec3(value)
    if x == nil then
        return nil
    end
    return M79Utils.fmtPos(x + move.x, y + move.y, z + move.z)
end

function MPTFencePreview.stageWholeFenceTranslation(entry, auxiliary, move)
    if auxiliary then
        return nil, "Whole-fence movement is only supported for normal newFence fences"
    end
    if entry == nil or move == nil then
        return nil, "Fence entry or translation is missing"
    end
    if entry.fenceSegmentChainValid == false then
        return nil, "The complete fence cannot be moved because its segment chain is invalid"
    end
    if type(move.x) ~= "number" or type(move.y) ~= "number" or type(move.z) ~= "number" then
        return nil, "Fence translation is invalid"
    end

    local stagedSegments = {}
    for segmentIndex, segment in ipairs(entry.fenceSegments or {}) do
        local translatedStart = translatePosition(segment.start, move)
        local translatedEnd = translatePosition(segment["end"], move)
        if translatedStart == nil or translatedEnd == nil then
            return nil, string.format("Fence segment %d has invalid coordinates", segmentIndex)
        end
        stagedSegments[segmentIndex] = {
            id = segment.id,
            start = translatedStart,
            ["end"] = translatedEnd
        }
    end
    if #stagedSegments == 0 then
        return nil, "Fence has no newFence segments"
    end

    local stagedPoints = {}
    for _, point in ipairs(entry.fenceControlPoints or {}) do
        local translatedPosition = translatePosition(point.position, move)
        if translatedPosition == nil then
            return nil, string.format("Fence point %s has invalid coordinates", tostring(point.index))
        end
        table.insert(stagedPoints, {
            point = point,
            position = translatedPosition
        })
    end
    if #stagedPoints == 0 then
        return nil, "Fence has no control points"
    end
    return {
        segments = stagedSegments,
        points = stagedPoints
    }, nil
end

local function resolveControlPointMarker(point, segments, fenceData)
    local markerCandidates = {}
    local function addMarkerCandidate(segmentIndex)
        if segmentIndex ~= nil and segmentIndex >= 1 then
            table.insert(markerCandidates, segmentIndex)
        end
    end
    addMarkerCandidate(point.afterSegmentIndex)
    addMarkerCandidate(point.beforeSegmentIndex)
    addMarkerCandidate(point.beforeSegmentIndex ~= nil and point.beforeSegmentIndex - 1 or nil)
    addMarkerCandidate(point.afterSegmentIndex ~= nil and point.afterSegmentIndex + 1 or nil)
    for _, markerSegmentIndex in ipairs(markerCandidates) do
        local markerSegment = segments[markerSegmentIndex]
        local markerData = markerSegment ~= nil and fenceData[markerSegment.id] or nil
        if markerData ~= nil and markerData.class ~= "FenceGate" and markerData.poles ~= nil and #markerData.poles > 0 then
            return markerSegment, markerData
        end
    end
    return nil, nil
end

function MPTFencePreview.applyControlPointRotation(pointNode, point, segments, fenceData, wrapperRotationY)
    if pointNode == nil or pointNode == 0 then
        return false
    end
    local markerSegment = resolveControlPointMarker(point, segments, fenceData)
    if markerSegment == nil then
        return false
    end
    local sx, _, sz = M79Utils.parseVec3(markerSegment.start)
    local ex, _, ez = M79Utils.parseVec3(markerSegment["end"])
    if sx == nil or ex == nil then
        return false
    end
    local rotationY = math.atan2(ex - sx, ez - sz) - (wrapperRotationY or 0)
    local pointName = tostring(point.name)
    local inheritsPoleRotation = pointName:match("^fencePoint_%d+_joint$") ~= nil
        or pointName:match("^fencePoint_%d+_start$") ~= nil
    setRotation(pointNode, 0, inheritsPoleRotation and rotationY or 0, 0)
    local pole = getChild(pointNode, "pole")
    if pole ~= nil and pole ~= 0 then
        setRotation(pole, 0, inheritsPoleRotation and 0 or rotationY, 0)
    end
    return true
end

local function createControlPointNodes(wrapper, points, segments, fenceData, definition)
    local markerCache = createFenceCache(definition.i3dFilename, wrapper)
    local terrainNode = getTerrainNode()
    local anchorX, anchorY, anchorZ = getTranslation(wrapper)
    local _, rotationY = getRotation(wrapper)
    for _, point in ipairs(points) do
        local pointNode = createTransformGroup(point.name)
        link(wrapper, pointNode)
        local x, y, z = M79Utils.parseVec3(point.position)
        if x ~= nil then
            local localX, localY, localZ = toWrapperLocalPosition(point.position, anchorX, anchorY, anchorZ, rotationY)
            setTranslation(pointNode, localX, localY, localZ)
        end
        setUserAttribute(pointNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
        setUserAttribute(pointNode, "mptFencePointEditable", UserAttributeType.BOOLEAN, point.editable)
        setUserAttribute(pointNode, "mptFencePointIndex", UserAttributeType.INTEGER, point.index)
        MPTPreviewManager.setPreviewAttribute(pointNode, "runtimeKey", point.runtimeKey)
        setUserAttribute(pointNode, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
        setUserAttribute(pointNode, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
        if point.beforeSegmentIndex ~= nil then
            setUserAttribute(pointNode, "mptFenceSegmentBefore", UserAttributeType.INTEGER, point.beforeSegmentIndex)
        end
        if point.afterSegmentIndex ~= nil then
            setUserAttribute(pointNode, "mptFenceSegmentAfter", UserAttributeType.INTEGER, point.afterSegmentIndex)
        end
        if point.gateSegmentIndex ~= nil then
            setUserAttribute(pointNode, "mptFenceGateSegment", UserAttributeType.INTEGER, point.gateSegmentIndex)
            setUserAttribute(pointNode, "mptFenceGatePartnerPoint", UserAttributeType.INTEGER, point.gatePartnerPointIndex)
        end

        local _, markerData = resolveControlPointMarker(point, segments, fenceData)
        if markerCache ~= nil and markerData ~= nil then
            local poleDef = chooseVariant(markerData.poles, point.index)
            local pole = cloneMappedNode(markerCache, poleDef.nodePath, pointNode)
            if pole ~= nil then
                setName(pole, "pole")
                if x ~= nil then
                    local terrainY = resolveTerrainHeight(terrainNode, x, z, y)
                    setTranslation(pole, 0, terrainY - y, 0)
                else
                    setTranslation(pole, 0, 0, 0)
                end
            end
        end
        MPTFencePreview.applyControlPointRotation(pointNode, point, segments, fenceData, rotationY)
        -- Treat the pole marker as one selectable unit with its control-point
        -- transform. Logical editability is enforced by the user attribute.
        setLockedGroup(pointNode, true)
        point.node = pointNode
    end
    if markerCache ~= nil then
        delete(markerCache)
    end
end

function MPTFencePreview.applyWholeFenceTranslationModel(entry, staged, anchor)
    if entry == nil or staged == nil then
        return false
    end
    for segmentIndex, stagedSegment in ipairs(staged.segments or {}) do
        local segment = entry.fenceSegments ~= nil and entry.fenceSegments[segmentIndex] or nil
        if segment == nil then
            return false
        end
        segment.start = stagedSegment.start
        segment["end"] = stagedSegment["end"]
    end

    local terrainNode = getTerrainNode()
    local anchorX = anchor ~= nil and anchor.x or 0
    local anchorY = anchor ~= nil and anchor.y or 0
    local anchorZ = anchor ~= nil and anchor.z or 0
    local rotationY = anchor ~= nil and anchor.rotationY or 0
    for _, stagedPoint in ipairs(staged.points or {}) do
        local point = stagedPoint.point
        point.position = stagedPoint.position
        point.wholeFenceMovePending = true
        if point.node ~= nil and entityExists(point.node) then
            local x, y, z = M79Utils.parseVec3(point.position)
            local localX, localY, localZ = toWrapperLocalPosition(point.position, anchorX, anchorY, anchorZ, rotationY)
            setTranslation(point.node, localX, localY, localZ)
            local pole = getChild(point.node, "pole")
            if pole ~= nil and pole ~= 0 then
                local terrainY = resolveTerrainHeight(terrainNode, x, z, y)
                setTranslation(pole, 0, terrainY - y, 0)
            end
            setUserAttribute(point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, true)
        end
    end
    return true
end

local createSegmentGeometry

local function toWrapperLocalSegment(segment, anchor)
    local sx, sy, sz = toWrapperLocalPosition(segment.start, anchor.x, anchor.y, anchor.z, anchor.rotationY)
    local ex, ey, ez = toWrapperLocalPosition(segment["end"], anchor.x, anchor.y, anchor.z, anchor.rotationY)
    if sx == nil or ex == nil then
        return nil
    end
    return {
        id = segment.id,
        start = string.format("%.9f %.9f %.9f", sx, sy, sz),
        ["end"] = string.format("%.9f %.9f %.9f", ex, ey, ez)
    }
end

local function resolveLocalTerrainHeight(terrainNode, x, z, fallbackY, anchor)
    local worldX, worldY, worldZ = toWorldPosition(x, fallbackY, z, anchor.x, anchor.y, anchor.z, anchor.rotationY)
    return resolveTerrainHeight(terrainNode, worldX, worldZ, worldY) - anchor.y
end

local function rebuildGeometry(wrapper, segments, fenceData, definition, warnings, anchor)
    local oldGeometry = getChild(wrapper, "fenceGeometry")
    local geometryGroup = createTransformGroup("fenceGeometry_pending")
    link(wrapper, geometryGroup)
    if anchor == nil then
        local anchorX, anchorY, anchorZ = getTranslation(wrapper)
        local _, rotationY = getRotation(wrapper)
        anchor = {x = anchorX, y = anchorY, z = anchorZ, rotationY = rotationY}
    end
    setTranslation(geometryGroup, 0, 0, 0)
    setLockedGroup(geometryGroup, true)
    local cache = createFenceCache(definition.i3dFilename, geometryGroup)
    if cache == nil then
        delete(geometryGroup)
        return false
    end

    local terrainNode = getTerrainNode()
    for segmentIndex, segment in ipairs(segments) do
        local data = fenceData[segment.id]
        if data == nil then
            addWarning(warnings, string.format("Fence segment definition '%s' not found", tostring(segment.id)))
        else
            local segmentNode = createTransformGroup(string.format("segment%02d", segmentIndex))
            link(geometryGroup, segmentNode)
            local nextSegment = segments[segmentIndex + 1]
            local nextData = nextSegment ~= nil and fenceData[nextSegment.id] or nil
            local localSegment = toWrapperLocalSegment(segment, anchor)
            local localNextSegment = nextSegment ~= nil and toWrapperLocalSegment(nextSegment, anchor) or nil
            createSegmentGeometry(localSegment, localNextSegment, data, nextData, segmentNode, cache, warnings, segmentIndex, terrainNode, anchor)
        end
    end
    delete(cache)
    if oldGeometry ~= nil and oldGeometry ~= 0 then
        delete(oldGeometry)
    end
    setName(geometryGroup, "fenceGeometry")
    return true
end

createSegmentGeometry = function(segment, nextSegment, data, nextData, segmentNode, cache, warnings, segmentIndex, terrainNode, anchor)
    if segment == nil then
        addWarning(warnings, string.format("Fence segment %d could not be converted to preview-local coordinates", segmentIndex))
        return
    end
    local sx, sy, sz = M79Utils.parseVec3(segment.start)
    local ex, ey, ez = M79Utils.parseVec3(segment["end"])
    if sx == nil or ex == nil then
        addWarning(warnings, string.format("Fence segment %d has invalid start/end coordinates", segmentIndex))
        return
    end

    local dx, dy, dz = ex - sx, ey - sy, ez - sz
    local segmentLength = math.sqrt(dx * dx + dz * dz)
    if segmentLength <= 0.0001 then
        addWarning(warnings, string.format("Fence segment %d has zero length", segmentIndex))
        return
    end
    local rotationY = math.atan2(dx, dz)

    if data.class == "FenceGate" then
        local gate = cloneMappedNode(cache, data.nodePath, segmentNode)
        if gate == nil then
            addWarning(warnings, string.format("Fence gate mapping not found for '%s'", tostring(segment.id)))
            return
        end
        local gateY = resolveLocalTerrainHeight(terrainNode, sx, sz, sy, anchor)
        setTranslation(gate, sx, gateY, sz)
        setRotation(gate, 0, rotationY, 0)
        return
    end

    if data.panels == nil or #data.panels == 0 then
        addWarning(warnings, string.format("Fence segment definition '%s' has no panels", tostring(segment.id)))
        return
    end

    local baseLength = data.panels[1].length or 2
    local maxScale = data.maxScale or 1.3
    local minScale = 1 / maxScale
    local panelCount = math.floor(segmentLength / baseLength)
    local rest = segmentLength - panelCount * baseLength
    local scales = {}
    if panelCount == 0 then
        scales[1] = math.max(minScale, math.min(maxScale, segmentLength / baseLength))
    elseif rest == 0 then
        for index = 1, panelCount do scales[index] = 1 end
    elseif rest >= baseLength * minScale then
        for index = 1, panelCount do scales[index] = 1 end
        table.insert(scales, rest / baseLength)
    else
        for index = 1, panelCount - 1 do scales[index] = 1 end
        scales[panelCount] = math.max(minScale, math.min(maxScale, (baseLength + rest) / baseLength))
    end

    local currentX, currentY, currentZ = sx, sy, sz
    for panelIndex, scale in ipairs(scales) do
        local usedLength = baseLength * scale
        local step = usedLength / segmentLength
        local nextX = currentX + dx * step
        local nextY = currentY + dy * step
        local nextZ = currentZ + dz * step
        local terrainStartY = resolveLocalTerrainHeight(terrainNode, currentX, currentZ, currentY, anchor)
        local terrainEndY = resolveLocalTerrainHeight(terrainNode, nextX, nextZ, nextY, anchor)
        local panelDef = chooseVariant(data.panels, segmentIndex + panelIndex - 1)
        local panel = cloneMappedNode(cache, panelDef.nodePath, segmentNode)
        if panel ~= nil then
            setTranslation(panel, currentX, terrainStartY, currentZ)
            setRotation(panel, 0, rotationY, 0)
            setScale(panel, 1, 1, scale)
            applyYOffsetRecursive(panel, terrainEndY - terrainStartY)
        end

        local poleDef = chooseVariant(data.poles, segmentIndex + panelIndex - 1)
        if poleDef ~= nil then
            local pole = cloneMappedNode(cache, poleDef.nodePath, segmentNode)
            if pole ~= nil then
                setTranslation(pole, currentX, terrainStartY, currentZ)
                setRotation(pole, 0, rotationY, 0)
            end
        end

        currentX, currentY, currentZ = nextX, nextY, nextZ
    end

    local placeEndPole = true
    if nextSegment ~= nil and (nextData == nil or nextData.class ~= "FenceGate") then
        local nsx, nsy, nsz = M79Utils.parseVec3(nextSegment.start)
        if nsx ~= nil and math.abs(ex - nsx) < 0.001 and math.abs(ey - nsy) < 0.001 and math.abs(ez - nsz) < 0.001 then
            placeEndPole = false
        end
    end
    local endPoleDef = chooseVariant(data.poles, segmentIndex + #scales)
    if placeEndPole and endPoleDef ~= nil then
        local endPole = cloneMappedNode(cache, endPoleDef.nodePath, segmentNode)
        if endPole ~= nil then
            local endPoleY = resolveLocalTerrainHeight(terrainNode, ex, ez, ey, anchor)
            setTranslation(endPole, ex, endPoleY, ez)
            setRotation(endPole, 0, rotationY, 0)
        end
    end
end

local function drawFenceSegment(segment, terrainNode, offsetX, offsetY, offsetZ)
    local sx, sy, sz = M79Utils.parseVec3(segment.start)
    local ex, ey, ez = M79Utils.parseVec3(segment["end"])
    if sx == nil or ex == nil then
        return
    end
    sx, sy, sz = sx + offsetX, sy + offsetY, sz + offsetZ
    ex, ey, ez = ex + offsetX, ey + offsetY, ez + offsetZ
    sy = resolveTerrainHeight(terrainNode, sx, sz, sy)
    ey = resolveTerrainHeight(terrainNode, ex, ez, ey)
    local dx, dz = ex - sx, ez - sz
    local length = math.sqrt(dx * dx + dz * dz)
    if length <= 0.001 then
        return
    end

    local ndx, ndz = dx / length, dz / length
    local halfWidth, height = 0.125, 2
    local b1x, b1y, b1z = sx - ndz * halfWidth, sy, sz + ndx * halfWidth
    local b2x, b2y, b2z = sx + ndz * halfWidth, sy, sz - ndx * halfWidth
    local b3x, b3y, b3z = ex + ndz * halfWidth, ey, ez - ndx * halfWidth
    local b4x, b4y, b4z = ex - ndz * halfWidth, ey, ez + ndx * halfWidth
    local t1x, t1y, t1z = b1x, b1y + height, b1z
    local t2x, t2y, t2z = b2x, b2y + height, b2z
    local t3x, t3y, t3z = b3x, b3y + height, b3z
    local t4x, t4y, t4z = b4x, b4y + height, b4z
    local r, g, b = 0, 0.8, 1

    drawDebugLine(b1x,b1y,b1z, r,g,b, b2x,b2y,b2z, r,g,b, false)
    drawDebugLine(b2x,b2y,b2z, r,g,b, b3x,b3y,b3z, r,g,b, false)
    drawDebugLine(b3x,b3y,b3z, r,g,b, b4x,b4y,b4z, r,g,b, false)
    drawDebugLine(b4x,b4y,b4z, r,g,b, b1x,b1y,b1z, r,g,b, false)
    drawDebugLine(t1x,t1y,t1z, r,g,b, t2x,t2y,t2z, r,g,b, false)
    drawDebugLine(t2x,t2y,t2z, r,g,b, t3x,t3y,t3z, r,g,b, false)
    drawDebugLine(t3x,t3y,t3z, r,g,b, t4x,t4y,t4z, r,g,b, false)
    drawDebugLine(t4x,t4y,t4z, r,g,b, t1x,t1y,t1z, r,g,b, false)
    drawDebugLine(b1x,b1y,b1z, r,g,b, t1x,t1y,t1z, r,g,b, false)
    drawDebugLine(b2x,b2y,b2z, r,g,b, t2x,t2y,t2z, r,g,b, false)
    drawDebugLine(b3x,b3y,b3z, r,g,b, t3x,t3y,t3z, r,g,b, false)
    drawDebugLine(b4x,b4y,b4z, r,g,b, t4x,t4y,t4z, r,g,b, false)
end

function MPTFencePreview.drawEntry(toolkit, entry)
    if entry ~= nil and (entry.isFence or entry.hasHusbandryFence) and entry.status ~= nil and entry.status.previewLoaded then
        local segments = entry.isFence and entry.fenceSegments or entry.husbandryFenceSegments
        local terrainNode = getTerrainNode()
        local runtimeKey = entry.isFence and entry.runtimeKey or (entry.runtimeKey .. ":husbandryFence")
        local wrapper = toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[runtimeKey] or nil
        local offsetX, offsetY, offsetZ = 0, 0, 0
        if wrapper ~= nil and wrapper ~= 0 and entityExists(wrapper) then
            local originalX, originalY, originalZ = getWrapperOriginalTranslation(wrapper)
            local x, y, z = getTranslation(wrapper)
            offsetX, offsetY, offsetZ = x - originalX, y - originalY, z - originalZ
        end
        for _, segment in ipairs(segments or {}) do
            drawFenceSegment(segment, terrainNode, offsetX, offsetY, offsetZ)
        end
    end
end

function MPTFencePreview.draw(toolkit)
    local entry = toolkit.placeablesByRuntimeKey ~= nil and toolkit.placeablesByRuntimeKey[toolkit.selectedPlaceableRuntimeKey] or nil
    MPTFencePreview.drawEntry(toolkit, entry)
end

function MPTFencePreview.ensureDrawListener(toolkit)
    if toolkit.fenceDrawListener == nil then
        toolkit.fenceDrawListener = addDrawListener("mptFencePreviewDraw", toolkit, MPTFencePreview.draw)
    end
end

function MPTFencePreview.removeDrawListener(toolkit)
    if toolkit.fenceDrawListener ~= nil then
        removeDrawListener(toolkit.fenceDrawListener)
        toolkit.fenceDrawListener = nil
    end
end

function MPTFencePreview.create(toolkit, entry, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or (entry ~= nil and entry.fenceSegments) or {}
    if entry == nil or definition == nil or #segments == 0 then
        return nil, {"Fence entry has no segments"}
    end

    local fenceData, fenceDataError = readFenceData(resolvedXmlFilename, definition.i3dMappings or {})
    if fenceData == nil then
        return nil, {fenceDataError}
    end

    local sourceGroup = MPTPreviewManager.getOrCreateFenceGroup()
    if sourceGroup == nil then
        return nil, {"Could not create fence source group"}
    end
    local runtimeKey = options.runtimeKey or entry.runtimeKey
    local wrapperName = MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry) .. (options.auxiliary and " Fence" or "")
    local wrapper = createTransformGroup(wrapperName)
    link(sourceGroup, wrapper)
    local wrapperAnchor = getFenceAnchor(segments)
    if wrapperAnchor ~= nil then
        setTranslation(wrapper, wrapperAnchor.x, wrapperAnchor.y, wrapperAnchor.z)
        if not options.auxiliary then
            setRotation(wrapper, 0, wrapperAnchor.rotationY, 0)
        end
    end
    MPTPreviewManager.applyPreviewAttributes(wrapper, {
        runtimeKey = runtimeKey,
        uniqueId = options.auxiliary and nil or entry.uniqueId,
        modName = entry.modName,
        xmlFilename = entry.filename,
        placeablesXmlIndex = entry.index,
        sourceType = entry.sourceType,
        metadataEditable = false,
        displayName = entry.displayName,
        nameL10nKey = entry.nameL10nKey,
        customImageFilename = entry.customImageFilename
    })
    setUserAttribute(wrapper, "mptFencePreview", UserAttributeType.BOOLEAN, true)
    setUserAttribute(wrapper, "mptFencePointEditing", UserAttributeType.BOOLEAN, true)
    if options.auxiliary then setUserAttribute(wrapper, "mptAuxiliaryPreview", UserAttributeType.BOOLEAN, true) end
    captureWrapperTransform(wrapper, options.auxiliary)
    setLockedGroup(wrapper, false)

    local warnings = {}
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings) then
        delete(wrapper)
        return nil, {"Fence I3D could not be loaded: " .. tostring(definition.i3dFilename)}
    end

    local controlPoints = buildControlPoints(segments, fenceData, runtimeKey, {
        allowOpenEnds = not options.auxiliary,
        allowGatePoints = not options.auxiliary
    })
    createControlPointNodes(wrapper, controlPoints, segments, fenceData, definition)
    if options.auxiliary then
        entry.husbandryFenceControlPoints = controlPoints
    else
        entry.fenceControlPoints = controlPoints
    end
    MPTFencePreview.ensureDrawListener(toolkit)
    refreshViewport(true)
    return wrapper, warnings
end

function MPTFencePreview.adoptWholeFenceMove(toolkit, entry, wrapper, resolvedXmlFilename, definition, options, move)
    options = options or {}
    if options.auxiliary then
        return false, "Whole-fence movement is only supported for normal newFence fences"
    end

    local staged, stageError = MPTFencePreview.stageWholeFenceTranslation(entry, false, move)
    if staged == nil then
        return false, stageError
    end
    local fenceData, fenceDataError = readFenceData(resolvedXmlFilename, definition.i3dMappings or {})
    if fenceData == nil then
        return false, fenceDataError
    end

    local _, wrapperRotationY = getRotation(wrapper)
    local newAnchor = {
        x = move.observedX,
        y = move.observedY,
        z = move.observedZ,
        rotationY = wrapperRotationY
    }
    local warnings = {}
    if not rebuildGeometry(wrapper, staged.segments, fenceData, definition, warnings, newAnchor) then
        return false, "Fence geometry could not be rebuilt"
    end
    if not MPTFencePreview.applyWholeFenceTranslationModel(entry, staged, newAnchor) then
        return false, "Translated fence model could not be applied"
    end

    setTranslation(wrapper, newAnchor.x, newAnchor.y, newAnchor.z)
    setWrapperOriginalTranslation(wrapper, newAnchor.x, newAnchor.y, newAnchor.z)
    local selectionNode = options.selectionNode
    if selectionNode ~= nil and selectionNode ~= 0 and entityExists(selectionNode) then
        M79Utils.selectAndRefresh(selectionNode)
    end
    refreshViewport(true)
    return true, warnings, #staged.points
end

function MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or entry.fenceSegments or {}

    local fenceData, fenceDataError = readFenceData(resolvedXmlFilename, definition.i3dMappings or {})
    if fenceData == nil then
        return false, fenceDataError
    end

    local points = options.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local anchorX, anchorY, anchorZ = getTranslation(wrapper)
    local _, wrapperRotationY = getRotation(wrapper)
    local stagedSegments = {}
    for segmentIndex, segment in ipairs(segments) do
        stagedSegments[segmentIndex] = {
            id = segment.id,
            start = segment.start,
            ["end"] = segment["end"]
        }
    end

    local changedPoints = {}
    local gateGroups = {}
    for _, point in ipairs(points or {}) do
        if point.editable and point.node ~= nil and entityExists(point.node) then
            local x, y, z = getTranslation(point.node)
            local worldX, worldY, worldZ = toWorldPosition(x, y, z, anchorX, anchorY, anchorZ, wrapperRotationY)
            local position = M79Utils.fmtPos(worldX, worldY, worldZ)
            if point.gateSegmentIndex ~= nil then
                gateGroups[point.gateSegmentIndex] = gateGroups[point.gateSegmentIndex] or {}
                table.insert(gateGroups[point.gateSegmentIndex], {point = point, observedPosition = position})
            elseif not positionsMatch(position, point.position) then
                table.insert(changedPoints, {point = point, position = position})
            end
        end
    end

    for _, gatePoints in pairs(gateGroups) do
        if #gatePoints ~= 2 then
            return false, "An editable gate no longer has exactly two control points"
        end
        if gatePoints[1].point.gatePartnerPointIndex ~= gatePoints[2].point.index
            or gatePoints[2].point.gatePartnerPointIndex ~= gatePoints[1].point.index then
            return false, "The gate control-point pairing is inconsistent"
        end
        local moveX, moveY, moveZ = nil, nil, nil
        for _, gatePoint in ipairs(gatePoints) do
            if not positionsMatch(gatePoint.observedPosition, gatePoint.point.position) then
                local x, y, z = M79Utils.parseVec3(gatePoint.observedPosition)
                local originalX, originalY, originalZ = M79Utils.parseVec3(gatePoint.point.position)
                if x == nil or originalX == nil then
                    return false, "A gate control point has invalid coordinates"
                end
                local deltaX, deltaY, deltaZ = x - originalX, y - originalY, z - originalZ
                if moveX ~= nil and (math.abs(moveX - deltaX) >= 0.001 or math.abs(moveY - deltaY) >= 0.001 or math.abs(moveZ - deltaZ) >= 0.001) then
                    return false, "Both gate control points must be moved by the same offset"
                end
                moveX, moveY, moveZ = deltaX, deltaY, deltaZ
            end
        end
        if moveX ~= nil then
            for _, gatePoint in ipairs(gatePoints) do
                local originalX, originalY, originalZ = M79Utils.parseVec3(gatePoint.point.position)
                table.insert(changedPoints, {
                    point = gatePoint.point,
                    position = M79Utils.fmtPos(originalX + moveX, originalY + moveY, originalZ + moveZ)
                })
            end
        end
    end

    if #changedPoints == 0 then
        return false, "No moved fence control points were found"
    end

    for _, changed in ipairs(changedPoints) do
        local point = changed.point
        local beforeIndex = point.beforeSegmentIndex
        local afterIndex = point.afterSegmentIndex
        local beforeSegment = beforeIndex ~= nil and stagedSegments[beforeIndex] or nil
        local afterSegment = afterIndex ~= nil and stagedSegments[afterIndex] or nil
        if beforeSegment == nil and afterSegment == nil then
            return false, "A moved fence point has no adjacent segment"
        end
        if beforeIndex ~= nil and beforeSegment == nil then
            return false, "A moved fence point references a missing previous segment"
        end
        if afterIndex ~= nil and afterSegment == nil then
            return false, "A moved fence point references a missing next segment"
        end
        if beforeSegment ~= nil then
            beforeSegment["end"] = changed.position
        end
        if afterSegment ~= nil then
            afterSegment.start = changed.position
        end
    end

    local previewAnchor = options.auxiliary and {
        x = anchorX,
        y = anchorY,
        z = anchorZ,
        rotationY = wrapperRotationY
    } or getFenceAnchor(stagedSegments)
    if previewAnchor == nil then
        return false, "Fence preview anchor could not be calculated"
    end
    local warnings = {}
    if not rebuildGeometry(wrapper, stagedSegments, fenceData, definition, warnings, previewAnchor) then
        return false, "Fence geometry could not be rebuilt"
    end

    for segmentIndex, stagedSegment in ipairs(stagedSegments) do
        segments[segmentIndex].start = stagedSegment.start
        segments[segmentIndex]["end"] = stagedSegment["end"]
    end
    for _, changed in ipairs(changedPoints) do
        changed.point.position = changed.position
        setUserAttribute(changed.point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, changed.position)
    end
    if not options.auxiliary then
        setTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
        setRotation(wrapper, 0, previewAnchor.rotationY, 0)
        setWrapperOriginalTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
        setWrapperOriginalRotation(wrapper, 0, previewAnchor.rotationY, 0)
    end
    local terrainNode = getTerrainNode()
    for _, point in ipairs(points or {}) do
        if point.node ~= nil and entityExists(point.node) then
            local x, y, z = M79Utils.parseVec3(point.position)
            local localX, localY, localZ = toWrapperLocalPosition(
                point.position,
                previewAnchor.x,
                previewAnchor.y,
                previewAnchor.z,
                previewAnchor.rotationY
            )
            setTranslation(point.node, localX, localY, localZ)
            local pole = getChild(point.node, "pole")
            if pole ~= nil and pole ~= 0 then
                local terrainY = resolveTerrainHeight(terrainNode, x, z, y)
                setTranslation(pole, 0, terrainY - y, 0)
            end
            MPTFencePreview.applyControlPointRotation(point.node, point, stagedSegments, fenceData, previewAnchor.rotationY)
        end
    end
    local selectionNode = options.selectionNode
    if selectionNode ~= nil and selectionNode ~= 0 and entityExists(selectionNode) then
        M79Utils.selectAndRefresh(selectionNode)
    end
    refreshViewport(true)
    return true, warnings, #changedPoints
end

function MPTFencePreview.updateSelectedPoint(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        return false, "Select one fence control point in the Scenegraph or toolkit tree"
    end
    if not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePointEditable")) then
        return false, "The selected fence point is locked"
    end
    if MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey") ~= (options.runtimeKey or entry.runtimeKey) then
        return false, "The selected fence point belongs to a different fence"
    end
    options.selectionNode = selectedNode
    return MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
end

function MPTFencePreview.restoreControlPoints(entry, wrapper, auxiliary)
    if entry == nil or wrapper == nil or wrapper == 0 then
        return {}
    end
    captureWrapperTransform(wrapper, auxiliary)
    local anchorX, anchorY, anchorZ = getTranslation(wrapper)
    local _, rotationY = getRotation(wrapper)
    local points = {}
    local function visit(node)
        if M79Utils.toBool(getUserAttribute(node, "mptFencePoint")) then
            local pointIndex = getUserAttribute(node, "mptFencePointIndex")
            local originalPosition = getUserAttribute(node, "mptFenceOriginalPosition")
            if string.isNilOrWhitespace(originalPosition) then
                local x, y, z = getTranslation(node)
                local worldX, worldY, worldZ = toWorldPosition(x, y, z, anchorX, anchorY, anchorZ, rotationY)
                originalPosition = M79Utils.fmtPos(worldX, worldY, worldZ)
            end
            local xmlPosition = getUserAttribute(node, "mptFenceXmlPosition")
            if string.isNilOrWhitespace(xmlPosition) then
                xmlPosition = originalPosition
            end
            points[pointIndex] = {
                index = pointIndex,
                name = getName(node),
                isGatePoint = getName(node):sub(1, 10) == "gatePoint_",
                position = originalPosition,
                xmlPosition = xmlPosition,
                beforeSegmentIndex = getUserAttribute(node, "mptFenceSegmentBefore"),
                afterSegmentIndex = getUserAttribute(node, "mptFenceSegmentAfter"),
                gateSegmentIndex = getUserAttribute(node, "mptFenceGateSegment"),
                gatePartnerPointIndex = getUserAttribute(node, "mptFenceGatePartnerPoint"),
                editable = M79Utils.toBool(getUserAttribute(node, "mptFencePointEditable")),
                wholeFenceMovePending = M79Utils.toBool(getUserAttribute(node, "mptFenceWholeMovePending")),
                runtimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey"),
                node = node
            }
            if points[pointIndex].isGatePoint and points[pointIndex].gateSegmentIndex == nil then
                points[pointIndex].editable = false
                setUserAttribute(node, "mptFencePointEditable", UserAttributeType.BOOLEAN, false)
            end
        end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            visit(getChildAt(node, childIndex))
        end
    end
    visit(wrapper)
    if auxiliary then
        entry.husbandryFenceControlPoints = points
    else
        entry.fenceControlPoints = points
    end
    return points
end

function MPTFencePreview.getPendingXmlPoints(entry, auxiliary)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local pending = {}
    for _, point in ipairs(points or {}) do
        if (point.editable or point.wholeFenceMovePending) and not positionsMatch(point.position, point.xmlPosition) then
            table.insert(pending, point)
        end
    end
    return pending
end

function MPTFencePreview.getMovedScenePoints(entry, auxiliary)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local moved = {}
    for _, point in ipairs(points or {}) do
        if point.editable and point.node ~= nil and entityExists(point.node) then
            local x, y, z = getTranslation(point.node)
            local wrapper = getParent(point.node)
            local anchorX, anchorY, anchorZ = getTranslation(wrapper)
            local _, rotationY = getRotation(wrapper)
            local worldX, worldY, worldZ = toWorldPosition(x, y, z, anchorX, anchorY, anchorZ, rotationY)
            local observedPosition = M79Utils.fmtPos(worldX, worldY, worldZ)
            if not positionsMatch(observedPosition, point.position) then
                table.insert(moved, {
                    point = point,
                    observedPosition = observedPosition
                })
            end
        end
    end
    return moved
end

function MPTFencePreview.validatePendingGateTranslations(entry, auxiliary, pendingPoints)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local pendingByIndex = {}
    for _, point in ipairs(pendingPoints or {}) do
        pendingByIndex[point.index] = point
    end
    for _, point in ipairs(pendingPoints or {}) do
        if point.gateSegmentIndex ~= nil then
            local partner = points ~= nil and points[point.gatePartnerPointIndex] or nil
            if partner == nil
                or partner.gateSegmentIndex ~= point.gateSegmentIndex
                or partner.gatePartnerPointIndex ~= point.index then
                return false, "Both control points of a moved gate must be saved together"
            end
            local x, y, z = M79Utils.parseVec3(point.position)
            local xmlX, xmlY, xmlZ = M79Utils.parseVec3(point.xmlPosition)
            local partnerX, partnerY, partnerZ = M79Utils.parseVec3(partner.position)
            local partnerXmlX, partnerXmlY, partnerXmlZ = M79Utils.parseVec3(partner.xmlPosition)
            if x == nil or xmlX == nil or partnerX == nil or partnerXmlX == nil then
                return false, "A gate control point has invalid coordinates"
            end
            if math.abs((x - xmlX) - (partnerX - partnerXmlX)) >= 0.001
                or math.abs((y - xmlY) - (partnerY - partnerXmlY)) >= 0.001
                or math.abs((z - xmlZ) - (partnerZ - partnerXmlZ)) >= 0.001 then
                return false, "Both gate control points must retain the same offset"
            end
            if pendingByIndex[partner.index] == nil then
                return false, "Both control points of a moved gate must be saved together"
            end
        end
    end
    return true
end

function MPTFencePreview.markPointsSaved(points)
    for _, point in ipairs(points or {}) do
        point.xmlPosition = point.position
        point.wholeFenceMovePending = false
        if point.node ~= nil and entityExists(point.node) then
            setUserAttribute(point.node, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, false)
        end
    end
end
