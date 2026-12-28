-- Author: Morima79
-- Name: MPTFencePreview
-- Description: Temporary newFence and husbandry-fence geometry previews for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.1

MPTFencePreview = {}

local isBlank = M79Utils.isBlank
local SERIES_JOIN_TOLERANCE = 0.5
local TOPOLOGY_TOLERANCE = 0.01

local function getSeriesLinkKey(endSegmentIndex, startSegmentIndex)
    if endSegmentIndex == nil or startSegmentIndex == nil then return nil end
    return string.format("%d:%d", endSegmentIndex, startSegmentIndex)
end

local function addWarning(warnings, message)
    table.insert(warnings, message)
end

local function resolveFenceNodePath(nodeName, i3dMappings)
    if isBlank(nodeName) then
        return nil
    end
    local mappedPath = i3dMappings ~= nil and i3dMappings[nodeName] or nil
    if not isBlank(mappedPath) then
        return mappedPath
    end
    local directPath = tostring(nodeName)
    if directPath:match("^%d") ~= nil
        and directPath:match("%d$") ~= nil
        and directPath:find("[^%d>|]") == nil
        and directPath:find("[>|][>|]") == nil then
        return directPath
    end
    return nil
end

local fenceDefinitions, catalogSegments = {}, {}
local emptyMappings = {}

function MPTFencePreview.clearFenceDefinitionCache()
    fenceDefinitions, catalogSegments = {}, {}
end

local function readParts(xmlId, root, panel)
    local parts = {}
    local index = 0
    while true do
        local key = string.format("%s(%d)", root, index)
        if not hasXMLProperty(xmlId, key) then break end
        local part = {nodeName = getXMLString(xmlId, key .. "#node")}
        if panel then part.length = getXMLFloat(xmlId, key .. "#length") or 2 end
        table.insert(parts, part)
        index = index + 1
    end
    return parts
end

local function readDefinition(xmlId)
    local definition = {segments = {}, classes = {}, geometry = setmetatable({}, {__mode = "k"})}
    local index = 0
    while true do
        local key = string.format("placeable.fence.segment(%d)", index)
        if not hasXMLProperty(xmlId, key) then break end
        local id = getXMLString(xmlId, key .. "#id")
        if not isBlank(id) then
            local segment = {id = id, class = getXMLString(xmlId, key .. "#class") or "FenceSegment"}
            if segment.class == "FenceGate" then
                segment.nodeName = getXMLString(xmlId, key .. ".gate#node")
                segment.length = getXMLFloat(xmlId, key .. ".gate#length")
            else
                segment.maxScale = getXMLFloat(xmlId, key .. ".panels#maxScale") or 1.3
                segment.poles = readParts(xmlId, key .. ".poles.pole", false)
                segment.panels = readParts(xmlId, key .. ".panels.panel", true)
            end
            table.insert(definition.segments, segment)
            definition.classes[id] = {class = segment.class}
        end
        index = index + 1
    end
    return definition
end

-- Catalog scans already hold the raw XML. Parent overrides are resolved by
-- XMLFile.load for rendering, so never substitute the raw child for that view.
function MPTFencePreview.getCatalogSegments(filename, xmlId)
    local key = M79Utils.normalizeSlashes(filename)
    if catalogSegments[key] ~= nil then return catalogSegments[key] end
    if xmlId == nil then
        local handle = loadXMLFile("mptFenceCatalogSelection", filename)
        if handle == nil or handle == 0 then return nil, MPTLocalization.text("inspectFence") end
        local ok, result = pcall(MPTFencePreview.getCatalogSegments, filename, handle)
        MPTXmlTransaction.closeXml(handle)
        if not ok then return nil, tostring(result) end
        return result
    end
    if not hasXMLProperty(xmlId, "placeable.fence.segment(0)") then return {} end
    local definition
    if hasXMLProperty(xmlId, "placeable.parentFile") then
        definition = readDefinition(xmlId)
    else
        definition = fenceDefinitions[key] or readDefinition(xmlId)
        fenceDefinitions[key] = definition
    end
    catalogSegments[key] = definition.segments
    return definition.segments
end

local function getFenceDefinition(xmlFilename)
    local key = M79Utils.normalizeSlashes(xmlFilename)
    if fenceDefinitions[key] ~= nil then return fenceDefinitions[key] end
    local xmlFile = XMLFile.load("mptFenceDefinition", xmlFilename)
    if xmlFile == nil then return nil, "Could not load fence XML: " .. tostring(xmlFilename) end
    local ok, definition = pcall(readDefinition, xmlFile.handle)
    if ok and not xmlFile:hasProperty("placeable.parentFile") and catalogSegments[key] == nil then
        catalogSegments[key] = definition.segments
    end
    xmlFile:delete()
    if not ok then return nil, tostring(definition) end
    fenceDefinitions[key] = definition
    return definition
end

local function resolveParts(parts, mappings)
    local result = {}
    for _, part in ipairs(parts) do
        local path = resolveFenceNodePath(part.nodeName, mappings)
        if not isBlank(path) then
            table.insert(result, {nodeName = part.nodeName, nodePath = path, length = part.length})
        end
    end
    return result
end

local function getFenceData(xmlFilename, i3dMappings, classesOnly)
    local definition, err = getFenceDefinition(xmlFilename)
    if definition == nil then return nil, err end
    if classesOnly then return definition.classes end
    local mappings = i3dMappings or emptyMappings
    if definition.geometry[mappings] ~= nil then return definition.geometry[mappings] end
    local data = {}
    for _, segment in ipairs(definition.segments) do
        if segment.class == "FenceGate" then
            data[segment.id] = {
                class = segment.class, nodeName = segment.nodeName, length = segment.length or 2,
                nodePath = resolveFenceNodePath(segment.nodeName, mappings)
            }
        else
            data[segment.id] = {
                class = "FenceSegment", maxScale = segment.maxScale,
                poles = resolveParts(segment.poles, mappings), panels = resolveParts(segment.panels, mappings)
            }
        end
    end
    definition.geometry[mappings] = data
    return data
end

MPTFencePreview.readFenceData = getFenceData

local function firstNormalSegment(segments, requestedSegmentId)
    for _, segment in ipairs(segments) do
        if segment.class ~= "FenceGate" and (isBlank(requestedSegmentId) or requestedSegmentId == segment.id) then
            return segment
        end
    end
end

function MPTFencePreview.getCatalogSegmentId(filename, xmlId)
    local segments, err = MPTFencePreview.getCatalogSegments(filename, xmlId)
    if segments == nil then return nil, err end
    local segment = firstNormalSegment(segments)
    if segment == nil then return nil, "Fence definition has no normal segment" end
    return segment.id
end

function MPTFencePreview.getSegmentInfo(xmlFilename, requestedSegmentId)
    local definition, err = getFenceDefinition(xmlFilename)
    if definition == nil then return nil, err end
    local segment = firstNormalSegment(definition.segments, requestedSegmentId)
    if segment ~= nil then
        -- Editing uses the first XML panel even when its node cannot be displayed.
        local panelLength = segment.panels[1] and segment.panels[1].length or 2
        local maxScale = segment.maxScale
        return {
            id = segment.id,
            panelLength = panelLength,
            maxScale = maxScale,
            minimumLength = maxScale > 0 and panelLength / maxScale or panelLength
        }
    end
    return nil, isBlank(requestedSegmentId)
        and "Fence definition has no normal segment"
        or "Fence definition has no normal segment with id '" .. tostring(requestedSegmentId) .. "'"
end

function MPTFencePreview.getDefaultSegmentInfo(xmlFilename)
    return MPTFencePreview.getSegmentInfo(xmlFilename, nil)
end

function MPTFencePreview.getDefaultSegmentId(xmlFilename)
    local info, infoError = MPTFencePreview.getDefaultSegmentInfo(xmlFilename)
    return info ~= nil and info.id or nil, infoError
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

local function positionsMatch(a, b, tolerance)
    tolerance = tolerance or 0.001
    local ax, ay, az = M79Utils.parseVec3(a)
    local bx, by, bz = M79Utils.parseVec3(b)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < tolerance
        and math.abs(ay - by) < tolerance
        and math.abs(az - bz) < tolerance
end

local function topologyVectorsMatch(ax, ay, az, bx, by, bz)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < TOPOLOGY_TOLERANCE
        and math.abs(ay - by) < TOPOLOGY_TOLERANCE
        and math.abs(az - bz) < TOPOLOGY_TOLERANCE
end

local function topologyPositionsMatch(a, b)
    local ax, ay, az = M79Utils.parseVec3(a)
    local bx, by, bz = M79Utils.parseVec3(b)
    return topologyVectorsMatch(ax, ay, az, bx, by, bz)
end

MPTFencePreview.topologyPositionsMatch = topologyPositionsMatch

local function resolveHusbandryFenceSections(placeableRoot, placeableDefinition)
    local husbandryFence = placeableDefinition ~= nil and placeableDefinition.husbandryFence or nil
    if husbandryFence == nil or #(husbandryFence.sections or {}) == 0 then
        return nil, "Placeable definition has no husbandry fence sections"
    end
    local i3dRoot = MPTPreviewManager.getPlaceableI3DRoot(placeableRoot)
    if i3dRoot == nil or i3dRoot == 0 or not entityExists(i3dRoot) then
        return nil, "Placeable I3D root is not available"
    end

    local resolvedSections = {}
    for _, section in ipairs(husbandryFence.sections) do
        if isBlank(section.segmentId) then
            return nil, string.format("Husbandry fence section %d has no segmentId", section.index or (#resolvedSections + 1))
        end
        local points = {}
        for _, nodeName in ipairs(section.nodes or {}) do
            local node = MPTPathResolver.resolveI3DNode(i3dRoot, nodeName, placeableDefinition.i3dMappings)
            if node == nil or node == 0 or not entityExists(node) then
                return nil, string.format("Husbandry fence node '%s' could not be resolved", tostring(nodeName))
            end
            local x, y, z = getWorldTranslation(node)
            table.insert(points, {x = x, y = y, z = z, position = M79Utils.fmtPos(x, y, z)})
        end
        if #points < 2 then
            return nil, string.format("Husbandry fence section %d has fewer than two resolved nodes", section.index or (#resolvedSections + 1))
        end
        for pointIndex = 1, #points - 1 do
            local dx = points[pointIndex + 1].x - points[pointIndex].x
            local dz = points[pointIndex + 1].z - points[pointIndex].z
            if dx * dx + dz * dz <= 0.00000001 then
                return nil, string.format(
                    "Husbandry fence section %d contains a zero-length horizontal segment",
                    section.index or (#resolvedSections + 1)
                )
            end
        end
        table.insert(resolvedSections, {
            segmentId = section.segmentId,
            customizable = section.customizable == true,
            isReversed = section.isReversed == true,
            points = points
        })
    end
    return resolvedSections, nil
end

local function appendHusbandrySegment(segments, section, startPoint, endPoint)
    local startPosition = startPoint.position or M79Utils.fmtPos(startPoint.x, startPoint.y, startPoint.z)
    local endPosition = endPoint.position or M79Utils.fmtPos(endPoint.x, endPoint.y, endPoint.z)
    if section.isReversed then
        startPosition, endPosition = endPosition, startPosition
    end
    table.insert(segments, {
        id = section.segmentId,
        start = startPosition,
        ["end"] = endPosition
    })
end

local function interpolatePoint(startPoint, endPoint, distanceFromStart)
    local dx = endPoint.x - startPoint.x
    local dy = endPoint.y - startPoint.y
    local dz = endPoint.z - startPoint.z
    local length = math.sqrt(dx * dx + dz * dz)
    if length <= 0.000001 then return nil, length end
    local factor = math.min(1, distanceFromStart / length)
    return {
        x = startPoint.x + dx * factor,
        y = startPoint.y + dy * factor,
        z = startPoint.z + dz * factor
    }, length
end

function MPTFencePreview.buildHusbandryFenceSegments(placeableRoot, placeableDefinition, fenceXmlFilename, mode)
    mode = mode or "standard"
    if mode ~= "standard" and mode ~= "stubs" then
        return nil, "Unsupported husbandry fence creation mode: " .. tostring(mode)
    end
    local sections, sectionError = resolveHusbandryFenceSections(placeableRoot, placeableDefinition)
    if sections == nil then return nil, sectionError end

    local customizableCount = 0
    for sectionIndex, section in ipairs(sections) do
        if section.customizable then customizableCount = customizableCount + 1 end
        if section.customizable and sectionIndex ~= #sections then
            return nil, "Customizable husbandry fence section must be the last section"
        end
    end
    if mode == "stubs" and customizableCount ~= 1 then
        return nil, string.format("Start/end pieces require exactly one customizable husbandry fence section; found %d", customizableCount)
    end

    local segments = {}
    local minimumLength = nil
    for _, section in ipairs(sections) do
        local points = section.points
        if mode == "standard" or not section.customizable then
            for pointIndex = 1, #points - 1 do
                appendHusbandrySegment(segments, section, points[pointIndex], points[pointIndex + 1])
            end
        else
            local segmentInfo, segmentError = MPTFencePreview.getSegmentInfo(fenceXmlFilename, section.segmentId)
            if segmentInfo == nil then return nil, segmentError end
            minimumLength = segmentInfo.minimumLength
            local firstInner, firstLength = interpolatePoint(points[1], points[2], minimumLength)
            local lastInner, lastLength = interpolatePoint(points[#points], points[#points - 1], minimumLength)
            if firstInner == nil or lastInner == nil then
                return nil, "Customizable husbandry fence contains a zero-length boundary segment"
            end
            if #points == 2 and firstLength <= minimumLength * 2 + 0.000001 then
                appendHusbandrySegment(segments, section, points[1], points[2])
            else
                appendHusbandrySegment(segments, section, points[1], firstInner)
                appendHusbandrySegment(segments, section, lastInner, points[#points])
            end
        end
    end
    if #segments == 0 then
        return nil, "Husbandry fence definition produced no segments"
    end
    return segments, nil, {minimumLength = minimumLength, sections = sections}
end

function MPTFencePreview.getHusbandryFenceAnchors(placeableRoot, placeableDefinition, fenceXmlFilename)
    local segments, segmentError = MPTFencePreview.buildHusbandryFenceSegments(
        placeableRoot,
        placeableDefinition,
        fenceXmlFilename,
        "standard"
    )
    if segments == nil then return nil, nil, segmentError end
    return segments[1].start, segments[#segments]["end"], nil
end

local function vectorMatches(ax, ay, az, bx, by, bz)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.001
        and math.abs(ay - by) < 0.001
        and math.abs(az - bz) < 0.001
end

local function vectorMatchesTolerance(ax, ay, az, bx, by, bz, tolerance)
    tolerance = tolerance or 0.001
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < tolerance
        and math.abs(ay - by) < tolerance
        and math.abs(az - bz) < tolerance
end

local function normalizeAngleRadians(value)
    local fullTurn = math.pi * 2
    return ((value + math.pi) % fullTurn) - math.pi
end

local function getNodeYaw(node)
    if node == nil or node == 0 or not entityExists(node) then
        return 0
    end
    local directionX, _, directionZ = localDirectionToWorld(node, 0, 0, 1)
    return math.atan2(directionX, directionZ)
end

local function formatPreciseVector(x, y, z)
    return string.format("%.9f %.9f %.9f", x, y, z)
end

local function getWrapperOriginalYaw(wrapper)
    local yaw = tonumber(getUserAttribute(wrapper, "mptFenceOriginalYaw"))
    if yaw ~= nil then
        return yaw
    end
    local _, rotationY = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalRotation"))
    return rotationY or 0
end

-- GE rounds Euler yaw to a quarter turn near +/-90 degrees. Recover the
-- heading of an upright stall fence directly from its local forward axis.
local function getWrapperLocalRotation(wrapper)
    local parent = getParent(wrapper)
    if parent ~= nil and parent ~= 0 then
        local ux, uy, uz = localDirectionToLocal(wrapper, parent, 0, 1, 0)
        if vectorMatches(ux, uy, uz, 0, 1, 0) then
            local dx, _, dz = localDirectionToLocal(wrapper, parent, 0, 0, 1)
            return 0, math.atan2(dx, dz), 0
        end
    end
    return getRotation(wrapper)
end

local function setWrapperYaw(wrapper, yaw, auxiliary)
    local parent = auxiliary and getParent(wrapper) or nil
    if parent ~= nil and parent ~= 0 then
        -- setWorldRotation converts through Euler angles and can lose a small
        -- offset from a local quarter turn. Both the stall and fence are upright.
        setRotation(wrapper, 0, normalizeAngleRadians(yaw - getNodeYaw(parent)), 0)
    else
        setWorldRotation(wrapper, 0, yaw, 0)
    end
end

local function captureWrapperLocalTransform(wrapper)
    local localX, localY, localZ = getTranslation(wrapper)
    local localRx, localRy, localRz = getWrapperLocalRotation(wrapper)
    setUserAttribute(wrapper, "mptFenceOriginalLocalTranslation", UserAttributeType.STRING, formatPreciseVector(localX, localY, localZ))
    setUserAttribute(wrapper, "mptFenceOriginalLocalRotation", UserAttributeType.STRING, formatPreciseVector(localRx, localRy, localRz))
end

local function captureWrapperTransform(wrapper, auxiliary)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return false
    end
    if isBlank(getUserAttribute(wrapper, "mptFenceOriginalTranslation")) then
        local x, y, z = getWorldTranslation(wrapper)
        local rx, ry, rz = getWorldRotation(wrapper)
        local sx, sy, sz = getScale(wrapper)
        setUserAttribute(wrapper, "mptFenceOriginalTranslation", UserAttributeType.STRING, formatPreciseVector(x, y, z))
        setUserAttribute(wrapper, "mptFenceOriginalRotation", UserAttributeType.STRING, formatPreciseVector(rx, ry, rz))
        setUserAttribute(wrapper, "mptFenceOriginalScale", UserAttributeType.STRING, formatPreciseVector(sx, sy, sz))
        setUserAttribute(wrapper, "mptFenceOriginalYaw", UserAttributeType.FLOAT, getNodeYaw(wrapper))
    end
    if auxiliary and isBlank(getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation")) then
        captureWrapperLocalTransform(wrapper)
    end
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
    setUserAttribute(wrapper, "mptFenceOriginalTranslation", UserAttributeType.STRING, formatPreciseVector(x, y, z))
end

local function setWrapperOriginalRotation(wrapper, x, y, z)
    setUserAttribute(wrapper, "mptFenceOriginalRotation", UserAttributeType.STRING, formatPreciseVector(x, y, z))
    setUserAttribute(wrapper, "mptFenceOriginalYaw", UserAttributeType.FLOAT, y)
end

local function getFenceAnchor(segments, terrainNode, alignToTerrain, sampler, controlPoints)
    local anchorSegment = segments ~= nil and segments[1] or nil
    local firstXmlSeries = controlPoints ~= nil
        and controlPoints.segmentSeries ~= nil
        and controlPoints.segmentSeries[1]
        or nil
    if firstXmlSeries ~= nil and firstXmlSeries.closed ~= true then
        local logicalStartIndex = firstXmlSeries.segmentIndices ~= nil
            and firstXmlSeries.segmentIndices[1]
            or nil
        anchorSegment = logicalStartIndex ~= nil and segments[logicalStartIndex] or anchorSegment
    end
    if anchorSegment == nil then
        return nil
    end
    local x, y, z = M79Utils.parseVec3(anchorSegment.start)
    local endX, _, endZ = M79Utils.parseVec3(anchorSegment["end"])
    if x == nil or endX == nil then
        return nil
    end
    if alignToTerrain then
        y = resolveTerrainHeight(terrainNode, x, z, y, sampler)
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

local function getSeriesExpectedTranslation(seriesNode)
    local x, y, z = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedTranslation"))
    if x == nil then return getTranslation(seriesNode) end
    return x, y, z
end

local function getSeriesExpectedRotationY(seriesNode)
    local _, rotationY = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedRotation"))
    if rotationY == nil then
        local currentRotationX, currentRotationY = getRotation(seriesNode)
        rotationY = currentRotationY
    end
    return rotationY or 0
end

local function wrapperLocalToSeriesLocal(x, y, z, seriesNode)
    local seriesX, seriesY, seriesZ = getSeriesExpectedTranslation(seriesNode)
    local rotationY = getSeriesExpectedRotationY(seriesNode)
    local dx, dz = x - seriesX, z - seriesZ
    local cosY, sinY = math.cos(rotationY), math.sin(rotationY)
    return dx * cosY - dz * sinY, y - seriesY, dx * sinY + dz * cosY
end

local function setPointScenePosition(pointNode, x, y, z)
    setUserAttribute(pointNode, "mptFenceScenePosition", UserAttributeType.STRING, formatPreciseVector(x, y, z))
end

local function alignAuxiliaryControlPointToTerrain(point)
    if point == nil or point.gateSegmentIndex ~= nil
        or point.node == nil or point.node == 0 or not entityExists(point.node) then
        return false
    end
    local x, y, z = M79Utils.parseVec3(point.position)
    if x == nil then return false end
    local sceneY = resolveTerrainHeight(getTerrainNode(), x, z, y)
    setWorldTranslation(point.node, x, sceneY, z)
    local localX, localY, localZ = getTranslation(point.node)
    setUserAttribute(
        point.node,
        "mptFenceExpectedTranslation",
        UserAttributeType.STRING,
        M79Utils.fmtPos(localX, localY, localZ)
    )
    local pole = getChild(point.node, "pole")
    if pole ~= nil and pole ~= 0 then
        setTranslation(pole, 0, 0, 0)
    end
    setPointScenePosition(point.node, x, sceneY, z)
    return true
end

local function getObservedPointPosition(point)
    local worldX, worldY, worldZ = getWorldTranslation(point.node)
    local sceneX, sceneY, sceneZ = M79Utils.parseVec3(getUserAttribute(point.node, "mptFenceScenePosition"))
    local originalX, originalY, originalZ = M79Utils.parseVec3(point.position)
    if sceneX == nil or originalX == nil then
        return M79Utils.fmtPos(worldX, worldY, worldZ)
    end
    return M79Utils.fmtPos(
        originalX + worldX - sceneX,
        originalY + worldY - sceneY,
        originalZ + worldZ - sceneZ
    )
end

function MPTFencePreview.sanitizeWrapperTransform(wrapper, auxiliary, restoreLocal)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return false, nil
    end
    captureWrapperTransform(wrapper, auxiliary)

    local originalX, originalY, originalZ = getWrapperOriginalTranslation(wrapper)
    local originalYaw = getWrapperOriginalYaw(wrapper)
    local originalSx, originalSy, originalSz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalScale"))
    local x, y, z = getWorldTranslation(wrapper)
    local sx, sy, sz = getScale(wrapper)
    local currentYaw = getNodeYaw(wrapper)
    local upX, upY, upZ = localDirectionToWorld(wrapper, 0, 1, 0)
    local translationChanged = not vectorMatches(x, y, z, originalX, originalY, originalZ)
    local yawChanged = math.abs(normalizeAngleRadians(currentYaw - originalYaw)) >= 0.001
    local tiltChanged = math.abs(upX) >= 0.001 or math.abs(upY - 1) >= 0.001 or math.abs(upZ) >= 0.001
    local scaleChanged = originalSx ~= nil and not vectorMatches(sx, sy, sz, originalSx, originalSy, originalSz)

    if auxiliary then
        local originalLocalX, originalLocalY, originalLocalZ = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation"))
        local originalLocalRx, originalLocalRy, originalLocalRz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalLocalRotation"))
        local localX, localY, localZ = getTranslation(wrapper)
        local localRx, localRy, localRz = getWrapperLocalRotation(wrapper)
        local localTranslationChanged = originalLocalX ~= nil and not vectorMatches(localX, localY, localZ, originalLocalX, originalLocalY, originalLocalZ)
        local localRotationChanged = originalLocalRx ~= nil and not vectorMatches(localRx, localRy, localRz, originalLocalRx, originalLocalRy, originalLocalRz)
        local wrapperReset = restoreLocal or localTranslationChanged or localRotationChanged or scaleChanged
        if wrapperReset then
            if originalLocalX ~= nil then
                setTranslation(wrapper, originalLocalX, originalLocalY, originalLocalZ)
            end
            if originalLocalRx ~= nil then
                setRotation(wrapper, originalLocalRx, originalLocalRy, originalLocalRz)
            end
            if originalSx ~= nil then
                setScale(wrapper, originalSx, originalSy, originalSz)
            end
        end
        local parent = getParent(wrapper)
        local parentTiltReset = false
        if parent ~= nil and parent ~= 0 and entityExists(parent) then
            local parentUpX, parentUpY, parentUpZ = localDirectionToWorld(parent, 0, 1, 0)
            if math.abs(parentUpX) >= 0.001 or math.abs(parentUpY - 1) >= 0.001 or math.abs(parentUpZ) >= 0.001 then
                setWorldRotation(parent, 0, getNodeYaw(parent), 0)
                parentTiltReset = true
            end
        end
        if not wrapperReset and not parentTiltReset then
            return false, nil
        end
        refreshViewport(true)
        if parentTiltReset then
            return true, "Unsupported stall X/Z rotation was reset; position and Y rotation were preserved"
        end
        return true, "Unsupported husbandry-fence preview movement or rotation was reset"
    end

    local normalReset = false
    if tiltChanged then
        setRotation(wrapper, 0, currentYaw, 0)
        normalReset = true
    end
    if scaleChanged and originalSx ~= nil then
        setScale(wrapper, originalSx, originalSy, originalSz)
        normalReset = true
    end
    if normalReset then
        refreshViewport(true)
        if tiltChanged and scaleChanged then
            return true, "Unsupported fence X/Z rotation and scale were reset; position and Y rotation were preserved"
        elseif scaleChanged then
            return true, "Unsupported fence scale was reset; position and rotation were preserved"
        end
        return true, "Unsupported fence X/Z rotation was reset; position and Y rotation were preserved"
    end
    return false, nil
end

local INVALID_FENCE_MOVE = "The complete fence cannot be moved because its segment coordinates are invalid; correct the fence XML coordinates and reload XML data"

local function hasInvalidSegmentChain(entry, auxiliary)
    if auxiliary then
        return entry.husbandryFenceSegmentChainValid == false
    end
    return entry.fenceSegmentChainValid == false
end

-- The caller prepares the wrapper and its controls before checking the move.
function MPTFencePreview.getWholeFenceMove(entry, wrapper, auxiliary)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return nil, nil
    end

    local originalX, originalY, originalZ = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalTranslation"))
    local originalRx, originalRy, originalRz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalRotation"))
    local originalSx, originalSy, originalSz = M79Utils.parseVec3(getUserAttribute(wrapper, "mptFenceOriginalScale"))
    if originalX == nil or originalRx == nil or originalSx == nil then
        return nil, "The stored original fence-wrapper transform is invalid"
    end
    local x, y, z = getWorldTranslation(wrapper)
    local currentYaw = getNodeYaw(wrapper)
    local originalYaw = getWrapperOriginalYaw(wrapper)
    local upX, upY, upZ = localDirectionToWorld(wrapper, 0, 1, 0)
    local sx, sy, sz = getScale(wrapper)
    local translationChanged = not vectorMatches(x, y, z, originalX, originalY, originalZ)
    local rotationDeltaY = normalizeAngleRadians(currentYaw - originalYaw)
    local rotationChanged = math.abs(rotationDeltaY) >= 0.001
    local scaleChanged = not vectorMatches(sx, sy, sz, originalSx, originalSy, originalSz)
    if not translationChanged and not rotationChanged and not scaleChanged then
        return nil, nil
    end
    if scaleChanged then
        return nil, "A complete fence may be translated and rotated; reset its scale to 1 1 1 before updating or saving"
    end
    if math.abs(upX) >= 0.001 or math.abs(upY - 1) >= 0.001 or math.abs(upZ) >= 0.001 then
        return nil, "A complete fence may only be rotated around the Y axis; reset its X/Z rotation before updating or saving"
    end
    if hasInvalidSegmentChain(entry, auxiliary) then
        -- Moving an embedded wrapper here would offset it from the stall. Keep
        -- the inherited movement visible so subsequent saves still reject it.
        if not auxiliary then
            setWorldTranslation(wrapper, originalX, originalY, originalZ)
            setWorldRotation(wrapper, originalRx, originalRy, originalRz)
            setScale(wrapper, originalSx, originalSy, originalSz)
            refreshViewport(true)
        end
        return nil, INVALID_FENCE_MOVE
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
        observedZ = z,
        originalRotationY = originalYaw,
        observedRotationY = currentYaw,
        rotationY = rotationDeltaY
    }, nil
end

local function isGateSegment(segments, fenceData, segmentIndex)
    local segment = segments[segmentIndex]
    local data = segment ~= nil and fenceData[segment.id] or nil
    return data ~= nil and data.class == "FenceGate"
end

local function horizontalCell(x, z, size)
    if x == nil or z == nil or not (math.abs(x) < math.huge and math.abs(z) < math.huge) then return nil end
    return math.floor(x / size), math.floor(z / size)
end

local function indexHorizontalPoint(grid, x, z, size, point)
    local cellX, cellZ = horizontalCell(x, z, size)
    if cellX == nil then return end
    local column = grid[cellX] or {}
    grid[cellX] = column
    local cell = column[cellZ] or {}
    column[cellZ] = cell
    table.insert(cell, point)
end

local function visitNearbyPoints(grid, x, z, size, visit)
    local cellX, cellZ = horizontalCell(x, z, size)
    if cellX == nil then return end
    for dx = -1, 1 do
        local column = grid[cellX + dx]
        if column ~= nil then
            for dz = -1, 1 do
                local cell = column[cellZ + dz]
                if cell ~= nil then
                    for _, candidate in ipairs(cell) do
                        if visit(candidate) == false then return end
                    end
                end
            end
        end
    end
end

local function pointLiesOnCarrier(px, py, pz, carrier)
    local dx, dy, dz = carrier.dx, carrier.dy, carrier.dz
    local sx, sy, sz = carrier.sx, carrier.sy, carrier.sz
    local t = ((px - sx) * dx + (py - sy) * dy + (pz - sz) * dz) / carrier.lengthSquared
    if t < -0.001 or t > 1.001 then return false end
    return topologyVectorsMatch(px, py, pz, sx + t * dx, sy + t * dy, sz + t * dz)
end

-- Keep raw coordinates separate from per-frame world transforms. Editing
-- either XML string invalidates the entry, including in-place segment edits.
local segmentCoordinates = setmetatable({}, {__mode = "k"})
local function coordinatesFor(segment)
    local cached = segmentCoordinates[segment]
    if cached == nil or cached.start ~= segment.start or cached.finish ~= segment["end"] then
        local sx, sy, sz = M79Utils.parseVec3(segment.start)
        local ex, ey, ez = M79Utils.parseVec3(segment["end"])
        cached = {start = segment.start, finish = segment["end"],
            sx = sx, sy = sy, sz = sz, ex = ex, ey = ey, ez = ez}
        segmentCoordinates[segment] = cached
    end
    return cached
end

local function getSegmentEndpoints(segment)
    local c = coordinatesFor(segment)
    if c.sx == nil or c.sy == nil or c.sz == nil or c.ex == nil or c.ey == nil or c.ez == nil then return nil end
    return c
end

local function getIsolatedGateSegments(segments, fenceData)
    local gateIndices = {}
    for index in ipairs(segments) do
        if isGateSegment(segments, fenceData, index) then gateIndices[index] = true end
    end
    if next(gateIndices) == nil then return {} end

    local gates, carriers = {}, {}
    local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
    for index, segment in ipairs(segments) do
        local c = coordinatesFor(segment)
        local sx, sy, sz = c.sx, c.sy, c.sz
        local ex, ey, ez = c.ex, c.ey, c.ez
        if sx ~= nil and sy ~= nil and sz ~= nil and ex ~= nil and ey ~= nil and ez ~= nil then
            local bounds = {
                index = index, sx = sx, sy = sy, sz = sz, ex = ex, ey = ey, ez = ez,
                minX = math.min(sx, ex), maxX = math.max(sx, ex),
                minZ = math.min(sz, ez), maxZ = math.max(sz, ez)
            }
            if gateIndices[index] then
                table.insert(gates, bounds)
            else
                local dx, dy, dz = ex - sx, ey - sy, ez - sz
                local lengthSquared = dx * dx + dy * dy + dz * dz
                if lengthSquared >= 0.000001 then
                    bounds.dx, bounds.dy, bounds.dz, bounds.lengthSquared = dx, dy, dz, lengthSquared
                    -- Match the projection's endpoint extension and coordinate tolerance.
                    local paddingX = math.abs(dx) * 0.001 + TOPOLOGY_TOLERANCE
                    local paddingZ = math.abs(dz) * 0.001 + TOPOLOGY_TOLERANCE
                    bounds.minX, bounds.maxX = bounds.minX - paddingX, bounds.maxX + paddingX
                    bounds.minZ, bounds.maxZ = bounds.minZ - paddingZ, bounds.maxZ + paddingZ
                    table.insert(carriers, bounds)
                    local centerX, centerZ = (sx + ex) / 2, (sz + ez) / 2
                    minX, maxX = math.min(minX, centerX), math.max(maxX, centerX)
                    minZ, maxZ = math.min(minZ, centerZ), math.max(maxZ, centerZ)
                end
            end
        end
    end

    local isolated = {}
    if #gates == 0 or #carriers == 0 then return isolated end
    local firstAxis, lastAxis = "minX", "maxX"
    if maxZ - minZ > maxX - minX then firstAxis, lastAxis = "minZ", "maxZ" end
    local function comesFirst(left, right) return left[firstAxis] < right[firstAxis] end
    table.sort(carriers, comesFirst)
    table.sort(gates, comesFirst)
    local active, nextCarrier = {}, 1
    for _, gate in ipairs(gates) do
        while nextCarrier <= #carriers and carriers[nextCarrier][firstAxis] <= gate[firstAxis] do
            table.insert(active, carriers[nextCarrier])
            nextCarrier = nextCarrier + 1
        end
        for index = #active, 1, -1 do
            local carrier = active[index]
            if carrier[lastAxis] < gate[firstAxis] then
                active[index] = active[#active]
                active[#active] = nil
            elseif not isolated[gate.index]
                and carrier.minX <= gate.minX and carrier.maxX >= gate.maxX
                and carrier.minZ <= gate.minZ and carrier.maxZ >= gate.maxZ
                and pointLiesOnCarrier(gate.sx, gate.sy, gate.sz, carrier)
                and pointLiesOnCarrier(gate.ex, gate.ey, gate.ez, carrier) then
                isolated[gate.index] = true
            end
        end
    end
    return isolated
end

-- Index only removed sides. Several matches to one surviving segment still
-- count as a single candidate, just as in the directed neighbour selection.
function MPTFencePreview.findRemovalNeighbours(segments, removed)
    local starts, ends = {}, {}
    for index in pairs(removed) do
        local c = coordinatesFor(segments[index])
        indexHorizontalPoint(starts, c.sx, c.sz, TOPOLOGY_TOLERANCE, c)
        indexHorizontalPoint(ends, c.ex, c.ez, TOPOLOGY_TOLERANCE, c)
    end
    local predecessor, successor
    local function record(previous, index)
        if previous == nil then return index end
        return false
    end
    for index, segment in ipairs(segments) do
        if not removed[index] then
            local c = coordinatesFor(segment)
            if predecessor ~= false then
                visitNearbyPoints(starts, c.ex, c.ez, TOPOLOGY_TOLERANCE, function(other)
                    if topologyVectorsMatch(c.ex, c.ey, c.ez, other.sx, other.sy, other.sz) then
                        predecessor = record(predecessor, index)
                        return false
                    end
                end)
            end
            if successor ~= false then
                visitNearbyPoints(ends, c.sx, c.sz, TOPOLOGY_TOLERANCE, function(other)
                    if topologyVectorsMatch(c.sx, c.sy, c.sz, other.ex, other.ey, other.ez) then
                        successor = record(successor, index)
                        return false
                    end
                end)
            end
            if predecessor == false and successor == false then break end
        end
    end
    return predecessor or nil, successor or nil, predecessor == false, successor == false
end

local function getDirectedSegmentLinks(segments, fenceData)
    -- Contained gates form independent series and must not obstruct carrier joints.
    local isolatedGateSegments = getIsolatedGateSegments(segments, fenceData)

    -- Automatic joints are only reciprocal unique directed matches. Equal
    -- start/start, end/end and ambiguous branches remain independent sides.
    local startsByCell = {}
    for index, segment in ipairs(segments) do
        if not isolatedGateSegments[index] then
            local c = coordinatesFor(segment)
            local x, y, z = c.sx, c.sy, c.sz
            if y ~= nil then
                indexHorizontalPoint(startsByCell, x, z, TOPOLOGY_TOLERANCE, {index = index, x = x, y = y, z = z})
            end
        end
    end
    local endsByStart, startsByEnd = {}, {}
    local function addCandidate(candidates, index, match)
        if candidates[index] == nil then
            candidates[index] = match
        else
            candidates[index] = false
        end
    end
    for endIndex, segment in ipairs(segments) do
        if not isolatedGateSegments[endIndex] then
            local c = coordinatesFor(segment)
            local x, y, z = c.ex, c.ey, c.ez
            if y ~= nil then
                visitNearbyPoints(startsByCell, x, z, TOPOLOGY_TOLERANCE, function(candidate)
                    if candidate.index ~= endIndex
                        and topologyVectorsMatch(x, y, z, candidate.x, candidate.y, candidate.z) then
                        addCandidate(startsByEnd, endIndex, candidate.index)
                        addCandidate(endsByStart, candidate.index, endIndex)
                    end
                end)
            end
        end
    end
    local successor, predecessor = {}, {}
    for endIndex, startIndex in pairs(startsByEnd) do
        if startIndex and endsByStart[startIndex] == endIndex then
            successor[endIndex] = startIndex
            predecessor[startIndex] = endIndex
        end
    end

    return successor, predecessor, isolatedGateSegments
end

function MPTFencePreview.getSegmentDesignFilename(entry, auxiliary)
    if auxiliary then return entry.husbandryFenceResolvedXmlFilename end
    return entry.resolvedXmlFilename
end

function MPTFencePreview.getSegmentWriteOrder(segments, fenceXml)
    local keyedPositions, sortedIndices = {}, {}
    for index, segment in ipairs(segments) do
        local c = coordinatesFor(segment)
        local sx, sy, sz = c.sx, c.sy, c.sz
        local ex, ey, ez = c.ex, c.ey, c.ez
        table.insert(sortedIndices, index)
        if sx ~= nil and sy ~= nil and sz ~= nil and ex ~= nil and ey ~= nil and ez ~= nil then
            keyedPositions[index] = {sx, sz, sy, ex, ez, ey}
        end
    end
    -- Invalid coordinates cannot establish a reliable run. Keep their original indices.
    for index in ipairs(segments) do
        if keyedPositions[index] == nil then return sortedIndices end
    end
    if #sortedIndices < 2 then return sortedIndices end
    local fenceData = not isBlank(fenceXml) and getFenceData(fenceXml, nil, true) or {}
    local successor, predecessor = getDirectedSegmentLinks(segments, fenceData or {})
    local function positionLess(left, right)
        for axis, value in ipairs(keyedPositions[left]) do
            local other = keyedPositions[right][axis]
            if value ~= other then return value < other end
        end
        local leftId, rightId = segments[left].id or "", segments[right].id or ""
        if leftId ~= rightId then return leftId < rightId end
        return left < right
    end
    table.sort(sortedIndices, positionLess)
    local starts, visited = {}, {}
    local function addRun(index)
        if visited[index] then return end
        table.insert(starts, index)
        while index ~= nil and not visited[index] do
            visited[index] = true
            index = successor[index]
        end
    end
    for _, index in ipairs(sortedIndices) do
        if predecessor[index] == nil then addRun(index) end
    end
    -- A closed run starts at its lowest position, independent of the old XML order.
    for _, index in ipairs(sortedIndices) do addRun(index) end
    table.sort(starts, positionLess)
    local order = {}
    visited = {}
    for _, index in ipairs(starts) do
        while index ~= nil and not visited[index] do
            visited[index] = true
            table.insert(order, index)
            index = successor[index]
        end
    end
    return order
end

local function buildControlPoints(segments, fenceData, runtimeKey, options)
    options = options or {}
    local allowOpenEnds = options.allowOpenEnds == true
    local allowGatePoints = options.allowGatePoints == true
    local openedSeriesBreaks = options.openedSeriesBreaks or {}
    local points = {}
    local series = {}
    local function addPoint(seriesEntry, kind, value, beforeIndex, afterIndex, editable, isGatePoint)
        local pointIndex = #points + 1
        local point = {
            index = pointIndex,
            name = string.format("%s_%03d_%s", isGatePoint and "gatePoint" or "fencePoint", pointIndex, kind),
            kind = kind,
            isGatePoint = isGatePoint == true,
            position = value,
            xmlPosition = value,
            beforeXmlPosition = beforeIndex ~= nil and segments[beforeIndex]["end"] or nil,
            afterXmlPosition = afterIndex ~= nil and segments[afterIndex].start or nil,
            beforeSegmentIndex = beforeIndex,
            afterSegmentIndex = afterIndex,
            editable = editable == true,
            runtimeKey = runtimeKey,
            seriesIndex = seriesEntry.index
        }
        table.insert(points, point)
        table.insert(seriesEntry.points, point)
    end

    local successor, predecessor, isolatedGateSegments = getDirectedSegmentLinks(segments, fenceData)
    local function isGate(segmentIndex)
        return isGateSegment(segments, fenceData, segmentIndex)
    end

    local appliedOpenedSeriesBreaks = {}
    for endIndex, startIndex in pairs(successor) do
        local linkKey = getSeriesLinkKey(endIndex, startIndex)
        if openedSeriesBreaks[linkKey] then
            successor[endIndex] = nil
            predecessor[startIndex] = nil
            appliedOpenedSeriesBreaks[linkKey] = true
        end
    end

    -- Form maximal directed series without changing the XML segment order.
    local visitedSegments = {}
    local function appendSeries(firstSegmentIndex)
        if visitedSegments[firstSegmentIndex] then return end
        local segmentIndices = {}
        local current = firstSegmentIndex
        while current ~= nil and not visitedSegments[current] do
            visitedSegments[current] = true
            table.insert(segmentIndices, current)
            current = successor[current]
        end
        local seriesIndex = #series + 1
        local keyParts = {}
        local seriesValid = true
        for _, segmentIndex in ipairs(segmentIndices) do
            table.insert(keyParts, tostring(segmentIndex))
            local segment = segments[segmentIndex]
            if coordinatesFor(segment).sx == nil or coordinatesFor(segment).ex == nil then
                seriesValid = false
            end
        end
        table.insert(series, {
            index = seriesIndex,
            name = string.format("fenceSeries_%03d", seriesIndex),
            key = table.concat(keyParts, ":"),
            valid = seriesValid,
            closed = #segmentIndices > 0 and successor[segmentIndices[#segmentIndices]] == segmentIndices[1],
            segmentIndices = segmentIndices,
            points = {}
        })
    end
    for segmentIndex = 1, #segments do
        if predecessor[segmentIndex] == nil then appendSeries(segmentIndex) end
    end
    for segmentIndex = 1, #segments do appendSeries(segmentIndex) end

    local segmentSeries = {}
    for _, seriesEntry in ipairs(series) do
        for _, segmentIndex in ipairs(seriesEntry.segmentIndices) do
            segmentSeries[segmentIndex] = seriesEntry
        end
    end

    for linkKey in pairs(appliedOpenedSeriesBreaks) do
        local endIndexText, startIndexText = linkKey:match("^(%d+):(%d+)$")
        local endIndex = tonumber(endIndexText)
        local startIndex = tonumber(startIndexText)
        local seriesEntry = endIndex ~= nil and segmentSeries[endIndex] or nil
        if seriesEntry ~= nil and segmentSeries[startIndex] == seriesEntry then
            seriesEntry.openedBreakKey = linkKey
        end
    end

    for _, seriesEntry in ipairs(series) do
        for position, segmentIndex in ipairs(seriesEntry.segmentIndices) do
            local segment = segments[segmentIndex]
            local data = fenceData[segment.id]
            local segmentIsGate = isGate(segmentIndex)
            local previousIndex = predecessor[segmentIndex]
            if previousIndex ~= nil and segmentSeries[previousIndex] == seriesEntry then
                local previousIsGate = isGate(previousIndex)
                local editable = data ~= nil and fenceData[segments[previousIndex].id] ~= nil
                    and (allowGatePoints or not segmentIsGate and not previousIsGate)
                if editable and allowGatePoints and segmentIsGate and previousIsGate then
                    -- Two adjacent rigid gates share one logical XML joint but
                    -- cannot share one Scenegraph child: each gate needs its own
                    -- endpoint node and reciprocal partner. Keep both handles at
                    -- the same position while the directed segments stay in one
                    -- fence series.
                    addPoint(seriesEntry, "joint", segment.start,
                        previousIndex, nil, true, true)
                    addPoint(seriesEntry, "joint", segment.start,
                        nil, segmentIndex, true, true)
                else
                    addPoint(seriesEntry, editable and "joint" or "locked", segment.start,
                        previousIndex, segmentIndex, editable, segmentIsGate or previousIsGate)
                end
            elseif position == 1 then
                local valid = coordinatesFor(segment).sx ~= nil
                local editable = valid and data ~= nil
                    and (segmentIsGate and allowGatePoints or not segmentIsGate and allowOpenEnds)
                addPoint(seriesEntry, editable and "start" or "locked", segment.start,
                    nil, segmentIndex, editable, segmentIsGate)
            end
            if successor[segmentIndex] == nil or segmentSeries[successor[segmentIndex]] ~= seriesEntry then
                local valid = coordinatesFor(segment).ex ~= nil
                local editable = valid and data ~= nil
                    and (segmentIsGate and allowGatePoints or not segmentIsGate and allowOpenEnds)
                addPoint(seriesEntry, editable and "end" or "locked", segment["end"],
                    segmentIndex, nil, editable, segmentIsGate)
            end
        end
    end

    if allowGatePoints then
        local gatePairs = {}
        local gateMemberships = {}
        local starts, ends = {}, {}
        for _, point in ipairs(points) do
            if point.afterSegmentIndex ~= nil then starts[point.afterSegmentIndex] = point end
            if point.beforeSegmentIndex ~= nil then ends[point.beforeSegmentIndex] = point end
        end
        for segmentIndex, segment in ipairs(segments) do
            local data = fenceData[segment.id]
            if data ~= nil and data.class == "FenceGate" then
                local startPoint, endPoint = starts[segmentIndex], ends[segmentIndex]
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
                local gateSeries = segmentSeries[gateSegmentIndex]
                local gateBelongsToSeries = gateSeries ~= nil
                    and #(gateSeries.segmentIndices or {}) > 1
                    and not isolatedGateSegments[gateSegmentIndex]
                local gateHasOpenSeriesBoundary = gateBelongsToSeries and gateSeries.closed ~= true
                local gateHasRecoveryBoundary = gateSeries ~= nil
                    and #(gateSeries.segmentIndices or {}) == 1
                    and gateSeries.segmentIndices[1] == gateSegmentIndex
                    and not isolatedGateSegments[gateSegmentIndex]
                local firstGateSeriesSegment = gateHasOpenSeriesBoundary and gateSeries.segmentIndices[1] or nil
                local lastGateSeriesSegment = gateHasOpenSeriesBoundary
                    and gateSeries.segmentIndices[#gateSeries.segmentIndices]
                    or nil
                startPoint.gateSeriesBoundary = gateHasOpenSeriesBoundary
                    and firstGateSeriesSegment == gateSegmentIndex
                    and startPoint.beforeSegmentIndex == nil
                    and startPoint.afterSegmentIndex == gateSegmentIndex
                endPoint.gateSeriesBoundary = gateHasOpenSeriesBoundary
                    and lastGateSeriesSegment == gateSegmentIndex
                    and endPoint.beforeSegmentIndex == gateSegmentIndex
                    and endPoint.afterSegmentIndex == nil
                startPoint.gateRecoveryBoundary = gateHasRecoveryBoundary
                    and startPoint.beforeSegmentIndex == nil
                    and startPoint.afterSegmentIndex == gateSegmentIndex
                endPoint.gateRecoveryBoundary = gateHasRecoveryBoundary
                    and endPoint.beforeSegmentIndex == gateSegmentIndex
                    and endPoint.afterSegmentIndex == nil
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
    points.series = series
    points.segmentSeries = segmentSeries
    points.isolatedGateSegments = isolatedGateSegments
    return points
end

MPTFencePreview.buildControlPoints = buildControlPoints

function MPTFencePreview.getOpenedSeriesBreak(points, point)
    if point == nil or not point.editable or point.kind ~= "joint"
        or point.beforeSegmentIndex == nil or point.afterSegmentIndex == nil then
        return nil, "Select one editable joint of a closed normal fence section"
    end
    if point.gateSegmentIndex ~= nil or point.isGatePoint then
        return nil, "A fence section cannot be opened at a joint belonging to a gate; select a non-gate joint or move the complete gate unit"
    end
    local seriesEntry = points ~= nil and points.series ~= nil and points.series[point.seriesIndex] or nil
    if seriesEntry == nil or not seriesEntry.closed then
        return nil, "The selected joint does not belong to a closed fence section; select a joint in a closed normal section or use a boundary point to close an open section"
    end
    local linkKey = getSeriesLinkKey(point.beforeSegmentIndex, point.afterSegmentIndex)
    if linkKey == nil then
        return nil, "The selected joint has no complete directed segment connection; correct the segment topology in XML and reload XML data"
    end
    return linkKey, nil
end

local function getSeriesBoundaryDirection(point, allowGateRecovery)
    if point == nil or point.seriesIndex == nil
        or point.gateSegmentIndex ~= nil
            and not point.gateSeriesBoundary
            and not (allowGateRecovery and point.gateRecoveryBoundary) then
        return nil
    end
    if point.beforeSegmentIndex ~= nil and point.afterSegmentIndex == nil then
        return "end"
    end
    if point.beforeSegmentIndex == nil and point.afterSegmentIndex ~= nil then
        return "start"
    end
    return nil
end

local function canJoinSeriesBoundaries(points, point, candidate)
    if point.seriesIndex ~= candidate.seriesIndex then return true end
    local seriesEntry = points ~= nil and points.series ~= nil and points.series[point.seriesIndex] or nil
    return seriesEntry ~= nil and #(seriesEntry.segmentIndices or {}) > 1
end

local function getFencePlaceableDesignIdentity(toolkit, entry)
    if entry == nil or not entry.isFence or entry.isPreplaced
        or string.isNilOrWhitespace(entry.uniqueId) then
        return nil
    end

    local resolvedXmlFilename = entry.resolvedXmlFilename
    if string.isNilOrWhitespace(resolvedXmlFilename) and toolkit ~= nil then
        local settings = toolkit.settings or {}
        local modDescFilename = settings.modDescFilename
        local context = {
            gamePath = toolkit.gamePath or EditorUtils.getGameBasePath(),
            modExtractFolder = settings.modExtractFolder,
            modDescFilename = modDescFilename,
            mapRoot = not string.isNilOrWhitespace(modDescFilename) and Utils.getDirectory(modDescFilename) or nil,
            modName = entry.modName,
            sourceType = entry.sourceType,
            storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping
        }
        resolvedXmlFilename = MPTPathResolver.resolvePlaceableXml(entry, context)
        if not string.isNilOrWhitespace(resolvedXmlFilename) then
            entry.resolvedXmlFilename = resolvedXmlFilename
        end
    end
    if string.isNilOrWhitespace(resolvedXmlFilename) then return nil end
    return string.lower(M79Utils.normalizeSlashes(resolvedXmlFilename))
end

local function getFenceGateCount(entry)
    local gateSegments = {}
    for _, point in ipairs(entry ~= nil and entry.fenceControlPoints or {}) do
        if point.gateSegmentIndex ~= nil then gateSegments[point.gateSegmentIndex] = true end
    end
    local count = 0
    for _ in pairs(gateSegments) do count = count + 1 end
    return count
end

local function shouldRetainStartPlaceable(endEntry, startEntry)
    local endSegmentCount = #(endEntry ~= nil and endEntry.fenceSegments or {})
    local startSegmentCount = #(startEntry ~= nil and startEntry.fenceSegments or {})
    if startSegmentCount ~= endSegmentCount then return startSegmentCount > endSegmentCount end
    local endGateCount = getFenceGateCount(endEntry)
    local startGateCount = getFenceGateCount(startEntry)
    return startGateCount > endGateCount
end

local function translateGatePartner(gatePoint, partner, targetPosition, translatedGateNodes)
    local targetX, targetY, targetZ = M79Utils.parseVec3(targetPosition)
    local currentX, currentY, currentZ = M79Utils.parseVec3(gatePoint.position)
    local partnerX, partnerY, partnerZ = M79Utils.parseVec3(partner.position)
    if targetX == nil or currentX == nil or partnerX == nil then return nil end

    local dx, dy, dz = targetX - currentX, targetY - currentY, targetZ - currentZ
    local partnerPosition = string.format(
        "%.9f %.9f %.9f",
        partnerX + dx,
        partnerY + dy,
        partnerZ + dz
    )
    local gateNode = gatePoint.gateNode
    if (gateNode == nil or gateNode == 0 or not entityExists(gateNode))
        and gatePoint.node ~= nil and gatePoint.node ~= 0 and entityExists(gatePoint.node) then
        gateNode = getParent(gatePoint.node)
    end
    if gateNode ~= nil and gateNode ~= 0 and entityExists(gateNode)
        and (translatedGateNodes == nil or not translatedGateNodes[gateNode]) then
        if translatedGateNodes then translatedGateNodes[gateNode] = true end
        local gateX, gateY, gateZ = getWorldTranslation(gateNode)
        setWorldTranslation(gateNode, gateX + dx, gateY + dy, gateZ + dz)
    end
    return partnerPosition
end

local function stageJoinPosition(point, position, points, appliedPositions, pendingSet, pendingPoints, translatedGateNodes)
    appliedPositions[point] = position
    if point.gateSegmentIndex == nil or not (point.gateSeriesBoundary or point.gateRecoveryBoundary) then return end
    local partner = points ~= nil and points[point.gatePartnerPointIndex] or nil
    if partner == nil then return end
    local partnerPosition = translateGatePartner(point, partner, position, translatedGateNodes)
    if partnerPosition == nil then return end
    appliedPositions[partner] = partnerPosition
    if not pendingSet[partner] then
        pendingSet[partner] = true
        partner.seriesJoinPending = true
        table.insert(pendingPoints, partner)
    end
end

local function applyPointPosition(point, position, segments)
    point.position = position
    local beforeSegment = point.beforeSegmentIndex ~= nil and segments[point.beforeSegmentIndex] or nil
    local afterSegment = point.afterSegmentIndex ~= nil and segments[point.afterSegmentIndex] or nil
    if beforeSegment ~= nil then beforeSegment["end"] = position end
    if afterSegment ~= nil then afterSegment.start = position end
    if point.node ~= nil and entityExists(point.node) then
        setUserAttribute(point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, position)
        local x, y, z = M79Utils.parseVec3(position)
        if x ~= nil then
            setWorldTranslation(point.node, x, y, z)
            local localX, localY, localZ = getTranslation(point.node)
            setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
            setPointScenePosition(point.node, x, y, z)
        end
    end
end

local function applyFencePlaceableJoinPosition(record, position, pendingGroupsByEntry, translatedGateNodes)
    local point = record ~= nil and record.point or nil
    local entry = record ~= nil and record.entry or nil
    local segments = entry ~= nil and entry.fenceSegments or nil
    if point == nil or entry == nil or segments == nil or string.isNilOrWhitespace(position) then
        return false
    end

    local pendingGroup = pendingGroupsByEntry[entry]
    if pendingGroup == nil then return false end
    local pendingSet = pendingGroup.pendingSet
    if pendingSet == nil then
        pendingSet = {}
        pendingGroup.pendingSet = pendingSet
        for _, pendingPoint in ipairs(pendingGroup.points or {}) do pendingSet[pendingPoint] = true end
    end
    if not pendingSet[point] then
        pendingSet[point] = true
        table.insert(pendingGroup.points, point)
    end

    local appliedPositions = {}
    stageJoinPosition(point, position, entry.fenceControlPoints, appliedPositions, pendingSet, pendingGroup.points, translatedGateNodes)
    for appliedPoint, appliedPosition in pairs(appliedPositions) do
        appliedPoint.seriesJoinPending = true
        appliedPoint.fencePlaceableJoinPending = true
        applyPointPosition(appliedPoint, appliedPosition, segments)
        if appliedPoint.node ~= nil and entityExists(appliedPoint.node) then
            setUserAttribute(appliedPoint.node, "mptFenceSeriesJoinPending", UserAttributeType.BOOLEAN, true)
            setUserAttribute(appliedPoint.node, "mptFencePlaceableJoinPending", UserAttributeType.BOOLEAN, true)
        end
    end
    return true
end

local OVERLAP_DISTANCE_SQUARED = 0.0001

local function findOverlapSpan(first, second, minimumLength)
    if first == nil or second == nil then return nil end
    local dx, dy, dz = first.ex - first.sx, first.ey - first.sy, first.ez - first.sz
    local lengthSquared = dx * dx + dy * dy + dz * dz
    if lengthSquared < 0.0001 then return nil end
    local function project(x, y, z)
        local t = ((x - first.sx) * dx + (y - first.sy) * dy + (z - first.sz) * dz) / lengthSquared
        local nearestX = first.sx + t * dx
        local nearestY = first.sy + t * dy
        local nearestZ = first.sz + t * dz
        local distanceSquared = (x - nearestX)^2 + (y - nearestY)^2 + (z - nearestZ)^2
        return t, distanceSquared
    end
    local startT, startDistance = project(second.sx, second.sy, second.sz)
    local endT, endDistance = project(second.ex, second.ey, second.ez)
    if startDistance >= OVERLAP_DISTANCE_SQUARED or endDistance >= OVERLAP_DISTANCE_SQUARED then return nil end
    local overlapStart = math.max(0, math.min(startT, endT))
    local overlapEnd = math.min(1, math.max(startT, endT))
    local minimumFraction = minimumLength ~= nil and minimumLength / math.sqrt(lengthSquared) or 0.001
    if overlapEnd - overlapStart < minimumFraction then return nil end
    return {
        sx = first.sx + overlapStart * dx,
        sy = first.sy + overlapStart * dy,
        sz = first.sz + overlapStart * dz,
        ex = first.sx + overlapEnd * dx,
        ey = first.sy + overlapEnd * dy,
        ez = first.sz + overlapEnd * dz
    }
end

local function gateOverlapsPlaceable(gateRecord, otherEntry)
    local gateIndex = gateRecord.point.gateSegmentIndex
    local gate = gateIndex ~= nil and gateRecord.entry.fenceSegments[gateIndex] or nil
    if gate == nil then return false end

    local gateEndpoints = getSegmentEndpoints(gate)
    for _, segment in ipairs(otherEntry.fenceSegments or {}) do
        if findOverlapSpan(getSegmentEndpoints(segment), gateEndpoints, 0.001) ~= nil then
            return true
        end
    end
    return false
end

-- Index each eligible boundary once. Only queried endpoints and their
-- reciprocal matches need a search. Two hits already establish ambiguity.
local function createBoundaryIndex(tolerance)
    local records = {}
    local toleranceSquared = tolerance * tolerance + 0.000000001
    local cellSize = math.sqrt(toleranceSquared)
    local function add(grids, points, entry, point, direction, position)
        if string.isNilOrWhitespace(position) then return end
        local x, _, z = M79Utils.parseVec3(position)
        if x == nil or z == nil then return end
        local record = {point = point, entry = entry, points = points, grids = grids,
            direction = direction, position = position, x = x, z = z}
        records[point] = record
        indexHorizontalPoint(grids[direction], x, z, cellSize, record)
    end
    local function candidatesFor(point)
        local record = records[point]
        if record == nil then return {} end
        if record.candidates ~= nil then return record.candidates, record end
        local candidates = {}
        local opposite = record.direction == "end" and "start" or "end"
        visitNearbyPoints(record.grids[opposite], record.x, record.z, cellSize, function(candidate)
            local dx, dz = candidate.x - record.x, candidate.z - record.z
            if dx * dx + dz * dz <= toleranceSquared and (candidate.entry ~= record.entry
                or canJoinSeriesBoundaries(record.points, point, candidate.point)) then
                table.insert(candidates, candidate)
                if #candidates == 2 then return false end
            end
        end)
        record.candidates = candidates
        return candidates, record
    end
    return add, candidatesFor
end

function MPTFencePreview.joinWarning(ambiguousPoints)
    local count = 0
    for _ in pairs(ambiguousPoints) do count = count + 1 end
    if count == 0 then return nil end
    return string.format("Skipped automatic joining at %d ambiguous moved fence boundary point(s) within %.3f m horizontally",
        count, SERIES_JOIN_TOLERANCE)
end

function MPTFencePreview.preparePendingFencePlaceableJoins(toolkit, groups, ambiguousPoints)
    if toolkit == nil then return {}, 0 end

    local pendingGroupsByEntry = {}
    local movedByPoint = {}
    for _, group in ipairs(groups or {}) do
        if group.entry ~= nil and not group.auxiliary then
            group.points = group.points or {}
            group.pendingSet = group.pendingSet or {}
            for _, point in ipairs(group.points) do
                group.pendingSet[point] = true
                if point.seriesJoinPending or point.fencePlaceableJoinPending then
                    movedByPoint[point] = true
                end
            end
            pendingGroupsByEntry[group.entry] = group
        end
    end
    if next(movedByPoint) == nil then return {}, 0 end

    local gridsByDesign = {}
    local add, candidatesFor = createBoundaryIndex(SERIES_JOIN_TOLERANCE)
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        local designIdentity = #(entry.fenceControlPoints or {}) > 0 and getFencePlaceableDesignIdentity(toolkit, entry) or nil
        if designIdentity ~= nil and toolkit.placeablesByUniqueId ~= nil
            and toolkit.placeablesByUniqueId[entry.uniqueId] == entry
            and (entry.status == nil or entry.status.duplicateUniqueId ~= true) then
            local pendingGroup = pendingGroupsByEntry[entry]
            local pendingSet = pendingGroup ~= nil and pendingGroup.pendingSet or nil
            for _, point in ipairs(entry.fenceControlPoints or {}) do
                local direction = getSeriesBoundaryDirection(point, true)
                if direction ~= nil and point.editable and not string.isNilOrWhitespace(point.position) then
                    local allowed = pendingSet ~= nil and pendingSet[point]
                        or positionsMatch(point.position, point.xmlPosition)
                        and (point.node == nil or not entityExists(point.node)
                            or positionsMatch(getObservedPointPosition(point), point.position))
                    if allowed then
                        local grids = gridsByDesign[designIdentity]
                        if grids == nil then
                            grids = {start = {}, ["end"] = {}}
                            gridsByDesign[designIdentity] = grids
                        end
                        add(grids, entry.fenceControlPoints, entry, point, direction, point.position)
                    end
                end
            end
        end
    end

    local mergePlans = {}
    local contacts, contactCounts = {}, {}
    local processedEnds = {}
    local ambiguousCount = 0
    local translatedGateNodes = {}
    for point in pairs(movedByPoint) do
        local candidates, record = candidatesFor(point)
        if #candidates == 1 then
            local candidate = candidates[1]
            if #candidatesFor(candidate.point) == 1 then
                local endRecord = record.direction == "end" and record or candidate
                local startRecord = record.direction == "start" and record or candidate
                -- Use the current geometry before snapping can erase the overlap.
                if endRecord.entry ~= startRecord.entry and not processedEnds[endRecord.point]
                    and not gateOverlapsPlaceable(endRecord, startRecord.entry)
                    and not gateOverlapsPlaceable(startRecord, endRecord.entry) then
                    processedEnds[endRecord.point] = true
                    table.insert(contacts, {finish = endRecord, start = startRecord, moved = point})
                    contactCounts[endRecord.entry] = (contactCounts[endRecord.entry] or 0) + 1
                    contactCounts[startRecord.entry] = (contactCounts[startRecord.entry] or 0) + 1
                end
            else
                ambiguousCount = ambiguousCount + 1
                if ambiguousPoints then ambiguousPoints[point] = true end
            end
        elseif #candidates > 1 then
            ambiguousCount = ambiguousCount + 1
            if ambiguousPoints then ambiguousPoints[point] = true end
        end
    end

    -- Decide all contacts before snapping. A shared placeable cannot participate
    -- in two edits, even if each endpoint has a unique reciprocal neighbour.
    for _, contact in ipairs(contacts) do
        local endRecord, startRecord = contact.finish, contact.start
        if contactCounts[endRecord.entry] > 1 or contactCounts[startRecord.entry] > 1 then
            ambiguousCount = ambiguousCount + 1
            if ambiguousPoints then ambiguousPoints[contact.moved] = true end
        else
            local snappedRecord = movedByPoint[endRecord.point] and endRecord
                or movedByPoint[startRecord.point] and startRecord
                or nil
            local targetPosition = snappedRecord == endRecord and startRecord.position or endRecord.position
            if snappedRecord ~= nil and applyFencePlaceableJoinPosition(
                snappedRecord,
                targetPosition,
                pendingGroupsByEntry,
                translatedGateNodes
            ) then
                local retainStart = shouldRetainStartPlaceable(endRecord.entry, startRecord.entry)
                local retainedRecord = retainStart and startRecord or endRecord
                local removedRecord = retainStart and endRecord or startRecord
                table.insert(mergePlans, {
                    targetEntry = retainedRecord.entry,
                    sourceEntry = removedRecord.entry,
                    targetPoint = retainedRecord.point,
                    sourcePoint = removedRecord.point,
                    endPoint = endRecord.point,
                    startPoint = startRecord.point,
                    sourcePlacement = retainStart and "prepend" or "append",
                    targetSegmentCount = #(retainedRecord.entry.fenceSegments or {}),
                    sourceSegmentCount = #(removedRecord.entry.fenceSegments or {})
                })
            end
        end
    end
    return mergePlans, ambiguousCount
end

local function buildSeriesJoinLookup(points, currentPositions, tolerance, allowedPoints)
    local add, candidatesFor = createBoundaryIndex(tolerance)
    local grids = {start = {}, ["end"] = {}}
    for _, point in ipairs(points or {}) do
        if point.editable and (allowedPoints == nil or allowedPoints[point]) then
            local direction = getSeriesBoundaryDirection(point, true)
            if direction ~= nil then
                add(grids, points, nil, point, direction, currentPositions[point])
            end
        end
    end
    return candidatesFor
end

function MPTFencePreview.findSeriesJoinCandidate(points, point, tolerance)
    tolerance = tonumber(tolerance) or SERIES_JOIN_TOLERANCE
    if tolerance <= 0 or getSeriesBoundaryDirection(point, true) == nil then
        return nil, "Select one editable start or end point"
    end
    local currentPositions = {}
    for _, candidate in ipairs(points or {}) do currentPositions[candidate] = candidate.position end
    local candidatesFor = buildSeriesJoinLookup(points, currentPositions, tolerance, nil)
    local candidates = candidatesFor(point)
    if #candidates == 0 then
        return nil, string.format("No compatible end-to-start point lies within %.3f m horizontally; move the selected boundary closer to one compatible opposite boundary", tolerance)
    end
    if #candidates > 1 then
        return nil, string.format("More than one compatible point lies within %.3f m horizontally; move competing boundaries apart until exactly one match remains", tolerance)
    end
    local candidate = candidates[1].point
    if #candidatesFor(candidate) ~= 1 then
        return nil, string.format("The nearby point is not a reciprocal unique match within %.3f m horizontally; move competing boundaries apart until both sides select only each other", tolerance)
    end
    return candidate, nil
end

local function resolveMovedSeriesJoins(points, movedPoints, tolerance, allowedPoints, ambiguousPoints, joinedLinks)
    tolerance = tonumber(tolerance) or SERIES_JOIN_TOLERANCE
    if tolerance <= 0 then return {}, 0, 0 end

    local movedByPoint = {}
    local currentPositions = {}
    for _, point in ipairs(points or {}) do
        currentPositions[point] = point.position
    end
    for _, moved in ipairs(movedPoints or {}) do
        if moved.point ~= nil and not string.isNilOrWhitespace(moved.observedPosition) then
            movedByPoint[moved.point] = true
            currentPositions[moved.point] = moved.observedPosition
        end
    end

    -- A standalone one-segment gate may act as a recovery boundary. The
    -- moved/unique/directed candidate rules still gate every automatic join.
    local candidatesFor = buildSeriesJoinLookup(points, currentPositions, tolerance, allowedPoints)

    local snappedPositions = {}
    local processedEnds = {}
    local joinedCount = 0
    local ambiguousCount = 0
    for _, moved in ipairs(movedPoints or {}) do
        local point = moved.point
        local direction = getSeriesBoundaryDirection(point, true)
        if direction ~= nil then
            local candidates = candidatesFor(point)
            if #candidates == 1 then
                local candidate = candidates[1].point
                if #candidatesFor(candidate) == 1 then
                    local endPoint = direction == "end" and point or candidate
                    local startPoint = direction == "start" and point or candidate
                    if not processedEnds[endPoint] then
                        processedEnds[endPoint] = true
                        -- The directed start position is authoritative when both
                        -- compatible boundaries moved in the same save.
                        if movedByPoint[endPoint] then
                            snappedPositions[endPoint] = currentPositions[startPoint]
                        elseif movedByPoint[startPoint] then
                            snappedPositions[startPoint] = currentPositions[endPoint]
                        end
                        if joinedLinks ~= nil then
                            local key = getSeriesLinkKey(endPoint.beforeSegmentIndex, startPoint.afterSegmentIndex)
                            if key ~= nil then joinedLinks[key] = true end
                        end
                        joinedCount = joinedCount + 1
                    end
                else
                    ambiguousCount = ambiguousCount + 1
                    if ambiguousPoints then ambiguousPoints[point] = true end
                end
            elseif #candidates > 1 then
                ambiguousCount = ambiguousCount + 1
                if ambiguousPoints then ambiguousPoints[point] = true end
            end
        end
    end
    return snappedPositions, joinedCount, ambiguousCount
end

MPTFencePreview.resolveMovedSeriesJoins = resolveMovedSeriesJoins

function MPTFencePreview.preparePendingSeriesJoins(entry, auxiliary, pendingPoints, ambiguousPoints, joinedLinks)
    if entry == nil or auxiliary then return 0, 0 end
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
    local pendingSet = {}
    local movedPoints = {}
    for _, point in ipairs(pendingPoints or {}) do
        pendingSet[point] = true
        if point.seriesJoinPending then
            table.insert(movedPoints, {point = point, observedPosition = point.position})
        end
    end
    if #movedPoints == 0 then return 0, 0 end

    local allowedPoints = {}
    for _, point in ipairs(points or {}) do
        if pendingSet[point] or positionsMatch(point.position, point.xmlPosition) then
            allowedPoints[point] = true
        end
    end
    local snappedPositions, joinedCount, ambiguousCount = resolveMovedSeriesJoins(
        points,
        movedPoints,
        SERIES_JOIN_TOLERANCE,
        allowedPoints,
        ambiguousPoints,
        joinedLinks
    )
    local appliedPositions = {}
    local translatedGateNodes = {}
    for point, position in pairs(snappedPositions) do
        stageJoinPosition(point, position, points, appliedPositions, pendingSet, pendingPoints, translatedGateNodes)
    end
    for point, position in pairs(appliedPositions) do
        applyPointPosition(point, position, segments)
    end
    return joinedCount, ambiguousCount
end

local function getAdjacentGateFillSegmentId(segments, gateSegments, seriesIndices, startPosition, fenceData)
    local function normalId(index)
        local segment = segments[index]
        if segment == nil or gateSegments[index] or isBlank(segment.id) then return nil end
        local data = fenceData ~= nil and fenceData[segment.id] or nil
        if fenceData == nil or data ~= nil and data.class ~= "FenceGate" then return segment.id end
    end

    -- One forward lap already visits every segment in this series.
    for offset = 1, #seriesIndices do
        local position = ((startPosition - 1 + offset) % #seriesIndices) + 1
        local id = normalId(seriesIndices[position])
        if id ~= nil then return id end
    end
    for index in ipairs(segments) do
        local id = normalId(index)
        if id ~= nil then return id end
    end
    return nil
end

local function findPointByExactSegmentSides(points, ends, beforeSegmentIndex, afterSegmentIndex)
    local candidate = ends[beforeSegmentIndex]
    if candidate == nil then return nil end
    if candidate.afterSegmentIndex == afterSegmentIndex then return candidate end
    -- A shared gate joint can have two separate handles.
    for _, point in ipairs(points or {}) do
        if point.beforeSegmentIndex == beforeSegmentIndex
            and point.afterSegmentIndex == afterSegmentIndex then return point end
    end
    return nil
end

local function positionsWithinHorizontalTolerance(first, second, tolerance)
    local firstX, _, firstZ = M79Utils.parseVec3(first)
    local secondX, _, secondZ = M79Utils.parseVec3(second)
    if firstX == nil or secondX == nil then return false end
    local dx, dz = secondX - firstX, secondZ - firstZ
    local limit = tonumber(tolerance) or SERIES_JOIN_TOLERANCE
    return dx * dx + dz * dz <= limit * limit + 0.000000001
end

local function snapGateEndpointForAdjacentRemoval(points, segments, pendingPoints, gatePoint, targetPosition)
    if gatePoint == nil or gatePoint.gateSegmentIndex == nil or isBlank(targetPosition) then return false end
    local partner = points ~= nil and points[gatePoint.gatePartnerPointIndex] or nil
    if partner == nil or partner.gateSegmentIndex ~= gatePoint.gateSegmentIndex then return false end

    local partnerPosition = translateGatePartner(gatePoint, partner, targetPosition)
    if partnerPosition == nil then return false end
    local pendingSet = {}
    for _, point in ipairs(pendingPoints or {}) do pendingSet[point] = true end
    for point, position in pairs({[gatePoint] = targetPosition, [partner] = partnerPosition}) do
        point.adjacentGateRemovalPending = true
        if not pendingSet[point] then
            pendingSet[point] = true
            table.insert(pendingPoints, point)
        end
        applyPointPosition(point, position, segments)
    end

    return true
end

function MPTFencePreview.preparePendingAdjacentGateFills(entry, auxiliary, pendingPoints, resolvedXmlFilename, fenceData)
    if entry == nil or auxiliary then return {}, nil, {} end
    local segments = entry.fenceSegments or {}
    local points = entry.fenceControlPoints or {}

    local previousPlans = entry.fencePendingAdjacentGateFills or {}
    local previousSegmentIdsByPair = {}
    for _, plan in ipairs(previousPlans) do
        if not isBlank(plan.pairKey) and not isBlank(plan.segmentId) then
            previousSegmentIdsByPair[plan.pairKey] = plan.segmentId
        end
    end
    table.sort(previousPlans, function(a, b) return (a.segmentIndex or 0) > (b.segmentIndex or 0) end)
    for _, plan in ipairs(previousPlans) do
        local segment = plan.segmentIndex ~= nil and segments[plan.segmentIndex] or nil
        if segment ~= nil and segment.mptPendingAdjacentGateFill == true then
            table.remove(segments, plan.segmentIndex)
        end
    end
    entry.fencePendingAdjacentGateFills = nil
    entry.fencePendingAdjacentGateRemovals = nil

    local movedGateSegments = {}
    for _, point in ipairs(pendingPoints or {}) do
        if point.gateSegmentIndex ~= nil then movedGateSegments[point.gateSegmentIndex] = true end
    end
    if next(movedGateSegments) == nil then return {}, nil, {} end

    local gateSegments = {}
    local starts, ends = {}, {}
    for _, point in ipairs(points) do
        if point.gateSegmentIndex ~= nil then gateSegments[point.gateSegmentIndex] = true end
        local before, after = point.beforeSegmentIndex, point.afterSegmentIndex
        if before ~= nil and ends[before] == nil then ends[before] = point end
        if after ~= nil and starts[after] == nil then starts[after] = point end
    end
    local function originalStart(index, fallback)
        local point = starts[index]
        return point and (point.afterXmlPosition or point.xmlPosition) or fallback
    end
    local function originalEnd(index, fallback)
        local point = ends[index]
        return point and (point.beforeXmlPosition or point.xmlPosition) or fallback
    end

    local plans = {}
    local removals = {}
    local processedPairs = {}

    -- Detect direct gate-to-gate links from the directed series order. This is
    -- independent of the two special Scenegraph handles used at that joint.
    for _, seriesEntry in ipairs(points.series or {}) do
        local seriesIndices = seriesEntry.segmentIndices or {}
        for position, endGateIndex in ipairs(seriesIndices) do
            local startGateIndex = seriesIndices[position + 1]
            if gateSegments[endGateIndex] and gateSegments[startGateIndex]
                and (movedGateSegments[endGateIndex] or movedGateSegments[startGateIndex]) then
                local pairKey = string.format("%d:%d", endGateIndex, startGateIndex)
                local endSegment = segments[endGateIndex]
                local startSegment = segments[startGateIndex]
                local endOriginal = originalEnd(endGateIndex, endSegment and endSegment["end"])
                local startOriginal = originalStart(startGateIndex, startSegment and startSegment.start)
                if not processedPairs[pairKey] and endSegment ~= nil and startSegment ~= nil
                    and topologyPositionsMatch(endOriginal, startOriginal)
                    and not topologyPositionsMatch(endSegment["end"], startSegment.start) then
                    processedPairs[pairKey] = true
                    local segmentId = previousSegmentIdsByPair[pairKey]
                        or getAdjacentGateFillSegmentId(segments, gateSegments, seriesIndices, position + 1, fenceData)
                    if isBlank(segmentId) and not isBlank(resolvedXmlFilename) then
                        segmentId = MPTFencePreview.getDefaultSegmentId(resolvedXmlFilename)
                    end
                    if isBlank(segmentId) then
                        return nil, "Adjacent gates were separated, but the fence definition has no normal segment for filling the gap", nil
                    end
                    local segmentIndex = #segments + 1
                    local fillSegment = {
                        id = segmentId,
                        start = endSegment["end"],
                        ["end"] = startSegment.start,
                        mptPendingAdjacentGateFill = true
                    }
                    table.insert(segments, fillSegment)
                    table.insert(plans, {
                        entry = entry,
                        pairKey = pairKey,
                        segmentIndex = segmentIndex,
                        segmentId = segmentId,
                        start = fillSegment.start,
                        ["end"] = fillSegment["end"],
                        beforeGateSegmentIndex = endGateIndex,
                        afterGateSegmentIndex = startGateIndex,
                        beforeGateId = endSegment.id,
                        afterGateId = startSegment.id,
                        beforeXmlPosition = endOriginal,
                        afterXmlPosition = startOriginal
                    })
                end
            end
        end
    end

    -- Symmetric roundtrip: collapse exactly one normal segment between two
    -- gates and remove that segment, regardless of its XML array position.
    for _, seriesEntry in ipairs(points.series or {}) do
        local seriesIndices = seriesEntry.segmentIndices or {}
        for position = 2, #seriesIndices - 1 do
            local beforeGateIndex = seriesIndices[position - 1]
            local segmentIndex = seriesIndices[position]
            local afterGateIndex = seriesIndices[position + 1]
            local segment = segments[segmentIndex]
            if segment ~= nil and not gateSegments[segmentIndex]
                and gateSegments[beforeGateIndex] and gateSegments[afterGateIndex]
                and (movedGateSegments[beforeGateIndex] or movedGateSegments[afterGateIndex])
                and positionsWithinHorizontalTolerance(
                    segment.start,
                    segment["end"],
                    SERIES_JOIN_TOLERANCE
                ) then
                local beforeGate = segments[beforeGateIndex]
                local afterGate = segments[afterGateIndex]
                local snapPoint, snapTarget
                if movedGateSegments[afterGateIndex] then
                    snapPoint = findPointByExactSegmentSides(points, ends, segmentIndex, afterGateIndex)
                    snapTarget = segment.start
                else
                    snapPoint = findPointByExactSegmentSides(points, ends, beforeGateIndex, segmentIndex)
                    snapTarget = segment["end"]
                end
                if not snapGateEndpointForAdjacentRemoval(points, segments, pendingPoints, snapPoint, snapTarget) then
                    return nil, "Collapsed adjacent-gate segment could not snap the complete moved gate to a direct connection", nil
                end
                table.insert(removals, {
                    entry = entry,
                    segmentIndex = segmentIndex,
                    segmentId = segment.id,
                    startXmlPosition = originalStart(segmentIndex, segment.start),
                    endXmlPosition = originalEnd(segmentIndex, segment["end"]),
                    joinedPosition = snapTarget,
                    beforeGateSegmentIndex = beforeGateIndex,
                    afterGateSegmentIndex = afterGateIndex,
                    beforeGateId = beforeGate ~= nil and beforeGate.id or nil,
                    afterGateId = afterGate ~= nil and afterGate.id or nil
                })
            end
        end
    end
    if #plans > 0 and #removals > 0 then
        return nil, "One gate move cannot insert and remove normal adjacent-gate segments at the same time; save the changes separately", nil
    end
    entry.fencePendingAdjacentGateFills = #plans > 0 and plans or nil
    entry.fencePendingAdjacentGateRemovals = #removals > 0 and removals or nil
    return plans, nil, removals
end

function MPTFencePreview.findControlPointByPosition(points, position)
    for _, point in ipairs(points or {}) do
        if topologyPositionsMatch(point.position, position) then return point end
    end
    return nil
end

function MPTFencePreview.findControlPointBySegmentSides(points, beforeSegmentIndex, afterSegmentIndex)
    local sideMatch = nil
    for _, point in ipairs(points or {}) do
        local beforeMatches = beforeSegmentIndex ~= nil and point.beforeSegmentIndex == beforeSegmentIndex
        local afterMatches = afterSegmentIndex ~= nil and point.afterSegmentIndex == afterSegmentIndex
        if beforeMatches and afterMatches then return point end
        if beforeMatches or afterMatches then
            if sideMatch ~= nil then return nil end
            sideMatch = point
        end
    end
    return sideMatch
end

function MPTFencePreview.resolveGateSelection(points, gateSegmentIndex, fallbackPoint)
    gateSegmentIndex = tonumber(gateSegmentIndex)
        or tonumber(fallbackPoint ~= nil and fallbackPoint.gateSegmentIndex or nil)
    if gateSegmentIndex == nil then return nil, nil end
    for _, point in ipairs(points or {}) do
        if tonumber(point.gateSegmentIndex) == gateSegmentIndex then
            local gateNode = point.gateNode
            if gateNode ~= nil and gateNode ~= 0 and entityExists(gateNode)
                and M79Utils.toBool(getUserAttribute(gateNode, "mptFenceGateControl")) then
                return gateSegmentIndex, gateNode
            end
            local pointNode = point.node
            if pointNode ~= nil and pointNode ~= 0 and entityExists(pointNode) then
                local parent = getParent(pointNode)
                if parent ~= nil and parent ~= 0 and entityExists(parent)
                    and M79Utils.toBool(getUserAttribute(parent, "mptFenceGateControl")) then
                    return gateSegmentIndex, parent
                end
            end
        end
    end
    return nil, nil
end

function MPTFencePreview.findGateInsertionPoint(points, gateSegmentIndex)
    gateSegmentIndex = tonumber(gateSegmentIndex)
    if gateSegmentIndex == nil then return nil, nil end

    -- Continue in the directed fence order where possible. The gate itself is
    -- rigid and must never be split, so only return an adjacent fence segment.
    local endPoint = MPTFencePreview.findControlPointBySegmentSides(points, gateSegmentIndex, nil)
    if endPoint ~= nil and endPoint.gateSegmentIndex == gateSegmentIndex
        and endPoint.afterSegmentIndex ~= nil and endPoint.afterSegmentIndex ~= gateSegmentIndex then
        return endPoint, endPoint.afterSegmentIndex
    end
    local startPoint = MPTFencePreview.findControlPointBySegmentSides(points, nil, gateSegmentIndex)
    if startPoint ~= nil and startPoint.gateSegmentIndex == gateSegmentIndex
        and startPoint.beforeSegmentIndex ~= nil and startPoint.beforeSegmentIndex ~= gateSegmentIndex then
        return startPoint, startPoint.beforeSegmentIndex
    end
    return nil, nil
end

local function buildPreviewControlPoints(segments, fenceData, runtimeKey, options)
    return buildControlPoints(segments, fenceData, runtimeKey, {
        allowOpenEnds = true,
        allowGatePoints = true,
        openedSeriesBreaks = options ~= nil and options.openedSeriesBreaks or nil
    })
end

local function buildStagedGeometryTopology(segments, fenceData, runtimeKey, currentTopology)
    local topology = buildPreviewControlPoints(segments, fenceData, runtimeKey)
    local usedSeriesNodes = {}
    for _, seriesEntry in ipairs(topology.series or {}) do
        local seriesNode = nil
        for _, segmentIndex in ipairs(seriesEntry.segmentIndices or {}) do
            local currentSeries = currentTopology ~= nil
                and currentTopology.segmentSeries ~= nil
                and currentTopology.segmentSeries[segmentIndex]
                or nil
            if currentSeries ~= nil and currentSeries.node ~= nil and entityExists(currentSeries.node)
                and not usedSeriesNodes[currentSeries.node] then
                seriesNode = currentSeries.node
                usedSeriesNodes[seriesNode] = true
                break
            end
        end
        seriesEntry.node = seriesNode
        for _, point in ipairs(seriesEntry.points or {}) do point.seriesNode = seriesNode end
    end
    return topology
end

local function transformFencePosition(x, y, z, move)
    if move == nil then return x, y, z end
    if move.originalX == nil or move.observedX == nil
        or move.originalRotationY == nil or move.observedRotationY == nil then
        return x + move.x, y + move.y, z + move.z
    end
    local dx, dz = x - move.originalX, z - move.originalZ
    local originalCos = move.originalCos or math.cos(move.originalRotationY)
    local originalSin = move.originalSin or math.sin(move.originalRotationY)
    local localX = dx * originalCos - dz * originalSin
    local localY = y - move.originalY
    local localZ = dx * originalSin + dz * originalCos
    local observedCos = move.observedCos or math.cos(move.observedRotationY)
    local observedSin = move.observedSin or math.sin(move.observedRotationY)
    return move.observedX + localX * observedCos + localZ * observedSin,
        move.observedY + localY,
        move.observedZ - localX * observedSin + localZ * observedCos
end

MPTFencePreview.transformDrawPosition = transformFencePosition

-- A shared control point can use the next panel's start, which may differ
-- slightly from the gate end. Move both original gate sides as a rigid pair.
local function getStallGatePositions(points, segments, move)
    local function moved(value)
        local x, y, z = M79Utils.parseVec3(value)
        if x == nil then return nil end
        return formatPreciseVector(transformFencePosition(x, y, z, move))
    end

    local positions = {}
    for _, startPoint in ipairs(points or {}) do
        local index = startPoint.gateSegmentIndex
        if index ~= nil and startPoint.afterSegmentIndex == index then
            local finish = points[startPoint.gatePartnerPointIndex]
            local gate = segments[index]
            if gate ~= nil and finish ~= nil and finish.beforeSegmentIndex == index
                and startPoint.node ~= nil and entityExists(startPoint.node)
                and finish.node ~= nil and entityExists(finish.node) then
                -- Preserve independent edits to the gate or its section.
                if positionsMatch(getObservedPointPosition(startPoint), moved(startPoint.position))
                    and positionsMatch(getObservedPointPosition(finish), moved(finish.position)) then
                    positions[startPoint] = moved(gate.start)
                    positions[finish] = moved(gate["end"])
                end
            end
        end
    end
    return positions
end

function MPTFencePreview.stageFenceFromScene(entry, wrapper, auxiliary, includeLocked, move)
    if entry == nil or wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return nil, "Fence entry or preview root is missing"
    end
    if includeLocked and hasInvalidSegmentChain(entry, auxiliary) then
        return nil, INVALID_FENCE_MOVE
    end

    local sourceSegments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
    local sourcePoints = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local stagedSegments = {}
    for segmentIndex, segment in ipairs(sourceSegments or {}) do
        stagedSegments[segmentIndex] = {
            id = segment.id,
            start = segment.start,
            ["end"] = segment["end"]
        }
    end
    if #stagedSegments == 0 then
        return nil, "Fence has no segments"
    end

    local gatePositions = auxiliary and includeLocked and move ~= nil
        and getStallGatePositions(sourcePoints, sourceSegments, move) or nil
    local stagedPoints = {}
    for _, point in ipairs(sourcePoints or {}) do
        local shouldCapture = point.editable or includeLocked
        if shouldCapture then
            if point.node == nil or point.node == 0 or not entityExists(point.node) then
                return nil, string.format("Fence point %s has no Scenegraph node", tostring(point.index))
            end
            local position = gatePositions and gatePositions[point] or getObservedPointPosition(point)
            local beforeSegment = point.beforeSegmentIndex ~= nil and stagedSegments[point.beforeSegmentIndex] or nil
            local afterSegment = point.afterSegmentIndex ~= nil and stagedSegments[point.afterSegmentIndex] or nil
            if beforeSegment == nil and afterSegment == nil then
                return nil, string.format("Fence point %s has no adjacent segment", tostring(point.index))
            end
            if point.beforeSegmentIndex ~= nil and beforeSegment == nil then
                return nil, string.format("Fence point %s references a missing previous segment", tostring(point.index))
            end
            if point.afterSegmentIndex ~= nil and afterSegment == nil then
                return nil, string.format("Fence point %s references a missing next segment", tostring(point.index))
            end
            if beforeSegment ~= nil then
                beforeSegment["end"] = position
            end
            if afterSegment ~= nil then
                afterSegment.start = position
            end
            table.insert(stagedPoints, {
                point = point,
                position = position
            })
        end
    end
    if #stagedPoints == 0 then
        return nil, "Fence has no control points"
    end
    return {
        segments = stagedSegments,
        points = stagedPoints,
        wholeFenceTransform = includeLocked == true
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
        or pointName:match("^fencePoint_%d+_end$") ~= nil
    setRotation(pointNode, 0, inheritsPoleRotation and rotationY or 0, 0)
    local pole = getChild(pointNode, "pole")
    if pole ~= nil and pole ~= 0 then
        setRotation(pole, 0, inheritsPoleRotation and 0 or rotationY, 0)
    end
    setUserAttribute(pointNode, "mptFenceExpectedRotation", UserAttributeType.STRING, M79Utils.fmtPos(0, inheritsPoleRotation and rotationY or 0, 0))
    return true
end

function MPTFencePreview.resetLockedControlPoints(entry, wrapper, auxiliary)
    if not auxiliary or entry == nil or wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return 0
    end
    local points = entry.husbandryFenceControlPoints or {}
    local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
    local wrapperRotationY = getNodeYaw(wrapper)
    local resetCount = 0
    for _, point in ipairs(points) do
        if not point.editable and point.node ~= nil and entityExists(point.node) then
            local expectedX, expectedY, expectedZ = M79Utils.parseVec3(
                getUserAttribute(point.node, "mptFenceExpectedTranslation")
            )
            if expectedX == nil then
                expectedX, expectedY, expectedZ = toWrapperLocalPosition(
                    point.position,
                    anchorX,
                    anchorY,
                    anchorZ,
                    wrapperRotationY
                )
                if expectedX ~= nil then
                    setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(expectedX, expectedY, expectedZ))
                end
            end
            local x, y, z = getTranslation(point.node)
            local rx, ry, rz = getRotation(point.node)
            local expectedRx, expectedRy, expectedRz = M79Utils.parseVec3(getUserAttribute(point.node, "mptFenceExpectedRotation"))
            expectedRx, expectedRy, expectedRz = expectedRx or 0, expectedRy or 0, expectedRz or 0
            if expectedX ~= nil and (not vectorMatches(x, y, z, expectedX, expectedY, expectedZ)
                or not vectorMatches(rx, ry, rz, expectedRx, expectedRy, expectedRz)) then
                setTranslation(point.node, expectedX, expectedY, expectedZ)
                setRotation(point.node, expectedRx, expectedRy, expectedRz)
                resetCount = resetCount + 1
            end
        end
    end
    if resetCount > 0 then
        refreshViewport(true)
    end
    return resetCount
end

function MPTFencePreview.resetControlPointTilts(entry, auxiliary)
    if entry == nil then
        return 0
    end
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local resetCount = 0
    for _, point in ipairs(points or {}) do
        if point.gateSegmentIndex == nil and point.node ~= nil and point.node ~= 0 and entityExists(point.node) then
            local upX, upY, upZ = localDirectionToWorld(point.node, 0, 1, 0)
            if math.abs(upX) >= 0.001 or math.abs(upY - 1) >= 0.001 or math.abs(upZ) >= 0.001 then
                local expectedRx, expectedRy, expectedRz = M79Utils.parseVec3(
                    getUserAttribute(point.node, "mptFenceExpectedRotation")
                )
                setRotation(point.node, expectedRx or 0, expectedRy or 0, expectedRz or 0)
                resetCount = resetCount + 1
            end
        end
    end
    if resetCount > 0 then
        refreshViewport(true)
    end
    return resetCount
end

function MPTFencePreview.resetGateTilts(entry, auxiliary)
    if entry == nil then
        return 0
    end
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local resetCount = 0
    local visited = {}
    for _, point in ipairs(points or {}) do
        if point.gateSegmentIndex ~= nil and point.node ~= nil and point.node ~= 0 and entityExists(point.node) then
            local gateNode = getParent(point.node)
            if gateNode ~= nil and gateNode ~= 0
                and not visited[gateNode]
                and M79Utils.toBool(getUserAttribute(gateNode, "mptFenceGateControl")) then
                visited[gateNode] = true
                local gateReset = false
                local upX, upY, upZ = localDirectionToWorld(gateNode, 0, 1, 0)
                if math.abs(upX) >= 0.001 or math.abs(upY - 1) >= 0.001 or math.abs(upZ) >= 0.001 then
                    setWorldRotation(gateNode, 0, getNodeYaw(gateNode), 0)
                    gateReset = true
                end
                local expectedSx, expectedSy, expectedSz = M79Utils.parseVec3(
                    getUserAttribute(gateNode, "mptFenceExpectedScale")
                )
                local sx, sy, sz = getScale(gateNode)
                if expectedSx ~= nil and not vectorMatches(sx, sy, sz, expectedSx, expectedSy, expectedSz) then
                    MPTFencePreview.resetGateTransform(gateNode, nil, true)
                    gateReset = true
                end
                if gateReset then resetCount = resetCount + 1 end
            end
        end
    end
    if resetCount > 0 then
        refreshViewport(true)
    end
    return resetCount
end

local function captureGateTransform(gateNode)
    if string.isNilOrWhitespace(getUserAttribute(gateNode, "mptFenceExpectedTranslation")) then
        local x, y, z = getTranslation(gateNode)
        local rx, ry, rz = getRotation(gateNode)
        local sx, sy, sz = getScale(gateNode)
        setUserAttribute(gateNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(x, y, z))
        setUserAttribute(gateNode, "mptFenceExpectedRotation", UserAttributeType.STRING, M79Utils.fmtPos(rx, ry, rz))
        setUserAttribute(gateNode, "mptFenceExpectedScale", UserAttributeType.STRING, M79Utils.fmtPos(sx, sy, sz))
    end
end

function MPTFencePreview.resetGateTransform(gateNode, gatePoints, preserveTranslationAndRotation)
    if gateNode == nil or gateNode == 0 or not entityExists(gateNode) then
        return false
    end
    local x, y, z = M79Utils.parseVec3(getUserAttribute(gateNode, "mptFenceExpectedTranslation"))
    local rx, ry, rz = M79Utils.parseVec3(getUserAttribute(gateNode, "mptFenceExpectedRotation"))
    local sx, sy, sz = M79Utils.parseVec3(getUserAttribute(gateNode, "mptFenceExpectedScale"))
    if x == nil or rx == nil or sx == nil then
        return false
    end
    if not preserveTranslationAndRotation then
        setTranslation(gateNode, x, y, z)
        setRotation(gateNode, rx, ry, rz)
    end
    setScale(gateNode, sx, sy, sz)
    for _, gatePoint in ipairs(gatePoints or {}) do
        local pointNode = gatePoint.point ~= nil and gatePoint.point.node or gatePoint.node
        if pointNode ~= nil and pointNode ~= 0 and entityExists(pointNode) then
            local pointX, pointY, pointZ = M79Utils.parseVec3(getUserAttribute(pointNode, "mptFenceExpectedTranslation"))
            local pointRx, pointRy, pointRz = M79Utils.parseVec3(getUserAttribute(pointNode, "mptFenceExpectedRotation"))
            if pointX ~= nil then setTranslation(pointNode, pointX, pointY, pointZ) end
            if pointRx ~= nil then setRotation(pointNode, pointRx, pointRy, pointRz) end
        end
    end
    refreshViewport(true)
    return true
end

local function attachGateControlPoints(wrapper, points)
    if points == nil then
        points = {}
        for childIndex = 0, getNumOfChildren(wrapper) - 1 do
            local child = getChildAt(wrapper, childIndex)
            local gateSegmentIndex = getUserAttribute(child, "mptFenceGateSegment")
            if M79Utils.toBool(getUserAttribute(child, "mptFencePoint")) and gateSegmentIndex ~= nil then
                table.insert(points, {node = child, gateSegmentIndex = gateSegmentIndex})
            end
        end
    end
    for _, point in ipairs(points or {}) do
        if point.gateSegmentIndex ~= nil and point.node ~= nil and entityExists(point.node) then
            local gateParent = point.seriesNode ~= nil and entityExists(point.seriesNode) and point.seriesNode or wrapper
            local gateNode = getChild(gateParent, string.format("gate_%03d", point.gateSegmentIndex))
            if gateNode ~= nil and gateNode ~= 0 then
                local worldX, worldY, worldZ = getWorldTranslation(point.node)
                local worldRx, worldRy, worldRz = getWorldRotation(point.node)
                link(gateNode, point.node)
                setWorldTranslation(point.node, worldX, worldY, worldZ)
                setWorldRotation(point.node, worldRx, worldRy, worldRz)
                local localX, localY, localZ = getTranslation(point.node)
                local localRx, localRy, localRz = getRotation(point.node)
                setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
                setUserAttribute(point.node, "mptFenceExpectedRotation", UserAttributeType.STRING, M79Utils.fmtPos(localRx, localRy, localRz))
                point.gateNode = gateNode
                captureGateTransform(gateNode)
            end
        end
    end
end

local function positionFenceSeriesRoots(wrapper, topology, segments, fenceData, auxiliary, anchor)
    if anchor == nil then
        local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
        anchor = {x = anchorX, y = anchorY, z = anchorZ, rotationY = getNodeYaw(wrapper)}
    end
    local terrainNode = getTerrainNode()
    for _, seriesEntry in ipairs(topology.series or {}) do
        local seriesNode = seriesEntry.node
        local firstSegmentIndex = seriesEntry.segmentIndices ~= nil and seriesEntry.segmentIndices[1] or nil
        local firstSegment = firstSegmentIndex ~= nil and segments[firstSegmentIndex] or nil
        local x, y, z = nil, nil, nil
        local endX, endY, endZ = nil, nil, nil
        if firstSegment ~= nil then
            x, y, z = M79Utils.parseVec3(firstSegment.start)
            endX, endY, endZ = M79Utils.parseVec3(firstSegment["end"])
        end
        if seriesNode ~= nil and entityExists(seriesNode) and x ~= nil and endX ~= nil then
            local segmentData = fenceData ~= nil and fenceData[firstSegment.id] or nil
            if auxiliary and (segmentData == nil or segmentData.class ~= "FenceGate") then
                y = resolveTerrainHeight(terrainNode, x, z, y)
            end
            local scenePosition = string.format("%.9f %.9f %.9f", x, y, z)
            local localX, localY, localZ = toWrapperLocalPosition(
                scenePosition, anchor.x, anchor.y, anchor.z, anchor.rotationY
            )
            local localRotationY = normalizeAngleRadians(
                math.atan2(endX - x, endZ - z) - anchor.rotationY
            )
            setTranslation(seriesNode, localX, localY, localZ)
            setRotation(seriesNode, 0, localRotationY, 0)
            setScale(seriesNode, 1, 1, 1)
            setUserAttribute(seriesNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, formatPreciseVector(localX, localY, localZ))
            setUserAttribute(seriesNode, "mptFenceExpectedRotation", UserAttributeType.STRING, formatPreciseVector(0, localRotationY, 0))
        end
    end
end

function MPTFencePreview.configureSeriesNode(seriesNode, seriesEntry, runtimeKey)
    if seriesNode == nil or seriesNode == 0 or seriesEntry == nil then return false end
    setUserAttribute(seriesNode, "mptFenceSeries", UserAttributeType.BOOLEAN, true)
    setUserAttribute(seriesNode, "mptFenceSeriesIndex", UserAttributeType.INTEGER, seriesEntry.index)
    setUserAttribute(seriesNode, "mptFenceSeriesKey", UserAttributeType.STRING, seriesEntry.key)
    setUserAttribute(seriesNode, "mptFenceSeriesMoveAllowed", UserAttributeType.BOOLEAN, seriesEntry.valid ~= false)
    setUserAttribute(seriesNode, "mptFenceSeriesClosed", UserAttributeType.BOOLEAN, seriesEntry.closed == true)
    MPTPreviewManager.setPreviewAttribute(seriesNode, "runtimeKey", runtimeKey)
    -- Keep the section transform selectable from the Scenegraph and the
    -- Toolkit tree, but prevent generated geometry clicks from exposing the
    -- section internals. Direct child fencepoints keep their own edit target.
    setLockedGroup(seriesNode, true)
    return true
end

local function createFenceSeriesRoots(wrapper, topology, runtimeKey, segments, fenceData, auxiliary)
    for _, seriesEntry in ipairs(topology.series or {}) do
        local seriesNode = createTransformGroup(seriesEntry.name)
        link(wrapper, seriesNode)
        MPTFencePreview.configureSeriesNode(seriesNode, seriesEntry, runtimeKey)
        seriesEntry.node = seriesNode
        for _, point in ipairs(seriesEntry.points or {}) do point.seriesNode = seriesNode end
    end
    positionFenceSeriesRoots(wrapper, topology, segments, fenceData, auxiliary)
end

local function removeFenceSeriesRoots(wrapper)
    for childIndex = getNumOfChildren(wrapper) - 1, 0, -1 do
        local child = getChildAt(wrapper, childIndex)
        if M79Utils.toBool(getUserAttribute(child, "mptFenceSeries")) then delete(child) end
    end
end

function MPTFencePreview.sanitizeSeriesTransforms(entry, auxiliary)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local changed = false
    local visited = {}
    for _, point in ipairs(points or {}) do
        local seriesNode = point.seriesNode
        if seriesNode ~= nil and seriesNode ~= 0 and entityExists(seriesNode) and not visited[seriesNode] then
            visited[seriesNode] = true
            local rx, ry, rz = getRotation(seriesNode)
            local sx, sy, sz = getScale(seriesNode)
            local tx, ty, tz = getTranslation(seriesNode)
            local moveAllowedValue = getUserAttribute(seriesNode, "mptFenceSeriesMoveAllowed")
            local moveAllowed = moveAllowedValue == nil or M79Utils.toBool(moveAllowedValue)
            local expectedX, expectedY, expectedZ = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedTranslation"))
            local expectedRx, expectedRy, expectedRz = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedRotation"))
            expectedX, expectedY, expectedZ = expectedX or 0, expectedY or 0, expectedZ or 0
            expectedRx, expectedRy, expectedRz = expectedRx or 0, expectedRy or 0, expectedRz or 0
            if not moveAllowed and (not vectorMatches(tx, ty, tz, expectedX, expectedY, expectedZ)
                or not vectorMatches(rx, ry, rz, expectedRx, expectedRy, expectedRz)) then
                setTranslation(seriesNode, expectedX, expectedY, expectedZ)
                setRotation(seriesNode, expectedRx, expectedRy, expectedRz)
                rx, ry, rz = expectedRx, expectedRy, expectedRz
                changed = true
            end
            if math.abs(rx) >= 0.001 or math.abs(rz) >= 0.001 then
                setRotation(seriesNode, 0, ry, 0)
                changed = true
            end
            if not vectorMatches(sx, sy, sz, 1, 1, 1) then
                setScale(seriesNode, 1, 1, 1)
                changed = true
            end
        end
    end
    if changed then refreshViewport(true) end
    return changed
end

local function resetSeriesTransforms(points, seriesIndex)
    local visited = {}
    for _, point in ipairs(points or {}) do
        local seriesNode = point.seriesNode
        if (seriesIndex == nil or point.seriesIndex == seriesIndex)
            and seriesNode ~= nil and seriesNode ~= 0 and entityExists(seriesNode) and not visited[seriesNode] then
            visited[seriesNode] = true
            local expectedX, expectedY, expectedZ = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedTranslation"))
            local expectedRx, expectedRy, expectedRz = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedRotation"))
            setTranslation(seriesNode, expectedX or 0, expectedY or 0, expectedZ or 0)
            setRotation(seriesNode, expectedRx or 0, expectedRy or 0, expectedRz or 0)
            setScale(seriesNode, 1, 1, 1)
        end
    end
end

local function createControlPointNodes(wrapper, points, segments, fenceData, definition, auxiliary)
    local markerCache = createFenceCache(definition.i3dFilename, wrapper)
    local terrainNode = getTerrainNode()
    local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
    local rotationY = getNodeYaw(wrapper)
    for _, point in ipairs(points) do
        local pointNode = createTransformGroup(point.name)
        local pointParent = point.seriesNode ~= nil and entityExists(point.seriesNode) and point.seriesNode or wrapper
        link(pointParent, pointNode)
        local x, y, z = M79Utils.parseVec3(point.position)
        local sceneY = y
        if x ~= nil then
            if auxiliary and point.gateSegmentIndex == nil then
                sceneY = resolveTerrainHeight(terrainNode, x, z, y)
            end
            local scenePosition = string.format("%.9f %.9f %.9f", x, sceneY, z)
            local localX, localY, localZ = toWrapperLocalPosition(scenePosition, anchorX, anchorY, anchorZ, rotationY)
            if pointParent ~= wrapper then
                localX, localY, localZ = wrapperLocalToSeriesLocal(localX, localY, localZ, pointParent)
            end
            setTranslation(pointNode, localX, localY, localZ)
            setUserAttribute(pointNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
            setPointScenePosition(pointNode, x, sceneY, z)
        end
        setUserAttribute(pointNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
        setUserAttribute(pointNode, "mptFencePointEditable", UserAttributeType.BOOLEAN, point.editable)
        setUserAttribute(pointNode, "mptFencePointIndex", UserAttributeType.INTEGER, point.index)
        setUserAttribute(pointNode, "mptFenceSeriesIndex", UserAttributeType.INTEGER, point.seriesIndex)
        MPTPreviewManager.setPreviewAttribute(pointNode, "runtimeKey", point.runtimeKey)
        setUserAttribute(pointNode, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
        setUserAttribute(pointNode, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
        setUserAttribute(pointNode, "mptFenceSeriesJoinPending", UserAttributeType.BOOLEAN, point.seriesJoinPending == true)
        setUserAttribute(pointNode, "mptFenceGateSeriesBoundary", UserAttributeType.BOOLEAN, point.gateSeriesBoundary == true)
        setUserAttribute(pointNode, "mptFenceGateRecoveryBoundary", UserAttributeType.BOOLEAN, point.gateRecoveryBoundary == true)
        if point.beforeXmlPosition ~= nil then
            setUserAttribute(pointNode, "mptFenceBeforeXmlPosition", UserAttributeType.STRING, point.beforeXmlPosition)
        end
        if point.afterXmlPosition ~= nil then
            setUserAttribute(pointNode, "mptFenceAfterXmlPosition", UserAttributeType.STRING, point.afterXmlPosition)
        end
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
                    local terrainY = auxiliary and point.gateSegmentIndex == nil
                        and sceneY
                        or resolveTerrainHeight(terrainNode, x, z, y)
                    local _, pointWorldY = getWorldTranslation(pointNode)
                    setTranslation(pole, 0, terrainY - pointWorldY, 0)
                else
                    setTranslation(pole, 0, 0, 0)
                end
            end
        end
        local pointParentRotationY = rotationY
        if pointParent ~= wrapper then
            pointParentRotationY = pointParentRotationY + getSeriesExpectedRotationY(pointParent)
        end
        MPTFencePreview.applyControlPointRotation(pointNode, point, segments, fenceData, pointParentRotationY)
        -- Treat the pole marker as one selectable unit with its control-point
        -- transform. Logical editability is enforced by the user attribute.
        setLockedGroup(pointNode, true)
        point.node = pointNode
    end
    if markerCache ~= nil then
        delete(markerCache)
    end
    attachGateControlPoints(wrapper, points)
end

function MPTFencePreview.applyFenceSceneModel(entry, staged, auxiliary)
    if entry == nil or staged == nil then
        return false
    end
    for segmentIndex, stagedSegment in ipairs(staged.segments or {}) do
        local segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
        local segment = segments ~= nil and segments[segmentIndex] or nil
        if segment == nil then
            return false
        end
        segment.start = stagedSegment.start
        segment["end"] = stagedSegment["end"]
    end

    for _, stagedPoint in ipairs(staged.points or {}) do
        local point = stagedPoint.point
        point.position = stagedPoint.position
        point.wholeFenceMovePending = staged.wholeFenceTransform == true or point.wholeFenceMovePending == true
        if point.node ~= nil and entityExists(point.node) then
            setUserAttribute(point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, point.wholeFenceMovePending)
            if not auxiliary or not alignAuxiliaryControlPointToTerrain(point) then
                local localX, localY, localZ = getTranslation(point.node)
                local worldX, worldY, worldZ = getWorldTranslation(point.node)
                setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
                setPointScenePosition(point.node, worldX, worldY, worldZ)
            end
        end
    end
    return true
end

local createSegmentGeometry

local function toWrapperLocalSegment(segment, anchor, seriesNode)
    local sx, sy, sz = toWrapperLocalPosition(segment.start, anchor.x, anchor.y, anchor.z, anchor.rotationY)
    local ex, ey, ez = toWrapperLocalPosition(segment["end"], anchor.x, anchor.y, anchor.z, anchor.rotationY)
    if sx == nil or ex == nil then
        return nil
    end
    if seriesNode ~= nil and seriesNode ~= 0 and entityExists(seriesNode) then
        sx, sy, sz = wrapperLocalToSeriesLocal(sx, sy, sz, seriesNode)
        ex, ey, ez = wrapperLocalToSeriesLocal(ex, ey, ez, seriesNode)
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

-- GE 10.0.14 can retain a deleted gate ID. With multiple selections,
-- removeSelection(gate) can remove a different node and leave the gate selected.
local function deselectGateBeforeDelete(gate)
    local count = getNumSelected()
    for index = 0, count - 1 do
        if getSelection(index) == gate then
            local remaining = {}
            for other = 0, count - 1 do
                if other ~= index then table.insert(remaining, getSelection(other)) end
            end
            clearSelection()
            for _, node in ipairs(remaining) do
                if entityExists(node) then addSelection(node) end
            end
            return
        end
    end
end

local function rebuildGeometry(wrapper, segments, fenceData, definition, warnings, anchor, topology)
    local gateParents = {wrapper}
    for _, seriesEntry in ipairs(topology ~= nil and topology.series or {}) do
        if seriesEntry.node ~= nil and entityExists(seriesEntry.node) then table.insert(gateParents, seriesEntry.node) end
    end
    for _, gateParent in ipairs(gateParents) do
        for childIndex = getNumOfChildren(gateParent) - 1, 0, -1 do
            local child = getChildAt(gateParent, childIndex)
            if M79Utils.toBool(getUserAttribute(child, "mptFenceGateControl")) then
                for gateChildIndex = getNumOfChildren(child) - 1, 0, -1 do
                    local gateChild = getChildAt(child, gateChildIndex)
                    if M79Utils.toBool(getUserAttribute(gateChild, "mptFencePoint")) then
                        local worldX, worldY, worldZ = getWorldTranslation(gateChild)
                        local worldRx, worldRy, worldRz = getWorldRotation(gateChild)
                        link(gateParent, gateChild)
                        setWorldTranslation(gateChild, worldX, worldY, worldZ)
                        setWorldRotation(gateChild, worldRx, worldRy, worldRz)
                    end
                end
                deselectGateBeforeDelete(child)
                delete(child)
            end
        end
    end
    if anchor == nil then
        local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
        anchor = {x = anchorX, y = anchorY, z = anchorZ, rotationY = getNodeYaw(wrapper)}
    end
    local geometryGroups = {}
    local geometryGroupsBySeriesNode = {}
    for _, seriesEntry in ipairs(topology ~= nil and topology.series or {}) do
        local seriesNode = seriesEntry.node
        if seriesNode ~= nil and entityExists(seriesNode) then
            local geometryGroup = geometryGroupsBySeriesNode[seriesNode]
            if geometryGroup == nil then
                local oldGeometry = getChild(seriesNode, "fenceGeometry")
                if oldGeometry ~= nil and oldGeometry ~= 0 then delete(oldGeometry) end
                geometryGroup = createTransformGroup("fenceGeometry")
                link(seriesNode, geometryGroup)
                setTranslation(geometryGroup, 0, 0, 0)
                setLockedGroup(geometryGroup, true)
                geometryGroupsBySeriesNode[seriesNode] = geometryGroup
            end
            geometryGroups[seriesEntry.index] = geometryGroup
        end
    end
    local cache = createFenceCache(definition.i3dFilename, wrapper)
    if cache == nil then
        local deletedGeometryGroups = {}
        for _, geometryGroup in pairs(geometryGroups) do
            if not deletedGeometryGroups[geometryGroup] and entityExists(geometryGroup) then
                deletedGeometryGroups[geometryGroup] = true
                delete(geometryGroup)
            end
        end
        return false
    end

    local terrainNode = getTerrainNode()
    local nextInSeries = {}
    for _, seriesEntry in ipairs(topology ~= nil and topology.series or {}) do
        for position, segmentIndex in ipairs(seriesEntry.segmentIndices or {}) do
            nextInSeries[segmentIndex] = seriesEntry.segmentIndices[position + 1]
        end
    end
    for segmentIndex, segment in ipairs(segments) do
        local data = fenceData[segment.id]
        if data == nil then
            addWarning(warnings, string.format("Fence segment definition '%s' not found", tostring(segment.id)))
        else
            local isGate = data.class == "FenceGate"
            local segmentNode = createTransformGroup(isGate and string.format("gate_%03d", segmentIndex) or string.format("segment%02d", segmentIndex))
            local seriesEntry = topology ~= nil and topology.segmentSeries[segmentIndex] or nil
            local seriesNode = seriesEntry ~= nil and seriesEntry.node or nil
            if seriesNode == nil or seriesNode == 0 or not entityExists(seriesNode) then seriesNode = nil end
            local geometryGroup = seriesEntry ~= nil and geometryGroups[seriesEntry.index] or nil
            if geometryGroup == nil or geometryGroup == 0 or not entityExists(geometryGroup) then
                geometryGroup = nil
            end
            local segmentParent = isGate and seriesNode or geometryGroup
            if segmentParent == nil then segmentParent = wrapper end
            if segmentNode == nil or segmentNode == 0 or not entityExists(segmentNode)
                or segmentParent == nil or segmentParent == 0 or not entityExists(segmentParent) then
                addWarning(warnings, string.format(
                    "Fence segment %d could not create a valid preview parent",
                    segmentIndex
                ))
                delete(cache)
                return false
            end
            link(segmentParent, segmentNode)
            if isGate then
                setUserAttribute(segmentNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
                setUserAttribute(segmentNode, "mptFenceGateSegment", UserAttributeType.INTEGER, segmentIndex)
                MPTPreviewManager.setPreviewAttribute(segmentNode, "runtimeKey", MPTPreviewManager.getPreviewAttribute(wrapper, "runtimeKey"))
                setLockedGroup(segmentNode, true)
            end
            local nextSegmentIndex = nextInSeries[segmentIndex]
            local nextSegment = nextSegmentIndex ~= nil and segments[nextSegmentIndex] or nil
            local nextData = nextSegment ~= nil and fenceData[nextSegment.id] or nil
            local localSegment = toWrapperLocalSegment(segment, anchor, seriesNode)
            local localNextSegment = nextSegment ~= nil and toWrapperLocalSegment(nextSegment, anchor, seriesNode) or nil
            local segmentAnchor = anchor
            if seriesEntry ~= nil and seriesNode ~= nil and entityExists(seriesNode) then
                local seriesX, seriesY, seriesZ = getSeriesExpectedTranslation(seriesNode)
                local worldX, worldY, worldZ = toWorldPosition(
                    seriesX, seriesY, seriesZ, anchor.x, anchor.y, anchor.z, anchor.rotationY
                )
                segmentAnchor = {
                    x = worldX,
                    y = worldY,
                    z = worldZ,
                    rotationY = anchor.rotationY + getSeriesExpectedRotationY(seriesNode)
                }
            end
            createSegmentGeometry(localSegment, localNextSegment, data, nextData, segmentNode, cache, warnings, segmentIndex, terrainNode, segmentAnchor)
        end
    end
    delete(cache)
    attachGateControlPoints(wrapper, topology)
    return true
end

local function removeControlPointNodes(node)
    for childIndex = getNumOfChildren(node) - 1, 0, -1 do
        local child = getChildAt(node, childIndex)
        if M79Utils.toBool(getUserAttribute(child, "mptFencePoint")) then
            delete(child)
        elseif M79Utils.toBool(getUserAttribute(child, "mptFenceGateControl")) then
            for gateChildIndex = getNumOfChildren(child) - 1, 0, -1 do
                local gateChild = getChildAt(child, gateChildIndex)
                if M79Utils.toBool(getUserAttribute(gateChild, "mptFencePoint")) then
                    delete(gateChild)
                end
            end
        end
    end
end

local function getSegmentGeometrySignature(segments)
    local values = {}
    for index, segment in ipairs(segments or {}) do
        values[index] = table.concat({segment.id or "", segment.start or "", segment["end"] or ""}, "\t")
    end
    return table.concat(values, "\n")
end

function MPTFencePreview.hasCurrentSavedGeometry(entry, auxiliary)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local segments = auxiliary and entry.husbandryFenceSegments or entry.fenceSegments
    return points ~= nil and points.stagedGeometrySignature ~= nil
        and points.stagedGeometrySignature == getSegmentGeometrySignature(segments)
end

function MPTFencePreview.rebuildFromModel(entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or (options.auxiliary and entry.husbandryFenceSegments or entry.fenceSegments) or {}
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return false, MPTLocalization.text("fenceUnloaded")
    end
    if definition == nil or #segments == 0 then
        return false, "Fence entry has no segments"
    end
    local fenceData, fenceDataError = getFenceData(resolvedXmlFilename, definition.i3dMappings)
    if fenceData == nil then
        return false, fenceDataError
    end
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    local selectedGateSegment = selectedNode ~= nil
        and selectedNode ~= 0
        and entityExists(selectedNode)
        and getUserAttribute(selectedNode, "mptFenceGateSegment")
        or nil
    local warnings = {}
    local controlPoints = options.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    if options.rebuildControlPoints then
        removeFenceSeriesRoots(wrapper)
        removeControlPointNodes(wrapper)
        local runtimeKey = options.runtimeKey or entry.runtimeKey
        controlPoints = buildPreviewControlPoints(segments, fenceData, runtimeKey, options)
        createFenceSeriesRoots(wrapper, controlPoints, runtimeKey, segments, fenceData, options.auxiliary)
        if options.auxiliary then
            entry.husbandryFenceControlPoints = controlPoints
        else
            entry.fenceControlPoints = controlPoints
        end
    end
    if controlPoints == nil or controlPoints.series == nil then
        return false, "Fence-series topology is missing; rebuild the control points"
    end
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings, nil, controlPoints) then
        return false, "Fence geometry could not be rebuilt"
    end
    controlPoints.stagedGeometrySignature = nil
    if options.rebuildControlPoints then
        createControlPointNodes(wrapper, controlPoints, segments, fenceData, definition, options.auxiliary)
    end
    if selectedGateSegment ~= nil then
        local gateSeries = controlPoints.segmentSeries[selectedGateSegment]
        local gateParent = gateSeries ~= nil and gateSeries.node or wrapper
        local rebuiltGate = getChild(gateParent, string.format("gate_%03d", selectedGateSegment))
        if rebuiltGate ~= nil and rebuiltGate ~= 0 and entityExists(rebuiltGate) then
            M79Utils.selectAndRefresh(rebuiltGate)
        end
    end
    refreshViewport(true)
    return true, warnings
end

createSegmentGeometry = function(segment, nextSegment, data, nextData, segmentNode, cache, warnings, segmentIndex, terrainNode, anchor)
    if segment == nil then
        addWarning(warnings, string.format("Fence segment %d could not be converted to preview-local coordinates", segmentIndex))
        return
    end
    local endpoints = getSegmentEndpoints(segment)
    if endpoints == nil then
        addWarning(warnings, string.format("Fence segment %d has invalid start/end coordinates", segmentIndex))
        return
    end

    local sx, sy, sz = endpoints.sx, endpoints.sy, endpoints.sz
    local ex, ey, ez = endpoints.ex, endpoints.ey, endpoints.ez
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
        setTranslation(segmentNode, sx, gateY, sz)
        setRotation(segmentNode, 0, rotationY, 0)
        setTranslation(gate, 0, 0, 0)
        setRotation(gate, 0, 0, 0)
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
        local nextCoordinates = coordinatesFor(nextSegment)
        local nsx, nsy, nsz = nextCoordinates.sx, nextCoordinates.sy, nextCoordinates.sz
        if nsx ~= nil and nsy ~= nil and nsz ~= nil and math.abs(ex - nsx) < 0.001 and math.abs(ey - nsy) < 0.001 and math.abs(ez - nsz) < 0.001 then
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

local function makeDrawTransform(originalX, originalY, originalZ, originalYaw, observedX, observedY, observedZ, observedYaw)
    return {
        originalX = originalX, originalY = originalY, originalZ = originalZ,
        observedX = observedX, observedY = observedY, observedZ = observedZ,
        originalRotationY = originalYaw, observedRotationY = observedYaw,
        originalCos = math.cos(originalYaw), originalSin = math.sin(originalYaw),
        observedCos = math.cos(observedYaw), observedSin = math.sin(observedYaw)
    }
end

local function getDrawSegmentEndpoints(segment, wrapperTransform, seriesTransform)
    local endpoints = getSegmentEndpoints(segment)
    if endpoints == nil or wrapperTransform == nil and seriesTransform == nil then return endpoints end
    local sx, sy, sz = transformFencePosition(endpoints.sx, endpoints.sy, endpoints.sz, wrapperTransform)
    local ex, ey, ez = transformFencePosition(endpoints.ex, endpoints.ey, endpoints.ez, wrapperTransform)
    sx, sy, sz = transformFencePosition(sx, sy, sz, seriesTransform)
    ex, ey, ez = transformFencePosition(ex, ey, ez, seriesTransform)
    return {sx = sx, sy = sy, sz = sz, ex = ex, ey = ey, ez = ez}
end

local OVERLAP_COLORS = {
    {1.0, 0.1, 0.8},
    {1.0, 0.25, 0.05},
    {0.1, 0.9, 0.25},
    {0.55, 0.2, 1.0}
}

local function drawOverlapOutline(overlap, terrainNode, color, lateralOffset, heightOffset, halfWidth, drawLine)
    local dx, dz = overlap.ex - overlap.sx, overlap.ez - overlap.sz
    local length = math.sqrt(dx * dx + dz * dz)
    if length <= 0.001 then return end
    local directionX, directionZ = dx / length, dz / length
    local normalX, normalZ = -directionZ, directionX
    local centerStartX = overlap.sx + normalX * lateralOffset
    local centerStartZ = overlap.sz + normalZ * lateralOffset
    local centerEndX = overlap.ex + normalX * lateralOffset
    local centerEndZ = overlap.ez + normalZ * lateralOffset
    local leftStartX, leftStartZ = centerStartX + normalX * halfWidth, centerStartZ + normalZ * halfWidth
    local rightStartX, rightStartZ = centerStartX - normalX * halfWidth, centerStartZ - normalZ * halfWidth
    local leftEndX, leftEndZ = centerEndX + normalX * halfWidth, centerEndZ + normalZ * halfWidth
    local rightEndX, rightEndZ = centerEndX - normalX * halfWidth, centerEndZ - normalZ * halfWidth
    local startY = resolveTerrainHeight(terrainNode, centerStartX, centerStartZ, overlap.sy) + heightOffset
    local endY = resolveTerrainHeight(terrainNode, centerEndX, centerEndZ, overlap.ey) + heightOffset
    local r, g, b = color[1], color[2], color[3]
    drawLine(leftStartX, startY, leftStartZ, r, g, b, leftEndX, endY, leftEndZ, r, g, b, false)
    drawLine(rightStartX, startY, rightStartZ, r, g, b, rightEndX, endY, rightEndZ, r, g, b, false)
    drawLine(leftStartX, startY, leftStartZ, r, g, b, rightStartX, startY, rightStartZ, r, g, b, false)
    drawLine(leftEndX, endY, leftEndZ, r, g, b, rightEndX, endY, rightEndZ, r, g, b, false)
end

local function drawFenceSegment(endpoints, terrainNode, drawLine)
    if endpoints == nil then return end
    local sx, sy, sz = endpoints.sx, endpoints.sy, endpoints.sz
    local ex, ey, ez = endpoints.ex, endpoints.ey, endpoints.ez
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

    drawLine(b1x,b1y,b1z, r,g,b, b2x,b2y,b2z, r,g,b, false)
    drawLine(b2x,b2y,b2z, r,g,b, b3x,b3y,b3z, r,g,b, false)
    drawLine(b3x,b3y,b3z, r,g,b, b4x,b4y,b4z, r,g,b, false)
    drawLine(b4x,b4y,b4z, r,g,b, b1x,b1y,b1z, r,g,b, false)
    drawLine(t1x,t1y,t1z, r,g,b, t2x,t2y,t2z, r,g,b, false)
    drawLine(t2x,t2y,t2z, r,g,b, t3x,t3y,t3z, r,g,b, false)
    drawLine(t3x,t3y,t3z, r,g,b, t4x,t4y,t4z, r,g,b, false)
    drawLine(t4x,t4y,t4z, r,g,b, t1x,t1y,t1z, r,g,b, false)
    drawLine(b1x,b1y,b1z, r,g,b, t1x,t1y,t1z, r,g,b, false)
    drawLine(b2x,b2y,b2z, r,g,b, t2x,t2y,t2z, r,g,b, false)
    drawLine(b3x,b3y,b3z, r,g,b, t3x,t3y,t3z, r,g,b, false)
    drawLine(b4x,b4y,b4z, r,g,b, t4x,t4y,t4z, r,g,b, false)
end

local function collectOverlapBounds(drawnSegments)
    local byIndex = {}
    local sorted = {}
    local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
    for index, segment in ipairs(drawnSegments) do
        local endpoints = segment.endpoints
        if endpoints ~= nil then
            local bounds = {
                index = index,
                minX = math.min(endpoints.sx, endpoints.ex),
                maxX = math.max(endpoints.sx, endpoints.ex),
                minY = math.min(endpoints.sy, endpoints.ey),
                maxY = math.max(endpoints.sy, endpoints.ey),
                minZ = math.min(endpoints.sz, endpoints.ez),
                maxZ = math.max(endpoints.sz, endpoints.ez)
            }
            sorted[#sorted + 1] = bounds
            byIndex[index] = bounds
            minX, maxX = math.min(minX, bounds.minX), math.max(maxX, bounds.maxX)
            minZ, maxZ = math.min(minZ, bounds.minZ), math.max(maxZ, bounds.maxZ)
        end
    end
    local lower, upper = "minX", "maxX"
    if maxZ - minZ > maxX - minX then lower, upper = "minZ", "maxZ" end
    table.sort(sorted, function(a, b) return a[lower] < b[lower] end)
    local maxUpper = -math.huge
    for _, bounds in ipairs(sorted) do
        maxUpper = math.max(maxUpper, bounds[upper])
        bounds.maxUpper = maxUpper
    end
    return sorted, byIndex, lower, upper
end

local function firstOverlapCandidate(sorted, minBound)
    local low, high = 1, #sorted + 1
    while low < high do
        local middle = math.floor((low + high) / 2)
        if sorted[middle].maxUpper < minBound then
            low = middle + 1
        else
            high = middle
        end
    end
    return low
end

-- A projected overlap can still have a small offset on any axis. Pad the
-- bounds by the exact test's distance tolerance, with room for rounding.
local OVERLAP_BOUNDS_PADDING = math.sqrt(OVERLAP_DISTANCE_SQUARED) + 0.0000001

local function hasMultipleSeries(segments, series)
    if series == nil then return false end
    for index = 2, #segments do
        if series[index] ~= series[1] then return true end
    end
    return false
end

-- Only geometry is reusable. Terrain heights and series colours are resolved on every draw.
local overlapCache = setmetatable({}, {__mode = "k"})

local function matchesOverlapGeometry(previous, current)
    if #previous ~= #current then return false end
    for i, segment in ipairs(current) do
        local old = previous[i]
        if old.series ~= segment.series then return false end
        local a, b = old.endpoints, segment.endpoints
        if a ~= b and (a == nil or b == nil or a.sx ~= b.sx or a.sy ~= b.sy or a.sz ~= b.sz
            or a.ex ~= b.ex or a.ey ~= b.ey or a.ez ~= b.ez) then
            return false
        end
    end
    return true
end

local function drawOverlapPair(first, second, span, terrainNode, drawLine)
    for overlapIndex, seriesEntry in ipairs({first.series, second.series}) do
        local seriesIndex = seriesEntry.index or 1
        local color = OVERLAP_COLORS[((seriesIndex - 1) % #OVERLAP_COLORS) + 1]
        local heightOffset = 2.05 + ((seriesIndex - 1) % #OVERLAP_COLORS) * 0.06
        local lateralOffset = overlapIndex == 1 and -0.04 or 0.04
        local halfWidth = 0.18 + (overlapIndex - 1) * 0.08
        drawOverlapOutline(span, terrainNode, color, lateralOffset, heightOffset, halfWidth, drawLine)
    end
end

local function drawFenceOverlaps(segments, drawnSegments, terrainNode, drawLine)
    local cached = overlapCache[segments]
    if cached and matchesOverlapGeometry(cached.geometry, drawnSegments) then
        for _, hit in ipairs(cached.hits) do
            drawOverlapPair(drawnSegments[hit.firstIndex], drawnSegments[hit.index], hit.span, terrainNode, drawLine)
        end
        return
    end

    overlapCache[segments] = nil
    local hits = {}
    local overlaps = {}
    local sorted, byIndex, lower, upper = collectOverlapBounds(drawnSegments)
    for firstIndex, first in ipairs(drawnSegments) do
        local bounds = byIndex[firstIndex]
        if bounds ~= nil then
            local minX, maxX = bounds.minX - OVERLAP_BOUNDS_PADDING, bounds.maxX + OVERLAP_BOUNDS_PADDING
            local minY, maxY = bounds.minY - OVERLAP_BOUNDS_PADDING, bounds.maxY + OVERLAP_BOUNDS_PADDING
            local minZ, maxZ = bounds.minZ - OVERLAP_BOUNDS_PADDING, bounds.maxZ + OVERLAP_BOUNDS_PADDING
            local minBound = bounds[lower] - OVERLAP_BOUNDS_PADDING
            local maxBound = bounds[upper] + OVERLAP_BOUNDS_PADDING
            for candidateIndex = firstOverlapCandidate(sorted, minBound), #sorted do
                local candidate = sorted[candidateIndex]
                if candidate[lower] > maxBound then break end
                local secondIndex = candidate.index
                local second = drawnSegments[secondIndex]
                if secondIndex > firstIndex and first.series ~= second.series
                    and candidate.maxX >= minX and candidate.minX <= maxX
                    and candidate.maxY >= minY and candidate.minY <= maxY
                    and candidate.maxZ >= minZ and candidate.minZ <= maxZ then
                    local overlap = findOverlapSpan(first.endpoints, second.endpoints)
                    if overlap ~= nil then
                        overlaps[#overlaps + 1] = {index = secondIndex, span = overlap}
                    end
                end
            end
            -- The coordinate order can differ from the original segment order.
            if #overlaps > 1 then
                table.sort(overlaps, function(a, b) return a.index < b.index end)
            end
            for index, overlap in ipairs(overlaps) do
                overlaps[index] = nil
                drawOverlapPair(first, drawnSegments[overlap.index], overlap.span, terrainNode, drawLine)
                -- Dense stacks can have quadratic output. Keep retained storage linear.
                if hits then
                    if #hits < 2 * #drawnSegments then
                        overlap.firstIndex = firstIndex
                        hits[#hits + 1] = overlap
                    else
                        hits = nil
                    end
                end
            end
        end
    end
    if hits then overlapCache[segments] = {geometry = drawnSegments, hits = hits} end
end

function MPTFencePreview.drawEntry(toolkit, entry, drawLine)
    drawLine = drawLine or drawDebugLine
    if entry ~= nil and (entry.isFence or entry.hasHusbandryFence) and entry.status ~= nil and entry.status.previewLoaded then
        local segments = entry.isFence and entry.fenceSegments or entry.husbandryFenceSegments
        local terrainNode = getTerrainNode()
        local runtimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, not entry.isFence)
        local wrapper = toolkit.previewNodesByRuntimeKey ~= nil and toolkit.previewNodesByRuntimeKey[runtimeKey] or nil
        local wrapperTransform = nil
        local wrapperYaw
        local points = entry.isFence and entry.fenceControlPoints or entry.husbandryFenceControlPoints
        if wrapper ~= nil and wrapper ~= 0 and entityExists(wrapper) then
            local originalX, originalY, originalZ = getWrapperOriginalTranslation(wrapper)
            local x, y, z = getWorldTranslation(wrapper)
            wrapperYaw = getNodeYaw(wrapper)
            wrapperTransform = makeDrawTransform(originalX, originalY, originalZ, getWrapperOriginalYaw(wrapper), x, y, z, wrapperYaw)
        end
        local segmentSeries = points and points.segmentSeries
        local drawnSegments = hasMultipleSeries(segments or {}, segmentSeries) and {} or nil
        local seriesTransforms = {}
        for segmentIndex, segment in ipairs(segments or {}) do
            local seriesTransform = nil
            local seriesEntry = segmentSeries and segmentSeries[segmentIndex] or nil
            local seriesNode = seriesEntry ~= nil and seriesEntry.node or nil
            if wrapperTransform ~= nil and seriesNode ~= nil and seriesNode ~= 0 then
                if seriesTransforms[seriesNode] == nil and entityExists(seriesNode) then
                    local expectedX, expectedY, expectedZ = M79Utils.parseVec3(
                        getUserAttribute(seriesNode, "mptFenceExpectedTranslation")
                    )
                    local originalX, originalY, originalZ = localToWorld(wrapper, expectedX or 0, expectedY or 0, expectedZ or 0)
                    local observedX, observedY, observedZ = getWorldTranslation(seriesNode)
                    local _, expectedRotationY = M79Utils.parseVec3(getUserAttribute(seriesNode, "mptFenceExpectedRotation"))
                    seriesTransforms[seriesNode] = makeDrawTransform(
                        originalX, originalY, originalZ, wrapperYaw + (expectedRotationY or 0),
                        observedX, observedY, observedZ, getNodeYaw(seriesNode)
                    )
                end
                seriesTransform = seriesTransforms[seriesNode]
            end
            local endpoints = getDrawSegmentEndpoints(segment, wrapperTransform, seriesTransform)
            drawFenceSegment(endpoints, terrainNode, drawLine)
            if drawnSegments then
                drawnSegments[segmentIndex] = {endpoints = endpoints, series = seriesEntry}
            end
        end
        if drawnSegments then drawFenceOverlaps(segments, drawnSegments, terrainNode, drawLine) end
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

    local fenceData, fenceDataError = getFenceData(resolvedXmlFilename, definition.i3dMappings)
    if fenceData == nil then
        return nil, {fenceDataError}
    end

    local sourceGroup = options.parentNode or MPTPreviewManager.getOrCreateFenceGroup()
    if sourceGroup == nil then
        return nil, {"Could not create fence source group"}
    end
    local runtimeKey = options.runtimeKey or entry.runtimeKey
    local controlPoints = buildPreviewControlPoints(segments, fenceData, runtimeKey)
    local wrapperName = MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry) .. (options.auxiliary and " Fence" or "")
    local wrapper = createTransformGroup(wrapperName)
    link(sourceGroup, wrapper)
    local wrapperAnchor = getFenceAnchor(segments, getTerrainNode(), options.auxiliary, nil, controlPoints)
    if wrapperAnchor ~= nil then
        setWorldTranslation(wrapper, wrapperAnchor.x, wrapperAnchor.y, wrapperAnchor.z)
        setWrapperYaw(wrapper, wrapperAnchor.rotationY, options.auxiliary)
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
    if not options.auxiliary then MPTPlaceableMetadata.applyUserAttributes(wrapper, entry) end
    setUserAttribute(wrapper, "mptFencePreview", UserAttributeType.BOOLEAN, true)
    if options.auxiliary then setUserAttribute(wrapper, "mptAuxiliaryPreview", UserAttributeType.BOOLEAN, true) end
    if options.auxiliary and type(excludeFromSave) == "function" then excludeFromSave(wrapper, true) end
    captureWrapperTransform(wrapper, options.auxiliary)
    -- Match normal placeable previews: clicking generated geometry selects the
    -- preview boundary, while Toolkit-Tree actions can still target its children.
    setLockedGroup(wrapper, true)

    createFenceSeriesRoots(wrapper, controlPoints, runtimeKey, segments, fenceData, options.auxiliary)
    local warnings = {}
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings, nil, controlPoints) then
        delete(wrapper)
        return nil, {"Fence I3D could not be loaded: " .. tostring(definition.i3dFilename)}
    end

    createControlPointNodes(wrapper, controlPoints, segments, fenceData, definition, options.auxiliary)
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
    local staged, stageError = MPTFencePreview.stageFenceFromScene(entry, wrapper, options.auxiliary, true, move)
    if staged == nil then
        return false, stageError
    end
    if not MPTFencePreview.applyFenceSceneModel(entry, staged, options.auxiliary) then
        return false, "Fence Scenegraph positions could not be applied to the model"
    end

    local x, y, z = getWorldTranslation(wrapper)
    local yaw = getNodeYaw(wrapper)
    if not options.auxiliary then setWorldRotation(wrapper, 0, yaw, 0) end
    setWrapperOriginalTranslation(wrapper, x, y, z)
    setWrapperOriginalRotation(wrapper, 0, yaw, 0)
    local selectionNode = options.selectionNode
    if selectionNode ~= nil and selectionNode ~= 0 and entityExists(selectionNode)
        and (getNumSelected() ~= 1 or getSelection(0) ~= selectionNode) then
        M79Utils.selectAndRefresh(selectionNode)
    end
    refreshViewport(true)
    return true, {}, #staged.points
end

function MPTFencePreview.getAdjacentGateCrossing(points, gateSegmentIndex, gatePoints, segments, fenceData)
    local seriesEntry = points ~= nil
        and points.segmentSeries ~= nil
        and points.segmentSeries[gateSegmentIndex]
        or nil
    local seriesIndices = seriesEntry ~= nil and seriesEntry.segmentIndices or nil
    if seriesIndices == nil or #seriesIndices < 2 then return nil end

    local gateStart = nil
    local gateEnd = nil
    for _, gatePoint in ipairs(gatePoints or {}) do
        if gatePoint.point ~= nil and gatePoint.point.afterSegmentIndex == gateSegmentIndex then
            gateStart = gatePoint
        end
        if gatePoint.point ~= nil and gatePoint.point.beforeSegmentIndex == gateSegmentIndex then
            gateEnd = gatePoint
        end
    end
    if gateStart == nil or gateEnd == nil then return nil end

    local gatePosition = nil
    for position, segmentIndex in ipairs(seriesIndices) do
        if segmentIndex == gateSegmentIndex then
            gatePosition = position
            break
        end
    end
    if gatePosition == nil then return nil end

    local function isGate(segmentIndex)
        local segment = segmentIndex ~= nil and segments[segmentIndex] or nil
        local data = segment ~= nil and fenceData[segment.id] or nil
        return data ~= nil and data.class == "FenceGate"
    end

    local function nearestGate(position, step)
        local candidatePosition = position + step
        local candidateIndex = seriesIndices[candidatePosition]
        if isGate(candidateIndex) then return candidateIndex end
        -- The double-gate roundtrip may temporarily or persistently contain
        -- exactly one normal filler segment between the two rigid gates.
        if candidateIndex ~= nil and candidatePosition + step >= 1
            and candidatePosition + step <= #seriesIndices then
            candidateIndex = seriesIndices[candidatePosition + step]
            if isGate(candidateIndex) then return candidateIndex end
        end
        return nil
    end

    local function crossedBoundary(observedPosition, originalPosition, boundaryPosition, fallbackX, fallbackZ)
        local observedX, _, observedZ = M79Utils.parseVec3(observedPosition)
        local originalX, _, originalZ = M79Utils.parseVec3(originalPosition)
        local boundaryX, _, boundaryZ = M79Utils.parseVec3(boundaryPosition)
        if observedX == nil or originalX == nil or boundaryX == nil then return false end
        local directionX, directionZ = originalX - boundaryX, originalZ - boundaryZ
        local directionLength = math.sqrt(directionX * directionX + directionZ * directionZ)
        if directionLength < 0.000001 then
            directionX, directionZ = fallbackX, fallbackZ
            directionLength = math.sqrt(directionX * directionX + directionZ * directionZ)
        end
        if directionLength < 0.000001 then return false end
        directionX, directionZ = directionX / directionLength, directionZ / directionLength
        local distance = (observedX - boundaryX) * directionX + (observedZ - boundaryZ) * directionZ
        return distance < -0.001
    end

    local startX, _, startZ = M79Utils.parseVec3(gateStart.point.position)
    local endX, _, endZ = M79Utils.parseVec3(gateEnd.point.position)
    if startX == nil or endX == nil then return nil end

    local previousGateIndex = nearestGate(gatePosition, -1)
    if previousGateIndex ~= nil and crossedBoundary(
        gateStart.positionBeforeSeriesMove or gateStart.observedPosition,
        gateStart.point.position,
        segments[previousGateIndex]["end"],
        endX - startX,
        endZ - startZ
    ) then
        return "previous", previousGateIndex
    end

    local nextGateIndex = nearestGate(gatePosition, 1)
    if nextGateIndex ~= nil and crossedBoundary(
        gateEnd.positionBeforeSeriesMove or gateEnd.observedPosition,
        gateEnd.point.position,
        segments[nextGateIndex].start,
        startX - endX,
        startZ - endZ
    ) then
        return "next", nextGateIndex
    end
    return nil
end

function MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or entry.fenceSegments or {}

    local fenceData, fenceDataError = getFenceData(resolvedXmlFilename, definition.i3dMappings)
    if fenceData == nil then
        return false, fenceDataError
    end

    local points = options.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    MPTFencePreview.sanitizeSeriesTransforms(entry, options.auxiliary)
    MPTFencePreview.resetControlPointTilts(entry, options.auxiliary)
    MPTFencePreview.resetGateTilts(entry, options.auxiliary)
    MPTFencePreview.resetLockedControlPoints(entry, wrapper, options.auxiliary)
    local stagedSegments = {}
    for segmentIndex, segment in ipairs(segments) do
        stagedSegments[segmentIndex] = {
            id = segment.id,
            start = segment.start,
            ["end"] = segment["end"]
        }
    end

    local movedPointPositions = nil
    if options.movedPoints ~= nil then
        movedPointPositions = {}
        for _, moved in ipairs(options.movedPoints) do
            movedPointPositions[moved.point] = moved.observedPosition
            if moved.point.gateSegmentIndex ~= nil then
                local partner = points ~= nil and points[moved.point.gatePartnerPointIndex] or nil
                if partner ~= nil and movedPointPositions[partner] == nil then
                    movedPointPositions[partner] = getObservedPointPosition(partner)
                end
            end
        end
    end
    local changedPoints = {}
    local warnings = {}
    local gateGroups = {}
    for _, point in ipairs(points or {}) do
        if (options.seriesIndex == nil or point.seriesIndex == options.seriesIndex)
            and (movedPointPositions == nil or movedPointPositions[point] ~= nil)
            and point.editable and point.node ~= nil and entityExists(point.node) then
            local position = movedPointPositions ~= nil
                and movedPointPositions[point]
                or getObservedPointPosition(point)
            if point.gateSegmentIndex ~= nil then
                gateGroups[point.gateSegmentIndex] = gateGroups[point.gateSegmentIndex] or {}
                table.insert(gateGroups[point.gateSegmentIndex], {point = point, observedPosition = position})
            elseif not positionsMatch(position, point.position) then
                table.insert(changedPoints, {point = point, position = position})
            end
        end
    end

    local function refreshGatePointPositions(gatePoints)
        local changed = false
        for _, gatePoint in ipairs(gatePoints) do
            local point = gatePoint.point
            gatePoint.observedPosition = getObservedPointPosition(point)
            gatePoint.positionBeforeSeriesMove = nil
            local series = points.segmentSeries and points.segmentSeries[point.gateSegmentIndex]
            local seriesNode = series and series.node
            if seriesNode ~= nil and seriesNode ~= 0 and entityExists(seriesNode) then
                local expectedX, expectedY, expectedZ = getSeriesExpectedTranslation(seriesNode)
                local expectedYaw = getSeriesExpectedRotationY(seriesNode)
                local x, y, z = getTranslation(seriesNode)
                local _, yaw = getRotation(seriesNode)
                if not vectorMatchesTolerance(x, y, z, expectedX, expectedY, expectedZ, 0.0001)
                    or math.abs(normalizeAngleRadians(yaw - expectedYaw)) >= 0.0001 then
                    local anchorX, anchorY, anchorZ = localToWorld(wrapper, expectedX, expectedY, expectedZ)
                    local anchorYaw = getNodeYaw(wrapper) + expectedYaw
                    local scenePosition = getUserAttribute(point.node, "mptFenceScenePosition")
                    local sceneX, sceneY, sceneZ = toWrapperLocalPosition(scenePosition, anchorX, anchorY, anchorZ, anchorYaw)
                    -- A shared control can represent a slightly offset panel endpoint.
                    -- Rotate the actual gate sides in double precision, just as for a stall move.
                    local gate = segments[point.gateSegmentIndex]
                    local endpoint = point.afterSegmentIndex == point.gateSegmentIndex and gate.start or gate["end"]
                    local modelX, modelY, modelZ = toWrapperLocalPosition(endpoint, anchorX, anchorY, anchorZ, anchorYaw)
                    if sceneX ~= nil and modelX ~= nil then
                        -- Preserve the XML endpoint and add only the gate's motion relative to its series.
                        local observedX, observedY, observedZ = worldToLocal(seriesNode, getWorldTranslation(point.node))
                        -- The GE world/local round trip can introduce tenths of a millimetre.
                        -- Use the same movement threshold as getMovedScenePoints.
                        if not vectorMatches(observedX, observedY, observedZ, sceneX, sceneY, sceneZ) then
                            modelX = modelX + observedX - sceneX
                            modelY = modelY + observedY - sceneY
                            modelZ = modelZ + observedZ - sceneZ
                        end
                        gatePoint.positionBeforeSeriesMove = formatPreciseVector(
                            toWorldPosition(modelX, modelY, modelZ, anchorX, anchorY, anchorZ, anchorYaw)
                        )
                        local sx, sy, sz = getWorldTranslation(seriesNode)
                        gatePoint.observedPosition = formatPreciseVector(
                            toWorldPosition(modelX, modelY, modelZ, sx, sy, sz, getNodeYaw(seriesNode))
                        )
                    end
                end
            end
            if not positionsMatch(gatePoint.observedPosition, gatePoint.point.position) then
                local x = M79Utils.parseVec3(gatePoint.observedPosition)
                local originalX = M79Utils.parseVec3(gatePoint.point.position)
                if x == nil or originalX == nil then
                    return nil, "A gate control point has invalid coordinates; correct the fence XML and reload XML data"
                end
                changed = true
            end
        end
        return changed, nil
    end

    for _, gatePoints in pairs(gateGroups) do
        if #gatePoints ~= 2 then
            return false, "An editable gate no longer has exactly two control points; reload the fence preview before editing it"
        end
        if gatePoints[1].point.gatePartnerPointIndex ~= gatePoints[2].point.index
            or gatePoints[2].point.gatePartnerPointIndex ~= gatePoints[1].point.index then
            return false, "The gate control-point pairing is inconsistent; reload the fence preview before editing it"
        end
        local gateNode = getParent(gatePoints[1].point.node)
        if gateNode == nil or gateNode == 0 or not M79Utils.toBool(getUserAttribute(gateNode, "mptFenceGateControl")) then
            return false, "The editable gate has no complete gate transform; reload the fence preview and select the complete gate unit"
        end
        local gateSx, gateSy, gateSz = getScale(gateNode)
        if not vectorMatches(gateSx, gateSy, gateSz, 1, 1, 1) then
            if not MPTFencePreview.resetGateTransform(gateNode, nil, true) then
                return false, "A gate scale change could not be reset; reload the fence preview"
            end
            table.insert(warnings, "Blocked gate scale change was reset")
        end
        local gateUpX, gateUpY, gateUpZ = localDirectionToWorld(gateNode, 0, 1, 0)
        if math.abs(gateUpX) >= 0.001 or math.abs(gateUpY - 1) >= 0.001 or math.abs(gateUpZ) >= 0.001 then
            return false, "A gate may only be rotated around the Y axis; reset its X/Z rotation or reload the fence preview"
        end
        local gateChanged, gatePositionError = refreshGatePointPositions(gatePoints)
        if gateChanged == nil then return false, gatePositionError end
        if gateChanged then
            local first = gatePoints[1]
            local second = gatePoints[2]
            local firstX, firstY, firstZ = M79Utils.parseVec3(first.observedPosition)
            local secondX, secondY, secondZ = M79Utils.parseVec3(second.observedPosition)
            local gate = segments[first.point.gateSegmentIndex]
            local originalFirstX, originalFirstY, originalFirstZ = M79Utils.parseVec3(gate.start)
            local originalSecondX, originalSecondY, originalSecondZ = M79Utils.parseVec3(gate["end"])
            local currentLength = math.sqrt((secondX-firstX)^2 + (secondY-firstY)^2 + (secondZ-firstZ)^2)
            local originalLength = math.sqrt((originalSecondX-originalFirstX)^2 + (originalSecondY-originalFirstY)^2 + (originalSecondZ-originalFirstZ)^2)
            if math.abs(currentLength - originalLength) >= 0.002 then
                if not MPTFencePreview.resetGateTransform(gateNode, gatePoints, true) then
                    return false, "A gate width change could not be reset; reload the fence preview"
                end
                table.insert(warnings, "Blocked gate width change was reset")
                gateChanged, gatePositionError = refreshGatePointPositions(gatePoints)
                if gateChanged == nil then return false, gatePositionError end
            end
            local crossingDirection, crossedGateSegmentIndex = MPTFencePreview.getAdjacentGateCrossing(
                points,
                first.point.gateSegmentIndex,
                gatePoints,
                segments,
                fenceData
            )
            if gateChanged and crossingDirection ~= nil then
                if not MPTFencePreview.resetGateTransform(gateNode, gatePoints, false) then
                    return false, "A gate crossing could not be reset; reload the fence preview"
                end
                table.insert(warnings, string.format(
                    "Blocked crossing over adjacent gate segment %d; the complete gate was reset to its last valid position",
                    crossedGateSegmentIndex
                ))
                warnings.crossingWarning = warnings[#warnings]
                gateChanged, gatePositionError = refreshGatePointPositions(gatePoints)
                if gateChanged == nil then return false, gatePositionError end
            end
            if gateChanged then
                table.insert(changedPoints, {point = first.point, position = first.observedPosition})
                table.insert(changedPoints, {point = second.point, position = second.observedPosition})
            end
        end
    end

    if #changedPoints == 0 then
        local rebuilt, rebuildResult = MPTFencePreview.rebuildFromModel(entry, wrapper, resolvedXmlFilename, definition, options)
        if not rebuilt then
            return false, rebuildResult
        end
        for _, warning in ipairs(rebuildResult or {}) do table.insert(warnings, warning) end
        return true, warnings, 0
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

    -- Bake the selected series transform into its XML-side positions. Series
    -- roots return to their neutral local transform while unrelated series
    -- retain their staged coordinates unchanged.
    resetSeriesTransforms(points, options.seriesIndex)

    local selectedGateSegment = options.selectionNode ~= nil
        and options.selectionNode ~= 0
        and entityExists(options.selectionNode)
        and getUserAttribute(options.selectionNode, "mptFenceGateSegment")
        or nil

    for segmentIndex, stagedSegment in ipairs(stagedSegments) do
        segments[segmentIndex].start = stagedSegment.start
        segments[segmentIndex]["end"] = stagedSegment["end"]
    end
    local previewJoinPoints = {}
    for _, changed in ipairs(changedPoints) do
        changed.point.position = changed.position
        if movedPointPositions ~= nil and movedPointPositions[changed.point] ~= nil
            and (changed.point.gateSegmentIndex == nil
                or changed.point.gateSeriesBoundary
                or changed.point.gateRecoveryBoundary) then
            changed.point.seriesJoinPending = not positionsMatch(changed.position, changed.point.xmlPosition)
        end
        table.insert(previewJoinPoints, changed.point)
        setUserAttribute(changed.point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, changed.position)
        setUserAttribute(changed.point.node, "mptFenceSeriesJoinPending", UserAttributeType.BOOLEAN, changed.point.seriesJoinPending == true)
    end

    -- Apply the same bounded join decision during the automatic preview update
    -- that is used again during save. This makes the snap visible immediately
    -- without writing XML and keeps unrelated existing gaps untouched.
    local ambiguousPoints = {}
    options.joinedLinks = options.openedSeriesBreaks ~= nil and {} or nil
    local previewJoinedCount = MPTFencePreview.preparePendingSeriesJoins(
        entry,
        options.auxiliary,
        previewJoinPoints,
        ambiguousPoints,
        options.joinedLinks
    )
    local placeableJoinCount = 0
    if not options.deferPlaceableJoins then
        local previewPlaceableMerges = MPTFencePreview.preparePendingFencePlaceableJoins(
            toolkit,
            {{entry = entry, auxiliary = options.auxiliary, points = previewJoinPoints}},
            ambiguousPoints
        )
        if #previewPlaceableMerges > 0 then
            table.insert(warnings, string.format(
                "Prepared automatic merge of %d matching fence placeable(s) when the fence is saved",
                #previewPlaceableMerges
            ))
        end
        local warning = MPTFencePreview.joinWarning(ambiguousPoints)
        if warning then table.insert(warnings, warning) end
        placeableJoinCount = #previewPlaceableMerges
    end
    local adjacentGateFills, adjacentGateFillError, adjacentGateRemovals = MPTFencePreview.preparePendingAdjacentGateFills(
        entry,
        options.auxiliary,
        previewJoinPoints,
        resolvedXmlFilename,
        fenceData
    )
    if adjacentGateFills == nil then return false, adjacentGateFillError end
    if #adjacentGateFills > 0 then
        table.insert(warnings, string.format(
            "Prepared %d normal fence segment(s) to fill newly separated adjacent gates when the fence is saved",
            #adjacentGateFills
        ))
    end
    if #(adjacentGateRemovals or {}) > 0 then
        table.insert(warnings, string.format(
            "Prepared removal of %d collapsed normal fence segment(s) between adjacent gates when the fence is saved",
            #adjacentGateRemovals
        ))
    end
    local totalPreviewJoinedCount = previewJoinedCount + placeableJoinCount

    local previewAnchor = getFenceAnchor(segments, getTerrainNode(), options.auxiliary, nil, points)
    if previewAnchor == nil then
        return false, "Fence preview anchor could not be calculated"
    end
    positionFenceSeriesRoots(wrapper, points, segments, fenceData, options.auxiliary, previewAnchor)
    local geometryTopology = #adjacentGateFills > 0
        and buildStagedGeometryTopology(segments, fenceData, entry.runtimeKey, points)
        or points
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings, previewAnchor, geometryTopology) then
        return false, "Fence geometry could not be rebuilt"
    end
    points.stagedGeometrySignature = geometryTopology == points and getSegmentGeometrySignature(segments) or nil
    if geometryTopology ~= points then attachGateControlPoints(wrapper, points) end
    setWorldTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
    setWrapperYaw(wrapper, previewAnchor.rotationY, options.auxiliary)
    setWrapperOriginalTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
    setWrapperOriginalRotation(wrapper, 0, previewAnchor.rotationY, 0)
    if options.auxiliary then
        -- This reanchor changes the transform relative to the stall as well.
        captureWrapperLocalTransform(wrapper)
    end
    local terrainNode = getTerrainNode()
    for _, point in ipairs(points or {}) do
        if point.node ~= nil and entityExists(point.node) then
            local x, y, z = M79Utils.parseVec3(point.position)
            local sceneY = options.auxiliary and point.gateSegmentIndex == nil
                and resolveTerrainHeight(terrainNode, x, z, y)
                or y
            local scenePosition = string.format("%.9f %.9f %.9f", x, sceneY, z)
            local localX, localY, localZ = toWrapperLocalPosition(
                scenePosition,
                previewAnchor.x,
                previewAnchor.y,
                previewAnchor.z,
                previewAnchor.rotationY
            )
            local seriesNode = point.seriesNode
            if point.gateSegmentIndex == nil and seriesNode ~= nil and entityExists(seriesNode) then
                localX, localY, localZ = wrapperLocalToSeriesLocal(localX, localY, localZ, seriesNode)
            end
            if point.gateSegmentIndex ~= nil then
                setWorldTranslation(point.node, x, sceneY, z)
                local pointLocalX, pointLocalY, pointLocalZ = getTranslation(point.node)
                setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(pointLocalX, pointLocalY, pointLocalZ))
            else
                setTranslation(point.node, localX, localY, localZ)
                setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
            end
            local pole = getChild(point.node, "pole")
            if pole ~= nil and pole ~= 0 then
                local terrainY = options.auxiliary and point.gateSegmentIndex == nil
                    and sceneY
                    or resolveTerrainHeight(terrainNode, x, z, y)
                setTranslation(pole, 0, terrainY - sceneY, 0)
            end
            setPointScenePosition(point.node, x, sceneY, z)
            if point.gateSegmentIndex == nil then
                local pointParentRotationY = previewAnchor.rotationY
                if seriesNode ~= nil and entityExists(seriesNode) then
                    pointParentRotationY = pointParentRotationY + getSeriesExpectedRotationY(seriesNode)
                end
                MPTFencePreview.applyControlPointRotation(point.node, point, segments, fenceData, pointParentRotationY)
            end
        end
    end
    local selectionNode = options.selectionNode
    if selectedGateSegment ~= nil then
        local gateSeries = points.segmentSeries[selectedGateSegment]
        local gateParent = gateSeries ~= nil and gateSeries.node or wrapper
        selectionNode = getChild(gateParent, string.format("gate_%03d", selectedGateSegment))
    end
    if selectionNode ~= nil and selectionNode ~= 0 and entityExists(selectionNode)
        and (getNumSelected() ~= 1 or getSelection(0) ~= selectionNode) then
        M79Utils.selectAndRefresh(selectionNode)
    end
    refreshViewport(true)
    return true, warnings, #changedPoints, totalPreviewJoinedCount, #adjacentGateFills, #(adjacentGateRemovals or {})
end

function MPTFencePreview.updateSelectedPoint(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local selectedNode = getNumSelected() == 1 and getSelection(0) or nil
    if selectedNode == nil or selectedNode == 0 or not M79Utils.toBool(getUserAttribute(selectedNode, "mptFencePoint")) then
        return false, "Select one fence control point in the Scenegraph or toolkit tree"
    end
    if MPTPreviewManager.getPreviewAttribute(selectedNode, "runtimeKey") ~= (options.runtimeKey or entry.runtimeKey) then
        return false, "The selected fence point belongs to a different fence"
    end
    local points = options.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local pointIndex = tonumber(getUserAttribute(selectedNode, "mptFencePointIndex"))
    local selectedPoint = pointIndex ~= nil and points ~= nil and points[pointIndex] or nil
    if selectedPoint == nil or selectedPoint.node ~= selectedNode then
        return false, "The selected fence point no longer matches the loaded preview"
    end
    options.selectionNode = selectedNode
    options.movedPoints = {
        {
            point = selectedPoint,
            observedPosition = getObservedPointPosition(selectedPoint)
        }
    }
    return MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
end

function MPTFencePreview.restoreControlPoints(entry, wrapper, auxiliary)
    if entry == nil or wrapper == nil or wrapper == 0 then
        return {}
    end
    captureWrapperTransform(wrapper, auxiliary)
    local points = {}
    local series = {}
    local seriesByIndex = {}
    local function visit(node)
        if M79Utils.toBool(getUserAttribute(node, "mptFenceSeries")) then
            local seriesIndex = getUserAttribute(node, "mptFenceSeriesIndex")
            if seriesIndex ~= nil then
                local seriesEntry = {
                    index = seriesIndex,
                    name = getName(node),
                    key = getUserAttribute(node, "mptFenceSeriesKey") or tostring(seriesIndex),
                    closed = M79Utils.toBool(getUserAttribute(node, "mptFenceSeriesClosed")),
                    segmentIndices = {},
                    points = {},
                    node = node
                }
                seriesByIndex[seriesIndex] = seriesEntry
                series[seriesIndex] = seriesEntry
            end
        end
        if M79Utils.toBool(getUserAttribute(node, "mptFencePoint")) then
            local pointIndex = getUserAttribute(node, "mptFencePointIndex")
            local pointName = getName(node)
            local pointKind = pointName:match("_([^_]+)$")
            local originalPosition = getUserAttribute(node, "mptFenceOriginalPosition")
            if string.isNilOrWhitespace(originalPosition) then
                local worldX, worldY, worldZ = getWorldTranslation(node)
                originalPosition = M79Utils.fmtPos(worldX, worldY, worldZ)
            end
            local xmlPosition = getUserAttribute(node, "mptFenceXmlPosition")
            if string.isNilOrWhitespace(xmlPosition) then
                xmlPosition = originalPosition
            end
            points[pointIndex] = {
                index = pointIndex,
                name = pointName,
                kind = pointKind,
                isGatePoint = pointName:sub(1, 10) == "gatePoint_",
                position = originalPosition,
                xmlPosition = xmlPosition,
                beforeXmlPosition = getUserAttribute(node, "mptFenceBeforeXmlPosition") or xmlPosition,
                afterXmlPosition = getUserAttribute(node, "mptFenceAfterXmlPosition") or xmlPosition,
                beforeSegmentIndex = getUserAttribute(node, "mptFenceSegmentBefore"),
                afterSegmentIndex = getUserAttribute(node, "mptFenceSegmentAfter"),
                gateSegmentIndex = getUserAttribute(node, "mptFenceGateSegment"),
                gatePartnerPointIndex = getUserAttribute(node, "mptFenceGatePartnerPoint"),
                editable = M79Utils.toBool(getUserAttribute(node, "mptFencePointEditable")),
                wholeFenceMovePending = M79Utils.toBool(getUserAttribute(node, "mptFenceWholeMovePending")),
                seriesJoinPending = M79Utils.toBool(getUserAttribute(node, "mptFenceSeriesJoinPending")),
                gateSeriesBoundary = M79Utils.toBool(getUserAttribute(node, "mptFenceGateSeriesBoundary")),
                gateRecoveryBoundary = M79Utils.toBool(getUserAttribute(node, "mptFenceGateRecoveryBoundary")),
                runtimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey"),
                seriesIndex = getUserAttribute(node, "mptFenceSeriesIndex"),
                node = node
            }
            local seriesEntry = seriesByIndex[points[pointIndex].seriesIndex]
            if seriesEntry ~= nil then
                points[pointIndex].seriesNode = seriesEntry.node
                table.insert(seriesEntry.points, points[pointIndex])
            end
            if points[pointIndex].isGatePoint and points[pointIndex].gateSegmentIndex == nil then
                points[pointIndex].editable = false
                setUserAttribute(node, "mptFencePointEditable", UserAttributeType.BOOLEAN, false)
            end
            if string.isNilOrWhitespace(getUserAttribute(node, "mptFenceExpectedRotation")) then
                local rx, ry, rz = getRotation(node)
                setUserAttribute(node, "mptFenceExpectedRotation", UserAttributeType.STRING, M79Utils.fmtPos(rx, ry, rz))
            end
            if string.isNilOrWhitespace(getUserAttribute(node, "mptFenceExpectedTranslation")) then
                local x, y, z = getTranslation(node)
                setUserAttribute(node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(x, y, z))
            end
        end
        for childIndex = 0, getNumOfChildren(node) - 1 do
            visit(getChildAt(node, childIndex))
        end
    end
    visit(wrapper)
    local segmentSeries = {}
    for _, point in ipairs(points) do
        local seriesEntry = seriesByIndex[point.seriesIndex]
        if seriesEntry ~= nil then
            local adjacentSegments = {}
            if point.beforeSegmentIndex ~= nil then table.insert(adjacentSegments, point.beforeSegmentIndex) end
            if point.afterSegmentIndex ~= nil then table.insert(adjacentSegments, point.afterSegmentIndex) end
            for _, segmentIndex in ipairs(adjacentSegments) do
                if segmentIndex ~= nil and segmentSeries[segmentIndex] == nil then
                    segmentSeries[segmentIndex] = seriesEntry
                    table.insert(seriesEntry.segmentIndices, segmentIndex)
                end
            end
        end
    end
    points.series = series
    points.segmentSeries = segmentSeries
    if auxiliary then
        entry.husbandryFenceControlPoints = points
    else
        entry.fenceControlPoints = points
    end
    return points
end

local function gateXmlPosition(point, auxiliary)
    if auxiliary and point.gateSegmentIndex ~= nil
        and (point.wholeFenceMovePending or not positionsMatch(point.position, point.xmlPosition, 1e-9)) then
        if point.beforeSegmentIndex == point.gateSegmentIndex then
            return point.beforeXmlPosition or point.xmlPosition
        end
        return point.afterXmlPosition or point.xmlPosition
    end
    return point.xmlPosition
end

function MPTFencePreview.getPendingXmlPoints(entry, auxiliary)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    local pending = {}
    for _, point in ipairs(points or {}) do
        -- A pivot near one gate end can move it by less than a millimetre.
        -- Dropping only that end would change the saved length.
        local rigidGate = auxiliary and point.gateSegmentIndex ~= nil
        if (point.editable or point.wholeFenceMovePending)
            and not positionsMatch(point.position, gateXmlPosition(point, auxiliary), rigidGate and 1e-9 or nil) then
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
            if point.gateSegmentIndex ~= nil then
                local observedPosition = getObservedPointPosition(point)
                if not positionsMatch(observedPosition, point.position) then
                    table.insert(moved, {point = point, observedPosition = observedPosition})
                end
            else
            local pointParent = getParent(point.node)
            local seriesNode = point.seriesNode
            if seriesNode == nil and pointParent ~= nil
                and M79Utils.toBool(getUserAttribute(pointParent, "mptFenceSeries")) then
                seriesNode = pointParent
            end
            local seriesMoved = false
            if seriesNode ~= nil and seriesNode ~= 0 and entityExists(seriesNode) then
                local seriesX, seriesY, seriesZ = getTranslation(seriesNode)
                local seriesRx, seriesRy, seriesRz = getRotation(seriesNode)
                local expectedSeriesX, expectedSeriesY, expectedSeriesZ = M79Utils.parseVec3(
                    getUserAttribute(seriesNode, "mptFenceExpectedTranslation")
                )
                local expectedSeriesRx, expectedSeriesRy, expectedSeriesRz = M79Utils.parseVec3(
                    getUserAttribute(seriesNode, "mptFenceExpectedRotation")
                )
                local translationChanged = not vectorMatchesTolerance(
                        seriesX, seriesY, seriesZ,
                        expectedSeriesX or 0, expectedSeriesY or 0, expectedSeriesZ or 0,
                        0.002
                    )
                local rotationChanged = math.abs(seriesRx - (expectedSeriesRx or 0)) >= 0.002
                    or math.abs(normalizeAngleRadians(seriesRy - (expectedSeriesRy or 0))) >= 0.002
                    or math.abs(seriesRz - (expectedSeriesRz or 0)) >= 0.002
                seriesMoved = translationChanged or rotationChanged
            end
            local expectedX, expectedY, expectedZ = M79Utils.parseVec3(
                getUserAttribute(point.node, "mptFenceExpectedTranslation")
            )
            local x, y, z = getTranslation(point.node)
            if expectedX == nil then
                local wrapper = seriesNode ~= nil and getParent(seriesNode) or pointParent
                local originalX, originalY, originalZ = getWrapperOriginalTranslation(wrapper)
                expectedX, expectedY, expectedZ = toWrapperLocalPosition(
                    point.position,
                    originalX,
                    originalY,
                    originalZ,
                    getWrapperOriginalYaw(wrapper)
                )
                if expectedX ~= nil then
                    setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(expectedX, expectedY, expectedZ))
                end
            end
            if seriesMoved or expectedX ~= nil
                and not vectorMatchesTolerance(x, y, z, expectedX, expectedY, expectedZ, 0.002) then
                local observedPosition = getObservedPointPosition(point)
                if not positionsMatch(observedPosition, point.position) then
                    table.insert(moved, {
                        point = point,
                        observedPosition = observedPosition
                    })
                end
            end
            end
        end
    end
    return moved
end

function MPTFencePreview.validatePendingGateTranslations(entry, auxiliary, pendingPoints)
    local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
    for _, point in ipairs(pendingPoints or {}) do
        if point.gateSegmentIndex ~= nil then
            local partner = points ~= nil and points[point.gatePartnerPointIndex] or nil
            if partner == nil
                or partner.gateSegmentIndex ~= point.gateSegmentIndex
                or partner.gatePartnerPointIndex ~= point.index then
                return false, "A moved gate has no valid partner control point; reload the fence preview and select the complete gate unit"
            end
            local x, y, z = M79Utils.parseVec3(point.position)
            local xmlX, xmlY, xmlZ = M79Utils.parseVec3(gateXmlPosition(point, auxiliary))
            local partnerX, partnerY, partnerZ = M79Utils.parseVec3(partner.position)
            local partnerXmlX, partnerXmlY, partnerXmlZ = M79Utils.parseVec3(gateXmlPosition(partner, auxiliary))
            if x == nil or xmlX == nil or partnerX == nil or partnerXmlX == nil then
                return false, "A gate control point has invalid coordinates; correct the fence XML and reload XML data"
            end
            local wholeFenceTransform = point.wholeFenceMovePending and partner.wholeFenceMovePending
            if wholeFenceTransform then
                local currentDx, currentDy, currentDz = partnerX - x, partnerY - y, partnerZ - z
                local xmlDx, xmlDy, xmlDz = partnerXmlX - xmlX, partnerXmlY - xmlY, partnerXmlZ - xmlZ
                local currentLength = math.sqrt(currentDx * currentDx + currentDy * currentDy + currentDz * currentDz)
                local xmlLength = math.sqrt(xmlDx * xmlDx + xmlDy * xmlDy + xmlDz * xmlDz)
                if math.abs(currentLength - xmlLength) >= 0.002 then
                    return false, "A complete fence transform changed a gate width; reset the transform or reload the fence preview"
                end
            else
                local currentLength = math.sqrt((partnerX-x)^2 + (partnerY-y)^2 + (partnerZ-z)^2)
                local xmlLength = math.sqrt((partnerXmlX-xmlX)^2 + (partnerXmlY-xmlY)^2 + (partnerXmlZ-xmlZ)^2)
                if math.abs(currentLength - xmlLength) >= 0.002 then
                    return false, "A moved or rotated gate must retain its width; move or rotate the complete gate unit instead"
                end
            end
        end
    end
    return true
end

function MPTFencePreview.markPointsSaved(points)
    for _, point in ipairs(points or {}) do
        point.xmlPosition = point.position
        if point.beforeSegmentIndex ~= nil then point.beforeXmlPosition = point.position end
        if point.afterSegmentIndex ~= nil then point.afterXmlPosition = point.position end
        point.wholeFenceMovePending = false
        point.seriesJoinPending = false
        point.fencePlaceableJoinPending = false
        if point.node ~= nil and entityExists(point.node) then
            setUserAttribute(point.node, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
            if point.beforeSegmentIndex ~= nil then
                setUserAttribute(point.node, "mptFenceBeforeXmlPosition", UserAttributeType.STRING, point.beforeXmlPosition)
            end
            if point.afterSegmentIndex ~= nil then
                setUserAttribute(point.node, "mptFenceAfterXmlPosition", UserAttributeType.STRING, point.afterXmlPosition)
            end
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, false)
            setUserAttribute(point.node, "mptFenceSeriesJoinPending", UserAttributeType.BOOLEAN, false)
            setUserAttribute(point.node, "mptFencePlaceableJoinPending", UserAttributeType.BOOLEAN, false)
        end
    end
end
