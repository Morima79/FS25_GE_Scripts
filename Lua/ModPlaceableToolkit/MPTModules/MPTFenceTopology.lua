-- Name: MPTFenceTopology
-- Description: Determine fence series, isolated gates and shared control points
-- Hide: yes

MPTFenceTopology = {}

local isBlank = M79Utils.isBlank

function MPTFenceTopology.install(TOPOLOGY_TOLERANCE, getSeriesLinkKey, topologyVectorsMatch, isGateSegment,
    indexHorizontalPoint, visitNearbyPoints, pointLiesOnCarrier, coordinatesFor)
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
        local fenceData = not isBlank(fenceXml) and MPTFenceDefinition.readFenceData(fenceXml, nil, true) or {}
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

    return buildControlPoints
end
