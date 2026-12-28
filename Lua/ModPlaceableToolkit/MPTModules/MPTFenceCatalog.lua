-- Name: MPTFenceCatalog
-- Description: Fence selection catalog for creating independent new fence placeables
-- Hide: yes
-- Version: 1.0.1

MPTFenceCatalog = {}

function MPTFenceCatalog.getDefaultSegmentId(filename)
    if M79Utils.isBlank(filename) or not fileExists(filename) then
        return nil, MPTLocalization.message("missingFenceXml")
    end
    local ok, id, err = pcall(MPTFencePreview.getCatalogSegmentId, filename)
    if not ok then return nil, MPTLocalization.message("inspectFence") end
    return id, err
end

function MPTFenceCatalog.collect(toolkit)
    return MPTFenceGateCatalog.collectFences(toolkit)
end
