-- Name: MPTFenceCatalog
-- Description: Fence selection catalog for creating independent new fence placeables
-- Hide: yes
-- Version: 1.0.0

MPTFenceCatalog = {}

function MPTFenceCatalog.getDefaultSegmentId(filename)
    if M79Utils.isBlank(filename) or not fileExists(filename) then
        return nil, "Fence XML is missing"
    end
    local ok, id, err = pcall(MPTFencePreview.getCatalogSegmentId, filename)
    if not ok then return nil, "Could not inspect selected fence XML" end
    return id, err
end

function MPTFenceCatalog.collect(toolkit)
    return MPTFenceGateCatalog.collectFences(toolkit)
end
