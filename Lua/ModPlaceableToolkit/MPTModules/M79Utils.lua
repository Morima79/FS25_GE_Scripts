-- Author:Morima79
-- Name:M79Utils
-- Description: Helper Functions
-- Icon:
-- Hide: yes
-- Version: 1.0.1

source("editorUtils.lua")
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
source(gamePath .. "dataS/scripts/xml/XMLManager.lua")

M79Utils = {}

function M79Utils.isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

function M79Utils.getFenceSegmentRoot(placeableKey, auxiliary)
    return placeableKey .. (auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment")
end

function M79Utils.getGeneratedPlaceableUniqueIdIdentity(uniqueId)
    if type(uniqueId) ~= "string" then return nil end
    if (uniqueId:match("^placeable") ~= nil or uniqueId:match("^preplaced_") ~= nil)
        and #uniqueId > 32 then
        local identity = string.sub(uniqueId, -32)
        if identity:match("^[%da-fA-F]+$") ~= nil then
            return string.lower(identity)
        end
    end
    return nil
end

function M79Utils.getPlaceableUniqueIdComparisonKey(uniqueId)
    local identity = M79Utils.getGeneratedPlaceableUniqueIdIdentity(uniqueId)
    if identity ~= nil then
        return "generated:" .. identity
    end
    return "literal:" .. tostring(uniqueId or "")
end

function M79Utils.toBool(v)
    if type(v) == "boolean" then return v end
    if type(v) == "string" then return (v == "true" or v == "1") end
    if type(v) == "number" then return v ~= 0 end
    return false
end

function M79Utils.normalizeSlashes(p)
    return (p or ""):gsub("\\", "/"):gsub("//+", "/")
end

function M79Utils.ensureTrailingSlash(p)
    p = M79Utils.normalizeSlashes(p or "")
    if p ~= "" and p:sub(-1) ~= "/" then p = p .. "/" end
    return p
end

function M79Utils.dirname(path)
    path = M79Utils.normalizeSlashes(path)
    return path:match("^(.*)/[^/]*$") or ""
end

function M79Utils.absolutePickerPath(path)
    if type(path) ~= "string" then return nil end
    path = path:gsub("\\", "/")
    if path:find("[%z\1-\31]") or path:sub(1, 4) == "//?/" or path:sub(1, 4) == "//./" then return nil end
    if not (path:match("^%a:/") or path:match("^//[^/]+/[^/]+/") or path:match("^/[^/]")) then
        return nil
    end
    local prefix = path:sub(1, 2) == "//" and "/" or ""
    path = prefix .. path:gsub("/+", "/")
    for segment in path:gmatch("[^/]+") do
        if segment == "." or segment == ".." then return nil end
    end
    return path
end

function M79Utils.isAbsolutePath(path)
    path = M79Utils.normalizeSlashes(path)
    return path:match("^%a:/") ~= nil or path:sub(1, 1) == "/"
end

function M79Utils.joinPath(basePath, relativePath)
    basePath = M79Utils.ensureTrailingSlash(basePath)
    relativePath = M79Utils.normalizeSlashes(relativePath):gsub("^/+", "")
    return M79Utils.normalizeSlashes(basePath .. relativePath)
end

-- Expecting: $moddir$<ModName>/<relPathInMod>
function M79Utils.parseModDirFilename(filename)
    if filename == nil then return nil, nil end
    if filename:sub(1, 8) ~= "$moddir$" then return nil, nil end

    local rest = filename:sub(9) -- after $moddir$
    rest = rest:gsub("\\", "/")
    rest = rest:gsub("^/+", "")

    local modName, rel = rest:match("^([^/]+)/(.+)$")
    return modName, rel
end

function M79Utils.radToDeg(r) return (r or 0) * 180 / math.pi end

local function normalizeRoundedZero(value, threshold)
    value = value or 0
    return math.abs(value) < threshold and 0 or value
end

function M79Utils.fmtVec3(x, y, z)
    return string.format(
        "%.3f %.3f %.3f",
        normalizeRoundedZero(x, 0.0005),
        normalizeRoundedZero(y, 0.0005),
        normalizeRoundedZero(z, 0.0005)
    )
end

function M79Utils.fmtPos(x, y, z) return M79Utils.fmtVec3(x, y, z) end

function M79Utils.fmtRotation(x, y, z)
    return string.format(
        "%.2f %.2f %.2f",
        normalizeRoundedZero(x, 0.005),
        normalizeRoundedZero(y, 0.005),
        normalizeRoundedZero(z, 0.005)
    )
end

function M79Utils.fmtRotDeg(rx, ry, rz)
    return M79Utils.fmtRotation(M79Utils.radToDeg(rx), M79Utils.radToDeg(ry), M79Utils.radToDeg(rz))
end

function M79Utils.degToRad(d)
    return (d or 0) * math.pi / 180
end

-- Callers use the first component as the validity check for the whole vector.
local function finiteCoordinate(value)
    return value ~= nil and math.abs(value) < math.huge
end

function M79Utils.parseVec3(str)
    if type(str) ~= "string" then return nil end
    local a, b, c = str:match("^%s*([%-%d%.]+)%s+([%-%d%.]+)%s+([%-%d%.]+)%s*$")
    a, b, c = tonumber(a), tonumber(b), tonumber(c)
    if finiteCoordinate(a) and finiteCoordinate(b) and finiteCoordinate(c) then return a, b, c end
    return nil
end

function M79Utils.normalizeVec3(str)
    local x, y, z = M79Utils.parseVec3(str)
    if x == nil then
        return nil
    end
    return M79Utils.fmtVec3(x, y, z)
end

function M79Utils.normalizePosition(str)
    return M79Utils.normalizeVec3(str)
end

function M79Utils.normalizeRotation(str)
    local x, y, z = M79Utils.parseVec3(str)
    if x == nil then
        return nil
    end
    return M79Utils.fmtRotation(x, y, z)
end

function M79Utils.parseVec2(str)
    if type(str) ~= "string" then return nil end
    local a, b = str:match("^%s*([%-%d%.]+)%s+([%-%d%.]+)%s*$")
    a, b = tonumber(a), tonumber(b)
    if finiteCoordinate(a) and finiteCoordinate(b) then return a, b end
    return nil
end

function M79Utils.selectAndRefresh(node)
    clearSelection()
    addSelection(node)
    refreshViewport(true)
end

function M79Utils.getPlaceableDisplayName(entry, fallback)
    entry = entry or {}
    local name = entry.displayName or entry.nameL10nKey or entry.fallbackDisplayName
    if name ~= nil and not string.isNilOrWhitespace(tostring(name)) then
        return tostring(name)
    end

    local filename = entry.filename or entry.xmlFilename
    if (filename == nil or string.isNilOrWhitespace(filename)) and entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
        filename = getUserAttribute(entry.sceneNode, "xmlFilename")
    end
    if filename ~= nil and not string.isNilOrWhitespace(filename) then
        local shortFilename = M79Utils.normalizeSlashes(filename):match("([^/]+)$") or filename
        return shortFilename:gsub("%.[Xx][Mm][Ll]$", "")
    end
    return fallback or MPTLocalization.text("unnamed")
end

function M79Utils.isValidNode(node)
    return node ~= nil and node ~= 0 and entityExists(node)
end
