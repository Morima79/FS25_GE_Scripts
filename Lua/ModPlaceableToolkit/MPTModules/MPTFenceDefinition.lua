-- Name: MPTFenceDefinition
-- Description: Fence segment snapshots and mapped geometry data
-- Hide: yes

MPTFenceDefinition = {}

local isBlank = M79Utils.isBlank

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

function MPTFenceDefinition.clearFenceDefinitionCache()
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

local function swingRadius(xmlId, gate, length)
    local leaves = 0
    local part = gate .. ".animatedObject.animation.part"
    local i = 0
    while hasXMLProperty(xmlId, part .. "(" .. i .. ")") do
        local key = part .. "(" .. i .. ").keyFrame"
        local j, initial = 0, nil
        while hasXMLProperty(xmlId, key .. "(" .. j .. ")") do
            local _, yaw = M79Utils.parseVec3(getXMLString(xmlId, key .. "(" .. j .. ")#rotation") or "")
            if yaw and initial and math.abs(yaw-initial) > 1 then
                leaves = leaves + 1
                break
            end
            initial = initial or yaw
            j = j + 1
        end
        i = i + 1
    end
    if leaves == 0 then return 0 end
    return length / (leaves == 2 and 2 or 1)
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
            segment.maxSlopeAngle = getXMLFloat(xmlId, key .. "#maxSlopeAngle") or 45
            segment.maxVerticalAngle = getXMLFloat(xmlId, key .. "#maxVerticalAngle")
            if segment.class == "FenceGate" then
                segment.nodeName = getXMLString(xmlId, key .. ".gate#node")
                segment.length = getXMLFloat(xmlId, key .. ".gate#length")
                segment.swingRadius = swingRadius(xmlId, key .. ".gate", segment.length or 2)
            else
                segment.maxScale = getXMLFloat(xmlId, key .. ".panels#maxScale") or 1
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
function MPTFenceDefinition.getCatalogSegments(filename, xmlId)
    local key = M79Utils.normalizeSlashes(filename)
    if catalogSegments[key] ~= nil then return catalogSegments[key] end
    if xmlId == nil then
        local handle = loadXMLFile("mptFenceCatalogSelection", filename)
        if handle == nil or handle == 0 then return nil, MPTLocalization.message("inspectFence") end
        local ok, result = pcall(MPTFenceDefinition.getCatalogSegments, filename, handle)
        MPTXmlTransaction.closeXml(handle)
        if not ok then return nil, result end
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
    if xmlFile == nil then return nil, MPTLocalization.message("loadFenceXml", "path", xmlFilename) end
    local ok, definition = pcall(readDefinition, xmlFile.handle)
    if ok and not xmlFile:hasProperty("placeable.parentFile") and catalogSegments[key] == nil then
        catalogSegments[key] = definition.segments
    end
    xmlFile:delete()
    if not ok then return nil, definition end
    fenceDefinitions[key] = definition
    return definition
end

function MPTFenceDefinition.getSegmentTemplates(xmlFilename)
    local definition = getFenceDefinition(xmlFilename)
    if not definition then return nil end
    local templates = {}
    for _, segment in ipairs(definition.segments) do templates[segment.id] = segment end
    return templates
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

function MPTFenceDefinition.readFenceData(xmlFilename, i3dMappings, classesOnly)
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
                swingRadius = segment.swingRadius, maxVerticalAngle = segment.maxVerticalAngle,
                maxSlopeAngle = segment.maxSlopeAngle,
                nodePath = resolveFenceNodePath(segment.nodeName, mappings)
            }
        else
            data[segment.id] = {
                class = "FenceSegment", maxScale = segment.maxScale, maxSlopeAngle = segment.maxSlopeAngle,
                poles = resolveParts(segment.poles, mappings), panels = resolveParts(segment.panels, mappings)
            }
        end
    end
    definition.geometry[mappings] = data
    return data
end

local function firstNormalSegment(segments, requestedSegmentId)
    for _, segment in ipairs(segments) do
        if segment.class ~= "FenceGate" and (isBlank(requestedSegmentId) or requestedSegmentId == segment.id) then
            return segment
        end
    end
end

function MPTFenceDefinition.getCatalogSegmentId(filename, xmlId)
    local segments, err = MPTFenceDefinition.getCatalogSegments(filename, xmlId)
    if segments == nil then return nil, err end
    local segment = firstNormalSegment(segments)
    if segment == nil then return nil, MPTLocalization.message("noNormalSegment") end
    return segment.id
end

function MPTFenceDefinition.getSegmentInfo(xmlFilename, requestedSegmentId)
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
            minimumLength = panelLength * MPTFencePanels.minimumScale(maxScale)
        }
    end
    return nil, isBlank(requestedSegmentId)
        and MPTLocalization.message("noNormalSegment")
        or MPTLocalization.message("noSegmentId", "id", requestedSegmentId)
end

function MPTFenceDefinition.getDefaultSegmentInfo(xmlFilename)
    return MPTFenceDefinition.getSegmentInfo(xmlFilename, nil)
end

function MPTFenceDefinition.getDefaultSegmentId(xmlFilename)
    local info, infoError = MPTFenceDefinition.getDefaultSegmentInfo(xmlFilename)
    return info ~= nil and info.id or nil, infoError
end
