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
                    nodePath = resolveFenceNodePath(nodeName, i3dMappings),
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
                    local nodePath = resolveFenceNodePath(nodeName, i3dMappings)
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
                    local nodePath = resolveFenceNodePath(nodeName, i3dMappings)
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

MPTFencePreview.readFenceData = readFenceData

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

local function topologyVectorsMatch(ax, ay, az, bx, by, bz)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.01
        and math.abs(ay - by) < 0.01
        and math.abs(az - bz) < 0.01
end

local function topologyPositionsMatch(a, b)
    local ax, ay, az = M79Utils.parseVec3(a)
    local bx, by, bz = M79Utils.parseVec3(b)
    return topologyVectorsMatch(ax, ay, az, bx, by, bz)
end

local function vectorMatches(ax, ay, az, bx, by, bz)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.001
        and math.abs(ay - by) < 0.001
        and math.abs(az - bz) < 0.001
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
    if isBlank(getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation")) then
        local localX, localY, localZ = getTranslation(wrapper)
        local localRx, localRy, localRz = getRotation(wrapper)
        setUserAttribute(wrapper, "mptFenceOriginalLocalTranslation", UserAttributeType.STRING, formatPreciseVector(localX, localY, localZ))
        setUserAttribute(wrapper, "mptFenceOriginalLocalRotation", UserAttributeType.STRING, formatPreciseVector(localRx, localRy, localRz))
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
    setUserAttribute(wrapper, "mptFenceOriginalTranslation", UserAttributeType.STRING, formatPreciseVector(x, y, z))
end

local function setWrapperOriginalRotation(wrapper, x, y, z)
    setUserAttribute(wrapper, "mptFenceOriginalRotation", UserAttributeType.STRING, formatPreciseVector(x, y, z))
    setUserAttribute(wrapper, "mptFenceOriginalYaw", UserAttributeType.FLOAT, y)
end

local function getFenceAnchor(segments, terrainNode, alignToTerrain, sampler)
    local firstSegment = segments ~= nil and segments[1] or nil
    if firstSegment == nil then
        return nil
    end
    local x, y, z = M79Utils.parseVec3(firstSegment.start)
    local endX, _, endZ = M79Utils.parseVec3(firstSegment["end"])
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

local function setPointScenePosition(pointNode, x, y, z)
    setUserAttribute(pointNode, "mptFenceScenePosition", UserAttributeType.STRING, formatPreciseVector(x, y, z))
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

function MPTFencePreview.sanitizeWrapperTransform(wrapper, auxiliary)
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
        local localRx, localRy, localRz = getRotation(wrapper)
        local localTranslationChanged = originalLocalX ~= nil and not vectorMatches(localX, localY, localZ, originalLocalX, originalLocalY, originalLocalZ)
        local localRotationChanged = originalLocalRx ~= nil and not vectorMatches(localRx, localRy, localRz, originalLocalRx, originalLocalRy, originalLocalRz)
        local wrapperReset = localTranslationChanged or localRotationChanged or scaleChanged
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

function MPTFencePreview.getWholeFenceMove(wrapper, auxiliary, segmentChainValid)
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return nil, nil
    end
    captureWrapperTransform(wrapper, auxiliary)
    MPTFencePreview.sanitizeWrapperTransform(wrapper, auxiliary)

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
        return nil, "A complete fence may be translated and rotated; scale must remain unchanged"
    end
    if math.abs(upX) >= 0.001 or math.abs(upY - 1) >= 0.001 or math.abs(upZ) >= 0.001 then
        return nil, "A complete fence may only be rotated around the Y axis"
    end
    if segmentChainValid == false then
        setWorldTranslation(wrapper, originalX, originalY, originalZ)
        setWorldRotation(wrapper, originalRx, originalRy, originalRz)
        setScale(wrapper, originalSx, originalSy, originalSz)
        refreshViewport(true)
        return nil, "The complete fence cannot be moved because its segment coordinates are invalid"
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

local function buildControlPoints(segments, fenceData, runtimeKey, options)
    options = options or {}
    local allowOpenEnds = options.allowOpenEnds == true
    local allowGatePoints = options.allowGatePoints == true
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
            beforeXmlPosition = beforeIndex ~= nil and segments[beforeIndex]["end"] or nil,
            afterXmlPosition = afterIndex ~= nil and segments[afterIndex].start or nil,
            beforeSegmentIndex = beforeIndex,
            afterSegmentIndex = afterIndex,
            editable = editable == true,
            runtimeKey = runtimeKey
        })
    end

    -- Build one topology node per spatial endpoint cluster. XML segment order
    -- is not a topology guarantee: manually authored fences may place the two
    -- sides of one joint hundreds of segment elements apart.
    local clusters = {}
    local clustersByBucket = {}
    local segmentClusters = {}
    local function getBucketKey(bucketX, bucketY, bucketZ)
        return string.format("%d:%d:%d", bucketX, bucketY, bucketZ)
    end
    local function getCluster(value)
        local x, y, z = M79Utils.parseVec3(value)
        if x ~= nil then
            local bucketX = math.floor(x / 0.01)
            local bucketY = math.floor(y / 0.01)
            local bucketZ = math.floor(z / 0.01)
            for offsetX = -1, 1 do
                for offsetY = -1, 1 do
                    for offsetZ = -1, 1 do
                        local key = getBucketKey(bucketX + offsetX, bucketY + offsetY, bucketZ + offsetZ)
                        for _, cluster in ipairs(clustersByBucket[key] or {}) do
                            if topologyVectorsMatch(cluster.x, cluster.y, cluster.z, x, y, z) then
                                return cluster
                            end
                        end
                    end
                end
            end
        end
        local cluster = {
            value = value,
            valid = x ~= nil,
            x = x,
            y = y,
            z = z,
            uses = {}
        }
        table.insert(clusters, cluster)
        if x ~= nil then
            local key = getBucketKey(math.floor(x / 0.01), math.floor(y / 0.01), math.floor(z / 0.01))
            clustersByBucket[key] = clustersByBucket[key] or {}
            table.insert(clustersByBucket[key], cluster)
        end
        return cluster
    end
    for segmentIndex, segment in ipairs(segments) do
        segmentClusters[segmentIndex] = {}
        for _, side in ipairs({"start", "end"}) do
            local value = side == "start" and segment.start or segment["end"]
            local cluster = getCluster(value)
            segmentClusters[segmentIndex][side] = cluster
            table.insert(cluster.uses, {
                segmentIndex = segmentIndex,
                side = side,
                value = value,
                data = fenceData[segment.id]
            })
        end
    end

    -- Sort only the cached topology view. Each disconnected run starts at its
    -- directional start when possible, so large gaps remain separate runs.
    -- Segment indices continue to reference the unchanged XML order.
    local orderedClusters = {}
    local visitedClusters = {}
    local visitedSegments = {}
    local function appendRun(firstCluster)
        local cluster = firstCluster
        while cluster ~= nil and not visitedClusters[cluster] do
            visitedClusters[cluster] = true
            table.insert(orderedClusters, cluster)
            local nextCluster = nil
            for _, use in ipairs(cluster.uses) do
                if not visitedSegments[use.segmentIndex] then
                    visitedSegments[use.segmentIndex] = true
                    local pair = segmentClusters[use.segmentIndex]
                    nextCluster = use.side == "start" and pair["end"] or pair.start
                    break
                end
            end
            cluster = nextCluster
        end
    end
    for _, cluster in ipairs(clusters) do
        if #cluster.uses == 1 and cluster.uses[1].side == "start" then appendRun(cluster) end
    end
    for _, cluster in ipairs(clusters) do
        if #cluster.uses == 1 then appendRun(cluster) end
    end
    for _, cluster in ipairs(clusters) do appendRun(cluster) end

    for _, cluster in ipairs(orderedClusters) do
        local startUse = nil
        local endUse = nil
        for _, use in ipairs(cluster.uses) do
            if use.side == "start" then startUse = startUse or use else endUse = endUse or use end
        end
        if cluster.valid and #cluster.uses == 1 then
            local use = cluster.uses[1]
            local isGatePoint = use.data ~= nil and use.data.class == "FenceGate"
            local editable = use.data ~= nil
                and (isGatePoint and allowGatePoints or not isGatePoint and allowOpenEnds)
            addPoint(
                editable and use.side or "locked",
                use.value,
                use.side == "end" and use.segmentIndex or nil,
                use.side == "start" and use.segmentIndex or nil,
                editable,
                isGatePoint
            )
        elseif cluster.valid and #cluster.uses == 2 and startUse ~= nil and endUse ~= nil then
            local isGatePoint = startUse.data ~= nil and startUse.data.class == "FenceGate"
                or endUse.data ~= nil and endUse.data.class == "FenceGate"
            local editable = startUse.data ~= nil
                and endUse.data ~= nil
                and (allowGatePoints or not isGatePoint)
            addPoint(
                editable and "joint" or "locked",
                cluster.value,
                endUse.segmentIndex,
                startUse.segmentIndex,
                editable,
                isGatePoint
            )
        else
            -- Branches, duplicate orientations and invalid coordinates cannot
            -- be represented by the two-sided point model. Keep every source
            -- side visible and locked instead of silently discarding it.
            for _, use in ipairs(cluster.uses) do
                local isGatePoint = use.data ~= nil and use.data.class == "FenceGate"
                addPoint(
                    "locked",
                    use.value,
                    use.side == "end" and use.segmentIndex or nil,
                    use.side == "start" and use.segmentIndex or nil,
                    false,
                    isGatePoint
                )
            end
        end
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

function MPTFencePreview.findControlPointByPosition(points, position)
    for _, point in ipairs(points or {}) do
        if topologyPositionsMatch(point.position, position) then return point end
    end
    return nil
end

local function buildPreviewControlPoints(segments, fenceData, runtimeKey)
    return buildControlPoints(segments, fenceData, runtimeKey, {
        allowOpenEnds = true,
        allowGatePoints = true
    })
end

function MPTFencePreview.stageFenceFromScene(entry, wrapper, auxiliary, includeLocked)
    if entry == nil or wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return nil, "Fence entry or preview root is missing"
    end
    if includeLocked and (auxiliary and entry.husbandryFenceSegmentChainValid == false or not auxiliary and entry.fenceSegmentChainValid == false) then
        return nil, "The complete fence cannot be moved because its segment coordinates are invalid"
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

    local stagedPoints = {}
    for _, point in ipairs(sourcePoints or {}) do
        local shouldCapture = point.editable or includeLocked
        if shouldCapture then
            if point.node == nil or point.node == 0 or not entityExists(point.node) then
                return nil, string.format("Fence point %s has no Scenegraph node", tostring(point.index))
            end
            local position = getObservedPointPosition(point)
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
            local gateNode = getChild(wrapper, string.format("gate_%03d", point.gateSegmentIndex))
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

local function createControlPointNodes(wrapper, points, segments, fenceData, definition, auxiliary)
    local markerCache = createFenceCache(definition.i3dFilename, wrapper)
    local terrainNode = getTerrainNode()
    local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
    local rotationY = getNodeYaw(wrapper)
    for _, point in ipairs(points) do
        local pointNode = createTransformGroup(point.name)
        link(wrapper, pointNode)
        local x, y, z = M79Utils.parseVec3(point.position)
        local sceneY = y
        if x ~= nil then
            if auxiliary and point.gateSegmentIndex == nil then
                sceneY = resolveTerrainHeight(terrainNode, x, z, y)
            end
            local scenePosition = string.format("%.9f %.9f %.9f", x, sceneY, z)
            local localX, localY, localZ = toWrapperLocalPosition(scenePosition, anchorX, anchorY, anchorZ, rotationY)
            setTranslation(pointNode, localX, localY, localZ)
            setUserAttribute(pointNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
            setPointScenePosition(pointNode, x, sceneY, z)
        end
        setUserAttribute(pointNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
        setUserAttribute(pointNode, "mptFencePointEditable", UserAttributeType.BOOLEAN, point.editable)
        setUserAttribute(pointNode, "mptFencePointIndex", UserAttributeType.INTEGER, point.index)
        MPTPreviewManager.setPreviewAttribute(pointNode, "runtimeKey", point.runtimeKey)
        setUserAttribute(pointNode, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
        setUserAttribute(pointNode, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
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
        MPTFencePreview.applyControlPointRotation(pointNode, point, segments, fenceData, rotationY)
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
            local localX, localY, localZ = getTranslation(point.node)
            local worldX, worldY, worldZ = getWorldTranslation(point.node)
            setUserAttribute(point.node, "mptFenceOriginalPosition", UserAttributeType.STRING, point.position)
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, point.wholeFenceMovePending)
            setUserAttribute(point.node, "mptFenceExpectedTranslation", UserAttributeType.STRING, M79Utils.fmtPos(localX, localY, localZ))
            setPointScenePosition(point.node, worldX, worldY, worldZ)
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
    for childIndex = getNumOfChildren(wrapper) - 1, 0, -1 do
        local child = getChildAt(wrapper, childIndex)
        if M79Utils.toBool(getUserAttribute(child, "mptFenceGateControl")) then
            for gateChildIndex = getNumOfChildren(child) - 1, 0, -1 do
                local gateChild = getChildAt(child, gateChildIndex)
                if M79Utils.toBool(getUserAttribute(gateChild, "mptFencePoint")) then
                    local worldX, worldY, worldZ = getWorldTranslation(gateChild)
                    local worldRx, worldRy, worldRz = getWorldRotation(gateChild)
                    link(wrapper, gateChild)
                    setWorldTranslation(gateChild, worldX, worldY, worldZ)
                    setWorldRotation(gateChild, worldRx, worldRy, worldRz)
                end
            end
            delete(child)
        end
    end
    local oldGeometry = getChild(wrapper, "fenceGeometry")
    local geometryGroup = createTransformGroup("fenceGeometry_pending")
    link(wrapper, geometryGroup)
    if anchor == nil then
        local anchorX, anchorY, anchorZ = getWorldTranslation(wrapper)
        anchor = {x = anchorX, y = anchorY, z = anchorZ, rotationY = getNodeYaw(wrapper)}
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
            local isGate = data.class == "FenceGate"
            local segmentNode = createTransformGroup(isGate and string.format("gate_%03d", segmentIndex) or string.format("segment%02d", segmentIndex))
            link(isGate and wrapper or geometryGroup, segmentNode)
            if isGate then
                setUserAttribute(segmentNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
                setUserAttribute(segmentNode, "mptFenceGateSegment", UserAttributeType.INTEGER, segmentIndex)
                MPTPreviewManager.setPreviewAttribute(segmentNode, "runtimeKey", MPTPreviewManager.getPreviewAttribute(wrapper, "runtimeKey"))
                setLockedGroup(segmentNode, true)
            end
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
    attachGateControlPoints(wrapper, nil)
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

function MPTFencePreview.rebuildFromModel(entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or (options.auxiliary and entry.husbandryFenceSegments or entry.fenceSegments) or {}
    if wrapper == nil or wrapper == 0 or not entityExists(wrapper) then
        return false, "Fence preview is not loaded"
    end
    if definition == nil or #segments == 0 then
        return false, "Fence entry has no segments"
    end
    local fenceData, fenceDataError = readFenceData(resolvedXmlFilename, definition.i3dMappings or {})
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
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings) then
        return false, "Fence geometry could not be rebuilt"
    end
    if options.rebuildControlPoints then
        removeControlPointNodes(wrapper)
        local runtimeKey = options.runtimeKey or entry.runtimeKey
        local controlPoints = buildPreviewControlPoints(segments, fenceData, runtimeKey)
        createControlPointNodes(wrapper, controlPoints, segments, fenceData, definition, options.auxiliary)
        if options.auxiliary then
            entry.husbandryFenceControlPoints = controlPoints
        else
            entry.fenceControlPoints = controlPoints
        end
    end
    if selectedGateSegment ~= nil then
        local rebuiltGate = getChild(wrapper, string.format("gate_%03d", selectedGateSegment))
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

local function transformDrawPosition(x, y, z, move)
    if move == nil then return x, y, z end
    if move.originalX == nil or move.observedX == nil
        or move.originalRotationY == nil or move.observedRotationY == nil then
        return x + move.x, y + move.y, z + move.z
    end
    local dx, dz = x - move.originalX, z - move.originalZ
    local originalCos, originalSin = math.cos(move.originalRotationY), math.sin(move.originalRotationY)
    local localX = dx * originalCos - dz * originalSin
    local localY = y - move.originalY
    local localZ = dx * originalSin + dz * originalCos
    local observedCos, observedSin = math.cos(move.observedRotationY), math.sin(move.observedRotationY)
    return move.observedX + localX * observedCos + localZ * observedSin,
        move.observedY + localY,
        move.observedZ - localX * observedSin + localZ * observedCos
end

MPTFencePreview.transformDrawPosition = transformDrawPosition

local function drawFenceSegment(segment, terrainNode, offsetX, offsetY, offsetZ, wrapperTransform)
    local sx, sy, sz = M79Utils.parseVec3(segment.start)
    local ex, ey, ez = M79Utils.parseVec3(segment["end"])
    if sx == nil or ex == nil then
        return
    end
    sx, sy, sz = sx + offsetX, sy + offsetY, sz + offsetZ
    ex, ey, ez = ex + offsetX, ey + offsetY, ez + offsetZ
    sx, sy, sz = transformDrawPosition(sx, sy, sz, wrapperTransform)
    ex, ey, ez = transformDrawPosition(ex, ey, ez, wrapperTransform)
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
        local wrapperTransform = nil
        if wrapper ~= nil and wrapper ~= 0 and entityExists(wrapper) then
            local originalX, originalY, originalZ = getWrapperOriginalTranslation(wrapper)
            local x, y, z = getWorldTranslation(wrapper)
            wrapperTransform = {
                x = x - originalX,
                y = y - originalY,
                z = z - originalZ,
                originalX = originalX,
                originalY = originalY,
                originalZ = originalZ,
                observedX = x,
                observedY = y,
                observedZ = z,
                originalRotationY = getWrapperOriginalYaw(wrapper),
                observedRotationY = getNodeYaw(wrapper)
            }
        end
        for _, segment in ipairs(segments or {}) do
            drawFenceSegment(segment, terrainNode, 0, 0, 0, wrapperTransform)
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

    local sourceGroup = options.parentNode or MPTPreviewManager.getOrCreateFenceGroup()
    if sourceGroup == nil then
        return nil, {"Could not create fence source group"}
    end
    local runtimeKey = options.runtimeKey or entry.runtimeKey
    local wrapperName = MPTPreviewManager.PREVIEW_PREFIX .. M79Utils.getPlaceableDisplayName(entry) .. (options.auxiliary and " Fence" or "")
    local wrapper = createTransformGroup(wrapperName)
    link(sourceGroup, wrapper)
    local wrapperAnchor = getFenceAnchor(segments, getTerrainNode(), options.auxiliary)
    if wrapperAnchor ~= nil then
        setWorldTranslation(wrapper, wrapperAnchor.x, wrapperAnchor.y, wrapperAnchor.z)
        setWorldRotation(wrapper, 0, wrapperAnchor.rotationY, 0)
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
    if options.auxiliary and type(excludeFromSave) == "function" then excludeFromSave(wrapper, true) end
    captureWrapperTransform(wrapper, options.auxiliary)
    setLockedGroup(wrapper, false)

    local warnings = {}
    if not rebuildGeometry(wrapper, segments, fenceData, definition, warnings) then
        delete(wrapper)
        return nil, {"Fence I3D could not be loaded: " .. tostring(definition.i3dFilename)}
    end

    local controlPoints = buildPreviewControlPoints(segments, fenceData, runtimeKey)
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
    local staged, stageError = MPTFencePreview.stageFenceFromScene(entry, wrapper, options.auxiliary, true)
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
    if selectionNode ~= nil and selectionNode ~= 0 and entityExists(selectionNode) then
        M79Utils.selectAndRefresh(selectionNode)
    end
    refreshViewport(true)
    return true, {}, #staged.points
end

function MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, resolvedXmlFilename, definition, options)
    options = options or {}
    local segments = options.segments or entry.fenceSegments or {}

    local fenceData, fenceDataError = readFenceData(resolvedXmlFilename, definition.i3dMappings or {})
    if fenceData == nil then
        return false, fenceDataError
    end

    local points = options.auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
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

    local changedPoints = {}
    local warnings = {}
    local gateGroups = {}
    for _, point in ipairs(points or {}) do
        if point.editable and point.node ~= nil and entityExists(point.node) then
            local position = getObservedPointPosition(point)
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
            gatePoint.observedPosition = getObservedPointPosition(gatePoint.point)
            if not positionsMatch(gatePoint.observedPosition, gatePoint.point.position) then
                local x = M79Utils.parseVec3(gatePoint.observedPosition)
                local originalX = M79Utils.parseVec3(gatePoint.point.position)
                if x == nil or originalX == nil then
                    return nil, "A gate control point has invalid coordinates"
                end
                changed = true
            end
        end
        return changed, nil
    end

    for _, gatePoints in pairs(gateGroups) do
        if #gatePoints ~= 2 then
            return false, "An editable gate no longer has exactly two control points"
        end
        if gatePoints[1].point.gatePartnerPointIndex ~= gatePoints[2].point.index
            or gatePoints[2].point.gatePartnerPointIndex ~= gatePoints[1].point.index then
            return false, "The gate control-point pairing is inconsistent"
        end
        local gateNode = getParent(gatePoints[1].point.node)
        if gateNode == nil or gateNode == 0 or not M79Utils.toBool(getUserAttribute(gateNode, "mptFenceGateControl")) then
            return false, "The editable gate has no complete gate transform"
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
            return false, "A gate may only be rotated around the Y axis"
        end
        local gateChanged, gatePositionError = refreshGatePointPositions(gatePoints)
        if gateChanged == nil then return false, gatePositionError end
        if gateChanged then
            local first = gatePoints[1]
            local second = gatePoints[2]
            local firstX, firstY, firstZ = M79Utils.parseVec3(first.observedPosition)
            local secondX, secondY, secondZ = M79Utils.parseVec3(second.observedPosition)
            local originalFirstX, originalFirstY, originalFirstZ = M79Utils.parseVec3(first.point.position)
            local originalSecondX, originalSecondY, originalSecondZ = M79Utils.parseVec3(second.point.position)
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

    local previewAnchor = getFenceAnchor(stagedSegments, getTerrainNode(), options.auxiliary)
    if previewAnchor == nil then
        return false, "Fence preview anchor could not be calculated"
    end
    local selectedGateSegment = options.selectionNode ~= nil
        and options.selectionNode ~= 0
        and entityExists(options.selectionNode)
        and getUserAttribute(options.selectionNode, "mptFenceGateSegment")
        or nil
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
    setWorldTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
    setWorldRotation(wrapper, 0, previewAnchor.rotationY, 0)
    setWrapperOriginalTranslation(wrapper, previewAnchor.x, previewAnchor.y, previewAnchor.z)
    setWrapperOriginalRotation(wrapper, 0, previewAnchor.rotationY, 0)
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
                MPTFencePreview.applyControlPointRotation(point.node, point, stagedSegments, fenceData, previewAnchor.rotationY)
            end
        end
    end
    local selectionNode = options.selectionNode
    if selectedGateSegment ~= nil then
        selectionNode = getChild(wrapper, string.format("gate_%03d", selectedGateSegment))
    end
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
    local points = {}
    local function visit(node)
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
                runtimeKey = MPTPreviewManager.getPreviewAttribute(node, "runtimeKey"),
                node = node
            }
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
            if point.gateSegmentIndex ~= nil then
                local observedPosition = getObservedPointPosition(point)
                if not positionsMatch(observedPosition, point.position) then
                    table.insert(moved, {point = point, observedPosition = observedPosition})
                end
            else
            local wrapper = getParent(point.node)
            local expectedX, expectedY, expectedZ = M79Utils.parseVec3(
                getUserAttribute(point.node, "mptFenceExpectedTranslation")
            )
            local x, y, z = getTranslation(point.node)
            if expectedX == nil then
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
            if expectedX ~= nil and not vectorMatches(x, y, z, expectedX, expectedY, expectedZ) then
                table.insert(moved, {
                    point = point,
                    observedPosition = getObservedPointPosition(point)
                })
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
                return false, "A moved gate has no valid partner control point"
            end
            local x, y, z = M79Utils.parseVec3(point.position)
            local xmlX, xmlY, xmlZ = M79Utils.parseVec3(point.xmlPosition)
            local partnerX, partnerY, partnerZ = M79Utils.parseVec3(partner.position)
            local partnerXmlX, partnerXmlY, partnerXmlZ = M79Utils.parseVec3(partner.xmlPosition)
            if x == nil or xmlX == nil or partnerX == nil or partnerXmlX == nil then
                return false, "A gate control point has invalid coordinates"
            end
            local wholeFenceTransform = point.wholeFenceMovePending and partner.wholeFenceMovePending
            if wholeFenceTransform then
                local currentDx, currentDy, currentDz = partnerX - x, partnerY - y, partnerZ - z
                local xmlDx, xmlDy, xmlDz = partnerXmlX - xmlX, partnerXmlY - xmlY, partnerXmlZ - xmlZ
                local currentLength = math.sqrt(currentDx * currentDx + currentDy * currentDy + currentDz * currentDz)
                local xmlLength = math.sqrt(xmlDx * xmlDx + xmlDy * xmlDy + xmlDz * xmlDz)
                if math.abs(currentLength - xmlLength) >= 0.002 then
                    return false, "A complete fence transform changed a gate width"
                end
            else
                local currentLength = math.sqrt((partnerX-x)^2 + (partnerY-y)^2 + (partnerZ-z)^2)
                local xmlLength = math.sqrt((partnerXmlX-xmlX)^2 + (partnerXmlY-xmlY)^2 + (partnerXmlZ-xmlZ)^2)
                if math.abs(currentLength - xmlLength) >= 0.002 then
                    return false, "A moved or rotated gate must retain its width"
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
        if point.node ~= nil and entityExists(point.node) then
            setUserAttribute(point.node, "mptFenceXmlPosition", UserAttributeType.STRING, point.xmlPosition)
            if point.beforeSegmentIndex ~= nil then
                setUserAttribute(point.node, "mptFenceBeforeXmlPosition", UserAttributeType.STRING, point.beforeXmlPosition)
            end
            if point.afterSegmentIndex ~= nil then
                setUserAttribute(point.node, "mptFenceAfterXmlPosition", UserAttributeType.STRING, point.afterXmlPosition)
            end
            setUserAttribute(point.node, "mptFenceWholeMovePending", UserAttributeType.BOOLEAN, false)
        end
    end
end
