-- Hide: yes
-- Run in GE after loading the toolkit. Use a disposable local parent directory.
-- Only the copy in a newly created child folder is passed to the group writer.
function probePlaceableGroupWrites(parent, sourceFilename)
    assert(folderExists(parent) and fileExists(sourceFilename))
    local dir = M79Utils.joinPath(parent, "T97_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999))
    assert(not folderExists(dir) and not fileExists(dir))
    createFolder(dir)
    assert(folderExists(dir))
    local function snapshot(source, name)
        local path = M79Utils.joinPath(dir, name .. ".xml")
        assert(not fileExists(path) and copyFile(source, path, false) ~= false and fileExists(path))
        return path
    end
    local file = snapshot(sourceFilename, "working")
    local before = snapshot(file, "before")
    local state = assert(MPTXmlTransaction.readPlaceablesState(file, "mptGroupProbe"))
    local owner = {
        settings = {placeablesConfigFilename = file, backupFolder = dir},
        placeablesCache = state.entries,
        getBackupFolder = ModPlaceableToolkit.getBackupFolder,
        createPlaceablesXmlBackup = ModPlaceableToolkit.createPlaceablesXmlBackup
    }
    local function begin()
        local draft, reason = MPTPlaceableGroups.beginEdit(owner)
        assert(draft, tostring(reason))
        return draft
    end
    local function save(draft, edits)
        local ok, result = draft:save(edits)
        assert(ok, tostring(result))
        assert(result.backupFilename and fileExists(result.backupFilename))
    end
    print("[T97] Probe " .. dir)
    local first = begin()
    assert(first.count > 0 and #first.markers == 0, "Expected ungrouped, nonempty XML")
    local edits = {{before = 0, name = "Hof Süd"}, {before = first.count, name = ""}}
    save(first, edits)
    assert(owner.placeableGroups[0].name == "Hof Süd" and owner.placeableGroups[first.count - 1].name == "Hof Süd")
    local stale, reason = first:save(edits)
    assert(not stale and reason.code == "groupStale")
    save(begin(), {{marker = 1, name = "Nord & West"}})
    snapshot(file, "marked")
    save(begin(), {{marker = 1, remove = true}, {marker = 2, remove = true}})
    local after = snapshot(file, "after")
    assert(not owner.placeableGroups and getFileMD5(before, "") == getFileMD5(after, ""))
    print("[T97] PASS " .. first.count .. " entries")
end
