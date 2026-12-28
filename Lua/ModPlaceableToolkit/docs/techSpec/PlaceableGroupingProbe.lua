-- Hide: yes
-- T96 feasibility probe for GIANTS Editor. No map access, disk writes or scene changes. Load the toolkit modules first.
-- Only scan the normalized XML returned by GE, never an arbitrary file.
local function withXml(text, inspect)
    local id = loadXMLFileFromMemory("t96Probe", text)
    assert(id and id ~= 0, "Invalid fixture")
    local ok, result = pcall(inspect, id)
    delete(id)
    if not ok then error(result, 0) end
    return result
end

local function scan(id)
    local count = getXMLNumOfElements(id, "placeables.placeable")
    local groups, warning = MPTPlaceableGroups.read(id, count)
    assert(not warning, tostring(warning))
    return {count = count, groups = groups or {}, xml = saveXMLFileToMemory(id)}
end

local fixture = [[<placeables version="2">
    <!-- Keep <placeable/> -->
    <placeable uniqueId="a" displayName="&lt;!-- g:Fake --&gt;"/>
    <!-- g:Hof Süd -->
    <placeable uniqueId="b"><!-- g:Nested --><newFence><segment id="SEGMENT"/></newFence></placeable>
    <placeable uniqueId="c"/>
    <!-- g: -->
    <placeable uniqueId="d"/>
</placeables>]]

local original = withXml(fixture, scan)
assert(original.count == 4)
assert(original.groups[0] == nil and original.groups[1].name == "Hof Süd")
assert(original.groups[2].name == "Hof Süd" and original.groups[3] == nil)

-- Insert at a known element boundary in a disposable string, then let GE parse it again.
local offset = assert(original.xml:find('<placeable uniqueId="c"', 1, true))
local candidate = original.xml:sub(1, offset - 1) .. "<!-- g:West -->" .. original.xml:sub(offset)
local split = withXml(candidate, scan)
assert(split.groups[1].name == "Hof Süd" and split.groups[2].name == "West" and split.groups[3] == nil)
assert(withXml(split.xml, scan).xml == split.xml)
local appended = withXml(split.xml, function(id)
    setXMLString(id, "placeables.placeable(4)#uniqueId", "e")
    return scan(id)
end)
assert(appended.count == 5 and appended.groups[4] == nil)
local removed = withXml(split.xml, function(id)
    removeXMLProperty(id, "placeables.placeable(1)")
    return scan(id)
end)
assert(removed.count == 3 and removed.groups[1].name == "West" and removed.groups[2] == nil)
assert(removed.xml:find("g:Hof Süd", 1, true))
local unclosed = fixture:gsub("<!%-%- g: %-%->", "")
assert(not pcall(withXml, unclosed, scan))
print("[T96] PASS: read, split, round trip, append, empty group and missing end marker")
