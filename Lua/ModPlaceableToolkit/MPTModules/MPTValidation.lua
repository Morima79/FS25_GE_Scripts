-- Author: Morima79
-- Name: MPTValidation
-- Description: Read-only validation and XML backup support for ModPlaceableToolkit
-- Hide: yes
-- Version: 1.0.0

MPTValidation = {}

local isBlank = M79Utils.isBlank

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

local function formatRotationForComparison(rx, ry, rz)
    local function normalizeAngle(angle)
        return ((angle + 180) % 360) - 180
    end
    return M79Utils.fmtRotation(
        normalizeAngle(rx),
        normalizeAngle(ry),
        normalizeAngle(rz)
    )
end

local function getTransformDifference(entry, node)
    local px, py, pz = M79Utils.parseVec3(entry.position)
    local rx, ry, rz = M79Utils.parseVec3(entry.rotation)
    if px == nil or rx == nil then return nil end
    local nx, ny, nz = getWorldTranslation(node)
    local nrx, nry, nrz = getWorldRotation(node)
    local qx1, qy1, qz1, qw1 = mathEulerToQuaternion(
        M79Utils.degToRad(rx),
        M79Utils.degToRad(ry),
        M79Utils.degToRad(rz)
    )
    local qx2, qy2, qz2, qw2 = mathEulerToQuaternion(nrx, nry, nrz)
    local quaternionLength1 = math.sqrt(qx1 * qx1 + qy1 * qy1 + qz1 * qz1 + qw1 * qw1)
    local quaternionLength2 = math.sqrt(qx2 * qx2 + qy2 * qy2 + qz2 * qz2 + qw2 * qw2)
    local quaternionDot = math.abs((qx1 * qx2 + qy1 * qy2 + qz1 * qz2 + qw1 * qw2) / (quaternionLength1 * quaternionLength2))
    local rotationDifference = M79Utils.radToDeg(2 * math.acos(math.min(1, math.max(0, quaternionDot))))
    local positionDifference = math.max(math.abs(px - nx), math.abs(py - ny), math.abs(pz - nz))
    local storedPosition = M79Utils.normalizePosition(entry.position)
    local scenePosition = M79Utils.fmtPos(nx, ny, nz)
    local storedRotation = formatRotationForComparison(rx, ry, rz)
    local sceneRotation = formatRotationForComparison(
        M79Utils.radToDeg(nrx),
        M79Utils.radToDeg(nry),
        M79Utils.radToDeg(nrz)
    )
    -- Rotation is persisted with two decimal places. Near Euler singularities,
    -- GE can report a physically equivalent quaternion a few thousandths of a
    -- degree away even though no user-visible value changed.
    local epsilonRotation = 0.005
    local positionChanged = storedPosition ~= scenePosition
    local rotationChanged = storedRotation ~= sceneRotation and rotationDifference > epsilonRotation
    return {
        changed = positionChanged or rotationChanged,
        positionChanged = positionChanged,
        rotationChanged = rotationChanged,
        positionDifference = positionDifference,
        rotationDifference = rotationDifference,
        xmlPosition = string.format("%.6f %.6f %.6f", px, py, pz),
        scenePosition = string.format("%.6f %.6f %.6f", nx, ny, nz),
        xmlRotation = string.format("%.4f %.4f %.4f", rx, ry, rz),
        sceneRotation = string.format("%.4f %.4f %.4f", M79Utils.radToDeg(nrx), M79Utils.radToDeg(nry), M79Utils.radToDeg(nrz))
    }
end

local function transformsDiffer(entry, node)
    local difference = getTransformDifference(entry, node)
    return difference ~= nil and difference.changed
end

MPTValidation.transformsDiffer = transformsDiffer
MPTValidation.getTransformDifference = getTransformDifference

function MPTValidation.shouldWarnMissingPreview(entry, temporaryRootPresent)
    return entry ~= nil and (entry.isPreplaced or temporaryRootPresent)
end

local function collectPreplacedSceneEntries(rootNode)
    local sceneEntries = {}
    local function visit(node)
        if node == nil or node == 0 or M79Utils.toBool(getUserAttribute(node, "mptTemporary")) then
            return
        end
        if getHasClassId(node, ClassIds.TRANSFORM_GROUP) then
            if getUserAttribute(node, "onCreate") == "Placeable.onCreate" then
                table.insert(sceneEntries, {
                    node = node,
                    name = getName(node),
                    uniqueId = getUserAttribute(node, "uniqueId"),
                    xmlFilename = getUserAttribute(node, "xmlFilename")
                })
            end
            for index = 0, getNumOfChildren(node) - 1 do
                visit(getChildAt(node, index))
            end
        end
    end
    visit(rootNode or getRootNode())
    return sceneEntries
end

function MPTValidation.scanPreplacedSynchronization(toolkit, options)
    options = options or {}
    local result = {
        matched = {},
        xmlWithoutScene = {},
        sceneWithoutXml = {},
        sceneMissingUniqueId = {},
        duplicateSceneUniqueIds = {},
        blockingCount = 0,
        isSynchronized = true
    }
    local sceneEntries = options.sceneEntries or collectPreplacedSceneEntries(options.rootNode)
    local sceneEntriesByUniqueId = {}
    for _, sceneEntry in ipairs(sceneEntries) do
        if isBlank(sceneEntry.uniqueId) then
            table.insert(result.sceneMissingUniqueId, sceneEntry)
        else
            local entries = sceneEntriesByUniqueId[sceneEntry.uniqueId]
            if entries == nil then
                entries = {}
                sceneEntriesByUniqueId[sceneEntry.uniqueId] = entries
            end
            table.insert(entries, sceneEntry)
        end
    end

    local preplacedByUniqueId = {}
    local xmlPreplacedUniqueIds = {}
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        if entry.isPreplaced and not isBlank(entry.uniqueId) then
            xmlPreplacedUniqueIds[entry.uniqueId] = true
            if not (entry.status or {}).duplicateUniqueId then
                preplacedByUniqueId[entry.uniqueId] = entry
                local sceneMatches = sceneEntriesByUniqueId[entry.uniqueId]
                if sceneMatches == nil then
                    table.insert(result.xmlWithoutScene, entry)
                elseif #sceneMatches == 1 then
                    table.insert(result.matched, {entry = entry, sceneEntry = sceneMatches[1]})
                end
            end
        end
    end

    for uniqueId, entries in pairs(sceneEntriesByUniqueId) do
        if #entries > 1 then
            table.insert(result.duplicateSceneUniqueIds, {
                uniqueId = uniqueId,
                sceneEntries = entries,
                entry = preplacedByUniqueId[uniqueId]
            })
        elseif not xmlPreplacedUniqueIds[uniqueId] then
            table.insert(result.sceneWithoutXml, entries[1])
        end
    end

    result.blockingCount = #result.xmlWithoutScene
        + #result.sceneWithoutXml
        + #result.sceneMissingUniqueId
        + #result.duplicateSceneUniqueIds
    result.isSynchronized = result.blockingCount == 0
    return result
end

function MPTValidation.formatPreplacedSynchronizationSummary(result)
    return MPTLocalization.text("syncSummary",
        "xml", #(result.xmlWithoutScene or {}),
        "scene", #(result.sceneWithoutXml or {}),
        "missing", #(result.sceneMissingUniqueId or {}),
        "duplicates", #(result.duplicateSceneUniqueIds or {}))
end

local function scanDependencies(toolkit, result)
    local filename = toolkit.settings.placeablesConfigFilename
    if isBlank(filename) or not fileExists(filename) then return end
    local modDescFilename = MPTDependencies.owner(filename, toolkit.settings.modDescFilename)
    if not modDescFilename then
        local path = M79Utils.normalizeSlashes(filename)
        local directory, map = path:match("^(.-)(map%u%u)/config/placeables%.xml$")
        if (map == "mapEU" or map == "mapAS" or map == "mapUS")
            and not MPTDependencies.owner(filename)
            and fileExists(directory .. map .. "/" .. map .. ".xml")
            and fileExists(directory .. map .. "/" .. map .. ".i3d") then return end
        addIssue(result, "warning", "MAP_CONFIG_MISMATCH", MPTLocalization.message("foreignMapConfig"))
        return
    end
    local required = MPTDependencies.collect(filename, modDescFilename)
    local xmlFile = required and XMLFile.load("mptValidationModDesc", modDescFilename)
    if not xmlFile then
        addIssue(result, "error", "DEPENDENCY_READ", MPTLocalization.message("dependencyVerification"))
        return
    end
    local existing = {}
    local dependencyRoot = xmlFile:hasProperty("modDesc.dependencies") and "modDesc.dependencies" or "dependencies"
    for _, key in xmlFile:iterator(dependencyRoot .. ".dependency") do
        local modName = xmlFile:getString(key)
        if not isBlank(modName) then existing[modName] = true end
    end
    xmlFile:delete()

    for modName, _ in pairs(required) do
        if not existing[modName] then addIssue(result, "error", "MISSING_DEPENDENCY", MPTLocalization.message("dependencyMissing", "name", modName)) end
    end
end

-- Only the old creator put its generated root ID on the sole model below
-- placeable. A missing callback alone is never evidence of a redundant ID.
local function legacyModel(entry, nodes)
    local status = entry.status or {}
    local id = entry.uniqueId
    if not entry.isPreplaced or status.duplicateUniqueId or status.duplicateUniqueIdIdentity
        or not M79Utils.getGeneratedPlaceableUniqueIdIdentity(id) or #nodes ~= 2 then return end
    local root, model = nodes[1].node, nodes[2].node
    if root ~= entry.sceneNode or not entityExists(root) or not entityExists(model)
        or getUserAttribute(root, "onCreate") ~= "Placeable.onCreate"
        or isBlank(getUserAttribute(root, "xmlFilename"))
        or getUserAttribute(root, "uniqueId") ~= id or getUserAttribute(model, "uniqueId") ~= id
        or getName(root) ~= "preplaced_" .. getName(model)
        or id:sub(1, -33) ~= getName(root) .. "_0"
        or getNumOfChildren(root) ~= 3 then return end
    local holder = getChildAt(root, 0)
    if getName(holder) ~= "placeable" or getNumOfChildren(holder) ~= 1 or getChildAt(holder, 0) ~= model
        or getName(getChildAt(root, 1)) ~= "props" or getName(getChildAt(root, 2)) ~= "aiSplines" then return end
    for _, name in ipairs({"onCreate", "xmlFilename", "aiSplines", "farmId", "boughtWithFarmlandOverwrite",
        "canBeDeletedOverwrite", "customImageFilename", "mptTemporary", "mptPreviewOnly"}) do
        if getUserAttribute(model, name) ~= nil then return end
    end
    return model
end

local function nodeLabels(nodes)
    local labels = {}
    for _, candidate in ipairs(nodes) do
        table.insert(labels, getName(candidate.node) .. " [" .. tostring(candidate.node) .. "]")
    end
    return table.concat(labels, ", ")
end

-- Recheck both sources after the asynchronous confirmation. Do not reindex
-- here: normal indexing may supply missing attributes on unrelated nodes.
function MPTValidation.repairModelId(toolkit, repair)
    if toolkit.settings.placeablesConfigFilename ~= repair.path then return false end
    local current, loaded = MPTPlaceablesCache.load(repair.path)
    local entry = loaded and current.placeablesByUniqueId[repair.id]
    if not entry or entry.runtimeKey ~= repair.key or entry.filename ~= repair.filename
        or not entityExists(repair.root) or getUserAttribute(repair.root, "xmlFilename") ~= repair.xml then return false end
    local nodes = {}
    MPTPreviewManager.iteratePreviewNodes(function() end, function(node, temporary)
        if not temporary and getUserAttribute(node, "uniqueId") == repair.id then
            table.insert(nodes, {node = node})
        end
    end)
    entry.sceneNode = repair.root
    if not repair.model or legacyModel(entry, nodes) ~= repair.model then return false end
    removeUserAttribute(repair.model, "uniqueId")
    return getUserAttribute(repair.model, "uniqueId") == nil
end

function MPTValidation.scan(toolkit, sceneEntries, cacheLoaded)
    local result = {issues = {}, errors = 0, warnings = 0}
    local knownIssues = {}
    local function getIssueKey(code, entry, issue, node)
        local identity = entry ~= nil and (entry.runtimeKey or entry.uniqueId or entry.index) or nil
        if identity == nil and issue ~= nil then
            identity = issue.runtimeKey or issue.uniqueId or issue.index
        end
        if identity == nil and node ~= nil then identity = node end
        return tostring(code or "UNKNOWN") .. ":" .. tostring(identity or "")
    end
    local function addIssueOnce(severity, code, message, entry, node, sourceIssue)
        local key = getIssueKey(code, entry, sourceIssue, node)
        if knownIssues[key] then
            return false
        end
        knownIssues[key] = true
        addIssue(result, severity, code, message, entry, node)
        return true
    end
    local temporaryRootPresent = MPTPreviewManager.getTemporaryRoot() ~= nil
    for _, issue in ipairs(toolkit.validationIssues or {}) do
        local entry = (toolkit.placeablesByRuntimeKey or {})[issue.runtimeKey]
        addIssueOnce(
            issue.severity or "error",
            issue.code or "UNKNOWN",
            issue.message or MPTLocalization.message("validationIssue"),
            entry,
            nil,
            issue
        )
    end

    if cacheLoaded == false then return result end
    for _, entry in ipairs(toolkit.placeablesCache or {}) do
        local status = entry.status or {}
        if status.missingUniqueId then addIssueOnce("warning", "MISSING_UNIQUE_ID", MPTLocalization.message("entryMissingId"), entry) end
        if status.duplicateUniqueId then addIssueOnce("error", "DUPLICATE_UNIQUE_ID", MPTLocalization.message("entryDuplicate"), entry) end
        if status.duplicateUniqueIdIdentity then addIssueOnce("error", "DUPLICATE_UNIQUE_ID_IDENTITY", MPTLocalization.message("entryHash"), entry) end
        if entry.ambiguousDetailNode and entry.conflictingNodes then
            result.hasAmbiguousNodes = true
            local nodes = entry.conflictingNodes
            local labels = nodeLabels(nodes)
            local callbacks = 0
            for _, candidate in ipairs(nodes) do
                if candidate.callback == "Placeable.onCreate" then callbacks = callbacks + 1 end
            end
            -- Multiple official roots already have their own blocking issue below.
            if callbacks < 2 then
                addIssueOnce("error", "AMBIGUOUS_PREPLACED_NODE",
                    MPTLocalization.message("preplacedNodeConflict", "id", entry.uniqueId, "nodes", labels), entry)
            end
            local model = legacyModel(entry, nodes)
            if model and not result.modelIdRepair then
                result.modelIdRepair = {root = entry.sceneNode, model = model, id = entry.uniqueId,
                    key = entry.runtimeKey, filename = entry.filename, path = toolkit.settings.placeablesConfigFilename,
                    xml = getUserAttribute(entry.sceneNode, "xmlFilename"), labels = labels}
            end
        end
        if status.missingMod then addIssueOnce("error", "MISSING_MOD", MPTLocalization.message("modDirectory"), entry) end
        if not entry.isPreplaced and not status.previewLoaded and MPTValidation.shouldWarnMissingPreview(entry, temporaryRootPresent) then
            addIssue(result, "warning", "MISSING_PREVIEW", MPTLocalization.message("notInScene"), entry)
        end
        if not entry.isFence and not entry.isRiceField and status.previewLoaded and entry.sceneNode ~= nil and entityExists(entry.sceneNode) then
            local difference = getTransformDifference(entry, entry.sceneNode)
            if difference ~= nil and difference.changed then
                local trigger = difference.positionChanged and difference.rotationChanged and "position+rotation"
                    or (difference.positionChanged and "position" or "rotation")
                local message = MPTLocalization.message("transformDifference",
                    "trigger", trigger,
                    "xmlPosition", difference.xmlPosition,
                    "nodePosition", difference.scenePosition,
                    "distance", string.format("%.6f", difference.positionDifference),
                    "xmlRotation", difference.xmlRotation,
                    "nodeRotation", difference.sceneRotation,
                    "angle", string.format("%.4f", difference.rotationDifference))
                addIssue(result, "warning", "TRANSFORM_CHANGED", message, entry, entry.sceneNode)
            end
        end
    end

    local snapshot
    if sceneEntries then
        snapshot = {}
        for _, entry in ipairs(sceneEntries) do
            if entry.callback == "Placeable.onCreate" then
                entry.name = getName(entry.node)
                table.insert(snapshot, entry)
            end
        end
    end
    local preplacedSynchronization = MPTValidation.scanPreplacedSynchronization(toolkit, {sceneEntries = snapshot})
    result.preplacedSynchronization = preplacedSynchronization
    for _, entry in ipairs(preplacedSynchronization.xmlWithoutScene) do
        addIssueOnce(
            "error",
            "PREPLACED_XML_WITHOUT_SCENE",
            MPTLocalization.message("orphanXml", "id", entry.uniqueId),
            entry
        )
    end
    for _, sceneEntry in ipairs(preplacedSynchronization.sceneWithoutXml) do
        addIssueOnce(
            "error",
            "PREPLACED_SCENE_WITHOUT_XML",
            MPTLocalization.message("orphanNode", "id", sceneEntry.uniqueId),
            nil,
            sceneEntry.node,
            sceneEntry
        )
    end
    for _, sceneEntry in ipairs(preplacedSynchronization.sceneMissingUniqueId) do
        addIssueOnce(
            "error",
            "PREPLACED_SCENE_MISSING_UNIQUE_ID",
            MPTLocalization.message("nodeMissingId", "id", sceneEntry.name or sceneEntry.node),
            nil,
            sceneEntry.node,
            sceneEntry
        )
    end
    for _, duplicate in ipairs(preplacedSynchronization.duplicateSceneUniqueIds) do
        for _, sceneEntry in ipairs(duplicate.sceneEntries) do
            addIssueOnce(
                "error",
                "DUPLICATE_PREPLACED_SCENE_UNIQUE_ID",
                MPTLocalization.message("preplacedNodeConflict", "id", duplicate.uniqueId, "nodes", nodeLabels(duplicate.sceneEntries)),
                duplicate.entry,
                sceneEntry.node,
                {uniqueId = duplicate.uniqueId, node = sceneEntry.node}
            )
        end
    end

    local previewNodes = MPTPreviewManager.collectPreviewNodes()
    for _, preview in ipairs(previewNodes) do
        local runtimeKey = MPTPreviewManager.getPreviewAttribute(preview.node, "runtimeKey")
        local uniqueId = MPTPreviewManager.getPreviewAttribute(preview.node, "uniqueId")
        local isAuxiliary = M79Utils.toBool(getUserAttribute(preview.node, "mptAuxiliaryPreview"))
        if not isAuxiliary and (isBlank(runtimeKey) or toolkit.placeablesByRuntimeKey[runtimeKey] == nil) and (isBlank(uniqueId) or toolkit.placeablesByUniqueId[uniqueId] == nil) then
            addIssue(result, "warning", "ORPHAN_PREVIEW", MPTLocalization.message("orphanPreview"), nil, preview.node)
        end
    end

    local temporaryCount = #previewNodes
    if temporaryCount > 0 then addIssue(result, "error", "TEMP_PREVIEWS_PRESENT", MPTLocalization.message("beforeRelease", "count", temporaryCount)) end
    scanDependencies(toolkit, result)
    return result
end

local function parseToolkitBackupName(filename, prefix)
    local datePart, timePart, suffix = filename:match(
        "^" .. prefix .. "(%d%d%d%d%d%d%d%d)_(%d%d%d%d%d%d)_(%d+)%.xml$"
    )
    if datePart == nil then
        datePart, timePart = filename:match(
            "^" .. prefix .. "(%d%d%d%d%d%d%d%d)_(%d%d%d%d%d%d)%.xml$"
        )
        suffix = 1
    end
    if datePart == nil then return nil end
    return tonumber(datePart .. timePart), tonumber(suffix) or 1
end

-- Retain only the most recent directory listing. Verify membership before
-- pruning and periodically rediscover backups created by other sessions.
local backupListing
local function pruneXmlBackups(directory, keepCount, protectedFilename, prefix)
    if keepCount == nil or keepCount < 1 then
        return 0, nil
    end
    if Files == nil or type(Files.getFilesRecursive) ~= "function" then
        return 0, MPTLocalization.message("noFilesApi")
    end
    if type(deleteFile) ~= "function" then
        return 0, MPTLocalization.message("noDeleteApi")
    end

    local normalizedDirectory = string.lower(M79Utils.normalizeSlashes(directory)):gsub("/+$", "")
    local files, backupsByPath = {}, {}
    local now = getTimeSec()
    if backupListing and backupListing.directory == normalizedDirectory and backupListing.prefix == prefix
        and now >= backupListing.time and now - backupListing.time < 30 and backupListing.uses < 10 then
        backupListing.uses = backupListing.uses + 1
        for key, item in pairs(backupListing.items) do
            if fileExists(item.path) then backupsByPath[key] = item end
        end
    else
        local ok, listing = pcall(Files.getFilesRecursive, directory)
        if not ok or type(listing) ~= "table" then
            return 0, MPTLocalization.message("listBackups", "reason", listing)
        end
        files = listing
        backupListing = {directory = normalizedDirectory, prefix = prefix, time = now, uses = 1}
    end
    backupListing.items = backupsByPath
    local function addBackup(path, filenameOnly)
        local timestamp, sequence = parseToolkitBackupName(filenameOnly, prefix)
        if timestamp == nil then return end
        local normalizedPath = string.lower(M79Utils.normalizeSlashes(path))
        if backupsByPath[normalizedPath] == nil then
            backupsByPath[normalizedPath] = {
                path = path,
                normalizedPath = normalizedPath,
                timestamp = timestamp,
                sequence = sequence
            }
        end
    end

    for _, file in ipairs(files) do
        local path = type(file) == "table" and file.path or nil
        local filenameOnly = type(file) == "table" and file.filename or nil
        if type(file) == "table" and not file.isDirectory and not isBlank(path)
            and not isBlank(filenameOnly) and filenameOnly:sub(1, #prefix) == prefix then
            local fileDirectory = string.lower(M79Utils.normalizeSlashes(M79Utils.dirname(path))):gsub("/+$", "")
            if fileDirectory == normalizedDirectory then
                addBackup(path, filenameOnly)
            end
        end
    end

    local protectedKey = string.lower(M79Utils.normalizeSlashes(protectedFilename))
    local protectedName = M79Utils.normalizeSlashes(protectedFilename):match("([^/]+)$")
    if fileExists(protectedFilename) and not isBlank(protectedName) then
        addBackup(protectedFilename, protectedName)
    end

    local backups = {}
    for _, backup in pairs(backupsByPath) do table.insert(backups, backup) end
    table.sort(backups, function(left, right)
        if left.timestamp ~= right.timestamp then return left.timestamp < right.timestamp end
        if left.sequence ~= right.sequence then return left.sequence < right.sequence end
        return left.normalizedPath < right.normalizedPath
    end)

    local deleteCount = math.max(0, #backups - keepCount)
    local deleted = 0
    local failures = {}
    for _, backup in ipairs(backups) do
        if deleteCount > 0 and backup.normalizedPath ~= protectedKey then
            local deleteOk, deleteResult = pcall(deleteFile, backup.path)
            if deleteOk and deleteResult ~= false and not fileExists(backup.path) then
                backupsByPath[backup.normalizedPath] = nil
                deleted = deleted + 1
                deleteCount = deleteCount - 1
            else
                table.insert(failures, backup.path)
            end
        end
    end

    if #failures > 0 then
        return deleted, MPTLocalization.message("removeBackups", "count", #failures)
    end
    return deleted, nil
end

function MPTValidation.createXmlBackup(filename, options)
    options = options or {}
    if isBlank(filename) or not fileExists(filename) then return nil, MPTLocalization.message("missingXml") end
    local directory = not isBlank(options.backupFolder) and options.backupFolder or M79Utils.dirname(filename)
    local prefix = options.modDesc and "modDesc_bak_" or "placeables_bak_"
    local backupBase = M79Utils.joinPath(directory, prefix .. getDate("%Y%m%d_%H%M%S"))
    local backupFilename = backupBase .. ".xml"
    local suffix = 2
    while fileExists(backupFilename) do
        backupFilename = string.format("%s_%d.xml", backupBase, suffix)
        suffix = suffix + 1
    end

    -- The GE deliberately restricts io.open to write mode. copyFile is the
    -- engine-provided binary-safe way to preserve the complete XML document.
    if type(copyFile) ~= "function" then
        return nil, MPTLocalization.message("noCopyApi")
    end

    if not MPTFileOperations.copyVerified(filename, backupFilename, false) then
        return nil, MPTLocalization.message("copySource", "reason", MPTLocalization.message("copyFalse"))
    end

    local deleted, cleanupError = pruneXmlBackups(directory, options.maxBackups, backupFilename, prefix)
    return backupFilename, nil, {
        deleted = deleted,
        cleanupError = cleanupError
    }
end
