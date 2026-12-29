-- Name: MPTFileOperations
-- Description: Verified binary copies using fresh GE comparisons
-- Hide: yes

MPTFileOperations = {}

-- GE caches getFileMD5 by filename and suffix, even across an overwrite.
-- Use a fresh shared suffix for each comparison, including rollback checks.
local comparisonNumber = 0
function MPTFileOperations.newSuffix()
    comparisonNumber = comparisonNumber + 1
    return string.format("MPT_%s_%d_%d", getDate("%Y%m%d_%H%M%S"), comparisonNumber, math.random(1, 999999))
end

function MPTFileOperations.hash(path, suffix)
    if not fileExists(path) then return nil end
    local ok, hash = pcall(getFileMD5, path, suffix)
    if ok and type(hash) == "string" and #hash == 32 and hash:match("^%x+$") and not hash:match("^0+$") then return hash end
end

function MPTFileOperations.sameContents(first, second)
    local suffix = MPTFileOperations.newSuffix()
    local hash = MPTFileOperations.hash(first, suffix)
    return hash ~= nil and hash == MPTFileOperations.hash(second, suffix)
end

-- An approved hash can be reused only with a suffix never used on the target.
function MPTFileOperations.copyVerified(source, target, replace, expected, unusedTargetSuffix)
    local ok, result = pcall(copyFile, source, target, replace)
    if not ok or result == false then return false end
    if expected ~= nil then
        return unusedTargetSuffix ~= nil and MPTFileOperations.hash(target, unusedTargetSuffix) == expected
    end
    return MPTFileOperations.sameContents(source, target)
end

local function requireEdit(condition, reason)
    if not condition then error(reason, 0) end
end

function MPTFileOperations.withStage(text, callback)
    local path = M79Utils.joinPath(getAppDataPath(), MPTFileOperations.newSuffix() .. ".xml")
    requireEdit(not fileExists(path) and type(deleteFile) == "function", MPTLocalization.message("groupReadOnly"))
    local out = io.open(path, "w")
    requireEdit(out, MPTLocalization.message("groupReadOnly"))
    local written, reason = pcall(function() out:write(text) end)
    local closed = pcall(function() out:close() end)
    local ok, value, detail = pcall(function()
        if not written then error(reason, 0) end
        requireEdit(closed, MPTLocalization.message("groupReadOnly"))
        return callback(path)
    end)
    if fileExists(path) then deleteFile(path) end
    if not ok then error(value, 0) end
    return value, detail
end

-- Each suffix is first used on a reference file and only once on the
-- destination. GE otherwise returns a cached value even after an overwrite.
function MPTFileOperations.prepareWrite(path, backup)
    local key = MPTFileOperations.newSuffix()
    local original = MPTFileOperations.hash(path, key)
    if not original then
        return nil, MPTLocalization.message("changedDuringBackup")
    end
    local guard = {}
    local candidate, checkKey
    function guard.expectCopy(hash, suffix)
        candidate, checkKey = hash, suffix
    end
    function guard.save(document)
        local xmlId = type(document) == "table" and document.handle or document
        local text = saveXMLFileToMemory(xmlId)
        requireEdit(type(text) == "string" and text ~= "", MPTLocalization.message("saveFalse"))
        return MPTFileOperations.withStage(text, function(stage)
            checkKey = MPTFileOperations.newSuffix()
            local expected = MPTFileOperations.hash(stage, checkKey)
            requireEdit(expected and MPTFileOperations.sameContents(path, backup), MPTLocalization.message("changedDuringBackup"))
            candidate = expected
            if type(document) == "table" then return document:save() end
            return saveXMLFile(xmlId)
        end)
    end
    function guard.restore(target, source)
        if target ~= path or source ~= backup or MPTFileOperations.hash(backup, key) ~= original then
            return false
        end
        if MPTFileOperations.sameContents(path, backup) then return true end
        if not candidate or MPTFileOperations.hash(path, checkKey) ~= candidate then return false end
        return MPTFileOperations.copyVerified(backup, path, true)
    end
    return guard
end
