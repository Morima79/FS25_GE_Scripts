-- Author: Morima79
-- Name: MPTValidation
-- Description: Read-only validation and XML backup support for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTValidation = {}

local function isBlank(value)
    return value == nil or string.isNilOrWhitespace(value)
end

local function addIssue(result, severity, code, message, entry, node)
    table.insert(result.issues, {
        severity = severity,
        code = code,
        message = message,
        uniqueId = entry ~= nil and entry.uniqueId or nil,
        runtimeKey = entry ~= nil and entry.runtimeKey or nil,
        entry = entry,
        node = node
    })
    result[severity == "error" and "errors" or "warnings"] = result[severity == "error" and "errors" or "warnings"] + 1
end

local function transformsDiffer(entry, node)
    local px, py, pz = M79Utils.parseVec3(entry.position)
    local rx, ry, rz = M79Utils.parseVec3(entry.rotation)
    if px == nil or rx == nil then return false end
    local nx, ny, nz = getWorldTranslation(node)
    local nrx, nry, nrz = getWorldRotation(node)
    local epsilonPosition = 0.0005
    local epsilonRotation = 0.005
    return math.abs(px - nx) > epsilonPosition or math.abs(py - ny) > epsilonPosition or math.abs(pz - nz) > epsilonPosition
        or math.abs(rx - M79Utils.radToDeg(nrx)) > epsilonRotation
        or math.abs(ry - M79Utils.radToDeg(nry)) > epsilonRotation
        or math.abs(rz - M79Utils.radToDeg(nrz)) > epsilonRotation
end

local function scanDependencies(toolkit, result)
    local modDescFilename = toolkit.settings.modDescFilename
    if isBlank(modDescFilename) or not fileExists(modDescFilename) then return end
    local xmlFile = XMLFile.load("mptValidationModDesc", modDescFilename)
    if xmlFile == nil then return end

    local required = {}
    local ownModName = M79Utils.dirname(M79Utils.normalizeSlashes(modDescFilename)):match("([^/]+)$")
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        if entry.sourceType == "mod" and not isBlank(entry.modName) and entry.modName ~= ownModName then required[entry.modName] = true end
    end
    local existing = {}
    local dependencyRoot = xmlFile:hasProperty("modDesc.dependencies") and "modDesc.dependencies" or "dependencies"
    for _, key in xmlFile:iterator(dependencyRoot .. ".dependency") do
        local modName = xmlFile:getString(key)
        if not isBlank(modName) then existing[modName] = true end
    end
    xmlFile:delete()

    for modName, _ in pairs(required) do
        if not existing[modName] then addIssue(result, "error", "MISSING_DEPENDENCY", "Missing dependency: " .. modName) end
    end
    for modName, _ in pairs(existing) do
        if not required[modName] then addIssue(result, "warning", "UNUSED_DEPENDENCY", "Unused dependency retained: " .. modName) end
    end
end

function MPTValidation.scan(toolkit)
    local result = {issues = {}, errors = 0, warnings = 0}
    local knownCodes = {}
    for _, issue in ipairs(toolkit.validationIssues or {}) do
        addIssue(result, issue.severity or "error", issue.code or "UNKNOWN", issue.message or "Validation issue", (toolkit.placeablesByRuntimeKey or {})[issue.runtimeKey], nil)
        knownCodes[(issue.code or "UNKNOWN") .. ":" .. tostring(issue.uniqueId or issue.runtimeKey or "")] = true
    end

    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        local status = entry.status or {}
        if status.missingUniqueId and not knownCodes["MISSING_UNIQUE_ID:"] then addIssue(result, "warning", "MISSING_UNIQUE_ID", "Entry has no uniqueId", entry) end
        if status.duplicateUniqueId then addIssue(result, "error", "DUPLICATE_UNIQUE_ID", "Entry uses a duplicate uniqueId", entry) end
        if status.missingMod then addIssue(result, "error", "MISSING_MOD", "Extracted mod directory is missing", entry) end
        if not status.previewLoaded then addIssue(result, "warning", "MISSING_PREVIEW", "Placeable is not loaded in the Scenegraph", entry) end
        if not entry.isFence and status.previewLoaded and entry.sceneNode ~= nil and entityExists(entry.sceneNode) and transformsDiffer(entry, entry.sceneNode) then
            addIssue(result, "warning", "TRANSFORM_CHANGED", "Scenegraph transform differs from placeables.xml", entry, entry.sceneNode)
        end
    end

    for _, preview in ipairs(MPTPreviewManager.collectPreviewNodes(true)) do
        local runtimeKey = getUserAttribute(preview.node, "mptRuntimeKey")
        local uniqueId = getUserAttribute(preview.node, "uniqueId")
        local isAuxiliary = M79Utils.toBool(getUserAttribute(preview.node, "mptAuxiliaryPreview"))
        if not isAuxiliary and (isBlank(runtimeKey) or toolkit.placeablesByRuntimeKey[runtimeKey] == nil) and (isBlank(uniqueId) or toolkit.placeablesByUniqueId[uniqueId] == nil) then
            addIssue(result, "warning", "ORPHAN_PREVIEW", "Preview has no matching XML entry", nil, preview.node)
        end
    end

    local temporaryCount = #MPTPreviewManager.collectPreviewNodes(false)
    if temporaryCount > 0 then addIssue(result, "error", "TEMP_PREVIEWS_PRESENT", string.format("%d temporary previews must be cleared before release", temporaryCount)) end
    if MPTPreviewManager.getLegacyRoot() ~= nil then addIssue(result, "warning", "LEGACY_PREVIEW_ROOT", "Legacy ModPlaceables root is present") end
    scanDependencies(toolkit, result)
    return result
end

local function pruneXmlBackups(directory, keepCount, protectedFilename)
    if keepCount == nil or keepCount < 1 then
        return 0, nil
    end
    if Files == nil or type(Files.getFilesRecursive) ~= "function" then
        return 0, "GIANTS Files.getFilesRecursive API is not available"
    end
    if type(deleteFile) ~= "function" then
        return 0, "GIANTS deleteFile API is not available"
    end

    local normalizedDirectory = string.lower(M79Utils.normalizeSlashes(directory)):gsub("/+$", "")
    local ok, files = pcall(Files.getFilesRecursive, directory)
    if not ok or type(files) ~= "table" then
        return 0, "Could not enumerate backup folder: " .. tostring(files)
    end

    local backups = {}
    for _, file in ipairs(files) do
        local path = type(file) == "table" and file.path or nil
        local filenameOnly = type(file) == "table" and file.filename or nil
        if type(file) == "table" and not file.isDirectory and not isBlank(path) and not isBlank(filenameOnly) then
            local fileDirectory = string.lower(M79Utils.normalizeSlashes(M79Utils.dirname(path))):gsub("/+$", "")
            local isToolkitBackup = filenameOnly:match("^placeables_bak_%d%d%d%d%d%d%d%d_%d%d%d%d%d%d%.xml$") ~= nil
                or filenameOnly:match("^placeables_bak_%d%d%d%d%d%d%d%d_%d%d%d%d%d%d_%d+%.xml$") ~= nil
            if fileDirectory == normalizedDirectory and isToolkitBackup then
                table.insert(backups, path)
            end
        end
    end

    table.sort(backups, function(left, right)
        return string.lower(M79Utils.normalizeSlashes(left)) > string.lower(M79Utils.normalizeSlashes(right))
    end)

    local protectedKey = string.lower(M79Utils.normalizeSlashes(protectedFilename))
    local keep = {[protectedKey] = true}
    local kept = 1
    for _, backupFilename in ipairs(backups) do
        local backupKey = string.lower(M79Utils.normalizeSlashes(backupFilename))
        if not keep[backupKey] and kept < keepCount then
            keep[backupKey] = true
            kept = kept + 1
        end
    end

    local deleted = 0
    local failures = {}
    for _, backupFilename in ipairs(backups) do
        local backupKey = string.lower(M79Utils.normalizeSlashes(backupFilename))
        if not keep[backupKey] then
            local deleteOk, deleteResult = pcall(deleteFile, backupFilename)
            if deleteOk and deleteResult ~= false and not fileExists(backupFilename) then
                deleted = deleted + 1
            else
                table.insert(failures, backupFilename)
            end
        end
    end

    if #failures > 0 then
        return deleted, string.format("Could not delete %d old backup(s)", #failures)
    end
    return deleted, nil
end

function MPTValidation.createXmlBackup(filename, options)
    options = options or {}
    if isBlank(filename) or not fileExists(filename) then return nil, "placeables.xml is missing" end
    local directory = not isBlank(options.backupFolder) and options.backupFolder or M79Utils.dirname(filename)
    local backupBase = M79Utils.joinPath(directory, "placeables_bak_" .. getDate("%Y%m%d_%H%M%S"))
    local backupFilename = backupBase .. ".xml"
    local suffix = 2
    while fileExists(backupFilename) do
        backupFilename = string.format("%s_%d.xml", backupBase, suffix)
        suffix = suffix + 1
    end

    -- The GE deliberately restricts io.open to write mode. copyFile is the
    -- engine-provided binary-safe way to preserve the complete XML document.
    if type(copyFile) ~= "function" then
        return nil, "GIANTS copyFile API is not available"
    end

    local ok, result = pcall(copyFile, filename, backupFilename, false)
    if not ok then
        ok, result = pcall(copyFile, filename, backupFilename)
    end
    if not ok or result == false or not fileExists(backupFilename) then
        if fileExists(backupFilename) then deleteFile(backupFilename) end
        return nil, "Could not copy source XML: " .. tostring(result)
    end

    local deleted, cleanupError = pruneXmlBackups(directory, options.maxBackups, backupFilename)
    return backupFilename, nil, {
        deleted = deleted,
        cleanupError = cleanupError
    }
end
