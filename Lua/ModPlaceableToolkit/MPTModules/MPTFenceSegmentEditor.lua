-- Name: MPTFenceSegmentEditor
-- Description: Atomic insertion and removal of fence segments at selected control points
-- Hide: yes
-- Version: 1.0.0

MPTFenceSegmentEditor = {}

local isBlank = M79Utils.isBlank

local function closeXml(xmlId)
    MPTXmlTransaction.closeXml(xmlId)
end
local function getSegmentRoot(entry, auxiliary)
    return entry.key .. (auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment")
end

function MPTFenceSegmentEditor.shouldDeleteFencePlaceable(entry, auxiliary, operation)
    return operation == "delete"
        and auxiliary ~= true
        and entry ~= nil
        and entry.isFence == true
        and entry.isPreplaced ~= true
        and #(entry.fenceSegments or {}) == 1
end

local function topologyPositionsMatch(a, b)
    local ax, ay, az = M79Utils.parseVec3(a)
    local bx, by, bz = M79Utils.parseVec3(b)
    return ax ~= nil and bx ~= nil
        and math.abs(ax - bx) < 0.01
        and math.abs(ay - by) < 0.01
        and math.abs(az - bz) < 0.01
end

local function getSegmentPayloadSnapshot(xmlId, key)
    return MPTXmlTransaction.readElementSnapshot(xmlId, key, {
        transformAttribute = function(attributeName, value)
            if attributeName == "start" or attributeName == "end" then
                return "<coordinate>"
            end
            return value
        end
    }, true)
end

local function copyElement(sourceId, sourcePath, targetId, targetPath)
    local numAttributes = getXMLNumOfAttributes(sourceId, sourcePath) or 0
    local numChildren = getXMLNumOfChildren(sourceId, sourcePath) or 0
    if numAttributes == 0 and numChildren == 0 then
        setXMLString(targetId, targetPath, getXMLString(sourceId, sourcePath) or "")
        return
    end

    for index = 0, numAttributes - 1 do
        local attributeName = getXMLAttributeName(sourceId, sourcePath, index)
        setXMLString(
            targetId,
            targetPath .. "#" .. attributeName,
            getXMLString(sourceId, sourcePath .. "#" .. attributeName) or ""
        )
    end

    local childCounts = {}
    for index = 0, numChildren - 1 do
        local sourceChild = sourcePath .. ".*(" .. index .. ")"
        local childName = getXMLElementName(sourceId, sourceChild)
        local childIndex = childCounts[childName] or 0
        childCounts[childName] = childIndex + 1
        copyElement(
            sourceId,
            sourceChild,
            targetId,
            string.format("%s.%s(%d)", targetPath, childName, childIndex)
        )
    end
end

local function readPlan(filename, entry, auxiliary, point, operation, insertSegmentIndex)
    if entry == nil or point == nil or isBlank(entry.key) then
        return nil, "Fence control-point context is incomplete; reload XML data and select one current fence point"
    end
    if operation ~= "insert" and operation ~= "delete" then
        return nil, "Unknown fence segment operation"
    end
    local beforeIndex = tonumber(point.beforeSegmentIndex)
    local afterIndex = tonumber(point.afterSegmentIndex)
    local pointKind = beforeIndex ~= nil and afterIndex ~= nil and "joint"
        or (beforeIndex == nil and afterIndex ~= nil and "start"
        or (beforeIndex ~= nil and afterIndex == nil and "end" or nil))
    insertSegmentIndex = tonumber(insertSegmentIndex)
    local gateInsertion = operation == "insert" and point.gateSegmentIndex ~= nil
        and insertSegmentIndex ~= nil
        and insertSegmentIndex ~= tonumber(point.gateSegmentIndex)
        and (insertSegmentIndex == beforeIndex or insertSegmentIndex == afterIndex)
    if not point.editable or pointKind == nil or point.gateSegmentIndex ~= nil and not gateInsertion then
        return nil, string.format(
            "Selected point '%s' is not an editable start, joint or end with a safe adjacent fence segment (editable=%s, before=%s, after=%s, gate=%s, insert=%s)",
            tostring(point.name),
            tostring(point.editable),
            tostring(point.beforeSegmentIndex),
            tostring(point.afterSegmentIndex),
            tostring(point.gateSegmentIndex),
            tostring(insertSegmentIndex)
        )
    end
    local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptFenceSegmentEditState")
    if state == nil then return nil, stateError end
    local xmlId = loadXMLFile("mptFenceSegmentEditAnalyze", filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not inspect map placeables XML for fence segment editing"
    end

    local ok, result = pcall(function()
        local segmentRoot = getSegmentRoot(entry, auxiliary)
        local segmentCount = getXMLNumOfElements(xmlId, segmentRoot) or 0
        if beforeIndex ~= nil and (beforeIndex < 1 or beforeIndex > segmentCount)
            or afterIndex ~= nil and (afterIndex < 1 or afterIndex > segmentCount) then
            error("The selected fence point references a missing segment; reload XML data and select the current point")
        end

        local segments = {}
        for index = 1, segmentCount do
            local key = string.format("%s(%d)", segmentRoot, index - 1)
            table.insert(segments, {
                id = getXMLString(xmlId, key .. "#id"),
                start = getXMLString(xmlId, key .. "#start"),
                ["end"] = getXMLString(xmlId, key .. "#end"),
                payload = getSegmentPayloadSnapshot(xmlId, key)
            })
        end
        local beforeSegment = beforeIndex ~= nil and segments[beforeIndex] or nil
        local afterSegment = afterIndex ~= nil and segments[afterIndex] or nil
        if beforeSegment ~= nil and beforeSegment["end"] ~= point.beforeXmlPosition
            or afterSegment ~= nil and afterSegment.start ~= point.afterXmlPosition then
            error("Fence point coordinates changed externally; reload before editing segments")
        end

        local function createPlan(values)
            values = values or {}
            values.filename = filename
            values.sourceSnapshot = state.snapshot
            values.entry = entry
            values.auxiliary = auxiliary == true
            values.operation = operation
            values.segmentRoot = segmentRoot
            values.segmentCount = segmentCount
            values.pointIndex = point.index
            values.pointKind = pointKind
            values.beforeIndex = beforeIndex
            values.afterIndex = afterIndex
            values.gateSegmentIndex = tonumber(point.gateSegmentIndex)
            values.insertSegmentIndex = insertSegmentIndex
            values.beforeXmlPosition = point.beforeXmlPosition
            values.afterXmlPosition = point.afterXmlPosition
            values.segments = segments
            return values
        end

        local function findUniqueConnectedSegment(side, value, excludedIndex)
            local matchIndex = nil
            for segmentIndex, segment in ipairs(segments) do
                local candidate = side == "start" and segment.start or segment["end"]
                if segmentIndex ~= excludedIndex and topologyPositionsMatch(value, candidate) then
                    if matchIndex ~= nil then
                        return nil
                    end
                    matchIndex = segmentIndex
                end
            end
            return matchIndex
        end

        local function isGateSegment(segmentIndex)
            local points = auxiliary and entry.husbandryFenceControlPoints or entry.fenceControlPoints
            for _, candidate in ipairs(points or {}) do
                if tonumber(candidate.gateSegmentIndex) == segmentIndex then return true end
            end
            return false
        end

        local function buildRigidGateBoundaryUpdates(gateIndex, side, boundaryValue)
            if not isGateSegment(gateIndex) then return nil end
            local gateSegment = segments[gateIndex]
            local startX, startY, startZ = M79Utils.parseVec3(gateSegment.start)
            local endX, endY, endZ = M79Utils.parseVec3(gateSegment["end"])
            local boundaryX, boundaryY, boundaryZ = M79Utils.parseVec3(boundaryValue)
            if startX == nil or endX == nil or boundaryX == nil then
                error("The adjacent gate has invalid coordinates; correct the fence XML and reload XML data")
            end
            local anchorX, anchorY, anchorZ = startX, startY, startZ
            if side == "end" then anchorX, anchorY, anchorZ = endX, endY, endZ end
            local dx, dy, dz = boundaryX - anchorX, boundaryY - anchorY, boundaryZ - anchorZ
            local shiftedStart = M79Utils.fmtPos(startX + dx, startY + dy, startZ + dz)
            local shiftedEnd = M79Utils.fmtPos(endX + dx, endY + dy, endZ + dz)
            local updates = {
                [gateIndex] = {start = shiftedStart, ["end"] = shiftedEnd}
            }
            if side == "start" then
                local successorIndex = findUniqueConnectedSegment("start", gateSegment["end"], gateIndex)
                if successorIndex ~= nil then
                    updates[successorIndex] = {start = shiftedEnd}
                end
            else
                local predecessorIndex = findUniqueConnectedSegment("end", gateSegment.start, gateIndex)
                if predecessorIndex ~= nil then
                    updates[predecessorIndex] = {["end"] = shiftedStart}
                end
            end
            return updates
        end

        if operation == "insert" then
            local splitIndex = insertSegmentIndex or (pointKind == "start" and afterIndex or beforeIndex)
            local splitSegment = segments[splitIndex]
            local sx, sy, sz = M79Utils.parseVec3(splitSegment.start)
            local ex, ey, ez = M79Utils.parseVec3(splitSegment["end"])
            if sx == nil or ex == nil then
                error("The adjacent fence segment has invalid coordinates; correct the fence XML and reload XML data")
            end
            local length = math.sqrt((ex - sx)^2 + (ey - sy)^2 + (ez - sz)^2)
            if length < 0.004 then
                error("The adjacent fence segment is too short to split safely; lengthen the segment before inserting another one")
            end
            local midpoint = M79Utils.fmtPos((sx + ex) * 0.5, (sy + ey) * 0.5, (sz + ez) * 0.5)
            return createPlan({
                splitIndex = splitIndex,
                midpoint = midpoint,
                selectionPointIndex = pointKind == "start" and point.index + 1 or point.index,
                selectionPosition = midpoint
            })
        end

        if segmentCount <= 1 then
            error("The last remaining fence segment cannot be deleted here; delete the complete fence placeable instead")
        end
        if pointKind == "start" then
            local nextIndex = findUniqueConnectedSegment("start", afterSegment["end"], afterIndex)
            local nextSegment = nextIndex ~= nil and segments[nextIndex] or nil
            if nextSegment == nil then
                error("The selected start point has no unique connected following segment; select a complete section or correct the fence topology")
            end
            local coordinateUpdates = buildRigidGateBoundaryUpdates(nextIndex, "start", afterSegment.start)
            local selectionSegmentIndex = nextIndex - (nextIndex > afterIndex and 1 or 0)
            return createPlan({
                deletionMode = "startRemove",
                removeIndex = afterIndex,
                extendIndex = nextIndex,
                extendAttribute = "start",
                extendValue = afterSegment.start,
                coordinateUpdates = coordinateUpdates,
                selectionKind = coordinateUpdates ~= nil and "gate" or nil,
                selectionSegmentIndex = coordinateUpdates ~= nil and selectionSegmentIndex or nil,
                selectionPointIndex = point.index,
                selectionPosition = afterSegment.start,
                selectionBeforeSegmentIndex = nil,
                selectionAfterSegmentIndex = selectionSegmentIndex
            })
        elseif pointKind == "end" then
            local previousIndex = findUniqueConnectedSegment("end", beforeSegment.start, beforeIndex)
            local previousSegment = previousIndex ~= nil and segments[previousIndex] or nil
            if previousSegment == nil then
                error("The selected end point has no unique connected previous segment; select a complete section or correct the fence topology")
            end
            local coordinateUpdates = buildRigidGateBoundaryUpdates(previousIndex, "end", beforeSegment["end"])
            local selectionSegmentIndex = previousIndex - (previousIndex > beforeIndex and 1 or 0)
            return createPlan({
                deletionMode = "endRemove",
                removeIndex = beforeIndex,
                extendIndex = previousIndex,
                extendAttribute = "end",
                extendValue = beforeSegment["end"],
                coordinateUpdates = coordinateUpdates,
                selectionKind = coordinateUpdates ~= nil and "gate" or nil,
                selectionSegmentIndex = coordinateUpdates ~= nil and selectionSegmentIndex or nil,
                selectionPointIndex = math.max(1, point.index - 1),
                selectionPosition = beforeSegment["end"],
                selectionBeforeSegmentIndex = selectionSegmentIndex,
                selectionAfterSegmentIndex = nil
            })
        end

        if beforeSegment.id ~= afterSegment.id then
            error("Adjacent segments use different definitions and cannot be merged safely; delete a complete section or edit the XML explicitly")
        end
        if beforeSegment.payload ~= afterSegment.payload then
            error("Adjacent segments contain different attributes or child elements and cannot be merged safely; delete a complete section or edit the XML explicitly")
        end
        return createPlan({
            deletionMode = "merge",
            removeIndex = afterIndex,
            extendIndex = beforeIndex,
            extendAttribute = "end",
            extendValue = afterSegment["end"],
            selectionPointIndex = math.max(1, point.index - 1),
            selectionPosition = beforeSegment.start
        })
    end)
    closeXml(xmlId)
    if not ok then return nil, tostring(result) end
    return result, nil
end

MPTFenceSegmentEditor.analyze = readPlan

local function readStructurePlan(filename, entry, auxiliary, operation, values)
    if entry == nil or isBlank(entry.key) then
        return nil, "Fence context is incomplete"
    end
    local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptFenceStructureEditState")
    if state == nil then return nil, stateError end
    local xmlId = loadXMLFile("mptFenceStructureEditAnalyze", filename)
    if xmlId == nil or xmlId == 0 then
        return nil, "Could not inspect map placeables XML for fence structure editing"
    end
    local ok, result = pcall(function()
        local segmentRoot = getSegmentRoot(entry, auxiliary)
        local segmentCount = getXMLNumOfElements(xmlId, segmentRoot) or 0
        local segments = {}
        for index = 1, segmentCount do
            local key = string.format("%s(%d)", segmentRoot, index - 1)
            table.insert(segments, {
                id = getXMLString(xmlId, key .. "#id"),
                start = getXMLString(xmlId, key .. "#start"),
                ["end"] = getXMLString(xmlId, key .. "#end"),
                payload = getSegmentPayloadSnapshot(xmlId, key)
            })
        end
        local plan = values or {}
        plan.filename = filename
        plan.sourceSnapshot = state.snapshot
        plan.entry = entry
        plan.auxiliary = auxiliary == true
        plan.operation = operation
        plan.segmentRoot = segmentRoot
        plan.segmentCount = segmentCount
        plan.segments = segments
        return plan
    end)
    closeXml(xmlId)
    if not ok then return nil, tostring(result) end
    return result, nil
end

function MPTFenceSegmentEditor.analyzeDeleteElement(filename, entry, auxiliary, segmentIndices, selectionKind)
    local removeIndices = {}
    for _, index in ipairs(segmentIndices or {}) do
        index = tonumber(index)
        if index ~= nil then removeIndices[index] = true end
    end
    local plan, planError = readStructurePlan(filename, entry, auxiliary, "deleteElement", {
        removeIndices = removeIndices,
        selectionKind = selectionKind
    })
    if plan == nil then return nil, planError end
    local removeCount = 0
    for index in pairs(removeIndices) do
        if index < 1 or index > plan.segmentCount then
            return nil, "Selected fence element references a missing segment"
        end
        removeCount = removeCount + 1
    end
    if removeCount == 0 then return nil, "Selected fence element contains no segments" end
    if removeCount >= plan.segmentCount then
        return nil, "The last fence section cannot be deleted; delete the fence placeable instead"
    end
    local predecessorCandidates = {}
    local successorCandidates = {}
    for removedIndex in pairs(removeIndices) do
        local removedSegment = plan.segments[removedIndex]
        for candidateIndex, candidate in ipairs(plan.segments) do
            if not removeIndices[candidateIndex] then
                if topologyPositionsMatch(candidate["end"], removedSegment.start) then
                    predecessorCandidates[candidateIndex] = true
                end
                if topologyPositionsMatch(removedSegment["end"], candidate.start) then
                    successorCandidates[candidateIndex] = true
                end
            end
        end
    end

    local function getUniqueCandidate(candidates)
        local result = nil
        for index in pairs(candidates) do
            if result ~= nil then return nil end
            result = index
        end
        return result
    end

    local function countCandidates(candidates)
        local count = 0
        for _ in pairs(candidates) do count = count + 1 end
        return count
    end

    local predecessorIndex = getUniqueCandidate(predecessorCandidates)
    local successorIndex = getUniqueCandidate(successorCandidates)
    if selectionKind == "gate" and removeCount == 1 then
        local removedIndex = next(removeIndices)
        local removedSegment = plan.segments[removedIndex]
        local predecessorCount = countCandidates(predecessorCandidates)
        local successorCount = countCandidates(successorCandidates)
        if predecessorCount == 1 then
            plan.extendIndex = predecessorIndex
            plan.extendAttribute = "end"
            plan.extendValue = removedSegment["end"]
        elseif predecessorCount > 1 then
            return nil, "Selected gate has multiple preceding segments and cannot be closed safely; remove the ambiguity or edit the XML explicitly"
        elseif successorCount == 1 then
            plan.extendIndex = successorIndex
            plan.extendAttribute = "start"
            plan.extendValue = removedSegment.start
        elseif successorCount > 1 then
            return nil, "Selected gate has multiple following segments and cannot be closed safely; remove the ambiguity or edit the XML explicitly"
        end
    end

    -- Prefer a unique directed neighbour. Independent sections have no such
    -- relationship, so their nearest surviving XML neighbour is the fallback.
    local selectionSourceSegmentIndex = predecessorIndex
    local selectAtEnd = selectionSourceSegmentIndex ~= nil
    if selectionSourceSegmentIndex == nil then
        selectionSourceSegmentIndex = successorIndex
    end
    if selectionSourceSegmentIndex == nil then
        for distance = 1, plan.segmentCount - 1 do
            for removedIndex = 1, plan.segmentCount do
                local candidateIndex = removedIndex - distance
                if removeIndices[removedIndex]
                    and candidateIndex >= 1 and not removeIndices[candidateIndex] then
                    selectionSourceSegmentIndex = candidateIndex
                    selectAtEnd = true
                    break
                end
            end
            if selectionSourceSegmentIndex ~= nil then break end
            for removedIndex = 1, plan.segmentCount do
                local candidateIndex = removedIndex + distance
                if removeIndices[removedIndex]
                    and candidateIndex <= plan.segmentCount and not removeIndices[candidateIndex] then
                    selectionSourceSegmentIndex = candidateIndex
                    break
                end
            end
            if selectionSourceSegmentIndex ~= nil then
                break
            end
        end
    end

    local selectionSegmentIndex = 0
    for index = 1, selectionSourceSegmentIndex do
        if not removeIndices[index] then selectionSegmentIndex = selectionSegmentIndex + 1 end
    end
    local selectionSegment = plan.segments[selectionSourceSegmentIndex]
    plan.selectionPosition = plan.extendIndex == selectionSourceSegmentIndex and plan.extendValue
        or (selectAtEnd and selectionSegment["end"] or selectionSegment.start)
    plan.selectionSegmentIndex = selectionSegmentIndex
    plan.selectionPointIndex = 1
    plan.removeCount = removeCount
    return plan, nil
end

function MPTFenceSegmentEditor.analyzeAddSeries(filename, entry, segmentId, startPosition, endPosition)
    if isBlank(segmentId) or M79Utils.parseVec3(startPosition) == nil or M79Utils.parseVec3(endPosition) == nil then
        return nil, "New fence section data is incomplete"
    end
    local plan, planError = readStructurePlan(filename, entry, false, "addSeries", {
        addedSegment = {id = segmentId, start = startPosition, ["end"] = endPosition},
        selectionPosition = endPosition,
        selectionPointIndex = 1
    })
    if plan == nil then return nil, planError end
    plan.selectionBeforeSegmentIndex = plan.segmentCount + 1
    return plan, nil
end

function MPTFenceSegmentEditor.analyzeReverseSeries(filename, entry, auxiliary, segmentIndices, seriesIndex)
    local reverseIndices = {}
    for _, index in ipairs(segmentIndices or {}) do
        index = tonumber(index)
        if index ~= nil then reverseIndices[index] = true end
    end
    local plan, planError = readStructurePlan(filename, entry, auxiliary, "reverseSeries", {
        reverseIndices = reverseIndices,
        selectionSeriesIndex = tonumber(seriesIndex)
    })
    if plan == nil then return nil, planError end
    local reverseCount = 0
    for index in pairs(reverseIndices) do
        if index < 1 or index > plan.segmentCount then
            return nil, "Selected fence section references a missing segment"
        end
        reverseCount = reverseCount + 1
    end
    if reverseCount == 0 then return nil, "Selected fence section contains no segments" end
    plan.reverseCount = reverseCount
    return plan, nil
end

local function planStillMatches(plan)
    if plan.operation == "deleteElement" or plan.operation == "addSeries" or plan.operation == "reverseSeries" then
        local state, stateError = MPTXmlTransaction.readPlaceablesState(plan.filename, "mptFenceStructureEditRevalidate")
        if state == nil then return false, stateError end
        if state.snapshot ~= plan.sourceSnapshot then
            return false, "Map placeables XML changed before the fence structure edit"
        end
        return true, state
    end
    local current, currentError = readPlan(
        plan.filename,
        plan.entry,
        plan.auxiliary,
        {
            editable = true,
            index = plan.pointIndex,
            beforeSegmentIndex = plan.beforeIndex,
            afterSegmentIndex = plan.afterIndex,
            beforeXmlPosition = plan.beforeXmlPosition,
            afterXmlPosition = plan.afterXmlPosition,
            gateSegmentIndex = plan.gateSegmentIndex
        },
        plan.operation,
        plan.insertSegmentIndex
    )
    if current == nil then return false, currentError end
    if current.sourceSnapshot ~= plan.sourceSnapshot then
        return false, "Map placeables XML changed before the fence segment edit"
    end
    return true, current
end

local function writePlan(plan)
    local sourceId = loadXMLFile("mptFenceSegmentEditSource", plan.filename)
    local targetId = loadXMLFile("mptFenceSegmentEditTarget", plan.filename)
    if sourceId == nil or sourceId == 0 or targetId == nil or targetId == 0 then
        closeXml(sourceId)
        closeXml(targetId)
        return false, "Could not reopen map placeables XML for fence segment editing"
    end

    local ok, result = pcall(function()
        for index = plan.segmentCount - 1, 0, -1 do
            removeXMLProperty(targetId, string.format("%s(%d)", plan.segmentRoot, index))
        end

        local targetIndex = 0
        for sourceIndex = 1, plan.segmentCount do
            local sourceKey = string.format("%s(%d)", plan.segmentRoot, sourceIndex - 1)
            if plan.operation == "insert" and sourceIndex == plan.splitIndex then
                local firstKey = string.format("%s(%d)", plan.segmentRoot, targetIndex)
                copyElement(sourceId, sourceKey, targetId, firstKey)
                setXMLString(targetId, firstKey .. "#end", plan.midpoint)
                targetIndex = targetIndex + 1
                local secondKey = string.format("%s(%d)", plan.segmentRoot, targetIndex)
                copyElement(sourceId, sourceKey, targetId, secondKey)
                setXMLString(targetId, secondKey .. "#start", plan.midpoint)
                targetIndex = targetIndex + 1
            elseif plan.operation == "delete" and sourceIndex == plan.removeIndex
                or plan.operation == "deleteElement" and plan.removeIndices[sourceIndex] then
                -- The selected endpoint segment is removed, or the following
                -- segment is absorbed into the previous segment at a joint.
            else
                local targetKey = string.format("%s(%d)", plan.segmentRoot, targetIndex)
                copyElement(sourceId, sourceKey, targetId, targetKey)
                if plan.operation == "delete" and sourceIndex == plan.extendIndex then
                    setXMLString(targetId, targetKey .. "#" .. plan.extendAttribute, plan.extendValue)
                elseif plan.operation == "deleteElement" and sourceIndex == plan.extendIndex then
                    setXMLString(targetId, targetKey .. "#" .. plan.extendAttribute, plan.extendValue)
                elseif plan.operation == "reverseSeries" and plan.reverseIndices[sourceIndex] then
                    setXMLString(targetId, targetKey .. "#start", plan.segments[sourceIndex]["end"])
                    setXMLString(targetId, targetKey .. "#end", plan.segments[sourceIndex].start)
                end
                local coordinateUpdate = plan.coordinateUpdates ~= nil and plan.coordinateUpdates[sourceIndex] or nil
                if coordinateUpdate ~= nil then
                    if coordinateUpdate.start ~= nil then
                        setXMLString(targetId, targetKey .. "#start", coordinateUpdate.start)
                    end
                    if coordinateUpdate["end"] ~= nil then
                        setXMLString(targetId, targetKey .. "#end", coordinateUpdate["end"])
                    end
                end
                targetIndex = targetIndex + 1
            end
        end
        if plan.operation == "addSeries" then
            local targetKey = string.format("%s(%d)", plan.segmentRoot, targetIndex)
            setXMLString(targetId, targetKey .. "#id", plan.addedSegment.id)
            setXMLString(targetId, targetKey .. "#start", plan.addedSegment.start)
            setXMLString(targetId, targetKey .. "#end", plan.addedSegment["end"])
            targetIndex = targetIndex + 1
        end
        local saveResult = saveXMLFile(targetId)
        if saveResult == false then error("Could not save map placeables XML") end
        return targetIndex
    end)
    closeXml(sourceId)
    closeXml(targetId)
    if not ok then return false, result end
    return true, result
end

local function buildExpectedSegments(plan)
    local expected = {}
    for sourceIndex, segment in ipairs(plan.segments) do
        if plan.operation == "insert" and sourceIndex == plan.splitIndex then
            table.insert(expected, {id = segment.id, start = segment.start, ["end"] = plan.midpoint, payload = segment.payload})
            table.insert(expected, {id = segment.id, start = plan.midpoint, ["end"] = segment["end"], payload = segment.payload})
        elseif not (plan.operation == "delete" and sourceIndex == plan.removeIndex)
            and not (plan.operation == "deleteElement" and plan.removeIndices[sourceIndex]) then
            local reversed = plan.operation == "reverseSeries" and plan.reverseIndices[sourceIndex]
            local expectedStart = reversed and segment["end"]
                or ((plan.operation == "delete" or plan.operation == "deleteElement")
                and sourceIndex == plan.extendIndex
                and plan.extendAttribute == "start" and plan.extendValue or segment.start)
            local expectedEnd = reversed and segment.start
                or ((plan.operation == "delete" or plan.operation == "deleteElement")
                and sourceIndex == plan.extendIndex
                and plan.extendAttribute == "end" and plan.extendValue or segment["end"])
            local coordinateUpdate = plan.coordinateUpdates ~= nil and plan.coordinateUpdates[sourceIndex] or nil
            if coordinateUpdate ~= nil then
                expectedStart = coordinateUpdate.start or expectedStart
                expectedEnd = coordinateUpdate["end"] or expectedEnd
            end
            table.insert(expected, {id = segment.id, start = expectedStart, ["end"] = expectedEnd, payload = segment.payload})
        end
    end
    if plan.operation == "addSeries" then
        table.insert(expected, plan.addedSegment)
    end
    return expected
end

local function verifyPlan(plan)
    local xmlId = loadXMLFile("mptFenceSegmentEditVerify", plan.filename)
    if xmlId == nil or xmlId == 0 then
        return false, "Could not verify edited fence segments"
    end
    local ok, result = pcall(function()
        local expectedCount = plan.segmentCount
            + (plan.operation == "insert" and 1 or 0)
            + (plan.operation == "addSeries" and 1 or 0)
            - (plan.operation == "delete" and 1 or 0)
            - (plan.operation == "deleteElement" and plan.removeCount or 0)
        local actualCount = getXMLNumOfElements(xmlId, plan.segmentRoot) or 0
        if actualCount ~= expectedCount then
            error("Edited fence has an unexpected segment count")
        end

        local expected = buildExpectedSegments(plan)
        for index, segment in ipairs(expected) do
            local key = string.format("%s(%d)", plan.segmentRoot, index - 1)
            if getXMLString(xmlId, key .. "#id") ~= segment.id
                or getXMLString(xmlId, key .. "#start") ~= segment.start
                or getXMLString(xmlId, key .. "#end") ~= segment["end"]
                or segment.payload ~= nil and getSegmentPayloadSnapshot(xmlId, key) ~= segment.payload then
                error(string.format("Edited fence segment(%d) could not be verified", index - 1))
            end
        end
        return {
            segmentCount = expectedCount,
            segments = expected
        }
    end)
    closeXml(xmlId)
    if not ok then return false, result end
    return true, result
end

function MPTFenceSegmentEditor.execute(toolkit, plan)
    if toolkit == nil or plan == nil then
        return false, "Fence segment edit plan is missing"
    end
    local transactionOk, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.filename,
        backupErrorPrefix = "Could not create map placeables XML backup: ",
        preflight = function()
            return planStillMatches(plan)
        end,
        revalidate = function()
            return planStillMatches(plan)
        end,
        write = function()
            return writePlan(plan)
        end,
        writeErrorPrefix = "Fence segment edit failed: ",
        verify = function()
            return verifyPlan(plan)
        end,
        restoredSuffix = "; the original map XML was restored from backup"
    })
    if not transactionOk then return false, transaction end
    return true, {
        backupFilename = transaction.backupFilename,
        segmentCount = transaction.verificationResult.segmentCount,
        segments = transaction.verificationResult.segments,
        selectionPointIndex = plan.selectionPointIndex,
        selectionPosition = plan.selectionPosition,
        selectionBeforeSegmentIndex = plan.selectionBeforeSegmentIndex,
        selectionAfterSegmentIndex = plan.selectionAfterSegmentIndex,
        selectionSegmentIndex = plan.selectionSegmentIndex,
        selectionSeriesIndex = plan.selectionSeriesIndex
    }
end
