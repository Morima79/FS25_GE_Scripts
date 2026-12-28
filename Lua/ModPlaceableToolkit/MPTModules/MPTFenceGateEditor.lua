-- Name: MPTFenceGateEditor
-- Description: Atomically insert a fixed-width gate at a selected fence control point
-- Hide: yes
-- Version: 1.0.1

MPTFenceGateEditor = {}

local isBlank = M79Utils.isBlank

local function closeXml(xmlId)
    MPTXmlTransaction.closeXml(xmlId)
end

function MPTFenceGateEditor.analyze(filename, entry, auxiliary, point, gate)
    if entry == nil or point == nil or gate == nil or isBlank(entry.key) then
        return nil, MPTLocalization.message("gateContext")
    end
    if not point.editable or point.gateSegmentIndex ~= nil then
        return nil, MPTLocalization.message("gatePoint")
    end
    if auxiliary and not gate.currentDesign then
        return nil, MPTLocalization.message("stallGateOnly")
    end
    local beforeIndex = tonumber(point.beforeSegmentIndex)
    local afterIndex = tonumber(point.afterSegmentIndex)
    local pointKind = beforeIndex ~= nil and afterIndex ~= nil and "joint"
        or (beforeIndex == nil and afterIndex ~= nil and "start"
        or (beforeIndex ~= nil and afterIndex == nil and "end" or nil))
    if pointKind == nil then return nil, MPTLocalization.message("pointDetached") end
    local targetIndex = pointKind == "start" and afterIndex or beforeIndex
    local xmlId, openError = MPTXmlTransaction.openPlaceablesXml(filename, "mptFenceGateInsertAnalyze")
    if xmlId == nil then return nil, openError end
    local ok, result = pcall(function()
        local state, stateError = MPTXmlTransaction.readOpenPlaceablesState(xmlId, filename)
        if state == nil then error(stateError) end
        local root = M79Utils.getFenceSegmentRoot(entry.key, auxiliary)
        local segments = MPTXmlTransaction.readFenceSegments(xmlId, root)
        local target = segments[targetIndex]
        if target == nil then error(MPTLocalization.message("pointMissingSegment")) end
        if beforeIndex ~= nil and (segments[beforeIndex] == nil or segments[beforeIndex]["end"] ~= point.beforeXmlPosition)
            or afterIndex ~= nil and (segments[afterIndex] == nil or segments[afterIndex].start ~= point.afterXmlPosition) then
            error(MPTLocalization.message("pointConflictGate"))
        end
        local sx, sy, sz = M79Utils.parseVec3(target.start)
        local ex, ey, ez = M79Utils.parseVec3(target["end"])
        if sx == nil or ex == nil then error(MPTLocalization.message("invalidNeighbour")) end
        local dx, dy, dz = ex - sx, ey - sy, ez - sz
        local segmentLength = math.sqrt(dx * dx + dy * dy + dz * dz)
        if segmentLength + 0.001 < gate.length then
            error(MPTLocalization.message("gateTooLong",
                "length", string.format("%.2f", segmentLength),
                "gate", gate.id,
                "required", string.format("%.2f", gate.length)))
        end
        local ratio = gate.length / segmentLength
        local gateStart, gateEnd
        if pointKind == "start" then
            gateStart = target.start
            gateEnd = M79Utils.fmtPos(sx + dx * ratio, sy + dy * ratio, sz + dz * ratio)
        else
            gateStart = M79Utils.fmtPos(ex - dx * ratio, ey - dy * ratio, ez - dz * ratio)
            gateEnd = target["end"]
        end
        local remainderLength = segmentLength - gate.length
        if not gate.currentDesign and remainderLength < 0.004 then
            error(MPTLocalization.message("foreignNeedsSegment"))
        end
        local existingIds = {}
        for uniqueId in pairs(state.entriesByUniqueId or {}) do existingIds[uniqueId] = true end
        local foreignUniqueId = nil
        if not gate.currentDesign then
            foreignUniqueId = Utils.getUniqueId(
                table.concat({tostring(gate.placeableFilename), gate.id, gateStart, gateEnd}, "|"),
                existingIds,
                "placeable"
            )
        end
        return {
            filename = filename,
            sourceSnapshot = state.snapshot,
            beforeEntries = state.entries,
            entry = entry,
            entryIndex = tonumber(entry.index) or tonumber(tostring(entry.key):match("placeable%((%d+)%)")),
            auxiliary = auxiliary == true,
            root = root,
            segmentCount = #segments,
            segments = segments,
            pointIndex = point.index,
            pointKind = pointKind,
            beforeIndex = beforeIndex,
            afterIndex = afterIndex,
            beforeXmlPosition = point.beforeXmlPosition,
            afterXmlPosition = point.afterXmlPosition,
            targetIndex = targetIndex,
            gate = gate,
            gateStart = gateStart,
            gateEnd = gateEnd,
            hasRemainder = remainderLength >= 0.004,
            foreignUniqueId = foreignUniqueId,
            placeableCount = #state.entries
        }
    end)
    closeXml(xmlId)
    if not ok then return nil, result end
    return result, nil
end

local function editSegments(plan, sourceId, targetId)
    local targetOutputIndex, insertedGateIndex = 0, nil
    for sourceIndex = 1, plan.segmentCount do
        local sourceKey = string.format("segments.segment(%d)", sourceIndex - 1)
        if sourceIndex == plan.targetIndex then
            local function writeOriginal(startValue, endValue)
                local key = string.format("%s(%d)", plan.root, targetOutputIndex)
                MPTXmlTransaction.copyXmlElement(sourceId, sourceKey, targetId, key)
                setXMLString(targetId, key .. "#start", startValue)
                setXMLString(targetId, key .. "#end", endValue)
                targetOutputIndex = targetOutputIndex + 1
            end
            local function writeGate()
                local key = string.format("%s(%d)", plan.root, targetOutputIndex)
                setXMLString(targetId, key .. "#id", plan.gate.id)
                setXMLString(targetId, key .. "#start", plan.gateStart)
                setXMLString(targetId, key .. "#end", plan.gateEnd)
                insertedGateIndex = targetOutputIndex + 1
                targetOutputIndex = targetOutputIndex + 1
            end
            if plan.gate.currentDesign then
                if plan.pointKind == "start" then
                    writeGate()
                    if plan.hasRemainder then writeOriginal(plan.gateEnd, plan.segments[sourceIndex]["end"]) end
                else
                    if plan.hasRemainder then writeOriginal(plan.segments[sourceIndex].start, plan.gateStart) end
                    writeGate()
                end
            elseif plan.pointKind == "start" then
                writeOriginal(plan.gateEnd, plan.segments[sourceIndex]["end"])
            else
                writeOriginal(plan.segments[sourceIndex].start, plan.gateStart)
            end
        else
            local key = string.format("%s(%d)", plan.root, targetOutputIndex)
            MPTXmlTransaction.copyXmlElement(sourceId, sourceKey, targetId, key)
            targetOutputIndex = targetOutputIndex + 1
        end
    end
    local foreignRoot
    if not plan.gate.currentDesign then
        local placeableKey = string.format("placeables.placeable(%d)", plan.placeableCount)
        setXMLString(targetId, placeableKey .. "#filename", plan.gate.placeableFilename)
        setXMLString(targetId, placeableKey .. "#uniqueId", plan.foreignUniqueId)
        if plan.gate.sourceType == "mod" and not isBlank(plan.gate.modName) then
            setXMLString(targetId, placeableKey .. "#modName", plan.gate.modName)
        end
        setXMLString(targetId, placeableKey .. "#position", plan.entry.position or "0.000 0.000 0.000")
        setXMLString(targetId, placeableKey .. "#rotation", plan.entry.rotation or "0.00 0.00 0.00")
        foreignRoot = M79Utils.getFenceSegmentRoot(placeableKey, false)
        local gateKey = foreignRoot .. "(0)"
        setXMLString(targetId, gateKey .. "#id", plan.gate.id)
        setXMLString(targetId, gateKey .. "#start", plan.gateStart)
        setXMLString(targetId, gateKey .. "#end", plan.gateEnd)
        insertedGateIndex = 1
    end
    return insertedGateIndex, foreignRoot
end

local function verifyPlan(plan, writeResult)
    local xmlId = loadXMLFile("mptFenceGateInsertVerify", plan.filename)
    if xmlId == nil or xmlId == 0 then return false, MPTLocalization.message("verifyGate") end
    local ok, result = pcall(function()
        local finalState, finalStateError = MPTXmlTransaction.readOpenPlaceablesState(xmlId, plan.filename)
        if finalState == nil then error(finalStateError) end
        local expectedPlaceableCount = plan.placeableCount + (plan.gate.currentDesign and 0 or 1)
        if #finalState.entries ~= expectedPlaceableCount then
            error(MPTLocalization.message("gateCount"))
        end
        for index = 1, plan.placeableCount do
            if plan.entryIndex == nil then error(MPTLocalization.message("gateIndex")) end
            if index ~= (plan.entryIndex + 1)
                and finalState.entries[index].snapshot ~= plan.beforeEntries[index].snapshot then
                error(MPTLocalization.message("gateUnrelated", "index", index - 1))
            end
        end
        local gateRoot = plan.root
        local gateIndex = writeResult.gateSegmentIndex
        local verified, verifyError = MPTXmlTransaction.verifyFenceOrder(xmlId, plan.root, writeResult.order)
        if not verified then error(verifyError) end
        if not plan.gate.currentDesign then
            local placeableKey = string.format("placeables.placeable(%d)", plan.placeableCount)
            if getXMLString(xmlId, placeableKey .. "#uniqueId") ~= plan.foreignUniqueId
                or getXMLString(xmlId, placeableKey .. "#filename") ~= plan.gate.placeableFilename then
                error(MPTLocalization.message("verifyForeign"))
            end
            if plan.gate.sourceType == "mod"
                and getXMLString(xmlId, placeableKey .. "#modName") ~= plan.gate.modName then
                error(MPTLocalization.message("verifyModGate"))
            end
            gateRoot = M79Utils.getFenceSegmentRoot(placeableKey, false)
            verified, verifyError = MPTXmlTransaction.verifyFenceOrder(xmlId, gateRoot, writeResult.foreignOrder)
            if not verified then error(verifyError) end
        end
        if gateIndex == nil then error(MPTLocalization.message("verifySegment")) end
        local gateKey = string.format("%s(%d)", gateRoot, gateIndex - 1)
        if getXMLString(xmlId, gateKey .. "#id") ~= plan.gate.id
            or getXMLString(xmlId, gateKey .. "#start") ~= plan.gateStart
            or getXMLString(xmlId, gateKey .. "#end") ~= plan.gateEnd then
            error(MPTLocalization.message("verifyGateCoordinates"))
        end
        local segments = MPTXmlTransaction.readFenceSegments(xmlId, plan.root)
        return {
            gateSegmentIndex = gateIndex,
            segmentCount = #segments,
            segments = segments,
            selectedUniqueId = plan.foreignUniqueId or plan.entry.uniqueId,
            selectedRuntimeKey = plan.foreignUniqueId == nil and plan.entry.runtimeKey or nil
        }
    end)
    closeXml(xmlId)
    if not ok then return false, result end
    return true, result
end

function MPTFenceGateEditor.execute(toolkit, plan)
    local ok, transaction = MPTXmlTransaction.executeFenceEdit(
        toolkit, plan, plan.root, editSegments, verifyPlan,
        MPTLocalization.message("beforeGateChanged")
    )
    if not ok then return false, transaction end
    local result = transaction.verificationResult
    result.backupFilename = transaction.backupFilename
    return true, result
end
