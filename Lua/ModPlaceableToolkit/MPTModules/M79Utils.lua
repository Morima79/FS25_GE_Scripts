-- Author:Morima79
-- Name:M79Utils
-- Description: Helper Functions
-- Icon:
-- Hide: yes
-- Version: 1.0.0

source("editorUtils.lua")
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
source(gamePath .. "dataS/scripts/xml/XMLManager.lua")

M79Utils = {}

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

local function normalizeRoundedZero(value)
    value = value or 0
    return math.abs(value) < 0.0005 and 0 or value
end

function M79Utils.fmtVec3(x, y, z)
    return string.format(
        "%.3f %.3f %.3f",
        normalizeRoundedZero(x),
        normalizeRoundedZero(y),
        normalizeRoundedZero(z)
    )
end

function M79Utils.fmtPos(x, y, z) return M79Utils.fmtVec3(x, y, z) end

function M79Utils.fmtRotDeg(rx, ry, rz)
    return M79Utils.fmtVec3(M79Utils.radToDeg(rx), M79Utils.radToDeg(ry), M79Utils.radToDeg(rz))
end

function M79Utils.degToRad(d)
    return (d or 0) * math.pi / 180
end

function M79Utils.parseVec3(str)
    if str == nil then return nil end
    local a, b, c = str:match("^%s*([%-%d%.]+)%s+([%-%d%.]+)%s+([%-%d%.]+)%s*$")
    if a == nil then return nil end
    return tonumber(a), tonumber(b), tonumber(c)
end

function M79Utils.normalizeVec3(str)
    local x, y, z = M79Utils.parseVec3(str)
    if x == nil then
        return nil
    end
    return M79Utils.fmtVec3(x, y, z)
end

function M79Utils.parseVec2(str)
    if str == nil then return nil end
    local a, b = str:match("^%s*([%-%d%.]+)%s+([%-%d%.]+)%s*$")
    if a == nil then return nil end
    return tonumber(a), tonumber(b)
end

function M79Utils.selectAndRefresh(node)
    clearSelection()
    addSelection(node)
    refreshViewport(true)
end

function M79Utils.getPlaceableDisplayName(entry)
    entry = entry or {}
    local name = entry.displayName or entry.nameL10nKey or entry.fallbackDisplayName
    if name ~= nil and not string.isNilOrWhitespace(tostring(name)) then
        return tostring(name)
    end

    local filename = entry.filename
    if (filename == nil or string.isNilOrWhitespace(filename)) and entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
        filename = getUserAttribute(entry.sceneNode, "xmlFilename")
    end
    if filename ~= nil and not string.isNilOrWhitespace(filename) then
        local shortFilename = M79Utils.normalizeSlashes(filename):match("([^/]+)$") or filename
        return shortFilename:gsub("%.[Xx][Mm][Ll]$", "")
    end
    return "(unnamed)"
end

function M79Utils.setOptString(xmlFile, baseKey, attrName, value)
    local path = baseKey .. "#" .. attrName
    if value == nil or string.isNilOrWhitespace(value) then
        if xmlFile:hasProperty(path) then
            xmlFile:removeProperty(path)
        end
        return
    end
    xmlFile:setString(path, value)
end

function M79Utils.setOptBool(xmlFile, baseKey, attrName, value)
    local path = baseKey .. "#" .. attrName
    if value == nil or value == false then
        if xmlFile:hasProperty(path) then
            xmlFile:removeProperty(path)
        end
        return
    end
    xmlFile:setBool(path, M79Utils.toBool(value) == true)
end

function M79Utils.setOptInt(xmlFile, baseKey, attrName, value)
    local path = baseKey .. "#" .. attrName
    if value == nil or value == -1 then
        if xmlFile:hasProperty(path) then
            xmlFile:removeProperty(path)
        end
        return
    end
    xmlFile:setInt(path, tonumber(value) or 0)
end
