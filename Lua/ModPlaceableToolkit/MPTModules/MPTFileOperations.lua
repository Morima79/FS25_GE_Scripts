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
    if ok and type(hash) == "string" and #hash == 32 then return hash end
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
