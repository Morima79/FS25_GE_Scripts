-- Name: MPTFenceGateEditor
-- Description: Atomically insert a fixed-width gate at a selected fence control point
-- Hide: yes
-- Version: 1.0.0

MPTFenceGateEditor = {}

local isBlank = M79Utils.isBlank

local function closeXml(xmlId)
    MPTXmlTransaction.closeXml(xmlId)
end

local function copyElement(sourceId, sourcePath, targetId, targetPath)
    local numAttributes = getXMLNumOfAttributes(sourceId, sourcePath) or 0
    local numChildren = getXMLNumOfChildren(sourceId, sourcePath) or 0
    if numAttributes == 0 and numChildren == 0 then
        setXMLString(targetId, targetPath, getXMLString(sourceId, sourcePath) or "")
        return
    end
    for index = 0, numAttributes - 1 do
        local name = getXMLAttributeName(sourceId, sourcePath, index)
        setXMLString(targetId, targetPath .. "#" .. name, getXMLString(sourceId, sourcePath .. "#" .. name) or "")
    end
    local counts = {}
    for index = 0, numChildren - 1 do
        local sourceChild = sourcePath .. ".*(" .. index .. ")"
        local childName = getXMLElementName(sourceId, sourceChild)
        local childIndex = counts[childName] or 0
        counts[childName] = childIndex + 1
        copyElement(sourceId, sourceChild, targetId, string.format("%s.%s(%d)", targetPath, childName, childIndex))
    end
end

local function readSegments(xmlId, root)
    local segments = {}
    local count = getXMLNumOfElements(xmlId, root) or 0
    for index = 0, count - 1 do
        local key = string.format("%s(%d)", root, index)
        table.insert(segments, {
            id = getXMLString(xmlId, key .. "#id"),
            start = getXMLString(xmlId, key .. "#start"),
            ["end"] = getXMLString(xmlId, key .. "#end")
        })
    end
    return segments
end

function MPTFenceGateEditor.analyze(filename, entry, auxiliary, point, gate)
    if entry == nil or point == nil or gate == nil or isBlank(entry.key) then
        return nil, "Fence gate insertion context is incomplete; reload XML data and select one current fence point"
    end
    if not point.editable or point.gateSegmentIndex ~= nil then
        return nil, "Select an editable non-gate fence point before inserting a gate"
    end
    if auxiliary and not gate.currentDesign then
        return nil, "Husbandry fences only accept gates from their own fence design; select a gate offered for the current husbandry fence"
    end
    local beforeIndex = tonumber(point.beforeSegmentIndex)
    local afterIndex = tonumber(point.afterSegmentIndex)
    local pointKind = beforeIndex ~= nil and afterIndex ~= nil and "joint"
        or (beforeIndex == nil and afterIndex ~= nil and "start"
        or (beforeIndex ~= nil and afterIndex == nil and "end" or nil))
    if pointKind == nil then return nil, "Selected fence point has no adjacent segment; reload XML data and select a valid start or end point" end
    local targetIndex = pointKind == "start" and afterIndex or beforeIndex
    local state, stateError = MPTXmlTransaction.readPlaceablesState(filename, "mptFenceGateInsertState")
    if state == nil then return nil, stateError end
    local xmlId = loadXMLFile("mptFenceGateInsertAnalyze", filename)
    if xmlId == nil or xmlId == 0 then return nil, "Could not inspect map placeables XML" end
    local ok, result = pcall(function()
        local root = entry.key .. (auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment")
        local segments = readSegments(xmlId, root)
        local target = segments[targetIndex]
        if target == nil then error("Selected fence point references a missing segment; reload XML data and select the current point") end
        if beforeIndex ~= nil and getXMLString(xmlId, string.format("%s(%d)#end", root, beforeIndex - 1)) ~= point.beforeXmlPosition
            or afterIndex ~= nil and getXMLString(xmlId, string.format("%s(%d)#start", root, afterIndex - 1)) ~= point.afterXmlPosition then
            error("Fence point coordinates changed externally; reload before inserting a gate")
        end
        local sx, sy, sz = M79Utils.parseVec3(target.start)
        local ex, ey, ez = M79Utils.parseVec3(target["end"])
        if sx == nil or ex == nil then error("Adjacent fence segment has invalid coordinates; correct the fence XML and reload XML data") end
        local dx, dy, dz = ex - sx, ey - sy, ez - sz
        local segmentLength = math.sqrt(dx * dx + dy * dy + dz * dz)
        if segmentLength + 0.001 < gate.length then
            error(string.format("Selected segment is %.2f m long, but gate '%s' needs %.2f m; choose a shorter gate or lengthen the segment first", segmentLength, gate.id, gate.length))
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
            error("A foreign gate needs a remaining segment in the selected fence placeable; add another normal section or choose a gate from the current design")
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
    if not ok then return nil, tostring(result) end
    return result, nil
end

local function stillMatches(plan)
    local state, stateError = MPTXmlTransaction.readPlaceablesState(plan.filename, "mptFenceGateInsertPreflight")
    if state == nil then return false, stateError end
    if state.snapshot ~= plan.sourceSnapshot then return false, "Map placeables XML changed before gate insertion" end
    return true
end

local function writePlan(plan)
    local sourceId = loadXMLFile("mptFenceGateInsertSource", plan.filename)
    local targetId = loadXMLFile("mptFenceGateInsertTarget", plan.filename)
    if sourceId == nil or sourceId == 0 or targetId == nil or targetId == 0 then
        closeXml(sourceId)
        closeXml(targetId)
        return false, "Could not reopen map placeables XML for gate insertion"
    end
    local ok, result = pcall(function()
        for index = plan.segmentCount - 1, 0, -1 do
            removeXMLProperty(targetId, string.format("%s(%d)", plan.root, index))
        end
        local targetOutputIndex, insertedGateIndex = 0, nil
        for sourceIndex = 1, plan.segmentCount do
            local sourceKey = string.format("%s(%d)", plan.root, sourceIndex - 1)
            if sourceIndex == plan.targetIndex then
                local function writeOriginal(startValue, endValue)
                    local key = string.format("%s(%d)", plan.root, targetOutputIndex)
                    copyElement(sourceId, sourceKey, targetId, key)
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
                copyElement(sourceId, sourceKey, targetId, key)
                targetOutputIndex = targetOutputIndex + 1
            end
        end
        if not plan.gate.currentDesign then
            local placeableKey = string.format("placeables.placeable(%d)", plan.placeableCount)
            setXMLString(targetId, placeableKey .. "#filename", plan.gate.placeableFilename)
            setXMLString(targetId, placeableKey .. "#uniqueId", plan.foreignUniqueId)
            if plan.gate.sourceType == "mod" and not isBlank(plan.gate.modName) then
                setXMLString(targetId, placeableKey .. "#modName", plan.gate.modName)
            end
            setXMLString(targetId, placeableKey .. "#position", plan.entry.position or "0.000 0.000 0.000")
            setXMLString(targetId, placeableKey .. "#rotation", plan.entry.rotation or "0.00 0.00 0.00")
            local gateKey = placeableKey .. ".newFence.segment(0)"
            setXMLString(targetId, gateKey .. "#id", plan.gate.id)
            setXMLString(targetId, gateKey .. "#start", plan.gateStart)
            setXMLString(targetId, gateKey .. "#end", plan.gateEnd)
            insertedGateIndex = 1
        end
        if saveXMLFile(targetId) == false then error("Could not save map placeables XML") end
        return {segmentCount = targetOutputIndex, gateSegmentIndex = insertedGateIndex}
    end)
    closeXml(sourceId)
    closeXml(targetId)
    if not ok then return false, result end
    return true, result
end

local function verifyPlan(plan)
    local xmlId = loadXMLFile("mptFenceGateInsertVerify", plan.filename)
    if xmlId == nil or xmlId == 0 then return false, "Could not verify inserted gate" end
    local ok, result = pcall(function()
        local finalState, finalStateError = MPTXmlTransaction.readPlaceablesState(
            plan.filename,
            "mptFenceGateInsertFinalState"
        )
        if finalState == nil then error(finalStateError) end
        local expectedPlaceableCount = plan.placeableCount + (plan.gate.currentDesign and 0 or 1)
        if #finalState.entries ~= expectedPlaceableCount then
            error("Gate insertion changed the placeable count unexpectedly")
        end
        for index = 1, plan.placeableCount do
            if plan.entryIndex == nil then error("Edited fence placeable index is unavailable") end
            if index ~= (plan.entryIndex + 1)
                and finalState.entries[index].snapshot ~= plan.beforeEntries[index].snapshot then
                error(string.format("Gate insertion changed unrelated placeable(%d)", index - 1))
            end
        end
        local gateRoot = plan.root
        local gateIndex = nil
        if plan.gate.currentDesign then
            local count = getXMLNumOfElements(xmlId, plan.root) or 0
            for index = 0, count - 1 do
                local key = string.format("%s(%d)", plan.root, index)
                if getXMLString(xmlId, key .. "#id") == plan.gate.id
                    and getXMLString(xmlId, key .. "#start") == plan.gateStart
                    and getXMLString(xmlId, key .. "#end") == plan.gateEnd then
                    gateIndex = index + 1
                    break
                end
            end
        else
            local placeableKey = string.format("placeables.placeable(%d)", plan.placeableCount)
            if getXMLString(xmlId, placeableKey .. "#uniqueId") ~= plan.foreignUniqueId
                or getXMLString(xmlId, placeableKey .. "#filename") ~= plan.gate.placeableFilename then
                error("Foreign gate placeable could not be verified")
            end
            if plan.gate.sourceType == "mod"
                and getXMLString(xmlId, placeableKey .. "#modName") ~= plan.gate.modName then
                error("Foreign mod gate source could not be verified")
            end
            gateRoot = placeableKey .. ".newFence.segment"
            gateIndex = 1
        end
        if gateIndex == nil then error("Inserted gate segment could not be verified") end
        local gateKey = string.format("%s(%d)", gateRoot, gateIndex - 1)
        if getXMLString(xmlId, gateKey .. "#start") ~= plan.gateStart
            or getXMLString(xmlId, gateKey .. "#end") ~= plan.gateEnd then
            error("Inserted gate coordinates could not be verified")
        end
        return {
            gateSegmentIndex = gateIndex,
            segmentCount = getXMLNumOfElements(xmlId, plan.root) or 0,
            segments = readSegments(xmlId, plan.root),
            selectedUniqueId = plan.foreignUniqueId or plan.entry.uniqueId,
            selectedRuntimeKey = plan.foreignUniqueId == nil and plan.entry.runtimeKey or nil
        }
    end)
    closeXml(xmlId)
    if not ok then return false, result end
    return true, result
end

function MPTFenceGateEditor.execute(toolkit, plan)
    local ok, transaction = MPTXmlTransaction.execute(toolkit, {
        filename = plan.filename,
        backupErrorPrefix = "Could not create map placeables XML backup: ",
        preflight = function() return stillMatches(plan) end,
        revalidate = function() return stillMatches(plan) end,
        write = function() return writePlan(plan) end,
        writeErrorPrefix = "Fence gate insertion failed: ",
        verify = function() return verifyPlan(plan) end,
        restoredSuffix = "; the original map XML was restored from backup"
    })
    if not ok then return false, transaction end
    local result = transaction.verificationResult
    result.backupFilename = transaction.backupFilename
    return true, result
end
