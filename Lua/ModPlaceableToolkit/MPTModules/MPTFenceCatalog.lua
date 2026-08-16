-- Name: MPTFenceCatalog
-- Description: Fence selection catalog for creating independent new fence placeables
-- Hide: yes
-- Version: 1.0.0

MPTFenceCatalog = {}

function MPTFenceCatalog.getDefaultSegmentId(filename)
    if M79Utils.isBlank(filename) or not fileExists(filename) then
        return nil, "Fence XML is missing"
    end
    local loadOk, xmlId = pcall(loadXMLFile, "mptFenceCatalogSelection", filename)
    if not loadOk or xmlId == nil or xmlId == 0 then
        return nil, "Could not inspect selected fence XML"
    end
    local inspectOk, segmentId = pcall(function()
        local segmentIndex = 0
        while hasXMLProperty(xmlId, string.format("placeable.fence.segment(%d)", segmentIndex)) do
            local key = string.format("placeable.fence.segment(%d)", segmentIndex)
            local className = getXMLString(xmlId, key .. "#class") or "FenceSegment"
            local candidateId = getXMLString(xmlId, key .. "#id")
            if className ~= "FenceGate" and not M79Utils.isBlank(candidateId) then
                return candidateId
            end
            segmentIndex = segmentIndex + 1
        end
        return nil
    end)
    MPTXmlTransaction.closeXml(xmlId)
    if not inspectOk then return nil, "Could not inspect selected fence segments: " .. tostring(segmentId) end
    if segmentId == nil then return nil, "Fence definition has no normal segment" end
    return segmentId, nil
end

function MPTFenceCatalog.collect(toolkit)
    return MPTFenceGateCatalog.collectFences(toolkit)
end
