-- Name: MPTModArchive
-- Description: Choose and install ZIP placeables with verified rollback
-- Hide: yes

MPTModArchive = {}

local isBlank = M79Utils.isBlank

function MPTModArchive.isArchiveItemPath(relative)
    local path = M79Utils.normalizeSlashes(relative)
    return path:lower():match("%.xml$") ~= nil and not path:match("^[/ $]")
        and not path:find(":", 1, true) and not ("/" .. path):find("/../", 1, true)
end

-- Read only store metadata for the picker. Resolve the actual definition and
-- its resources through the installed mod root after the copy is verified.
local function archiveChoices(root)
    local choices, seen = {}, {}
    local desc = XMLFile.loadIfExists("mptArchiveDesc", M79Utils.joinPath(root, "modDesc.xml"))
    if not desc then return choices end
    for _, key in desc:iterator("modDesc.storeItems.storeItem") do
        local relative = M79Utils.normalizeSlashes(desc:getString(key .. "#xmlFilename", "")):gsub("^%./", "")
        local lower = relative:lower()
        if MPTModArchive.isArchiveItemPath(relative) and not seen[lower] then
            seen[lower] = true
            local path = M79Utils.joinPath(root, relative)
            local xml = fileExists(path) and loadXMLFile("mptArchiveItem", path)
            if xml and xml ~= 0 then
                if hasXMLProperty(xml, "placeable") then
                    local name = getXMLString(xml, "placeable.storeData.name." .. MPTLocalization.languageCode)
                        or getXMLString(xml, "placeable.storeData.name.en")
                        or getXMLString(xml, "placeable.storeData.name")
                    local label = not isBlank(name) and name:sub(1, 1) ~= "$" and (name .. "  (" .. relative .. ")") or relative
                    table.insert(choices, {label = label, relative = relative})
                end
                delete(xml)
            end
        end
    end
    desc:delete()
    return choices
end

-- GE has no atomic rename. Reserve the absent destination with a short,
-- unique marker using no-overwrite mode before copying the staged archive.
-- A failed final copy can then be cleaned up without claiming an older ZIP.
function MPTModArchive.copyNew(source, target, validPaths)
    local files = MPTFileOperations
    local stage = target .. "." .. files.newSuffix() .. ".tmp"
    if fileExists(target) or fileExists(stage) then return false end
    local ok, installed = pcall(function()
        if not files.copyVerified(source, stage, false) then return false end
        return files.withStage(files.newSuffix(), function(marker)
            if not validPaths() or fileExists(target) then return false end
            if not files.copyVerified(marker, target, false) then return false end
            if files.copyVerified(stage, target, true) then return true end
            if fileExists(target) then deleteFile(target) end
            return false
        end)
    end)
    if fileExists(stage) then deleteFile(stage) end
    return ok and installed == true
end

function MPTModArchive.import(toolkit, filename, resolveModDefinition, addModXml, reportCreatorError)
    local function fail(message)
        reportCreatorError(toolkit, MPTLocalization.text("addModFailed"), message)
        return false
    end
    local folder = M79Utils.ensureTrailingSlash(toolkit.settings.modExtractFolder)
    if folder == "" or not folderExists(folder) then return fail(MPTLocalization.message("zipFolder", "path", folder)) end
    local source = M79Utils.normalizeSlashes(filename)
    local name = source:match("([^/]+)%.[zZ][iI][pP]$")
    if not name or not name:match("^[%a_][%w_]*$") then return fail(MPTLocalization.message("zipName", "path", source)) end
    local sourceRoot = source:sub(1, -5)
    local root = folder .. name
    local target = root .. ".zip"
    if folderExists(root) then return fail(MPTLocalization.message("zipShadow", "path", root)) end
    if folderExists(sourceRoot) then return fail(MPTLocalization.message("zipShadow", "path", sourceRoot)) end
    if not fileExists(source) then return fail(MPTLocalization.message("zipRead", "path", source)) end
    local samePath = source:lower() == target:lower()
    local choices = archiveChoices(sourceRoot)
    if #choices == 0 then return fail(MPTLocalization.message("zipEmpty", "path", source)) end

    local function validPaths()
        return folder == M79Utils.ensureTrailingSlash(toolkit.settings.modExtractFolder)
            and not folderExists(root) and not folderExists(sourceRoot) and fileExists(source)
    end

    local function install(choice, previous, suffix, sourceHash, sourceSuffix, verifyHash, verifySuffix)
        if not validPaths() or fileExists(target) ~= (previous ~= nil) then
            return fail(MPTLocalization.message("zipChanged", "path", target))
        end
        local backup, guard
        if previous then
            backup = getAppDataPath() .. "mpt_restore_" .. suffix .. ".tmp"
            guard = MPTFileOperations.prepareWrite(target, backup)
            if not guard or fileExists(backup) or not MPTFileOperations.copyVerified(target, backup, false) then
                return fail(MPTLocalization.message("zipBackup", "path", backup))
            end
            -- Check the fresh snapshot against the file the user approved.
            if MPTFileOperations.hash(backup, suffix) ~= previous
                or not MPTFileOperations.sameContents(target, backup) then
                deleteFile(backup)
                return fail(MPTLocalization.message("zipChanged", "path", target))
            end
        end
        local installed = M79Utils.joinPath(root, choice.relative)
        local verified
        if previous then
            -- Reserve the approval suffix exclusively for recovery. A second
            -- comparison on the same path and suffix would reuse GE's cache.
            guard.expectCopy(sourceHash, sourceSuffix)
            verified = MPTFileOperations.copyVerified(source, target, true, verifyHash, verifySuffix)
        else
            verified = MPTModArchive.copyNew(source, target, validPaths)
        end
        -- An already mounted archive can keep its old directory in GE even
        -- after the physical copy succeeds. Keep the rollback until resolution.
        local definition
        if verified and fileExists(installed) then
            local selected = MPTPlaceableCreator.classifyModXmlPath(installed, folder)
            if selected then
                local ok, resolved = pcall(resolveModDefinition, toolkit, selected)
                if ok then definition = resolved end
            end
        end
        if not definition then
            if backup then
                if not guard.restore(target, backup) then
                    return fail(MPTLocalization.message("zipRestore", "path", backup))
                end
                deleteFile(backup)
            elseif verified and MPTFileOperations.sameContents(source, target) then
                deleteFile(target)
            end
            if verified and previous then return fail(MPTLocalization.message("zipMounted", "path", target)) end
            return fail(MPTLocalization.message("zipCopy", "path", target))
        end
        if backup then deleteFile(backup) end
        MPTFenceCatalog.invalidate(toolkit)
        print("[MPT] Installed mod ZIP: " .. target)
        return addModXml(toolkit, installed, source, definition)
    end

    local function choose(choice)
        if not choice then return false end
        if not validPaths() then return fail(MPTLocalization.message("zipChanged", "path", target)) end
        local installed = M79Utils.joinPath(root, choice.relative)
        if samePath then return addModXml(toolkit, installed, source) end
        if not fileExists(target) then return install(choice) end
        local suffix = MPTFileOperations.newSuffix()
        local previous = MPTFileOperations.hash(target, suffix)
        if not previous then return fail(MPTLocalization.message("zipRead", "path", target)) end
        local hash = MPTFileOperations.hash(source, suffix)
        if not hash then return fail(MPTLocalization.message("zipRead", "path", source)) end
        if previous == hash then return addModXml(toolkit, installed, source) end

        -- Reserve a suffix not yet used on the target for post-copy validation.
        local sourceSuffix = MPTFileOperations.newSuffix()
        local sourceHash = MPTFileOperations.hash(source, sourceSuffix)
        local verifySuffix = MPTFileOperations.newSuffix()
        local verifyHash = MPTFileOperations.hash(source, verifySuffix)
        if not sourceHash or not verifyHash then return fail(MPTLocalization.message("zipRead", "path", source)) end
        MPTDialog.showYesNo(MPTLocalization.text("zipReplaceTitle"),
            MPTLocalization.text("zipReplace", "path", target), function(confirmed)
                if confirmed then install(choice, previous, suffix, sourceHash, sourceSuffix, verifyHash, verifySuffix) end
            end)
        return true
    end
    if #choices == 1 then return choose(choices[1]) end
    MPTDialog.showChoice(MPTLocalization.text("addMod"), MPTLocalization.text("zipChoose", "path", name), choices, choose)
    return true
end
