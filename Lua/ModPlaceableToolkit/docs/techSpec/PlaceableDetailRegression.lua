-- Run with Lua 5.4 from this file's directory.
-- arg[1] points to the checked-out toolkit's MPTModules directory.
local modules = assert(arg[1], "Pass the MPTModules directory")
local Detail = dofile("PlaceableDetailPrototype.lua")
function string.isNilOrWhitespace(value)
    return value == nil or value:match("^%s*$") ~= nil
end
UserAttributeType = {BOOLEAN = 1, INTEGER = 2, STRING = 3}
M79Utils = {
    isBlank = string.isNilOrWhitespace,
    toBool = function(value) return value == true or value == "true" or value == 1 or value == "1" end
}
dofile(modules .. "/MPTPlaceableMetadata.lua")
dofile(modules .. "/MPTXmlTransaction.lua")
local Metadata = MPTPlaceableMetadata
local Transaction = MPTXmlTransaction
local key = "placeables.placeable(0)"
local secondKey = "placeables.placeable(1)"
local filename = "placeables.xml"
local backupFilename = "backup.xml"
local files, counters, failAt, afterBackup

local function copy(values)
    local result = {}
    for path, value in pairs(values) do result[path] = value end
    return result
end

XMLFile = {}
function XMLFile.load(_, name)
    local values = copy(files[name])
    local xml = {handle = 1}
    function xml:getString(path) return values[path] end
    xml.getBool, xml.getInt = xml.getString, xml.getString
    function xml:hasProperty(path) return values[path] ~= nil end
    function xml:setString(path, value)
        values[path] = value
        if path == key .. ".customImage#filename" then values[key .. ".customImage"] = true end
    end
    xml.setBool, xml.setInt = xml.setString, xml.setString
    function xml:removeProperty(path)
        values[path] = nil
        if path == key .. ".customImage" then values[path .. "#filename"] = nil end
    end
    function xml:iterator()
        local index = -1
        return function()
            index = index + 1
            local candidate = "placeables.placeable(" .. index .. ")"
            if values[candidate] then return index, candidate end
        end
    end
    function xml:save()
        counters.writes = counters.writes + 1
        files[name] = copy(values)
        if failAt == "write" then return false end
        if failAt == "verify" then files[name][key .. "#name"] = "incorrect write" end
        return true
    end
    function xml:delete() end
    return xml
end

function fileExists(name) return files[name] ~= nil end
function copyFile(source, destination)
    counters.rollbacks = counters.rollbacks + 1
    if failAt == "rollback" then return false end
    files[destination] = copy(files[source])
    return true
end

local toolkit = {settings = {placeablesConfigFilename = filename}}
function toolkit:createPlaceablesXmlBackup(name)
    counters.backups = counters.backups + 1
    if failAt == "backup" then return nil, "injected failure" end
    files[backupFilename] = copy(files[name])
    if afterBackup ~= nil then afterBackup(files[name]) end
    return backupFilename
end

local function fixture(raw, extra)
    counters, failAt, afterBackup = {backups = 0, writes = 0, rollbacks = 0}, nil, nil
    files = {[filename] = {
        [key] = true, [key .. "#uniqueId"] = "shed",
        [key .. "#position"] = "1 2 3", [key .. "#rotation"] = "0 0 0",
        [key .. ".configuration(0)#id"] = "keep",
        [secondKey] = true, [secondKey .. "#uniqueId"] = "other",
        [secondKey .. "#position"] = "001 2 3.000"
    }}
    local entry = {
        key = key, runtimeKey = "placeable:0", uniqueId = "shed",
        position = "1 2 3", rotation = "0 0 0", xmlMetadata = raw or {}
    }
    for _, definition in ipairs(Metadata.DEFINITIONS) do
        local value = entry.xmlMetadata[definition.field]
        files[filename][key .. definition.xmlPath] = value
        if definition.presenceField ~= nil then
            entry.xmlMetadata[definition.presenceField] = value ~= nil
        end
    end
    if entry.xmlMetadata.customImageElementExists or entry.xmlMetadata.customImageFilename ~= nil then
        files[filename][key .. ".customImage"] = true
    end
    for path, value in pairs(extra or {}) do files[filename][path] = value end
    local draft = Detail.open(Metadata, entry)
    return draft, {entry = entry, node = 10, editable = true}
end

local function save(draft, target)
    return Detail.save(Metadata, Transaction, toolkit, draft, target, function(value)
        if value:match("^%$moddir%$Example/") then return true end
        return false, "Invalid image reference"
    end)
end

local count = 0
local function test(name, run)
    local ok, err = pcall(run)
    if not ok then error(name .. ": " .. tostring(err), 0) end
    count = count + 1
    print("PASS " .. name)
end

local function equal(actual, expected)
    assert(actual == expected, string.format("expected %s, got %s", tostring(expected), tostring(actual)))
end

for _, definition in ipairs(Metadata.DEFINITIONS) do
    if definition.optionalUserAttribute then
        test(definition.field .. " nine state transitions", function()
            local values = {["true"] = true, ["false"] = false}
            for _, from in ipairs(Detail.booleanOptions) do
                for _, to in ipairs(Detail.booleanOptions) do
                    local draft, target = fixture({[definition.field] = values[from]})
                    equal(draft.controls[definition.field], from)
                    assert(Detail.set(draft, definition.field, to))
                    local ok, result = save(draft, target)
                    assert(ok, result)
                    equal(result.changed, from ~= to)
                    equal(counters.backups, from ~= to and 1 or 0)
                    equal(files[filename][key .. definition.xmlPath], values[to])
                end
            end
        end)
    end
end

test("single transaction with two fields and no transform normalization", function()
    local draft, target = fixture({canBeDeletedOverwrite = false, farmId = 3})
    Detail.set(draft, "displayName", "Barn & Café")
    Detail.set(draft, "farmId", "-1")
    local ok, result = save(draft, target)
    assert(ok, result)
    equal(#result.fields, 2)
    equal(counters.backups, 1)
    equal(counters.writes, 1)
    equal(files[filename][key .. "#name"], "Barn & Café")
    equal(files[filename][key .. "#farmId"], nil)
    equal(files[filename][key .. "#canBeDeletedOverwrite"], false)
    equal(files[filename][key .. ".configuration(0)#id"], "keep")
    equal(files[filename][key .. "#position"], "1 2 3")
    equal(files[filename][secondKey .. "#position"], "001 2 3.000")
end)

test("untouched empty customImage survives unrelated change; explicit clear removes it", function()
    local draft, target = fixture({customImageElementExists = true})
    Detail.set(draft, "nameL10nKey", "barnTitle")
    assert(save(draft, target))
    equal(files[filename][key .. ".customImage"], true)
    draft, target = fixture({customImageElementExists = true})
    local ok, result = save(draft, target)
    assert(ok, result)
    equal(result.changed, false)
    equal(counters.backups, 0)
    Detail.set(draft, "customImageFilename", "")
    assert(save(draft, target))
    equal(files[filename][key .. ".customImage"], nil)
end)

test("picker cancellation, scoped relative path, suffix case and invalid input", function()
    local draft, target = fixture()
    local roots = {{directory = "D:/Mods/Example", prefix = "$moddir$Example/"}}
    local exists = function() return true end
    assert(Detail.chooseImage(draft, nil, roots, exists))
    equal(next(draft.edits), nil)
    assert(Detail.chooseImage(draft, "d:\\mods\\Example\\Icons\\Café.DDS", roots, exists))
    equal(draft.edits.customImageFilename.value, "$moddir$Example/Icons/Café.DDS")
    for _, bad in ipairs({"D:/Mods/Example2/A.dds", "D:/Mods/Example/../A.dds", "D:/Mods/Example/x.jpg", "D:A.dds"}) do
        local ok = Detail.chooseImage(draft, bad, roots, exists)
        equal(ok, false)
        equal(draft.edits.customImageFilename.value, "$moddir$Example/Icons/Café.DDS")
    end
    local ok = Detail.chooseImage(draft, "D:/Mods/Example/A.png", roots, function() return false end)
    equal(ok, false)
    assert(save(draft, target))
    equal(files[filename][key .. ".customImage#filename"], "$moddir$Example/Icons/Café.DDS")
end)

test("invalid farm ID or image cannot save another valid field", function()
    local draft, target = fixture()
    Detail.set(draft, "displayName", "new name")
    for _, value in ipairs({"2.5", "1e2", "2147483648", "-2147483649"}) do
        Detail.set(draft, "farmId", value)
        equal(save(draft, target), false)
    end
    Detail.set(draft, "farmId", "0")
    Detail.set(draft, "customImageFilename", "D:/Icons/A.dds")
    equal(save(draft, target), false)
    equal(counters.backups, 0)
end)

test("read-only and stale targets stop before XML", function()
    local draft, target = fixture()
    Detail.set(draft, "displayName", "new name")
    equal(save(draft, {entry = target.entry, editable = false}), false)
    equal(save(draft, {entry = copy(target.entry), editable = true}), false)
    equal(counters.backups, 0)
end)

test("duplicate XML ID and concurrent metadata before preflight", function()
    local draft, target = fixture({}, {[secondKey .. "#uniqueId"] = "shed"})
    Detail.set(draft, "displayName", "new name")
    equal(save(draft, target), false)
    equal(counters.backups, 0)
    draft, target = fixture({}, {[key .. "#nameL10nKey"] = "external"})
    Detail.set(draft, "displayName", "new name")
    equal(save(draft, target), false)
    equal(counters.backups, 0)
end)

test("conflict after backup preserves external XML and draft", function()
    local draft, target = fixture()
    Detail.set(draft, "displayName", "new name")
    afterBackup = function(xml) xml[key .. "#nameL10nKey"] = "external" end
    equal(save(draft, target), false)
    equal(counters.backups, 1)
    equal(counters.writes, 0)
    equal(counters.rollbacks, 0)
    equal(files[filename][key .. "#nameL10nKey"], "external")
    equal(draft.edits.displayName.value, "new name")
end)

test("failed backup, write and verification keep draft; write/verify roll back", function()
    for _, phase in ipairs({"backup", "write", "verify"}) do
        local draft, target = fixture({displayName = "old name"})
        Detail.set(draft, "displayName", "new name")
        failAt = phase
        equal(save(draft, target), false)
        equal(files[filename][key .. "#name"], "old name")
        equal(counters.rollbacks, phase == "backup" and 0 or 1)
        equal(draft.edits.displayName.value, "new name")
    end
end)

test("preplaced plan stays metadata-only with absent XML transforms", function()
    local draft, target = fixture()
    draft.entry.isPreplaced = true
    draft.entry.position, draft.entry.rotation = nil, nil
    files[filename][key .. "#position"], files[filename][key .. "#rotation"] = nil, nil
    Detail.set(draft, "displayName", "Map shed")
    assert(save(draft, target))
    equal(files[filename][key .. "#name"], "Map shed")
    equal(files[filename][key .. "#position"], nil)
    equal(files[filename][key .. "#rotation"], nil)
end)

dofile(modules .. "/MPTPlaceableDetail.lua")
local Form = MPTPlaceableDetail
test("production patch combines scene and form without touching empty image", function()
    local entry = {xmlMetadata = {customImageElementExists = true}}
    local draft = Form.open(Metadata, entry)
    Form.set(draft, "farmId", "0")
    Form.set(draft, "canBeDeletedOverwrite", "false")
    local scene = {displayName = "Barn", customImageFilename = "", farmId = -1}
    local fields = assert(Form.fields(entry, draft, scene))
    equal(#fields, 3)
    equal(fields[1].value, false)
    equal(fields[2].value, 0)
    equal(#assert(Form.fields(entry, draft, scene, true)), 2)
    Form.set(draft, "displayName", "Barn")
    equal(#assert(Form.fields(entry, draft, scene)), 3)
    Form.set(draft, "displayName", "Other")
    assert(not Form.fields(entry, draft, scene))
end)

test("production patch distinguishes unset and explicit image removal", function()
    local entry = {xmlMetadata = {customImageElementExists = true, canBeDeletedOverwrite = false}}
    local draft = Form.open(Metadata, entry)
    equal(#assert(Form.fields(entry, draft, entry.xmlMetadata)), 0)
    Form.set(draft, "canBeDeletedOverwrite", "unset")
    Form.set(draft, "customImageFilename", "")
    local fields = assert(Form.fields(entry, draft, entry.xmlMetadata))
    equal(#fields, 2)
    equal(fields[1].value, nil)
    equal(fields[2].field, "customImageFilename")
    Form.set(draft, "farmId", "1.2")
    assert(not Form.fields(entry, draft, entry.xmlMetadata))
end)

M79Utils.getPlaceableUniqueIdComparisonKey = function(id) return id end
local function savePatch(entry, fields)
    return Transaction.saveChanges(toolkit, filename, {{
        entry = entry, attrs = {}, metadataFields = fields, existingOnly = true,
        syncMetadata = true, metadataOnly = true, requireUniqueId = true
    }}, {}, {normalizeTransforms = false, skipUnchangedWrite = true})
end

test("one production operation verifies multiple fields and preserves unrelated content", function()
    local draft = fixture({customImageElementExists = true})
    local fields = {{field = "displayName", value = "Test"}, {field = "farmId", value = 0}}
    assert(savePatch(draft.entry, fields))
    equal(counters.writes, 1)
    equal(files[filename][key .. "#name"], "Test")
    equal(files[filename][key .. "#farmId"], 0)
    equal(files[filename][key .. ".customImage"], true)
    equal(files[filename][key .. ".configuration(0)#id"], "keep")
    equal(files[filename][secondKey .. "#position"], "001 2 3.000")
end)

test("failed restore identifies the surviving backup", function()
    local draft = fixture()
    local originalCopy = copyFile
    copyFile = function() return false end
    failAt = "verify"
    local ok, reason = savePatch(draft.entry, {{field = "displayName", value = "Test"}})
    copyFile = originalCopy
    assert(not ok and reason:find("rollback failed") and reason:find(backupFilename, 1, true), reason)
    assert(files[backupFilename])
end)

test("production identity guard checks source and preplaced flag after backup", function()
    for _, field in ipairs({"#filename", "#modName", "#isPreplaced"}) do
        local draft = fixture()
        afterBackup = function(xml) xml[key .. field] = field == "#isPreplaced" or "changed" end
        assert(not savePatch(draft.entry, {{field = "farmId", value = 0}}))
        equal(counters.writes, 0)
    end
end)

test("image acquires a foreign attribute between preflight and write", function()
    local draft = fixture({customImageElementExists = true})
    getXMLNumOfAttributes = function() return counters.backups end
    getXMLAttributeName = function() return "other" end
    getXMLString = function() return nil end
    getXMLNumOfChildren = function() return 0 end
    getXMLNumOfElements = function() return 1 end
    assert(not savePatch(draft.entry, {{field = "customImageFilename"}}))
    equal(counters.backups, 1)
    equal(counters.writes, 0)
end)

test("no-op and retry of failed projection never write a second transaction", function()
    local entry = fixture().entry
    entry.status = {previewLoaded = true}
    local attrs = {mptPreviewOnly = true}
    function entityExists(node) return node == 10 end
    function getUserAttribute(_, name) return attrs[name] end
    MPTPreviewManager = {getPreviewAttribute = function(_, key) return entry[key] end}
    toolkit.placeablesByUniqueId = {shed = entry}
    toolkit.previewNodesByRuntimeKey = {[entry.runtimeKey] = 10}
    toolkit.detailDrafts = {shed = Form.begin(toolkit, entry, 10)}
    assert(Form.save(toolkit, entry))
    equal(counters.backups, 0)
    local draft = Form.begin(toolkit, entry, 10)
    toolkit.detailDrafts.shed = draft
    Form.set(draft, "displayName", "Stable")
    entry.status.duplicateUniqueIdIdentity = true
    assert(not Form.save(toolkit, entry))
    equal(counters.backups, 0)
    entry.status.duplicateUniqueIdIdentity = false
    function setUserAttribute() error("simulated projection failure") end
    local ok, message = Form.save(toolkit, entry)
    assert(not ok and message:find("editor sync pending"))
    equal(files[filename][key .. "#name"], "Stable")
    attrs.mpt01_displayName = "External"
    function setUserAttribute(_, name, _, value) attrs[name] = value end
    assert(not Form.save(toolkit, entry))
    equal(attrs.mpt01_displayName, "External")
    attrs.mpt01_displayName = nil
    assert(Form.save(toolkit, entry))
    equal(attrs.mpt01_displayName, "Stable")
    equal(counters.writes, 1)
    equal(toolkit.detailPending, nil)
    equal(toolkit.detailDrafts.shed, nil)
end)

test("a concurrent scene edit after backup prevents the write", function()
    local entry = fixture().entry
    local attrs = {mptPreviewOnly = true}
    function getUserAttribute(_, name) return attrs[name] end
    toolkit.placeablesByUniqueId.shed = entry
    local draft = Form.begin(toolkit, entry, 10)
    Form.set(draft, "displayName", "Draft")
    toolkit.detailDrafts.shed = draft
    afterBackup = function() attrs.mpt01_displayName = "External" end
    local saved, reason = Form.save(toolkit, entry)
    assert(not saved and tostring(reason):find("Scenegraph changed"))
    equal(counters.backups, 1)
    equal(counters.writes, 0)
    equal(toolkit.detailDrafts.shed, draft)
end)

test("image references are bounded and validated again after backup", function()
    local entry = fixture().entry
    local path = "D:/MyMap/Icons/Well.dds"
    local roots = {{directory = "D:/MyMap", prefix = "$mapdir$/"}}
    local function exists() return true end
    for _, invalid in ipairs({"D:/MyMap2/a.dds", "D:/MyMap/../a.dds", "D:/MyMap/a.xml", "D:/MyMap/dir:alt.png"}) do
        assert(not Form.imageReference(invalid, roots, exists))
    end
    equal(Form.imageReference(path, roots, exists), "$mapdir$/Icons/Well.dds")
    local oldRoots, oldExists = Form.imageRoots, fileExists
    Form.imageRoots = function() return roots end
    fileExists = function(name)
        if name == path then return counters.backups == 0 end
        return oldExists(name)
    end
    toolkit.placeablesByUniqueId.shed = entry
    local draft = Form.begin(toolkit, entry, 10)
    draft.imageFile = path
    Form.set(draft, "customImageFilename", "$mapdir$/Icons/Well.dds")
    toolkit.detailDrafts.shed = draft
    local saved, err = Form.save(toolkit, entry)
    Form.imageRoots, fileExists = oldRoots, oldExists
    assert(not saved and tostring(err):find("does not exist"), tostring(err))
    equal(counters.backups, 1)
    equal(counters.writes, 0)
end)

print(string.format("%d regression groups passed", count))
