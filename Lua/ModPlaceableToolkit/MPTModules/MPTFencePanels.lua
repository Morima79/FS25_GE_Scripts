-- Name: MPTFencePanels
-- Description: Panel limits shared by preview placement, dragging and XML validation.
-- Hide: yes

MPTFencePanels = {}

local EPS = 0.00001
-- Ignore sub-millimetre excess only above an already complete panel run.
-- Allow for the float32 representation of the XML scale (e.g. 1.3).
local MAX_EXCESS = 0.0005
local SCALE_ROUNDOFF = 0.0000001

function MPTFencePanels.minimumScale(maximum)
    return math.max(0, 2 - maximum)
end

local function limits(data)
    local panel = data and data.panels and data.panels[1]
    if not panel or data.class == "FenceGate" then return end
    local base, scale = panel.length or 2, data.maxScale or 1
    if base <= 0 or scale < 1 then return end
    return base, MPTFencePanels.minimumScale(scale), scale
end

-- FS25 leaves all preceding panels at their nominal length. For an
-- unreachable length the preview shows the shorter run; editing can snap
-- to either side of the gap. Short runs need at least one complete panel.
function MPTFencePanels.layout(data, length)
    local base, minimum, maximum = limits(data)
    if not base then return end
    local n = math.floor(length / base)
    local rest = length - n * base
    local high = (n + minimum) * base
    -- Test the unrounded XML threshold first. With maxScale read as
    -- 1.299999952, LS25 uses eight panels at 17.400 m and nine at 17.400061 m.
    if rest > 0 and length >= high then
        return n + 1, math.max(minimum, rest / base)
    end
    -- LS25 extends a short first panel by up to 10 mm. Later panels require the full minimum.
    if n == 0 then
        if length >= high - 0.01 then return 1, minimum end
        return 0, minimum, nil, high
    end
    local low = (n - 1 + maximum) * base
    if length <= low + MAX_EXCESS + SCALE_ROUNDOFF then
        return n, math.min(maximum, 1 + rest / base)
    end
    -- Only a new repair target needs a safe millimetre for XML round trips.
    -- Rounding the threshold itself would reject valid existing segments.
    local target = math.ceil(high * 1000 - 1e-7) / 1000
    -- A rigid or nearly rigid panel may have no whole millimetre in range.
    if target > (n + maximum) * base then target = high end
    return n, maximum, low, target
end

local function distance(x, z, tx, tz)
    return math.sqrt((tx-x)^2 + (tz-z)^2)
end

-- Check the actual saved coordinates. Only compensate if serializing a
-- diagonal extension would drop its final panel again.
local function project(panel, ax, az, x, z, length, target)
    local function rounded(value)
        local ratio = value / length
        return tonumber(string.format("%.9f", ax + (x-ax)*ratio)),
            tonumber(string.format("%.9f", az + (z-az)*ratio))
    end
    local tx, tz = rounded(target)
    if target > length then
        local _, _, _, gap = MPTFencePanels.layout(panel, distance(ax, az, tx, tz))
        if gap then return rounded(target + 2e-9) end
    end
    return tx, tz
end

local function measure(segment, data, side, position)
    if not segment or not limits(data[segment.id]) then return end
    local x, _, z = M79Utils.parseVec3(segment[side])
    local px, _, pz = M79Utils.parseVec3(position)
    if not (x and z and px and pz) then return end
    local length = distance(x, z, px, pz)
    local _, _, low, high = MPTFencePanels.layout(data[segment.id], length)
    return {x=x, z=z, length=length, low=low, high=high, data=data[segment.id]}
end

local function nearest(span)
    if span.low and span.length - span.low <= span.high - span.length then return span.low end
    return span.high
end

-- Only move interior joints of a newly generated customizable section.
-- Work back from the last anchor so adjacent gaps can be resolved in turn.
function MPTFencePanels.fitSection(points, panel)
    local function span(i)
        local a, b = points[i], points[i+1]
        local length = distance(a.x, a.z, b.x, b.z)
        local _, _, low, high = MPTFencePanels.layout(panel, length)
        return {length=length, low=low, high=high}
    end
    local function move(i, anchor, neighbour, length, target)
        if i == 1 or i == #points then return false end
        local a, p = points[anchor], points[i]
        local x, z = project(panel, a.x, a.z, p.x, p.z, length, target)
        local other = points[neighbour]
        local _, _, _, gap = MPTFencePanels.layout(panel, distance(x, z, other.x, other.z))
        if gap and not span(math.min(i, neighbour)).high then return false end
        points[i] = {x=x, y=p.y, z=z, position=string.format("%.9f %.9f %.9f", x, p.y, z)}
        return true
    end
    for i = #points-1, 1, -1 do
        local s = span(i)
        if s.high and s.length > EPS then
            local target = nearest(s)
            if not move(i, i+1, i-1, s.length, target) then move(i+1, i, i+2, s.length, target) end
        end
    end
end

local function customizableStart(fence)
    local sections = fence and fence.sections or {}
    local last = sections[#sections]
    if not last or not last.customizable then return false end
    local fixed = 0
    for i = 1, #sections-1 do
        if sections[i].customizable then return false end
        fixed = fixed + #sections[i].nodes - 1
    end
    return fixed + 1
end

function MPTFencePanels.hasOpenStubs(segments, fence)
    local first = customizableStart(fence)
    if not first or #segments ~= first + 1 then return false end
    local fixed = first - 1
    local last = fence.sections[#fence.sections]
    local a, b = segments[fixed+1], segments[fixed+2]
    local matches = MPTFencePreview.topologyPositionsMatch
    return a.id == last.segmentId and b.id == last.segmentId
        and not (matches(a.start, b.start) or matches(a.start, b["end"])
            or matches(a["end"], b.start) or matches(a["end"], b["end"]))
end

-- Only compare neighbours inside the customizable run. Distinct fixed
-- sections and intentionally open start/end pieces have their own rules.
function MPTFencePanels.husbandryBreaks(segments, fence)
    local gaps = {}
    local first = customizableStart(fence)
    if not first or MPTFencePanels.hasOpenStubs(segments, fence) then return gaps end
    for i = first, #segments - 1 do
        local a, b = segments[i], segments[i+1]
        local ax, _, az = M79Utils.parseVec3(a["end"])
        local bx, _, bz = M79Utils.parseVec3(b.start)
        if ax and bx then
            local distance = math.sqrt((ax-bx)^2 + (az-bz)^2)
            if distance > 0.01 then table.insert(gaps, {index=i, distance=distance}) end
        end
    end
    return gaps
end

local function describe(length, target)
    local delta = target - length
    local value
    if math.abs(delta) < 0.001 then
        value = string.format("%.6f m → %.6f m (%+.3f mm)", length, target, delta*1000)
    else
        value = string.format("%.3f m → %.3f m (%+.1f cm)", length, target, delta*100)
    end
    if MPTLocalization.languageCode == "de" then value = value:gsub("%.", ",") end
    return value
end

-- Keep a free end on its original ray. At a joint consider corrections from
-- either neighbour, but never close one gap by opening another.
function MPTFencePanels.adjust(point, position, segments, data, auxiliary, terrain)
    local before, after = point.beforeSegmentIndex, point.afterSegmentIndex
    if not point.editable or point.isGatePoint or point.gateSegmentIndex
        or (auxiliary and (after == 1 or before == #segments)) then return end
    local a = measure(segments[before], data, "start", position)
    local b = measure(segments[after], data, "end", position)
    if (before and not a) or (after and not b) then return end
    local x, y, z = M79Utils.parseVec3(position)
    local best, blocked
    local function consider(span, other)
        if not span or not span.high then return end
        blocked = true
        if span.length <= EPS then return end
        local function candidate(target)
            if not target then return end
            local shift = math.abs(target - span.length)
            if best and shift >= best.shift - EPS then return end
            local tx, tz = project(span.data, span.x, span.z, x, z, span.length, target)
            if other then
                local _, _, _, gap = MPTFencePanels.layout(other.data, distance(tx, tz, other.x, other.z))
                if gap then return end
            end
            best = {x=tx, z=tz, shift=shift, text=describe(span.length, target)}
        end
        candidate(span.low)
        candidate(span.high)
    end
    consider(a, b)
    consider(b, a)
    if not best then return nil, nil, blocked end
    local height = MPTFencePreview.resolveTerrainHeight(terrain, best.x, best.z, y)
    return string.format("%.9f %.9f %.9f", best.x, height, best.z), best.text
end

-- Never split coincident ends of ambiguous branches or create new joins.
local function touchesBoundary(points, point, target)
    for _, other in ipairs(points) do
        if other ~= point and (MPTFencePreview.topologyPositionsMatch(point.position, other.position)
            or MPTFencePreview.topologyPositionsMatch(target, other.position)) then return true end
    end
    return false
end

-- Use the original links even for a foreign gate, which lives in another placeable.
-- Only the far side of the cut may move. Never repair unrelated gaps on insertion.
function MPTFencePanels.fitGateRemainder(plan, data, terrain)
    if not data or not plan.hasRemainder or plan.entry.fenceOpenedSeriesBreaks then return end
    local index, atStart = plan.targetIndex, plan.pointKind == "start"
    local original = plan.segments[index]
    local cut = {id=original.id, start=atStart and plan.gateEnd or original.start,
        ["end"]=atStart and original["end"] or plan.gateStart}
    local span = measure(cut, data, "start", cut["end"])
    if not span or not span.high or span.length <= EPS then return end
    local segments = {}
    for i, segment in ipairs(plan.segments) do
        if not data[segment.id] then return end
        segments[i] = segment
    end
    local points = MPTFencePreview.buildControlPoints(segments, data, plan.entry.runtimeKey,
        {allowOpenEnds=true})
    segments[index] = cut
    for _, point in ipairs(points) do
        if (atStart and point.beforeSegmentIndex == index)
            or (not atStart and point.afterSegmentIndex == index) then
            local target = MPTFencePanels.adjust(point, point.position, segments, data, plan.auxiliary, terrain)
            if not target or touchesBoundary(points, point, target) then return end
            local fitted = measure(cut, data, atStart and "start" or "end", target)
            if not fitted or fitted.high then return end
            return {position=target, before=point.beforeSegmentIndex, after=point.afterSegmentIndex}
        end
    end
end

-- If moving a joint would damage its neighbour, try the opposite free end
-- of the affected segment. Never drag a second joint or a gate along with it.
function MPTFencePanels.snap(point, points, segments, data, auxiliary, terrain)
    local target, delta, blocked = MPTFencePanels.adjust(point, point.position, segments, data, auxiliary, terrain)
    if target then
        if touchesBoundary(points, point, target) then return nil, nil, nil, true end
        return point, target, delta
    end
    if not blocked then return end
    local before, after = point.beforeSegmentIndex, point.afterSegmentIndex
    if before and after then
        local a = measure(segments[before], data, "start", point.position)
        local b = measure(segments[after], data, "end", point.position)
        if a and b and (a.high ~= nil) ~= (b.high ~= nil) then
            for _, other in ipairs(points) do
                if (a.high and other.afterSegmentIndex == before and not other.beforeSegmentIndex)
                    or (b.high and other.beforeSegmentIndex == after and not other.afterSegmentIndex) then
                    target, delta = MPTFencePanels.adjust(other, other.position, segments, data, auxiliary, terrain)
                    if target then
                        if touchesBoundary(points, other, target) then return nil, nil, nil, true end
                        return other, target, delta
                    end
                end
            end
        end
    end
    return nil, nil, nil, true
end

function MPTFencePanels.scan(entry, auxiliary, segments, data, result, groups, terrain)
    local gaps, complete = {}, true
    for i, segment in ipairs(segments) do
        local span = measure(segment, data, "start", segment["end"])
        if span and span.high then
            table.insert(gaps, {index=i, span=span})
        elseif not span and not (data[segment.id] and data[segment.id].class == "FenceGate") then
            complete = false
            table.insert(result.issues, {severity="warning", code="FENCE_PANEL_UNRESOLVED", entry=entry,
                runtimeKey=entry.runtimeKey, message=MPTLocalization.message("panelUnresolved",
                    "name", M79Utils.getPlaceableDisplayName(entry), "reason", tostring(segment.id))})
            result.warnings = result.warnings + 1
        end
    end
    if #gaps == 0 then return 0 end
    local points = MPTFencePreview.buildControlPoints(segments, data, entry.runtimeKey,
        {allowOpenEnds=true, allowGatePoints=true})
    local starts, ends, reserved, repairs = {}, {}, {}, {}
    for _, point in ipairs(points) do
        if point.beforeSegmentIndex then ends[point.beforeSegmentIndex] = point end
        if point.afterSegmentIndex then starts[point.afterSegmentIndex] = point end
    end
    local status = entry.status or {}
    local function plan(point)
        if not complete or not point or status.missingUniqueId or status.duplicateUniqueId or status.duplicateUniqueIdIdentity
            or status.invalidFenceSegments or entry.fenceOpenedSeriesBreaks then return end
        local before, after = point.beforeSegmentIndex, point.afterSegmentIndex
        if reserved[before] or reserved[after] then return end
        local target = MPTFencePanels.adjust(point, point.position, segments, data, auxiliary, terrain)
        if not target then return end
        if touchesBoundary(points, point, target) then return end
        if before then reserved[before] = point end
        if after then reserved[after] = point end
        point.position = target
        table.insert(repairs, point)
    end
    local label = string.format("[%03d] %s", entry.index, M79Utils.getPlaceableDisplayName(entry))
    for _, gap in ipairs(gaps) do
        local i, span = gap.index, gap.span
        if not reserved[i] then
            local first, second = ends[i], starts[i]
            if second and not second.beforeSegmentIndex and first and first.afterSegmentIndex then
                first, second = second, first
            end
            plan(first)
            if not reserved[i] then plan(second) end
        end
        local point = reserved[i]
        local target, action = nearest(span), MPTLocalization.text("panelManual")
        if point then
            local atEnd = point.beforeSegmentIndex == i
            action = atEnd and MPTLocalization.text("endPoint") or MPTLocalization.text("startPoint")
            target = measure(segments[i], data, atEnd and "start" or "end", point.position).length
        end
        local message = MPTLocalization.message("panelGap", "name", label, "index", i,
            "delta", describe(span.length, target), "plan", action)
        table.insert(result.issues, {severity="warning", code="FENCE_PANEL_GAP", message=message,
            entry=entry, runtimeKey=entry.runtimeKey, uniqueId=entry.uniqueId})
        result.warnings = result.warnings + 1
    end
    if #repairs > 0 then
        table.insert(groups, {entry=entry, auxiliary=auxiliary, points=repairs, rebuildControlPoints=true, checkRepairLayout=true})
    end
    return #repairs
end
