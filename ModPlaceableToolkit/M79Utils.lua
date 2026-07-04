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

function M79Utils.getUA(node, key, default)
    local v = getUserAttribute(node, key)
    if v == nil then return default end
    return v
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

function M79Utils.luaPatternEscape(s)
    return (s or ""):gsub("([^%w])", "%%%1")
end

function M79Utils.dirname(path)
    path = M79Utils.normalizeSlashes(path)
    return path:match("^(.*)/[^/]*$") or ""
end

function M79Utils.makeRelativeToRoot(absPath, rootPath)
    absPath = M79Utils.normalizeSlashes(absPath)
    rootPath = M79Utils.normalizeSlashes(rootPath)
    local tmp = absPath:sub(1, #rootPath)
    if tmp == rootPath then
        return absPath:sub(#rootPath + 1)
    end
    return absPath
end

function M79Utils.splitFirstPathSegment(relPath)
    relPath = M79Utils.normalizeSlashes(relPath)
    local first, rest = relPath:match("^([^/]+)/?(.*)$")
    if first == nil then return nil, nil end
    if rest == "" then rest = nil end
    return first, rest
end

function M79Utils.buildModPlaceableFilename(modName, relXml)
    return "$moddir$" .. modName .. "/" .. M79Utils.normalizeSlashes(relXml)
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

-- Resolve I3D path from a placeable xml "placeable.base.filename"
-- Needs: modRoot (extractRoot/modName), placeableXmlAbs (absolute)
function M79Utils.resolveI3DFromPlaceableXml(modRoot, placeableXmlAbs, i3dFilename)
    modRoot = M79Utils.normalizeSlashes(modRoot)
    placeableXmlAbs = M79Utils.normalizeSlashes(placeableXmlAbs)
    i3dFilename = M79Utils.normalizeSlashes(i3dFilename)

    if i3dFilename:sub(1, 8) == "$moddir$" then
        local rel = i3dFilename:sub(9)
        if rel:sub(1, 1) == "/" then rel = rel:sub(2) end
        return modRoot .. "/" .. rel
    elseif i3dFilename:sub(1, 1) == "$" then
        return gamePath .. i3dFilename:sub(2)
    else
        -- Die relativen Pfade starten immer vom ModRoot aus
        return modRoot .. "/" .. i3dFilename
    end
end

function M79Utils.radToDeg(r) return (r or 0) * 180 / math.pi end

function M79Utils.fmtPos(x, y, z) return string.format("%.3f %.3f %.3f", x or 0, y or 0, z or 0) end

function M79Utils.fmtRotDeg(rx, ry, rz) return string.format("%.2f %.2f %.2f", M79Utils.radToDeg(rx), M79Utils.radToDeg(ry), M79Utils.radToDeg(rz)) end

function M79Utils.degToRad(d)
    return (d or 0) * math.pi / 180
end

function M79Utils.parseVec3(str)
    if str == nil then return nil end
    local a, b, c = str:match("^%s*([%-%d%.]+)%s+([%-%d%.]+)%s+([%-%d%.]+)%s*$")
    if a == nil then return nil end
    return tonumber(a), tonumber(b), tonumber(c)
end

function M79Utils.getOrCreateGroup(groupName)
    local root = getRootNode()
    local node = getChild(root, groupName)
    if node == nil or node == 0 then
        node = createTransformGroup(groupName)
        link(root, node)
    end
    return node
end

function M79Utils.selectAndRefresh(node)
    clearSelection()
    addSelection(node)
    refreshViewport(true)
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
