-- Name: MPTFenceDrawing
-- Description: Fence viewport rendering and overlap highlighting
-- Hide: yes

MPTFenceDrawing = {}

function MPTFenceDrawing.install(
    getTerrainNode, resolveTerrainHeight, getNodeYaw,
    getWrapperOriginalYaw, getWrapperOriginalTranslation, getSegmentEndpoints,
    OVERLAP_DISTANCE_SQUARED, findOverlapSpan, transformFencePosition)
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

    local function drawFenceSegment(endpoints, terrainNode, drawLine, previous, previousHeight)
        if endpoints == nil then return end
        local sx, sy, sz = endpoints.sx, endpoints.sy, endpoints.sz
        local ex, ey, ez = endpoints.ex, endpoints.ey, endpoints.ez
        -- Only reuse the shared joint within this frame, never across terrain edits.
        if previous and previous.ex == sx and previous.ez == sz and previous.ey == sy then
            sy = previousHeight
        else
            sy = resolveTerrainHeight(terrainNode, sx, sz, sy)
        end
        ey = resolveTerrainHeight(terrainNode, ex, ez, ey)
        local dx, dz = ex - sx, ez - sz
        local length = math.sqrt(dx * dx + dz * dz)
        if length <= 0.001 then
            return ey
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
        return ey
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
            local previous, previousHeight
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
                previousHeight = drawFenceSegment(endpoints, terrainNode, drawLine, previous, previousHeight)
                previous = endpoints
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
end
