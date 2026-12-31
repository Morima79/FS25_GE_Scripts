-- Author:Morima79
-- Name:Test ModPlaceableToolkit
-- Namespace: local
-- Description:Non-destructive smoke tests for ModPlaceableToolkit
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

source("editorUtils.lua")
-- Menu scripts have separate namespaces. Use the class explicitly exported
-- by the toolkit for both the runner and the individual test fixtures.
local ModPlaceableToolkit = _G["g_modPlaceableToolkitClass"]
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/std.lua")
source(gamePath .. "dataS/scripts/misc/Logging.lua")
-- The toolkit may already have loaded these modules in the current GE state.
-- They are not safe to source repeatedly and can otherwise become incomplete.
if XMLFile == nil then
    source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
end
if XMLManager == nil then
    source(gamePath .. "dataS/scripts/xml/XMLManager.lua")
end
if Files == nil then
    source(gamePath .. "dataS/scripts/Files.lua")
end
source(gamePath .. "dataS/scripts/utils/Utils.lua")

MPTTest = {
    passed = 0,
    failed = 0,
    skipped = 0
}

local function assertTrue(value, message)
    if not value then
        error(message or "Expected value to be true", 2)
    end
end

local function assertEqual(actual, expected, message)
    if actual ~= expected then
        error(string.format("%s (expected=%s, actual=%s)", message or "Values are not equal", tostring(expected), tostring(actual)), 2)
    end
end

local function hasMessage(value, code)
    if type(value) ~= "table" or value.params == nil then return false end
    if value.code == code then return true end
    for i = 2, value.count, 2 do
        if hasMessage(value.params[i], code) then return true end
    end
    return false
end

local function skip(message)
    return "skip", message
end

local function deleteTestFiles(filenames)
    for _, filename in ipairs(filenames) do
        if fileExists(filename) then
            deleteFile(filename)
        end
    end
end

function MPTTest:run(name, callback)
    local ok, status, detail = xpcall(callback, function(err)
        return tostring(err)
    end)
    -- Never carry a native GE selection into the next fixture. Several tests
    -- delete their synthetic nodes during cleanup, and a dangling selection
    -- can crash GE later without a Lua call stack.
    pcall(clearSelection)

    if not ok then
        self.failed = self.failed + 1
        printError(string.format("[MPT TEST] FAIL  %s\n%s", name, tostring(status)))
    elseif status == "skip" then
        self.skipped = self.skipped + 1
        printWarning(string.format("[MPT TEST] SKIP  %s - %s", name, tostring(detail)))
    else
        self.passed = self.passed + 1
        print(string.format("[MPT TEST] PASS  %s", name))
    end
end

-- Mark disposable fixtures independently of the production group writer.
local function markTestSections(path)
    local id = loadXMLFile("mptMarkSections", path)
    local xml = saveXMLFileToMemory(id)
    delete(id)
    local index = 0
    xml = xml:gsub("    <placeable ", function()
        index = index + 1
        if index > 2 then return "    <placeable " end
        return "    <!-- g:Yard -->\n    <placeable "
    end)
    assertTrue(index > 0, "No fixture entries to group")
    local out = assert(io.open(path, "w"))
    out:write((xml:gsub("</placeables>", "    <!-- g: -->\n</placeables>")))
    out:close()
    local layout = MPTPlaceableGroups.boundaries(path)
    assertTrue(layout and #layout.markers == math.min(index, 2) + 1, "Missing fixture markers")
end

function MPTTest:testAppendPreplacedWithoutEntries(toolkit)
    local originalLoad = XMLFile.load
    local loadCalls = 0

    XMLFile.load = function(...)
        loadCalls = loadCalls + 1
        return originalLoad(...)
    end

    local ok, err = pcall(function()
        local appended, result = MPTXmlTransaction.appendPreplacedEntries(toolkit, "unused.xml", {})
        assertTrue(appended, "Empty preplaced append failed")
        assertEqual(result.added, 0, "Empty preplaced append reported added entries")
        assertEqual(loadCalls, 0, "Empty preplaced append performed XML I/O")
    end)

    XMLFile.load = originalLoad

    if not ok then
        error(err, 0)
    end
end

function MPTTest:testLegacyPendingSaveHookRemoved(toolkit)
    assertTrue(toolkit.pendingUniqueIds == nil, "Legacy pending unique-ID queue is still initialized")
    assertTrue(toolkit.saveListener == nil, "Legacy map-save listener is still registered")
    assertTrue(toolkit.onSave == nil, "Legacy map-save callback is still available")
    assertTrue(toolkit.saveToXML == nil, "Legacy pending save method is still available")
end

function MPTTest:testUIErrorReporting(toolkit)
    local suffix = toolkit.detailMapChanged and MPTLocalization.text("saveMapHint", "status", "") or ""
    local originalUI = toolkit.ui
    local originalStatus = toolkit.lastUIStatus
    local originalErrorPrinter = toolkit.uiErrorPrinter
    local printedMessage = nil
    local displayedMessage = nil

    toolkit.uiErrorPrinter = function(message)
        printedMessage = message
    end
    toolkit.ui = {
        statusLabel = {
            setText = function(_, message)
                displayedMessage = message
            end
        }
    }

    local ok, err = pcall(function()
        toolkit:setUIError("Synthetic action failure")
        assertEqual(toolkit.lastUIStatus, "Synthetic action failure" .. suffix, "UI error did not update lastUIStatus")
        assertEqual(displayedMessage, "Synthetic action failure" .. suffix, "UI error did not update the status label")
        assertEqual(printedMessage, "[MPT] Synthetic action failure", "UI error did not use printError")

        printedMessage = nil
        displayedMessage = nil
        assertTrue(not toolkit:selectScenegraphNodeFromUI(nil), "Invalid Scenegraph selection was accepted")
        assertEqual(displayedMessage, MPTLocalization.text("nodeUnavailable") .. suffix, "Scenegraph selection error did not update the status label")
        assertEqual(printedMessage, "[MPT] " .. MPTLocalization.text("nodeUnavailable"), "Scenegraph selection error did not use printError")
    end)

    toolkit.uiErrorPrinter = originalErrorPrinter
    toolkit.ui = originalUI
    toolkit.lastUIStatus = originalStatus
    if not ok then error(err, 0) end
end

function MPTTest:testDialogTextWrapping()
    local originalOffsetX = MPTDialog.offsetX
    local originalOffsetY = MPTDialog.offsetY
    local originalAnchorProvider = MPTDialog.anchorProvider
    local originalSavePositionCallback = MPTDialog.savePositionCallback
    local paragraph = "This deliberately long paragraph verifies that normal words are wrapped before they can reach the fixed dialog border and become visually clipped."
    local wrappedParagraph = MPTDialog.wrapText(paragraph, 48)
    assertTrue(string.find(wrappedParagraph, "\n", 1, true) ~= nil, "Dialog paragraph was not wrapped")
    for line in string.gmatch(wrappedParagraph .. "\n", "([^\n]*)\n") do
        assertTrue(#line <= 48, "Dialog paragraph contains an overlong wrapped line")
    end

    local longToken = string.rep("a", 115)
    local wrappedToken = MPTDialog.wrapText(longToken, 40)
    assertEqual(string.gsub(wrappedToken, "\n", ""), longToken, "Dialog wrapping changed an unbroken token")
    assertEqual(MPTDialog.wrapText("First\r\n\r\nSecond", 40), "First\n\nSecond", "Dialog wrapping did not preserve paragraphs")

    local positionCallback = function() end
    local anchorProvider = function() return 10, 20, 1000, 800 end
    local originalPx = MPTDialog.px
    local positionOk, positionError = pcall(function()
        MPTDialog.px = function(value) return value end
        MPTDialog.configurePosition(123, 456, anchorProvider, positionCallback)
        assertEqual(MPTDialog.offsetX, 123, "Dialog X offset was not configured")
        assertEqual(MPTDialog.offsetY, 456, "Dialog Y offset was not configured")
        assertEqual(MPTDialog.anchorProvider, anchorProvider, "Dialog anchor provider was not configured")
        assertEqual(MPTDialog.savePositionCallback, positionCallback, "Dialog position callback was not configured")
        local resolvedX, resolvedY = MPTDialog.resolvePosition("Test", nil, nil)
        assertEqual(resolvedX, 133, "Dialog X position was not resolved relative to the toolkit")
        assertEqual(resolvedY, 476, "Dialog Y position was not resolved relative to the toolkit")

        MPTDialog.configurePosition(nil, nil, anchorProvider, positionCallback)
        local centeredX, centeredY = MPTDialog.resolvePosition("Test", nil, nil)
        assertEqual(centeredX, 150, "Dialog was not horizontally centered over the toolkit")
        assertEqual(centeredY, 366, "Dialog was not vertically centered over the toolkit")
        MPTDialog.px = function(value) return 2 * value end
        local scaledX, scaledY = MPTDialog.resolvePosition("Test", nil, nil, 960)
        assertEqual(scaledX, 30, "Dialog width was scaled twice")
        assertEqual(scaledY, 312, "Dialog height ignored the text scale")
    end)
    MPTDialog.px = originalPx
    MPTDialog.configurePosition(originalOffsetX, originalOffsetY, originalAnchorProvider, originalSavePositionCallback)
    if not positionOk then error(positionError, 0) end
end

function MPTTest:testUniqueIdUsesOccupiedSceneIds(toolkit)
    local originalFillPreplacedNodes = toolkit.fillPreplacedNodes
    local occupiedIds = {}
    local firstNode = createTransformGroup("MPT_Test_UniqueId")
    local secondNode = createTransformGroup("MPT_Test_UniqueId")

    local identity = "0123456789abcdef0123456789abcdef"
    assertEqual(
        M79Utils.getGeneratedPlaceableUniqueIdIdentity("placeable" .. identity),
        identity,
        "Configured placeable identity was not extracted"
    )
    assertEqual(
        M79Utils.getGeneratedPlaceableUniqueIdIdentity("preplaced_testObject_" .. identity),
        identity,
        "Preplaced identity was not extracted"
    )
    assertEqual(
        M79Utils.getGeneratedPlaceableUniqueIdIdentity("preplaced_testObject_0" .. identity),
        identity,
        "Toolkit preplaced identity with creator counter was not extracted"
    )
    assertEqual(
        M79Utils.getGeneratedPlaceableUniqueIdIdentity("placeable_testObject_0" .. identity),
        identity,
        "Named configured placeable identity was not extracted"
    )
    assertEqual(
        M79Utils.getPlaceableUniqueIdComparisonKey("placeable" .. identity),
        M79Utils.getPlaceableUniqueIdComparisonKey("preplaced_testObject_" .. identity),
        "Generated placeable prefixes changed the comparison identity"
    )
    assertTrue(
        M79Utils.getGeneratedPlaceableUniqueIdIdentity("sellingStationTrain01") == nil,
        "A custom uniqueId was treated as a generated placeable ID"
    )

    toolkit.fillPreplacedNodes = function(_, _, preplacedNodes)
        for uniqueId, entry in pairs(occupiedIds) do
            preplacedNodes[uniqueId] = entry
        end
    end

    local ok, err = pcall(function()
        local firstId = toolkit:createNewUniqueId(firstNode)
        occupiedIds[firstId] = {node = firstNode, uniqueId = firstId}
        local secondId = toolkit:createNewUniqueId(secondNode)

        assertTrue(not string.isNilOrWhitespace(firstId), "First unique ID is empty")
        assertTrue(not string.isNilOrWhitespace(secondId), "Second unique ID is empty")
        assertTrue(firstId ~= secondId, "Occupied Scenegraph ID was reused")
    end)

    toolkit.fillPreplacedNodes = originalFillPreplacedNodes
    delete(firstNode)
    delete(secondNode)

    if not ok then
        error(err, 0)
    end
end

function MPTTest:testSyntheticCacheClassification()
    if MPTPlaceablesCache == nil then
        return skip("MPTPlaceablesCache is not loaded")
    end

    local filename = getAppDataPath() .. "mpt_placeables_cache_test.xml"
    if fileExists(filename) then
        deleteFile(filename)
    end

    local xmlFile = XMLFile.create("mptTestPlaceables", filename, "placeables")
    assertTrue(xmlFile ~= nil, "Could not create temporary placeables.xml")

    local function setEntry(index, attributes)
        local key = string.format("placeables.placeable(%d)", index)
        for attributeName, value in pairs(attributes) do
            if type(value) == "boolean" then
                xmlFile:setBool(key .. "#" .. attributeName, value)
            else
                xmlFile:setString(key .. "#" .. attributeName, value)
            end
        end
    end

    setEntry(0, {uniqueId = "mptBase", filename = "$data/placeables/base.xml"})
    xmlFile:setString("placeables.placeable(0).customImage#filename", "$mapdir$/textures/mptTest.dds")
    setEntry(1, {uniqueId = "mptMap", filename = "$mapdir$/placeables/map.xml"})
    setEntry(2, {uniqueId = "mptMod", modName = "FS25_MPT_Test", filename = "$moddir$FS25_MPT_Test/placeable.xml", boughtWithFarmlandOverwrite = false})
    setEntry(3, {uniqueId = "mptPreplaced", isPreplaced = true, boughtWithFarmlandOverwrite = true})
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(0)#start", "7 8 9")
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(0)#end", "10 11 12")
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(0)#id", "HUSBANDRY_SEGMENT")
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(1)#start", "10 11 13")
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(1)#end", "14 15 16")
    xmlFile:setString("placeables.placeable(3).husbandryFence.fence.segment(1)#id", "HUSBANDRY_SEGMENT")
    setEntry(4, {uniqueId = "mptMod", modName = "FS25_MPT_Test", filename = "duplicate.xml"})
    setEntry(5, {filename = "missingUniqueId.xml"})
    setEntry(6, {uniqueId = "mptFence", filename = "$data/placeables/fence.xml"})
    xmlFile:setString("placeables.placeable(6).newFence.segment(0)#start", "1 2 3")
    xmlFile:setString("placeables.placeable(6).newFence.segment(0)#end", "4 5 6")
    xmlFile:setString("placeables.placeable(6).newFence.segment(0)#id", "SEGMENT")
    xmlFile:setString("placeables.placeable(6).newFence.segment(1)#start", "4 5 7")
    xmlFile:setString("placeables.placeable(6).newFence.segment(1)#end", "8 9 10")
    xmlFile:setString("placeables.placeable(6).newFence.segment(1)#id", "SEGMENT")
    setEntry(7, {uniqueId = "mptRiceField", filename = "$data/placeables/brandless/riceField/riceField.xml"})
    xmlFile:setFloat("placeables.placeable(7).riceField.fields.field(0)#worldHeight", 56.5)
    xmlFile:setFloat("placeables.placeable(7).riceField.fields.field(0)#waterHeight", 0.25)
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(0)#initialFruit", "RICE")
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(0).v(0)", "-10 -20")
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(0).v(1)", "10 -20")
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(0).v(2)", "10 0")
    xmlFile:setFloat("placeables.placeable(7).riceField.fields.field(1)#worldHeight", 60)
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(1).v(0)", "30 40")
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(1).v(1)", "30 60")
    xmlFile:setString("placeables.placeable(7).riceField.fields.field(1).v(2)", "10 60")
    setEntry(8, {uniqueId = "mptGameToleranceFence", filename = "$data/placeables/fence.xml"})
    xmlFile:setString("placeables.placeable(8).newFence.segment(0)#start", "0 0 0")
    xmlFile:setString("placeables.placeable(8).newFence.segment(0)#end", "2 0 0")
    xmlFile:setString("placeables.placeable(8).newFence.segment(0)#id", "GATE")
    xmlFile:setString("placeables.placeable(8).newFence.segment(1)#start", "2.007 0 0")
    xmlFile:setString("placeables.placeable(8).newFence.segment(1)#end", "4 0 0")
    xmlFile:setString("placeables.placeable(8).newFence.segment(1)#id", "SEGMENT")
    setEntry(9, {uniqueId = "mptInvalidFenceCoordinates", filename = "$data/placeables/fence.xml"})
    xmlFile:setString("placeables.placeable(9).newFence.segment(0)#start", "invalid")
    xmlFile:setString("placeables.placeable(9).newFence.segment(0)#end", "4 0 0")
    xmlFile:setString("placeables.placeable(9).newFence.segment(0)#id", "SEGMENT")
    local duplicateIdentity = "920d12c8abdb856ce058bc68d2348044"
    setEntry(10, {
        uniqueId = "placeable_horseBarnSmall_0" .. duplicateIdentity,
        filename = "$data/placeables/brandless/animalHusbandries/horseBarnSmall/horseBarnSmall.xml"
    })
    setEntry(11, {
        uniqueId = "placeable" .. duplicateIdentity,
        filename = "$data/placeables/rudolfHormann/cowBarnMedium/cowBarnMedium.xml"
    })
    xmlFile:save()
    xmlFile:delete()

    local ok, err = pcall(function()
        local result, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Temporary placeables.xml was not loaded")
        assertEqual(#result.placeablesCache, 12, "Cache entry count differs from XML")
        assertEqual(result.placeablesCache[1].sourceType, "basegame", "Basegame source classification failed")
        assertEqual(result.placeablesCache[1].customImageFilename, "$mapdir$/textures/mptTest.dds", "customImage filename was not read")
        assertEqual(result.placeablesCache[2].sourceType, "map", "Map source classification failed")
        assertEqual(result.placeablesCache[3].sourceType, "mod", "Mod source classification failed")
        assertTrue(result.placeablesCache[1].boughtWithFarmlandOverwrite == nil, "Absent boughtWithFarmlandOverwrite received a cache default")
        assertTrue(not result.placeablesCache[1].boughtWithFarmlandOverwriteExists, "Absent boughtWithFarmlandOverwrite was marked present")
        assertTrue(result.placeablesCache[3].boughtWithFarmlandOverwrite == false, "Explicit false boughtWithFarmlandOverwrite changed in the cache")
        assertTrue(result.placeablesCache[3].boughtWithFarmlandOverwriteExists, "Explicit false boughtWithFarmlandOverwrite was marked absent")
        assertTrue(result.placeablesCache[4].isPreplaced, "isPreplaced was not read")
        assertTrue(result.placeablesCache[4].boughtWithFarmlandOverwrite, "Explicit true boughtWithFarmlandOverwrite changed in the cache")
        assertTrue(result.placeablesCache[4].boughtWithFarmlandOverwriteExists, "Explicit true boughtWithFarmlandOverwrite was marked absent")
        assertTrue(result.placeablesCache[4].hasHusbandryFence, "husbandryFence entry was not classified")
        assertEqual(#result.placeablesCache[4].husbandryFenceSegments, 2, "Husbandry fence segment count differs from XML")
        assertEqual(result.placeablesCache[4].husbandryFenceSegments[1].id, "HUSBANDRY_SEGMENT", "Husbandry fence segment ID was not read")
        assertTrue(result.placeablesCache[4].husbandryFenceSegmentChainValid, "Disconnected husbandry-fence runs were rejected")
        assertTrue(result.placeablesCache[3].status.duplicateUniqueId, "First duplicate entry was not marked")
        assertTrue(result.placeablesCache[5].status.duplicateUniqueId, "Second duplicate entry was not marked")
        assertTrue(result.placeablesCache[6].status.missingUniqueId, "Missing unique ID was not marked")
        local missingIdIssue = nil
        local fenceCoordinatesIssue = nil
        local husbandryFenceCoordinatesIssue = nil
        local duplicateIdentityIssue = nil
        for _, issue in ipairs(result.validationIssues) do
            if issue.code == "MISSING_UNIQUE_ID" then missingIdIssue = issue
            elseif issue.code == "FENCE_SEGMENT_COORDINATES_INVALID" then fenceCoordinatesIssue = issue
            elseif issue.code == "HUSBANDRY_FENCE_SEGMENT_COORDINATES_INVALID" then husbandryFenceCoordinatesIssue = issue
            elseif issue.code == "DUPLICATE_UNIQUE_ID_IDENTITY" then duplicateIdentityIssue = issue
            end
        end
        assertTrue(missingIdIssue ~= nil, "Missing unique ID issue was not created")
        assertEqual(missingIdIssue.severity, "warning", "Missing unique ID is not a warning")
        assertEqual(result.placeablesCache[6].runtimeKey, "placeable:5", "Missing-ID entry has no runtime key")
        assertTrue(result.placeablesByRuntimeKey["placeable:5"] == result.placeablesCache[6], "Runtime-key index is inconsistent")
        assertTrue(result.placeablesCache[7].isFence, "newFence entry was not classified as a fence")
        assertEqual(#result.placeablesCache[7].fenceSegments, 2, "Fence segment count differs from XML")
        assertEqual(result.placeablesCache[7].fenceSegments[1].id, "SEGMENT", "Fence segment ID was not read")
        assertTrue(result.placeablesCache[7].fenceSegmentChainValid, "Disconnected newFence runs were rejected")
        assertTrue(result.placeablesCache[10].status.invalidFenceSegments, "Invalid fence coordinates were accepted")
        assertTrue(fenceCoordinatesIssue ~= nil and fenceCoordinatesIssue.uniqueId == "mptInvalidFenceCoordinates", "Invalid fence coordinates produced no targeted validation issue")
        assertTrue(husbandryFenceCoordinatesIssue == nil, "Disconnected husbandry-fence runs produced a validation issue")
        assertTrue(result.placeablesCache[11].status.duplicateUniqueIdIdentity, "First generated identity collision was not marked")
        assertTrue(result.placeablesCache[12].status.duplicateUniqueIdIdentity, "Second generated identity collision was not marked")
        assertTrue(duplicateIdentityIssue ~= nil, "Generated identity collision produced no validation issue")
        local identityConvertible, identityConversionError = MPTPlaceableCreator.canConvertEntry(result.placeablesCache[12])
        assertTrue(not identityConvertible, "Generated identity collision remained convertible after cache reload")
        assertTrue(
            hasMessage(identityConversionError, "hashSelected"),
            "Generated identity collision did not report its conversion blocker"
        )
        local riceFieldEntry = result.placeablesCache[8]
        assertTrue(riceFieldEntry.isRiceField, "RiceField entry was not classified")
        assertEqual(#riceFieldEntry.riceFields, 2, "RiceField field count differs from XML")
        assertEqual(riceFieldEntry.riceFields[1].worldHeight, 56.5, "RiceField worldHeight was not read")
        assertEqual(riceFieldEntry.riceFields[1].waterHeight, 0.25, "RiceField waterHeight was not read")
        assertEqual(riceFieldEntry.riceFields[1].initialFruit, "RICE", "RiceField initialFruit was not read")
        assertEqual(#riceFieldEntry.riceFields[1].vertices, 3, "RiceField vertex count differs from XML")
        assertEqual(riceFieldEntry.riceFields[1].vertices[1].x, -10, "RiceField vertex X was not read")
        assertEqual(riceFieldEntry.riceFields[1].vertices[1].z, -20, "RiceField vertex Z was not read")
        assertEqual(riceFieldEntry.riceFields[2].worldHeight, 60, "Second RiceField worldHeight was not read")
        assertEqual(#riceFieldEntry.riceFields[2].vertices, 3, "Second RiceField vertex count differs from XML")
        assertTrue(result.placeablesCache[9].fenceSegmentChainValid, "Game-authored 7 mm fence connection tolerance was rejected")

        local folderCheckCount = 0
        local missingModResult, missingModLoaded = MPTPlaceablesCache.load(filename, {
            modExtractFolder = "C:/mpt_missing_mod_root",
            folderExists = function()
                folderCheckCount = folderCheckCount + 1
                return false
            end
        })
        assertTrue(missingModLoaded, "Cache reload for mod-directory memoization failed")
        assertEqual(folderCheckCount, 1, "The same mod directory was checked more than once")
        assertTrue(missingModResult.placeablesCache[3].status.missingMod, "First missing mod entry was not marked")
        assertTrue(missingModResult.placeablesCache[5].status.missingMod, "Second missing mod entry was not marked")

        local archiveChecks = 0
        local zipped, loadedZip = MPTPlaceablesCache.load(filename, {
            modExtractFolder = "C:/mpt_mods",
            folderExists = function() return false end,
            fileExists = function(path)
                archiveChecks = archiveChecks + 1
                return path == "C:/mpt_mods/" .. missingModResult.placeablesCache[3].modName .. "/modDesc.xml"
            end
        })
        assertTrue(loadedZip and not zipped.placeablesCache[3].status.missingMod
            and not zipped.placeablesCache[5].status.missingMod, "Virtual mod root marked as missing")
        assertEqual(archiveChecks, 1, "Repeated ZIP descriptor lookup")
    end)

    if fileExists(filename) then
        deleteFile(filename)
    end

    if not ok then
        error(err, 0)
    end
end

function MPTTest:testRiceFieldPreviewModel()
    assertTrue(MPTRiceFieldPreview ~= nil, "MPTRiceFieldPreview is not loaded")
    local riceFieldXml = M79Utils.normalizeSlashes(gamePath .. "data/placeables/brandless/riceField/riceField.xml")
    local riceFieldDefinition, riceFieldError = MPTPathResolver.resolvePlaceableDefinition(riceFieldXml, {
        gamePath = gamePath,
        sourceType = "basegame"
    })
    assertTrue(riceFieldDefinition ~= nil, "RiceField definition could not be resolved: " .. tostring(riceFieldError))
    local entry = {
        runtimeKey = "placeable:riceFieldTest",
        isRiceField = true,
        riceFields = {
            {
                worldHeight = 56.5,
                vertices = {
                    {x = -10, z = -20},
                    {x = 10, z = -20},
                    {x = 10, z = 0}
                }
            },
            {
                worldHeight = 60,
                vertices = {
                    {x = 30, z = 40},
                    {x = 30, z = 60},
                    {x = 10, z = 60}
                }
            }
        }
    }
    local anchor = MPTRiceFieldPreview.getAnchor(entry)
    assertTrue(anchor ~= nil, "RiceField anchor was not calculated")
    assertEqual(anchor.x, 0, "RiceField anchor X is not at the first-edge midpoint")
    assertEqual(anchor.y, 56.5, "RiceField anchor Y does not use worldHeight")
    assertEqual(anchor.z, -20, "RiceField anchor Z is not at the first-edge midpoint")
    assertTrue(math.abs(anchor.rotationY) < 0.000001, "RiceField anchor does not follow the first-edge orientation")

    local wrapper = createTransformGroup("mptRiceFieldPreviewTest")
    local propsNode = createTransformGroup("props")
    local fakeToolkit = {
        placeablesByRuntimeKey = {[entry.runtimeKey] = entry},
        selectedPlaceableRuntimeKey = entry.runtimeKey
    }
    link(getRootNode(), wrapper)
    link(wrapper, propsNode)
    local ok, err = pcall(function()
        local positioned, positionedAnchor = MPTRiceFieldPreview.apply(fakeToolkit, entry, wrapper)
        assertTrue(positioned, "RiceField preview could not be positioned")
        assertTrue(positionedAnchor ~= nil, "RiceField preview returned no anchor")
        local x, y, z = getWorldTranslation(wrapper)
        local _, rotationY = getWorldRotation(wrapper)
        assertEqual(x, 0, "RiceField wrapper X differs from anchor")
        assertEqual(y, 56.5, "RiceField wrapper Y differs from anchor")
        assertEqual(z, -20, "RiceField wrapper Z differs from anchor")
        assertTrue(math.abs(rotationY) < 0.000001, "RiceField wrapper rotation differs from first-edge orientation")
        assertTrue(M79Utils.toBool(getUserAttribute(wrapper, "mptRiceFieldPreview")), "RiceField preview attribute is missing")
        assertTrue(M79Utils.toBool(getUserAttribute(wrapper, "mptPreviewReadOnly")), "RiceField read-only attribute is missing")
        assertEqual(getUserAttribute(wrapper, "mptRiceFieldAnchor"), "0.000 56.500 -20.000", "RiceField anchor attribute differs")
        assertTrue(math.abs(getUserAttribute(wrapper, "mptRiceFieldRotationY")) < 0.000001, "RiceField rotation attribute differs")
        local pumpLoaded, pumpNode = MPTRiceFieldPreview.ensurePumpPreview(wrapper, riceFieldDefinition, entry)
        assertTrue(pumpLoaded, "RiceField pump preview could not be loaded: " .. tostring(pumpNode))
        assertTrue(pumpNode == MPTRiceFieldPreview.getPumpPreview(wrapper), "RiceField pump preview was not linked below props")
        assertTrue(M79Utils.toBool(getUserAttribute(pumpNode, "mptRiceFieldPumpPreview")), "RiceField pump preview attribute is missing")
        local secondPumpNode = MPTRiceFieldPreview.getPumpPreview(wrapper, 2)
        assertTrue(secondPumpNode ~= nil, "Second RiceField pump preview was not created")
        local secondAnchor = MPTRiceFieldPreview.getAnchor(entry, 2)
        local secondX, secondY, secondZ = getWorldTranslation(secondPumpNode)
        local _, secondRotationY = getWorldRotation(secondPumpNode)
        assertEqual(secondX, secondAnchor.x, "Second RiceField pump X differs from its field anchor")
        assertEqual(secondY, secondAnchor.y, "Second RiceField pump Y does not use its field worldHeight")
        assertEqual(secondZ, secondAnchor.z, "Second RiceField pump Z differs from its field anchor")
        assertTrue(math.abs(secondRotationY - secondAnchor.rotationY) < 0.000001, "Second RiceField pump does not follow its first-edge orientation")
        local loadedAgain, existingPumpNode = MPTRiceFieldPreview.ensurePumpPreview(wrapper, riceFieldDefinition, entry)
        assertTrue(loadedAgain and existingPumpNode == pumpNode, "RiceField pump preview was loaded more than once")
        assertTrue(MPTRiceFieldPreview.getPumpPreview(wrapper, 2) == secondPumpNode, "Second RiceField pump preview was loaded more than once")
        assertTrue(MPTRiceFieldPreview.getAnchor({isRiceField = true, riceFields = {{worldHeight = 1, vertices = {}}}}) == nil, "Invalid RiceField produced an anchor")
    end)
    MPTRiceFieldPreview.removeDrawListener(fakeToolkit)
    if entityExists(wrapper) then delete(wrapper) end
    if not ok then error(err, 0) end
end

function MPTTest:testDebugGeometryRoot()
    assertTrue(MPTDebugRenderer ~= nil, "MPTDebugRenderer is not loaded")
    local root = createTransformGroup("mptDebugGeometryRootTest")
    local placeableNode = createTransformGroup("placeable")
    local propsNode = createTransformGroup("props")
    link(getRootNode(), root)
    link(root, placeableNode)
    link(root, propsNode)

    local ok, err = pcall(function()
        assertTrue(
            MPTDebugRenderer.getGeometryRoot(root) == placeableNode,
            "Debug geometry does not use only the placeable subtree"
        )
        delete(placeableNode)
        assertTrue(
            MPTDebugRenderer.getGeometryRoot(root) == nil,
            "Debug geometry fell back to props or another sibling subtree"
        )
    end)
    if entityExists(root) then delete(root) end
    if not ok then error(err, 0) end
end

function MPTTest:testPreplacedScenegraphIndex(toolkit)
    local node = createTransformGroup("preplaced_mptRuntimeTest")
    local orphanNode = createTransformGroup("preplaced_mptWithoutXmlEntry")
    local sceneFilenameNode = createTransformGroup("preplaced_mptSceneFilenameTest")
    local aiSplinesNode = createTransformGroup("aiSplines")
    link(getRootNode(), node)
    link(getRootNode(), orphanNode)
    link(getRootNode(), sceneFilenameNode)
    link(node, aiSplinesNode)
    setUserAttribute(node, "xmlFilename", UserAttributeType.STRING, "$mapdir$/mptRuntimeTest.xml")
    setUserAttribute(node, "customImageFilename", UserAttributeType.STRING, "$mapdir$/textures/preserved.dds")
    setUserAttribute(orphanNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(sceneFilenameNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(sceneFilenameNode, "uniqueId", UserAttributeType.STRING, "mptSceneFilenameTest")
    setUserAttribute(
        sceneFilenameNode,
        "xmlFilename",
        UserAttributeType.STRING,
        "$data/placeables/brandless/farmerKioskSmall/farmerKioskSmall.xml"
    )

    local oldCache = toolkit.placeablesCache
    local oldByRuntimeKey = toolkit.placeablesByRuntimeKey
    local oldByUniqueId = toolkit.placeablesByUniqueId
    local ok, err = pcall(function()
        local entry = {
            index = 0,
            runtimeKey = "placeable:0",
            uniqueId = "mptRuntimeTest",
            filename = "$mapdir$/mptRuntimeTest.xml",
            customImageFilename = "$mapdir$/textures/mptPreplacedTest.dds",
            boughtWithFarmlandOverwrite = true,
            boughtWithFarmlandOverwriteExists = true,
            isPreplaced = true,
            status = {previewLoaded = false}
        }
        local sceneFilenameEntry = {
            index = 1,
            runtimeKey = "placeable:1",
            uniqueId = "mptSceneFilenameTest",
            filename = nil,
            isPreplaced = true,
            status = {previewLoaded = false}
        }
        toolkit.placeablesCache = {entry, sceneFilenameEntry}
        toolkit.placeablesByRuntimeKey = {
            [entry.runtimeKey] = entry,
            [sceneFilenameEntry.runtimeKey] = sceneFilenameEntry
        }
        toolkit.placeablesByUniqueId = {[sceneFilenameEntry.uniqueId] = sceneFilenameEntry}
        local scene = toolkit:refreshPreviewNodeIndex()
        local found = false
        for _, item in ipairs(scene) do
            if item.node == node then found = item.callback == "Placeable.onCreate" and item.uniqueId == entry.uniqueId end
        end
        assertTrue(found, "Validation received stale preplaced attributes")
        assertTrue(entry.status.previewLoaded, "Preplaced node without onCreate was not detected")
        assertTrue(toolkit.previewNodesByRuntimeKey[entry.runtimeKey] == node, "Preplaced runtime key was not mapped to its Scenegraph node")
        assertEqual(getUserAttribute(node, "onCreate"), "Placeable.onCreate", "Missing official preplaced onCreate was not added")
        assertEqual(getUserAttribute(node, "uniqueId"), entry.uniqueId, "Missing official preplaced uniqueId was not added")
        assertEqual(getUserAttribute(node, "aiSplines"), I3DUtil.getNodePathIndices(aiSplinesNode, node, false), "Missing official preplaced aiSplines path was not added")
        assertEqual(getUserAttribute(node, "customImageFilename"), "$mapdir$/textures/preserved.dds", "Existing official preplaced customImageFilename was overwritten")
        assertTrue(M79Utils.toBool(getUserAttribute(node, "boughtWithFarmlandOverwrite")), "Missing official preplaced boolean was not loaded from XML")
        assertTrue(getUserAttribute(node, "canBeDeletedOverwrite") == nil, "Optional preplaced canBeDeletedOverwrite was added without an XML attribute")
        assertEqual(getUserAttribute(node, "xmlFilename"), "$mapdir$/mptRuntimeTest.xml", "GIANTS preplaced xmlFilename was renamed")
        assertTrue(getUserAttribute(node, MPTPlaceableMetadata.getScenegraphUserAttributeName("customImageFilename", false)) == nil, "GIANTS preplaced customImageFilename received a toolkit prefix")
        assertTrue(sceneFilenameEntry.status.previewLoaded,
            "Preplaced entry without cache filename was not matched through its uniqueId")
        assertEqual(sceneFilenameEntry.sceneNode, sceneFilenameNode,
            "Preplaced entry without cache filename was mapped to the wrong Scenegraph node")
        assertTrue(sceneFilenameEntry.filename == nil,
            "Scenegraph xmlFilename was copied into the intentionally dateiless preplaced XML cache entry")
        assertEqual(
            getUserAttribute(sceneFilenameNode, "xmlFilename"),
            "$data/placeables/brandless/farmerKioskSmall/farmerKioskSmall.xml",
            "Preplaced Scenegraph xmlFilename changed while matching a dateiless XML entry"
        )

        entry.xmlMetadata = {
            boughtWithFarmlandOverwrite = true,
            boughtWithFarmlandOverwriteExists = true,
            canBeDeletedOverwrite = false,
            canBeDeletedOverwriteExists = true
        }
        toolkit:refreshPreviewNodeIndex({syncOptionalMetadata = true})
        assertTrue(getUserAttribute(node, "canBeDeletedOverwrite") ~= nil, "Explicit false preplaced attribute was not synchronized from XML")
        assertTrue(not M79Utils.toBool(getUserAttribute(node, "canBeDeletedOverwrite")), "Explicit false preplaced XML value changed during synchronization")
        entry.xmlMetadata = {}
        toolkit:refreshPreviewNodeIndex({syncOptionalMetadata = true})
        assertTrue(getUserAttribute(node, "canBeDeletedOverwrite") == nil, "Externally removed preplaced XML attribute remained in the Scenegraph")
        assertTrue(getUserAttribute(node, "boughtWithFarmlandOverwrite") == nil, "Externally removed boughtWithFarmlandOverwrite remained in the Scenegraph")

        entry.xmlMetadata = {
            boughtWithFarmlandOverwrite = true,
            boughtWithFarmlandOverwriteExists = true
        }
        toolkit:refreshPreviewNodeIndex({syncOptionalMetadata = true})
        assertTrue(M79Utils.toBool(getUserAttribute(node, "boughtWithFarmlandOverwrite")), "Present boughtWithFarmlandOverwrite was not restored from XML")

        setUserAttribute(node, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, false)
        toolkit:refreshPreviewNodeIndex()
        assertTrue(not M79Utils.toBool(getUserAttribute(node, "boughtWithFarmlandOverwrite")), "Existing official preplaced boolean was overwritten")

        removeUserAttribute(node, "customImageFilename")
        removeUserAttribute(node, "boughtWithFarmlandOverwrite")
        assertEqual(MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(node, entry), 2, "Unexpected number of missing official preplaced attributes was added")
        assertEqual(getUserAttribute(node, "customImageFilename"), entry.customImageFilename, "Missing official preplaced customImageFilename was not added")
        assertTrue(M79Utils.toBool(getUserAttribute(node, "boughtWithFarmlandOverwrite")), "Missing official preplaced boolean was not added")

        assertEqual(getUserAttribute(orphanNode, "xmlFilename"), "", "Preplaced node without XML entry received no editable xmlFilename")
        assertEqual(getUserAttribute(orphanNode, "uniqueId"), "", "Preplaced node without XML entry received no editable uniqueId")
        assertTrue(getUserAttribute(orphanNode, "boughtWithFarmlandOverwrite") == nil, "Preplaced node without XML entry received boughtWithFarmlandOverwrite")
        assertEqual(getUserAttribute(orphanNode, "customImageFilename"), "", "Preplaced node without XML entry received no editable customImageFilename")
        assertEqual(getUserAttribute(orphanNode, "aiSplines"), "", "Preplaced node without XML entry received no editable aiSplines attribute")
        assertTrue(getUserAttribute(orphanNode, "canBeDeletedOverwrite") == nil, "Preplaced node without XML entry received canBeDeletedOverwrite")

        delete(aiSplinesNode)
        for _, attributeName in ipairs({
            "onCreate",
            "xmlFilename",
            "uniqueId",
            "boughtWithFarmlandOverwrite",
            "customImageFilename",
            "aiSplines"
        }) do
            removeUserAttribute(node, attributeName)
        end
        local defaultEntry = {isPreplaced = true}
        assertEqual(MPTPlaceableMetadata.ensureOfficialPreplacedUserAttributes(node, defaultEntry), 5, "Required preplaced attributes without XML values were not all added")
        assertEqual(getUserAttribute(node, "onCreate"), "Placeable.onCreate", "Default official preplaced onCreate differs")
        assertEqual(getUserAttribute(node, "xmlFilename"), "", "Missing XML reference did not create an empty xmlFilename attribute")
        assertEqual(getUserAttribute(node, "uniqueId"), "", "Missing XML uniqueId did not create an empty user attribute")
        assertTrue(getUserAttribute(node, "boughtWithFarmlandOverwrite") == nil, "Missing XML value created boughtWithFarmlandOverwrite")
        assertEqual(getUserAttribute(node, "customImageFilename"), "", "Missing custom image XML value did not create an empty user attribute")
        assertEqual(getUserAttribute(node, "aiSplines"), "", "Missing aiSplines node did not create an empty user attribute")
        assertTrue(getUserAttribute(node, "canBeDeletedOverwrite") == nil, "Default official preplaced attributes included canBeDeletedOverwrite")
    end)

    toolkit.placeablesCache = oldCache
    toolkit.placeablesByRuntimeKey = oldByRuntimeKey
    toolkit.placeablesByUniqueId = oldByUniqueId
    if entityExists(node) then delete(node) end
    if entityExists(orphanNode) then delete(orphanNode) end
    if entityExists(sceneFilenameNode) then delete(sceneFilenameNode) end
    toolkit:refreshPreviewNodeIndex()
    if not ok then error(err, 0) end
end

local deleteTestFolder

function MPTTest:testPhase5ValidationAndXmlSafety(toolkit)
    assertTrue(MPTValidation ~= nil, "MPTValidation is not loaded")
    local fakeEntry = {
        runtimeKey = "placeable:0",
        filename = "missing.xml",
        status = {missingUniqueId = true, previewLoaded = false}
    }
    local firstDuplicateEntry = {
        runtimeKey = "placeable:1",
        uniqueId = "mptDuplicateValidation",
        filename = "duplicateA.xml",
        status = {duplicateUniqueId = true, previewLoaded = false}
    }
    local secondDuplicateEntry = {
        runtimeKey = "placeable:2",
        uniqueId = "mptDuplicateValidation",
        filename = "duplicateB.xml",
        status = {duplicateUniqueId = true, previewLoaded = false}
    }
    local missingModEntry = {
        runtimeKey = "placeable:3",
        uniqueId = "mptMissingModValidation",
        filename = "$moddir$FS25_MPT_Missing/placeable.xml",
        status = {missingMod = true, previewLoaded = false}
    }
    local fakeToolkit = {
        settings = {},
        validationIssues = {
            {
                severity = "warning",
                code = "MISSING_UNIQUE_ID",
                runtimeKey = fakeEntry.runtimeKey,
                message = "Missing uniqueId at placeables.placeable(0)"
            },
            {
                severity = "error",
                code = "DUPLICATE_UNIQUE_ID",
                runtimeKey = firstDuplicateEntry.runtimeKey,
                uniqueId = firstDuplicateEntry.uniqueId,
                message = "Duplicate uniqueId is used by two entries"
            },
            {
                severity = "error",
                code = "MISSING_MOD",
                runtimeKey = missingModEntry.runtimeKey,
                uniqueId = missingModEntry.uniqueId,
                message = "Mod folder or ZIP not found"
            }
        },
        placeablesCache = {fakeEntry, firstDuplicateEntry, secondDuplicateEntry, missingModEntry},
        placeablesByRuntimeKey = {
            [fakeEntry.runtimeKey] = fakeEntry,
            [firstDuplicateEntry.runtimeKey] = firstDuplicateEntry,
            [secondDuplicateEntry.runtimeKey] = secondDuplicateEntry,
            [missingModEntry.runtimeKey] = missingModEntry
        },
        placeablesByUniqueId = {
            [firstDuplicateEntry.uniqueId] = firstDuplicateEntry,
            [missingModEntry.uniqueId] = missingModEntry
        }
    }
    local validation = MPTValidation.scan(fakeToolkit)
    local codes = {}
    local issueCounts = {}
    local missingUniqueIdIssue = nil
    for _, issue in ipairs(validation.issues) do
        codes[issue.code] = true
        issueCounts[issue.code] = (issueCounts[issue.code] or 0) + 1
        if issue.code == "MISSING_UNIQUE_ID" then missingUniqueIdIssue = issue end
    end
    assertTrue(codes.MISSING_UNIQUE_ID, "Read-only validation missed MISSING_UNIQUE_ID")
    assertEqual(missingUniqueIdIssue.severity, "warning", "Missing unique ID was treated as a validation error")
    assertEqual(issueCounts.MISSING_UNIQUE_ID, 1, "MISSING_UNIQUE_ID was reported more than once for one XML entry")
    assertEqual(issueCounts.DUPLICATE_UNIQUE_ID, 2, "DUPLICATE_UNIQUE_ID was not reported exactly once per XML entry")
    assertEqual(issueCounts.MISSING_MOD, 1, "MISSING_MOD was reported more than once for one XML entry")
    assertTrue(MPTValidation.shouldWarnMissingPreview(fakeEntry, true), "Partial preview load no longer reports MISSING_PREVIEW")
    assertTrue(not MPTValidation.shouldWarnMissingPreview(fakeEntry, false), "Intentionally cleared temporary previews still report MISSING_PREVIEW")
    assertTrue(MPTValidation.shouldWarnMissingPreview({isPreplaced = true}, false), "Missing real preplaced node is no longer reported")
    assertEqual(codes.MISSING_PREVIEW == true, MPTPreviewManager.getTemporaryRoot() ~= nil, "MISSING_PREVIEW did not follow temporary-root state")

    local synchronizedEntry = {
        runtimeKey = "placeable:sync",
        uniqueId = "mptPreplacedSynchronized",
        isPreplaced = true,
        status = {}
    }
    local missingSceneEntry = {
        runtimeKey = "placeable:missingScene",
        uniqueId = "mptPreplacedMissingScene",
        isPreplaced = true,
        status = {}
    }
    local synchronization = MPTValidation.scanPreplacedSynchronization({
        placeablesCache = {synchronizedEntry, missingSceneEntry}
    }, {
        sceneEntries = {
            {node = 1001, callback = "Placeable.onCreate", uniqueId = synchronizedEntry.uniqueId},
            {node = 1002, callback = "Placeable.onCreate", uniqueId = "mptPreplacedMissingXml"},
            {node = 1003, callback = "Placeable.onCreate", uniqueId = ""},
            {node = 1004, callback = "Placeable.onCreate", uniqueId = "mptPreplacedDuplicateScene"},
            {node = 1005, callback = "Placeable.onCreate", uniqueId = "mptPreplacedDuplicateScene"}
        }
    })
    assertTrue(not synchronization.isSynchronized, "Preplaced synchronization accepted blocking mismatches")
    assertEqual(#synchronization.matched, 1, "Synchronized preplaced pair was not matched")
    assertEqual(#synchronization.xmlWithoutScene, 1, "Missing preplaced Scenegraph object was not detected")
    assertEqual(#synchronization.sceneWithoutXml, 1, "Missing preplaced XML entry was not detected")
    assertEqual(#synchronization.sceneMissingUniqueId, 1, "Missing Scenegraph uniqueId was not detected")
    assertEqual(#synchronization.duplicateSceneUniqueIds, 1, "Duplicate Scenegraph uniqueId was not detected")
    assertEqual(synchronization.blockingCount, 4, "Preplaced synchronization blocking count differs")
    assertTrue(
        string.find(MPTValidation.formatPreplacedSynchronizationSummary(synchronization), MPTLocalization.languageCode == "de" and "XML ohne Scenegraph=1" or "XML without Scenegraph=1", 1, true) ~= nil,
        "Preplaced synchronization summary omits the XML mismatch count"
    )
    local duplicateXmlSynchronization = MPTValidation.scanPreplacedSynchronization({
        placeablesCache = {
            {uniqueId = "mptDuplicateXmlPreplaced", isPreplaced = true, status = {duplicateUniqueId = true}},
            {uniqueId = "mptDuplicateXmlPreplaced", isPreplaced = true, status = {duplicateUniqueId = true}}
        }
    }, {
        sceneEntries = {{node = 1006, callback = "Placeable.onCreate", uniqueId = "mptDuplicateXmlPreplaced"}}
    })
    assertEqual(#duplicateXmlSynchronization.sceneWithoutXml, 0, "Duplicate XML uniqueId produced a false missing-XML Scenegraph issue")

    local originalLoadPlaceablesCache = toolkit.loadPlaceablesCache
    local originalPanelScan = toolkit.scanFencePanels
    local originalValidationScan = MPTValidation.scan
    local originalSetUIStatus = toolkit.setUIStatus
    local originalGetMissingUniqueIdCount = toolkit.getMissingUniqueIdCount
    local originalPromptRepair = toolkit.promptRepairPreplacedSynchronization
    local originalCollectUnsavedPreviewChanges = toolkit.collectUnsavedPreviewChanges
    local originalSaveUnsavedPreviewChanges = toolkit.saveUnsavedPreviewChanges
    local originalShowYesNo = MPTDialog.showYesNo
    local originalValidationResult = toolkit.validationResult
    local reloadCount = 0
    local validationScanCount = 0
    local repairPromptCount = 0
    local reloadOk, reloadError = pcall(function()
        toolkit.loadPlaceablesCache = function()
            reloadCount = reloadCount + 1
            return true
        end
        toolkit.scanFencePanels = function() return {}, 0 end
        MPTValidation.scan = function()
            validationScanCount = validationScanCount + 1
            assertEqual(reloadCount, validationScanCount, "Validate Data scanned before reloading the XML cache")
            return {
                issues = {},
                errors = 0,
                warnings = 0,
                preplacedSynchronization = {isSynchronized = true}
            }
        end
        toolkit.setUIStatus = function() end
        toolkit.getMissingUniqueIdCount = function() return 0 end
        toolkit.promptRepairPreplacedSynchronization = function()
            repairPromptCount = repairPromptCount + 1
            return false
        end
        toolkit:runReadOnlyValidation()
        assertEqual(reloadCount, 1, "Validate Data did not reload the XML cache exactly once")
        assertEqual(repairPromptCount, 0, "Validate Data prompted a repair for synchronized preplaced data")

        local saveCount = 0
        toolkit.collectUnsavedPreviewChanges = function()
            return {
                transforms = {{entry = {runtimeKey = "placeable:validationPrompt"}}},
                metadata = {},
                fencePointChangeCount = 0,
                fenceTransformErrors = {}
            }
        end
        toolkit.saveUnsavedPreviewChanges = function(_, changes, options)
            saveCount = saveCount + 1
            assertEqual(#changes.transforms, 1, "Validate Data save prompt lost the unsaved transform")
            assertTrue(options.suppressUIRefresh == true, "Validate Data save did not suppress the intermediate full UI refresh")
            return true, {}
        end
        MPTDialog.showYesNo = function(title, prompt, callback)
            assertEqual(title, MPTLocalization.text("saveBeforeValidation"), "Validate Data used the wrong save-prompt title")
            assertTrue(prompt:find(MPTLocalization.languageCode == "de" and "Nein: Prüfung abbrechen" or "No: cancel validation", 1, true) ~= nil, "Validate Data save prompt did not explain the cancel path")
            callback(true)
        end
        toolkit:validateDataFromUI()
        assertEqual(saveCount, 1, "Validate Data did not save after confirmation")
        assertEqual(reloadCount, 2, "Validate Data did not reload after the confirmed save")

        MPTDialog.showYesNo = function(_, _, callback) callback(false) end
        toolkit:validateDataFromUI()
        assertEqual(saveCount, 1, "Validate Data saved after the save prompt was declined")
        assertEqual(reloadCount, 2, "Validate Data continued after the save prompt was declined")
    end)
    toolkit.loadPlaceablesCache = originalLoadPlaceablesCache
    toolkit.scanFencePanels = originalPanelScan
    MPTValidation.scan = originalValidationScan
    toolkit.setUIStatus = originalSetUIStatus
    toolkit.getMissingUniqueIdCount = originalGetMissingUniqueIdCount
    toolkit.promptRepairPreplacedSynchronization = originalPromptRepair
    toolkit.collectUnsavedPreviewChanges = originalCollectUnsavedPreviewChanges
    toolkit.saveUnsavedPreviewChanges = originalSaveUnsavedPreviewChanges
    MPTDialog.showYesNo = originalShowYesNo
    toolkit.validationResult = originalValidationResult
    if not reloadOk then error(reloadError, 0) end

    local transformNode = createTransformGroup("MPT_EquivalentRotationValidation")
    link(getRootNode(), transformNode)
    local transformOk, transformError = pcall(function()
        setWorldTranslation(transformNode, 10, 20, 30)
        setWorldRotation(transformNode, 0, M79Utils.degToRad(-90), 0)
        local transformEntry = {position = "10 20 30", rotation = "0 270 0"}
        assertTrue(not MPTValidation.transformsDiffer(transformEntry, transformNode), "Equivalent Euler rotations produced TRANSFORM_CHANGED")
        setWorldRotation(transformNode, math.pi, M79Utils.degToRad(88.1), -math.pi)
        local signedHalfTurnEntry = {position = "10.000 20.000 30.000", rotation = "180.00 88.10 -180.00"}
        assertTrue(not MPTValidation.transformsDiffer(signedHalfTurnEntry, transformNode), "Equivalent signed 180-degree rotations produced TRANSFORM_CHANGED")
        local roundedRotationEntry = {position = "10.000 20.000 30.000", rotation = "0.00 -90.00 0.00"}
        setWorldRotation(transformNode, 0, M79Utils.degToRad(-89.996), 0)
        assertTrue(not MPTValidation.transformsDiffer(roundedRotationEntry, transformNode), "Sub-hundredth rotation produced TRANSFORM_CHANGED despite identical persisted precision")
        local nearGimbalEntry = {position = "10.000 20.000 30.000", rotation = "-180.00 -89.73 -180.00"}
        setWorldRotation(transformNode, math.pi, M79Utils.degToRad(-89.7288), math.pi)
        assertTrue(not MPTValidation.transformsDiffer(nearGimbalEntry, transformNode), "GE gimbal rounding produced TRANSFORM_CHANGED")
        assertEqual(M79Utils.normalizeRotation("0 -89.994 0"), "0.00 -89.99 0.00", "Rotation normalization did not preserve a change visible at two decimals")
        setWorldTranslation(transformNode, 71.802, 20, 30)
        local thousandthPositionEntry = {position = "71.803 20.000 30.000", rotation = "0 270 0"}
        local thousandthDifference = MPTValidation.getTransformDifference(thousandthPositionEntry, transformNode)
        assertTrue(thousandthDifference ~= nil and thousandthDifference.positionChanged, "Position change of exactly one thousandth was not detected")
        setWorldTranslation(transformNode, 10, 20, 30)
        setWorldRotation(transformNode, 0, M79Utils.degToRad(-89.75), 0)
        assertTrue(MPTValidation.transformsDiffer(transformEntry, transformNode), "Meaningful rotation change was not detected")
        local difference = MPTValidation.getTransformDifference(transformEntry, transformNode)
        assertTrue(difference.rotationChanged and not difference.positionChanged, "Transform diagnostic identified the wrong trigger")
        assertTrue(difference.rotationDifference > 0.2, "Transform diagnostic reported an implausible angle difference")
    end)
    if entityExists(transformNode) then delete(transformNode) end
    if not transformOk then error(transformError, 0) end

    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_phase5_sync_test_" .. testSuffix .. ".xml"
    local backupFilename = nil
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local backupFolder = getAppDataPath() .. "mpt_phase5_sync_backups_" .. testSuffix
    local preview
    createFolder(backupFolder)
    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptPhase5Sync", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create Phase 5 test XML")
        xmlFile:setString("placeables.placeable(0)#modName", "FS25_Test")
        xmlFile:setString("placeables.placeable(0)#filename", "$moddir$FS25_Test/test.xml")
        xmlFile:setString("placeables.placeable(0)#uniqueId", "phase5Test")
        xmlFile:setString("placeables.placeable(0)#position", "0 0 0")
        xmlFile:setString("placeables.placeable(0)#rotation", "0 0 0")
        xmlFile:setString("placeables.placeable(0)#name", "Keep metadata")
        xmlFile:setBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", false)
        xmlFile:setBool("placeables.placeable(0)#canBeDeletedOverwrite", true)
        xmlFile:setInt("placeables.placeable(0)#farmId", 7)
        xmlFile:setString("placeables.placeable(0)#nameL10nKey", "oldNameKey")
        xmlFile:setString("placeables.placeable(0).customImage#filename", "$mapdir$/old.dds")
        xmlFile:setString("placeables.placeable(1)#modName", "FS25_Untouched")
        xmlFile:setString("placeables.placeable(1)#filename", "$moddir$FS25_Untouched/test.xml")
        xmlFile:setString("placeables.placeable(1)#uniqueId", "normalizationOnly")
        xmlFile:setString("placeables.placeable(1)#position", "7.00000 8.5000 -0.0004")
        xmlFile:setString("placeables.placeable(1)#rotation", "10.12349 11.000 12.50")
        xmlFile:setString("placeables.placeable(1)#name", "Untouched metadata")
        xmlFile:setBool("placeables.placeable(2)#isPreplaced", true)
        xmlFile:setString("placeables.placeable(2)#uniqueId", "phase5PreplacedHandleTest")
        xmlFile:save()
        xmlFile:delete()

        local backupError
        backupFilename, backupError = MPTValidation.createXmlBackup(filename)
        assertTrue(backupFilename ~= nil and fileExists(backupFilename), "XML backup failed: " .. tostring(backupError))

        toolkit.settings.placeablesConfigFilename = filename
        local preplacedEntries = toolkit:getPreplacedConfigEntries()
        assertTrue(
            preplacedEntries.phase5PreplacedHandleTest ~= nil,
            "Preplaced config scan did not return the expected entry"
        )
        local currentEntry
        local context = setmetatable({
            settings = {placeablesConfigFilename = filename, backupFolder = backupFolder},
            loadPlaceablesCache = function(self, options)
                local cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
                assertTrue(loaded, "Could not reload the selected-save XML cache")
                assertTrue(options.suppressUIRefresh, "Selected sync did not suppress the intermediate interface refresh")
                currentEntry = cache.placeablesCache[1]
                self.placeablesByRuntimeKey = cache.placeablesByRuntimeKey
                self.placeablesByUniqueId = cache.placeablesByUniqueId
                self.selectedPlaceableRuntimeKey = currentEntry.runtimeKey
                return true
            end
        }, {__index = toolkit})
        local function saveTransformOnly(attrs)
            local applied, transaction = MPTXmlTransaction.saveChanges(context, filename, {{
                entry = currentEntry,
                attrs = attrs
            }})
            assertTrue(applied, "Transform-only transaction failed: " .. tostring(transaction))
            context:loadPlaceablesCache({suppressUIRefresh = true})
            return transaction.writeResult
        end
        context:loadPlaceablesCache({suppressUIRefresh = true})
        local writeResult = saveTransformOnly({
            uniqueId = "phase5Test",
            position = "1.23456 2 -0.0004",
            rotation = "4.56789 5 6",
            displayName = "Must not overwrite"
        })
        assertEqual(writeResult.transforms, 1, "Transform-only transaction did not report a change")
        assertEqual(writeResult.normalizedTransforms, 1, "Unchanged XML transforms were not normalized in the same save")
        local resultXml = XMLFile.load("mptPhase5Result", filename)
        assertTrue(resultXml ~= nil, "Could not reload Phase 5 test XML")
        local position = resultXml:getString("placeables.placeable(0)#position")
        local rotation = resultXml:getString("placeables.placeable(0)#rotation")
        local name = resultXml:getString("placeables.placeable(0)#name")
        assertEqual(position, "1.235 2.000 0.000", "Position was not normalized to three decimals")
        assertEqual(rotation, "4.57 5.00 6.00", "Rotation was not normalized to two decimals")
        assertEqual(name, "Keep metadata", "Normal sync modified metadata")
        assertEqual(resultXml:getString("placeables.placeable(1)#position"), "7.000 8.500 0.000", "Unchanged placeable position was not normalized")
        assertEqual(resultXml:getString("placeables.placeable(1)#rotation"), "10.12 11.00 12.50", "Unchanged placeable rotation was not normalized")
        assertEqual(resultXml:getString("placeables.placeable(1)#name"), "Untouched metadata", "Normalization changed unrelated metadata")
        resultXml:delete()

        writeResult = saveTransformOnly({
            uniqueId = "phase5Test",
            position = "1.23456 2 -0.0004",
            rotation = "4.56789 5 6"
        })
        assertEqual(writeResult.transforms, 0, "Repeated normalized transform sync reported another change")
        assertEqual(writeResult.normalizedTransforms, 0, "Repeated sync normalized XML transforms again")
        assertEqual(M79Utils.fmtRotDeg(0, M79Utils.degToRad(12.3456), 0), "0.00 12.35 0.00", "Scenegraph rotation was not formatted with two decimals")

        preview = createTransformGroup("MPT selected XML save")
        link(getRootNode(), preview)
        setWorldTranslation(preview, 1.235, 2, 0)
        setWorldRotation(preview, M79Utils.degToRad(4.57), M79Utils.degToRad(5), M79Utils.degToRad(6))
        MPTPreviewManager.applyPreviewAttributes(preview, {
            sourceType = "mod",
            runtimeKey = currentEntry.runtimeKey,
            xmlFilename = currentEntry.filename,
            uniqueId = currentEntry.uniqueId,
            boughtWithFarmlandOverwrite = true,
            canBeDeletedOverwrite = false,
            farmId = -1,
            displayName = "",
            nameL10nKey = "newNameKey",
            customImageFilename = ""
        })
        context.previewNodesByRuntimeKey = {[currentEntry.runtimeKey] = preview}
        M79Utils.selectAndRefresh(preview)
        local saved, saveError, changed, message = context:updateSelectedModPlaceableInXml({suppressUIRefresh = true})
        assertTrue(saved and changed, "Selected metadata sync failed: " .. tostring(saveError))
        assertTrue(message:find("transformChanged=false metadataChanged=true", 1, true) ~= nil, "Selected sync reported incorrect change flags")

        local metadataXml = XMLFile.load("mptPhase5MetadataResult", filename)
        assertTrue(metadataXml ~= nil, "Could not reload metadata sync test XML")
        assertTrue(metadataXml:getBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", false), "True boolean metadata was not written")
        assertTrue(metadataXml:hasProperty("placeables.placeable(0)#canBeDeletedOverwrite"), "Explicit false canBeDeletedOverwrite was removed from XML")
        assertTrue(not metadataXml:getBool("placeables.placeable(0)#canBeDeletedOverwrite", true), "Explicit false canBeDeletedOverwrite changed value")
        assertTrue(not metadataXml:hasProperty("placeables.placeable(0)#farmId"), "Default farmId remained in XML")
        assertTrue(not metadataXml:hasProperty("placeables.placeable(0)#name"), "Empty display name remained in XML")
        assertEqual(metadataXml:getString("placeables.placeable(0)#nameL10nKey"), "newNameKey", "nameL10nKey was not synchronized")
        assertTrue(not metadataXml:hasProperty("placeables.placeable(0).customImage#filename"), "Empty custom image filename remained in XML")
        assertTrue(not metadataXml:hasProperty("placeables.placeable(0).customImage"), "Empty customImage element remained in XML")
        metadataXml:delete()

        local emptyCustomImageXml = XMLFile.load("mptPhase5EmptyCustomImage", filename)
        assertTrue(emptyCustomImageXml ~= nil, "Could not load empty customImage cleanup fixture")
        emptyCustomImageXml:setString("placeables.placeable(0).customImage#filename", "temporary.dds")
        emptyCustomImageXml:removeProperty("placeables.placeable(0).customImage#filename")
        assertTrue(emptyCustomImageXml:hasProperty("placeables.placeable(0).customImage"), "Empty customImage cleanup fixture was not created")
        local emptyCustomImageValues = {
            boughtWithFarmlandOverwrite = true,
            canBeDeletedOverwrite = false,
            farmId = -1,
            displayName = "",
            nameL10nKey = "newNameKey",
            customImageFilename = ""
        }
        assertTrue(MPTPlaceableMetadata.valuesDifferFromEntry({
            boughtWithFarmlandOverwrite = true,
            nameL10nKey = "newNameKey",
            customImageElementExists = true
        }, emptyCustomImageValues), "Cached empty customImage element was not detected as an XML change")
        local removedEmptyCustomImage = MPTPlaceableMetadata.writeXml(
            emptyCustomImageXml,
            "placeables.placeable(0)",
            emptyCustomImageValues
        )
        assertTrue(removedEmptyCustomImage, "Existing empty customImage element was not detected as an XML change")
        assertTrue(not emptyCustomImageXml:hasProperty("placeables.placeable(0).customImage"), "Existing empty customImage element was not removed")
        emptyCustomImageXml:delete()

        local originalSave = XMLFile.save
        local writes = 0
        XMLFile.save = function(self, ...)
            writes = writes + 1
            return originalSave(self, ...)
        end
        local repeatOk, repeated, repeatError, repeatChanged = pcall(
            context.updateSelectedModPlaceableInXml, context, {suppressUIRefresh = true}
        )
        XMLFile.save = originalSave
        assertTrue(repeatOk and repeated and not repeatChanged, "Unchanged selected sync failed: " .. tostring(repeatError or repeated))
        assertEqual(writes, 0, "Unchanged selected sync rewrote XML")

        local absent = {key = "placeables.placeable(999)", uniqueId = "missing-fixture-id"}
        local added, missingKey = MPTXmlTransaction.addMissingUniqueIds(context, filename, {absent})
        assertTrue(not added and hasMessage(missingKey, "xmlGone"), "Missing XML key lost its diagnostic")
        local updated, missingId = MPTXmlTransaction.saveChanges(context, filename, {{
            entry = absent, requireUniqueId = true
        }})
        assertTrue(not updated and hasMessage(missingId, "idEntryMissing"), "Missing uniqueId lost its diagnostic")
        assertTrue(tostring(missingId):find(absent.uniqueId, 1, true) ~= nil, "Missing ID omitted from message")

        local externalXml = XMLFile.load("mptPhase5ExternalEdit", filename)
        externalXml:setString(currentEntry.key .. "#position", "30 40 50")
        externalXml:save()
        externalXml:delete()
        local conflictSaved, conflictError = context:updateSelectedModPlaceableInXml({suppressUIRefresh = true})
        assertTrue(not conflictSaved and hasMessage(conflictError, "externalPosition"),
            "Selected sync did not detect an external XML edit")
        local conflictXml = XMLFile.load("mptPhase5ConflictResult", filename)
        assertEqual(conflictXml:getString(currentEntry.key .. "#position"), "30 40 50", "Selected sync overwrote an external XML edit")
        conflictXml:setString("placeables.placeable(1)#uniqueId", currentEntry.uniqueId)
        conflictXml:save()
        conflictXml:delete()
        local duplicateSaved, duplicateError = context:updateSelectedModPlaceableInXml({suppressUIRefresh = true})
        assertTrue(not duplicateSaved and hasMessage(duplicateError, "idAmbiguous"),
            "Selected sync accepted a second occurrence of the cached unique ID")
    end)
    clearSelection()
    if preview ~= nil and entityExists(preview) then delete(preview) end
    toolkit.settings.placeablesConfigFilename = originalFilename
    deleteTestFolder(backupFolder)
    deleteTestFiles({filename, backupFilename})
    if not ok then error(err, 0) end
end

local function normalizeTestPath(path)
    return tostring(path or ""):gsub("\\", "/"):gsub("//+", "/")
end

local function getOwnedTestFolder(folder)
    local appDataRoot = normalizeTestPath(getAppDataPath()):gsub("/+$", "")
    local normalizedFolder = normalizeTestPath(folder):gsub("/+$", "")
    local relativeFolder = normalizedFolder:sub(#appDataRoot + 2)
    local folderName = relativeFolder:match("^([^/]+)$")
    if normalizedFolder:sub(1, #appDataRoot + 1):lower() ~= (appDataRoot .. "/"):lower()
        or folderName == nil
        or folderName:lower():sub(1, 3) ~= "mpt" then
        return nil, "Refusing to delete a folder outside the GE AppData mpt* test scope: " .. tostring(folder)
    end
    return normalizedFolder
end

deleteTestFolder = function(folder)
    local testFolder, scopeError = getOwnedTestFolder(folder)
    if testFolder == nil then
        return false, scopeError
    end
    if type(folderExists) ~= "function" then
        return false, "GIANTS folderExists API is not available"
    end
    if not folderExists(testFolder) then
        return true
    end
    if Files == nil or type(Files.getFilesRecursive) ~= "function" then
        return false, "GIANTS Files.getFilesRecursive API is not available"
    end
    if type(deleteFolder) ~= "function" then
        return false, "GIANTS deleteFolder API is not available"
    end

    local ok, files = pcall(Files.getFilesRecursive, testFolder)
    if not ok or type(files) ~= "table" then
        return false, "Could not enumerate test folder: " .. tostring(files)
    end

    local directories = {[testFolder:lower()] = testFolder}
    local function addDirectory(path)
        local normalizedPath = normalizeTestPath(path):gsub("/+$", "")
        local normalizedLower = normalizedPath:lower()
        local testFolderLower = testFolder:lower()
        if normalizedLower == testFolderLower
            or normalizedLower:sub(1, #testFolderLower + 1) == testFolderLower .. "/" then
            directories[normalizedLower] = normalizedPath
        end
    end

    for _, file in ipairs(files) do
        if type(file) == "table" and file.path ~= nil then
            if file.isDirectory then
                addDirectory(file.path)
            else
                local filename = normalizeTestPath(file.path)
                local parent = filename:match("^(.*)/[^/]+$")
                while parent ~= nil and #parent >= #testFolder do
                    addDirectory(parent)
                    if parent:lower() == testFolder:lower() then break end
                    parent = parent:match("^(.*)/[^/]+$")
                end
                if fileExists(filename) then
                    local deleteOk = pcall(deleteFile, filename)
                    if not deleteOk or fileExists(filename) then
                        return false, "Could not delete test file: " .. tostring(filename)
                    end
                end
            end
        end
    end

    local sortedDirectories = {}
    for _, directory in pairs(directories) do
        table.insert(sortedDirectories, directory)
    end
    table.sort(sortedDirectories, function(left, right)
        return #left > #right
    end)

    for _, directory in ipairs(sortedDirectories) do
        if folderExists(directory) then
            local deleteOk = pcall(deleteFolder, directory)
            if not deleteOk or folderExists(directory) then
                return false, "Could not delete test folder: " .. tostring(directory)
            end
        end
    end
    return true
end

local function deleteAllAppDataTestFolders()
    local appDataRoot = normalizeTestPath(getAppDataPath()):gsub("/+$", "")
    if Files == nil or type(Files.getFilesRecursive) ~= "function" then
        return false, "GIANTS Files.getFilesRecursive API is not available"
    end

    local ok, files = pcall(Files.getFilesRecursive, appDataRoot)
    if not ok or type(files) ~= "table" then
        return false, "Could not enumerate GE AppData: " .. tostring(files)
    end

    local testFolders = {}
    for _, file in ipairs(files) do
        if type(file) == "table" and file.isDirectory and file.path ~= nil then
            local normalizedPath = normalizeTestPath(file.path):gsub("/+$", "")
            local relativePath = normalizedPath:sub(#appDataRoot + 2)
            local folderName = relativePath:match("^([^/]+)$")
            if folderName ~= nil and folderName:lower():sub(1, 3) == "mpt" then
                testFolders[normalizedPath:lower()] = normalizedPath
            end
        end
    end

    local deleted = 0
    for _, folder in pairs(testFolders) do
        local removed, removeError = deleteTestFolder(folder)
        if not removed then
            return false, removeError
        end
        deleted = deleted + 1
    end
    return true, deleted
end

function MPTTest:testPreplacedSynchronizationRepair(toolkit)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local testRoot = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_preplaced_repair_" .. suffix)
    local filename = testRoot .. "placeables.xml"
    local backupFolder = testRoot .. "backups/"
    local node = createTransformGroup("MPT_Preplaced_Repair_Test")
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(testRoot)
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptPreplacedRepairFixture", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create preplaced repair fixture")
        xmlFile:setString("placeables.placeable(0)#uniqueId", "mptPreplacedRepairUntouched")
        xmlFile:setString("placeables.placeable(0)#filename", "$mapdir$/untouched.xml")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        link(getRootNode(), node)
        setUserAttribute(node, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
        setUserAttribute(node, "xmlFilename", UserAttributeType.STRING, "$mapdir$/preplacedRepair.xml")
        setUserAttribute(node, "uniqueId", UserAttributeType.STRING, "mptPreplacedRepair")
        setUserAttribute(node, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, true)
        setUserAttribute(node, "canBeDeletedOverwrite", UserAttributeType.BOOLEAN, false)
        setUserAttribute(node, "customImageFilename", UserAttributeType.STRING, "$mapdir$/textures/preplacedRepair.dds")

        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder
        local repaired, repairResult = toolkit:repairPreplacedSceneXmlEntry({
            node = node,
            name = getName(node),
            uniqueId = "mptPreplacedRepair"
        })
        assertTrue(repaired, "Preplaced XML repair failed: " .. tostring(repairResult))
        assertTrue(repairResult.backupFilename ~= nil and fileExists(repairResult.backupFilename), "Preplaced XML repair created no backup")

        local verify = XMLFile.load("mptPreplacedRepairResult", filename)
        assertTrue(verify ~= nil, "Could not verify repaired preplaced XML")
        assertEqual(verify:getNumOfElements("placeables.placeable"), 2, "Preplaced XML repair changed the entry count unexpectedly")
        local repairedKey = "placeables.placeable(1)"
        assertTrue(verify:getBool(repairedKey .. "#isPreplaced", false), "Repaired XML entry is not preplaced")
        assertEqual(verify:getString(repairedKey .. "#uniqueId"), "mptPreplacedRepair", "Repaired XML uniqueId differs")
        assertTrue(verify:getBool(repairedKey .. "#boughtWithFarmlandOverwrite", false), "Repaired XML lost boughtWithFarmlandOverwrite")
        assertTrue(verify:hasProperty(repairedKey .. "#canBeDeletedOverwrite"), "Repaired XML lost explicit canBeDeletedOverwrite")
        assertTrue(not verify:getBool(repairedKey .. "#canBeDeletedOverwrite", true), "Repaired XML changed canBeDeletedOverwrite")
        assertEqual(verify:getString(repairedKey .. ".customImage#filename"), "$mapdir$/textures/preplacedRepair.dds", "Repaired XML lost customImage")
        assertTrue(not verify:hasProperty(repairedKey .. "#filename"), "Repaired preplaced XML contains a filename")
        assertTrue(not verify:hasProperty(repairedKey .. "#position"), "Repaired preplaced XML contains a position")
        assertTrue(not verify:hasProperty(repairedKey .. "#rotation"), "Repaired preplaced XML contains a rotation")
        verify:delete()

        assertTrue(not toolkit:deleteOrphanPreplacedXmlEntry({uniqueId = "mptPreplacedRepair"}),
            "An XML entry with a live root is not an orphan")
        setUserAttribute(node, "uniqueId", UserAttributeType.STRING, "mptOtherOrphan")
        local removed, removeResult = toolkit:deleteOrphanPreplacedXmlEntry({uniqueId = "mptPreplacedRepair"})
        assertTrue(removed, "Orphan preplaced XML deletion failed: " .. tostring(removeResult))
        assertTrue(removeResult.backupFilename ~= nil and fileExists(removeResult.backupFilename), "Orphan XML deletion created no backup")
        local afterDelete = XMLFile.load("mptPreplacedRepairAfterDelete", filename)
        assertTrue(afterDelete ~= nil, "Could not verify orphan XML deletion")
        assertEqual(afterDelete:getNumOfElements("placeables.placeable"), 1, "Orphan XML deletion changed the wrong number of entries")
        assertEqual(afterDelete:getString("placeables.placeable(0)#uniqueId"), "mptPreplacedRepairUntouched", "Orphan XML deletion changed the unrelated entry")
        afterDelete:delete()

        local sceneDeleted, sceneDeleteResult = toolkit:deleteOrphanPreplacedSceneNode({
            node = node,
            uniqueId = "mptOtherOrphan"
        })
        assertTrue(sceneDeleted, "Orphan Scenegraph deletion failed: " .. tostring(sceneDeleteResult))
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    if entityExists(node) then delete(node) end
    deleteTestFolder(testRoot)
    if not ok then error(err, 0) end
end

function MPTTest:testPreplacedModelIdentity(toolkitClass, reference)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local folder = getAppDataPath() .. "mpt_model_id_" .. suffix .. "/"
    local path = folder .. "placeables.xml"
    local parent = createTransformGroup("MPT_Model_Id_Test")
    link(getRootNode(), parent)
    createFolder(folder)
    createFolder(folder .. "backups/")
    local ok, err = pcall(function()
        local xml = assert(XMLFile.create("mptModelId", path, "placeables"))
        xml:save()
        xml:delete()
        local t = setmetatable({settings = {placeablesConfigFilename = path, backupFolder = folder .. "backups/",
            modExtractFolder = ""}, isHeadless = true, saveSettings = function() end}, {__index = toolkitClass})
        local source = gamePath .. "data/placeables/brandless/decoration/gardenWells/rainBarrelPump.xml"
        local added, root, id, backup = MPTPlaceableCreator.createPreplacedPlaceable(t, reference, parent, source)
        assertTrue(added, tostring(root))
        assertTrue(backup and fileExists(backup), "Missing insertion backup")
        local model = getChildAt(getChildAt(root, 0), 0)
        local function countIds(node)
            local count = getUserAttribute(node, "uniqueId") == id and 1 or 0
            for i = 0, getNumOfChildren(node) - 1 do count = count + countIds(getChildAt(node, i)) end
            return count
        end
        local function checkReady()
            assertEqual(countIds(parent), 1, "ID must occur exactly once")
            assertEqual(getUserAttribute(root, "uniqueId"), id)
            local entry = assert(t.placeablesByUniqueId[id])
            assertEqual(MPTUI:getEntryStatus(entry), "ready")
            assertEqual(MPTPlaceableDetail.target(t, entry), root, "Metadata target must be the root")
        end
        checkReady()
        assertTrue(t:loadPlaceablesCache())
        checkReady()
        if reference then return end

        local function conflict()
            local loaded, scene = t:loadPlaceablesCache()
            assertTrue(loaded)
            local entry = t.placeablesByUniqueId[id]
            assertEqual(MPTUI:getEntryStatus(entry), "error")
            assertTrue(MPTPlaceableDetail.target(t, entry) == nil, "Ambiguous target was editable")
            return MPTValidation.scan(t, scene, true)
        end
        setUserAttribute(model, "uniqueId", UserAttributeType.STRING, id)
        local result = conflict()
        local repair = assert(result.modelIdRepair, "Legacy model not recognised")
        local found = false
        for _, issue in ipairs(result.issues) do
            if issue.code == "AMBIGUOUS_PREPLACED_NODE" and issue.uniqueId == id then found = true end
        end
        assertTrue(found, "Validation missed the duplicate model ID")
        setUserAttribute(model, "xmlFilename", UserAttributeType.STRING, "$mapdir$/independent.xml")
        assertTrue(not MPTValidation.repairModelId(t, repair), "Stale confirmation accepted")
        assertTrue(not conflict().modelIdRepair, "Independent model offered for repair")
        removeUserAttribute(model, "xmlFilename")
        setUserAttribute(model, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
        local duplicate = conflict()
        assertTrue(not duplicate.modelIdRepair and #duplicate.preplacedSynchronization.duplicateSceneUniqueIds > 0,
            "True duplicate was not protected")
        removeUserAttribute(model, "onCreate")
        assertTrue(MPTValidation.repairModelId(t, assert(conflict().modelIdRepair)))
        assertTrue(not MPTValidation.repairModelId(t, repair), "Confirmed twice")
        assertTrue(t:loadPlaceablesCache())
        checkReady()
    end)
    clearSelection()
    if entityExists(parent) then delete(parent) end
    deleteTestFolder(folder)
    if not ok then error(err, 0) end
end

function MPTTest:testPreplacedTransformSyncIsBlocked(toolkit)
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_preplaced_metadata_test_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_preplaced_metadata_backups_" .. testSuffix)
    local node = createTransformGroup("MPT_Preplaced_Metadata_Test")
    link(getRootNode(), node)
    setUserAttribute(node, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    local backupFilename = nil
    createFolder(backupFolder)
    local original = {
        selectedPlaceableRuntimeKey = toolkit.selectedPlaceableRuntimeKey,
        placeablesByRuntimeKey = toolkit.placeablesByRuntimeKey,
        placeablesByUniqueId = toolkit.placeablesByUniqueId,
        filename = toolkit.settings.placeablesConfigFilename,
        backupFolder = toolkit.settings.backupFolder
    }
    local entry = {
        runtimeKey = "placeable:mptPreplacedSyncGuard",
        sceneNode = node,
        uniqueId = "mptPreplacedSyncGuard",
        isPreplaced = true,
        canBeDeletedOverwrite = true,
        farmId = 7,
        displayName = "Keep preplaced metadata",
        nameL10nKey = "keepPreplacedName"
    }

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptPreplacedMetadataTest", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create preplaced metadata test XML")
        xmlFile:setBool("placeables.placeable(0)#isPreplaced", true)
        xmlFile:setString("placeables.placeable(0)#uniqueId", entry.uniqueId)
        xmlFile:setString("placeables.placeable(0)#position", "1 2 3")
        xmlFile:setString("placeables.placeable(0)#rotation", "4 5 6")
        xmlFile:setBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", false)
        xmlFile:setBool("placeables.placeable(0)#canBeDeletedOverwrite", entry.canBeDeletedOverwrite)
        xmlFile:setInt("placeables.placeable(0)#farmId", entry.farmId)
        xmlFile:setString("placeables.placeable(0)#name", entry.displayName)
        xmlFile:setString("placeables.placeable(0)#nameL10nKey", entry.nameL10nKey)
        xmlFile:save()
        xmlFile:delete()

        setUserAttribute(node, "uniqueId", UserAttributeType.STRING, entry.uniqueId)
        setUserAttribute(node, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, true)
        setUserAttribute(node, "canBeDeletedOverwrite", UserAttributeType.BOOLEAN, false)
        setUserAttribute(node, "customImageFilename", UserAttributeType.STRING, "$mapdir$/textures/new.dds")
        assertEqual(getUserAttribute(node, "uniqueId"), entry.uniqueId, "GIANTS preplaced uniqueId was renamed")
        assertTrue(getUserAttribute(node, "mpt02_uniqueId") == nil, "GIANTS preplaced uniqueId received a toolkit prefix")
        toolkit.selectedPlaceableRuntimeKey = entry.runtimeKey
        toolkit.placeablesByRuntimeKey = {[entry.runtimeKey] = entry}
        toolkit.placeablesByUniqueId = {[entry.uniqueId] = entry}
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder

        local extra = createTransformGroup("MPT_Metadata_Duplicate")
        link(node, extra)
        setUserAttribute(extra, "uniqueId", UserAttributeType.STRING, entry.uniqueId)
        local synchronized, syncError = toolkit:syncSelectedPreplacedMetadata(entry, node)
        assertTrue(not synchronized and hasMessage(syncError, "ambiguous"), "Metadata accepted a second target")
        clearSelection()
        delete(extra)
        local changed
        synchronized, syncError, changed, backupFilename = toolkit:syncSelectedPreplacedMetadata(entry, node)
        assertTrue(synchronized, "Preplaced metadata sync failed: " .. tostring(syncError))
        assertTrue(changed, "Preplaced metadata sync did not report the changed value")
        assertTrue(backupFilename ~= nil and fileExists(backupFilename), "Preplaced metadata sync created no backup")

        local resultXml = XMLFile.load("mptPreplacedMetadataResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload preplaced metadata test XML")
        local position = resultXml:getString("placeables.placeable(0)#position")
        local rotation = resultXml:getString("placeables.placeable(0)#rotation")
        local bought = resultXml:getBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", false)
        local customImageFilename = resultXml:getString("placeables.placeable(0).customImage#filename")
        resultXml:delete()
        assertEqual(position, "1 2 3", "Preplaced position was modified")
        assertEqual(rotation, "4 5 6", "Preplaced rotation was modified")
        assertTrue(bought, "boughtWithFarmlandOverwrite was not updated")
        assertEqual(customImageFilename, "$mapdir$/textures/new.dds", "Preplaced customImageFilename was not updated")

        local preservedXml = XMLFile.load("mptPreplacedMetadataPreservedResult", filename)
        assertTrue(preservedXml ~= nil, "Could not reload preserved preplaced metadata")
        assertTrue(preservedXml:hasProperty("placeables.placeable(0)#canBeDeletedOverwrite"), "Explicit false preplaced canBeDeletedOverwrite was removed")
        assertTrue(not preservedXml:getBool("placeables.placeable(0)#canBeDeletedOverwrite", true), "Changed preplaced canBeDeletedOverwrite was not written as false")
        assertEqual(preservedXml:getInt("placeables.placeable(0)#farmId"), entry.farmId, "Unedited preplaced farmId changed")
        assertEqual(preservedXml:getString("placeables.placeable(0)#name"), entry.displayName, "Unedited preplaced displayName changed")
        assertEqual(preservedXml:getString("placeables.placeable(0)#nameL10nKey"), entry.nameL10nKey, "Unedited preplaced nameL10nKey changed")
        preservedXml:delete()

        setUserAttribute(node, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, false)
        setUserAttribute(node, "customImageFilename", UserAttributeType.STRING, "")
        synchronized, syncError, changed, backupFilename = toolkit:syncSelectedPreplacedMetadata(entry, node)
        assertTrue(synchronized and changed, "False preplaced metadata was not synchronized: " .. tostring(syncError))
        assertTrue(not M79Utils.toBool(getUserAttribute(node, "boughtWithFarmlandOverwrite")), "False preplaced user attribute was removed or changed")
        local falseResultXml = XMLFile.load("mptPreplacedMetadataFalseResult", filename)
        assertTrue(falseResultXml ~= nil, "Could not reload false preplaced metadata result")
        assertTrue(falseResultXml:hasProperty("placeables.placeable(0)#boughtWithFarmlandOverwrite"), "Explicit false preplaced boughtWithFarmlandOverwrite was removed")
        assertTrue(not falseResultXml:getBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", true), "Explicit false preplaced boughtWithFarmlandOverwrite changed value")
        assertTrue(not falseResultXml:hasProperty("placeables.placeable(0).customImage#filename"), "Empty preplaced customImageFilename remained in XML")
        assertTrue(not falseResultXml:hasProperty("placeables.placeable(0).customImage"), "Empty preplaced customImage element remained in XML")
        falseResultXml:delete()
    end)

    toolkit.selectedPlaceableRuntimeKey = original.selectedPlaceableRuntimeKey
    toolkit.placeablesByRuntimeKey = original.placeablesByRuntimeKey
    toolkit.placeablesByUniqueId = original.placeablesByUniqueId
    toolkit.settings.placeablesConfigFilename = original.filename
    toolkit.settings.backupFolder = original.backupFolder
    if entityExists(node) then delete(node) end
    deleteTestFiles({filename, backupFilename})
    deleteTestFolder(backupFolder)
    toolkit:loadPlaceablesCache()
    if not ok then error(err, 0) end
end

function MPTTest:testDetailBooleanOverrides(toolkitClass)
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_can_be_deleted_test_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_can_be_deleted_backups_" .. testSuffix)
    local normalNode = createTransformGroup("MPT_CanBeDeleted_Normal")
    local preplacedNode = createTransformGroup("MPT_CanBeDeleted_Preplaced")
    link(getRootNode(), normalNode)
    link(getRootNode(), preplacedNode)
    setUserAttribute(preplacedNode, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(preplacedNode, "uniqueId", UserAttributeType.STRING, "mptCanBeDeletedPreplaced")
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptCanBeDeletedFixture", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create canBeDeletedOverwrite fixture")
        xmlFile:setString("placeables.placeable(0)#filename", "$mapdir$/normal.xml")
        xmlFile:setString("placeables.placeable(0)#uniqueId", "mptCanBeDeletedNormal")
        xmlFile:setString("placeables.placeable(0)#position", "0 0 0")
        xmlFile:setString("placeables.placeable(0)#rotation", "0 0 0")
        xmlFile:setString("placeables.placeable(1)#filename", "$mapdir$/preplaced.xml")
        xmlFile:setString("placeables.placeable(1)#uniqueId", "mptCanBeDeletedPreplaced")
        xmlFile:setBool("placeables.placeable(1)#isPreplaced", true)
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        local dialogState = {
            offsetX = MPTDialog.offsetX,
            offsetY = MPTDialog.offsetY,
            anchorProvider = MPTDialog.anchorProvider,
            savePositionCallback = MPTDialog.savePositionCallback
        }
        local actionToolkit = toolkitClass.newHeadless()
        assertTrue(MPTDialog.offsetX == dialogState.offsetX
                and MPTDialog.offsetY == dialogState.offsetY
                and MPTDialog.anchorProvider == dialogState.anchorProvider
                and MPTDialog.savePositionCallback == dialogState.savePositionCallback,
            "Headless Toolkit replaced the active dialog position callbacks")
        actionToolkit.settings.placeablesConfigFilename = filename
        actionToolkit.settings.backupFolder = backupFolder
        assertTrue(actionToolkit:loadPlaceablesCache(), "Could not load canBeDeletedOverwrite fixture")

        for id, node in pairs({mptCanBeDeletedNormal = normalNode, mptCanBeDeletedPreplaced = preplacedNode}) do
            local entry = assert(actionToolkit.placeablesByUniqueId[id])
            entry.status = {previewLoaded = true}
            actionToolkit.previewNodesByRuntimeKey[entry.runtimeKey] = node
            if entry.isPreplaced then entry.sceneNode = node
            else MPTPreviewManager.applyPreviewAttributes(node, entry) end
            for _, field in ipairs({"boughtWithFarmlandOverwrite", "canBeDeletedOverwrite"}) do
                for _, input in ipairs({"false", "true", "unset"}) do
                    local draft = MPTPlaceableDetail.begin(actionToolkit, entry, node)
                    assertTrue(MPTPlaceableDetail.set(draft, field, input))
                    actionToolkit.detailDrafts[id] = draft
                    local saved, reason = MPTPlaceableDetail.save(actionToolkit, entry)
                    assertTrue(saved, tostring(reason))
                    local expected
                    if input ~= "unset" then expected = input == "true" end
                    local verify = XMLFile.load("mptVerifyDetail", filename)
                    local matches = MPTPlaceableMetadata.matchesXmlValues(verify, entry.key, {[field] = expected})
                    local present = verify:hasProperty(entry.key .. "#" .. field)
                    local unchanged = not entry.isPreplaced or not (verify:hasProperty(entry.key .. "#position")
                        or verify:hasProperty(entry.key .. "#rotation"))
                    verify:delete()
                    assertTrue(matches and unchanged and present == (expected ~= nil), "Wrong XML for " .. id .. " " .. field)
                    local name = MPTPlaceableMetadata.getScenegraphUserAttributeName(field, entry.isPreplaced)
                    assertEqual(getUserAttribute(node, name), expected, "Wrong node value for " .. id .. " " .. field)
                    if entry.isPreplaced then
                        assertEqual(getUserAttribute(node, "mpt01_" .. field), nil, "Unexpected toolkit prefix")
                    end
                end
            end
        end
    end)

    if entityExists(normalNode) then delete(normalNode) end
    if entityExists(preplacedNode) then delete(preplacedNode) end
    deleteTestFiles({filename})
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testGeometryRootMetadata(toolkitClass)
    local folder = getAppDataPath() .. "mpt_geometry_details_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999) .. "/"
    local filename, key = folder .. "placeables.xml", "placeables.placeable(0)"
    createFolder(folder)
    local root = createTransformGroup("MPT_GeometryDetails")
    link(getRootNode(), root)
    local ok, err = pcall(function()
        local t = toolkitClass.newHeadless()
        t.settings.placeablesConfigFilename, t.settings.backupFolder = filename, folder
        local detail = MPTPlaceableDetail
        for _, kind in ipairs({"isFence", "isRiceField"}) do
            local xml = XMLFile.create("geometryDetails", filename, "placeables")
            xml:setString(key .. "#uniqueId", "mptGeometryDetails")
            xml:setString(key .. "#filename", "$mapdir$/geometry.xml")
            xml:setString(key .. "#position", "4 5 6")
            xml:setString(key .. "#rotation", "0 90 0")
            xml:setString(key .. "#name", "Protected")
            xml:setString(key .. "#external", "Keep")
            local geometry
            if kind == "isFence" then
                geometry = key .. ".newFence.segment(0)#start"
                xml:setString(geometry, "1 2 3")
                xml:setString(key .. ".newFence.segment(0)#end", "4 5 6")
                xml:setString(key .. ".newFence.segment(0)#id", "SEGMENT")
            else
                geometry = key .. ".riceField.fields.field(0).v(0)"
                xml:setFloat(key .. ".riceField.fields.field(0)#worldHeight", 10)
                xml:setString(geometry, "1 2")
                xml:setString(key .. ".riceField.fields.field(0).v(1)", "3 4")
                xml:setString(key .. ".riceField.fields.field(0).v(2)", "5 6")
            end
            xml:save()
            xml:delete()
            assertTrue(t:loadPlaceablesCache(), "Geometry cache load failed")
            local entry = t.placeablesByUniqueId.mptGeometryDetails
            assertTrue(entry[kind], "Missing " .. kind)
            entry.status = {previewLoaded = true}
            t.previewNodesByRuntimeKey[entry.runtimeKey] = root
            MPTPreviewManager.applyPreviewAttributes(root, entry)
            setUserAttribute(root, "mptFencePreview", UserAttributeType.BOOLEAN, entry.isFence)
            setUserAttribute(root, "mptRiceFieldPreview", UserAttributeType.BOOLEAN, entry.isRiceField)
            setUserAttribute(root, "mpt01_displayName", UserAttributeType.STRING, "Ignored")
            local draft = detail.begin(t, entry, root)
            for _, field in ipairs({"farmId", "displayName", "nameL10nKey", "customImageFilename"}) do
                assertTrue(not detail.set(draft, field, "1"), "Allowed " .. field)
            end
            draft.runtimeKey = "placeable:stale"
            assertTrue(not detail.target(t, entry, draft), "Renumbered root accepted")
            draft.runtimeKey = entry.runtimeKey
            setUserAttribute(root, "mptAuxiliaryPreview", UserAttributeType.BOOLEAN, true)
            assertTrue(not detail.target(t, entry, draft), "Auxiliary preview accepted")
            removeUserAttribute(root, "mptAuxiliaryPreview")
            draft.edits.displayName = {value = "Bypass"}
            t.detailDrafts[entry.uniqueId] = draft
            assertTrue(not detail.save(t, entry) and t.detailDrafts[entry.uniqueId] == draft, "Forged edit accepted")
            t.detailDrafts[entry.uniqueId] = nil
            local function backups()
                local names = {}
                for _, file in ipairs(Files.getFilesRecursive(folder)) do
                    if file.path:find("_bak_", 1, true) then table.insert(names, file.path) end
                end
                table.sort(names)
                return table.concat(names, "|")
            end
            local conflict = detail.begin(t, entry, root)
            assertTrue(detail.set(conflict, "canBeDeletedOverwrite", "false"))
            t.detailDrafts[entry.uniqueId] = conflict
            local function rename(value)
                local external = XMLFile.load("geometryExternal", filename)
                external:setString(key .. "#name", value)
                external:save()
                external:delete()
            end
            rename("External edit")
            local beforeConflict = backups()
            local saved, reason = detail.save(t, entry)
            local external = XMLFile.load("geometryConflict", filename)
            local intact = external:getString(key .. "#name") == "External edit"
                and not external:hasProperty(key .. "#canBeDeletedOverwrite")
            external:delete()
            assertTrue(not saved and hasMessage(reason, "externalMetadata"), tostring(reason))
            assertTrue(intact and t.detailDrafts[entry.uniqueId] == conflict, "Conflict lost edit or draft")
            assertEqual(backups(), beforeConflict, "Conflict created a backup")
            rename("Protected")
            t.detailDrafts[entry.uniqueId] = nil
            for _, route in ipairs({"detail", "selected", "all"}) do
                -- Starting unset, visit each directed pair exactly once, including all three no-ops.
                for _, field in ipairs({"canBeDeletedOverwrite", "boughtWithFarmlandOverwrite"}) do
                    for _, input in ipairs({"unset", "false", "false", "true", "true", "false", "unset", "true", "unset"}) do
                        local current = detail.begin(t, entry, root)
                        assertTrue(detail.set(current, field, input), field)
                        t.detailDrafts[entry.uniqueId] = current
                        local saved, result
                        local unchanged = current.controls[field] == input and backups()
                        if unchanged then
                            local change = {entry = entry, node = root}
                            assertTrue(detail.prepare(t, change, true), "Could not prepare unchanged edit")
                            assertEqual(#change.metadataFields, 0, "Unchanged edit must not enter the transaction")
                        end
                        if route ~= "detail" then
                            local changes = t:collectUnsavedPreviewChanges(route == "selected" and entry.runtimeKey or nil)
                            saved, result = t:saveUnsavedPreviewChanges(changes, {suppressUIRefresh = true})
                        else
                            saved, result = detail.save(t, entry)
                        end
                        if unchanged then assertEqual(backups(), unchanged, "Unchanged edit altered backups") end
                        assertTrue(saved, kind .. " " .. field .. " " .. input .. ": " .. tostring(result))
                        local expected
                        if input ~= "unset" then expected = input == "true" end
                        local check = XMLFile.load("geometryDetailsRead", filename)
                        local value = check:getBool(key .. "#" .. field)
                        local preserved = check:getString(key .. "#name") == "Protected"
                            and check:getString(key .. "#external") == "Keep"
                            and check:getString(key .. "#position") == "4 5 6"
                            and check:getString(key .. "#rotation") == "0 90 0"
                            and check:getString(geometry) == (entry.isFence and "1 2 3" or "1 2")
                        check:delete()
                        assertTrue(preserved, kind .. " unrelated data changed")
                        assertEqual(value, expected, "XML " .. field)
                        assertEqual(entry.xmlMetadata[field], expected, "Cache " .. field)
                        assertEqual(getUserAttribute(root, MPTPlaceableMetadata.getScenegraphUserAttributeName(field, false)), expected, "Node " .. field)
                        assertTrue(not t.detailDrafts[entry.uniqueId], "Draft not cleared")
                    end
                end
            end
            assertTrue(backups() ~= "", "Missing geometry backups")
        end
    end)
    if entityExists(root) then delete(root) end
    deleteTestFolder(folder)
    if not ok then error(err, 0) end
end

local function testArchiveCopyFailures()
    local folder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_copy_" .. MPTFileOperations.newSuffix())
    createFolder(folder)
    local source, target = folder .. "input.bin", folder .. "output.bin"
    -- Menu scripts have local namespaces. Replace and restore the shared GE
    -- function that the toolkit actually calls, including on assertion failure.
    local native = _G.copyFile
    local function write(path, data)
        local file = assert(io.open(path, "w"))
        file:write(data)
        file:close()
    end
    local function valid() return true end
    local ok, message = pcall(function()
        write(source, "archive fixture")
        for _, mode in ipairs({"stage", "partial", "corrupt", "concurrent"}) do
            local injected = false
            _G.copyFile = function(from, to, replace)
                if (mode == "stage" and from == source) or (mode ~= "stage" and to == target) then
                    injected = true
                    if mode == "concurrent" then
                        write(to, "other writer")
                        return native(from, to, replace)
                    end
                    write(to, "partial")
                    return mode == "corrupt"
                end
                return native(from, to, replace)
            end
            local copied = MPTModArchive.copyNew(source, target, valid)
            _G.copyFile = native
            assertTrue(injected and not copied, "Unexpected copy success after " .. mode)
            if mode == "stage" then
                assertTrue(not fileExists(target))
            else
                local reference = folder .. "expected.bin"
                write(reference, mode == "concurrent" and "other writer" or "partial")
                assertTrue(MPTFileOperations.sameContents(reference, target), "Unknown target changed after " .. mode)
                deleteFile(target)
            end
        end
        local suffix = MPTFileOperations.newSuffix()
        local approved = assert(MPTFileOperations.hash(source, suffix))
        write(source, "changed while waiting")
        assertTrue(not MPTModArchive.copyNew(source, target, valid, approved, suffix))
        assertTrue(not fileExists(target), "Unapproved ZIP reached destination")
        write(source, "archive fixture")
        local installed = MPTModArchive.copyNew(source, target, function()
            write(target, "another writer")
            return true
        end)
        assertTrue(not installed and fileExists(target) and not MPTFileOperations.sameContents(source, target),
            "Concurrent ZIP installation was replaced")
        assertTrue(not MPTModArchive.copyNew(source, target, valid), "Existing ZIP overwritten")
        deleteFile(target)
        assertTrue(MPTModArchive.copyNew(source, target, valid) and MPTFileOperations.sameContents(source, target),
            "Valid staged ZIP copy failed")
    end)
    _G.copyFile = native
    deleteTestFolder(folder)
    if not ok then error(message, 0) end
end

function MPTTest:testConfiguredBackupFolderAndRetention()
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local sourceFilename = getAppDataPath() .. "mpt_backup_source_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_backup_test_" .. testSuffix)
    local createdFiles = {sourceFilename}
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local sourceXml = XMLFile.create("mptBackupSource", sourceFilename, "placeables")
        assertTrue(sourceXml ~= nil, "Could not create backup source XML")
        sourceXml:setString("placeables.placeable(0)#uniqueId", "mptBackupTest")
        sourceXml:save()
        sourceXml:delete()

        for index = 0, 10 do
            local oldBackup = string.format("%splaceables_bak_20000101_0000%02d.xml", backupFolder, index)
            local oldXml = XMLFile.create("mptOldBackup", oldBackup, "placeables")
            assertTrue(oldXml ~= nil, "Could not create old backup fixture")
            oldXml:save()
            oldXml:delete()
            table.insert(createdFiles, oldBackup)
        end

        local backupFilename, backupError, cleanup = MPTValidation.createXmlBackup(sourceFilename, {
            backupFolder = backupFolder,
            maxBackups = 10
        })
        assertTrue(backupFilename ~= nil, "Configured backup failed: " .. tostring(backupError))
        table.insert(createdFiles, backupFilename)
        assertEqual(M79Utils.dirname(backupFilename):gsub("/+$", ""), backupFolder:gsub("/+$", ""), "Backup used the wrong folder")
        assertEqual(cleanup.deleted, 2, "Backup retention did not remove the expected old files")
        assertTrue(cleanup.cleanupError == nil, "Backup retention reported an error: " .. tostring(cleanup.cleanupError))
        assertTrue(fileExists(backupFilename), "Backup retention removed the newly created backup")
        assertTrue(not fileExists(backupFolder .. "placeables_bak_20000101_000000.xml"), "Backup retention kept the oldest backup")
        assertTrue(not fileExists(backupFolder .. "placeables_bak_20000101_000001.xml"), "Backup retention kept the second-oldest backup")
        assertTrue(fileExists(backupFolder .. "placeables_bak_20000101_000002.xml"), "Backup retention removed more than the two oldest backups")

        local remaining = 0
        for _, file in ipairs(Files.getFilesRecursive(backupFolder)) do
            if not file.isDirectory and file.filename:match("^placeables_bak_.*%.xml$") then
                remaining = remaining + 1
            end
        end
        assertEqual(remaining, 10, "Backup retention did not keep exactly ten files")
    end)

    deleteTestFiles(createdFiles)
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testDependencySynchronization(toolkit)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local testFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_dependency_sync_" .. suffix)
    local placeablesFilename = testFolder .. "placeables.xml"
    local vehiclesFilename = testFolder .. "vehicles.xml"
    local modDescFilename = testFolder .. "modDesc.xml"
    local ownModName = testFolder:gsub("/+$", ""):match("([^/]+)$")
    local originalPlaceablesFilename = toolkit.settings.placeablesConfigFilename
    local originalModDescFilename = toolkit.settings.modDescFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(testFolder)

    local ok, err = pcall(function()
        local placeables = XMLFile.create("mptDependencyPlaceables", placeablesFilename, "placeables")
        assertTrue(placeables ~= nil, "Could not create dependency placeables fixture")
        placeables:setString("placeables.placeable(0)#modName", "FS25_RequiredExisting")
        placeables:setString("placeables.placeable(1)#filename", "$moddir$FS25_RequiredNew/shed.xml")
        placeables:save()
        placeables:delete()

        local vehicles = XMLFile.create("mptDependencyVehicles", vehiclesFilename, "vehicles")
        assertTrue(vehicles ~= nil, "Could not create dependency vehicles fixture")
        vehicles:setString("vehicles.vehicle(0)#modName", "FS25_VehicleDependency")
        vehicles:setString("vehicles.vehicle(1)#filename", "$moddir$FS25_VehicleDependencyNew/truck.xml")
        vehicles:save()
        vehicles:delete()

        local modDesc = XMLFile.create("mptDependencyModDesc", modDescFilename, "modDesc")
        assertTrue(modDesc ~= nil, "Could not create dependency modDesc fixture")
        modDesc:setString("modDesc.dependencies.dependency(0)", "FS25_RequiredExisting")
        modDesc:setString("modDesc.dependencies.dependency(1)", "FS25_VehicleDependency")
        modDesc:setString("modDesc.dependencies.dependency(2)", "FS25_RequiredExisting")
        modDesc:setString("modDesc.dependencies.dependency(3)", ownModName)
        modDesc:setString("modDesc.dependencies.dependency(4)", "FS25_ObsoletePlaceable")
        modDesc:save()
        modDesc:delete()

        toolkit.settings.placeablesConfigFilename = placeablesFilename
        toolkit.settings.modDescFilename = modDescFilename
        toolkit.settings.backupFolder = testFolder
        local suffix = MPTFileOperations.newSuffix()
        local original = MPTFileOperations.hash(modDescFilename, suffix)

        toolkit.settings.modDescFilename = testFolder .. "other/modDesc.xml"
        local refused, reason = toolkit:CheckDependencies({suppressMessage = true})
        assertTrue(refused == nil and hasMessage(reason, "foreignMapConfig"), "Foreign map accepted")
        toolkit.settings.modDescFilename = modDescFilename
        local required = MPTDependencies.collect(placeablesFilename, modDescFilename)
        assertTrue(required.FS25_RequiredNew and required.FS25_VehicleDependencyNew, "Embedded mod names ignored")
        local result = toolkit:CheckDependencies({
            suppressMessage = true,
            removableModNames = {
                FS25_ObsoletePlaceable = true,
                FS25_VehicleDependency = true
            }
        })
        assertTrue(result ~= nil, "Dependency synchronization returned no result")
        assertTrue(original ~= nil and MPTFileOperations.hash(result.backupFilename, suffix) == original,
            "Dependency backup differs from the original modDesc")
        assertEqual(result.added, 2, "Dependency synchronization added the wrong number of dependencies")
        assertEqual(result.removed, 3, "Dependency synchronization removed the wrong number of dependencies")

        local verify = XMLFile.load("mptDependencyVerify", modDescFilename)
        assertTrue(verify ~= nil, "Could not verify synchronized dependencies")
        assertEqual(verify:getNumOfElements("modDesc.dependencies.dependency"), 4, "Dependency synchronization kept an unexpected number of entries")
        assertEqual(verify:getString("modDesc.dependencies.dependency(0)"), "FS25_RequiredExisting", "Existing required dependency changed position")
        assertEqual(verify:getString("modDesc.dependencies.dependency(1)"), "FS25_VehicleDependency", "Unrelated vehicle dependency was removed")
        assertEqual(verify:getString("modDesc.dependencies.dependency(2)"), "FS25_RequiredNew", "Missing dependency was not appended")
        assertEqual(verify:getString("modDesc.dependencies.dependency(3)"), "FS25_VehicleDependencyNew", "Missing vehicle dependency was not appended")
        verify:delete()

        local repeated = toolkit:CheckDependencies({suppressMessage = true})
        assertTrue(repeated.backupFilename == nil, "Unchanged dependencies created a backup")
        assertEqual(repeated.added, 0, "Repeated dependency synchronization added another entry")
        assertEqual(repeated.removed, 0, "Repeated dependency synchronization removed another entry")
    end)

    toolkit.settings.placeablesConfigFilename = originalPlaceablesFilename
    toolkit.settings.modDescFilename = originalModDescFilename
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFolder(testFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testAddMissingUniqueIds(toolkit)
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_missing_unique_ids_test_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_missing_unique_ids_backups_" .. testSuffix)
    local backupFilename = nil
    createFolder(backupFolder)
    local original = {
        filename = toolkit.settings.placeablesConfigFilename,
        backupFolder = toolkit.settings.backupFolder,
        placeablesCache = toolkit.placeablesCache,
        placeablesByUniqueId = toolkit.placeablesByUniqueId,
        placeablesByRuntimeKey = toolkit.placeablesByRuntimeKey,
        modNames = toolkit.modNames,
        validationIssues = toolkit.validationIssues,
        previewNodesByUniqueId = toolkit.previewNodesByUniqueId,
        previewNodesByRuntimeKey = toolkit.previewNodesByRuntimeKey
    }

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptMissingUniqueIds", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create missing-ID test XML")
        xmlFile:setString("placeables.placeable(0)#filename", "$data/placeables/test.xml")
        xmlFile:setString("placeables.placeable(0)#position", "1 2 3")
        xmlFile:setString("placeables.placeable(0)#rotation", "4 5 6")
        xmlFile:setString("placeables.placeable(1)#filename", "$data/placeables/existing.xml")
        xmlFile:setString("placeables.placeable(1)#uniqueId", "existingId")
        xmlFile:setString("placeables.placeable(1)#position", "7 8 9")
        xmlFile:setString("placeables.placeable(1)#rotation", "10 11 12")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        local cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not load missing-ID test cache")
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder
        toolkit.placeablesCache = cache.placeablesCache
        toolkit.placeablesByUniqueId = cache.placeablesByUniqueId
        toolkit.placeablesByRuntimeKey = cache.placeablesByRuntimeKey
        toolkit.modNames = cache.modNames
        toolkit.validationIssues = cache.validationIssues

        local added, result = toolkit:addMissingUniqueIds()
        assertTrue(added, "Adding missing unique IDs failed: " .. tostring(result))
        assertEqual(result.added, 1, "Unexpected number of added unique IDs")
        backupFilename = result.backupFilename
        assertTrue(not string.isNilOrWhitespace(backupFilename) and fileExists(backupFilename), "Missing-ID backup was not created")

        local resultXml = XMLFile.load("mptMissingUniqueIdsResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload missing-ID test XML")
        local generatedId = resultXml:getString("placeables.placeable(0)#uniqueId")
        assertTrue(not string.isNilOrWhitespace(generatedId), "Generated unique ID is empty")
        assertTrue(generatedId ~= "existingId", "Generated unique ID collided with an existing ID")
        assertEqual(resultXml:getString("placeables.placeable(0)#filename"), "$data/placeables/test.xml", "Filename changed while adding unique ID")
        assertEqual(resultXml:getString("placeables.placeable(0)#position"), "1 2 3", "Position changed while adding unique ID")
        assertEqual(resultXml:getString("placeables.placeable(0)#rotation"), "4 5 6", "Rotation changed while adding unique ID")
        assertEqual(resultXml:getString("placeables.placeable(1)#uniqueId"), "existingId", "Existing unique ID was modified")
        resultXml:delete()
    end)

    toolkit.settings.placeablesConfigFilename = original.filename
    toolkit.settings.backupFolder = original.backupFolder
    toolkit.placeablesCache = original.placeablesCache
    toolkit.placeablesByUniqueId = original.placeablesByUniqueId
    toolkit.placeablesByRuntimeKey = original.placeablesByRuntimeKey
    toolkit.modNames = original.modNames
    toolkit.validationIssues = original.validationIssues
    toolkit.previewNodesByUniqueId = original.previewNodesByUniqueId
    toolkit.previewNodesByRuntimeKey = original.previewNodesByRuntimeKey
    deleteTestFiles({filename, backupFilename})
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testFencePointXmlSafety(toolkit)
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_fence_points_test_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_fence_points_backups_" .. testSuffix)
    local filesToDelete = {filename}
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(backupFolder)
    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptFencePointSafety", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create fence-point test XML")
        local entryKey = "placeables.placeable(0)"
        xmlFile:setString(entryKey .. "#filename", "$data/placeables/fence.xml")
        xmlFile:setString(entryKey .. "#uniqueId", "fencePointSafety")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#start", "0 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#end", "2 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(entryKey .. ".newFence.segment(1)#start", "2 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(1)#end", "4 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(1)#id", "panel")
        xmlFile:setString(entryKey .. ".newFence.segment(2)#start", "4 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(2)#end", "6 0 0")
        xmlFile:setString(entryKey .. ".newFence.segment(2)#id", "gate")
        local husbandryKey = "placeables.placeable(1)"
        xmlFile:setString(husbandryKey .. "#filename", "$data/placeables/husbandry.xml")
        xmlFile:setString(husbandryKey .. "#uniqueId", "husbandryFencePointSafety")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#start", "10 0 0")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#end", "12 0 0")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#id", "panel")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#start", "12.001 0 0")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#end", "14 0 0")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#id", "panel")
        local wholeFenceKey = "placeables.placeable(2)"
        xmlFile:setString(wholeFenceKey .. "#filename", "$data/placeables/wholeFence.xml")
        xmlFile:setString(wholeFenceKey .. "#uniqueId", "wholeFenceSafety")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(0)#start", "20 0 30")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(0)#end", "22 0 30")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(1)#start", "22 0 30")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(1)#end", "24 0 30")
        xmlFile:setString(wholeFenceKey .. ".newFence.segment(1)#id", "panel")
        xmlFile:save()
        xmlFile:delete()

        local cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not load fence-point test cache")
        local entry = cache.placeablesCache[1]
        entry.fenceControlPoints = MPTFencePreview.buildControlPoints(entry.fenceSegments, {
            panel = {class = "FenceSegment"},
            gate = {class = "FenceGate"}
        }, entry.runtimeKey, {
            allowOpenEnds = true,
            allowGatePoints = true
        })
        entry.fenceControlPoints[1].position = "-1.000 0.000 0.000"
        entry.fenceControlPoints[2].position = "2.500 0.000 0.000"
        entry.fenceControlPoints[3].position = "5.000 0.000 0.000"
        entry.fenceControlPoints[4].position = "7.000 0.000 0.000"
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder

        entry.fenceOpenedSeriesBreaks = {["temporary-opening"] = true}
        local saved, result = toolkit:saveFencePointsToXml(entry, false)
        assertTrue(saved, "Fence-point save failed: " .. tostring(result))
        assertEqual(result.saved, 4, "Unexpected saved fence-point count")
        assertTrue(entry.fenceOpenedSeriesBreaks == nil, "Saving selected points left a temporary opening")
        assertTrue(not string.isNilOrWhitespace(result.backupFilename) and fileExists(result.backupFilename), "Fence-point backup was not created")
        table.insert(filesToDelete, result.backupFilename)

        local resultXml = XMLFile.load("mptFencePointResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload fence-point result XML")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#start"), "-1.000 60.000 0.000", "Fence start point was not saved")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#end"), "2.500 60.000 0.000", "Previous segment end was not saved")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#start"), "2.500 60.000 0.000", "Next segment start was not saved")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#end"), "5.000 60.000 0.000", "Fence segment before gate was not translated")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#start"), "5.000 60.000 0.000", "Gate start point was not translated")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#end"), "7.000 60.000 0.000", "Fence end point was not saved")
        assertEqual(resultXml:getString(entryKey .. "#uniqueId"), "fencePointSafety", "Fence save changed placeable metadata")
        resultXml:delete()

        entry.fenceControlPoints[4].position = "5.000 0.000 2.000"
        local gateRotationSaved, gateRotationResult = toolkit:saveFencePointsToXml(entry, false)
        assertTrue(gateRotationSaved, "Gate rotation around one unchanged endpoint failed: " .. tostring(gateRotationResult))
        assertEqual(gateRotationResult.saved, 1, "Gate rotation did not save only its moved endpoint")
        assertTrue(not string.isNilOrWhitespace(gateRotationResult.backupFilename) and fileExists(gateRotationResult.backupFilename), "Gate-rotation backup was not created")
        table.insert(filesToDelete, gateRotationResult.backupFilename)
        resultXml = XMLFile.load("mptFenceGateRotationResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload rotated gate result XML")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#start"), "5.000 60.000 0.000", "Gate rotation changed its stationary endpoint")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#end"), "5.000 60.000 2.000", "Gate rotation did not save its moved endpoint")
        resultXml:delete()

        entry.fenceControlPoints[3].position = "5.250 0.000 0.000"
        local gateWidthSaved, gateWidthError = toolkit:saveFencePointsToXml(entry, false)
        assertTrue(not gateWidthSaved, "Fence-point save accepted a changed gate width")
        assertTrue(hasMessage(gateWidthError, "keepGateWidth"), "Gate-width diagnostic is missing")
        entry.fenceControlPoints[3].position = "5.000 60.000 0.000"

        entry.fenceOpenedSeriesBreaks = {["temporary-opening"] = true}
        entry.fenceControlPoints[1].position = "-2.000 0.000 0.000"
        local saveAllContext = setmetatable({
            settings = toolkit.settings,
            placeablesByRuntimeKey = {[entry.runtimeKey] = entry},
            loadPlaceablesCache = function() return true end
        }, {__index = toolkit})
        clearSelection()
        local savedAll, saveAllResult = saveAllContext:saveUnsavedPreviewChanges({
            movedScenePointCount = 0,
            movedWholeFenceCount = 0,
            pendingFenceGroups = {{entry = entry, auxiliary = false}}
        }, {suppressUIRefresh = true})
        assertTrue(savedAll, "Save All with a temporary opening failed: " .. tostring(saveAllResult))
        assertTrue(entry.fenceOpenedSeriesBreaks == nil, "Save All left a temporary opening")
        assertEqual(entry.fenceControlPoints[1].xmlPosition, "-2.000 60.000 0.000", "Save All did not mark the saved point")
        table.insert(filesToDelete, saveAllResult.backupFilename)

        local husbandryEntry = cache.placeablesCache[2]
        husbandryEntry.husbandryFenceControlPoints = MPTFencePreview.buildControlPoints(husbandryEntry.husbandryFenceSegments, {
            panel = {class = "FenceSegment"}
        }, husbandryEntry.runtimeKey .. ":husbandryFence")
        assertTrue(
            husbandryEntry.husbandryFenceControlPoints[2].beforeXmlPosition ~= nil
                and husbandryEntry.husbandryFenceControlPoints[2].afterXmlPosition ~= nil,
            "Loaded MPTFencePreview predates side-specific XML origins; restart the toolkit script before testing"
        )
        assertEqual(husbandryEntry.husbandryFenceControlPoints[2].beforeXmlPosition, "12 0 0", "Husbandry point lost the preceding XML coordinate")
        assertEqual(husbandryEntry.husbandryFenceControlPoints[2].afterXmlPosition, "12.001 0 0", "Husbandry point lost the following XML coordinate")
        husbandryEntry.husbandryFenceControlPoints[2].position = "12.500 0.000 0.000"
        local husbandrySaved, husbandryResult = toolkit:saveFencePointsToXml(husbandryEntry, true)
        assertTrue(husbandrySaved, "Husbandry fence-point save failed: " .. tostring(husbandryResult))
        assertEqual(husbandryResult.saved, 1, "Unexpected saved husbandry fence-point count")
        assertTrue(not string.isNilOrWhitespace(husbandryResult.backupFilename) and fileExists(husbandryResult.backupFilename), "Husbandry fence-point backup was not created")
        table.insert(filesToDelete, husbandryResult.backupFilename)

        resultXml = XMLFile.load("mptHusbandryFencePointResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload husbandry fence-point result XML")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(0)#end"), "12.500 60.000 0.000", "Previous husbandry segment end was not saved")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(1)#start"), "12.500 60.000 0.000", "Next husbandry segment start was not saved")
        resultXml:delete()

        local wholeFenceEntry = cache.placeablesCache[3]
        wholeFenceEntry.runtimeKey = "mptTest:wholeFenceSafety"
        wholeFenceEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(wholeFenceEntry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, wholeFenceEntry.runtimeKey, {
            allowOpenEnds = true,
            allowGatePoints = true
        })
        local wholeFenceWrapper = createTransformGroup("MPT_WholeFenceXmlSceneWrapper")
        setTranslation(wholeFenceWrapper, 21, 2, 33)
        setRotation(wholeFenceWrapper, 0, math.pi, 0)
        for pointIndex, point in ipairs(wholeFenceEntry.fenceControlPoints) do
            local pointNode = createTransformGroup("MPT_WholeFenceXmlPoint" .. tostring(pointIndex))
            link(wholeFenceWrapper, pointNode)
            setTranslation(pointNode, 0, 0, (pointIndex - 1) * 2)
            point.node = pointNode
        end
        local stagedWholeFence, stageError = MPTFencePreview.stageFenceFromScene(wholeFenceEntry, wholeFenceWrapper, false, true)
        assertTrue(stagedWholeFence ~= nil, "Whole-fence Scenegraph staging failed: " .. tostring(stageError))
        assertTrue(MPTFencePreview.applyFenceSceneModel(wholeFenceEntry, stagedWholeFence, false), "Whole-fence Scenegraph model was not applied")
        local preservedRootX, preservedRootY, preservedRootZ = getTranslation(wholeFenceWrapper)
        local preservedRootRx, preservedRootRy, preservedRootRz = getRotation(wholeFenceWrapper)
        local preservedPointX, preservedPointY, preservedPointZ = getTranslation(wholeFenceEntry.fenceControlPoints[2].node)
        assertEqual(M79Utils.fmtPos(preservedRootX, preservedRootY, preservedRootZ), "21.000 2.000 33.000", "Fence save staging moved the preview root")
        assertTrue(math.abs(preservedRootRx) < 0.000001 and math.abs(math.abs(preservedRootRy) - math.pi) < 0.000001 and math.abs(preservedRootRz) < 0.000001, "Fence save staging rotated the preview root")
        assertEqual(M79Utils.fmtPos(preservedPointX, preservedPointY, preservedPointZ), "0.000 0.000 2.000", "Fence save staging moved a control-point node")
        delete(wholeFenceWrapper)
        for _, point in ipairs(wholeFenceEntry.fenceControlPoints) do point.node = nil end
        assertEqual(#MPTFencePreview.getPendingXmlPoints(wholeFenceEntry, false), 3, "Whole-fence transform did not queue every logical point")
        local wholeFenceSaved, wholeFenceResult = toolkit:saveFencePointsToXml(wholeFenceEntry, false)
        assertTrue(wholeFenceSaved, "Whole-fence save failed: " .. tostring(wholeFenceResult))
        assertEqual(wholeFenceResult.saved, 3, "Unexpected whole-fence saved-point count")
        assertTrue(not string.isNilOrWhitespace(wholeFenceResult.backupFilename) and fileExists(wholeFenceResult.backupFilename), "Whole-fence backup was not created")
        table.insert(filesToDelete, wholeFenceResult.backupFilename)

        resultXml = XMLFile.load("mptWholeFenceResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload whole-fence result XML")
        assertEqual(resultXml:getString(wholeFenceKey .. ".newFence.segment(0)#start"), "21.000 60.000 33.000", "Whole-fence first start was not saved")
        assertEqual(resultXml:getString(wholeFenceKey .. ".newFence.segment(0)#end"), "21.000 60.000 31.000", "Whole-fence first end did not include rotation")
        assertEqual(resultXml:getString(wholeFenceKey .. ".newFence.segment(1)#start"), "21.000 60.000 31.000", "Whole-fence second start did not include rotation")
        assertEqual(resultXml:getString(wholeFenceKey .. ".newFence.segment(1)#end"), "21.000 60.000 29.000", "Whole-fence second end did not include rotation")
        assertEqual(resultXml:getString(wholeFenceKey .. "#uniqueId"), "wholeFenceSafety", "Whole-fence save changed placeable metadata")
        resultXml:delete()

        entry.fenceControlPoints[2].position = "2.750 0.000 0.000"
        husbandryEntry.husbandryFenceControlPoints[2].position = "12.750 0.000 0.000"
        local batchSaved, batchResult = toolkit:saveFencePointGroupsToXml({
            {entry = entry, auxiliary = false},
            {entry = husbandryEntry, auxiliary = true}
        })
        assertTrue(batchSaved, "Multi-fence batch save failed: " .. tostring(batchResult))
        assertEqual(batchResult.saved, 2, "Unexpected multi-fence batch point count")
        assertEqual(batchResult.groups, 2, "Unexpected multi-fence batch group count")
        assertTrue(not string.isNilOrWhitespace(batchResult.backupFilename) and fileExists(batchResult.backupFilename), "Multi-fence batch backup was not created")
        table.insert(filesToDelete, batchResult.backupFilename)

        resultXml = XMLFile.load("mptMultiFencePointResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload multi-fence result XML")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#end"), "2.750 60.000 0.000", "Multi-fence save omitted normal fence point")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(0)#end"), "12.750 60.000 0.000", "Multi-fence save omitted husbandry fence point")
        resultXml:setString(entryKey .. ".newFence.segment(0)#end", "3.000 0.000 0.000")
        resultXml:save()
        resultXml:delete()

        entry.fenceControlPoints[2].position = "2.900 0.000 0.000"
        local conflictSaved, conflictError = toolkit:saveFencePointsToXml(entry, false)
        assertTrue(not conflictSaved, "Fence-point save ignored externally changed coordinates")
        assertTrue(hasMessage(conflictError, "externalPoint"), "Fence-point conflict diagnostic is missing")
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles(filesToDelete)
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testFencePlaceableMerging(toolkit)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_fence_placeable_merge_" .. suffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_fence_placeable_merge_backups_" .. suffix)
    local filesToDelete = {filename}
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local targetEntry = {
            index = 0,
            key = "placeables.placeable(0)",
            runtimeKey = "placeable:0",
            uniqueId = "fenceMergeTarget",
            filename = "$data/placeables/brandless/fences/EU/fence02/fence02.xml",
            modName = nil,
            isFence = true,
            resolvedXmlFilename = nil,
            status = {},
            fenceSegments = {{id = "panel", start = "0.000 0.000 0.000", ["end"] = "2.000 0.000 0.000"}}
        }
        local sourceEntry = {
            index = 1,
            key = "placeables.placeable(1)",
            runtimeKey = "placeable:1",
            uniqueId = "fenceMergeSource",
            filename = "$data/placeables/brandless/fences/EU/fence02/fence02.xml",
            modName = nil,
            isFence = true,
            resolvedXmlFilename = nil,
            status = {},
            fenceSegments = {
                {id = "panel", start = "4.000 0.000 0.000", ["end"] = "6.000 0.000 0.000"},
                {id = "gate", start = "6.000 0.000 0.000", ["end"] = "8.000 0.000 0.000"}
            }
        }
        targetEntry.fenceControlPoints = {
            {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "0.000 0.000 0.000", xmlPosition = "0.000 0.000 0.000"},
            {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, position = "3.750 0.000 0.000", xmlPosition = "2.000 0.000 0.000", beforeXmlPosition = "2.000 0.000 0.000", seriesJoinPending = true}
        }
        targetEntry.fenceControlPoints.series = {{index = 1, key = "1", segmentIndices = {1}}}
        sourceEntry.fenceControlPoints = {
            {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "4.000 0.000 0.000", xmlPosition = "4.000 0.000 0.000", afterXmlPosition = "4.000 0.000 0.000"},
            {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, afterSegmentIndex = 2, position = "6.000 0.000 0.000", xmlPosition = "6.000 0.000 0.000"},
            {index = 3, editable = true, seriesIndex = 1, beforeSegmentIndex = 2, position = "8.000 0.000 0.000", xmlPosition = "8.000 0.000 0.000"}
        }
        sourceEntry.fenceControlPoints.series = {{index = 1, key = "1:2", segmentIndices = {1, 2}}}
        local differentDesignEntry = {
            runtimeKey = "placeable:2",
            uniqueId = "fenceMergeDifferentDesign",
            filename = "$data/placeables/otherFence.xml",
            isFence = true,
            resolvedXmlFilename = nil,
            status = {},
            fenceSegments = {{id = "otherPanel", start = "4.000 0.000 0.000", ["end"] = "5.000 0.000 0.000"}}
        }
        differentDesignEntry.fenceControlPoints = {
            {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "4.000 0.000 0.000", xmlPosition = "4.000 0.000 0.000"},
            {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, position = "5.000 0.000 0.000", xmlPosition = "5.000 0.000 0.000"}
        }
        differentDesignEntry.fenceControlPoints.series = {{index = 1, key = "1", segmentIndices = {1}}}
        local ambiguousEntry = {
            runtimeKey = "placeable:3",
            uniqueId = "fenceMergeAmbiguous",
            filename = sourceEntry.filename,
            isFence = true,
            resolvedXmlFilename = nil,
            status = {},
            fenceSegments = {{id = "panel", start = "4.100 0.000 0.000", ["end"] = "5.100 0.000 0.000"}}
        }
        ambiguousEntry.fenceControlPoints = {
            {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "4.100 0.000 0.000", xmlPosition = "4.100 0.000 0.000"},
            {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, position = "5.100 0.000 0.000", xmlPosition = "5.100 0.000 0.000"}
        }
        ambiguousEntry.fenceControlPoints.series = {{index = 1, key = "1", segmentIndices = {1}}}
        local mergeToolkit = {
            gamePath = toolkit.gamePath,
            settings = toolkit.settings,
            storeItemsFilenameMapping = toolkit.storeItemsFilenameMapping,
            placeablesCache = {targetEntry, sourceEntry, differentDesignEntry, ambiguousEntry},
            placeablesByUniqueId = {
                fenceMergeTarget = targetEntry,
                fenceMergeSource = sourceEntry,
                fenceMergeDifferentDesign = differentDesignEntry,
                fenceMergeAmbiguous = ambiguousEntry
            }
        }
        local ambiguousPlans, ambiguousCount = MPTFencePreview.preparePendingFencePlaceableJoins(mergeToolkit, {
            {entry = targetEntry, auxiliary = false, points = {targetEntry.fenceControlPoints[2]}}
        })
        assertEqual(#ambiguousPlans, 0, "Ambiguous matching fence placeables unexpectedly produced a merge plan")
        assertTrue(ambiguousCount > 0, "Ambiguous matching fence placeables were not reported")

        mergeToolkit.placeablesCache = {targetEntry, sourceEntry, differentDesignEntry}
        mergeToolkit.placeablesByUniqueId.fenceMergeAmbiguous = nil
        local mergePlans, positiveAmbiguousCount = MPTFencePreview.preparePendingFencePlaceableJoins(mergeToolkit, {
            {entry = targetEntry, auxiliary = false, points = {targetEntry.fenceControlPoints[2]}}
        })
        assertEqual(#mergePlans, 1, "Matching fence placeables did not produce one merge plan")
        assertEqual(positiveAmbiguousCount, 0, "A nearby different fence design made the matching merge ambiguous")
        assertTrue(mergePlans[1].targetEntry == sourceEntry, "The fence placeable with more segments was not retained")
        assertTrue(mergePlans[1].sourceEntry == targetEntry, "The smaller fence placeable was not selected as merge source")
        assertEqual(mergePlans[1].sourcePlacement, "prepend", "End-side source segments were not scheduled before the retained start-side fence")
        assertTrue(not string.isNilOrWhitespace(sourceEntry.resolvedXmlFilename),
            "Fence design identity was not restored after the simulated cache refresh")
        assertEqual(targetEntry.fenceControlPoints[2].position, "4.000 0.000 0.000", "Cross-placeable fence endpoint did not snap")
        assertEqual(targetEntry.fenceSegments[1]["end"], "4.000 0.000 0.000", "Snapped endpoint was not applied to the target segment")

        do
            local tieEndEntry = {
                runtimeKey = "placeable:gateTieEnd",
                uniqueId = "fenceMergeGateTieEnd",
                filename = targetEntry.filename,
                isFence = true,
                resolvedXmlFilename = targetEntry.resolvedXmlFilename,
                status = {},
                fenceSegments = {
                    {id = "panel", start = "10.000 0.000 0.000", ["end"] = "15.000 0.000 0.000"},
                    {id = "panel", start = "15.000 0.000 0.000", ["end"] = "19.800 0.000 0.000"}
                }
            }
            tieEndEntry.fenceControlPoints = {
                {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "10.000 0.000 0.000", xmlPosition = "10.000 0.000 0.000"},
                {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, afterSegmentIndex = 2, position = "15.000 0.000 0.000", xmlPosition = "15.000 0.000 0.000"},
                {index = 3, editable = true, seriesIndex = 1, beforeSegmentIndex = 2, position = "19.800 0.000 0.000", xmlPosition = "18.000 0.000 0.000", seriesJoinPending = true}
            }
            tieEndEntry.fenceControlPoints.series = {{index = 1, key = "1:2", segmentIndices = {1, 2}}}
            local tieStartEntry = {
                runtimeKey = "placeable:gateTieStart",
                uniqueId = "fenceMergeGateTieStart",
                filename = targetEntry.filename,
                isFence = true,
                resolvedXmlFilename = targetEntry.resolvedXmlFilename,
                status = {},
                fenceSegments = {
                    {id = "gate", start = "20.000 0.000 0.000", ["end"] = "24.000 0.000 0.000"},
                    {id = "panel", start = "24.000 0.000 0.000", ["end"] = "30.000 0.000 0.000"}
                }
            }
            tieStartEntry.fenceControlPoints = {
                {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "20.000 0.000 0.000", xmlPosition = "20.000 0.000 0.000", gateSegmentIndex = 1, gatePartnerPointIndex = 2, gateSeriesBoundary = true},
                {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, afterSegmentIndex = 2, position = "24.000 0.000 0.000", xmlPosition = "24.000 0.000 0.000", gateSegmentIndex = 1, gatePartnerPointIndex = 1},
                {index = 3, editable = true, seriesIndex = 1, beforeSegmentIndex = 2, position = "30.000 0.000 0.000", xmlPosition = "30.000 0.000 0.000"}
            }
            tieStartEntry.fenceControlPoints.series = {{index = 1, key = "1:2", segmentIndices = {1, 2}}}
            local tieToolkit = {
                placeablesCache = {tieEndEntry, tieStartEntry},
                placeablesByUniqueId = {
                    fenceMergeGateTieEnd = tieEndEntry,
                    fenceMergeGateTieStart = tieStartEntry
                }
            }
            local tiePlans, tieAmbiguousCount = MPTFencePreview.preparePendingFencePlaceableJoins(tieToolkit, {
                {entry = tieEndEntry, auxiliary = false, points = {tieEndEntry.fenceControlPoints[3]}}
            })
            assertEqual(#tiePlans, 1, "Equal-size fence placeables did not produce one merge plan")
            assertEqual(tieAmbiguousCount, 0, "Equal-size gate tie-break was reported as ambiguous")
            assertTrue(tiePlans[1].targetEntry == tieStartEntry, "The fence placeable with more gates was not retained")
            assertEqual(tiePlans[1].sourcePlacement, "prepend", "Gate-rich start-side target did not request prepending")
        end

        do
            local recoveryEndEntry = {
                runtimeKey = "placeable:gateRecoveryEnd",
                uniqueId = "fenceMergeGateRecoveryEnd",
                filename = targetEntry.filename,
                isFence = true,
                resolvedXmlFilename = targetEntry.resolvedXmlFilename,
                status = {},
                fenceSegments = {
                    {id = "panel", start = "0.000 0.000 0.000", ["end"] = "2.000 0.000 0.000"}
                }
            }
            recoveryEndEntry.fenceControlPoints = {
                {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "0.000 0.000 0.000", xmlPosition = "0.000 0.000 0.000"},
                {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, position = "2.000 0.000 0.000", xmlPosition = "2.000 0.000 0.000"}
            }
            recoveryEndEntry.fenceControlPoints.series = {{index = 1, key = "1", segmentIndices = {1}}}
            local recoveryGateEntry = {
                runtimeKey = "placeable:gateRecoveryStart",
                uniqueId = "fenceMergeGateRecoveryStart",
                filename = targetEntry.filename,
                isFence = true,
                resolvedXmlFilename = targetEntry.resolvedXmlFilename,
                status = {},
                fenceSegments = {
                    {id = "gate", start = "2.100 0.000 0.000", ["end"] = "4.100 0.000 0.000"}
                }
            }
            recoveryGateEntry.fenceControlPoints = {
                {index = 1, editable = true, seriesIndex = 1, afterSegmentIndex = 1, position = "2.100 0.000 0.000", xmlPosition = "2.200 0.000 0.000", gateSegmentIndex = 1, gatePartnerPointIndex = 2, gateRecoveryBoundary = true, seriesJoinPending = true},
                {index = 2, editable = true, seriesIndex = 1, beforeSegmentIndex = 1, position = "4.100 0.000 0.000", xmlPosition = "4.200 0.000 0.000", gateSegmentIndex = 1, gatePartnerPointIndex = 1, gateRecoveryBoundary = true}
            }
            recoveryGateEntry.fenceControlPoints.series = {{index = 1, key = "1", segmentIndices = {1}}}
            local recoveryToolkit = {
                placeablesCache = {recoveryEndEntry, recoveryGateEntry},
                placeablesByUniqueId = {
                    fenceMergeGateRecoveryEnd = recoveryEndEntry,
                    fenceMergeGateRecoveryStart = recoveryGateEntry
                }
            }
            local gate = recoveryGateEntry.fenceSegments[1]
            local gatePoints = recoveryGateEntry.fenceControlPoints
            local originalStart, originalEnd = gate.start, gate["end"]
            gate.start, gate["end"] = "1.650 0.000 0.000", "3.650 0.000 0.000"
            gatePoints[1].position, gatePoints[2].position = gate.start, gate["end"]
            local overlapPlans = MPTFencePreview.preparePendingFencePlaceableJoins(
                recoveryToolkit,
                {{entry = recoveryGateEntry, auxiliary = false, points = gatePoints}}
            )
            assertEqual(#overlapPlans, 0, "Partially overlapping one-segment gate was accepted for merge")
            assertEqual(gate.start, "1.650 0.000 0.000", "Rejected merge snapped the gate start")
            assertEqual(gate["end"], "3.650 0.000 0.000", "Rejected merge moved the rigid gate partner")
            assertTrue(not gatePoints[1].fencePlaceableJoinPending, "Rejected merge left a pending snap")

            gate.start, gate["end"] = originalStart, originalEnd
            gatePoints[1].position, gatePoints[2].position = originalStart, originalEnd
            local recoveryPlans, recoveryAmbiguousCount = MPTFencePreview.preparePendingFencePlaceableJoins(
                recoveryToolkit,
                {{entry = recoveryGateEntry, auxiliary = false, points = recoveryGateEntry.fenceControlPoints}}
            )
            assertEqual(#recoveryPlans, 1,
                "Moved same-design one-segment gate did not produce a cross-placeable merge plan")
            assertEqual(recoveryAmbiguousCount, 0,
                "Unique same-design one-segment gate merge was reported as ambiguous")
            assertTrue(recoveryPlans[1].targetEntry == recoveryGateEntry,
                "One-segment gate placeable was not retained by the gate-count tie-break")
            assertEqual(recoveryPlans[1].sourcePlacement, "prepend",
                "Normal end-side placeable was not scheduled before the retained one-segment gate")
            assertEqual(recoveryGateEntry.fenceControlPoints[1].position, "2.000 0.000 0.000",
                "Cross-placeable one-segment gate start did not snap to the normal end")
            assertEqual(recoveryGateEntry.fenceControlPoints[2].position, "4.000000000 0.000000000 0.000000000",
                "Cross-placeable one-segment gate merge changed the rigid gate width")
        end

        local xmlFile = XMLFile.create("mptFencePlaceableMergeFixture", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create fence-placeable merge fixture")
        xmlFile:setString("placeables.placeable(0)#filename", targetEntry.filename)
        xmlFile:setString("placeables.placeable(0)#uniqueId", targetEntry.uniqueId)
        xmlFile:setString("placeables.placeable(0)#name", "Removed smaller fence")
        xmlFile:setString("placeables.placeable(0).newFence.segment(0)#id", "panel")
        xmlFile:setString("placeables.placeable(0).newFence.segment(0)#start", "0.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(0).newFence.segment(0)#end", "2.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(0).newFence.segment(0)#mptMovedUnknown", "keep-moved-attribute")
        xmlFile:setString("placeables.placeable(0).newFence.segment(0).movedCustom#value", "keep-moved-child")
        xmlFile:setString("placeables.placeable(1)#filename", sourceEntry.filename)
        xmlFile:setString("placeables.placeable(1)#uniqueId", sourceEntry.uniqueId)
        xmlFile:setString("placeables.placeable(1)#name", "Retained larger fence")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#id", "panel")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#start", "4.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#end", "6.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#mptRetainedUnknown", "keep-retained-attribute")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#id", "gate")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#start", "6.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#end", "8.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(2)#filename", "$data/placeables/unchanged.xml")
        xmlFile:setString("placeables.placeable(2)#uniqueId", "fenceMergeUnchanged")
        local third = {key="placeables.placeable(2)", uniqueId="fenceMergeUnchanged",
            fenceSegments={{id="panel", start="12 700 0", ["end"]="14 700 0"}}}
        for field, value in pairs(third.fenceSegments[1]) do
            xmlFile:setString(third.key .. ".newFence.segment(0)#" .. field, value)
        end
        xmlFile:setString("placeables.placeable(2).customData#value", "unchanged")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder
        local function saveMerge(owner)
            local heights = {}
            MPTFencePreview.alignSaveGroups(heights, {third}, mergePlans)
            assertTrue(heights[1].entry == third and heights[1].terrainOnly)
            return MPTXmlTransaction.saveChanges(owner, filename, {}, {
                {entry = targetEntry, auxiliary = false, points = {targetEntry.fenceControlPoints[2]}},
                heights[1]
            }, {fencePlaceableMerges = mergePlans})
        end
        local function tryMerge(owner, approve)
            local original, asked = MPTDialog.showYesNo, false
            MPTDialog.showYesNo = function(_, question, callback)
                asked = question:find("Yard", 1, true) ~= nil
                callback(approve)
            end
            local called, saved, result = pcall(saveMerge, owner)
            MPTDialog.showYesNo = original
            assertTrue(called and asked, "Missing cross-section confirmation: " .. tostring(saved))
            return saved, result
        end
        local stationary = mergePlans[1].targetPoint
        local expected = stationary.afterXmlPosition
        stationary.afterXmlPosition = "40 0 0"
        local stale, conflict = saveMerge({createPlaceablesXmlBackup = function() error("Unexpected backup") end})
        stationary.afterXmlPosition = expected
        assertTrue(not stale and hasMessage(conflict, "externalPoint"), "Merge accepted stale stationary endpoint")
        local cancelled, reason = tryMerge({createPlaceablesXmlBackup = function() error("Unexpected backup") end}, false)
        assertTrue(not cancelled and hasMessage(reason, "groupMergeCancelled"), "Cancelled merge wrote XML")
        local conflictSaved, conflictError = tryMerge({
            createPlaceablesXmlBackup = function(_, path)
                local backup, err = toolkit:createPlaceablesXmlBackup(path)
                if backup == nil then return nil, err end
                table.insert(filesToDelete, backup)
                local external = loadXMLFile("mptMergeExternalChange", path)
                setXMLString(external, "placeables.placeable(2).customData#value", "external")
                saveXMLFile(external)
                MPTXmlTransaction.closeXml(external)
                return backup
            end
        }, true)
        assertTrue(not conflictSaved and hasMessage(conflictError, "beforeMergeChanged"),
            "Merge did not detect an external change to an unrelated entry")
        local saved, transaction = tryMerge(toolkit, true)
        assertTrue(saved, "Fence-placeable XML merge failed: " .. tostring(transaction))
        assertTrue(transaction.writeResult ~= nil and #transaction.writeResult.fencePlaceableMerges == 1,
            "Fence-placeable XML merge result is missing")
        assertTrue(not string.isNilOrWhitespace(transaction.backupFilename) and fileExists(transaction.backupFilename),
            "Fence-placeable merge created no backup")
        table.insert(filesToDelete, transaction.backupFilename)

        local verify = XMLFile.load("mptFencePlaceableMergeVerify", filename)
        assertTrue(verify ~= nil, "Could not verify merged fence placeables")
        assertEqual(verify:getNumOfElements("placeables.placeable"), 2, "Merged source placeable was not removed")
        assertEqual(verify:getString("placeables.placeable(0)#uniqueId"), sourceEntry.uniqueId, "The larger fence placeable was not retained")
        assertEqual(verify:getString("placeables.placeable(0)#name"), "Retained larger fence", "Retained fence metadata changed")
        assertEqual(verify:getNumOfElements("placeables.placeable(0).newFence.segment"), 3, "Smaller fence segments were not prepended")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#end"), "4.000 0.000 0.000", "Merged joint position was not saved")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#mptMovedUnknown"), "keep-moved-attribute", "Moved segment attribute was lost")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0).movedCustom#value"), "keep-moved-child", "Moved segment child was lost")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(1)#mptRetainedUnknown"), "keep-retained-attribute", "Shifted target segment data was lost")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(2)#id"), "gate", "Retained gate segment was not shifted correctly")
        assertEqual(verify:getString("placeables.placeable(1)#uniqueId"), "fenceMergeUnchanged", "Unrelated placeable changed identity")
        assertEqual(verify:getString("placeables.placeable(1).customData#value"), "external", "Unrelated placeable data changed")
        local _, y = M79Utils.parseVec3(verify:getString("placeables.placeable(1).newFence.segment(0)#start"))
        assertTrue(math.abs(y - getTerrainHeightAtWorldPos(getChild(getRootNode(), "terrain"), 12, 0, 0)) < 0.00001)
        verify:delete()
        local layout = MPTPlaceableGroups.boundaries(filename)
        assertEqual(layout.groups[0].key, "Yard:2", "Merged fence lost target section")
        assertEqual(layout.markers[1].before, 0, "Empty original section removed")
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles(filesToDelete)
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testFenceSegmentJointEditing(toolkit)
    assertTrue(MPTFenceSegmentEditor ~= nil, "MPTFenceSegmentEditor is not loaded")
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_fence_segment_edit_" .. suffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_fence_segment_edit_backups_" .. suffix)
    local filesToDelete = {filename}
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptFenceSegmentEditFixture", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create fence-segment edit fixture")
        local entryKey = "placeables.placeable(0)"
        xmlFile:setString(entryKey .. "#uniqueId", "fenceSegmentEdit")
        xmlFile:setString(entryKey .. "#filename", "$data/placeables/fence.xml")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#start", "0.000 0.000 0.000")
        xmlFile:setString(entryKey .. ".newFence.segment(0)#end", "2.000 0.000 0.000")
        xmlFile:setString(entryKey .. ".newFence.segment(0).animatedObject(0)#id", "keepAnimation")
        xmlFile:setFloat(entryKey .. ".newFence.segment(0).animatedObject(0)#time", 0.5)
        xmlFile:setString(entryKey .. ".newFence.segment(1)#id", "panel")
        xmlFile:setString(entryKey .. ".newFence.segment(1)#start", "2.000 0.000 0.000")
        xmlFile:setString(entryKey .. ".newFence.segment(1)#end", "6.000 0.000 0.000")
        xmlFile:setString(entryKey .. ".newFence.segment(1).animatedObject(0)#id", "keepAnimation")
        xmlFile:setFloat(entryKey .. ".newFence.segment(1).animatedObject(0)#time", 0.5)
        xmlFile:setString("placeables.placeable(1)#uniqueId", "unrelatedPlaceable")
        xmlFile:setString("placeables.placeable(1)#filename", "$data/placeables/unrelated.xml")
        xmlFile:setString("placeables.placeable(1).customData#value", "unchanged")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#id", "panel")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#start", "20.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(0)#end", "22.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#id", "panel")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#start", "50.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(1)#end", "52.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(2)#id", "panel")
        xmlFile:setString("placeables.placeable(1).newFence.segment(2)#start", "22.000 0.000 0.000")
        xmlFile:setString("placeables.placeable(1).newFence.segment(2)#end", "26.000 0.000 0.000")
        local husbandryKey = "placeables.placeable(2)"
        xmlFile:setString(husbandryKey .. "#uniqueId", "husbandryFenceSegmentEdit")
        xmlFile:setString(husbandryKey .. "#filename", "$data/placeables/husbandry.xml")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#id", "panel")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#start", "10.000 0.000 0.000")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(0)#end", "12.000 0.000 0.000")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#id", "panel")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#start", "12.000 0.000 0.000")
        xmlFile:setString(husbandryKey .. ".husbandryFence.fence.segment(1)#end", "16.000 0.000 0.000")
        local elementKey = "placeables.placeable(3)"
        xmlFile:setString(elementKey .. "#uniqueId", "fenceElementDelete")
        xmlFile:setString(elementKey .. "#filename", "$data/placeables/fenceElements.xml")
        xmlFile:setString(elementKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(elementKey .. ".newFence.segment(0)#start", "0.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(0)#end", "2.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(1)#id", "gate")
        xmlFile:setString(elementKey .. ".newFence.segment(1)#start", "10.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(1)#end", "12.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(2)#id", "panel")
        xmlFile:setString(elementKey .. ".newFence.segment(2)#start", "20.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(2)#end", "22.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(3)#id", "panel")
        xmlFile:setString(elementKey .. ".newFence.segment(3)#start", "22.000 0.000 10.000")
        xmlFile:setString(elementKey .. ".newFence.segment(3)#end", "24.000 0.000 10.000")
        local gateBoundaryKey = "placeables.placeable(4)"
        xmlFile:setString(gateBoundaryKey .. "#uniqueId", "fenceGateBoundaryDelete")
        xmlFile:setString(gateBoundaryKey .. "#filename", "$data/placeables/fenceGateBoundary.xml")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(0)#start", "100.000 0.000 0.000")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(0)#end", "102.000 0.000 0.000")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(1)#id", "gate")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(1)#start", "102.000 0.000 0.000")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(1)#end", "106.000 0.000 0.000")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(1).animatedObject(0)#id", "keepGateAnimation")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(2)#id", "panel")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(2)#start", "106.000 0.000 0.000")
        xmlFile:setString(gateBoundaryKey .. ".newFence.segment(2)#end", "110.000 0.000 0.000")
        local adjacentGateKey = "placeables.placeable(5)"
        xmlFile:setString(adjacentGateKey .. "#uniqueId", "fenceAdjacentGateFill")
        xmlFile:setString(adjacentGateKey .. "#filename", "$data/placeables/fenceAdjacentGates.xml")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(0)#id", "gate")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(0)#start", "4.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(0)#end", "6.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(1)#id", "panel")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(1)#start", "6.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(1)#end", "8.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(2)#id", "panel")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(2)#start", "0.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(2)#end", "2.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(3)#id", "gate")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(3)#start", "2.000 0.000 0.000")
        xmlFile:setString(adjacentGateKey .. ".newFence.segment(3)#end", "4.000 0.000 0.000")
        local middleGateSegmentKey = "placeables.placeable(6)"
        xmlFile:setString(middleGateSegmentKey .. "#uniqueId", "fenceMiddleGateSegment")
        xmlFile:setString(middleGateSegmentKey .. "#filename", "$data/placeables/fenceAdjacentGates.xml")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(0)#id", "panel")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(0)#start", "20.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(0)#end", "22.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(1)#id", "gate")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(1)#start", "22.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(1)#end", "24.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(2)#id", "panel")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(2)#start", "24.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(2)#end", "26.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(3)#id", "gate")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(3)#start", "26.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(3)#end", "28.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(4)#id", "panel")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(4)#start", "28.000 0.000 0.000")
        xmlFile:setString(middleGateSegmentKey .. ".newFence.segment(4)#end", "30.000 0.000 0.000")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder
        local cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not load fence-segment edit cache")
        local entry = cache.placeablesCache[1]
        entry.fenceControlPoints = MPTFencePreview.buildControlPoints(entry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, entry.runtimeKey, {allowOpenEnds = true})

        local unorderedEntry = cache.placeablesCache[2]
        unorderedEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(unorderedEntry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, unorderedEntry.runtimeKey, {allowOpenEnds = true})
        assertEqual(#unorderedEntry.fenceControlPoints, 5, "Disconnected unordered fence runs have the wrong point count")
        local unorderedJoint = MPTFencePreview.findControlPointByPosition(
            unorderedEntry.fenceControlPoints,
            "22.000 0.000 0.000"
        )
        assertTrue(unorderedJoint ~= nil and unorderedJoint.editable, "Non-consecutive XML segments did not produce an editable joint")
        assertEqual(unorderedJoint.beforeSegmentIndex, 1, "Unordered joint references the wrong preceding XML segment")
        assertEqual(unorderedJoint.afterSegmentIndex, 3, "Unordered joint references the wrong following XML segment")
        assertEqual(unorderedEntry.fenceControlPoints[3].position, "26.000 0.000 0.000", "Cached topology did not keep the connected run together")
        assertEqual(unorderedEntry.fenceControlPoints[4].position, "50.000 0.000 0.000", "Large fence gap was not preserved as a separate run")

        local unorderedSeries = unorderedEntry.fenceControlPoints.series[1]
        assertEqual(unorderedSeries.segmentIndices[1], 1, "Unordered section starts with the wrong XML segment")
        assertEqual(unorderedSeries.segmentIndices[2], 3, "Unordered section lost its non-consecutive XML segment")
        do
            local sides = {
                {start = "-2 0 0", ["end"] = "-0.004 0 0"},
                {start = "0.004 0 0", ["end"] = "2 0 0"},
                {start = "0 0 0", ["end"] = "2 0 0"},
                {start = "2 0 0", ["end"] = "4 0 0"},
                {start = "2 1 0", ["end"] = "0 1 0"}
            }
            local removed = {[2] = true, [3] = true}
            local before, after = MPTFencePreview.findRemovalNeighbours(sides, removed)
            assertEqual(before, 1, "Duplicate removed starts must count the same predecessor only once")
            assertEqual(after, 4, "Height-separated segment must not affect successor selection")
            sides[5] = {start = "2 0 0", ["end"] = "0 0 0"}
            local first, last, manyBefore, manyAfter = MPTFencePreview.findRemovalNeighbours(sides, removed)
            assertTrue(first == nil and last == nil and manyBefore and manyAfter,
                "Ambiguous gate neighbours must not be used for gap closure")
        end
        local unorderedSeriesDeletePlan, unorderedSeriesDeleteError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, unorderedEntry, false, unorderedSeries.segmentIndices, "section"
        )
        assertTrue(unorderedSeriesDeletePlan ~= nil,
            "Unordered section delete analysis failed: " .. tostring(unorderedSeriesDeleteError))
        assertEqual(unorderedSeriesDeletePlan.selectionSegmentIndex, 1,
            "Unordered section deletion did not target the remaining XML neighbour")
        assertEqual(unorderedSeriesDeletePlan.selectionPosition, "52.000 0.000 0.000",
            "Unordered section deletion selected the wrong side of its XML neighbour")

        local unorderedInsertPlan, unorderedInsertError = MPTFenceSegmentEditor.analyze(
            filename, unorderedEntry, false, unorderedJoint, "insert"
        )
        assertTrue(unorderedInsertPlan ~= nil, "Unordered joint insert analysis failed: " .. tostring(unorderedInsertError))
        assertEqual(unorderedInsertPlan.splitIndex, 1, "Unordered joint insert selected the wrong XML segment")
        local unorderedDeletePlan, unorderedDeleteError = MPTFenceSegmentEditor.analyze(
            filename, unorderedEntry, false, unorderedJoint, "delete"
        )
        assertTrue(unorderedDeletePlan ~= nil, "Unordered joint delete analysis failed: " .. tostring(unorderedDeleteError))
        assertEqual(unorderedDeletePlan.removeIndex, 3, "Unordered joint delete selected the wrong XML segment")
        assertEqual(unorderedDeletePlan.extendIndex, 1, "Unordered joint delete selected the wrong extension segment")
        local unorderedStartPlan, unorderedStartError = MPTFenceSegmentEditor.analyze(
            filename, unorderedEntry, false, unorderedEntry.fenceControlPoints[1], "delete"
        )
        assertTrue(unorderedStartPlan ~= nil, "Unordered start delete analysis failed: " .. tostring(unorderedStartError))
        assertEqual(unorderedStartPlan.selectionPosition, "20.000 0.000 0.000", "Unordered start delete did not retain the outer start position")
        assertEqual(unorderedStartPlan.extendValue, "20.000 0.000 0.000", "Unordered start delete did not extend the following segment to the outer start")

        local gateBoundaryEntry = cache.placeablesCache[5]
        gateBoundaryEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            gateBoundaryEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            gateBoundaryEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )

        local adjacentGateEntry = cache.placeablesCache[6]
        adjacentGateEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            adjacentGateEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            adjacentGateEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )
        local movedGateStart = nil
        local movedGateEnd = nil
        for _, point in ipairs(adjacentGateEntry.fenceControlPoints) do
            if point.gateSegmentIndex == 1 and point.afterSegmentIndex == 1 then movedGateStart = point end
            if point.gateSegmentIndex == 1 and point.beforeSegmentIndex == 1 then movedGateEnd = point end
        end
        assertTrue(movedGateStart ~= nil and movedGateEnd ~= nil,
            "Adjacent-gate fixture has no complete movable gate pair")
        local unchangedAdjacentGateFills, unchangedAdjacentGateFillError = MPTFencePreview.preparePendingAdjacentGateFills(
            adjacentGateEntry,
            false,
            {movedGateStart, movedGateEnd}
        )
        assertTrue(unchangedAdjacentGateFills ~= nil,
            "Unchanged adjacent gates could not be inspected: " .. tostring(unchangedAdjacentGateFillError))
        assertEqual(#unchangedAdjacentGateFills, 0,
            "Unchanged adjacent gates prepared an unnecessary fill segment")
        movedGateStart.position = "5.000 0.000 0.000"
        movedGateEnd.position = "7.000 0.000 0.000"
        adjacentGateEntry.fenceSegments[1].start = movedGateStart.position
        adjacentGateEntry.fenceSegments[1]["end"] = movedGateEnd.position
        adjacentGateEntry.fenceSegments[2].start = movedGateEnd.position
        local adjacentGateFills, adjacentGateFillError = MPTFencePreview.preparePendingAdjacentGateFills(
            adjacentGateEntry,
            false,
            {movedGateStart, movedGateEnd}
        )
        assertTrue(adjacentGateFills ~= nil,
            "Separated adjacent gates could not prepare a fill segment: " .. tostring(adjacentGateFillError))
        assertEqual(#adjacentGateFills, 1, "Separated adjacent gates prepared the wrong fill-segment count")
        assertEqual(adjacentGateFills[1].segmentId, "panel", "Adjacent-gate gap selected the wrong normal segment")
        assertEqual(adjacentGateFills[1].start, "4.000 0.000 0.000",
            "Adjacent-gate fill starts at the wrong gate")
        assertEqual(adjacentGateFills[1]["end"], "5.000 0.000 0.000",
            "Adjacent-gate fill ends at the wrong moved gate")
        adjacentGateFills, adjacentGateFillError = MPTFencePreview.preparePendingAdjacentGateFills(
            adjacentGateEntry,
            false,
            {movedGateStart, movedGateEnd}
        )
        assertTrue(adjacentGateFills ~= nil,
            "Adjacent-gate fill could not be prepared twice: " .. tostring(adjacentGateFillError))
        assertEqual(#adjacentGateFills, 1,
            "Repeated adjacent-gate preparation duplicated or lost the fill segment")
        assertEqual(#adjacentGateEntry.fenceSegments, 5,
            "Repeated adjacent-gate preparation appended a duplicate fill segment")
        local adjacentGateSaved, adjacentGateTransaction = MPTXmlTransaction.saveChanges(
            toolkit,
            filename,
            {},
            {{
                entry = adjacentGateEntry,
                auxiliary = false,
                points = {movedGateStart, movedGateEnd},
                segmentInsertions = adjacentGateFills
            }},
            {}
        )
        assertTrue(adjacentGateSaved,
            "Separated adjacent gates were not saved atomically: " .. tostring(adjacentGateTransaction))
        assertEqual(adjacentGateTransaction.writeResult.fenceSegments, 1,
            "Adjacent-gate transaction did not report its inserted segment")
        assertTrue(fileExists(adjacentGateTransaction.backupFilename),
            "Adjacent-gate fill transaction created no backup")
        table.insert(filesToDelete, adjacentGateTransaction.backupFilename)
        local adjacentGateResultCache, adjacentGateResultLoaded = MPTPlaceablesCache.load(
            filename,
            {modExtractFolder = ""}
        )
        assertTrue(adjacentGateResultLoaded, "Could not reload the adjacent-gate fill fixture")
        local adjacentGateResultEntry = adjacentGateResultCache.placeablesCache[6]
        assertEqual(#adjacentGateResultEntry.fenceSegments, 5,
            "Adjacent-gate fill did not persist exactly one new segment")
        adjacentGateResultEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            adjacentGateResultEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            adjacentGateResultEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )
        assertEqual(#adjacentGateResultEntry.fenceControlPoints.series, 1,
            "Reload split the filled adjacent gates into separate fence sections")
        assertEqual(table.concat(adjacentGateResultEntry.fenceControlPoints.series[1].segmentIndices, ":"),
            "1:2:3:4:5", "Filled adjacent gates were not written in directed order")

        local order = adjacentGateTransaction.writeResult.fenceOrder[adjacentGateEntry.key .. ".newFence.segment"]
        local movedGateIndex = order.newIndexByOld[1]
        local outerPanelIndex = order.newIndexByOld[2]
        local fillerIndex = order.newIndexByOld[5]
        local collapsedGateStart = nil
        local collapsedGateEnd = nil
        for _, point in ipairs(adjacentGateResultEntry.fenceControlPoints) do
            if point.gateSegmentIndex == movedGateIndex and point.afterSegmentIndex == movedGateIndex then collapsedGateStart = point end
            if point.gateSegmentIndex == movedGateIndex and point.beforeSegmentIndex == movedGateIndex then collapsedGateEnd = point end
        end
        assertTrue(collapsedGateStart ~= nil and collapsedGateEnd ~= nil,
            "Reloaded adjacent-gate fixture has no complete movable gate pair")
        collapsedGateStart.position = "4.501 0.000 0.000"
        collapsedGateEnd.position = "6.501 0.000 0.000"
        adjacentGateResultEntry.fenceSegments[movedGateIndex].start = collapsedGateStart.position
        adjacentGateResultEntry.fenceSegments[movedGateIndex]["end"] = collapsedGateEnd.position
        adjacentGateResultEntry.fenceSegments[outerPanelIndex].start = collapsedGateEnd.position
        adjacentGateResultEntry.fenceSegments[fillerIndex]["end"] = collapsedGateStart.position
        local distantGateFills, distantGateError, distantGateRemovals =
            MPTFencePreview.preparePendingAdjacentGateFills(
                adjacentGateResultEntry,
                false,
                {collapsedGateStart, collapsedGateEnd}
            )
        assertTrue(distantGateFills ~= nil,
            "Distant adjacent gates could not be inspected: " .. tostring(distantGateError))
        assertEqual(#(distantGateRemovals or {}), 0,
            "A segment outside the 0.500 m gate-snap tolerance was removed")
        collapsedGateStart.position = "4.018 0.000 0.000"
        collapsedGateEnd.position = "6.018 0.000 0.000"
        adjacentGateResultEntry.fenceSegments[movedGateIndex].start = collapsedGateStart.position
        adjacentGateResultEntry.fenceSegments[movedGateIndex]["end"] = collapsedGateEnd.position
        adjacentGateResultEntry.fenceSegments[outerPanelIndex].start = collapsedGateEnd.position
        adjacentGateResultEntry.fenceSegments[fillerIndex]["end"] = collapsedGateStart.position
        local collapsedGateFills, collapsedGateError, collapsedGateRemovals =
            MPTFencePreview.preparePendingAdjacentGateFills(
                adjacentGateResultEntry,
                false,
                {collapsedGateStart, collapsedGateEnd}
            )
        assertTrue(collapsedGateFills ~= nil,
            "Collapsed adjacent gates could not be inspected: " .. tostring(collapsedGateError))
        assertEqual(#collapsedGateFills, 0,
            "Collapsed adjacent gates prepared a new fill segment")
        assertEqual(#(collapsedGateRemovals or {}), 1,
            "Collapsed adjacent gates prepared the wrong removal count")
        assertEqual(collapsedGateRemovals[1].segmentIndex, fillerIndex,
            "Collapsed adjacent gates selected the wrong normal segment for removal")
        assertEqual(collapsedGateStart.position, "4.000 0.000 0.000",
            "Collapsed adjacent gate did not snap exactly to the retained gate endpoint")
        assertEqual(collapsedGateEnd.position, "6.000000000 0.000000000 0.000000000",
            "Collapsed adjacent gate did not preserve its rigid width while snapping")
        assertEqual(adjacentGateResultEntry.fenceSegments[outerPanelIndex].start,
            "6.000000000 0.000000000 0.000000000",
            "Collapsed adjacent gate did not translate its outer normal connection")
        local collapsedGateSaved, collapsedGateTransaction = MPTXmlTransaction.saveChanges(
            toolkit,
            filename,
            {},
            {{
                entry = adjacentGateResultEntry,
                auxiliary = false,
                points = {collapsedGateStart, collapsedGateEnd},
                segmentRemovals = collapsedGateRemovals
            }},
            {}
        )
        assertTrue(collapsedGateSaved,
            "Collapsed adjacent gates were not saved atomically: " .. tostring(collapsedGateTransaction))
        assertEqual(collapsedGateTransaction.writeResult.removedFenceSegments, 1,
            "Adjacent-gate transaction did not report its removed segment")
        assertTrue(fileExists(collapsedGateTransaction.backupFilename),
            "Adjacent-gate removal transaction created no backup")
        table.insert(filesToDelete, collapsedGateTransaction.backupFilename)
        local collapsedGateCache, collapsedGateLoaded = MPTPlaceablesCache.load(
            filename,
            {modExtractFolder = ""}
        )
        assertTrue(collapsedGateLoaded, "Could not reload the collapsed adjacent-gate fixture")
        local collapsedGateEntry = collapsedGateCache.placeablesCache[6]
        assertEqual(#collapsedGateEntry.fenceSegments, 4,
            "Collapsed adjacent-gate fill segment was not removed")
        collapsedGateEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            collapsedGateEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            collapsedGateEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )
        assertEqual(#collapsedGateEntry.fenceControlPoints.series, 1,
            "Reload split the rejoined adjacent gates into separate fence sections")
        assertEqual(table.concat(collapsedGateEntry.fenceControlPoints.series[1].segmentIndices, ":"),
            "1:2:3:4", "Rejoined adjacent gates were not written in directed order")

        local middleGateCache, middleGateLoaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(middleGateLoaded, "Could not load the middle-index gate-segment fixture")
        local middleGateEntry = middleGateCache.placeablesCache[7]
        middleGateEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            middleGateEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            middleGateEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )
        local middleGateStart = nil
        local middleGateEnd = nil
        for _, point in ipairs(middleGateEntry.fenceControlPoints) do
            if point.gateSegmentIndex == 4 and point.afterSegmentIndex == 4 then middleGateStart = point end
            if point.gateSegmentIndex == 4 and point.beforeSegmentIndex == 4 then middleGateEnd = point end
        end
        assertTrue(middleGateStart ~= nil and middleGateEnd ~= nil,
            "Middle-index fixture has no complete movable gate pair")
        middleGateStart.position = "24.000 0.000 0.000"
        middleGateEnd.position = "26.000 0.000 0.000"
        middleGateEntry.fenceSegments[3]["end"] = middleGateStart.position
        middleGateEntry.fenceSegments[4].start = middleGateStart.position
        middleGateEntry.fenceSegments[4]["end"] = middleGateEnd.position
        middleGateEntry.fenceSegments[5].start = middleGateEnd.position
        local middleGateFills, middleGateError, middleGateRemovals =
            MPTFencePreview.preparePendingAdjacentGateFills(
                middleGateEntry,
                false,
                {middleGateStart, middleGateEnd}
            )
        assertTrue(middleGateFills ~= nil,
            "Middle-index gate segment could not be inspected: " .. tostring(middleGateError))
        assertEqual(#middleGateFills, 0,
            "Collapsed middle-index segment prepared an unexpected fill segment")
        assertEqual(#(middleGateRemovals or {}), 1,
            "Collapsed middle-index segment prepared the wrong removal count")
        assertEqual(middleGateRemovals[1].segmentIndex, 3,
            "Collapsed middle-index segment selected the wrong XML segment")
        local middleGateSaved, middleGateTransaction = MPTXmlTransaction.saveChanges(
            toolkit,
            filename,
            {},
            {{
                entry = middleGateEntry,
                auxiliary = false,
                points = {middleGateStart, middleGateEnd},
                segmentRemovals = middleGateRemovals
            }},
            {}
        )
        assertTrue(middleGateSaved,
            "Middle-index gate segment was not removed atomically: " .. tostring(middleGateTransaction))
        assertEqual(middleGateTransaction.writeResult.removedFenceSegments, 1,
            "Middle-index removal transaction reported the wrong segment count")
        table.insert(filesToDelete, middleGateTransaction.backupFilename)
        local middleGateResultCache, middleGateResultLoaded = MPTPlaceablesCache.load(
            filename,
            {modExtractFolder = ""}
        )
        assertTrue(middleGateResultLoaded, "Could not reload the middle-index removal fixture")
        local middleGateResultEntry = middleGateResultCache.placeablesCache[7]
        assertEqual(#middleGateResultEntry.fenceSegments, 4,
            "Middle-index collapsed segment was not removed")
        assertEqual(middleGateResultEntry.fenceSegments[2].id, "gate",
            "Gate before the removed middle segment changed")
        assertEqual(middleGateResultEntry.fenceSegments[3].id, "gate",
            "Gate after the removed middle segment was not renumbered")
        assertEqual(middleGateResultEntry.fenceSegments[2]["end"], "24.000 0.000 0.000",
            "Gate before the removed middle segment has the wrong endpoint")
        assertEqual(middleGateResultEntry.fenceSegments[3].start, "24.000 0.000 0.000",
            "Renumbered gate after the removed middle segment has the wrong start point")

        local gateBoundaryDeletePlan, gateBoundaryDeleteError = MPTFenceSegmentEditor.analyze(
            filename,
            gateBoundaryEntry,
            false,
            gateBoundaryEntry.fenceControlPoints[1],
            "delete"
        )
        assertTrue(gateBoundaryDeletePlan ~= nil,
            "Fence start before a gate could not be deleted: " .. tostring(gateBoundaryDeleteError))
        assertEqual(gateBoundaryDeletePlan.selectionKind, "gate",
            "Fence start deletion before a gate did not request complete gate selection")
        assertEqual(gateBoundaryDeletePlan.selectionSegmentIndex, 1,
            "Fence start deletion before a gate selected the wrong gate segment")
        assertEqual(gateBoundaryDeletePlan.coordinateUpdates[2].start, "100.000 0.000 0.000",
            "Gate start did not move to the deleted outer start")
        assertEqual(gateBoundaryDeletePlan.coordinateUpdates[2]["end"], "104.000 0.000 0.000",
            "Gate end did not retain the rigid gate width")
        assertEqual(gateBoundaryDeletePlan.coordinateUpdates[3].start, "104.000 0.000 0.000",
            "Following panel did not retain the translated gate connection")
        local gateBoundaryDeleted, gateBoundaryDeleteResult = MPTFenceSegmentEditor.execute(
            toolkit,
            gateBoundaryDeletePlan
        )
        assertTrue(gateBoundaryDeleted,
            "Fence start before a gate was not deleted atomically: " .. tostring(gateBoundaryDeleteResult))
        assertEqual(gateBoundaryDeleteResult.segmentCount, 2,
            "Fence start deletion before a gate left the wrong segment count")
        assertEqual(gateBoundaryDeleteResult.selectionSegmentIndex, 1,
            "Fence start deletion before a gate lost the complete gate selection target")
        assertEqual(gateBoundaryDeleteResult.segments[1].start, "100.000 0.000 0.000",
            "Translated gate start is wrong after verification")
        assertEqual(gateBoundaryDeleteResult.segments[1]["end"], "104.000 0.000 0.000",
            "Translated gate end is wrong after verification")
        assertEqual(gateBoundaryDeleteResult.segments[2].start, "104.000 0.000 0.000",
            "Following panel start is wrong after gate translation")
        assertTrue(fileExists(gateBoundaryDeleteResult.backupFilename),
            "Fence start deletion before a gate created no backup")
        table.insert(filesToDelete, gateBoundaryDeleteResult.backupFilename)

        local gateBoundaryResultXml = XMLFile.load("mptFenceGateBoundaryDeleteResult", filename)
        assertTrue(gateBoundaryResultXml ~= nil, "Could not reload the translated gate result")
        assertEqual(gateBoundaryResultXml:getString(gateBoundaryKey .. ".newFence.segment(0)#id"), "gate",
            "Start deletion removed the gate instead of the outer panel")
        assertEqual(gateBoundaryResultXml:getString(gateBoundaryKey .. ".newFence.segment(0).animatedObject(0)#id"),
            "keepGateAnimation", "Translated gate lost nested XML data")
        assertEqual(gateBoundaryResultXml:getString(gateBoundaryKey .. ".newFence.segment(1)#id"), "panel",
            "Following panel changed identity during gate translation")
        gateBoundaryResultXml:delete()

        local gateBoundaryEndCache, gateBoundaryEndLoaded = MPTPlaceablesCache.load(
            filename,
            {modExtractFolder = ""}
        )
        assertTrue(gateBoundaryEndLoaded, "Could not reload the gate-boundary end fixture")
        gateBoundaryEntry = gateBoundaryEndCache.placeablesCache[5]
        gateBoundaryEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(
            gateBoundaryEntry.fenceSegments,
            {panel = {class = "FenceSegment"}, gate = {class = "FenceGate"}},
            gateBoundaryEntry.runtimeKey,
            {allowOpenEnds = true, allowGatePoints = true}
        )
        local gateBoundaryEndPlan, gateBoundaryEndError = MPTFenceSegmentEditor.analyze(
            filename,
            gateBoundaryEntry,
            false,
            gateBoundaryEntry.fenceControlPoints[#gateBoundaryEntry.fenceControlPoints],
            "delete"
        )
        assertTrue(gateBoundaryEndPlan ~= nil,
            "Fence end after a gate could not be deleted: " .. tostring(gateBoundaryEndError))
        assertEqual(gateBoundaryEndPlan.selectionKind, "gate",
            "Fence end deletion after a gate did not request complete gate selection")
        assertEqual(gateBoundaryEndPlan.selectionSegmentIndex, 1,
            "Fence end deletion after a gate selected the wrong gate segment")
        assertEqual(gateBoundaryEndPlan.coordinateUpdates[1].start, "106.000 0.000 0.000",
            "Gate start did not follow the translated end")
        assertEqual(gateBoundaryEndPlan.coordinateUpdates[1]["end"], "110.000 0.000 0.000",
            "Gate end did not move to the deleted outer end")
        local gateBoundaryEndDeleted, gateBoundaryEndResult = MPTFenceSegmentEditor.execute(
            toolkit,
            gateBoundaryEndPlan
        )
        assertTrue(gateBoundaryEndDeleted,
            "Fence end after a gate was not deleted atomically: " .. tostring(gateBoundaryEndResult))
        assertEqual(gateBoundaryEndResult.segmentCount, 1,
            "Fence end deletion after a gate left the wrong segment count")
        assertEqual(gateBoundaryEndResult.selectionSegmentIndex, 1,
            "Fence end deletion after a gate lost the complete gate selection target")
        assertEqual(gateBoundaryEndResult.segments[1].start, "106.000 0.000 0.000",
            "Gate start is wrong after the end deletion")
        assertEqual(gateBoundaryEndResult.segments[1]["end"], "110.000 0.000 0.000",
            "Gate end is wrong after the end deletion")
        assertTrue(fileExists(gateBoundaryEndResult.backupFilename),
            "Fence end deletion after a gate created no backup")
        table.insert(filesToDelete, gateBoundaryEndResult.backupFilename)
        local unorderedEndPlan, unorderedEndError = MPTFenceSegmentEditor.analyze(
            filename, unorderedEntry, false, unorderedEntry.fenceControlPoints[3], "delete"
        )
        assertTrue(unorderedEndPlan ~= nil, "Unordered end delete analysis failed: " .. tostring(unorderedEndError))
        assertEqual(unorderedEndPlan.selectionPosition, "26.000 0.000 0.000", "Unordered end delete did not retain the outer end position")
        assertEqual(unorderedEndPlan.extendValue, "26.000 0.000 0.000", "Unordered end delete did not extend the preceding segment to the outer end")

        local insertPlan, insertError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            false,
            entry.fenceControlPoints[2],
            "insert"
        )
        assertTrue(insertPlan ~= nil, "Fence segment insert analysis failed: " .. tostring(insertError))
        assertEqual(insertPlan.splitIndex, 1, "Joint insert did not select the preceding segment")
        assertEqual(insertPlan.midpoint, "1.000 0.000 0.000", "Fence segment midpoint is wrong")
        -- Simulate a different writer between backup and the verified edit.
        local conflictToolkit = {
            createPlaceablesXmlBackup = function(_, path)
                local backup, backupError = toolkit:createPlaceablesXmlBackup(path)
                if backup == nil then return nil, backupError end
                table.insert(filesToDelete, backup)
                local external = loadXMLFile("mptExternalEdit", path)
                setXMLString(external, "placeables#externalEdit", "keep")
                saveXMLFile(external)
                MPTXmlTransaction.closeXml(external)
                return backup
            end
        }
        local conflictOk, conflictError = MPTFenceSegmentEditor.execute(conflictToolkit, insertPlan)
        local conflictXml = loadXMLFile("mptVerifyExternalEdit", filename)
        local marker = getXMLString(conflictXml, "placeables#externalEdit")
        removeXMLProperty(conflictXml, "placeables#externalEdit")
        saveXMLFile(conflictXml)
        MPTXmlTransaction.closeXml(conflictXml)
        assertTrue(not conflictOk and hasMessage(conflictError, "beforeEditChanged"),
            "Fence edit did not detect the external XML change")
        assertEqual(marker, "keep", "Fence edit rolled back over the external change")
        local inserted, insertResult = MPTFenceSegmentEditor.execute(toolkit, insertPlan)
        assertTrue(inserted, "Fence segment insert failed: " .. tostring(insertResult))
        assertEqual(insertResult.segmentCount, 3, "Fence segment insert count is wrong")
        assertEqual(#insertResult.segments, 3, "Fence segment insert did not return the verified partial model")
        assertEqual(insertResult.segments[1]["end"], "1.000 0.000 0.000", "Verified partial fence model has the wrong midpoint")
        assertEqual(insertResult.selectionPointIndex, 2, "Inserted joint selection index is wrong")
        assertTrue(fileExists(insertResult.backupFilename), "Fence segment insert backup is missing")
        table.insert(filesToDelete, insertResult.backupFilename)

        local restoredWrapper = createTransformGroup("MPT_FenceSegmentRestoredWrapper")
        local restoredNode = createTransformGroup("fencePoint_002_joint")
        link(restoredWrapper, restoredNode)
        setUserAttribute(restoredNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
        setUserAttribute(restoredNode, "mptFencePointIndex", UserAttributeType.INTEGER, 2)
        setUserAttribute(restoredNode, "mptFencePointEditable", UserAttributeType.BOOLEAN, true)
        setUserAttribute(restoredNode, "mptFenceSegmentBefore", UserAttributeType.INTEGER, 1)
        setUserAttribute(restoredNode, "mptFenceSegmentAfter", UserAttributeType.INTEGER, 2)
        setUserAttribute(restoredNode, "mptFenceOriginalPosition", UserAttributeType.STRING, "1.000 0.000 0.000")
        setUserAttribute(restoredNode, "mptFenceXmlPosition", UserAttributeType.STRING, "1.000 0.000 0.000")
        local restoredPoints = MPTFencePreview.restoreControlPoints({}, restoredWrapper, false)
        assertEqual(restoredPoints[2].kind, "joint", "Restored Scenegraph joint lost its point kind")
        local restoredPlan, restoredError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            false,
            restoredPoints[2],
            "insert"
        )
        assertTrue(restoredPlan ~= nil, "Restored Scenegraph joint was rejected: " .. tostring(restoredError))
        delete(restoredWrapper)

        local resultXml = XMLFile.load("mptFenceSegmentInsertResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload inserted fence segments")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#start"), "0.000 0.000 0.000", "First split segment start changed")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#end"), "1.000 0.000 0.000", "First split segment end is wrong")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#start"), "1.000 0.000 0.000", "Second split segment start is wrong")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#end"), "2.000 0.000 0.000", "Second split segment end changed")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#start"), "2.000 0.000 0.000", "Following segment start changed")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2)#end"), "6.000 0.000 0.000", "Second split segment end changed")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0).animatedObject(0)#id"), "keepAnimation", "First split segment lost nested data")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1).animatedObject(0)#id"), "keepAnimation", "First split segment lost nested data")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(2).animatedObject(0)#id"), "keepAnimation", "Second split segment lost nested data")
        assertEqual(resultXml:getString("placeables.placeable(1).customData#value"), "unchanged", "Unrelated XML data changed during insert")
        resultXml:delete()

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache after fence segment insert")
        entry = cache.placeablesCache[1]
        entry.fenceControlPoints = MPTFencePreview.buildControlPoints(entry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, entry.runtimeKey, {allowOpenEnds = true})
        local deletePlan, deleteError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            false,
            entry.fenceControlPoints[2],
            "delete"
        )
        assertTrue(deletePlan ~= nil, "Fence segment delete analysis failed: " .. tostring(deleteError))
        local deleted, deleteResult = MPTFenceSegmentEditor.execute(toolkit, deletePlan)
        assertTrue(deleted, "Fence segment delete failed: " .. tostring(deleteResult))
        assertEqual(deleteResult.segmentCount, 2, "Fence segment delete count is wrong")
        assertEqual(deleteResult.selectionPointIndex, 1, "Remaining point selection index is wrong")
        assertTrue(fileExists(deleteResult.backupFilename), "Fence segment delete backup is missing")
        table.insert(filesToDelete, deleteResult.backupFilename)

        resultXml = XMLFile.load("mptFenceSegmentDeleteResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload merged fence segments")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#start"), "0.000 0.000 0.000", "Merged segment start changed")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#end"), "2.000 0.000 0.000", "Merged segment end is wrong")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0).animatedObject(0)#id"), "keepAnimation", "Merged segment lost nested data")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#start"), "2.000 0.000 0.000", "Following segment start changed during merge")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(1)#end"), "6.000 0.000 0.000", "Following segment end changed during merge")
        assertTrue(not resultXml:hasProperty(entryKey .. ".newFence.segment(2)"), "Deleted fence segment remains in XML")
        assertEqual(resultXml:getString("placeables.placeable(1).customData#value"), "unchanged", "Unrelated XML data changed during delete")
        resultXml:delete()

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache before deleting a fence endpoint")
        entry = cache.placeablesCache[1]
        entry.fenceControlPoints = MPTFencePreview.buildControlPoints(entry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, entry.runtimeKey, {allowOpenEnds = true})
        local endPoint = entry.fenceControlPoints[#entry.fenceControlPoints]
        assertEqual(endPoint.kind, "end", "Fence fixture has no removable endpoint")
        local endpointPlan, endpointError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            false,
            endPoint,
            "delete"
        )
        assertTrue(endpointPlan ~= nil, "Fence endpoint delete analysis failed: " .. tostring(endpointError))
        assertEqual(endpointPlan.removeIndex, 2, "Fence endpoint selected the wrong segment for deletion")
        assertEqual(endpointPlan.extendIndex, 1, "Fence endpoint selected the wrong neighbouring segment")
        assertEqual(endpointPlan.extendValue, "6.000 0.000 0.000", "Fence endpoint did not retain the deleted outer position")
        assertEqual(endpointPlan.selectionPosition, "6.000 0.000 0.000", "Fence endpoint selected the wrong remaining point")
        assertEqual(endpointPlan.selectionBeforeSegmentIndex, 1,
            "Fence endpoint did not retain the remaining segment side for stable selection")
        assertTrue(endpointPlan.selectionAfterSegmentIndex == nil,
            "Fence endpoint retained a removed following segment side")
        local endpointDeleted, endpointResult = MPTFenceSegmentEditor.execute(toolkit, endpointPlan)
        assertTrue(endpointDeleted, "Fence endpoint delete failed: " .. tostring(endpointResult))
        assertEqual(endpointResult.segmentCount, 1, "Fence endpoint deletion left the wrong segment count")
        assertEqual(endpointResult.selectionPointIndex, 2, "Previous joint was not targeted as the new endpoint")
        assertEqual(endpointResult.selectionBeforeSegmentIndex, 1,
            "Fence endpoint execution lost the remaining segment side")
        assertTrue(fileExists(endpointResult.backupFilename), "Fence endpoint delete backup is missing")
        table.insert(filesToDelete, endpointResult.backupFilename)

        resultXml = XMLFile.load("mptFenceEndpointDeleteResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload fence after endpoint deletion")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0)#end"), "6.000 0.000 0.000", "Previous joint did not adopt the deleted endpoint position")
        assertEqual(resultXml:getString(entryKey .. ".newFence.segment(0).animatedObject(0)#id"), "keepAnimation", "Remaining endpoint segment lost nested data")
        assertTrue(not resultXml:hasProperty(entryKey .. ".newFence.segment(1)"), "Endpoint segment remains in XML")
        resultXml:delete()

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload endpoint-deletion result")
        entry = cache.placeablesCache[1]
        entry.fenceControlPoints = MPTFencePreview.buildControlPoints(entry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, entry.runtimeKey, {allowOpenEnds = true})
        assertEqual(entry.fenceControlPoints[2].kind, "end", "Previous joint was not rebuilt as the new endpoint")
        assertEqual(entry.fenceControlPoints[2].position, "6.000 0.000 0.000", "New endpoint did not retain the deleted outer position")
        local endInsertPlan, endInsertError = MPTFenceSegmentEditor.analyze(
            filename,
            entry,
            false,
            entry.fenceControlPoints[2],
            "insert"
        )
        assertTrue(endInsertPlan ~= nil, "Fence end-point insert analysis failed: " .. tostring(endInsertError))
        assertEqual(endInsertPlan.splitIndex, 1, "Fence end-point insert selected the wrong segment")
        assertEqual(endInsertPlan.selectionPointIndex, 2, "Fence end-point insert selected the wrong new joint")
        local endInserted, endInsertResult = MPTFenceSegmentEditor.execute(toolkit, endInsertPlan)
        assertTrue(endInserted, "Fence end-point insert failed: " .. tostring(endInsertResult))
        assertEqual(endInsertResult.segmentCount, 2, "Fence end-point insert left the wrong segment count")
        assertEqual(endInsertResult.segments[1]["end"], "3.000 0.000 0.000", "Fence end-point insert has the wrong midpoint")
        assertEqual(endInsertResult.segments[2].start, "3.000 0.000 0.000", "Fence end-point insert did not create a connected joint")
        assertTrue(fileExists(endInsertResult.backupFilename), "Fence end-point insert backup is missing")
        table.insert(filesToDelete, endInsertResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache for husbandry fence segment edit")
        local husbandryEntry = cache.placeablesCache[3]
        husbandryEntry.husbandryFenceControlPoints = MPTFencePreview.buildControlPoints(
            husbandryEntry.husbandryFenceSegments,
            {panel = {class = "FenceSegment"}},
            husbandryEntry.runtimeKey .. ":husbandryFence"
        )
        local husbandryPoint = husbandryEntry.husbandryFenceControlPoints[2]
        assertEqual(husbandryPoint.kind, "joint", "Husbandry fence connection was not classified as a joint")
        local husbandryPlan, husbandryError = MPTFenceSegmentEditor.analyze(
            filename,
            husbandryEntry,
            true,
            husbandryPoint,
            "insert"
        )
        assertTrue(husbandryPlan ~= nil, "Husbandry fence joint insert analysis failed: " .. tostring(husbandryError))
        local husbandryInserted, husbandryResult = MPTFenceSegmentEditor.execute(toolkit, husbandryPlan)
        assertTrue(husbandryInserted, "Husbandry fence segment insert failed: " .. tostring(husbandryResult))
        assertEqual(husbandryResult.segmentCount, 3, "Husbandry fence segment insert count is wrong")
        assertTrue(fileExists(husbandryResult.backupFilename), "Husbandry fence segment insert backup is missing")
        table.insert(filesToDelete, husbandryResult.backupFilename)

        resultXml = XMLFile.load("mptHusbandryFenceSegmentInsertResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload inserted husbandry fence segments")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(0)#end"), "11.000 0.000 0.000", "Husbandry split midpoint is wrong")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(1)#start"), "11.000 0.000 0.000", "Husbandry split connection is wrong")
        resultXml:delete()

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache before deleting a husbandry fence start point")
        husbandryEntry = cache.placeablesCache[3]
        husbandryEntry.husbandryFenceControlPoints = MPTFencePreview.buildControlPoints(
            husbandryEntry.husbandryFenceSegments,
            {panel = {class = "FenceSegment"}},
            husbandryEntry.runtimeKey .. ":husbandryFence",
            {allowOpenEnds = true}
        )
        local startPoint = husbandryEntry.husbandryFenceControlPoints[1]
        assertEqual(startPoint.kind, "start", "Husbandry fence fixture has no removable start point")
        local startPlan, startError = MPTFenceSegmentEditor.analyze(
            filename,
            husbandryEntry,
            true,
            startPoint,
            "delete"
        )
        assertTrue(startPlan ~= nil, "Husbandry fence start-point delete analysis failed: " .. tostring(startError))
        assertEqual(startPlan.removeIndex, 1, "Husbandry start point selected the wrong segment for deletion")
        assertEqual(startPlan.extendIndex, 2, "Husbandry start point selected the wrong neighbouring segment")
        assertEqual(startPlan.extendValue, "10.000 0.000 0.000", "Husbandry start point did not retain the deleted outer position")
        assertEqual(startPlan.selectionPosition, "10.000 0.000 0.000", "Husbandry start point selected the wrong remaining point")
        assertTrue(startPlan.selectionBeforeSegmentIndex == nil,
            "Husbandry start point retained a removed preceding segment side")
        assertEqual(startPlan.selectionAfterSegmentIndex, 1,
            "Husbandry start point did not retain the following segment side for stable selection")
        local startDeleted, startResult = MPTFenceSegmentEditor.execute(toolkit, startPlan)
        assertTrue(startDeleted, "Husbandry fence start-point delete failed: " .. tostring(startResult))
        assertEqual(startResult.segmentCount, 2, "Husbandry start-point deletion left the wrong segment count")
        assertTrue(fileExists(startResult.backupFilename), "Husbandry start-point delete backup is missing")
        table.insert(filesToDelete, startResult.backupFilename)

        resultXml = XMLFile.load("mptHusbandryFenceStartDeleteResult", filename)
        assertTrue(resultXml ~= nil, "Could not reload husbandry fence after start-point deletion")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(0)#start"), "10.000 0.000 0.000", "Following joint did not adopt the deleted start-point position")
        assertEqual(resultXml:getString(husbandryKey .. ".husbandryFence.fence.segment(0)#end"), "12.000 0.000 0.000", "Extended husbandry start segment has the wrong end")
        resultXml:delete()

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache before inserting at a husbandry fence start point")
        husbandryEntry = cache.placeablesCache[3]
        husbandryEntry.husbandryFenceControlPoints = MPTFencePreview.buildControlPoints(
            husbandryEntry.husbandryFenceSegments,
            {panel = {class = "FenceSegment"}},
            husbandryEntry.runtimeKey .. ":husbandryFence",
            {allowOpenEnds = true}
        )
        startPoint = husbandryEntry.husbandryFenceControlPoints[1]
        local startInsertPlan, startInsertError = MPTFenceSegmentEditor.analyze(
            filename,
            husbandryEntry,
            true,
            startPoint,
            "insert"
        )
        assertTrue(startInsertPlan ~= nil, "Husbandry fence start-point insert analysis failed: " .. tostring(startInsertError))
        assertEqual(startInsertPlan.splitIndex, 1, "Husbandry start-point insert selected the wrong segment")
        assertEqual(startInsertPlan.selectionPointIndex, 2, "Husbandry start-point insert selected the wrong new joint")
        local startInserted, startInsertResult = MPTFenceSegmentEditor.execute(toolkit, startInsertPlan)
        assertTrue(startInserted, "Husbandry fence start-point insert failed: " .. tostring(startInsertResult))
        assertEqual(startInsertResult.segmentCount, 3, "Husbandry start-point insert left the wrong segment count")
        assertEqual(startInsertResult.segments[1]["end"], "11.000 0.000 0.000", "Husbandry start-point insert has the wrong midpoint")
        assertEqual(startInsertResult.segments[2].start, "11.000 0.000 0.000", "Husbandry start-point insert did not create a connected joint")
        assertTrue(fileExists(startInsertResult.backupFilename), "Husbandry start-point insert backup is missing")
        table.insert(filesToDelete, startInsertResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache for selected fence-element deletion")
        local elementEntry = cache.placeablesCache[4]
        elementEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(elementEntry.fenceSegments, {
            panel = {class = "FenceSegment"},
            gate = {class = "FenceGate"}
        }, elementEntry.runtimeKey, {allowOpenEnds = true, allowGatePoints = true})
        local gateSeries = elementEntry.fenceControlPoints.segmentSeries[2]
        assertTrue(gateSeries ~= nil, "Gate fixture has no reversible fence section")
        assertEqual(#gateSeries.segmentIndices, 1, "Gate fixture has the wrong section size")
        local gateReversePlan, gateReverseError = MPTFenceSegmentEditor.analyzeReverseSeries(
            filename,
            elementEntry,
            false,
            gateSeries.segmentIndices,
            gateSeries.index
        )
        assertTrue(gateReversePlan ~= nil, "Gate-section reversal analysis failed: " .. tostring(gateReverseError))
        local gateReversed, gateReverseResult = MPTFenceSegmentEditor.execute(toolkit, gateReversePlan)
        assertTrue(gateReversed, "Gate-section reversal failed: " .. tostring(gateReverseResult))
        assertEqual(gateReverseResult.segmentCount, 4, "Gate-section reversal changed the segment count")
        assertEqual(gateReverseResult.segments[2].id, "gate", "Gate-section reversal changed the segment type")
        assertEqual(gateReverseResult.segments[2].start, "12.000 0.000 10.000", "Reversed gate has the wrong start")
        assertEqual(gateReverseResult.segments[2]["end"], "10.000 0.000 10.000", "Reversed gate has the wrong end")
        assertTrue(fileExists(gateReverseResult.backupFilename), "Gate-section reversal backup is missing")
        table.insert(filesToDelete, gateReverseResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(loaded, "Could not reload cache after gate-section reversal")
        elementEntry = cache.placeablesCache[4]
        elementEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(elementEntry.fenceSegments, {
            panel = {class = "FenceSegment"},
            gate = {class = "FenceGate"}
        }, elementEntry.runtimeKey, {allowOpenEnds = true, allowGatePoints = true})
        assertTrue(elementEntry.fenceControlPoints.segmentSeries[2] ~= nil, "Reversed gate was not rebuilt as a fence section")
        local gateDeletePlan, gateDeleteError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, elementEntry, false, {2}, "gate"
        )
        assertTrue(gateDeletePlan ~= nil, "Selected gate delete analysis failed: " .. tostring(gateDeleteError))
        assertEqual(gateDeletePlan.selectionSegmentIndex, 1, "Gate deletion did not target the preceding fence element")
        local gateDeleted, gateDeleteResult = MPTFenceSegmentEditor.execute(toolkit, gateDeletePlan)
        assertTrue(gateDeleted, "Selected gate deletion failed: " .. tostring(gateDeleteResult))
        assertEqual(gateDeleteResult.segmentCount, 3, "Selected gate deletion left the wrong segment count")
        assertEqual(gateDeleteResult.selectionSegmentIndex, 1, "Gate deletion lost its neighbouring selection target")
        table.insert(filesToDelete, gateDeleteResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        elementEntry = cache.placeablesCache[4]
        elementEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(elementEntry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, elementEntry.runtimeKey, {allowOpenEnds = true})
        local connectedSeries = elementEntry.fenceControlPoints.series[2]
        assertEqual(#connectedSeries.segmentIndices, 2, "Selected fence-section fixture has the wrong segment count")
        local reversePlan, reverseError = MPTFenceSegmentEditor.analyzeReverseSeries(
            filename,
            elementEntry,
            false,
            connectedSeries.segmentIndices,
            connectedSeries.index
        )
        assertTrue(reversePlan ~= nil, "Fence-section reversal analysis failed: " .. tostring(reverseError))
        local reversed, reverseResult = MPTFenceSegmentEditor.execute(toolkit, reversePlan)
        assertTrue(reversed, "Fence-section reversal failed: " .. tostring(reverseResult))
        assertEqual(reverseResult.segmentCount, 3, "Fence-section reversal changed the segment count")
        assertEqual(reverseResult.selectionSeriesIndex, connectedSeries.index, "Fence-section reversal lost its selection target")
        assertEqual(reverseResult.segments[2].start, "24.000 0.000 10.000", "Reversed run has the wrong starting position")
        assertEqual(reverseResult.segments[2]["end"], "22.000 0.000 10.000", "Reversed run has the wrong joint")
        assertEqual(reverseResult.segments[3].start, "22.000 0.000 10.000", "Reversed segment does not start at the joint")
        assertEqual(reverseResult.segments[3]["end"], "20.000 0.000 10.000", "Reversed run has the wrong ending position")
        assertEqual(reverseResult.newIndexByOld[2], 3, "Reversing did not retain the original selection segment")
        table.insert(filesToDelete, reverseResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        elementEntry = cache.placeablesCache[4]
        elementEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(elementEntry.fenceSegments, {
            panel = {class = "FenceSegment"}
        }, elementEntry.runtimeKey, {allowOpenEnds = true})
        connectedSeries = elementEntry.fenceControlPoints.series[2]
        assertEqual(#connectedSeries.segmentIndices, 2, "Reversed fence section was not kept as one directed run")
        local seriesDeletePlan, seriesDeleteError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, elementEntry, false, connectedSeries.segmentIndices, "section"
        )
        assertTrue(seriesDeletePlan ~= nil, "Selected fence-section delete analysis failed: " .. tostring(seriesDeleteError))
        assertEqual(seriesDeletePlan.selectionSegmentIndex, 1, "Section deletion did not target the nearest remaining section")
        local seriesDeleted, seriesDeleteResult = MPTFenceSegmentEditor.execute(toolkit, seriesDeletePlan)
        assertTrue(seriesDeleted, "Selected fence-section deletion failed: " .. tostring(seriesDeleteResult))
        assertEqual(seriesDeleteResult.segmentCount, 1, "Selected fence-section deletion changed another section")
        assertEqual(seriesDeleteResult.selectionSegmentIndex, 1, "Section deletion lost its neighbouring selection target")
        table.insert(filesToDelete, seriesDeleteResult.backupFilename)

        cache, loaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        elementEntry = cache.placeablesCache[4]
        assertTrue(MPTFenceSegmentEditor.shouldDeleteFencePlaceable(elementEntry, false, "delete"),
            "A one-segment fence placeable was not routed to complete deletion")
        assertTrue(not MPTFenceSegmentEditor.shouldDeleteFencePlaceable(elementEntry, false, "insert"),
            "Fence insertion was routed to complete placeable deletion")
        assertTrue(not MPTFenceSegmentEditor.shouldDeleteFencePlaceable(elementEntry, true, "delete"),
            "A husbandry fence was routed to complete owner-placeable deletion")
        assertTrue(not MPTFenceSegmentEditor.shouldDeleteFencePlaceable({
            isFence = true,
            isPreplaced = true,
            fenceSegments = {{id = "panel"}}
        }, false, "delete"),
            "A preplaced fence was routed to unconfirmed complete deletion")
        local lastSeriesPlan, lastSeriesError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, elementEntry, false, {1}, "section"
        )
        assertTrue(lastSeriesPlan == nil, "The last fence section was not protected")
        assertTrue(hasMessage(lastSeriesError, "lastSection"),
            "Last fence-section protection returned the wrong error")
        local addSeriesPlan, addSeriesError = MPTFenceSegmentEditor.analyzeAddSeries(
            filename, elementEntry, "panel", "30.000 0.000 10.000", "32.000 0.000 10.000"
        )
        assertTrue(addSeriesPlan ~= nil, "New fence-section analysis failed: " .. tostring(addSeriesError))
        assertEqual(addSeriesPlan.selectionPosition, "32.000 0.000 10.000",
            "New fence-section analysis did not target its endpoint")
        assertEqual(addSeriesPlan.selectionBeforeSegmentIndex, 2,
            "New fence-section analysis did not retain its endpoint segment side")
        local seriesAdded, addSeriesResult = MPTFenceSegmentEditor.execute(toolkit, addSeriesPlan)
        assertTrue(seriesAdded, "New fence-section insertion failed: " .. tostring(addSeriesResult))
        assertEqual(addSeriesResult.segmentCount, 2, "New fence section did not add exactly one segment")
        assertEqual(addSeriesResult.segments[2].start, "30.000 0.000 10.000", "New fence section has the wrong start")
        assertEqual(addSeriesResult.segments[2]["end"], "32.000 0.000 10.000", "New fence section is not 2 m long")
        table.insert(filesToDelete, addSeriesResult.backupFilename)
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles(filesToDelete)
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testFenceGateInsertion(toolkit)
    assertTrue(MPTFenceCatalog ~= nil, "MPTFenceCatalog is not loaded")
    assertTrue(MPTFenceGateEditor ~= nil, "MPTFenceGateEditor is not loaded")
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_gate_insert_" .. suffix .. ".xml"
    local fenceFilename = getAppDataPath() .. "mpt_gate_catalog_" .. suffix .. ".xml"
    local parentFenceFilename = getAppDataPath() .. "mpt_gate_catalog_parent_" .. suffix .. ".xml"
    local storeImageFilename = getAppDataPath() .. "mpt_gate_catalog_parent_" .. suffix .. ".dds"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_gate_insert_backups_" .. suffix)
    local filesToDelete = {filename, fenceFilename, parentFenceFilename, storeImageFilename}
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    local originalFenceCatalogCache = toolkit.resourceCatalog

    local parentFenceXml = XMLFile.create("mptGateCatalogParentFixture", parentFenceFilename, "placeable")
    assertTrue(parentFenceXml ~= nil, "Could not create parent gate catalog fixture")
    parentFenceXml:setString("placeable.storeData.name.en", "Generic Parent Fence")
    local relativeParentFilename = M79Utils.normalizeSlashes(parentFenceFilename):match("([^/]+)$")
    local relativeFenceImage = M79Utils.normalizeSlashes(storeImageFilename):match("([^/]+)$"):gsub("%.dds$", ".png")
    parentFenceXml:setString("placeable.storeData.image", relativeFenceImage)
    parentFenceXml:save()
    parentFenceXml:delete()
    local copyOk, copyResult = pcall(copyFile, parentFenceFilename, storeImageFilename, false)
    assertTrue(copyOk and copyResult ~= false and fileExists(storeImageFilename), "Could not create compiled store image fixture")

    local fenceXml = XMLFile.create("mptGateCatalogFixture", fenceFilename, "placeable")
    assertTrue(fenceXml ~= nil, "Could not create gate catalog fixture")
    fenceXml:setString("placeable.parentFile#xmlFilename", relativeParentFilename)
    fenceXml:setString("placeable.parentFile.attributes.set(0)#path", "placeable.storeData.name.en")
    fenceXml:setString("placeable.parentFile.attributes.set(0)#value", "Test Fence")
    fenceXml:setString("placeable.parentFile.attributes.set(1)#path", "placeable.storeData.image")
    fenceXml:setString("placeable.parentFile.attributes.set(1)#value", relativeFenceImage)
    fenceXml:setString("placeable.base.filename", "$data/test.i3d")
    fenceXml:setString("placeable.fence.segment(0)#id", "PANEL")
    fenceXml:setString("placeable.fence.segment(0)#class", "FenceSegment")
    fenceXml:setString("placeable.fence.segment(1)#id", "GATE_2M")
    fenceXml:setString("placeable.fence.segment(1)#class", "FenceGate")
    fenceXml:setFloat("placeable.fence.segment(1).gate#length", 2)
    fenceXml:save()
    fenceXml:delete()

    local fixture = XMLFile.create("mptGateInsertFixture", filename, "placeables")
    assertTrue(fixture ~= nil, "Could not create gate insertion fixture")
    fixture:setString("placeables.placeable(0)#filename", fenceFilename)
    fixture:setString("placeables.placeable(0)#uniqueId", "gateInsertionFence")
    fixture:setString("placeables.placeable(0)#position", "0.000 -151.000 0.000")
    fixture:setString("placeables.placeable(0)#rotation", "0.00 0.00 0.00")
    fixture:setString("placeables.placeable(0).newFence.segment(0)#id", "PANEL")
    fixture:setString("placeables.placeable(0).newFence.segment(0)#start", "0.000 0.000 0.000")
    fixture:setString("placeables.placeable(0).newFence.segment(0)#end", "10.000 0.000 0.000")
    fixture:setString("placeables.placeable(1)#filename", "$data/placeables/unchanged.xml")
    fixture:setString("placeables.placeable(1)#uniqueId", "unchangedGateNeighbor")
    fixture:setString("placeables.placeable(1).customData#value", "unchanged")
    fixture:save()
    fixture:delete()
    markTestSections(filename)

    toolkit.settings.placeablesConfigFilename = filename
    toolkit.settings.backupFolder = backupFolder
    createFolder(backupFolder)
    local ok, err = pcall(function()
        local entry = {
            key = "placeables.placeable(0)", runtimeKey = "placeable:0", uniqueId = "gateInsertionFence",
            filename = fenceFilename, sourceType = "map", position = "0.000 -151.000 0.000",
            rotation = "0.00 0.00 0.00", isFence = true
        }
        local gates = MPTFenceCatalog.collectGates(toolkit, entry, true, fenceFilename)
        assertEqual(#gates, 1, "Husbandry gate catalog did not stay on the current design")
        assertTrue(gates[1].currentDesign, "Current-design gate was not marked")
        assertTrue(gates[1].label:find("[" .. MPTLocalization.text("currentFence") .. "]", 1, true) ~= nil, "Gate origin is not visible")
        assertTrue(gates[1].label:find("Test Fence", 1, true) ~= nil, "Gate label omitted the store display name")
        assertTrue(gates[1].label:find("[mpt_gate_catalog_", 1, true) ~= nil, "Gate label omitted the source filename")
        assertEqual(gates[1].imageFilename, storeImageFilename, "Gate catalog did not resolve the compiled DDS store image")
        local basegameResolved = MPTFenceCatalog.resolveStoreItemFilename("$dataS/storeItems.xml", toolkit.gamePath)
        assertTrue(not string.isNilOrWhitespace(basegameResolved), "Basegame StoreItems path could not be resolved from the toolkit game path")
        assertEqual(
            basegameResolved,
            M79Utils.joinPath(toolkit.gamePath, "dataS/storeItems.xml"),
            "Basegame StoreItems path differs from the deterministic game-relative path"
        )
        assertTrue(MPTFenceCatalog.resolveStoreItemFilename("$dataS/storeItems.xml", nil) == nil, "Missing game path was not rejected safely")
        local localizedFenceName = MPTFenceCatalog.resolveBasegameLocalizedName("$l10n_shopItem_fenceEU_10")
        assertTrue(not string.isNilOrWhitespace(localizedFenceName), "Basegame fence localization could not be read")
        assertTrue(localizedFenceName ~= "shopItem_fenceEU_10", "Basegame fence localization returned its technical key")

        local savedGamePath = toolkit.gamePath
        local savedModDescFilename = toolkit.settings.modDescFilename
        local savedModExtractFolder = toolkit.settings.modExtractFolder
        local savedPlaceablesCache = toolkit.placeablesCache
        toolkit.gamePath = ""
        toolkit.settings.modDescFilename = ""
        toolkit.settings.modExtractFolder = ""
        toolkit.placeablesCache = {entry, entry}
        toolkit.resourceCatalog = nil
        local inspect, inspections = MPTFenceDefinition.getCatalogSegmentId, 0
        MPTFenceDefinition.getCatalogSegmentId = function(...)
            inspections = inspections + 1
            return inspect(...)
        end
        local fenceCatalogCallOk, fences = pcall(MPTFenceCatalog.collect, toolkit)
        local gateCallOk, sharedGates = pcall(MPTFenceCatalog.collectGates, toolkit, nil, false, nil)
        MPTFenceDefinition.getCatalogSegmentId = inspect
        toolkit.gamePath = savedGamePath
        toolkit.settings.modDescFilename = savedModDescFilename
        toolkit.settings.modExtractFolder = savedModExtractFolder
        toolkit.placeablesCache = savedPlaceablesCache
        assertTrue(fenceCatalogCallOk, "Fence catalog fixture failed: " .. tostring(fences))
        assertTrue(gateCallOk and #sharedGates == #gates, "Shared scan lost gate entries")
        assertEqual(inspections, 1, "Fence and gate catalogs repeated the same inspection")
        assertEqual(#fences, 1, "Fence catalog did not retain exactly the fixture fence")
        assertEqual(fences[1].defaultSegmentId, "PANEL", "Fence catalog selected the gate instead of the normal segment")
        assertTrue(fences[1].label:find("[" .. MPTLocalization.text("map") .. "] Test Fence", 1, true) ~= nil, "Fence catalog omitted origin or display name")
        assertEqual(fences[1].imageFilename, storeImageFilename, "Fence catalog did not reuse the gate-catalog store image")
        local fenceSelection, fenceSelectionError = MPTPlaceableCreator.buildFenceCatalogSelection(toolkit, fences[1])
        assertTrue(fenceSelection ~= nil, "Fence catalog selection could not be prepared: " .. tostring(fenceSelectionError))
        assertEqual(fenceSelection.absoluteFilename, fenceFilename, "Fence catalog selection lost its resolved XML")
        assertEqual(fenceSelection.gameFilename, fenceFilename, "Fence catalog selection changed the map-compatible XML filename")
        assertEqual(fenceSelection.defaultFenceSegmentId, "PANEL", "Fence catalog selection lost the verified standard segment")

        local endPoint = {
            editable = true, index = 2, beforeSegmentIndex = 1, afterSegmentIndex = nil,
            beforeXmlPosition = "10.000 0.000 0.000"
        }
        local plan, planError = MPTFenceGateEditor.analyze(filename, entry, false, endPoint, gates[1])
        assertTrue(plan ~= nil, "Current gate insertion analysis failed: " .. tostring(planError))
        assertEqual(plan.gateStart, "8.000 0.000 0.000", "Current gate start is wrong")
        assertEqual(plan.gateEnd, "10.000 0.000 0.000", "Current gate end is wrong")
        local inserted, result = MPTFenceGateEditor.execute(toolkit, plan)
        assertTrue(inserted, "Current gate insertion failed: " .. tostring(result))
        assertEqual(result.gateSegmentIndex, 2, "Current gate segment index is wrong")
        assertTrue(fileExists(result.backupFilename), "Current gate backup is missing")
        table.insert(filesToDelete, result.backupFilename)

        local verify = XMLFile.load("mptCurrentGateVerify", filename)
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#end"), "8.000 0.000 0.000", "Panel was not shortened")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(1)#id"), "GATE_2M", "Current gate id is wrong")
        assertEqual(verify:getString("placeables.placeable(1).customData#value"), "unchanged", "Unrelated XML changed")
        verify:delete()

        local gateCache, gateCacheLoaded = MPTPlaceablesCache.load(filename, {modExtractFolder = ""})
        assertTrue(gateCacheLoaded, "Could not reload the inserted gate for segment insertion")
        local gateEntry = gateCache.placeablesCache[1]
        gateEntry.fenceControlPoints = MPTFencePreview.buildControlPoints(gateEntry.fenceSegments, {
            PANEL = {class = "FenceSegment"},
            GATE_2M = {class = "FenceGate"}
        }, gateEntry.runtimeKey, {allowOpenEnds = true, allowGatePoints = true})
        local gateInsertionPoint, adjacentSegmentIndex = MPTFencePreview.findGateInsertionPoint(
            gateEntry.fenceControlPoints,
            2
        )
        assertTrue(gateInsertionPoint ~= nil, "Selected gate did not resolve an adjacent insertion point")
        assertEqual(adjacentSegmentIndex, 1, "Selected end gate did not fall back to its preceding panel")
        local gateSegmentPlan, gateSegmentError = MPTFenceSegmentEditor.analyze(
            filename,
            gateEntry,
            false,
            gateInsertionPoint,
            "insert",
            adjacentSegmentIndex
        )
        assertTrue(gateSegmentPlan ~= nil,
            "Selected gate could not prepare adjacent segment insertion: " .. tostring(gateSegmentError))
        assertEqual(gateSegmentPlan.splitIndex, 1, "Selected gate attempted to split the rigid gate segment")

        local gateDeletePlan, gateDeleteError = MPTFenceSegmentEditor.analyzeDeleteElement(
            filename, entry, false, {2}, "gate"
        )
        assertTrue(gateDeletePlan ~= nil, "Inserted gate delete analysis failed: " .. tostring(gateDeleteError))
        assertEqual(gateDeletePlan.extendIndex, 1, "Inserted gate deletion did not select the shortened panel")
        assertEqual(gateDeletePlan.extendAttribute, "end", "Inserted gate deletion extends the wrong panel side")
        assertEqual(gateDeletePlan.extendValue, "10.000 0.000 0.000", "Inserted gate deletion restores the wrong endpoint")
        local gateDeleted, gateDeleteResult = MPTFenceSegmentEditor.execute(toolkit, gateDeletePlan)
        assertTrue(gateDeleted, "Inserted gate deletion failed: " .. tostring(gateDeleteResult))
        assertEqual(gateDeleteResult.segmentCount, 1, "Inserted gate deletion left a split fence section")
        assertEqual(gateDeleteResult.segments[1]["end"], "10.000 0.000 0.000", "Inserted gate deletion left a gap")
        assertTrue(fileExists(gateDeleteResult.backupFilename), "Inserted gate deletion backup is missing")
        table.insert(filesToDelete, gateDeleteResult.backupFilename)

        verify = XMLFile.load("mptCurrentGateDeleteVerify", filename)
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#start"), "0.000 0.000 0.000", "Gate deletion changed the panel start")
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#end"), "10.000 0.000 0.000", "Gate deletion did not close the shortened panel")
        assertTrue(not verify:hasProperty("placeables.placeable(0).newFence.segment(1)"), "Gate deletion retained an extra segment")
        verify:delete()

        local foreignGate = {
            id = "FOREIGN_GATE", length = 2, currentDesign = false, sourceType = "mod",
            modName = "FS25_ForeignFence", origin = "Mod: FS25_ForeignFence",
            placeableFilename = "$moddir$FS25_ForeignFence/fence.xml"
        }
        local rejected = MPTFenceGateEditor.analyze(filename, entry, true, endPoint, foreignGate)
        assertTrue(rejected == nil, "Husbandry fence accepted a foreign gate")
        local startPoint = {
            editable = true, index = 1, beforeSegmentIndex = nil, afterSegmentIndex = 1,
            afterXmlPosition = "0.000 0.000 0.000"
        }
        local foreignPlan, foreignError = MPTFenceGateEditor.analyze(filename, entry, false, startPoint, foreignGate)
        assertTrue(foreignPlan ~= nil, "Foreign gate insertion analysis failed: " .. tostring(foreignError))
        local foreignInserted, foreignResult = MPTFenceGateEditor.execute(toolkit, foreignPlan)
        assertTrue(foreignInserted, "Foreign gate insertion failed: " .. tostring(foreignResult))
        assertTrue(not string.isNilOrWhitespace(foreignResult.selectedUniqueId), "Foreign gate uniqueId is missing")
        assertTrue(fileExists(foreignResult.backupFilename), "Foreign gate backup is missing")
        table.insert(filesToDelete, foreignResult.backupFilename)

        verify = XMLFile.load("mptForeignGateVerify", filename)
        assertEqual(verify:getString("placeables.placeable(0).newFence.segment(0)#start"), "2.000 0.000 0.000", "Foreign gate did not shorten the current fence")
        assertEqual(verify:getString("placeables.placeable(2)#filename"), "$moddir$FS25_ForeignFence/fence.xml", "Foreign gate source is wrong")
        assertEqual(verify:getString("placeables.placeable(2)#modName"), "FS25_ForeignFence", "Foreign gate modName is wrong")
        assertEqual(verify:getString("placeables.placeable(2).newFence.segment(0)#id"), "FOREIGN_GATE", "Foreign gate id is wrong")
        assertEqual(verify:getString("placeables.placeable(2).newFence.segment(0)#start"), "0.000 0.000 0.000", "Foreign gate start is wrong")
        assertEqual(verify:getString("placeables.placeable(2).newFence.segment(0)#end"), "2.000 0.000 0.000", "Foreign gate end is wrong")
        verify:delete()

        local shortPoint = {
            editable = true, index = 1, beforeSegmentIndex = nil, afterSegmentIndex = 1,
            afterXmlPosition = "2.000 0.000 0.000"
        }
        local tooLarge = {id = "TOO_LARGE", length = 20, currentDesign = true}
        local shortPlan = MPTFenceGateEditor.analyze(filename, entry, false, shortPoint, tooLarge)
        assertTrue(shortPlan == nil, "Gate wider than the selected segment was accepted")
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    toolkit.resourceCatalog = originalFenceCatalogCache
    deleteTestFiles(filesToDelete)
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

local function checkFenceAttributes(points, legacy)
    assertTrue(#points > 0 and #points.series > 0, "Missing fence topology")
    for _, series in ipairs(points.series) do
        assertTrue(series.key ~= nil, "Missing series key")
        assertEqual(getUserAttribute(series.node, "mptFenceSeriesKey"), series.key, "Wrong series key")
        if not legacy then
            assertEqual(getUserAttribute(series.node, "mptFenceExpectedScale"), nil, "Series stores a gate scale")
        end
    end
    for _, point in ipairs(points) do
        local series = points.segmentSeries[point.beforeSegmentIndex or point.afterSegmentIndex]
        assertEqual(point.seriesNode, series.node, "Point lost its series node")
        assertEqual(point.seriesIndex, series.index, "Point lost its series index")
        assertEqual(point.seriesKey, nil, "Point copied a series key")
        if not legacy then
            assertEqual(getUserAttribute(point.node, "mptFenceSeriesKey"), nil, "Point stores a series key")
        end
    end
end

local function checkFenceGateScale(entry)
    local _, gate = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, 3)
    assertTrue(gate ~= nil, "Missing complete gate_003")
    local expected = getUserAttribute(gate, "mptFenceExpectedScale")
    assertEqual(expected, M79Utils.fmtPos(getScale(gate)), "Gate scale was not captured")
    setScale(gate, 2, 3, 4)
    assertEqual(MPTFencePreview.resetGateTilts(entry, false), 1, "Gate scale was not corrected")
    assertEqual(M79Utils.fmtPos(getScale(gate)), expected, "Gate scale reset used the wrong baseline")
end

local function checkFencePreviewReuse(toolkit, entry)
    local wrapper = toolkit.previewNodesByRuntimeKey[entry.runtimeKey]
    assertEqual(getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation"), nil, "Normal fence stores local position")
    assertEqual(getUserAttribute(wrapper, "mptFenceOriginalLocalRotation"), nil, "Normal fence stores local rotation")
    checkFenceAttributes(entry.fenceControlPoints)
    checkFenceGateScale(entry)
    toolkit:refreshPreviewNodeIndex()
    local points = entry.fenceControlPoints
    checkFenceAttributes(points)
    local series = points.segmentSeries[1]
    local key = series.key
    setUserAttribute(points[1].node, "mptFenceSeriesKey", UserAttributeType.STRING, "stale")
    setUserAttribute(series.node, "mptFenceExpectedScale", UserAttributeType.STRING, "2 2 2")
    toolkit:refreshPreviewNodeIndex()
    checkFenceAttributes(entry.fenceControlPoints, true)
    assertEqual(entry.fenceControlPoints.segmentSeries[1].key, key, "Legacy point key changed the section")
    setScale(series.node, 2, 2, 2)
    MPTFencePreview.sanitizeSeriesTransforms(entry, false)
    assertEqual(M79Utils.fmtPos(getScale(series.node)), "1.000 1.000 1.000", "Legacy scale affected the series reset")
    clearSelection()
    local rebuilt, reason = MPTFencePreview.rebuildFromModel(entry, wrapper, entry.resolvedXmlFilename,
        entry.resolvedDefinition, {rebuildControlPoints = true})
    assertTrue(rebuilt, tostring(reason))
    checkFenceAttributes(entry.fenceControlPoints)
    checkFenceGateScale(entry)
    assertEqual(#MPTFencePreview.getPendingXmlPoints(entry, false), 0, "Rebuild generated an XML change")

    local _, oldGate = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, 3)
    addSelection(wrapper)
    addSelection(oldGate)
    assertEqual(getNumSelected(), 2, "Could not set up mixed selection")
    local refreshed, refreshError = MPTFencePreview.rebuildFromModel(entry, wrapper, entry.resolvedXmlFilename,
        entry.resolvedDefinition)
    assertTrue(refreshed, tostring(refreshError))
    assertEqual(getNumSelected(), 1, "Gate rebuild left a stale selection or cleared unrelated nodes")
    assertEqual(getSelection(0), wrapper, "Gate rebuild lost the selected wrapper")
    clearSelection()

    local _, gate = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, 3)
    local updates = 0
    toolkit.ui = {
        refreshFenceNodeReferences = function() updates = updates + 1 end,
        selectFromScenegraph = function() return true end
    }
    toolkit:selectScenegraphNodeFromUI(gate)
    toolkit:updateFencePreviewAfterTransform()
    setScale(gate, 2, 1, 1)
    toolkit:updateFencePreviewAfterTransform()
    for _ = 1, 5 do toolkit:updateFencePreviewAfterTransform() end
    assertEqual(updates, 0, "Automatic refresh ran before six stable frames")
    toolkit:updateFencePreviewAfterTransform()
    assertEqual(updates, 1, "Automatic preview refresh did not run exactly once")
    local _, current = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, 3)
    assertEqual(getSelection(0), current, "Automatic refresh lost the complete gate")
    local point = MPTFencePreview.findControlPointBySegmentSides(entry.fenceControlPoints, 1, nil)
    -- Rebuilding the UI can clear the scene selection after geometry has been replaced.
    toolkit.ui.refreshFenceNodeReferences = function() clearSelection() end
    assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
    local _, rebuiltGate = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, 3)
    assertEqual(getNumSelected(), 1, "Manual preview update cleared gate selection")
    assertEqual(getSelection(0), rebuiltGate, "Manual update lost the rebuilt gate")
    M79Utils.selectAndRefresh(point.node)
    toolkit:updateSelectionFromScenegraph()
    assertEqual(getSelection(0), point.node, "Deferred gate refresh overrode the user selection")
    assertEqual(toolkit.pendingScenegraphSelection, nil, "Stale selection is still queued")
    toolkit.ui = nil
    assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
    assertEqual(#MPTFencePreview.getPendingXmlPoints(entry, false), 0, "Scale correction generated an XML change")
end

local function checkSeriesSelection(toolkit, entry)
    local points = entry.fenceControlPoints
    local selected = points.segmentSeries[2]
    local other = points.segmentSeries[1]
    local function restore(candidates, visible, editable)
        toolkit:selectScenegraphNodeFromUI(selected.node)
        points.series = candidates
        local saved, result = toolkit:saveUnsavedPreviewChanges({movedScenePointCount = 0})
        assertTrue(saved, tostring(result))
        local target = result.fenceEditTarget
        assertEqual(target and target.series, editable, "Wrong edit target after section overlap")
        if visible then
            assertEqual(getSelection(0), visible.node, "Wrong visible section after overlap")
        else
            assertEqual(getSelection(0), selected.node, "Ambiguous overlap selected a different section")
        end
    end
    local original = points.series
    local expanded = {index = other.index, node = other.node, segmentIndices = {2, 3, 4}}
    restore({expanded}, expanded, nil)
    restore({{node = other.node, segmentIndices = {2}}, {node = selected.node, segmentIndices = {3}}}, nil, nil)
    restore({other}, nil, nil)
    restore(original, selected, selected)
end

function MPTTest:testFenceActionAfterAutosort(toolkitClass, scenario, saveAll)
    if MPTPreviewManager.getTemporaryRoot() ~= nil then
        return skip("A temporary preview root already exists; preserving the current previews")
    end
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local directory = getAppDataPath() .. "mpt_fence_action_" .. suffix .. "/"
    local filename = directory .. "placeables.xml"
    local design = "data/placeables/brandless/fences/EU/fence02/fence02.xml"
    if not fileExists(gamePath .. design) then return skip("Base-game fence fixture is unavailable") end
    createFolder(directory)
    local previousSelection = getNumSelected() == 1 and getSelection(0) or nil
    local xmlId
    local ok, err = pcall(function()
        local key = "placeables.placeable(0)"
        xmlId = createXMLFile("mptFenceActionOrderFixture", filename, "placeables")
        assertTrue(xmlId ~= nil and xmlId ~= 0, "Could not create reordered action fixture")
        setXMLString(xmlId, key .. "#filename", "$" .. design)
        setXMLString(xmlId, key .. "#uniqueId", "mptFenceAction" .. suffix)
        setXMLString(xmlId, key .. "#position", "0.000 -151.000 0.000")
        setXMLString(xmlId, key .. "#rotation", "0.00 0.00 0.00")
        local root = M79Utils.getFenceSegmentRoot(key, false)
        for index, startX in ipairs({20, 0}) do
            local segment = string.format("%s(%d)", root, index - 1)
            setXMLString(xmlId, segment .. "#id", "SEGMENT")
            setXMLString(xmlId, segment .. "#start", M79Utils.fmtPos(startX, 68, -200))
            setXMLString(xmlId, segment .. "#end", M79Utils.fmtPos(startX + 8, 68, -200))
        end
        if scenario then
            local third = root .. "(2)"
            setXMLString(xmlId, third .. "#id", scenario == "attributes" and "GATE_4m" or "SEGMENT")
            setXMLString(xmlId, third .. "#start", "8 68 -200")
            setXMLString(xmlId, third .. "#end", "12 68 -200")
        end
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not save reordered action fixture")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil

        local toolkit = toolkitClass.newHeadless()
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = directory
        toolkit.uiErrorPrinter = printWarning
        assertTrue(toolkit:loadPlaceablesCache(), "Could not load reordered action fixture")
        local entry = toolkit.placeablesByRuntimeKey["placeable:0"]
        local loaded, loadError = toolkit:recreateModPlaceableNodeFromConfig(entry)
        assertTrue(loaded, tostring(loadError))
        local points = entry.fenceControlPoints
        local rightEnd = MPTFencePreview.findControlPointBySegmentSides(points, 1, nil)
        local leftSeries = points.segmentSeries[2]
        assertTrue(rightEnd ~= nil and leftSeries ~= nil, "Could not identify the two fixture sections")
        if scenario == "attributes" then
            return checkFencePreviewReuse(toolkit, entry)
        elseif scenario == "coordinates" then
            local writes = 0
            local function fields()
                local group = {}
                for _, key in ipairs({"vector", "x", "y", "z"}) do
                    group[key] = {setValue = function(field, value)
                        field.value = value
                        writes = writes + 1
                    end}
                end
                return group
            end
            local ui = MPTUI.new(toolkit)
            ui.activeToolbarTab = "fence"
            ui.pointFields, ui.gateEndFields = fields(), fields()
            ui:updateFenceCoordinates(rightEnd.node)
            assertEqual(ui.pointFields.vector.value, rightEnd.position, "Wrong model position")
            local initialWrites = writes
            for _ = 1, 100 do ui:updateFenceCoordinates(rightEnd.node) end
            assertEqual(writes, initialWrites, "Unchanged selection rewrote coordinate fields")
            local original = rightEnd.position
            rightEnd.position = "-12.345678901 42.000 0"
            ui:updateFenceCoordinates(rightEnd.node)
            assertEqual(ui.pointFields.x.value, "-12.345678901", "Lost precision")
            assertEqual(ui.pointFields.y.value, "42.000", "Lost trailing zeros")
            assertEqual(ui.pointFields.z.value, "0", "Missing zero")
            rightEnd.position = original
            ui:updateFenceCoordinates(nil)
            assertEqual(ui.pointFields.vector.value, "", "Stale coordinates after deselection")
            assertEqual(ui.gateEndFields.vector.value, "", "Unexpected gate end")
            ui.toolkit = {
                getToolkitSelectionTarget = function() return "stall", nil, nil, 2 end,
                placeablesByRuntimeKey = {stall = {
                    husbandryFenceSegments = {[2] = {start = "1 2 3", ["end"] = "1 2 7.351"}},
                    husbandryFenceControlPoints = {{position = "1 2 7.350"}}
                }}
            }
            ui:updateFenceCoordinates(rightEnd.node)
            assertEqual(ui.pointFields.vector.value, "1 2 3", "Gate start missing")
            assertEqual(ui.gateEndFields.vector.value, "1 2 7.351", "Gate end replaced by adjacent panel")
            return
        elseif scenario == "panel" then
            local endpoint = MPTFencePreview.findControlPointBySegmentSides(points, 3, nil)
            toolkit:selectScenegraphNodeFromUI(endpoint.node)
            toolkit.ui = {refreshFenceNodeReferences = function() end}
            toolkit:updateFencePreviewAfterTransform()
            local x, y, z = getTranslation(endpoint.node)
            setTranslation(endpoint.node, x + 1, y, z)
            for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
            local originalRefresh = _G.refreshPanels
            local refreshed = false
            _G.refreshPanels = function()
                refreshed = true
                setTranslation(endpoint.node, x, y, z)
            end
            local updated, reason = pcall(toolkit.updateSelectionFromScenegraph, toolkit)
            _G.refreshPanels = originalRefresh
            assertTrue(updated, tostring(reason))
            assertTrue(refreshed, "Missing endpoint panel refresh")
            assertTrue(math.abs(getTranslation(endpoint.node) - x - 1) < 0.001,
                "Panel refresh reverted the edited endpoint")
            return
        elseif scenario == "start" then
            local point = MPTFencePreview.findControlPointBySegmentSides(points, nil, 2)
            toolkit:selectScenegraphNodeFromUI(point.node)
            toolkit.ui = {
                refreshFenceNodeReferences = function() end,
                selectFromScenegraph = function() return true end
            }
            toolkit:updateFencePreviewAfterTransform()
            setTranslation(point.node, 0, 0, 1)
            for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
            local pending = toolkit.pendingScenegraphSelection
            assertTrue(pending ~= nil and pending.node == point.node and pending.frames == 1,
                "Reanchored start leaves a stale GE input until the next frame")
            toolkit:updateSelectionFromScenegraph()
            assertEqual(toolkit.pendingScenegraphSelection, nil, "Point refresh was deferred")
            assertTrue(math.abs(getWorldTranslation(point.node) - 1.6) < 0.001, "Wrong preview start")
            toolkit.ui = nil
            if saveAll then
                assertTrue(toolkit:syncAllFromUI(), tostring(toolkit.lastUIStatus))
            else
                assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
            end
            local state, reloaded = MPTPlaceablesCache.load(filename, {})
            assertTrue(reloaded, "Failed to reload moved start")
            local segments = state.placeablesByRuntimeKey["placeable:0"].fenceSegments
            assertTrue(math.abs(M79Utils.parseVec3(segments[1].start) - 1.6) < 0.001, "Wrong saved start")
            assertEqual(M79Utils.parseVec3(segments[1]["end"]), 8, "Moving the start displaced the joint")
            return
        elseif scenario == "series" or scenario == "tiltedSeries" then
            checkSeriesSelection(toolkit, entry)
            toolkit:selectScenegraphNodeFromUI(leftSeries.node)
            local x, y, z = getWorldTranslation(leftSeries.node)
            if scenario == "tiltedSeries" then
                setWorldTranslation(leftSeries.node, x + 0.25, y, z + 0.1)
                local _, yaw = getRotation(leftSeries.node)
                setRotation(leftSeries.node, 0.07, yaw + 0.03, -0.05)
                setScale(leftSeries.node, 1.5, 2, 1.7)
                assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
            else
                setWorldTranslation(leftSeries.node, x + 0.25, y, z)
            end
            assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
            local saved = toolkit.placeablesByUniqueId[entry.uniqueId]
            local section = saved.fenceControlPoints.segmentSeries[1]
            assertEqual(section, saved.fenceControlPoints.segmentSeries[2], "Sorted section split")
            for i, expected in ipairs({8, 4}) do
                local segment = saved.fenceSegments[i]
                local ax, ay, az = M79Utils.parseVec3(segment.start)
                local bx, by, bz = M79Utils.parseVec3(segment["end"])
                assertTrue(math.abs(ay - 60) < 0.001 and math.abs(by - 60) < 0.001, "Saved section did not follow terrain")
                assertTrue(math.abs(math.sqrt((ax-bx)^2 + (az-bz)^2) - expected) < 0.002, "Scale leaked into XML")
            end
            assertEqual(getSelection(0), section.node, "Selected section changed after sorting")
            assertTrue(math.abs(M79Utils.parseVec3(saved.fenceSegments[1].start) - 0.25) < 0.01,
                "Selected section was not saved")
            return
        elseif scenario then
            local joint = scenario == "joint"
            local before, after = joint and 2 or 1, joint and 3 or nil
            local selected = MPTFencePreview.findControlPointBySegmentSides(points, before, after)
            toolkit:selectScenegraphNodeFromUI(selected.node, true)
            local px, py, pz = getWorldTranslation(selected.node)
            setWorldTranslation(selected.node, px + 0.25, py, pz)
            if not saveAll then
                assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
            else
                assertTrue(toolkit:syncAllFromUI(), tostring(toolkit.lastUIStatus))
            end
            local saved = toolkit.placeablesByUniqueId[entry.uniqueId]
            local expected = MPTFencePreview.findControlPointBySegmentSides(saved.fenceControlPoints,
                joint and 1 or 3, joint and 2 or nil)
            assertTrue(expected ~= nil and getNumSelected() == 1, "Missing selection after sorting")
            assertEqual(getSelection(0), expected.node, "Sorting changed the selected segment sides")
            assertTrue(math.abs(getWorldTranslation(expected.node) - px - 0.25) < 0.01, "Selected point lost its move")
            return
        end
        toolkit:selectScenegraphNodeFromUI(leftSeries.node)
        local x, y, z = getWorldTranslation(rightEnd.node)
        setWorldTranslation(rightEnd.node, x + 0.25, y, z)
        assertTrue(toolkit:editSelectedFencePointFromUI("delete"), tostring(toolkit.lastUIStatus))

        local result, loadedResult = MPTPlaceablesCache.load(filename, {})
        assertTrue(loadedResult, "Could not reload fence after automatic sort and deletion")
        local segments = result.placeablesByRuntimeKey["placeable:0"].fenceSegments
        assertEqual(#segments, 1, "Exactly the chosen section should be deleted")
        assertEqual(M79Utils.parseVec3(segments[1].start), 20, "Automatic sorting changed the deletion target")
        local endX = M79Utils.parseVec3(segments[1]["end"])
        assertTrue(math.abs(endX - 28.25) < 0.01, "The pending edit on the retained section was lost")
    end)
    MPTXmlTransaction.closeXml(xmlId)
    clearSelection()
    MPTPreviewManager.clearTemporaryRoot()
    if previousSelection ~= nil and entityExists(previousSelection) then addSelection(previousSelection) end
    deleteTestFolder(directory)
    if not ok then error(err, 0) end
end

local function saveCompetingFenceMerges(toolkit, filename)
    local function move(uid, before, after, offset)
        local points = toolkit.placeablesByUniqueId[uid].fenceControlPoints
        local point = MPTFencePreview.findControlPointBySegmentSides(points, before, after)
        local x, y, z = getWorldTranslation(point.node)
        setWorldTranslation(point.node, x + offset, y, z)
    end
    move("mptMergedSource", 1, nil, 0.35)
    move("mptUnrelatedFence", nil, 1, -0.35)
    local prepare = MPTFencePreview.preparePendingFencePlaceableJoins
    local calls, skipped = 0, 0
    MPTFencePreview.preparePendingFencePlaceableJoins = function(...)
        local plans, ambiguous = prepare(...)
        calls, skipped = calls + 1, skipped + ambiguous
        return plans, ambiguous
    end
    local ok, saved = pcall(toolkit.syncAllFromUI, toolkit)
    MPTFencePreview.preparePendingFencePlaceableJoins = prepare
    assertTrue(ok and saved, tostring(ok and toolkit.lastUIStatus or saved))
    assertEqual(calls, 1, "Save All repeated the cross-placeable search")
    assertEqual(skipped, 2, "Both competing contacts must be rejected")
    local state, loaded = MPTPlaceablesCache.load(filename, {})
    assertTrue(loaded, "Could not reload competing fences")
    local entries = state.placeablesByUniqueId
    assertEqual(#entries.mptRetainedFence.fenceSegments, 2, "The middle fence absorbed a neighbour")
    assertEqual(entries.mptMergedSource.fenceSegments[1]["end"], M79Utils.fmtPos(9.75, 60, -200),
        "The first boundary snapped despite a competing contact")
    assertEqual(entries.mptUnrelatedFence.fenceSegments[1].start, M79Utils.fmtPos(26.25, 60, -200),
        "The last boundary snapped despite a competing contact")
end

local function saveInternalFenceJoin(toolkit, filename, ambiguous)
    local points = toolkit.placeablesByUniqueId.mptInternalFence.fenceControlPoints
    local boundary = MPTFencePreview.findControlPointBySegmentSides(points, 1, nil)
    local x, y, z = getWorldTranslation(boundary.node)
    setWorldTranslation(boundary.node, x + 0.35, y, z)
    assertTrue(toolkit:syncAllFromUI(), tostring(toolkit.lastUIStatus))
    local state, loaded = MPTPlaceablesCache.load(filename, {})
    assertTrue(loaded, "Could not reload internal join fixture")
    local segments = state.placeablesByUniqueId.mptInternalFence.fenceSegments
    assertEqual(#segments, ambiguous and 3 or 2, "Internal join changed the segment count")
    assertEqual(segments[1]["end"], M79Utils.fmtPos(ambiguous and -0.25 or 0, 60, -200),
        "Wrong saved boundary for internal join")
    local updated = toolkit.placeablesByUniqueId.mptInternalFence.fenceControlPoints
    assertEqual(#updated.series, ambiguous and 3 or 1, "Internal join rebuilt the wrong series")
    assertEqual(#MPTFencePreview.getPendingXmlPoints(toolkit.placeablesByUniqueId.mptInternalFence, false), 0,
        "Internal join left pending points")
end

local function saveIndexedMerge(toolkit)
    local points = toolkit.placeablesByUniqueId.mptMergedSource.fenceControlPoints
    local boundary = MPTFencePreview.findControlPointBySegmentSides(points, 1, nil)
    local x, y, z = getWorldTranslation(boundary.node)
    setWorldTranslation(boundary.node, x + 0.35, y, z)
    local otherPoints = toolkit.placeablesByUniqueId.mptSecondSource.fenceControlPoints
    local other = MPTFencePreview.findControlPointBySegmentSides(otherPoints, nil, 1)
    local ox, oy, oz = getWorldTranslation(other.node)
    setWorldTranslation(other.node, ox - 0.35, oy, oz)
    toolkit:selectScenegraphNodeFromUI(boundary.node, true)
    local refresh, calls = toolkit.refreshPreviewNodeIndex, 0
    local iterate, scans = MPTPreviewManager.iteratePreviewNodes, 0
    local remove = MPTPreviewManager.deletePreviewNodesByRuntimeKeys
    MPTPreviewManager.deletePreviewNodesByRuntimeKeys = function(keys)
        MPTPreviewManager.iteratePreviewNodes = function(...)
            scans = scans + 1
            return iterate(...)
        end
        local ok, result = remove(keys)
        MPTPreviewManager.iteratePreviewNodes = iterate
        return ok, result
    end
    toolkit.refreshPreviewNodeIndex = function(...)
        calls = calls + 1
        return refresh(...)
    end
    local ok, saved = pcall(toolkit.syncAllFromUI, toolkit)
    MPTPreviewManager.iteratePreviewNodes = iterate
    MPTPreviewManager.deletePreviewNodesByRuntimeKeys = remove
    assertTrue(ok and saved, tostring(ok and toolkit.lastUIStatus or saved))
    local retained = toolkit.placeablesByUniqueId.mptRetainedFence
    local joint = MPTFencePreview.findControlPointBySegmentSides(retained.fenceControlPoints, 1, 2)
    assertTrue(joint ~= nil and getNumSelected() == 1, "Missing prepended joint selection")
    assertEqual(getSelection(0), joint.node, "Merge did not select the retained joint")
    assertEqual(MPTPreviewManager.getPreviewAttribute(joint.node, "runtimeKey"), retained.runtimeKey,
        "Merge kept the source runtime key")
    assertEqual(scans, 1, "Two merges should delete four previews in a single scan")
    assertEqual(calls, 1, "Merge should reindex surviving previews once")
    assertTrue(toolkit.previewNodesByUniqueId.mptMergedSource == nil, "Removed preview still indexed")
    assertTrue(toolkit.placeablesByUniqueId.mptSecondSource == nil, "Second source remained in XML")
    assertEqual(#toolkit.placeablesByUniqueId.mptRetainedFence.fenceSegments, 3, "Wrong prepended segment count")
    assertEqual(#toolkit.placeablesByUniqueId.mptSecondTarget.fenceSegments, 3, "Wrong appended segment count")
    for _, uid in ipairs({"mptRetainedFence", "mptUnrelatedFence", "mptSecondTarget"}) do
        local entry = toolkit.placeablesByUniqueId[uid]
        assertTrue(entry.sceneNode ~= nil and entityExists(entry.sceneNode), "Missing preview after merge")
        assertEqual(toolkit.previewNodesByUniqueId[uid], entry.sceneNode, "Wrong preview by unique ID")
        assertEqual(toolkit.previewNodesByRuntimeKey[entry.runtimeKey], entry.sceneNode, "Wrong preview by runtime key")
    end
end

local function saveGateMovement(toolkit, filename, sourceId, gateIndex, dx, targetId, expectedIndex, count, saveAll, direct)
    local entry = toolkit.placeablesByUniqueId[sourceId]
    local _, gate = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, gateIndex)
    assertTrue(gate ~= nil, "Missing source gate")
    toolkit:selectScenegraphNodeFromUI(gate)
    local x, y, z = getWorldTranslation(gate)
    setWorldTranslation(gate, x + dx, y, z)
    local adoptionSelectionCount
    local adopt = toolkit.adoptMovedFencePoints
    if direct then
        -- Observe the interval before the XML transaction restores the final gate.
        toolkit.adoptMovedFencePoints = function(self, changes)
            local ok, result = adopt(self, changes)
            adoptionSelectionCount = getNumSelected()
            return ok, result
        end
    elseif sourceId == targetId then
        -- T85 stages the panel change before saving the rebuilt gate.
        assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
        local _, staged = MPTFencePreview.resolveGateSelection(entry.fenceControlPoints, gateIndex)
        assertTrue(staged ~= nil and getNumSelected() == 1, "Missing gate after preview update")
        assertEqual(getSelection(0), staged, "Preview update lost the complete gate")
    end
    if saveAll then
        assertTrue(toolkit:syncAllFromUI(), tostring(toolkit.lastUIStatus))
    else
        assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
    end
    if direct then
        toolkit.adoptMovedFencePoints = adopt
        assertEqual(adoptionSelectionCount, 0, "Deleted gate remained selected during direct save")
    end
    local state, loaded = MPTPlaceablesCache.load(filename, {})
    assertTrue(loaded, "Could not reload gate fixture")
    if sourceId ~= targetId then
        assertEqual(state.placeablesByUniqueId[sourceId], nil, "Merged gate source still exists")
    end
    local segments = state.placeablesByUniqueId[targetId].fenceSegments
    assertEqual(#segments, count, "Wrong segment count after moving gate")
    local segment = segments[expectedIndex]
    assertEqual(segment.id, "GATE_2m", "Missing gate at the expected XML index")
    local width = M79Utils.parseVec3(segment["end"]) - M79Utils.parseVec3(segment.start)
    assertTrue(math.abs(width - 2) < 0.001, "Gate width changed")
    local retained = toolkit.placeablesByUniqueId[targetId]
    local points = retained.fenceControlPoints
    assertEqual(#points.series, 1, "Gate movement split the fence")
    local _, rebuilt = MPTFencePreview.resolveGateSelection(points, expectedIndex)
    assertTrue(rebuilt ~= nil and getNumSelected() == 1, "Missing rebuilt gate selection")
    assertEqual(getSelection(0), rebuilt, "Selection did not follow the complete gate")
    assertEqual(MPTPreviewManager.getPreviewAttribute(rebuilt, "runtimeKey"), retained.runtimeKey,
        "Gate selection kept the wrong runtime key")
    assertEqual(getUserAttribute(rebuilt, "mptFenceExpectedScale"), M79Utils.fmtPos(getScale(rebuilt)),
        "Rebuilt gate lost its scale reference")
end

function MPTTest:testInsertFenceSectionAfterMerge(toolkitClass, gateScenario, saveAll)
    if MPTPreviewManager.getTemporaryRoot() ~= nil then
        return skip("A temporary preview root already exists; preserving the current previews")
    end
    local design = "data/placeables/brandless/fences/EU/fence02/fence02.xml"
    if not fileExists(gamePath .. design) then return skip("Base-game fence fixture is unavailable") end
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local directory = getAppDataPath() .. "mpt_fence_insert_merge_" .. suffix .. "/"
    createFolder(directory)
    local xmlId
    local originalSpawn = MPTPlaceableCreator.getTerrainSpawnPosition
    local ok, err = pcall(function()
        MPTPlaceableCreator.getTerrainSpawnPosition = function() return 70, 68, -200 end
        local scenarios = gateScenario and {gateScenario} or
            {"internal", "ambiguous", "index", "source", "retained", "competing", "reversed"}
        for _, scenario in ipairs(scenarios) do
            local selectedSource = scenario == "source"
            local competing = scenario == "competing" or scenario == "reversed"
            local filename = directory .. scenario .. ".xml"
            local fixtures = {
                {uid = "mptMergedSource", z = -200, x = {0, 9.4}},
                {uid = "mptUnrelatedFence", z = -260, x = {38, 46}},
                {uid = "mptRetainedFence", z = -200, x = {10, 18, 26}}
            }
            local internal = scenario == "internal" or scenario == "ambiguous"
            if scenario == "collapse" or scenario == "direct" then
                fixtures = {{uid = "mptDoubleGate", z = -200, x = {0, 2, 4, 6, 14}, gates = {[1] = true, [3] = true}}}
            elseif scenario == "append" then
                fixtures = {
                    {uid = "mptGateTarget", z = -200, x = {0, 8, 16}},
                    {uid = "mptGateSource", z = -200, x = {16.8, 18.8}, gates = {true}}
                }
            elseif internal then
                fixtures = {{uid = "mptInternalFence", z = -200,
                    x = scenario == "ambiguous" and {-10, -0.6, 8, 16} or {-10, -0.6, 8}}}
            elseif scenario == "index" then
                table.insert(fixtures, 2, {uid = "mptSecondSource", z = -300, x = {16.6, 24}})
                table.insert(fixtures, {uid = "mptSecondTarget", z = -300, x = {0, 8, 16}})
            elseif competing then
                fixtures[2].x, fixtures[2].z = {26.6, 36}, -200
                fixtures[2], fixtures[3] = fixtures[3], fixtures[2]
                if scenario == "reversed" then fixtures[1], fixtures[3] = fixtures[3], fixtures[1] end
            end
            xmlId = createXMLFile("mptFenceInsertMergeFixture", filename, "placeables")
            assertTrue(xmlId ~= nil and xmlId ~= 0, "Could not create fence merge fixture")
            for index, fixture in ipairs(fixtures) do
                local key = string.format("placeables.placeable(%d)", index - 1)
                setXMLString(xmlId, key .. "#filename", "$" .. design)
                setXMLString(xmlId, key .. "#uniqueId", fixture.uid)
                setXMLString(xmlId, key .. "#position", "0.000 -151.000 0.000")
                setXMLString(xmlId, key .. "#rotation", "0.00 0.00 0.00")
                local root = M79Utils.getFenceSegmentRoot(key, false)
                for segmentIndex = 1, #fixture.x - 1 do
                    local key = string.format("%s(%d)", root, segmentIndex - 1)
                    local gate = fixture.gates and fixture.gates[segmentIndex]
                    setXMLString(xmlId, key .. "#id", gate and "GATE_2m" or "SEGMENT")
                    local startX, startZ = fixture.x[segmentIndex], fixture.z
                    if internal and segmentIndex > 1 then
                        startX = 0
                        if segmentIndex == 3 then startZ = startZ + 0.2 end
                    end
                    setXMLString(xmlId, key .. "#start", M79Utils.fmtPos(startX, 68, startZ))
                    setXMLString(xmlId, key .. "#end", M79Utils.fmtPos(fixture.x[segmentIndex + 1], 68, fixture.z))
                end
            end
            assertTrue(saveXMLFile(xmlId) ~= false, "Could not save fence merge fixture")
            MPTXmlTransaction.closeXml(xmlId)
            xmlId = nil

            local toolkit = toolkitClass.newHeadless()
            toolkit.settings.placeablesConfigFilename = filename
            toolkit.settings.backupFolder = directory
            toolkit.uiErrorPrinter = printWarning
            assertTrue(toolkit:loadPlaceablesCache(), "Could not load fence merge fixture")
            for _, fixture in ipairs(fixtures) do
                local loaded, loadError = toolkit:recreateModPlaceableNodeFromConfig(toolkit.placeablesByUniqueId[fixture.uid])
                assertTrue(loaded, tostring(loadError))
            end

            if scenario == "collapse" or scenario == "direct" then
                local direct = scenario == "direct"
                saveGateMovement(toolkit, filename, "mptDoubleGate", 3, -2, "mptDoubleGate", 2, 3, saveAll, direct)
                saveGateMovement(toolkit, filename, "mptDoubleGate", 2, 2, "mptDoubleGate", 3, 4, saveAll, direct)
            elseif scenario == "append" then
                saveGateMovement(toolkit, filename, "mptGateSource", 1, -0.6, "mptGateTarget", 3, 3, saveAll)
            elseif internal then
                saveInternalFenceJoin(toolkit, filename, scenario == "ambiguous")
            elseif scenario == "index" then
                saveIndexedMerge(toolkit)
            elseif competing then
                saveCompetingFenceMerges(toolkit, filename)
            else
                local selectedId = selectedSource and "mptMergedSource" or "mptRetainedFence"
                local entry = toolkit.placeablesByUniqueId[selectedId]
                local points = entry.fenceControlPoints
                local boundary
                if selectedSource then
                    boundary = MPTFencePreview.findControlPointBySegmentSides(points, 1, nil)
                else
                    boundary = MPTFencePreview.findControlPointBySegmentSides(points, nil, 1)
                end
                assertTrue(boundary ~= nil, "Could not find the moved merge boundary")
                toolkit:selectScenegraphNodeFromUI(boundary.node)
                local x, y, z = getWorldTranslation(boundary.node)
                setWorldTranslation(boundary.node, x + (selectedSource and 0.35 or -0.35), y, z)
                assertTrue(toolkit:insertNewFenceSeriesFromUI(), tostring(toolkit.lastUIStatus))

                local state, loaded = MPTPlaceablesCache.load(filename, {})
                assertTrue(loaded, "Could not reload merged fence fixture")
                assertTrue(state.placeablesByUniqueId.mptMergedSource == nil, "The automatic merge did not remove its source")
                local retained = state.placeablesByUniqueId.mptRetainedFence
                assertEqual(#retained.fenceSegments, 4, "New section was not written to the retained fence")
                assertEqual(M79Utils.parseVec3(retained.fenceSegments[4].start), 70, "Wrong new-section coordinates")
                local unrelated = state.placeablesByUniqueId.mptUnrelatedFence.fenceSegments
                assertEqual(#unrelated, 1, "The unrelated fence received a new section")
                assertEqual(M79Utils.parseVec3(unrelated[1].start), 38, "The unrelated fence changed")
                local selected = getNumSelected() == 1 and getSelection(0) or nil
                assertTrue(selected ~= nil, "The newly inserted fence point was not selected")
                assertEqual(MPTPreviewManager.getPreviewAttribute(selected, "runtimeKey"), retained.runtimeKey,
                    "Scenegraph selection did not follow the retained fence")
            end
            clearSelection()
            MPTPreviewManager.clearTemporaryRoot()
        end
    end)
    MPTPlaceableCreator.getTerrainSpawnPosition = originalSpawn
    MPTXmlTransaction.closeXml(xmlId)
    clearSelection()
    MPTPreviewManager.clearTemporaryRoot()
    deleteTestFolder(directory)
    if not ok then error(err, 0) end
end

function MPTTest:testFenceDefinitionCache()
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_fence_cached_class_" .. suffix .. ".xml"
    local panel = "placeable.fence.segment(0)"
    local gate = "placeable.fence.segment(1)"
    local xmlId
    local ok, err = pcall(function()
        xmlId = createXMLFile("mptFenceCacheFixture", filename, "placeable")
        assertTrue(xmlId ~= nil and xmlId ~= 0, "Could not create fence cache fixture")
        setXMLString(xmlId, panel .. "#id", "panel")
        setXMLString(xmlId, panel .. ".panels.panel(0)#node", "namedPanel")
        setXMLFloat(xmlId, panel .. ".panels.panel(0)#length", 4)
        setXMLString(xmlId, gate .. "#id", "gate")
        setXMLString(xmlId, gate .. "#class", "FenceGate")
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not save fence cache fixture")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil

        local segments = {
            {id = "panel", start = "0 0 0", ["end"] = "10 0 0"},
            {id = "gate", start = "0 0 0", ["end"] = "2 0 0"},
            {id = "panel", start = "-2 0 0", ["end"] = "0 0 0"},
            {id = "panel", start = "10 0 0", ["end"] = "12 0 0"}
        }
        local editable = {
            {id = "panel", start = "0 0 0", ["end"] = "1 0 0"},
            {id = "panel", start = "2 0 0", ["end"] = "3 0 0"}
        }
        assertEqual(MPTFencePreview.getSegmentWriteOrder(editable)[1], 1, "Wrong initial coordinate order")
        editable[1].start = "4 0 0"
        assertEqual(MPTFencePreview.getSegmentWriteOrder(editable)[1], 2, "Cached start survived a move")
        editable[1]["end"] = "2 0 0"
        assertEqual(MPTFencePreview.getSegmentWriteOrder(editable)[1], 1, "Cached end blocked a directed link")
        local function order()
            return table.concat(MPTFencePreview.getSegmentWriteOrder(segments, filename), ",")
        end
        assertEqual(order(), "3,1,4,2", "Contained gate interrupted the carrier's directed run")
        xmlId = loadXMLFile("mptFenceCacheChange", filename)
        setXMLString(xmlId, gate .. "#class", "FenceSegment")
        setXMLString(xmlId, panel .. "#id", "changed")
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not change the fixture segment class")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil
        assertEqual(order(), "3,1,4,2", "The cached definition was unexpectedly parsed again")
        assertEqual(MPTFenceCatalog.getDefaultSegmentId(filename), "panel", "Catalog bypassed the snapshot")
        assertEqual(MPTFenceDefinition.getDefaultSegmentInfo(filename).panelLength, 4, "Unmapped panel length lost")
        local first = MPTFenceDefinition.readFenceData(filename, {namedPanel = "1>0"})
        local second = MPTFenceDefinition.readFenceData(filename, {namedPanel = "2>0"})
        assertEqual(first.panel.panels[1].nodePath, "1>0", "First mapping was overwritten")
        assertEqual(second.panel.panels[1].nodePath, "2>0", "Second mapping reused stale geometry")
        MPTFenceDefinition.clearFenceDefinitionCache()
        assertEqual(MPTFenceCatalog.getDefaultSegmentId(filename), "changed", "Catalog retained stale data")
        assertEqual(order(), "3,2,1,4", "Clearing the cache did not load the modified class")
    end)
    MPTXmlTransaction.closeXml(xmlId)
    MPTFenceDefinition.clearFenceDefinitionCache()
    deleteTestFiles({filename})
    if not ok then error(err, 0) end
end

function MPTTest:testFenceXmlOrdering(toolkit)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_fence_order_" .. suffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_fence_order_backups_" .. suffix)
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(backupFolder)
    toolkit.settings.backupFolder = backupFolder
    local xmlId
    local ok, err = pcall(function()
        local normal = "placeables.placeable(0)"
        local stall = "placeables.placeable(1)"
        local untouched = "placeables.placeable(2)"
        xmlId = createXMLFile("mptFenceOrderFixture", filename, "placeables")
        local groups = {}
        for index, placeableKey in ipairs({normal, stall, untouched}) do
            local auxiliary = placeableKey == stall
            local root = placeableKey .. (auxiliary and ".husbandryFence.fence.segment" or ".newFence.segment")
            setXMLString(xmlId, placeableKey .. "#uniqueId", "mptFenceOrder" .. index)
            local coordinates = {{"10 0 0", "5 0 0"}, {"100 0 0", "110 0 0"}, {"15 0 0", "10 0 0"}}
            for segmentIndex, pair in ipairs(coordinates) do
                local key = string.format("%s(%d)", root, segmentIndex - 1)
                setXMLString(xmlId, key .. "#zPayload", "payload" .. segmentIndex)
                setXMLString(xmlId, key .. "#end", pair[2])
                setXMLString(xmlId, key .. "#aPayload", "kept")
                setXMLString(xmlId, key .. "#id", "panel")
                setXMLString(xmlId, key .. "#start", pair[1])
                setXMLString(xmlId, key .. ".custom", "parent text " .. segmentIndex)
                setXMLString(xmlId, key .. ".custom#value", "child" .. segmentIndex)
                setXMLString(xmlId, key .. ".custom.leaf", "leaf text " .. segmentIndex)
                setXMLString(xmlId, key .. ".custom.leaf#unit", "m")
            end
            if placeableKey ~= untouched then
                local entry = {key = placeableKey, uniqueId = "mptFenceOrder" .. index, runtimeKey = "placeable:" .. (index - 1)}
                local segments = {{id = "panel"}, {id = "panel"}, {id = "panel"}}
                if auxiliary then entry.husbandryFenceSegments = segments else entry.fenceSegments = segments end
                groups[index] = {
                    entry = entry, auxiliary = auxiliary,
                    points = {{beforeSegmentIndex = 1, xmlPosition = "5 0 0", position = "4 0 0"}}
                }
            end
        end
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not write unsorted fence fixture")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil
        local originalSave, originalNativeSave = XMLFile.save, saveXMLFile
        local writeCount, inWrapper = 0, false
        XMLFile.save = function(self, ...)
            writeCount = writeCount + 1
            inWrapper = true
            local saved = originalSave(self, ...)
            inWrapper = false
            return saved
        end
        saveXMLFile = function(...)
            if not inWrapper then writeCount = writeCount + 1 end
            return originalNativeSave(...)
        end
        local callOk, saved, transaction = pcall(MPTXmlTransaction.saveChanges, toolkit, filename, {}, groups)
        XMLFile.save, saveXMLFile = originalSave, originalNativeSave
        assertTrue(callOk, tostring(saved))
        assertEqual(writeCount, 1, "Sorting a changed fence must share the transaction's single write")
        assertTrue(saved, tostring(transaction))
        xmlId = loadXMLFile("mptFenceOrderResult", filename)
        for _, root in ipairs({normal .. ".newFence.segment", stall .. ".husbandryFence.fence.segment"}) do
            local sorted = transaction.writeResult.fenceOrder[root]
            assertTrue(sorted.positionChanged, "Fence order should change")
            local first, second, third = root .. "(0)", root .. "(1)", root .. "(2)"
            assertEqual(sorted.newIndexByOld[1], 2, "Selection should map to new position")
            assertEqual(getXMLString(xmlId, first .. "#start"), "15 0 0", "Directed run must start before its connected segment")
            assertEqual(getXMLString(xmlId, second .. "#end"), "4 0 0", "Edited end must survive the reorder")
            assertEqual(getXMLString(xmlId, third .. "#start"), "100 0 0", "Disconnected run must stay separate")
            assertEqual(getXMLString(xmlId, first .. ".custom#value"), "child3", "Unknown XML child must follow the segment")
            assertEqual(getXMLString(xmlId, first .. ".custom"), "parent text 3", "Element text with attributes and children must survive sorting")
            assertEqual(getXMLString(xmlId, first .. ".custom.leaf"), "leaf text 3", "Attributed leaf text must survive sorting")
            setXMLString(xmlId, first .. ".custom.leaf", "tampered text")
            local verified = MPTXmlTransaction.verifyFenceOrder(xmlId, root, sorted)
            assertTrue(not verified, "Post-write verification accepted modified element text")
            assertEqual(getXMLString(xmlId, first .. "#zPayload"), "payload3", "Unknown XML attribute must follow the segment")
            for index, name in ipairs({"id", "start", "end", "aPayload", "zPayload"}) do
                assertEqual(getXMLAttributeName(xmlId, first, index - 1), name, "Segment attribute order")
            end
        end
        assertEqual(getXMLString(xmlId, untouched .. ".newFence.segment(0)#start"), "10 0 0", "An unedited fence must stay untouched")
        assertEqual(getXMLAttributeName(xmlId, untouched .. ".newFence.segment(0)", 0), "zPayload", "Unedited attribute order changed")
        local loop = {
            {start = "2 0 2", ["end"] = "0 0 0"},
            {start = "0 0 0", ["end"] = "2 0 0"},
            {start = "2 0 0", ["end"] = "2 0 2"}
        }
        assertEqual(table.concat(MPTFencePreview.getSegmentWriteOrder(loop), ","), "2,3,1", "Closed runs must start at a stable position")

        for _, axis in ipairs({"x", "z"}) do
            local function position(value)
                if axis == "x" then return string.format("%.3f 0 -0.011", value) end
                return string.format("-0.011 0 %.3f", value)
            end
            local segments = {}
            for index = 1, 1500 do
                segments[index] = {start = position(index + 0.009), ["end"] = position(index - 0.995)}
            end
            local order = MPTFencePreview.getSegmentWriteOrder(segments)
            assertEqual(#order, 1500, "Long fence lost segments on the " .. axis .. " axis")
            for index, sourceIndex in ipairs(order) do
                assertEqual(sourceIndex, 1501 - index, "Directed connections across cells changed on the " .. axis .. " axis")
            end
        end
    end)
    MPTXmlTransaction.closeXml(xmlId)
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles({filename})
    deleteTestFolder(backupFolder)
    if not ok then error(err) end
end

function MPTTest:testAtomicXmlTransaction(toolkit)
    assertTrue(MPTXmlTransaction ~= nil, "MPTXmlTransaction is not loaded")
    local testSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_atomic_transaction_" .. testSuffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_atomic_transaction_backups_" .. testSuffix)
    local originalFilename = toolkit.settings.placeablesConfigFilename
    local originalBackupFolder = toolkit.settings.backupFolder
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptAtomicTransactionFixture", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create atomic transaction fixture")
        for index = 0, 1 do
            local key = string.format("placeables.placeable(%d)", index)
            xmlFile:setString(key .. "#uniqueId", "atomicPlaceable" .. tostring(index + 1))
            xmlFile:setString(key .. "#position", tostring(index) .. " 0 0")
            xmlFile:setString(key .. "#rotation", "0 0 0")
        end
        local fenceKey = "placeables.placeable(2)"
        xmlFile:setString(fenceKey .. "#uniqueId", "atomicFence")
        xmlFile:setString(fenceKey .. "#position", "20 0 0")
        xmlFile:setString(fenceKey .. "#rotation", "0 0 0")
        xmlFile:setString(fenceKey .. ".newFence.segment(0)#id", "atomicSegment")
        xmlFile:setString(fenceKey .. ".newFence.segment(0)#start", "20.000 0.000 0.000")
        xmlFile:setString(fenceKey .. ".newFence.segment(0)#end", "22.000 0.000 0.000")
        local preplacedKey = "placeables.placeable(3)"
        xmlFile:setString(preplacedKey .. "#uniqueId", "atomicPreplaced")
        xmlFile:setBool(preplacedKey .. "#isPreplaced", true)
        xmlFile:setString(preplacedKey .. ".customImage#filename", "$mapdir$/textures/old.dds")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = backupFolder
        local placeableChanges = {
            {
                entry = {key = "placeables.placeable(0)", uniqueId = "atomicPlaceable1", runtimeKey = "placeable:0", position = "0 0 0", rotation = "0 0 0"},
                attrs = {uniqueId = "atomicPlaceable1", position = "1 2 3", rotation = "4 5 6", boughtWithFarmlandOverwrite = false, canBeDeletedOverwrite = false, farmId = -1, displayName = "", nameL10nKey = "", customImageFilename = ""},
                existingOnly = true,
                syncMetadata = true
            },
            {
                entry = {key = "placeables.placeable(1)", uniqueId = "atomicPlaceable2", runtimeKey = "placeable:1", position = "1 0 0", rotation = "0 0 0"},
                attrs = {uniqueId = "atomicPlaceable2", position = "7 8 9", rotation = "10 11 12", boughtWithFarmlandOverwrite = false, canBeDeletedOverwrite = false, farmId = -1, displayName = "", nameL10nKey = "", customImageFilename = ""},
                existingOnly = true,
                syncMetadata = true
            },
            {
                entry = {key = preplacedKey, uniqueId = "atomicPreplaced", runtimeKey = "placeable:3", customImageFilename = "$mapdir$/textures/old.dds"},
                attrs = {uniqueId = "atomicPreplaced", boughtWithFarmlandOverwrite = false, canBeDeletedOverwrite = false, farmId = -1, displayName = "", nameL10nKey = "", customImageFilename = "$mapdir$/textures/new.dds"},
                existingOnly = true,
                syncMetadata = true,
                metadataOnly = true
            }
        }
        local fenceEntry = {
            key = fenceKey,
            uniqueId = "atomicFence",
            runtimeKey = "placeable:2",
            fenceSegments = {{id = "atomicSegment"}}
        }
        local fenceGroups = {{
            entry = fenceEntry,
            auxiliary = false,
            points = {{
                beforeSegmentIndex = 1,
                afterSegmentIndex = nil,
                xmlPosition = "22.000 0.000 0.000",
                position = "23.000 0.000 0.000"
            }}
        }}

        local originalLoad = XMLFile.load
        local originalSave = XMLFile.save
        local documents = {}
        local savedDocument
        local saveCount = 0
        XMLFile.load = function(handleName, path, ...)
            local document = originalLoad(handleName, path, ...)
            if path == filename then table.insert(documents, document) end
            return document
        end
        XMLFile.save = function(self, ...)
            savedDocument = self
            saveCount = saveCount + 1
            return originalSave(self, ...)
        end
        local callOk, saved, transaction = pcall(
            MPTXmlTransaction.saveChanges,
            toolkit,
            filename,
            placeableChanges,
            fenceGroups
        )
        XMLFile.load = originalLoad
        XMLFile.save = originalSave
        if not callOk then error(saved) end
        assertTrue(saved, "Atomic multi-change transaction failed: " .. tostring(transaction))
        assertEqual(#documents, 3, "Expected preflight, revalidation and final verification only")
        assertTrue(savedDocument == documents[2], "The document verified after backup was not reused for writing")
        assertEqual(saveCount, 1, "Atomic transaction saved placeables.xml more than once")
        assertTrue(fileExists(transaction.backupFilename), "Atomic transaction backup is missing")
        assertEqual(transaction.writeResult.transforms, 2, "Atomic transaction transform count is wrong")
        assertEqual(transaction.writeResult.fencePoints, 1, "Atomic transaction fence-point count is wrong")

        local verify = XMLFile.load("mptAtomicTransactionResult", filename)
        assertEqual(verify:getString("placeables.placeable(0)#position"), "1.000 2.000 3.000", "First atomic transform was not saved")
        assertEqual(verify:getString("placeables.placeable(0)#rotation"), "4.00 5.00 6.00", "First atomic rotation was not saved with two decimals")
        assertEqual(verify:getString("placeables.placeable(1)#position"), "7.000 8.000 9.000", "Second atomic transform was not saved")
        assertEqual(verify:getString("placeables.placeable(1)#rotation"), "10.00 11.00 12.00", "Second atomic rotation was not saved with two decimals")
        assertEqual(verify:getString(fenceKey .. ".newFence.segment(0)#end"), "23.000 0.000 0.000", "Atomic fence point was not saved")
        assertEqual(verify:getString(preplacedKey .. ".customImage#filename"), "$mapdir$/textures/new.dds", "Atomic preplaced customImageFilename was not saved")
        assertTrue(not verify:hasProperty(preplacedKey .. "#position") and not verify:hasProperty(preplacedKey .. "#rotation"), "Metadata-only preplaced save created transforms")
        verify:delete()

        local rollbackOk, rollbackError = MPTXmlTransaction.execute(toolkit, {
            filename = filename,
            write = function(_, save)
                local broken = XMLFile.load("mptAtomicRollbackWrite", filename)
                broken:setString("placeables.placeable(0)#position", "999 999 999")
                save(broken)
                broken:delete()
                return true, true
            end,
            verify = function()
                return false, "Synthetic verification failure"
            end
        })
        assertTrue(not rollbackOk, "Failed transaction did not report its verification error")
        assertTrue(hasMessage(rollbackError, "originalRestored"), "Failed transaction did not report rollback")
        verify = XMLFile.load("mptAtomicRollbackResult", filename)
        assertEqual(verify:getString("placeables.placeable(0)#position"), "1.000 2.000 3.000", "Rollback did not restore the atomic transaction result")
        verify:delete()

        local rejected, reason = MPTXmlTransaction.execute(toolkit, {
            filename = filename,
            write = function(_, save)
                local doc = XMLFile.load("mptGuardedWrite", filename)
                doc:setString("placeables#owner", "toolkit")
                save(doc)
                doc:delete()
                return true
            end,
            verify = function()
                local external = XMLFile.load("mptConcurrentWriter", filename)
                external:setString("placeables#owner", "external")
                external:save()
                external:delete()
                return false, "Injected concurrent write"
            end
        })
        local preserved = XMLFile.load("mptCheckConcurrentWrite", filename)
        local owner = preserved:getString("placeables#owner")
        preserved:delete()
        assertTrue(not rejected and hasMessage(reason, "rollbackFailed") and owner == "external",
            "Rollback overwrote a concurrent edit after a verified write")
    end)

    toolkit.settings.placeablesConfigFilename = originalFilename
    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles({filename})
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testPlaceableConversionTransaction(toolkit)
    assertTrue(MPTXmlTransaction ~= nil, "MPTXmlTransaction is not loaded")
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_placeable_conversion_" .. suffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_placeable_conversion_backups_" .. suffix)
    local originalBackupFolder = toolkit.settings.backupFolder
    local originalUniqueId = "placeablefedcba9876543210fedcba9876543210"
    local convertedUniqueId = "preplaced_testReference_0fedcba9876543210fedcba9876543210"
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local fixture = XMLFile.create("mptPlaceableConversionFixture", filename, "placeables")
        assertTrue(fixture ~= nil, "Could not create placeable conversion fixture")
        fixture:setString("placeables.placeable(0)#filename", "$data/placeables/test/test.xml")
        fixture:setString("placeables.placeable(0)#uniqueId", originalUniqueId)
        fixture:setString("placeables.placeable(0)#position", "1.000 2.000 3.000")
        fixture:setString("placeables.placeable(0)#rotation", "0.00 45.00 0.00")
        fixture:setBool("placeables.placeable(0)#boughtWithFarmlandOverwrite", true)
        fixture:setString("placeables.placeable(0)#mptUnknown", "keep-me")
        fixture:setString("placeables.placeable(0).customImage#filename", "icons/test.png")
        fixture:setString("placeables.placeable(0).configuration(0)#id", "color")
        fixture:setInt("placeables.placeable(0).configuration(0)#value", 2)
        fixture:setString("placeables.placeable(0).husbandryFence.fence.segment(0)#id", "stallFence")
        fixture:setString("placeables.placeable(0).husbandryFence.fence.segment(0)#start", "1 2 3")
        fixture:setString("placeables.placeable(0).husbandryFence.fence.segment(0)#end", "4 5 6")
        fixture:setString("placeables.placeable(1)#filename", "maps/test/configured.xml")
        fixture:setString("placeables.placeable(1)#uniqueId", "placeable0123456789abcdef0123456789abcdef")
        fixture:setString("placeables.placeable(1)#position", "4 5 6")
        fixture:setString("placeables.placeable(1)#rotation", "0 0 0")
        fixture:setString("placeables.placeable(1).configuration(0)#id", "color")
        fixture:save()
        fixture:delete()
        markTestSections(filename)
        toolkit.settings.backupFolder = backupFolder
        local beforeState, beforeError = MPTXmlTransaction.readPlaceablesState(filename, "mptConversionBefore")
        assertTrue(beforeState ~= nil, beforeError)
        local entry = {
            index = 0,
            key = "placeables.placeable(0)",
            filename = "$data/placeables/test/test.xml",
            uniqueId = originalUniqueId,
            sourceType = "basegame",
            boughtWithFarmlandOverwrite = true,
            customImageFilename = "icons/test.png",
            customImageElementExists = true
        }
        assertEqual(
            MPTPlaceableCreator.getConvertedUniqueId(entry.uniqueId, "preplaced_testReference"),
            convertedUniqueId,
            "Conversion did not retain the generated identity behind the preplaced prefix"
        )
        local converted, result = MPTXmlTransaction.convertToPreplaced(toolkit, filename, entry, convertedUniqueId)
        assertTrue(converted, result)
        assertTrue(fileExists(result.backupFilename), "Placeable conversion created no XML backup")

        local afterState, afterError = MPTXmlTransaction.readPlaceablesState(filename, "mptConversionAfter")
        assertTrue(afterState ~= nil, afterError)
        assertEqual(#afterState.entries, 2, "Placeable conversion changed the XML entry count")
        assertTrue(afterState.entries[1].isPreplaced, "Converted entry is not preplaced")
        assertEqual(afterState.entries[1].uniqueId, convertedUniqueId, "Converted uniqueId prefix differs")
        assertTrue(afterState.entries[1].filename == nil, "Converted entry retained its source filename")
        assertTrue(afterState.entries[1].position == nil and afterState.entries[1].rotation == nil, "Converted entry retained its XML transform")
        assertTrue(afterState.entries[1].boughtWithFarmlandOverwrite, "Converted metadata attribute was changed")
        assertEqual(afterState.entries[1].customImageFilename, "icons/test.png", "Converted custom image metadata was lost")
        local convertedXml = XMLFile.load("mptVerifyConversionChildren", filename)
        assertTrue(convertedXml ~= nil, "Could not verify converted XML child elements")
        assertEqual(convertedXml:getString("placeables.placeable(0).configuration(0)#id"), "color", "Converted configuration child was removed")
        assertEqual(convertedXml:getInt("placeables.placeable(0).configuration(0)#value"), 2, "Converted configuration value changed")
        assertEqual(convertedXml:getString("placeables.placeable(0).husbandryFence.fence.segment(0)#id"), "stallFence", "Converted husbandry fence was removed")
        assertEqual(convertedXml:getString("placeables.placeable(0).husbandryFence.fence.segment(0)#start"), "1 2 3", "Converted husbandry fence start changed")
        assertEqual(convertedXml:getString("placeables.placeable(0).husbandryFence.fence.segment(0)#end"), "4 5 6", "Converted husbandry fence end changed")
        assertEqual(convertedXml:getString("placeables.placeable(0)#mptUnknown"), "keep-me", "Converted unknown attribute was changed")
        convertedXml:delete()
        assertEqual(afterState.entries[2].snapshot, beforeState.entries[2].snapshot, "Conversion changed an unrelated configured entry")

        local collisionXml = XMLFile.load("mptConversionIdentityCollisionFixture", filename)
        assertTrue(collisionXml ~= nil, "Could not prepare the conversion identity collision fixture")
        collisionXml:setString("placeables.placeable(1)#uniqueId", originalUniqueId)
        collisionXml:save()
        collisionXml:delete()
        local collisionEntry = {
            index = 1,
            key = "placeables.placeable(1)",
            filename = "maps/test/configured.xml",
            uniqueId = originalUniqueId
        }
        local collisionConverted, collisionError = MPTXmlTransaction.convertToPreplaced(
            toolkit,
            filename,
            collisionEntry,
            "preplaced_otherReference_0fedcba9876543210fedcba9876543210"
        )
        assertTrue(not collisionConverted, "Conversion accepted a duplicate generated uniqueId identity")
        assertTrue(
            hasMessage(collisionError, "convertedExists"),
            "Conversion identity collision did not report its cause"
        )
    end)

    toolkit.settings.backupFolder = originalBackupFolder
    deleteTestFiles({filename})
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testAutomaticPlaceablesDetection(toolkit)
    local modDescFilename = toolkit:findMapModDescFilename()
    if string.isNilOrWhitespace(modDescFilename) then
        return skip("No modDesc.xml found for the current scene")
    end

    assertTrue(fileExists(modDescFilename), "Detected modDesc.xml does not exist")
    local definition = toolkit:resolveCurrentMapDefinition()
    assertTrue(definition ~= nil and definition.candidate ~= nil, "Current scene could not be matched to modDesc.maps.map")
    assertTrue(not string.isNilOrWhitespace(definition.candidate.id), "Matched modDesc.maps.map has no map ID")
    local mapId = toolkit:getCurrentMapSettingsIdentity()
    assertEqual(mapId, definition.candidate.id, "Map settings identity does not use modDesc.maps.map#id")
    assertTrue(not string.isNilOrWhitespace(toolkit.settings.placeablesConfigFilename), "No placeables.xml path was configured")
    assertTrue(fileExists(toolkit.settings.placeablesConfigFilename), "Configured placeables.xml does not exist")
end

function MPTTest:testMapSpecificSettings(toolkit, toolkitClass)
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local testRoot = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_map_path_settings_" .. suffix)
    local settingsFilename = testRoot .. "modPlaceableToolkit.xml"
    local originalSettingsPath = toolkitClass.SETTINGS_PATH
    local mapAFilename = "D:/MPT_Test/MapA/maps/map/map.i3d"
    local movedMapAFilename = "E:/Moved_MPT_Test/MapA/maps/map/map.i3d"
    local mapBFilename = "D:/MPT_Test/MapB/maps/map/map.i3d"
    local mapWithoutIdFilename = "D:/MPT_Test/MapWithoutId/maps/map/map.i3d"
    local defaultModFolder = MPTPathResolver.defaultModsFolder()

    local function createSettingsContext(mapId, sceneFilename)
        return setmetatable({
            settings = toolkitClass.defaultMapSettings(),
            mapSettingsProfiles = {},
            settingsSceneFilenameOverride = sceneFilename,
            settingsMapIdOverride = mapId
        }, {__index = toolkitClass})
    end

    local function setMapValues(context, prefix, seed)
        context.settings.modExtractFolder = prefix .. "/extractedMods/"
        context.settings.placeablesConfigFilename = prefix .. "/maps/map/placeables.xml"
        context.settings.backupFolder = prefix .. "/backups/"
        context.settings.lastPlaceableConfig = prefix .. "/browse/"
        context.settings.lastSavegamePlaceablesConfig = prefix .. "/savegame/"
        context.settings.lastModPlaceableConfig = prefix .. "/mods/"
        context.settings.lastPreplacedPlaceableConfig = prefix .. "/preplaced/"
        context.settings.modDescFilename = prefix .. "/modDesc.xml"
        context.settings.autoJump = seed % 2 == 0
        context.settings.autoPanelLength = seed % 2 == 0
        context.settings.autoJumpFencePoints = seed % 3 == 0
        context.settings.showGroups = seed % 2 == 0
        context.settings.showComments = seed % 2 ~= 0
        context.settings.detailView = seed % 2 == 0 and "integrated" or "separate"
        context.settings.toolbarTab = seed % 2 == 0 and "fence" or "advanced"
        context.settings.dialogOffsetX = seed + 1
        context.settings.dialogOffsetY = seed + 2
        context.settings.windowX = seed + 3
        context.settings.windowY = seed + 4
        context.settings.windowWidth = 1100 + seed
        context.settings.windowHeight = 900 + seed
        context.settings.groupWindowX = -900 + seed
        context.settings.groupWindowY = seed + 6
        context.settings.groupWindowWidth = 920 + seed
        context.settings.groupWindowHeight = 640 + seed
    end

    local function assertMapValues(context, prefix, seed, messagePrefix)
        assertEqual(context.settings.modExtractFolder, prefix .. "/extractedMods/", messagePrefix .. " mod folder differs")
        assertEqual(context.settings.placeablesConfigFilename, prefix .. "/maps/map/placeables.xml", messagePrefix .. " placeables config differs")
        assertEqual(context.settings.backupFolder, prefix .. "/backups/", messagePrefix .. " backup folder differs")
        assertEqual(context.settings.lastPlaceableConfig, prefix .. "/browse/", messagePrefix .. " browse directory differs")
        assertEqual(context.settings.lastSavegamePlaceablesConfig, prefix .. "/savegame/", messagePrefix .. " savegame directory differs")
        assertEqual(context.settings.lastModPlaceableConfig, prefix .. "/mods/", messagePrefix .. " mod-placeable directory differs")
        assertEqual(context.settings.lastPreplacedPlaceableConfig, prefix .. "/preplaced/", messagePrefix .. " preplaced directory differs")
        assertEqual(context.settings.modDescFilename, prefix .. "/modDesc.xml", messagePrefix .. " modDesc filename differs")
        assertEqual(context.settings.autoJump, seed % 2 == 0, messagePrefix .. " Jump to differs")
        assertEqual(context.settings.autoPanelLength, seed % 2 == 0)
        assertEqual(context.settings.autoJumpFencePoints, seed % 3 == 0, messagePrefix .. " fence-point Jump to differs")
        assertEqual(context.settings.showGroups, seed % 2 == 0, messagePrefix .. " XML grouping differs")
        assertEqual(context.settings.showComments, seed % 2 ~= 0, messagePrefix .. " XML comment visibility differs")
        assertEqual(context.settings.detailView, seed % 2 == 0 and "integrated" or "separate", messagePrefix .. " detail view differs")
        assertEqual(context.settings.toolbarTab, seed % 2 == 0 and "fence" or "advanced", messagePrefix .. " toolbar tab differs")
        assertEqual(context.settings.dialogOffsetX, seed + 1, messagePrefix .. " dialog X offset differs")
        assertEqual(context.settings.dialogOffsetY, seed + 2, messagePrefix .. " dialog Y offset differs")
        assertEqual(context.settings.windowX, seed + 3, messagePrefix .. " window X differs")
        assertEqual(context.settings.windowY, seed + 4, messagePrefix .. " window Y differs")
        assertEqual(context.settings.windowWidth, 1100 + seed, messagePrefix .. " window width differs")
        assertEqual(context.settings.windowHeight, 900 + seed, messagePrefix .. " window height differs")
        assertEqual(context.settings.groupWindowX, -900 + seed, messagePrefix .. " group X differs")
        assertEqual(context.settings.groupWindowY, seed + 6, messagePrefix .. " group Y differs")
        assertEqual(context.settings.groupWindowWidth, 920 + seed, messagePrefix .. " group width differs")
        assertEqual(context.settings.groupWindowHeight, 640 + seed, messagePrefix .. " group height differs")
    end

    createFolder(testRoot)
    toolkitClass.SETTINGS_PATH = settingsFilename

    local ok, err = pcall(function()
        local legacyXml = XMLFile.create("mptMapPathLegacySettings", settingsFilename, "settings")
        assertTrue(legacyXml ~= nil, "Could not create legacy map-path settings fixture")
        legacyXml:setString("settings.modExtractFolder", "D:/Legacy/extractedMods/")
        legacyXml:setString("settings.backupFolder", "D:/Legacy/backups/")
        legacyXml:setString("settings.lastPlaceableConfig", "D:/Legacy/browse/")
        legacyXml:setBool("settings.autoJump", true)
        legacyXml:setInt("settings.dialog#offsetX", 123)
        legacyXml:setInt("settings.dialog#offsetY", 234)
        legacyXml:setInt("settings.window#x", 345)
        legacyXml:setInt("settings.window#y", 456)
        legacyXml:setInt("settings.window#width", 1200)
        legacyXml:setInt("settings.window#height", 900)
        legacyXml:save()
        legacyXml:delete()

        local mapAContext = createSettingsContext("mapA", mapAFilename)
        mapAContext:loadSettings()
        assertEqual(mapAContext:getCurrentMapDisplayName(), "mapA", "Map display name does not use modDesc map ID")
        assertEqual(mapAContext.settings.modExtractFolder, defaultModFolder, "Legacy global mod folder was migrated unexpectedly")
        assertEqual(mapAContext.settings.backupFolder, "", "Legacy global backup folder was migrated unexpectedly")
        assertEqual(mapAContext.settings.lastPlaceableConfig, "", "Legacy global dialog path was migrated unexpectedly")
        assertTrue(not mapAContext.settings.autoJump, "Legacy global Jump to setting was migrated unexpectedly")
        assertTrue(mapAContext.settings.autoPanelLength)
        assertTrue(mapAContext.settings.autoJumpFencePoints, "Legacy settings disabled fence-point Jump to unexpectedly")
        assertEqual(mapAContext.settings.detailView, "automatic", "Legacy profile did not default to automatic details")
        assertEqual(mapAContext.settings.toolbarTab, "placeables", "Legacy settings did not use the default toolbar tab")
        assertTrue(mapAContext.settings.dialogOffsetX == nil and mapAContext.settings.dialogOffsetY == nil, "Legacy global dialog position was migrated unexpectedly")
        assertEqual(mapAContext.settings.windowX, toolkitClass.DEFAULT_WINDOW_X, "Legacy global window X was migrated unexpectedly")
        assertEqual(mapAContext.settings.windowY, toolkitClass.DEFAULT_WINDOW_Y, "Legacy global window Y was migrated unexpectedly")
        assertEqual(mapAContext.settings.windowWidth, toolkitClass.DEFAULT_WINDOW_WIDTH, "Legacy global window width was migrated unexpectedly")
        assertEqual(mapAContext.settings.windowHeight, toolkitClass.DEFAULT_WINDOW_HEIGHT, "Legacy global window height was migrated unexpectedly")

        -- Load Map B before Map A writes. Its later save must merge the fresh
        -- Map A profile from disk instead of replacing it with this stale list.
        local mapBContext = createSettingsContext("mapB", mapBFilename)
        mapBContext:loadSettings()
        assertEqual(mapBContext.settings.modExtractFolder, defaultModFolder, "New map inherited another map's mod folder")

        setMapValues(mapAContext, "D:/MPT_Test/MapA", 101)
        assertTrue(mapAContext:saveSettings(), "Map settings verification failed")

        local movedMapAContext = createSettingsContext("mapA", movedMapAFilename)
        movedMapAContext:loadSettings()
        assertMapValues(movedMapAContext, "D:/MPT_Test/MapA", 101, "Map A after path change")
        movedMapAContext:saveSettings()

        assertEqual(mapBContext.settings.backupFolder, "", "New map inherited another map's backup folder")
        assertTrue(not mapBContext.settings.autoJump, "New map inherited another map's Jump to setting")
        assertTrue(mapBContext.settings.autoJumpFencePoints, "New map did not use the default fence-point Jump to setting")
        assertEqual(mapBContext.settings.detailView, "automatic", "New map inherited the previous detail view")
        assertEqual(mapBContext.settings.toolbarTab, "placeables", "New map inherited another map's toolbar tab")
        assertTrue(mapBContext.settings.dialogOffsetX == nil and mapBContext.settings.dialogOffsetY == nil, "New map inherited another map's dialog position")
        assertEqual(mapBContext.settings.groupWindowWidth, nil, "New map inherited group dialog geometry")
        assertEqual(mapBContext.settings.windowWidth, toolkitClass.DEFAULT_WINDOW_WIDTH, "New map inherited another map's window width")
        setMapValues(mapBContext, "D:/MPT_Test/MapB", 202)
        mapBContext:saveSettings()

        local reloadedMapAContext = createSettingsContext("mapA", string.lower(movedMapAFilename))
        reloadedMapAContext:loadSettings()
        assertMapValues(reloadedMapAContext, "D:/MPT_Test/MapA", 101, "Map A after switching maps")

        local pathOnlyContext = createSettingsContext("", mapWithoutIdFilename)
        pathOnlyContext:loadSettings()
        assertEqual(pathOnlyContext:getCurrentMapDisplayName(), "map", "Map display-name fallback does not use the scene filename")
        setMapValues(pathOnlyContext, "D:/MPT_Test/MapWithoutId", 303)
        pathOnlyContext:saveSettings()
        local reloadedPathOnlyContext = createSettingsContext("", string.lower(mapWithoutIdFilename))
        reloadedPathOnlyContext:loadSettings()
        assertMapValues(reloadedPathOnlyContext, "D:/MPT_Test/MapWithoutId", 303, "Map without modDesc map ID")

        local verifyXml = XMLFile.load("mptMapPathSettingsVerify", settingsFilename)
        assertTrue(verifyXml ~= nil, "Could not reopen map-path settings fixture")
        local settingsVersion = verifyXml:getInt("settings.maps#version")
        local profileCount = verifyXml:getNumOfElements("settings.maps.map")
        local hasLegacyModFolder = verifyXml:hasProperty("settings.modExtractFolder")
        local hasLegacyDialogPath = verifyXml:hasProperty("settings.lastPlaceableConfig")
        local hasGlobalAutoJump = verifyXml:hasProperty("settings.autoJump")
        local hasGlobalFencePointAutoJump = verifyXml:hasProperty("settings.autoJumpFencePoints")
        local hasGlobalDialogPosition = verifyXml:hasProperty("settings.dialog#offsetX") and verifyXml:hasProperty("settings.dialog#offsetY")
        local hasGlobalWindowGeometry = verifyXml:hasProperty("settings.window#x") and verifyXml:hasProperty("settings.window#width")
        local hasCompactMapDialogPosition = false
        local hasCompactMapWindowGeometry = false
        local hasExpandedMapDialogPosition = false
        local hasExpandedMapWindowGeometry = false
        for _, key in verifyXml:iterator("settings.maps.map") do
            if verifyXml:getString(key .. "#id", "") == "mapA" then
                hasCompactMapDialogPosition = verifyXml:hasProperty(key .. ".dialog#offsetX") and verifyXml:hasProperty(key .. ".dialog#offsetY")
                hasCompactMapWindowGeometry = verifyXml:hasProperty(key .. ".window#x") and verifyXml:hasProperty(key .. ".window#width")
                hasExpandedMapDialogPosition = verifyXml:hasProperty(key .. ".dialogOffsetX") or verifyXml:hasProperty(key .. ".dialogOffsetY")
                hasExpandedMapWindowGeometry = verifyXml:hasProperty(key .. ".windowX") or verifyXml:hasProperty(key .. ".windowWidth")
                break
            end
        end
        verifyXml:delete()
        assertEqual(settingsVersion, toolkitClass.MAP_SETTINGS_VERSION, "Map settings version differs")
        assertEqual(profileCount, 3, "Map settings did not preserve all map profiles")
        assertTrue(not hasLegacyModFolder, "Map-specific mod folder was still written globally")
        assertTrue(not hasLegacyDialogPath, "Map-specific file-dialog path was still written globally")
        assertTrue(not hasGlobalAutoJump, "Map-specific Jump to setting was still written globally")
        assertTrue(not hasGlobalFencePointAutoJump, "Map-specific fence-point Jump to setting was still written globally")
        assertTrue(not hasGlobalDialogPosition, "Map-specific dialog position was still written globally")
        assertTrue(not hasGlobalWindowGeometry, "Map-specific window geometry was still written globally")
        assertTrue(hasCompactMapDialogPosition, "Map-specific dialog position was not written as compact attributes")
        assertTrue(hasCompactMapWindowGeometry, "Map-specific window geometry was not written as compact attributes")
        assertTrue(not hasExpandedMapDialogPosition, "Map-specific dialog position was written as expanded elements")
        assertTrue(not hasExpandedMapWindowGeometry, "Map-specific window geometry was written as expanded elements")

        local peer = createSettingsContext("mapA", movedMapAFilename)
        assertTrue(peer:loadSettings())
        peer.settings.backupFolder = "D:/MPT_Test/UpdatedBackups"
        assertTrue(peer:saveSettings())
        movedMapAContext.settings.windowX = 408
        assertTrue(movedMapAContext:saveSettings())
        movedMapAContext.settings.windowX = 409
        assertTrue(movedMapAContext:saveSettings())
        local shared = createSettingsContext("mapA", movedMapAFilename)
        assertTrue(shared:loadSettings())
        assertEqual(shared.settings.windowX, 409)
        assertEqual(shared.settings.backupFolder, peer.settings.backupFolder, "Window move reverted another editor's folder")

        local foreign = XMLFile.create("mptWrongSettingsRoot", settingsFilename, "other")
        foreign:setString("other#owner", "external")
        foreign:save()
        foreign:delete()
        local saved, errorMessage = mapAContext:saveSettings()
        local untouched = XMLFile.load("mptCheckWrongSettingsRoot", settingsFilename)
        local owner = untouched and untouched:getString("other#owner")
        if untouched then untouched:delete() end
        assertTrue(not saved and errorMessage ~= nil and owner == "external", "Unrecognised settings file was overwritten")
    end)

    toolkitClass.SETTINGS_PATH = originalSettingsPath
    deleteTestFolder(testRoot)
    if not ok then error(err, 0) end
end

function MPTTest:testCurrentCacheMatchesXml(toolkit)
    local filename = toolkit.settings.placeablesConfigFilename
    if string.isNilOrWhitespace(filename) or not fileExists(filename) then
        return skip("No existing placeables.xml configured")
    end

    assertTrue(toolkit:loadPlaceablesCache(), "Toolkit could not reload placeables.xml")

    local xmlFile = XMLFile.load("mptTestCurrentPlaceables", filename)
    assertTrue(xmlFile ~= nil, "Could not open current placeables.xml")
    local xmlEntryCount = xmlFile:getNumOfElements("placeables.placeable")
    xmlFile:delete()

    assertEqual(#toolkit.placeablesCache, xmlEntryCount, "Current cache entry count differs from XML")

    local previousModName = nil
    local seenModNames = {}
    for _, modName in ipairs(toolkit.modNames) do
        assertTrue(not seenModNames[modName], "Mod list contains a duplicate: " .. tostring(modName))
        if previousModName ~= nil then
            assertTrue(previousModName <= modName, "Mod list is not sorted")
        end
        seenModNames[modName] = true
        previousModName = modName
    end
end

function MPTTest:testTemporaryPreviewLifecycle(toolkit)
    if MPTPreviewManager == nil then
        return skip("MPTPreviewManager is not loaded")
    end
    if MPTPreviewManager.getTemporaryRoot() ~= nil then
        return skip("A temporary preview root already exists; refusing to clear user previews")
    end
    local sentinel = createTransformGroup("preplaced_MPT_TestSentinel")
    link(getRootNode(), sentinel)
    setUserAttribute(sentinel, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")
    setUserAttribute(sentinel, "uniqueId", UserAttributeType.STRING, "mptTestPreplacedSentinel")
    local i3dNode = createTransformGroup("MPT_TestPlaceable")
    local embeddedPreview = nil

    local ok, err = pcall(function()
        local preview = MPTPreviewManager.createPreviewNode({
            uniqueId = "mptLifecycleTest",
            runtimeKey = "placeable:2",
            displayName = "Lifecycle Preview",
            sourceType = "mod",
            modName = "FS25_MPT_Test",
            modPlaceableXml = "placeable.xml",
            xmlFilename = "$moddir$FS25_MPT_Test/placeable.xml",
            customImageFilename = "$mapdir$/textures/mptPreviewTest.dds",
            xmlMetadata = {
                customImageFilename = "$mapdir$/textures/mptPreviewTest.dds"
            },
            placeablesXmlIndex = 0
        }, i3dNode)

        assertTrue(preview ~= nil, "Temporary preview was not created")
        assertEqual(getName(preview), MPTPreviewManager.PREVIEW_PREFIX .. "Lifecycle Preview", "Preview does not use the compact toolkit name")
        assertTrue(M79Utils.toBool(getUserAttribute(preview, "mptTemporary")), "Preview is not marked temporary")
        assertTrue(M79Utils.toBool(getUserAttribute(preview, "mptPreviewOnly")), "Preview is not marked preview-only")
        assertEqual(MPTPreviewManager.getPreviewAttribute(preview, "sourceType"), "mod", "Preview source type differs")
        assertEqual(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("customImageFilename", false)), "$mapdir$/textures/mptPreviewTest.dds", "Preview customImage filename differs")
        assertTrue(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("boughtWithFarmlandOverwrite", false)) == nil, "Optional boughtWithFarmlandOverwrite was added without an XML attribute")
        assertTrue(not MPTPlaceableMetadata.differsFromEntry({
            sourceType = "mod",
            xmlMetadata = {
                customImageFilename = "$mapdir$/textures/mptPreviewTest.dds"
            }
        }, preview), "Absent optional metadata was reported as a user change")
        assertTrue(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("canBeDeletedOverwrite", false)) == nil, "Optional canBeDeletedOverwrite was added without an XML attribute")
        assertEqual(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("farmId", false)), -1, "Mod preview has no default farmId user attribute")
        assertEqual(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("displayName", false)), "", "Mod preview has no empty displayName user attribute")
        assertEqual(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("nameL10nKey", false)), "", "Mod preview has no empty nameL10nKey user attribute")
        assertTrue(getUserAttribute(preview, "uniqueId") == nil, "Unprefixed preview identity attribute was retained")
        assertTrue(getUserAttribute(preview, "customImageFilename") == nil, "Unprefixed preview metadata attribute was retained")
        assertEqual(getUserAttribute(preview, "mpt02_uniqueId"), "mptLifecycleTest", "Prefixed preview identity attribute is missing")
        assertEqual(getUserAttribute(preview, "mpt99_modName"), "FS25_MPT_Test", "Prefixed preview source attribute is missing")
        assertEqual(getUserAttribute(preview, "mpt01_customImageFilename"), "$mapdir$/textures/mptPreviewTest.dds", "Prefixed editable metadata attribute is missing")
        MPTPreviewManager.applyPreviewAttributes(preview, {
            sourceType = "mod",
            xmlMetadata = {
                boughtWithFarmlandOverwrite = false,
                boughtWithFarmlandOverwriteExists = true
            }
        })
        assertTrue(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("boughtWithFarmlandOverwrite", false)) ~= nil, "Explicit false boughtWithFarmlandOverwrite was not added to the preview")
        assertTrue(not M79Utils.toBool(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("boughtWithFarmlandOverwrite", false))), "Explicit false boughtWithFarmlandOverwrite was overwritten")
        assertTrue(not MPTPlaceableMetadata.differsFromEntry({
            sourceType = "mod",
            xmlMetadata = {
                boughtWithFarmlandOverwrite = false,
                boughtWithFarmlandOverwriteExists = true
            }
        }, preview), "Explicit false boughtWithFarmlandOverwrite differs from the matching XML value")
        assertTrue(MPTPlaceableMetadata.differsFromEntry({sourceType = "mod", xmlMetadata = {}}, preview), "Explicit false boughtWithFarmlandOverwrite did not differ from an absent XML attribute")
        setUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("boughtWithFarmlandOverwrite", false), UserAttributeType.BOOLEAN, true)
        assertTrue(MPTPlaceableMetadata.differsFromEntry({
            sourceType = "mod",
            xmlMetadata = {
                boughtWithFarmlandOverwrite = false,
                boughtWithFarmlandOverwriteExists = true
            }
        }, preview), "Changed existing boughtWithFarmlandOverwrite was not detected")
        MPTPreviewManager.applyPreviewAttributes(preview, {
            sourceType = "mod",
            xmlMetadata = {
                canBeDeletedOverwrite = false,
                canBeDeletedOverwriteExists = true
            }
        })
        assertTrue(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("boughtWithFarmlandOverwrite", false)) == nil, "Absent boughtWithFarmlandOverwrite remained in the preview")
        assertTrue(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("canBeDeletedOverwrite", false)) ~= nil, "Explicit false canBeDeletedOverwrite was not added to the preview")
        assertTrue(not M79Utils.toBool(getUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("canBeDeletedOverwrite", false))), "Explicit false canBeDeletedOverwrite changed value in the preview")
        assertTrue(MPTPlaceableMetadata.differsFromEntry({sourceType = "mod", xmlMetadata = {}}, preview), "Explicit false canBeDeletedOverwrite did not differ from an absent XML attribute")
        setUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("canBeDeletedOverwrite", false), UserAttributeType.BOOLEAN, true)
        assertTrue(MPTPlaceableMetadata.differsFromEntry({
            sourceType = "mod",
            xmlMetadata = {
                canBeDeletedOverwrite = false,
                canBeDeletedOverwriteExists = true
            }
        }, preview), "Changed existing canBeDeletedOverwrite was not detected")
        removeUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("canBeDeletedOverwrite", false))
        setUserAttribute(preview, MPTPlaceableMetadata.getScenegraphUserAttributeName("displayName", false), UserAttributeType.STRING, "Changed")
        assertTrue(MPTPlaceableMetadata.differsFromEntry({sourceType = "mod", xmlMetadata = {}}, preview), "Changed metadata was not detected")

        local root = MPTPreviewManager.getTemporaryRoot()
        assertTrue(root ~= nil, "Temporary root was not created")
        assertTrue(M79Utils.toBool(getUserAttribute(root, "mptTemporary")), "Temporary root is not marked")
        local modsGroup = getChild(root, "Mods")
        assertTrue(modsGroup ~= nil and modsGroup ~= 0, "Mods source group is missing")
        local modGroup = getChild(modsGroup, "FS25_MPT_Test")
        assertTrue(modGroup ~= nil and modGroup ~= 0, "Per-mod source group is missing")
        assertEqual(getParent(preview), modGroup, "Preview is linked below the wrong group")

        local deletedI3dNode = createTransformGroup("MPT_DeletedPreviewPlaceable")
        local deletedPreview = MPTPreviewManager.createPreviewNode({
            uniqueId = "mptDeletedLifecycleTest",
            runtimeKey = "placeable:1",
            displayName = "Deleted Lifecycle Preview",
            sourceType = "mod",
            modName = "FS25_MPT_Test",
            xmlFilename = "$moddir$FS25_MPT_Test/deleted.xml"
        }, deletedI3dNode)
        assertTrue(deletedPreview ~= nil, "Deletion test preview was not created")
        setWorldTranslation(preview, 12.345, 6.789, -4.321)
        local previewDeleted, deletedPreviewCount = MPTPreviewManager.deletePreviewNodesByRuntimeKey("placeable:1")
        assertTrue(previewDeleted, "Selected preview could not be deleted without clearing the temporary root")
        assertEqual(deletedPreviewCount, 1, "Targeted preview deletion removed the wrong number of nodes")
        assertTrue(not entityExists(deletedPreview), "Targeted preview remained in the Scenegraph")
        assertTrue(entityExists(preview), "Targeted deletion removed an unrelated changed preview")
        local px, py, pz = getWorldTranslation(preview)
        assertTrue(math.abs(px - 12.345) < 0.0001 and math.abs(py - 6.789) < 0.0001 and math.abs(pz + 4.321) < 0.0001, "Targeted deletion changed an unrelated preview transform")
        local fenceRuntimeChild = createTransformGroup("MPT_LifecycleFencePoint")
        link(preview, fenceRuntimeChild)
        MPTPreviewManager.setPreviewAttribute(fenceRuntimeChild, "runtimeKey", "placeable:2")
        local ambiguous = MPTPreviewManager.remapPreviewRuntimeKeys({
            mptLifecycleTest = {runtimeKey = "placeable:1", index = 1, status = {duplicateUniqueId = true}}
        })
        assertEqual(ambiguous, 0, "Duplicate ID reassigned a different preview")
        assertEqual(MPTPreviewManager.getPreviewAttribute(preview, "runtimeKey"), "placeable:2")
        local owner = {runtimeKey = "placeable:1", index = 1, uniqueId = "mptLifecycleTest", status = {},
            filename = "$moddir$FS25_MPT_Test/placeable.xml", sourceType = "mod", modName = "FS25_MPT_Test", hasHusbandryFence = true}
        local remapped = MPTPreviewManager.remapPreviewRuntimeKeys({
            mptLifecycleTest = owner
        })
        assertEqual(remapped, 1, "Surviving preview runtime key was not remapped after an XML index shift")
        assertEqual(MPTPreviewManager.getPreviewAttribute(preview, "runtimeKey"), "placeable:1", "Surviving preview retained its stale runtime key")
        assertEqual(MPTPreviewManager.getPreviewAttribute(preview, "placeablesXmlIndex"), 1, "Surviving preview retained its stale XML index")
        assertEqual(MPTPreviewManager.getPreviewAttribute(fenceRuntimeChild, "runtimeKey"), "placeable:1",
            "Surviving fence-preview child retained its stale runtime key")
        removeUserAttribute(preview, "mpt02_runtimeKey")

        local auxiliaryPreview = createTransformGroup("mptPreview_Lifecycle Husbandry Fence")
        link(preview, auxiliaryPreview)
        MPTPreviewManager.applyPreviewAttributes(auxiliaryPreview, {
            runtimeKey = "placeable:1:husbandryFence",
            xmlFilename = owner.filename,
            sourceType = owner.sourceType,
            metadataEditable = false
        })
        setUserAttribute(auxiliaryPreview, "mptFencePreview", UserAttributeType.BOOLEAN, true)
        setUserAttribute(auxiliaryPreview, "mptAuxiliaryPreview", UserAttributeType.BOOLEAN, true)
        local auxiliaryFencePoint = createTransformGroup("MPT_LifecycleHusbandryFencePoint")
        link(auxiliaryPreview, auxiliaryFencePoint)
        MPTPreviewManager.setPreviewAttribute(auxiliaryFencePoint, "runtimeKey", "placeable:1:husbandryFence")
        owner.runtimeKey, owner.index = "placeable:4", 4
        local nestedRemapped = MPTPreviewManager.remapPreviewRuntimeKeys({
            mptLifecycleTest = owner
        })
        assertEqual(nestedRemapped, 2, "Nested husbandry-fence runtime keys were not remapped with their owner")
        assertEqual(MPTPreviewManager.getPreviewAttribute(fenceRuntimeChild, "runtimeKey"), "placeable:4",
            "Fence-preview child was not remapped with its owner a second time")
        assertEqual(MPTPreviewManager.getPreviewAttribute(auxiliaryFencePoint, "runtimeKey"), "placeable:4:husbandryFence",
            "Nested husbandry-fence control point was not remapped with its owner")

        local index = setmetatable({placeablesByUniqueId = {mptLifecycleTest = owner}, placeablesCache = {owner},
            placeablesByRuntimeKey = {[owner.runtimeKey] = owner}}, {__index = toolkit})
        index:refreshPreviewNodeIndex()
        assertEqual(index.previewNodesByUniqueId.mptLifecycleTest, preview, "Preview index was not updated")
        assertEqual(index.previewNodesByRuntimeKey["placeable:4:husbandryFence"], auxiliaryPreview, "Nested husbandry-fence preview was not indexed")

        local originalDialogShow = MPTDialog.showYesNo
        local pendingDialogCallback = nil
        local completionSuccess = nil
        local completionResult = nil
        local clearStatus = nil
        local confirmationOk, confirmationError = pcall(function()
            MPTDialog.showYesNo = function(_, _, callback)
                pendingDialogCallback = callback
            end
            local confirmationToolkit = {
                ui = nil,
                previewNodesByUniqueId = {},
                previewNodesByRuntimeKey = {},
                collectUnsavedPreviewChanges = function()
                    return {transforms = {}, metadata = {}, fencePointChangeCount = 0}
                end,
                loadPlaceablesCache = function()
                    return true
                end,
                setUIStatusSilent = function(_, message)
                    clearStatus = message
                end
            }
            local immediateResult, removedCount = toolkit.clearTemporaryPreviewNodes(
                confirmationToolkit,
                true,
                function(success, result)
                    completionSuccess = success
                    completionResult = result
                end
            )
            assertTrue(immediateResult, "Clear without unsaved changes did not complete immediately")
            assertEqual(removedCount, 2, "Immediate clear returned the wrong removed count")
            assertTrue(pendingDialogCallback == nil, "Clear without unsaved changes opened a confirmation dialog")
            assertTrue(completionSuccess, "Immediate clear did not report success through completion callback")
            assertEqual(completionResult, 2, "Immediate clear callback returned the wrong removed count")
            assertEqual(clearStatus, MPTLocalization.text("cleared", "count", 2), "Immediate clear status was not shown")
        end)
        MPTDialog.showYesNo = originalDialogShow
        if not confirmationOk then error(confirmationError, 0) end

        assertTrue(MPTPreviewManager.getTemporaryRoot() == nil, "Temporary root still exists after clear")
        assertTrue(entityExists(sentinel), "Clear removed a real preplaced sentinel")

        embeddedPreview = createTransformGroup("mptPreview_EmbeddedLifecycle Husbandry Fence")
        link(sentinel, embeddedPreview)
        MPTPreviewManager.applyPreviewAttributes(embeddedPreview, {
            runtimeKey = "mptTest:embeddedLifecycle:husbandryFence",
            sourceType = "basegame",
            metadataEditable = false
        })
        setUserAttribute(embeddedPreview, "mptAuxiliaryPreview", UserAttributeType.BOOLEAN, true)
        if type(excludeFromSave) == "function" then excludeFromSave(embeddedPreview, true) end
        assertTrue(MPTPreviewManager.getTemporaryRoot() == nil, "Embedded-preview fixture unexpectedly created a temporary root")

        local clearToolkit = {
            ui = nil,
            previewNodesByUniqueId = {},
            previewNodesByRuntimeKey = {},
            collectUnsavedPreviewChanges = function()
                return {transforms = {}, metadata = {}, fencePointChangeCount = 0}
            end,
            loadPlaceablesCache = function()
                return true
            end,
            setUIStatusSilent = function()
            end
        }
        local callerCleared = toolkit.clearTemporaryPreviewNodes(clearToolkit, false)
        assertTrue(callerCleared, "Clear caller rejected an embedded preview without a temporary root")
        assertTrue(not entityExists(embeddedPreview), "Clear caller left an embedded preview without a temporary root")
        assertTrue(entityExists(sentinel), "Embedded-preview clear removed the real parent")
    end)

    local remainingRoot = MPTPreviewManager.getTemporaryRoot()
    if remainingRoot ~= nil then
        MPTPreviewManager.clearTemporaryRoot()
    elseif entityExists(i3dNode) then
        delete(i3dNode)
    end
    if embeddedPreview ~= nil and entityExists(embeddedPreview) then
        delete(embeddedPreview)
    end
    if entityExists(sentinel) then
        delete(sentinel)
    end
    toolkit:refreshPreviewNodeIndex()

    if not ok then
        error(err, 0)
    end
end

local function createTestXml(filename, rootName, writer)
    if fileExists(filename) then
        deleteFile(filename)
    end
    local xmlFile = XMLFile.create("mptResolverTestXml", filename, rootName)
    assertTrue(xmlFile ~= nil, "Could not create test XML: " .. tostring(filename))
    if writer ~= nil then
        writer(xmlFile)
    end
    xmlFile:save()
    xmlFile:delete()
end

function MPTTest:testPathResolutionStrategies()
    if MPTPathResolver == nil then
        return skip("MPTPathResolver is not loaded")
    end

    local base = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_path_resolver_test")
    local mapRoot = base .. "mapRoot/"
    local extractRoot = base .. "extract/"
    local modName = "FS25_MPT_PathTest"
    local modRoot = extractRoot .. modName .. "/"
    local modDescFilename = modRoot .. "modDesc.xml"
    createFolder(base)
    createFolder(mapRoot)
    createFolder(extractRoot)
    createFolder(modRoot)

    local absoluteFile = base .. "absolute.xml"
    local mapFile = mapRoot .. "mapPlaceable.xml"
    local modFile = modRoot .. "modPlaceable.xml"
    local modProductionDirectory = modRoot .. "production/test/"
    local modDefinitionFile = modProductionDirectory .. "testPlaceable.xml"
    local modI3dFile = modProductionDirectory .. "testPlaceable.i3d"
    local relativeFile = base .. "relative.xml"
    local modDataDirectory = modRoot .. "data/"
    local mapDataDirectory = mapRoot .. "data/"
    local modDataFile = modDataDirectory .. "modLocal.i3d"
    local mapDataFile = mapDataDirectory .. "mapLocal.i3d"
    createFolder(modDataDirectory)
    createFolder(mapDataDirectory)
    createFolder(modRoot .. "production")
    createFolder(modProductionDirectory)
    local files = {
        absoluteFile,
        mapFile,
        modFile,
        modDefinitionFile,
        modI3dFile,
        relativeFile,
        modDescFilename,
        modDataFile,
        mapDataFile
    }
    for _, filename in ipairs(files) do
        if filename ~= modDescFilename and filename ~= modDefinitionFile then
            createTestXml(filename, "placeable")
        end
    end
    createTestXml(modDefinitionFile, "placeable", function(xmlFile)
        xmlFile:setString("placeable.base.filename", "production/test/testPlaceable.i3d")
    end)
    createTestXml(modDescFilename, "modDesc", function(xmlFile)
        xmlFile:setString("modDesc.title.de", "MPT Testmod")
        xmlFile:setString("modDesc.title.en", "MPT Test Mod")
    end)

    local originalModDirectory = g_modNameToDirectory ~= nil and g_modNameToDirectory[modName] or nil
    g_modNameToDirectory = g_modNameToDirectory or {}
    g_modNameToDirectory[modName] = modRoot

    local ok, err = pcall(function()
        local context = {
            gamePath = gamePath,
            mapRoot = mapRoot,
            modExtractFolder = extractRoot,
            relativeBaseDirectory = base,
            sourceType = "map"
        }

        local resolvedAbsolute = MPTPathResolver.resolveFile(absoluteFile, context)
        assertEqual(resolvedAbsolute, M79Utils.normalizeSlashes(absoluteFile), "Absolute path resolution failed")

        local resolvedMap = MPTPathResolver.resolveFile("$mapdir$/mapPlaceable.xml", context)
        assertEqual(resolvedMap, M79Utils.normalizeSlashes(mapFile), "$mapdir$ resolution failed")

        local resolvedMod = MPTPathResolver.resolveFile("$moddir$" .. modName .. "/modPlaceable.xml", context)
        assertEqual(resolvedMod, M79Utils.normalizeSlashes(modFile), "$moddir$ resolution failed")
        local foreignContext = {modName = modName, modRoot = modRoot, modExtractFolder = extractRoot}
        local foreignName = "$moddir$FS25_MPTMissingSource/modPlaceable.xml"
        assertTrue(MPTPathResolver.resolveFile(foreignName, foreignContext) == nil, "Foreign mod reused a local file")
        assertTrue(MPTPathResolver.resolvePlaceableXml({filename = foreignName}, foreignContext) == nil,
            "Changing source reused the previous root")
        assertTrue(foreignContext.modRoot == nil, "Stale mod root survived a source change")
        local modTitle, resolvedModDesc = MPTPathResolver.resolveModDescTitleFromSource(resolvedMod)
        assertEqual(modTitle, "MPT Testmod", "German modDesc title was not resolved")
        assertEqual(resolvedModDesc, M79Utils.normalizeSlashes(modDescFilename), "Unexpected modDesc title source")

        local modSceneEntry = MPTPathResolver.createEntryForSourceFilename(
            {sourceType = "map"},
            "$moddir$" .. modName .. "/production/test/testPlaceable.xml"
        )
        assertEqual(modSceneEntry.sourceType, "mod", "Scenegraph $moddir$ source type was not corrected")
        assertEqual(modSceneEntry.modName, modName, "Scenegraph $moddir$ mod name was not extracted")
        local modSceneContext = {
            gamePath = gamePath,
            mapRoot = mapRoot,
            modExtractFolder = extractRoot,
            sourceType = "map"
        }
        local resolvedModDefinition = MPTPathResolver.resolvePlaceableXml(modSceneEntry, modSceneContext)
        assertEqual(resolvedModDefinition, M79Utils.normalizeSlashes(modDefinitionFile), "Scenegraph $moddir$ XML resolution failed")
        local batch = {}
        local modDefinition, modDefinitionError = MPTPathResolver.resolvePlaceableDefinition(resolvedModDefinition, modSceneContext, nil, batch)
        assertTrue(modDefinition ~= nil, "Scenegraph $moddir$ definition failed: " .. tostring(modDefinitionError))
        assertEqual(modDefinition.i3dFilename, M79Utils.normalizeSlashes(modI3dFile), "Mod-root-relative I3D path was duplicated")

        modDefinition.i3dMappings.mptTest = "modified"
        local repeated = MPTPathResolver.resolvePlaceableDefinition(resolvedModDefinition, modSceneContext, nil, batch)
        assertTrue(next(batch) ~= nil and repeated.i3dMappings.mptTest == nil, "Batch shared mutable entry data")
        local resolvedData = MPTPathResolver.resolveFile("$dataS/scripts/std.lua", context)
        assertEqual(resolvedData, M79Utils.normalizeSlashes(gamePath .. "dataS/scripts/std.lua"), "$dataS resolution failed")

        local resolvedMapData = MPTPathResolver.resolveFile("data/mapLocal.i3d", context)
        assertEqual(resolvedMapData, M79Utils.normalizeSlashes(mapDataFile), "Map-local data/ resolution failed")
        local resolvedModData = MPTPathResolver.resolveFile("data/modLocal.i3d", {
            gamePath = gamePath,
            modName = modName,
            modRoot = modRoot,
            sourceType = "mod"
        })
        assertEqual(resolvedModData, M79Utils.normalizeSlashes(modDataFile), "Mod-local data/ resolution failed")

        local basegameContext = {gamePath = gamePath, sourceType = "basegame"}
        local basegameSceneEntry = MPTPathResolver.createEntryForSourceFilename(
            {sourceType = "map"},
            "data/placeables/brandless/manureHeap/manureHeapExtension.xml"
        )
        assertEqual(basegameSceneEntry.sourceType, "basegame", "Scenegraph data/ source type was not corrected")
        local resolvedGameRelative = MPTPathResolver.resolveFile("data/placeables/brandless/manureHeap/manureHeapExtension.xml", basegameContext)
        assertEqual(resolvedGameRelative, M79Utils.normalizeSlashes(gamePath .. "data/placeables/brandless/manureHeap/manureHeapExtension.xml"), "data/ game path resolution failed")
        local manureDefinition, manureError = MPTPathResolver.resolvePlaceableDefinition(resolvedGameRelative, {
            gamePath = gamePath,
            sourceType = "basegame"
        })
        assertTrue(manureDefinition ~= nil, "manureHeapExtension definition failed: " .. tostring(manureError))
        assertTrue(not string.isNilOrWhitespace(manureDefinition.i3dFilename), "manureHeapExtension I3D path is empty")

        local riceFieldXml = M79Utils.normalizeSlashes(gamePath .. "data/placeables/brandless/riceField/riceField.xml")
        local riceFieldDefinition, riceFieldError = MPTPathResolver.resolvePlaceableDefinition(riceFieldXml, {
            gamePath = gamePath,
            sourceType = "basegame"
        })
        assertTrue(riceFieldDefinition ~= nil, "RiceField definition failed: " .. tostring(riceFieldError))
        assertTrue(riceFieldDefinition.riceFieldPump ~= nil, "RiceField pump definition is missing")
        assertTrue(not string.isNilOrWhitespace(riceFieldDefinition.riceFieldPump.filename), "RiceField pump path is empty")
        assertTrue(fileExists(riceFieldDefinition.riceFieldPump.filename), "RiceField pump I3D was not resolved")

        local resolvedRelative = MPTPathResolver.resolveFile("relative.xml", context)
        assertEqual(resolvedRelative, M79Utils.normalizeSlashes(relativeFile), "Relative path resolution failed")

        local missing, candidates, diagnostic = MPTPathResolver.resolveFile("missing.xml", context)
        assertTrue(missing == nil, "Missing file unexpectedly resolved")
        assertTrue(#candidates > 0, "Missing file returned no candidates")
        assertTrue(hasMessage(diagnostic, "pathNotFound"), "Missing file diagnostic is incomplete")
    end)

    if originalModDirectory == nil then
        g_modNameToDirectory[modName] = nil
    else
        g_modNameToDirectory[modName] = originalModDirectory
    end
    deleteTestFiles(files)
    deleteTestFolder(base)

    if not ok then
        error(err, 0)
    end
end

function MPTTest:testParentPlaceableResolution()
    if MPTPathResolver == nil then
        return skip("MPTPathResolver is not loaded")
    end

    local base = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_parent_resolver_test")
    createFolder(base)
    local i3dFilename = base .. "parent.i3d"
    local parentPartFilename = base .. "parentPart.i3d"
    local childPartFilename = base .. "childPart.i3d"
    local fenceI3dFilename = base .. "husbandryFence.i3d"
    local fenceFilename = base .. "husbandryFence.xml"
    local parentFilename = base .. "parent.xml"
    local childFilename = base .. "child.xml"
    local cycleAFilename = base .. "cycleA.xml"
    local cycleBFilename = base .. "cycleB.xml"
    local files = {i3dFilename, parentPartFilename, childPartFilename, fenceI3dFilename, fenceFilename, parentFilename, childFilename, cycleAFilename, cycleBFilename}

    createTestXml(i3dFilename, "i3D")
    createTestXml(parentPartFilename, "i3D")
    createTestXml(childPartFilename, "i3D")
    createTestXml(fenceI3dFilename, "i3D")
    createTestXml(fenceFilename, "placeable", function(xmlFile)
        xmlFile:setString("placeable.base.filename", "husbandryFence.i3d")
    end)
    createTestXml(parentFilename, "placeable", function(xmlFile)
        xmlFile:setString("placeable.base.filename", "parent.i3d")
        xmlFile:setString("placeable.dynamicallyLoadedParts.dynamicallyLoadedPart(0)#filename", "parentPart.i3d")
        xmlFile:setString("placeable.husbandry.fence#xmlFilename", "husbandryFence.xml")
        xmlFile:setString("placeable.husbandry.fence.sections.section(0)#segmentId", "testPanel")
        xmlFile:setBool("placeable.husbandry.fence.sections.section(0)#customizable", true)
        xmlFile:setString("placeable.husbandry.fence.sections.section(0).node(0)#node", "fenceStart")
        xmlFile:setString("placeable.husbandry.fence.sections.section(0).node(1)#node", "fenceEnd")
    end)
    createTestXml(childFilename, "placeable", function(xmlFile)
        xmlFile:setString("placeable.parentFile#xmlFilename", "parent.xml")
        xmlFile:setString("placeable.parentFile.attributes.set(0)#path", "placeable.deletedNodes.deletedNode(0)#node")
        xmlFile:setString("placeable.parentFile.attributes.set(0)#value", "nodeToDelete")
        xmlFile:setString("placeable.i3dMappings.i3dMapping(0)#id", "nodeToDelete")
        xmlFile:setString("placeable.i3dMappings.i3dMapping(0)#node", "0>0")
        xmlFile:setString("placeable.dynamicallyLoadedParts.dynamicallyLoadedPart(0)#filename", "childPart.i3d")
    end)
    createTestXml(cycleAFilename, "placeable", function(xmlFile)
        xmlFile:setString("placeable.parentFile#xmlFilename", "cycleB.xml")
    end)
    createTestXml(cycleBFilename, "placeable", function(xmlFile)
        xmlFile:setString("placeable.parentFile#xmlFilename", "cycleA.xml")
    end)

    local deleteRoot = nil
    local ok, err = pcall(function()
        local context = {gamePath = gamePath, mapRoot = base, sourceType = "map"}
        local definition, resolveError = MPTPathResolver.resolvePlaceableDefinition(childFilename, context)
        assertTrue(definition ~= nil, resolveError)
        assertEqual(definition.i3dFilename, M79Utils.normalizeSlashes(i3dFilename), "Child did not inherit parent I3D")
        assertEqual(#definition.deletedNodes, 1, "Child deletedNodes were not inherited")
        assertEqual(definition.deletedNodes[1], "nodeToDelete", "Unexpected deletedNodes reference")
        assertEqual(definition.i3dMappings.nodeToDelete, "0>0", "Child i3dMapping was not resolved")
        assertEqual(#definition.inheritanceChain, 2, "Unexpected parent inheritance depth")
        assertEqual(#definition.dynamicallyLoadedParts, 2, "Dynamically loaded parts were not inherited")
        assertEqual(definition.dynamicallyLoadedParts[1].filename, M79Utils.normalizeSlashes(parentPartFilename), "Parent dynamically loaded part was not resolved")
        assertEqual(definition.dynamicallyLoadedParts[2].filename, M79Utils.normalizeSlashes(childPartFilename), "Child dynamically loaded part was not resolved")
        assertEqual(definition.dynamicallyLoadedParts[1].index, 0, "Parent dynamically loaded part index differs")
        assertEqual(definition.dynamicallyLoadedParts[2].index, 1, "Child dynamically loaded part index was not normalized")
        assertTrue(definition.husbandryFence ~= nil, "Child did not inherit the parent husbandry fence")
        assertEqual(definition.husbandryFence.rawFilename, "husbandryFence.xml", "Inherited husbandry fence filename differs")
        assertEqual(#definition.husbandryFence.sections, 1, "Inherited husbandry fence section count differs")
        assertEqual(definition.husbandryFence.sections[1].segmentId, "testPanel", "Inherited husbandry fence segment id differs")
        assertTrue(definition.husbandryFence.sections[1].customizable, "Inherited customizable husbandry fence flag was lost")
        assertEqual(#definition.husbandryFence.sections[1].nodes, 2, "Inherited husbandry fence node count differs")

        local fenceDefinition, resolvedFenceFilename, fenceError, fenceConfiguration = MPTPathResolver.resolveHusbandryFence(
            childFilename,
            context
        )
        assertTrue(fenceDefinition ~= nil, "Inherited husbandry fence XML was not resolved: " .. tostring(fenceError))
        assertEqual(resolvedFenceFilename, M79Utils.normalizeSlashes(fenceFilename), "Inherited husbandry fence path differs")
        assertTrue(fenceConfiguration == definition.husbandryFence
                or fenceConfiguration.rawFilename == definition.husbandryFence.rawFilename,
            "Resolved husbandry fence configuration differs from the inherited definition")

        local cycleDefinition, cycleError = MPTPathResolver.resolvePlaceableDefinition(cycleAFilename, context)
        assertTrue(cycleDefinition == nil, "Parent cycle unexpectedly resolved")
        assertTrue(hasMessage(cycleError, "parentCycle"), "Parent cycle diagnostic is missing")

        deleteRoot = createTransformGroup("MPT_DeletedNodesRoot")
        local childNode = createTransformGroup("MPT_NodeToDelete")
        link(deleteRoot, childNode)
        local warnings = MPTPathResolver.applyDeletedNodes(deleteRoot, definition.deletedNodes, definition.i3dMappings)
        assertEqual(#warnings, 0, "Valid deletedNodes path produced a warning")
        assertTrue(not entityExists(childNode), "deletedNodes did not remove the target node")
    end)

    if deleteRoot ~= nil and entityExists(deleteRoot) then
        delete(deleteRoot)
    end
    deleteTestFiles(files)
    deleteTestFolder(base)

    if not ok then
        error(err, 0)
    end
end

function MPTTest:testDynamicallyLoadedPartPreview()
    if MPTPathResolver == nil or MPTPreviewManager == nil then
        return skip("Dynamically loaded part support is not loaded")
    end

    local xmlFilename = M79Utils.normalizeSlashes(gamePath .. "data/placeables/mapEU/brandless/buildings/farmBuildings/farmBuilding01/farmBuilding01Preplaced.xml")
    if not fileExists(xmlFilename) then
        return skip("Basegame dynamicallyLoadedParts fixture is unavailable")
    end

    local definition, resolveError = MPTPathResolver.resolvePlaceableDefinition(xmlFilename, {
        gamePath = gamePath,
        sourceType = "basegame"
    })
    assertTrue(definition ~= nil, "Dynamically loaded part fixture could not be resolved: " .. tostring(resolveError))
    assertEqual(#definition.dynamicallyLoadedParts, 4, "Unexpected dynamically loaded part count")
    for index, part in ipairs(definition.dynamicallyLoadedParts) do
        assertEqual(part.index, index - 1, "Dynamically loaded part index differs")
        assertTrue(not string.isNilOrWhitespace(part.filename), "Dynamically loaded part path was not resolved")
    end

    local i3dRef, failedReason = createI3DReference(definition.i3dFilename, true)
    assertTrue(i3dRef ~= nil and i3dRef ~= 0 and failedReason == LoadI3DFailedReason.NONE, "Base I3D for dynamically loaded part test could not be loaded")

    local root = createTransformGroup("MPT_DynamicallyLoadedPartTest")
    local placeableGroup = createTransformGroup("placeable")
    link(root, placeableGroup)
    link(placeableGroup, i3dRef)

    local additionalRoots = {}
    local ok, err = pcall(function()
        local summary = MPTPreviewManager.loadDynamicallyLoadedParts(root, definition, xmlFilename)
        assertEqual(summary.loaded, 2, "Static dynamically loaded parts were not loaded")
        assertEqual(summary.filtered, 2, "Effect I3Ds were not filtered")
        assertEqual(summary.failed, 0, "A dynamically loaded part failed")

        local group = getChild(root, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
        assertTrue(group ~= nil and group ~= 0, "dynamicallyLoadedPart group is missing")
        assertTrue(M79Utils.toBool(getUserAttribute(group, "mptTemporary")), "dynamicallyLoadedPart group is not temporary")
        assertTrue(M79Utils.toBool(getUserAttribute(group, "mptDynamicallyLoadedParts")), "dynamicallyLoadedPart group marker is missing")
        assertEqual(getNumOfChildren(group), 2, "dynamicallyLoadedPart group child count differs")

        local repeated = MPTPreviewManager.loadDynamicallyLoadedParts(root, definition, xmlFilename)
        assertEqual(repeated.loaded, 0, "Repeated dynamically loaded part load created duplicates")
        assertEqual(repeated.alreadyLoaded, 2, "Repeated dynamically loaded parts were not recognized")
        assertEqual(repeated.filtered, 2, "Repeated effect filtering differs")
        assertEqual(getNumOfChildren(group), 2, "Repeated load changed dynamicallyLoadedPart group")

        local validPart = {}
        for key, value in pairs(definition.dynamicallyLoadedParts[1]) do
            validPart[key] = value
        end
        validPart.index = 5
        local continuation = MPTPreviewManager.loadDynamicallyLoadedParts(root, {
            xmlFilename = xmlFilename,
            i3dMappings = definition.i3dMappings,
            dynamicallyLoadedParts = {
                {
                    index = 4,
                    rawFilename = "missingDynamicPart.i3d",
                    resolveError = "Expected test resolution failure"
                },
                validPart
            }
        }, xmlFilename)
        assertEqual(continuation.loaded, 1, "A failed dynamically loaded part blocked the next entry")
        assertEqual(continuation.failed, 1, "Failed dynamically loaded part was not reported")
        assertEqual(getNumOfChildren(group), 3, "Continuation test produced an unexpected group child count")

        local grainGateXml = M79Utils.normalizeSlashes(gamePath .. "data/placeables/mapEU/sellingPoints/farmersMarket/farmersMarket.xml")
        assertTrue(fileExists(grainGateXml), "Grain gate dynamicallyLoadedParts fixture is unavailable")
        local grainGateDefinition, grainGateResolveError = MPTPathResolver.resolvePlaceableDefinition(grainGateXml, {
            gamePath = gamePath,
            sourceType = "basegame"
        })
        assertTrue(grainGateDefinition ~= nil, "Grain gate fixture could not be resolved: " .. tostring(grainGateResolveError))

        local grainGateI3D, grainGateFailedReason = createI3DReference(grainGateDefinition.i3dFilename, true)
        assertTrue(grainGateI3D ~= nil and grainGateI3D ~= 0 and grainGateFailedReason == LoadI3DFailedReason.NONE, "Grain gate base I3D could not be loaded")
        local grainGateRoot = createTransformGroup("MPT_GrainGateDynamicPartTest")
        table.insert(additionalRoots, grainGateRoot)
        local grainGatePlaceable = createTransformGroup("placeable")
        link(grainGateRoot, grainGatePlaceable)
        link(grainGatePlaceable, grainGateI3D)

        local grainGateSummary = MPTPreviewManager.loadDynamicallyLoadedParts(grainGateRoot, grainGateDefinition, grainGateXml)
        assertEqual(grainGateSummary.loaded, 2, "Grain gate dynamically loaded parts were not loaded")
        assertEqual(grainGateSummary.failed, 0, "A grain gate dynamically loaded part failed")

        local grainGateGroup = getChild(grainGateRoot, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
        assertTrue(grainGateGroup ~= nil and grainGateGroup ~= 0, "Grain gate dynamicallyLoadedPart group is missing")
        local grainGateHolder
        for childIndex = 0, getNumOfChildren(grainGateGroup) - 1 do
            local candidate = getChildAt(grainGateGroup, childIndex)
            if getUserAttribute(candidate, "mptDynamicPartIndex") == 1 then
                grainGateHolder = candidate
                break
            end
        end
        assertTrue(grainGateHolder ~= nil, "Grain gate dynamically loaded part holder is missing")
        local grainGateNode = getChildAt(grainGateHolder, 0)
        assertEqual(getName(grainGateNode), "grainGate", "Grain gate root node was not linked")

        local grainGateLinkNode = MPTPathResolver.resolveI3DNode(grainGateI3D, "sellingStationLinkNode", grainGateDefinition.i3dMappings)
        local directionX, directionY, directionZ = localDirectionToLocal(grainGateNode, grainGateLinkNode, 0, 0, 1)
        assertTrue(math.abs(directionX) < 0.000001 and math.abs(directionY) < 0.000001 and math.abs(directionZ - 1) < 0.000001, "Grain gate rotation differs from sellingStationLinkNode")

        local function assertRootLinkedFactory(relativeXmlFilename, wrapperRotationX, wrapperRotationY, wrapperRotationZ, expectedPropsX, expectedPropsZ)
            local factoryXml = M79Utils.normalizeSlashes(gamePath .. relativeXmlFilename)
            assertTrue(fileExists(factoryXml), "Root-linked factory fixture is unavailable: " .. relativeXmlFilename)
            local factoryDefinition, factoryResolveError = MPTPathResolver.resolvePlaceableDefinition(factoryXml, {
                gamePath = gamePath,
                sourceType = "basegame"
            })
            assertTrue(factoryDefinition ~= nil, "Root-linked factory fixture could not be resolved: " .. tostring(factoryResolveError))

            local factoryI3D, factoryFailedReason = createI3DReference(factoryDefinition.i3dFilename, true)
            assertTrue(factoryI3D ~= nil and factoryI3D ~= 0 and factoryFailedReason == LoadI3DFailedReason.NONE, "Root-linked factory I3D could not be loaded")
            local factoryRoot = createTransformGroup("MPT_RootLinkedDynamicPartTest")
            table.insert(additionalRoots, factoryRoot)
            setRotation(factoryRoot, math.rad(wrapperRotationX), math.rad(wrapperRotationY), math.rad(wrapperRotationZ))
            local factoryPlaceable = createTransformGroup("placeable")
            link(factoryRoot, factoryPlaceable)
            link(factoryPlaceable, factoryI3D)

            local factorySummary = MPTPreviewManager.loadDynamicallyLoadedParts(factoryRoot, factoryDefinition, factoryXml)
            assertEqual(factorySummary.loaded, 2, "Root-linked factory dynamically loaded parts were not loaded")
            assertEqual(factorySummary.filtered, #factoryDefinition.dynamicallyLoadedParts - 2, "Root-linked factory effect I3Ds were not filtered")
            assertEqual(factorySummary.failed, 0, "Root-linked factory dynamically loaded part failed")

            local factoryGroup = getChild(factoryRoot, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
            assertTrue(factoryGroup ~= nil and factoryGroup ~= 0, "Root-linked factory dynamicallyLoadedPart group is missing")

            local function findFactoryPart(partIndex)
                for childIndex = 0, getNumOfChildren(factoryGroup) - 1 do
                    local candidate = getChildAt(factoryGroup, childIndex)
                    if getUserAttribute(candidate, "mptDynamicPartIndex") == partIndex then
                        return getChildAt(candidate, 0)
                    end
                end
                return nil
            end

            local grainGateNode = findFactoryPart(0)
            assertTrue(grainGateNode ~= nil, "Root-linked factory grainGate is missing")
            local grainRotationX, grainRotationY, grainRotationZ = getRotation(grainGateNode)
            assertTrue(math.abs(grainRotationX) < 0.000001 and math.abs(grainRotationY - math.pi * 0.5) < 0.000001 and math.abs(grainRotationZ) < 0.000001, "Root-linked factory grainGate XML rotation was not converted from degrees")

            local propsNode = findFactoryPart(1)
            assertTrue(propsNode ~= nil, "Root-linked factory props are missing")
            local propsLinkNode = MPTPathResolver.resolveI3DNode(factoryI3D, factoryDefinition.dynamicallyLoadedParts[2].linkNode, factoryDefinition.i3dMappings)
            local propsDirectionX, propsDirectionY, propsDirectionZ = localDirectionToLocal(propsNode, propsLinkNode, 0, 0, 1)
            assertTrue(math.abs(propsDirectionX) < 0.000001 and math.abs(propsDirectionY) < 0.000001 and math.abs(propsDirectionZ - 1) < 0.000001, "Root-linked factory props rotation differs from its linkNode")
            local propsX, propsY, propsZ = localToLocal(propsNode, propsLinkNode, 0, 0, 0)
            assertTrue(math.abs(propsX - expectedPropsX) < 0.0001 and math.abs(propsY) < 0.0001 and math.abs(propsZ - expectedPropsZ) < 0.0001, "Root-linked factory props position differs from its linkNode")
        end

        assertRootLinkedFactory("data/placeables/mapEU/preservedFoodFactory/preservedFoodFactory.xml", -180, 0, -180, 17.865437, -38.260948)
        assertRootLinkedFactory("data/placeables/mapEU/potatoProcessingPlant/potatoProcessingPlant.xml", 0, 45, 0, 0, 0)
    end)

    for _, additionalRoot in ipairs(additionalRoots) do
        if entityExists(additionalRoot) then
            local additionalGroup = getChild(additionalRoot, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
            if additionalGroup ~= nil and additionalGroup ~= 0 and type(excludeFromSave) == "function" then
                excludeFromSave(additionalGroup, false)
            end
            delete(additionalRoot)
        end
    end
    local group = getChild(root, MPTPreviewManager.DYNAMIC_PARTS_GROUP_NAME)
    if group ~= nil and group ~= 0 and type(excludeFromSave) == "function" then
        excludeFromSave(group, false)
    end
    if entityExists(root) then
        delete(root)
    end
    if not ok then
        error(err, 0)
    end
end

function MPTTest:testPlaceableOrder()
    local dir = getAppDataPath() .. "mpt_order_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999)
    assertTrue(not folderExists(dir), "Order fixture in use")
    createFolder(dir)
    local path = dir .. "/placeables.xml"
    local nativeCopy, backups, reloads = _G.copyFile, 0, 0
    local owner = {
        settings = {placeablesConfigFilename = path, backupFolder = dir},
        getBackupFolder = ModPlaceableToolkit.getBackupFolder,
        hasPendingGroupChanges = ModPlaceableToolkit.hasPendingGroupChanges,
        collectUnsavedPreviewChanges = function() return {} end,
        createPlaceablesXmlBackup = function(self, file)
            backups = backups + 1
            return ModPlaceableToolkit.createPlaceablesXmlBackup(self, file)
        end
    }
    local function write(xml)
        local out = assert(io.open(path, "w"))
        out:write(xml)
        out:close()
    end
    local function load()
        local doc = assert(MPTPlaceableGroups.boundaries(path))
        owner.placeableLayoutXml = doc.xml
        owner.placeablesCache = MPTXmlTransaction.readPlaceablesState(path, "mptOrder").entries
        return doc
    end
    function owner:reloadFromUI(options)
        reloads = reloads + 1
        local doc = load()
        assertEqual(doc.xml, options.expectedXml)
        self.orderReloadRequired = nil
        return true
    end
    local function begin()
        local draft, reason = MPTPlaceableGroups.beginEdit(owner, "order")
        assertTrue(draft, tostring(reason))
        return draft
    end
    local function reject(draft, code)
        local ok, err = draft:save()
        assertTrue(not ok and hasMessage(err, code), tostring(err))
    end
    local ok, err = pcall(function()
        local id = assert(loadXMLFileFromMemory("mptOrder", [[<placeables extra="9">
            <!-- g:Hof --><!-- same --><placeable uniqueId="same"><custom><!-- inner --></custom></placeable>
            <placeable uniqueId="same" x="2"/><!-- same --><!-- g:Empty --><!-- g:Hof -->
            <placeable x="3"/><!-- g: --><!-- tail -->
        </placeables>]]))
        local original = saveXMLFileToMemory(id)
        delete(id)
        write(original)
        load()
        local d = begin()
        assertTrue(not d:move("marker:1", "down"))
        assertTrue(not d:move("comment:1", "up"))
        assertTrue(not d:move("placeable:0", "section", 1))
        assertTrue(not d:move("placeable:0", "section", 99))
        assertTrue(not d:move("unknown", "last"))
        assertTrue(d:move("placeable:1", "first"))
        assertTrue(not d:reset().changed)
        assertTrue(d:move("comment:2", "first"))
        assertTrue(not d:move("comment:2", "last").changed)
        local saved, result = d:save()
        assertTrue(saved and result.unchanged and backups == 0)
        d = begin()
        local preview = d:move("comment:2", "section", 2)
        assertEqual(preview.rows[4].section, 2)
        assertEqual(preview.rows[4].originalPosition, 4)
        assertEqual(preview.indices[1], 1)
        local atStart = d:move("comment:2", "section", 0)
        assertEqual(atStart.rows[1].position, 1)
        assertEqual(atStart.rows[1].originalPosition, 4)
        saved, result = d:save()
        assertTrue(saved and not result.reloadError, tostring(result))
        assertEqual(result.keys["comment:2"], "comment:1")
        assertEqual(owner.placeableNodes[1].text, " same ")
        assertEqual(reloads, 0)
        assertEqual(backups, 1)
        reject(d, "groupStale")
        write(original)
        load()
        d = begin()
        -- Exercise the same guarded writer with the second of two identical
        -- comments. Invalid edits must not leak into a later valid draft.
        local text = "  Ä & <\nZwei\t "
        for _, bad in ipairs({"", " \n", "--", "x-", "  g:Test", "g:", "\1", "x\0y",
            "\194\160", "\226\128\131", "\237\160\128", "\239\191\190", "\192\128", "\244\144\128\128", "a\r\nb"}) do
            assertTrue(not d:comment("edit", "comment:2", bad), "Unsafe comment accepted")
        end
        assertTrue(not d:comment("delete", "placeable:0"))
        assertTrue(not d:comment("before", "marker:1", text))
        assertTrue(not d:comment("append", nil, text, 99))
        assertTrue(not d:preview().changed)
        assertTrue(d:comment("edit", "comment:2", text))
        assertTrue(not d:comment("edit", "comment:2", " same ").changed)
        local inserted = d:comment("append", nil, text, 2)
        local key = inserted.focus
        assertEqual(inserted.rows[5].section, 2)
        assertTrue(d:move(key, "section", 1))
        assertTrue(d:move(key, "up"))
        assertTrue(not d:comment("delete", key).changed)
        assertTrue(not d:move(key, "first"))
        assertTrue(not d:comment("after", key, "bad"))
        assertTrue(d:comment("restore", key).changed)
        assertTrue(not d:reset().changed)
        assertTrue(d:comment("before", "placeable:0", text))
        assertTrue(d:comment("after", "placeable:0", "after"))
        local deleted = d:comment("delete", "comment:1")
        assertEqual(deleted.rows[1].targetKey, "comment:1")
        assertTrue(not deleted.rows[2].canMoveUp)
        assertTrue(not d:move("comment:1", "section", 2))
        assertTrue(d:comment("restore", "comment:1"))
        assertTrue(not d:reset().changed)
        assertEqual(backups, 1)
        local changed = d:comment("edit", "comment:2", text)
        assertEqual(changed.rows[4].originalText, " same ")
        changed.rows[4].text = "tamper"
        local removed = d:comment("delete", "comment:3")
        assertTrue(removed.rows[#removed.rows].targetKey == nil)
        local added = d:comment("append", nil, "empty", 2)
        assertTrue(d:comment("after", added.focus, "extra"))
        local count = backups
        local applied, detail = d:save()
        assertTrue(applied, tostring(detail))
        assertEqual(backups, count + 1)
        assertEqual(reloads, 0)
        local verified = load()
        assertEqual(verified.nodes[2].text, " same ")
        assertEqual(verified.nodes[5].text, text)
        assertEqual(verified.nodes[7].text, "empty")
        assertEqual(verified.nodes[8].text, "extra")
        assertTrue(not verified.xml:find("tail", 1, true))
        assertTrue(verified.xml:find("inner", 1, true) ~= nil)
        write('<placeables version="2"/>\n')
        local empty = load().xml
        write(empty)
        d = begin()
        assertTrue(d:comment("append", nil, text, 0))
        assertTrue(d:save())
        assertEqual(load().nodes[1].text, text)
        d = begin()
        assertTrue(d:comment("delete", "comment:1"))
        assertTrue(d:save())
        assertEqual(load().xml, empty)
        write(original)
        load()
        d = begin()
        assertTrue(d:comment("edit", "comment:2", text))
        assertTrue(d:move("placeable:0", "down"))
        assertTrue(d:move("placeable:0", "section", 3))
        assertTrue(d:move("comment:1", "section", 2))
        preview = d:move("placeable:0", "up")
        assertEqual(preview.indices[0], 1)
        assertEqual(preview.indices[1], 0)
        assertEqual(preview.indices[2], 2)
        preview.rows[1].text, preview.indices[0] = "tamper", 99
        assertEqual(MPTPlaceableGroups.boundaries(path).xml, original)
        owner.detailPending = true
        reject(d, "groupPending")
        owner.detailPending = nil
        assertEqual(backups, count + 3)
        local external = original:gsub("inner", "outside")
        write(external)
        reject(d, "groupStale")
        write(original)
        local backup = owner.createPlaceablesXmlBackup
        owner.createPlaceablesXmlBackup = function(self, file)
            local name = backup(self, file)
            write(external)
            return name
        end
        reject(d, "groupStale")
        assertEqual(MPTPlaceableGroups.boundaries(path).xml, external)
        owner.createPlaceablesXmlBackup = backup
        write(original)
        local intercepted = false
        _G.copyFile = function(src, dst, overwrite)
            local copied = nativeCopy(src, dst, overwrite)
            if dst == path and not intercepted then intercepted = true return false end
            return copied
        end
        reject(d, "originalRestored")
        _G.copyFile = nativeCopy
        assertEqual(MPTPlaceableGroups.boundaries(path).xml, original)
        local before = backups
        saved, result = d:save()
        assertTrue(saved and not result.reloadError, tostring(result))
        assertEqual(backups, before + 1)
        assertEqual(reloads, 1)
        assertEqual(result.indices[0], 1)
        assertEqual(MPTPlaceableGroups.boundaries(result.backupFilename).xml, original)
        local after = load()
        assertEqual(after.groups[0].key, "Hof:1")
        assertEqual(after.groups[1].key, "Hof:2")
        assertEqual(after.groups[2].key, "Hof:2")
        assertTrue(after.xml:find('x="2"', 1, true) < after.xml:find("inner", 1, true))
        d = begin()
        assertTrue(d:move("placeable:1", "down"))
        owner.reloadFromUI = function() return false end
        saved, result = d:save()
        assertTrue(saved and result.reloadError and owner.orderReloadRequired)
        assertTrue(not MPTPlaceableGroups.beginEdit(owner, "order"))
        local accepted, reason = MPTXmlTransaction.execute(owner, {filename = path})
        assertTrue(not accepted and hasMessage(reason, "orderReload"))
    end)
    _G.copyFile = nativeCopy
    local removed, cleanupError = deleteTestFolder(dir)
    assertTrue(removed, cleanupError)
    if not ok then error(err, 0) end
end

local function testPlaceableGroupWrites()
    local dir = getAppDataPath() .. "mpt_group_write_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999)
    assertTrue(not folderExists(dir), "Group fixture folder in use")
    createFolder(dir)
    local file = dir .. "/placeables.xml"
    local owner = {
        settings = {placeablesConfigFilename = file, backupFolder = dir},
        getBackupFolder = ModPlaceableToolkit.getBackupFolder,
        createPlaceablesXmlBackup = ModPlaceableToolkit.createPlaceablesXmlBackup
    }
    local function write(text)
        local out = assert(io.open(file, "w"))
        out:write(text)
        out:close()
    end
    local function read()
        local id = assert(loadXMLFile("mptGroupResult", file))
        local xml = saveXMLFileToMemory(id)
        delete(id)
        return xml
    end
    local function begin()
        local draft, err = MPTPlaceableGroups.beginEdit(owner)
        assertTrue(draft ~= nil, tostring(err))
        return draft
    end
    local function save(draft, edits)
        local saved, result = draft:save(edits)
        assertTrue(saved, tostring(result))
        return result
    end
    local nativeCopy = _G.copyFile
    local ok, err = pcall(function()
        local id = loadXMLFileFromMemory("mptGroupSource", [[<placeables extra="1">
            <placeable uniqueId="same"><vendor x="3">A &amp; B</vendor><!-- g:nested --></placeable>
            <!-- foreign --><placeable uniqueId="same"/><placeable/>
        </placeables>]])
        local original = saveXMLFileToMemory(id)
        delete(id)
        write(original)
        owner.placeablesCache = MPTXmlTransaction.readPlaceablesState(file, "mptBefore").entries
        local draft = begin()
        local create = {{before = 0, name = "Hof Süd"}, {before = 3, name = ""}}
        local function reject(edits, code)
            local saved, reason = draft:save(edits)
            assertTrue(not saved and hasMessage(reason, code), tostring(reason))
        end
        reject({{before = 0, name = "A--B"}}, "groupBadEdit")
        reject({{before = 0, name = "A"}}, "invalidGroups")
        reject({{before = 4, name = "B"}}, "groupBadEdit")
        save(draft, create)
        assertEqual(owner.placeableNodes[3].kind, "comment")
        assertTrue(owner.placeableNodes[3].group == owner.placeableGroups[0], "Stale comment after group save")
        reject(create, "groupStale")
        assertTrue(save(begin(), {{marker = 1, name = "Hof Süd"}}).unchanged, "No-op wrote a backup")
        save(begin(), {{before = 1, name = "Hof Süd"}})
        assertTrue(owner.placeableGroups[0] ~= owner.placeableGroups[1], "Equal names merged")
        save(begin(), {{marker = 2, before = 2, name = "West"}})
        assertEqual(owner.placeableGroups[2].name, "West")
        assertEqual(owner.placeableGroups[1].name, "Hof Süd")
        save(begin(), {{marker = 1, remove = true}, {marker = 2, remove = true}, {marker = 3, remove = true}})
        assertEqual(read(), original, "Foreign data changed after removing markers")

        -- Exercise the dialog planner against the same snapshot and XML patch as Save.
        local function apply(action, ordinal, first, last, name)
            local before = read()
            local snapshot = begin()
            local result, reason = MPTGroupEditor.preview(snapshot, action, ordinal, first, last, name)
            assertTrue(result ~= nil, tostring(reason))
            assertEqual(read(), before, "Preview modified the source")
            save(snapshot, result.edits)
            for index = 0, snapshot.count - 1 do
                local expected = result.groups[index]
                local actual = owner.placeableGroups and owner.placeableGroups[index]
                assertEqual(actual and actual.key, expected and expected.key, "Saved membership differs from preview")
            end
        end
        local function blocked(action, ordinal, first, last, name)
            local result, reason = MPTGroupEditor.preview(begin(), action, ordinal, first, last, name)
            assertTrue(not result and reason ~= nil, "Unsafe preview accepted")
        end
        blocked("create", 0, 0, 1, "   ")
        blocked("create", 0, 0, 1, "A--B")
        blocked("create", 0, 2, 1, "A")
        apply("create", 0, 0, 2, "  A  ")
        assertEqual(owner.placeableGroups[0].name, "A")
        blocked("split", 1, 0, 2, "B")
        apply("split", 1, 1, 2, "A")
        blocked("rename", 2, 1, 2, "A")
        blocked("resize", 2, 0, 2)
        blocked("create", 0, 0, 1, "C")
        apply("rename", 2, 1, 2, "B")
        assertEqual(owner.placeableGroups[0].name, "A")
        apply("resize", 2, 2, 2)
        assertTrue(not owner.placeableGroups[1], "Previous group absorbed a removed member")
        apply("resize", 1, 0, 1)
        apply("dissolve", 2)
        assertTrue(not owner.placeableGroups[2], "Dissolved member moved to previous group")
        apply("resize", 1, 1, 1)
        apply("create", 0, 0, 0, "West")
        assertEqual(owner.placeableGroups[1].name, "A")
        apply("dissolve", 1)
        apply("dissolve", 1)
        assertEqual(read(), original, "Group editor changed unrelated XML")

        -- A pure indentation change disappears during GE parsing. It must
        -- still invalidate the draft, even with a cached hash for this path.
        getFileMD5(file, "")
        write((original:gsub("    <placeable", "        <placeable", 1)))
        reject(create, "groupStale")
        write(original)
        local outside = original:gsub("foreign", "outside")
        local backup = ModPlaceableToolkit.createPlaceablesXmlBackup
        owner.createPlaceablesXmlBackup = function() return nil, "test" end
        reject(create, "backupFailed")
        owner.createPlaceablesXmlBackup = function(self, path)
            local result = backup(self, path)
            write(outside)
            return result
        end
        reject(create, "groupStale")
        assertEqual(read(), outside, "Revalidation overwrote an external comment")
        owner.createPlaceablesXmlBackup = backup
        write(original)

        -- Intercept only the final copy to the disposable target.
        local function fail(mode, code)
            local attempts = 0
            _G.copyFile = function(src, dst, overwrite)
                if dst ~= file then return nativeCopy(src, dst, overwrite) end
                attempts = attempts + 1
                if attempts == 1 then
                    if mode == "blocked" then return false end
                    if mode == "external" then write(outside) return true end
                    nativeCopy(src, dst, overwrite)
                    if mode == "verify" then
                        owner.placeablesCache[1].index = 99
                        return true
                    end
                    return false
                end
                if mode == "restoreFailed" then return false end
                return nativeCopy(src, dst, overwrite)
            end
            reject(create, code)
            owner.placeablesCache[1].index = 0
            _G.copyFile = nativeCopy
            return attempts
        end
        assertEqual(fail("blocked", "writeFailed"), 1)
        assertEqual(read(), original)
        assertEqual(fail("external", "rollbackFailed"), 1)
        assertEqual(read(), outside, "Rollback overwrote a third-party file")
        write(original)
        assertEqual(fail("verify", "originalRestored"), 2)
        assertEqual(read(), original)
        assertEqual(fail("rollback", "originalRestored"), 2)
        assertEqual(read(), original)
        assertEqual(fail("restoreFailed", "rollbackFailed"), 2)
        write('<placeables><placeable><vendor xml:space="preserve">   </vendor></placeable></placeables>')
        local unsafe, why = MPTPlaceableGroups.beginEdit(owner)
        assertTrue(not unsafe and hasMessage(why, "groupReadOnly"), "Lossy serialization permitted")
    end)
    _G.copyFile = nativeCopy
    local removed, cleanupError = deleteTestFolder(dir)
    assertTrue(removed, cleanupError)
    if not ok then error(err, 0) end
end

local function testGroupedWriters()
    if MPTPreviewManager.getTemporaryRoot() ~= nil then return skip("Preserving existing previews") end
    local design = "data/placeables/brandless/fences/EU/fence02/fence02.xml"
    if not fileExists(gamePath .. design) then return skip("Base-game fence fixture is unavailable") end
    local dir = getAppDataPath() .. "mpt_group_paths_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999)
    assertTrue(not folderExists(dir), "Group fixture folder in use")
    createFolder(dir)
    local path = dir .. "/placeables.xml"
    local parent = createTransformGroup("MPT_GroupSiblings")
    link(getRootNode(), parent)
    local ok, err = pcall(function()
        local owner = ModPlaceableToolkit.newHeadless()
        owner.settings.placeablesConfigFilename, owner.settings.backupFolder = path, dir
        owner.CheckDependencies = function() return {} end
        local xml = XMLFile.create("mptGroupSiblings", path, "placeables")
        for i = 0, 1 do
            xml:setBool(string.format("placeables.placeable(%d)#isPreplaced", i), true)
        end
        xml:save()
        xml:delete()
        owner.placeablesCache = MPTXmlTransaction.readPlaceablesState(path, "mptGroupPair").entries
        for _, entry in ipairs(owner.placeablesCache) do
            entry.sceneNode = createTransformGroup("MPT_Sibling")
            link(parent, entry.sceneNode)
        end
        local draft, problem = MPTPlaceableGroups.beginEdit(owner)
        assertTrue(draft ~= nil, tostring(problem))
        local partial, conflict = MPTGroupEditor.preview(draft, "create", 0, 0, 0, "Pair")
        assertTrue(partial, tostring(conflict))
        local both = MPTGroupEditor.preview(draft, "create", 0, 0, 1, "Pair")
        assertTrue(both ~= nil, "Whole sibling group rejected")
        local grouped = draft:save(both.edits)
        assertTrue(grouped, "Could not group preplaced pair")
        local order, why = MPTPlaceableGroups.beginEdit(owner, "order")
        assertTrue(order, tostring(why))
        local split, rejected = order:move("placeable:0", "section", 2)
        assertTrue(split and split.changed, tostring(rejected))
        order = assert(MPTPlaceableGroups.beginEdit(owner, "order"))
        assertTrue(not order:move("placeable:0", "down").changed, "Identical blocks caused a write")

        local function write(name)
            local out = assert(io.open(path, "w"))
            out:write('<placeables><!-- g:' .. name .. ' --><placeable uniqueId="first"/><placeable uniqueId="middle"/>'
                .. '<placeable uniqueId="last"/><!-- g: --></placeables>')
            out:close()
        end
        write("A")
        local backup = owner.createPlaceablesXmlBackup
        owner.createPlaceablesXmlBackup = function(self, filename)
            local result = backup(self, filename)
            write("B")
            return result
        end
        local stale, reason = MPTXmlTransaction.appendPreplacedEntries(owner, path, {"blocked"})
        assertTrue(not stale and hasMessage(reason, "groupStale"), "External marker edit ignored")
        owner.createPlaceablesXmlBackup = backup
        local saved, failure = MPTXmlTransaction.execute(owner, {
            filename = path,
            write = function() write("C") return true end
        })
        assertTrue(not saved and hasMessage(failure, "rollbackFailed"), "Unowned external edit was overwritten")
        assertEqual(MPTPlaceableGroups.boundaries(path).markers[1].name, "C", "External edit lost")
        write("B")
        for _, uid in ipairs({"first", "last", "middle"}) do
            local plan = MPTPlaceableDeleter.analyze(path, uid)
            local deleted, result = MPTPlaceableDeleter.execute(owner, plan)
            assertTrue(deleted, tostring(result))
            local layout = MPTPlaceableGroups.boundaries(path)
            assertEqual(layout.markers[1].name, "B", "Group name lost")
            assertEqual(layout.markers[2].before, plan.sourceCount - 1, "Stop did not follow deletion")
        end
        local added, detail = MPTXmlTransaction.appendPreplacedEntries(owner, path, {"preplacedTest"})
        assertTrue(added, tostring(detail))
        assertTrue(owner:loadPlaceablesCache(), "Creator cache unavailable")
        local created, result = MPTPlaceableCreator.addFenceFromCatalog(owner, {
            resolvedFilename = gamePath .. design, placeableFilename = "$" .. design, sourceType = "basegame"
        })
        assertTrue(created, tostring(result))
        local layout = MPTPlaceableGroups.boundaries(path)
        assertTrue(#owner.placeablesCache == 2 and #layout.markers == 2 and not layout.groups,
            "Appended objects entered the empty group")
    end)
    clearSelection()
    MPTPreviewManager.clearTemporaryRoot()
    delete(parent)
    local removed, cleanupError = deleteTestFolder(dir)
    assertTrue(removed, cleanupError)
    if not ok then error(err, 0) end
end

function MPTTest:testPlaceableLayout()
    local function read(body, count)
        local id = assert(loadXMLFileFromMemory("mptLayoutTest", "<placeables>" .. body .. "</placeables>"))
        local groups, warning, layout = MPTPlaceableGroups.read(id, count)
        delete(id)
        return layout, warning, groups
    end
    local comment = "<!-- same -->"
    local item = '<placeable uniqueId="same"/>'
    local plain, warning = read(comment .. item .. comment, 1)
    assertTrue(plain and not warning and not plain.groups, "Ungrouped layout unavailable")
    assertEqual(#plain.nodes, 3)
    assertEqual(plain.nodes[2].key, "placeable:0")
    assertEqual(plain.nodes[1].text, plain.nodes[3].text)
    assertTrue(plain.nodes[1].key ~= plain.nodes[3].key, "Identical comments merged")
    local marker, stop = "<!-- g:East -->", "<!-- g: -->"
    local body = marker .. comment .. marker .. "<!-- line one\nline two -->"
        .. '<placeable><vendor><placeable/></vendor><!-- g:nested --></placeable>' .. stop .. comment .. item
    local doc, err, groups = read(body, 2)
    assertTrue(doc and not err and groups, "Grouped layout unavailable")
    assertEqual(#doc.nodes, 8)
    assertEqual(#doc.markers, 3)
    local previous = 0
    for i, node in ipairs(doc.nodes) do
        assertTrue(node.first > previous and node.last >= node.first, "Overlapping XML ranges")
        previous = node.last
        assertEqual(node.section, ({1, 1, 2, 2, 2, 3, 3, 3})[i])
    end
    assertEqual(doc.nodes[2].group.key, "East:1")
    assertEqual(doc.nodes[4].group.key, "East:2")
    assertTrue(doc.nodes[4].text:find("line two", 1, true) ~= nil, "Multiline comment truncated")
    local block = doc.nodes[5]
    assertTrue(block.group == groups[0] and not doc.nodes[7].group and not groups[1], "Wrong group")
    local xml = doc.xml:sub(block.first, block.last)
    assertTrue(xml:find("g:nested", 1, true) and xml:match("</placeable>$"), "Incomplete XML subtree")
    assertEqual(doc.xml:sub(doc.nodes[8].first, doc.nodes[8].last), item)
    local invalid, reason = read(body .. marker, 2)
    assertTrue(not invalid and reason.code == "invalidGroups", "Partial layout escaped")
end

local function testPlaceableGroups()
    local function read(body, count)
        local id = loadXMLFileFromMemory("mptGroupTest", "<placeables>" .. body .. "</placeables>")
        assertTrue(id and id ~= 0, "Group fixture did not parse")
        local groups, warning = MPTPlaceableGroups.read(id, count)
        delete(id)
        return groups, warning
    end
    local item = '<placeable uniqueId="same" displayName="&lt;!-- g:Fake --&gt;"/>'
    local marker, stop = "<!-- g:Hof Süd -->", "<!-- g: -->"
    local groups, warning = read(item .. "<!-- keep <placeable/> -->", 1)
    assertTrue(not groups and not warning, "Ungrouped XML changed")
    groups, warning = read(marker .. stop, 0)
    assertTrue(not groups and not warning, "Empty group created a row")
    local body = item .. marker .. '<placeable><!-- g:Nested --><newFence/></placeable>'
        .. item .. marker .. item .. stop .. item
    groups, warning = read(body, 5)
    assertTrue(groups and not warning and not groups[0] and not groups[4], "Incorrect group boundaries")
    assertEqual(groups[1].name, "Hof Süd", "Group name changed")
    assertTrue(groups[1] == groups[2] and groups[2].key ~= groups[3].key, "Merged separate XML sections")
    for _, data in ipairs({{body, 4}, {marker .. item, 1}, {"<!-- g:B\nC -->" .. item .. stop, 1}}) do
        groups, warning = read(data[1], data[2])
        assertTrue(not groups and warning and warning.code == "invalidGroups", "Unsafe partial grouping")
    end
end

function MPTTest:testPhase4UIModel(toolkit)
    assertTrue(MPTUI ~= nil, "MPTUI is not loaded")
    assertTrue(MPTDialog.CHOICE_LIST_HEIGHT >= 560, "Choice dialogs are still too low")
    assertTrue(MPTDialog.CHOICE_IMAGE_SIZE >= 512, "Choice store images are rendered below their native FS25 size")
    local de = MPTLocalization.languageCode == "de"
    assertEqual(MPTUI.MOD_EXTRACT_FOLDER_LABEL, de and "Mod-Ordner" or "Mods Folder", "Unexpected mods folder label")
    assertTrue(MPTUI.BUTTON_GROUP_COLORS.delete ~= nil, "Delete button has no dedicated warning color")
    assertTrue(MPTUI.BUTTON_GROUP_COLORS.fence ~= nil, "Fence editing buttons have no dedicated group color")
    assertTrue(
        MPTUI.BUTTON_GROUP_COLORS.fence[1] > MPTUI.BUTTON_GROUP_COLORS.fence[3],
        "Fence editing button color is not brown"
    )
    assertTrue(MPTUI.FENCE_ROW_COLOR == MPTUI.BUTTON_GROUP_COLORS.fence, "Fence rows do not share the fence-editing button color")
    assertTrue(MPTUI.DELETE_BUTTON_TOP_SPACING > 0, "Delete button has no top spacing")
    assertEqual(#MPTUI.TOOLBAR_TABS, 3, "Unexpected toolbar tab count")
    assertEqual(MPTUI.TOOLBAR_TABS[1].key, "placeables", "Placeables is not the first toolbar tab")
    assertEqual(MPTUI.TOOLBAR_TABS[2].key, "fence", "Fence is not the second toolbar tab")
    assertEqual(MPTUI.TOOLBAR_TABS[3].key, "advanced", "Advanced is not the third toolbar tab")
    local tabOwner = {
        settings = {toolbarTab = "placeables"},
        modNames = {},
        placeablesCache = {},
        savedSettings = 0,
        saveSettings = function(self) self.savedSettings = self.savedSettings + 1 end,
        window = {
            fitCalls = 0,
            refreshCalls = 0,
            isVisible = function() return true end,
            fit = function(self) self.fitCalls = self.fitCalls + 1 end,
            refresh = function(self) self.refreshCalls = self.refreshCalls + 1 end
        }
    }
    local tabUi = MPTUI.new(tabOwner)
    local tabVisibility = {}
    local tabColors = {}
    tabUi.toolbarTabPanels = {}
    tabUi.toolbarTabButtons = {}
    for _, tab in ipairs(MPTUI.TOOLBAR_TABS) do
        local tabKey = tab.key
        tabUi.toolbarTabPanels[tabKey] = {
            setVisible = function(_, visible) tabVisibility[tabKey] = visible end
        }
        tabUi.toolbarTabButtons[tabKey] = {
            setBackgroundColor = function(_, red, green, blue)
                tabColors[tabKey] = {red, green, blue}
            end
        }
    end
    assertEqual(tabUi:setToolbarTab("fence", true), "fence", "Fence toolbar tab was not activated")
    assertTrue(tabVisibility.fence, "Fence toolbar panel stayed hidden")
    assertTrue(not tabVisibility.placeables and not tabVisibility.advanced, "Inactive toolbar panel stayed visible")
    assertEqual(tabOwner.settings.toolbarTab, "fence", "Active toolbar tab was not retained in settings")
    assertEqual(tabOwner.savedSettings, 1, "Toolbar tab change was not persisted exactly once")
    assertEqual(tabOwner.window.fitCalls, 0, "Tab change reset the resized window")
    assertEqual(tabOwner.window.refreshCalls, 1, "Visible toolbar tab change did not refresh the window")
    assertEqual(tabColors.fence[1], MPTUI.TOOLBAR_TABS[2].color[1], "Active toolbar tab uses the wrong color")
    assertEqual(tabUi:setToolbarTab("invalid", false), "placeables", "Invalid toolbar tab did not use the default")
    assertTrue(tabVisibility.placeables, "Default toolbar panel stayed hidden")
    assertEqual(tabOwner.savedSettings, 1, "Non-persistent toolbar initialization wrote settings")
    assertEqual(tabOwner.window.fitCalls, 0, "Tab fallback reset the resized window")
    assertEqual(tabOwner.window.refreshCalls, 2, "Default toolbar fallback did not refresh the visible window")
    local owner = {
        modNames = {"FS25_ModA", "FS25_ModB"},
        placeablesCache = {
            {index = 0, runtimeKey = "placeable:0", uniqueId = "base", filename = "$data/placeables/a.xml", displayName = "Zulu", sourceType = "basegame", status = {previewLoaded = true}},
            {index = 1, runtimeKey = "placeable:1", uniqueId = "map", filename = "$mapdir$/b.xml", displayName = "Alpha", sourceType = "map", status = {previewLoaded = false}},
            {index = 2, runtimeKey = "placeable:2", uniqueId = "modA", filename = "$moddir$FS25_ModA/c.xml", sourceType = "mod", modName = "FS25_ModA", status = {missingMod = true}},
            {index = 3, runtimeKey = "placeable:3", uniqueId = "modB", filename = "$moddir$FS25_ModB/d.xml", sourceType = "mod", modName = "FS25_ModB", fallbackDisplayName = "Fence Mod", isFence = true, status = {previewLoaded = true}},
            {index = 4, runtimeKey = "placeable:stallFence", uniqueId = "stallFence", filename = "$data/placeables/stall.xml", sourceType = "basegame", displayName = "Stall Fence", hasHusbandryFence = true, husbandryFenceControlPoints = {}, status = {previewLoaded = true}}
        }
    }
    local ui = MPTUI.new(owner)
    assertEqual(#ui.sources, 6, "Unexpected Phase 4 source filter count")
    assertEqual(#ui.visibleEntries, 5, "All filter omitted entries")
    assertEqual(ui.visibleEntries[1].runtimeKey, "placeable:0", "Toolkit tree no longer follows XML order")
    assertEqual(ui.visibleEntries[2].runtimeKey, "placeable:1", "Toolkit tree sorted entries instead of retaining XML order")
    assertEqual(ui:getSourceListTitle(), de and "Quellen (6)" or "Sources (6)", "Unexpected source list title")
    assertEqual(ui:getPlaceableListTitle(), de and "Objekte (5 / 5)" or "Placeables (5 / 5)", "Unexpected unfiltered placeable list title")
    assertTrue(ui:matchesRestoreTarget(owner.placeablesCache[2], nil, "placeable:1"), "Runtime-key selection could not be restored")
    assertTrue(not ui:matchesRestoreTarget(owner.placeablesCache[1], nil, "placeable:1"), "Runtime-key selection matched the wrong entry")
    assertTrue(ui:matchesRestoreTarget(owner.placeablesCache[3], "modA", "placeable:0"), "Explicit uniqueId selection did not take precedence")
    local selected, labels
    ui.sourceChoice = {
        setChoices = function(_, choices, index)
            labels, selected = choices, index + 1
            ui:onSourceChanged()
        end,
        getValue = function() return selected end
    }
    ui:refreshWidgets()
    assertEqual(selected, 1, "Source dropdown did not start at All")
    assertEqual(labels[5], "FS25_ModA", "Source dropdown lost the mod name")
    selected = 5
    ui:onSourceChanged()
    assertEqual(ui.sourceFilter, "FS25_ModA", "Source dropdown selected the wrong mod")
    owner.modNames = {"FS25_ModB", "FS25_ModA"}
    ui:refreshWidgets()
    assertEqual(selected, 6, "Source dropdown did not follow the mod after reordering")
    assertEqual(#ui.visibleEntries, 1, "Mod filter returned wrong entry count")
    assertEqual(ui:getPlaceableListTitle(), de and "Objekte (1 / 5)" or "Placeables (1 / 5)", "Unexpected filtered placeable list title")
    assertEqual(ui.visibleEntries[1].uniqueId, "modA", "Mod filter returned wrong entry")
    local severity = ui:getEntryStatus(ui.visibleEntries[1])
    assertEqual(severity, "error", "Missing mod did not produce error status")
    owner.modNames = {"FS25_ModB"}
    ui:refreshWidgets()
    assertEqual(selected, 1, "Missing mod did not reset the dropdown")
    assertEqual(#ui.visibleEntries, 5, "Missing mod left the tree filtered")
    owner.modNames = {"FS25_ModA", "FS25_ModB"}
    ui:setFilter("map")
    severity = ui:getEntryStatus(ui.visibleEntries[1])
    assertEqual(severity, "warning", "Unloaded preview did not produce warning status")
    assertEqual(ui:getSummary(),
        de and "Einträge: 5 | Vorschauen: 3 | Fehler: 1 | Warnungen: 1"
        or "Entries: 5 | Previews: 3 | Errors: 1 | Warnings: 1", "Unexpected Phase 4 summary")
    ui:setFilter("fences")
    assertEqual(#ui.visibleEntries, 2, "Fence filter returned wrong entry count")
    assertEqual(ui.visibleEntries[1].runtimeKey, "placeable:3", "Fence filter returned wrong entry")
    local fenceLabel = ui:formatEntry(owner.placeablesCache[4])
    assertTrue(fenceLabel:find("[003]", 1, true) ~= nil, "Tree label does not contain the zero-padded placeable number")
    assertTrue(fenceLabel:find(de and "[ZAUN]" or "[FENCE]", 1, true) ~= nil, "Tree label does not identify the fence entry compactly")
    assertTrue(fenceLabel:find("Fence Mod", 1, true) ~= nil, "Tree label did not use the modDesc fallback title")
    assertTrue(fenceLabel:find("| modB |", 1, true) == nil, "Tree label still contains the unique ID")

    local preplacedNode = createTransformGroup("MPT_UI_PreplacedFilenameTest")
    setUserAttribute(preplacedNode, "xmlFilename", UserAttributeType.STRING, "$data/placeables/test/preplaced.xml")
    local preplacedLabel = ui:formatEntry({
        index = 4,
        runtimeKey = "placeable:4",
        uniqueId = "preplaced_test_uniqueId",
        isPreplaced = true,
        sceneNode = preplacedNode,
        status = {previewLoaded = true}
    })
    delete(preplacedNode)
    assertTrue(preplacedLabel:find("$data/placeables/test/preplaced.xml", 1, true) ~= nil, "Tree label did not use the preplaced Scenegraph XML path")
    assertTrue(preplacedLabel:find("(unnamed)", 1, true) == nil, "Tree label did not use the XML filename as name fallback")
    assertTrue(preplacedLabel:find("| preplaced |", 1, true) ~= nil, "Tree label did not use the XML basename as name fallback")
    assertTrue(preplacedLabel:find("preplaced_test_uniqueId", 1, true) == nil, "Preplaced tree label still contains the unique ID")
    assertEqual(
        M79Utils.getPlaceableDisplayName({xmlFilename = "$moddir$FS25_Test/xml/cowBarnLarge.xml"}),
        "cowBarnLarge",
        "Preview attributes did not use xmlFilename as the Scenegraph name fallback"
    )

    local tree = {
        nextId = 1,
        selectedItem = nil,
        children = {root = {}},
        collapsedItems = {},
        expandedItems = {},
        backgroundColors = {}
    }
    function tree:getRootItem() return "root" end
    function tree:isVisible() return self.visible ~= false end
    function tree:setVisible(visible) self.visible = visible end
    function tree:getNumOfChildItems(parent) return #(self.children[tostring(parent)] or {}) end
    function tree:getChildItemAt(parent, index) return (self.children[tostring(parent)] or {})[index + 1] end
    function tree:removeItem(item)
        for _, children in pairs(self.children) do
            for index, child in ipairs(children) do
                if child == item then
                    table.remove(children, index)
                    break
                end
            end
        end
        self.children[tostring(item)] = nil
    end
    function tree:appendItem(label, parent)
        local item = {id = self.nextId, label = label}
        self.nextId = self.nextId + 1
        local parentKey = tostring(parent)
        self.children[parentKey] = self.children[parentKey] or {}
        table.insert(self.children[parentKey], item)
        self.collapsedItems[parentKey] = nil
        self.children[tostring(item)] = {}
        return item
    end
    function tree:setItemText(item, label)
        self.textWrites = (self.textWrites or 0) + 1
        item.label = label
    end
    function tree:setItemBackgroundColor(item, red, green, blue)
        self.colorWrites = (self.colorWrites or 0) + 1
        self.backgroundColors[tostring(item)] = {red, green, blue}
    end
    function tree:collapseItem(item)
        self.collapsedItems[tostring(item)] = true
        self.expandedItems[tostring(item)] = nil
    end
    function tree:expandItem(item)
        self.collapsedItems[tostring(item)] = nil
        self.expandedItems[tostring(item)] = true
    end
    function tree:setSelectedItem(item)
        assertEqual(type(item), "table", "Tree selection did not preserve the opaque item pointer")
        self.selectedItem = item
    end
    function tree:getSelectedItem() return self.selectedItem end
    function tree:scrollToTop() end

    owner.selectPlaceableFromUI = function(_, runtimeKey)
        owner.restoredRuntimeKey = runtimeKey
        return true
    end
    owner.selectScenegraphNodeFromUI = function(_, node)
        owner.restoredScenegraphNode = node
        return true
    end
    owner.setUIStatus = function() end
    owner.jumpCameraToNodeIfEnabled = function(_, node)
        owner.lastJumpCandidate = node
        return true
    end
    owner.placeablesByRuntimeKey = {}
    for _, entry in ipairs(owner.placeablesCache) do
        owner.placeablesByRuntimeKey[entry.runtimeKey] = entry
    end
    ui.placeableList = tree
    ui.sourceFilter = "all"
    do
        local first, second = {key = "A:1", name = "A"}, {key = "A:2", name = "A"}
        owner.placeableGroups = {[0] = first, [1] = first, [3] = second}
        owner.settings = {showGroups = false}
        local append = tree.appendItem
        tree.appendItem = function(self)
            assertTrue(not self:isVisible(), "Tree visible during rebuild")
            error("Simulated append failure")
        end
        local ok, err = pcall(ui.refreshWidgets, ui, false, true)
        assertTrue(not ok and tostring(err):find("Simulated append failure"), "Tree error lost")
        assertTrue(tree:isVisible() and not ui.rebuildingWidgets, "Tree not restored after failure")
        tree.appendItem = append
        tree:setVisible(false)
        ui:refreshWidgets(false, true)
        assertTrue(not tree:isVisible(), "Refresh showed a hidden tree")
        tree:setVisible(true)
        assertEqual(tree.textWrites or 0, 0, "New rows had their text assigned twice")
        assertEqual(tree:getNumOfChildItems("root"), 5, "Grouping enabled without opt-in")
        local writes, nextId = tree.colorWrites, tree.nextId
        ui:refreshWidgets(false, true)
        assertEqual(tree.nextId, nextId, "Unchanged tree rebuilt")
        assertEqual(tree.colorWrites, writes, "Unchanged colors written")
        assertEqual(tree.textWrites or 0, 0, "Unchanged text written")
        owner.placeablesCache[1].status.previewLoaded = false
        ui:refreshWidgets(false, true)
        assertEqual(tree.colorWrites, writes + 1, "Only one status color changed")
        assertEqual(tree.textWrites, 1, "Only one label changed")
        owner.placeablesCache[1].status.previewLoaded = true
        owner.settings.showGroups = true
        local countChildren, childAt = tree.getNumOfChildItems, tree.getChildItemAt
        tree.getNumOfChildItems = function() error("Refresh counted children") end
        tree.getChildItemAt = function() error("Refresh queried a child") end
        ui:refreshWidgets(false, true)
        tree.getNumOfChildItems, tree.getChildItemAt = countChildren, childAt
        assertEqual(tree:getNumOfChildItems("root"), 4, "Flat rows survived regrouping")
        local firstItem, secondItem = ui.groupItems[first.key], ui.groupItems[second.key]
        assertTrue(firstItem and secondItem and firstItem ~= secondItem, "Group identity lost")
        assertEqual(tree:getNumOfChildItems(firstItem), 2, "Group members missing")
        assertEqual(tree:getChildItemAt(firstItem, 1), ui.entryRootItems["placeable:1"], "Incorrect XML order")
        assertEqual(tree:getChildItemAt(secondItem, 0), ui.entryRootItems["placeable:3"], "Fence outside its group")
        assertTrue(not ui.itemToEntry[tostring(firstItem)], "Group became a placeable")
        ui.groupFolds[second.key] = false
        ui:setFilter("map")
        assertTrue(not ui.groupItems[second.key], "Empty group visible after filtering")
        assertTrue(ui:selectFromScenegraph("placeable:3"), "Filtered group selection failed")
        assertEqual(ui.sourceFilter, "all", "Hidden group did not reset the filter")
        assertTrue(tree.expandedItems[tostring(ui.groupItems[second.key])], "Selected group did not expand")
        owner.placeableNodes = {
            {kind = "comment", key = "comment:1", before = 0, text = " same ", group = first},
            {kind = "comment", key = "comment:2", before = 1, text = " same ", group = first},
            {kind = "comment", key = "comment:3", before = 3, text = "two\nlines", group = {key = "C:1", name = "C"}},
            {kind = "comment", key = "comment:4", before = 5, text = " last "}
        }
        owner.settings.showComments = true
        ui.groupFolds["C:1"] = false
        ui.groupFolds[first.key] = false
        owner.ui = ui
        owner.clearSelectionFromScenegraph = ModPlaceableToolkit.clearSelectionFromScenegraph
        owner.setUIStatusSilent = ModPlaceableToolkit.setUIStatusSilent
        ui:refreshWidgets(false, true)
        assertEqual(tree:getNumOfChildItems(ui.groupItems[first.key]), 1, "Expected just a placeholder")
        assertTrue(not ui.entryRootItems["placeable:0"] and not ui.commentItems["comment:1"])
        assertTrue(ui:refreshAllEntries(true))
        assertTrue(ui:selectFromScenegraph("placeable:0"), "Deferred entry not selectable")
        assertEqual(tree:getNumOfChildItems(ui.groupItems[first.key]), 4, "Deferred group has missing or duplicate rows")
        assertEqual(tree:getChildItemAt(ui.groupItems[first.key], 2), ui.commentItems["comment:2"])
        assertTrue(not ui.commentItems["comment:3"], "Opening one group populated another")
        assertTrue(ui.commentItems["comment:1"] ~= ui.commentItems["comment:2"])
        assertTrue(ui:selectOrderedRow("comment:3"))
        assertTrue(not ui.selectedRuntimeKey and not ui.selectedUniqueId)
        assertEqual(owner.lastUIStatus, "two\nlines")
        assertTrue(not ui.commentItems["comment:3"].label:find("\n"))
        ui:setFilter("map")
        assertEqual(#ui.visibleEntries, 1)
        assertTrue(ui.groupItems["C:1"] and ui.commentItems["comment:4"])
        assertEqual(tree:getSelectedItem(), ui.commentItems["comment:3"])
        assertTrue(not ui:selectOrderedRow("placeable:0"))
        owner.settings.showGroups = false
        ui:refreshWidgets(false, true)
        assertEqual(tree:getNumOfChildItems("root"), 5)
        assertEqual(tree:getChildItemAt("root", 4), ui.commentItems["comment:4"])
        owner.settings.showComments = false
        ui:refreshWidgets(false, true)
        assertTrue(not next(ui.itemToComment))
        owner.ui, owner.placeableNodes = nil, nil
        ui.sourceFilter = "all"
        owner.settings, owner.placeableGroups = nil, nil
        ui.selectedRuntimeKey, ui.selectedUniqueId = nil, nil
        owner.restoredRuntimeKey = nil
    end
    ui.selectedRuntimeKey = "placeable:1"
    ui:refreshWidgets(false)
    local restoredEntry = ui.itemToEntry[tostring(tree.selectedItem)]
    assertTrue(restoredEntry ~= nil, "Tree refresh restored no selected item")
    assertEqual(restoredEntry.runtimeKey, "placeable:1", "Tree refresh restored the wrong placeable")
    assertEqual(owner.restoredRuntimeKey, "placeable:1", "Restored tree selection was not applied to the Scenegraph")
    assertTrue(tree.collapsedItems[tostring(ui.fenceRootItems["placeable:3"])] == true, "Normal fence tree node was not collapsed after refresh")
    assertEqual(ui.fenceRootItems["placeable:stallFence"], ui.entryRootItems["placeable:stallFence"], "Stall collapse target was not the complete stall node")
    assertTrue(tree.collapsedItems[tostring(ui.entryRootItems["placeable:stallFence"])] == true, "Stall tree node was not collapsed after refresh")
    local function assertItemColor(item, expectedColor, message)
        local color = tree.backgroundColors[tostring(item)]
        assertTrue(color ~= nil, message .. " has no background color")
        assertEqual(color[1], expectedColor[1], message .. " has the wrong red component")
        assertEqual(color[2], expectedColor[2], message .. " has the wrong green component")
        assertEqual(color[3], expectedColor[3], message .. " has the wrong blue component")
    end
    local function assertFenceItemColor(item, message)
        assertItemColor(item, MPTUI.BUTTON_GROUP_COLORS.fence, message)
    end
    assertFenceItemColor(ui.entryRootItems["placeable:3"], "Normal fence root")
    assertItemColor(ui.entryRootItems["placeable:stallFence"], MPTUI.STATUS_COLORS.ready, "Stall root")
    assertFenceItemColor(tree.children[tostring(ui.entryRootItems["placeable:stallFence"])][1], "Stall fence subgroup")
    local normalFenceRoot = ui.entryRootItems["placeable:3"]
    local unrelatedRoot = ui.entryRootItems["placeable:0"]
    owner.placeablesCache[4].status.previewLoaded = false
    owner.placeablesCache[4].fenceControlPoints = nil
    assertTrue(ui:refreshEntry(owner.placeablesCache[4], true), "Partial fence status refresh failed")
    assertEqual(ui.entryRootItems["placeable:3"], normalFenceRoot, "Partial fence status refresh replaced the root item")
    assertEqual(ui.entryRootItems["placeable:0"], unrelatedRoot, "Partial fence status refresh replaced an unrelated root item")
    assertItemColor(normalFenceRoot, MPTUI.STATUS_COLORS.warning, "Unloaded fence root")
    assertTrue(normalFenceRoot.label:find(de and "UNGELADEN" or "NOT LOADED", 1, true) ~= nil, "Unloaded fence root retained its ready label")
    assertTrue(ui:refreshAllEntries(true), "Partial all-entry refresh failed")
    assertEqual(ui.entryRootItems["placeable:3"], normalFenceRoot, "Partial all-entry refresh replaced the fence root")
    assertEqual(ui.entryRootItems["placeable:0"], unrelatedRoot, "Partial all-entry refresh replaced an unrelated root")
    owner.placeablesCache[4].status.previewLoaded = true

    local fencePointNode = createTransformGroup("MPT_UI_RestoreFencePoint")
    owner.placeablesCache[4].fenceControlPoints = {
        {runtimeKey = "placeable:3", index = 1, name = "fencePoint_001_start", editable = true, node = fencePointNode}
    }
    assertTrue(ui:refreshAllEntries(true, true), "Initial partial preview refresh failed")
    assertTrue(tree.collapsedItems[tostring(normalFenceRoot)] == true,
        "Initial partial preview refresh left the normal fence Placeable node expanded")
    assertTrue(tree.collapsedItems[tostring(ui.entryRootItems["placeable:stallFence"])] == true,
        "Initial partial preview refresh left the stall Placeable node expanded")
    ui.selectedRuntimeKey = "placeable:3"
    ui.selectedFencePointRuntimeKey = "placeable:3"
    ui.selectedFencePointIndex = 1
    assertTrue(ui:refreshAllEntries(true, true), "Selected partial preview refresh failed")
    assertTrue(tree.expandedItems[tostring(normalFenceRoot)] == true,
        "Selected fence child did not reopen its collapsed Placeable parent")
    ui:refreshWidgets(false)
    local restoredPoint = ui.itemToFencePoint[tostring(tree.selectedItem)]
    assertTrue(restoredPoint ~= nil, "Tree refresh restored no selected fence point")
    assertEqual(restoredPoint.index, 1, "Tree refresh restored the wrong fence point")
    assertTrue(ui:selectFromScenegraph("placeable:3", "placeable:3", 1), "Scenegraph fencepoint could not be selected in the toolkit tree")
    assertEqual(tree.selectedItem, ui.fencePointItems["placeable:3#1"], "Scenegraph selection marked the wrong fencepoint item")
    assertFenceItemColor(ui.fencePointItems["placeable:3#1"], "Fencepoint row")
    delete(fencePointNode)

    local fenceSeriesNode = createTransformGroup("fenceSeries_001")
    assertTrue(MPTFencePreview.configureSeriesNode(
        fenceSeriesNode,
        {index = 1, key = "1:2", valid = true},
        "placeable:3"
    ), "Fence-series node could not be configured")
    assertTrue(getIsLockedGroup(fenceSeriesNode), "Fence-series transform group is not locked")
    local fenceSeriesPoints = {
        {runtimeKey = "placeable:3", index = 1, name = "fencePoint_001_start", editable = true,
            node = fenceSeriesNode, seriesIndex = 1}
    }
    fenceSeriesPoints.series = {{index = 1, key = "1:2", closed = true, node = fenceSeriesNode, points = fenceSeriesPoints}}
    owner.placeablesCache[4].fenceControlPoints = fenceSeriesPoints
    ui:refreshWidgets(false, true)
    local fenceSeriesItem = ui.fenceSeriesItems["placeable:3#series#1"]
    assertTrue(fenceSeriesItem ~= nil, "Fence series was not added to the toolkit tree")
    assertEqual(fenceSeriesItem.label, de and "Zaunabs. 001 (geschlossen)" or "Section 001 (closed)", "Closed fence-series tree label is wrong")
    assertTrue(tree.collapsedItems[tostring(fenceSeriesItem)] == true, "Fence-series tree node was not collapsed after refresh")
    assertTrue(ui:selectFromScenegraph("placeable:3", nil, nil, nil, nil, 1),
        "Scenegraph fence series could not be selected in the toolkit tree")
    assertEqual(tree.selectedItem, fenceSeriesItem, "Scenegraph selection marked the wrong fence-series item")
    assertTrue(tree.expandedItems[tostring(ui.entryRootItems["placeable:3"])] == true,
        "Selecting a fence series did not reveal it below the collapsed fence root")
    assertTrue(ui:refreshEntry(owner.placeablesCache[4], false), "Label-only update failed")
    assertEqual(tree.selectedItem, fenceSeriesItem, "Label update scrolled to the root")
    local nextRow = tree.nextId
    local replacement = {runtimeKey = "placeable:3", index = 1, name = "fencePoint_001_start",
        editable = true, node = fenceSeriesNode, seriesIndex = 1}
    fenceSeriesPoints[1] = replacement
    local fenceRootBeforePartialRefresh = ui.entryRootItems["placeable:3"]
    assertTrue(ui:refreshEntry(owner.placeablesCache[4], true), "Partial fence-series refresh failed")
    assertEqual(tree.nextId, nextRow, "Unchanged fence rebuilt its tree rows")
    assertEqual(ui.itemToFencePoint[tostring(ui.fencePointItems["placeable:3#1"])], replacement,
        "Reused row retained a stale point")
    fenceSeriesItem = ui.fenceSeriesItems["placeable:3#series#1"]
    assertEqual(ui.entryRootItems["placeable:3"], fenceRootBeforePartialRefresh,
        "Partial fence-series refresh replaced the fence root")
    assertEqual(tree.selectedItem, fenceSeriesItem,
        "Partial fence-series refresh did not preserve the selected section")
    ui:onPlaceableChanged()
    assertEqual(owner.restoredScenegraphNode, fenceSeriesNode, "Toolkit fence-series selection did not select its Scenegraph root")
    clearSelection()
    owner.restoredScenegraphNode = nil
    delete(fenceSeriesNode)

    local fenceGateNode = createTransformGroup("gate_024")
    local fenceGateStart = createTransformGroup("gatePoint_025_joint")
    local fenceGateEnd = createTransformGroup("gatePoint_026_end")
    link(fenceGateNode, fenceGateStart)
    link(fenceGateNode, fenceGateEnd)
    setUserAttribute(fenceGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
    setUserAttribute(fenceGateNode, "mptFenceGateSegment", UserAttributeType.INTEGER, 24)
    MPTPreviewManager.setPreviewAttribute(fenceGateNode, "runtimeKey", "placeable:3:husbandryFence")
    for pointIndex, pointNode in ipairs({fenceGateStart, fenceGateEnd}) do
        setUserAttribute(pointNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
        setUserAttribute(pointNode, "mptFencePointIndex", UserAttributeType.INTEGER, pointIndex + 24)
        setUserAttribute(pointNode, "mptFenceGateSegment", UserAttributeType.INTEGER, 24)
        MPTPreviewManager.setPreviewAttribute(pointNode, "runtimeKey", "placeable:3:husbandryFence")
    end
    owner.placeablesCache[4].fenceControlPoints = {
        {runtimeKey = "placeable:3:husbandryFence", index = 25, name = "gatePoint_025_joint", editable = true, node = fenceGateStart, gateNode = fenceGateNode, gateSegmentIndex = 24, gatePartnerPointIndex = 26},
        {runtimeKey = "placeable:3:husbandryFence", index = 26, name = "gatePoint_026_end", editable = true, node = fenceGateEnd, gateNode = fenceGateNode, gateSegmentIndex = 24, gatePartnerPointIndex = 25}
    }
    ui.selectedRuntimeKey = "placeable:3"
    ui.selectedFencePointRuntimeKey = nil
    ui.selectedFencePointIndex = nil
    ui.selectedFenceGateRuntimeKey = "placeable:3"
    ui.selectedFenceGateSegmentIndex = 24
    ui:refreshWidgets(false, true)
    local fenceGateItem = ui.fenceGateItems["placeable:3#gate#24"]
    assertTrue(fenceGateItem ~= nil, "Complete gate was not added to the toolkit tree")
    assertEqual(fenceGateItem.label, "gate_024", "Toolkit gate label differs from the Scenegraph gate")
    assertEqual(ui.itemToFenceSeries[tostring(fenceGateItem)], nil,
        "Toolkit gate retained a stale fence-series mapping")
    assertFenceItemColor(fenceGateItem, "Gate row")
    assertEqual(#tree.children[tostring(ui.entryRootItems["placeable:3"])], 1, "Toolkit tree still exposes both overlapping gate points")
    assertEqual(tree.selectedItem, fenceGateItem, "Tree refresh did not restore the complete gate selection")
    tree:collapseItem(ui.entryRootItems["placeable:3"])
    assertTrue(ui:selectFromScenegraph("placeable:3", nil, nil, nil, 24),
        "Scenegraph gate could not be reselected in the toolkit tree")
    assertTrue(tree.expandedItems[tostring(ui.entryRootItems["placeable:3"])] == true,
        "Selecting a gate did not reveal it below the collapsed fence root")
    ui:onPlaceableChanged()
    assertEqual(owner.restoredScenegraphNode, fenceGateNode, "Toolkit gate selection did not select the complete Scenegraph gate")
    assertEqual(owner.lastJumpCandidate, fenceGateNode, "Toolkit selection did not pass the current node to Jump to")
    local replacementGateNode = createTransformGroup("gate_024_rebuilt")
    setUserAttribute(replacementGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
    setUserAttribute(replacementGateNode, "mptFenceGateSegment", UserAttributeType.INTEGER, 24)
    MPTPreviewManager.setPreviewAttribute(replacementGateNode, "runtimeKey", "placeable:3:husbandryFence")
    link(replacementGateNode, fenceGateStart)
    link(replacementGateNode, fenceGateEnd)
    delete(fenceGateNode)
    assertEqual(ui:refreshFenceNodeReferences(owner.placeablesCache[4], false), 1, "Targeted gate reference refresh found the wrong number of gates")
    assertEqual(ui.itemToFenceGate[tostring(fenceGateItem)].node, replacementGateNode, "Targeted gate reference refresh retained the deleted gate node")
    assertEqual(owner.placeablesCache[4].fenceControlPoints[1].gateNode, replacementGateNode, "First gate point retained the deleted gate node")
    assertEqual(owner.placeablesCache[4].fenceControlPoints[2].gateNode, replacementGateNode, "Second gate point retained the deleted gate node")
    fenceGateNode = replacementGateNode

    local appendedFenceEntry = {
        index = 6,
        runtimeKey = "placeable:appendedFence",
        uniqueId = "appendedFence",
        filename = "$data/placeables/appendedFence.xml",
        displayName = "Appended Fence",
        sourceType = "basegame",
        isFence = true,
        fenceControlPoints = {},
        status = {previewLoaded = true}
    }
    table.insert(owner.placeablesCache, appendedFenceEntry)
    owner.placeablesByRuntimeKey[appendedFenceEntry.runtimeKey] = appendedFenceEntry
    ui.selectedRuntimeKey = appendedFenceEntry.runtimeKey
    ui.selectedFenceGateRuntimeKey = nil
    ui.selectedFenceGateSegmentIndex = nil
    local fenceRootBeforeAppend = ui.entryRootItems["placeable:3"]
    assertTrue(ui:appendEntry(appendedFenceEntry), "Targeted fence entry insertion failed")
    assertEqual(ui.rootItems[#ui.rootItems], ui.entryRootItems[appendedFenceEntry.runtimeKey],
        "Appended root missing from next refresh")
    assertTrue(ui.entryRootItems[appendedFenceEntry.runtimeKey] ~= nil,
        "Targeted fence entry insertion created no tree root")
    assertEqual(tree.selectedItem, ui.entryRootItems[appendedFenceEntry.runtimeKey],
        "Targeted fence entry insertion did not select the new root")
    assertEqual(ui.entryRootItems["placeable:3"], fenceRootBeforeAppend,
        "Targeted fence entry insertion replaced an existing fence root")

    local preplacedParent = createTransformGroup("MPT_UI_PreplacedParent")
    local preplacedA = createTransformGroup("MPT_UI_PreplacedA")
    local preplacedB = createTransformGroup("MPT_UI_PreplacedB")
    link(preplacedParent, preplacedA)
    link(preplacedParent, preplacedB)
    local preplacedEntryA = {
        index = 7,
        runtimeKey = "placeable:4",
        uniqueId = "preplacedA",
        filename = "$mapdir$/preplacedA.xml",
        displayName = "Preplaced A",
        sourceType = "map",
        isPreplaced = true,
        sceneNode = preplacedA,
        status = {previewLoaded = true}
    }
    local preplacedEntryB = {
        index = 8,
        runtimeKey = "placeable:5",
        uniqueId = "preplacedB",
        filename = "$mapdir$/preplacedB.xml",
        displayName = "Preplaced B",
        sourceType = "map",
        isPreplaced = true,
        sceneNode = preplacedB,
        status = {previewLoaded = true}
    }
    table.insert(owner.placeablesCache, preplacedEntryA)
    table.insert(owner.placeablesCache, preplacedEntryB)
    owner.placeablesByRuntimeKey[preplacedEntryA.runtimeKey] = preplacedEntryA
    owner.placeablesByRuntimeKey[preplacedEntryB.runtimeKey] = preplacedEntryB
    ui.selectedRuntimeKey = nil
    ui.selectedFencePointRuntimeKey = nil
    ui.selectedFencePointIndex = nil
    ui:refreshWidgets(false, true)

    local section = {name = "Farm", key = "Farm:1"}
    owner.settings = {showGroups = true}
    owner.placeableGroups = {[7] = section}
    ui:refreshWidgets(false, true)
    assertTrue(ui.groups and not ui.groupWarning, "Scenegraph siblings must allow separate XML groups")
    assertEqual(ui.itemParents[tostring(ui.entryRootItems["placeable:4"])], ui.groupItems[section.key])
    assertEqual(ui.itemParents[tostring(ui.entryRootItems["placeable:5"])], nil)
    owner.placeableGroups = {[7] = section, [8] = section}
    ui:refreshWidgets(false, true)
    owner.settings.showComments = true
    owner.placeableNodes = {{kind = "comment", key = "comment:1", before = 8, text = " between siblings ", group = section}}
    ui:refreshWidgets(false, true)
    assertEqual(ui.itemParents[tostring(ui.commentItems["comment:1"])], ui.groupItems[section.key],
        "Comment between siblings became a Scenegraph child")
    owner.settings.showComments, owner.placeableNodes = false, nil
    local rows = tree.children[tostring(ui.groupItems[section.key])]
    assertEqual(rows[1], ui.entryRootItems["placeable:4"])
    assertEqual(rows[2], ui.commentItems["comment:1"])
    assertEqual(rows[3], ui.entryRootItems["placeable:5"])
    setUserAttribute(preplacedB, "boughtWithFarmlandOverwrite", UserAttributeType.BOOLEAN, false)
    setUserAttribute(preplacedB, "canBeDeletedOverwrite", UserAttributeType.BOOLEAN, true)
    assertTrue(ui:selectFromScenegraph("placeable:5"), "Scenegraph placeable could not be selected in the toolkit tree")
    assertEqual(tree.selectedItem, ui.entryRootItems["placeable:5"], "Scenegraph selection marked the wrong toolkit entry")
    setUserAttribute(preplacedA, "uniqueId", UserAttributeType.STRING, "preplacedA")
    local preplacedGeometry = createTransformGroup("MPT_UI_PreplacedGeometry")
    link(preplacedA, preplacedGeometry)
    local previewWrapper = createTransformGroup("MPT_UI_PreviewWrapper")
    local previewGeometry = createTransformGroup("MPT_UI_PreviewGeometry")
    link(previewWrapper, previewGeometry)
    MPTPreviewManager.setPreviewAttribute(previewWrapper, "runtimeKey", "placeable:0")
    local fencePoint = createTransformGroup("MPT_UI_FencePoint")
    setUserAttribute(fencePoint, "mptFencePoint", UserAttributeType.BOOLEAN, true)
    setUserAttribute(fencePoint, "mptFencePointIndex", UserAttributeType.INTEGER, 7)
    MPTPreviewManager.setPreviewAttribute(fencePoint, "runtimeKey", "placeable:3")
    local selectionContext = {
        placeablesByRuntimeKey = owner.placeablesByRuntimeKey,
        placeablesByUniqueId = {preplacedA = preplacedEntryA},
        selectedPlaceableUniqueId = "fenceSelection",
        selectedPlaceableRuntimeKey = "placeable:3",
        ui = ui
    }
    local resolvedRuntimeKey = toolkit.getToolkitSelectionTarget(selectionContext, previewGeometry)
    assertEqual(resolvedRuntimeKey, "placeable:0", "Preview child selection did not resolve to its toolkit entry")
    resolvedRuntimeKey = toolkit.getToolkitSelectionTarget(selectionContext, preplacedGeometry)
    assertEqual(resolvedRuntimeKey, "placeable:4", "Preplaced child selection did not resolve through the uniqueId")
    local resolvedFenceRuntimeKey, resolvedPointRuntimeKey, resolvedPointIndex = toolkit.getToolkitSelectionTarget(selectionContext, fencePoint)
    assertEqual(resolvedFenceRuntimeKey, "placeable:3", "Fencepoint selection resolved the wrong toolkit entry")
    assertEqual(resolvedPointRuntimeKey, "placeable:3", "Fencepoint selection lost its runtime key")
    assertEqual(resolvedPointIndex, 7, "Fencepoint selection lost its point index")
    local resolvedGateRuntimeKey, _, _, resolvedGateSegmentIndex = toolkit.getToolkitSelectionTarget(selectionContext, fenceGateStart)
    assertEqual(resolvedGateRuntimeKey, "placeable:3", "Gate-point selection resolved the wrong toolkit entry")
    assertEqual(resolvedGateSegmentIndex, 24, "Gate-point selection did not resolve the complete gate")
    local selectionSeriesNode = createTransformGroup("MPT_UI_SelectionFenceSeries")
    setUserAttribute(selectionSeriesNode, "mptFenceSeries", UserAttributeType.BOOLEAN, true)
    setUserAttribute(selectionSeriesNode, "mptFenceSeriesIndex", UserAttributeType.INTEGER, 1)
    MPTPreviewManager.setPreviewAttribute(selectionSeriesNode, "runtimeKey", "placeable:3")
    local resolvedSeriesRuntimeKey, _, _, _, resolvedSeriesIndex = toolkit.getToolkitSelectionTarget(selectionContext, selectionSeriesNode)
    assertEqual(resolvedSeriesRuntimeKey, "placeable:3", "Fence-series selection resolved the wrong toolkit entry")
    assertEqual(resolvedSeriesIndex, 1, "Fence-series selection lost its series index")
    assertTrue(ui:selectFromScenegraph("placeable:3", nil, nil, nil, 24), "Scenegraph gate could not be selected in the toolkit tree")
    assertEqual(tree.selectedItem, ui.fenceGateItems["placeable:3#gate#24"], "Scenegraph gate selection marked the wrong toolkit item")

    selectionContext.selectScenegraphNodeFromUI = toolkit.selectScenegraphNodeFromUI
    selectionContext.getToolkitSelectionTarget = toolkit.getToolkitSelectionTarget
    selectionContext.setUIError = function(_, message) error(message) end
    clearSelection()
    assertTrue(toolkit.queueScenegraphNodeSelection(selectionContext, fenceGateNode), "Deferred gate selection was not queued")
    toolkit.updateSelectionFromScenegraph(selectionContext)
    assertEqual(getSelection(0), fenceGateNode, "Deferred gate selection did not select the rebuilt gate")
    clearSelection()
    toolkit.updateSelectionFromScenegraph(selectionContext)
    assertEqual(getSelection(0), fenceGateNode, "A delayed clear overrode the deferred gate selection")
    assertTrue(selectionContext.pendingScenegraphSelection == nil, "Deferred gate selection remained queued after confirmation")

    assertTrue(toolkit.queueScenegraphNodeSelection(selectionContext, fenceGateNode), "Second deferred gate selection was not queued")
    M79Utils.selectAndRefresh(previewGeometry)
    toolkit.updateSelectionFromScenegraph(selectionContext)
    assertEqual(getSelection(0), previewGeometry, "Deferred gate selection overrode a later user selection")
    assertTrue(selectionContext.pendingScenegraphSelection == nil, "Obsolete deferred gate selection was not cancelled")

    assertTrue(toolkit.queueScenegraphNodeSelection(selectionContext, fenceGateNode), "Same-fence selection test could not queue the gate")
    M79Utils.selectAndRefresh(selectionSeriesNode)
    toolkit.updateSelectionFromScenegraph(selectionContext)
    assertEqual(getSelection(0), selectionSeriesNode, "Deferred gate selection overrode a section of the same fence")
    assertTrue(selectionContext.pendingScenegraphSelection == nil, "Deferred selection on the same fence was not cancelled")

    ui.selectedUniqueId = "fenceSelection"
    ui.selectedRuntimeKey = "placeable:3"
    ui.selectedFencePointRuntimeKey = "placeable:3"
    ui.selectedFencePointIndex = 7
    ui.selectedFenceSeriesRuntimeKey = "placeable:3"
    ui.selectedFenceSeriesIndex = 1
    toolkit.clearSelectionFromScenegraph(selectionContext)
    assertTrue(selectionContext.selectedPlaceableUniqueId == nil, "Cleared GE selection retained the toolkit uniqueId")
    assertTrue(selectionContext.selectedPlaceableRuntimeKey == nil, "Cleared GE selection retained the blue fence selection")
    assertTrue(ui.selectedRuntimeKey == nil, "Cleared GE selection retained the UI placeable selection")
    assertTrue(ui.selectedFencePointRuntimeKey == nil and ui.selectedFencePointIndex == nil, "Cleared GE selection retained the fence-point selection")
    assertTrue(ui.selectedFenceGateRuntimeKey == nil and ui.selectedFenceGateSegmentIndex == nil, "Cleared GE selection retained the fence-gate selection")
    assertTrue(ui.selectedFenceSeriesRuntimeKey == nil and ui.selectedFenceSeriesIndex == nil, "Cleared GE selection retained the fence-series selection")

    clearSelection()
    delete(previewWrapper)
    delete(fencePoint)
    delete(selectionSeriesNode)
    delete(fenceGateNode)
    delete(preplacedParent)
end

function MPTTest:testPlaceableCreatorPaths()
    assertEqual(MPTPlaceableCreator.getDialogDirectory("D:/External/FS25_Sheds.ZIP"), "D:/External",
        "ZIP picker must remember the real source directory")
    assertTrue(MPTModArchive.isArchiveItemPath("sheds/small.XML"), "Nested ZIP placeable rejected")
    for _, path in ipairs({"../outside.xml", "nested/../../outside.xml", "D:/outside.xml",
        "/outside.xml", "$data/placeable.xml", "nested/file.i3d"}) do
        assertTrue(not MPTModArchive.isArchiveItemPath(path), "Invalid ZIP item accepted: " .. path)
    end
    assertTrue(MPTPlaceableCreator ~= nil, "MPTPlaceableCreator is not loaded")

    local dialogToolkit = {
        settings = {
            lastPlaceableConfig = "D:/MPTMap/config/placeables.xml",
            lastSavegamePlaceablesConfig = "D:/MPTSavegames/savegame15/placeables.xml",
            lastModPlaceableConfig = "D:/MPTMods/FS25_ModA/mod.xml",
            lastPreplacedPlaceableConfig = "D:/MPTMap/placeables/map.xml"
        }
    }
    local displayedToolkit = {
        settings = {
            placeablesConfigFilename = "D:/Settings/placeables.xml"
        },
        placeablesConfigFilenameText = {
            getValue = function()
                return "D:/Displayed/placeables.xml"
            end
        }
    }
    assertEqual(
        MPTPlaceableCreator.getDisplayedPath(displayedToolkit, "placeablesConfigFilenameText", "placeablesConfigFilename"),
        "D:/Displayed/placeables.xml",
        "Savegame import did not read the currently displayed map XML path"
    )
    assertEqual(
        MPTPlaceableCreator.getDisplayedPath(displayedToolkit, "missingWidget", "placeablesConfigFilename"),
        "D:/Settings/placeables.xml",
        "Displayed path fallback did not use the settings value"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogDirectory("D:\\MPTMap\\config\\placeables.xml"),
        "D:/MPTMap/config",
        "Browse XML did not derive the directory from the displayed XML path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogDirectory("D:/MPTMap/config"),
        "D:/MPTMap/config",
        "Browse XML changed an existing directory path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath(dialogToolkit, "lastModPlaceableConfig", "D:/DisplayedMods", "D:/FallbackMap"),
        "D:/MPTMods/FS25_ModA",
        "Mod placeable dialog did not derive the directory from its own remembered XML path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath(dialogToolkit, "lastPreplacedPlaceableConfig", "D:/DisplayedMap/placeables.xml", "D:/FallbackMap"),
        "D:/MPTMap/placeables",
        "Preplaced dialog did not derive the directory from its own remembered XML path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath(dialogToolkit, "lastPlaceableConfig", "D:/DisplayedMap/placeables.xml", "D:/Map"),
        "D:/MPTMap/config",
        "Browse XML dialog did not derive the directory from its own remembered XML path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath(dialogToolkit, "lastSavegamePlaceablesConfig", "", "D:/Map"),
        "D:/MPTSavegames/savegame15",
        "Savegame import dialog did not use its own remembered directory"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastModPlaceableConfig", "D:/DisplayedMods", "D:/Map"),
        "D:/DisplayedMods",
        "Mod placeable dialog did not use the extracted mods folder"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastModPlaceableConfig", "", "D:/Map"),
        "D:/Map",
        "Mod placeable dialog did not fall back to the map path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastPreplacedPlaceableConfig", "D:/Map", "E:/Game/data"),
        "D:/Map",
        "Preplaced dialog did not use the map path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastPreplacedPlaceableConfig", "", "E:/Game/data"),
        "E:/Game/data",
        "Preplaced dialog did not fall back to the game data path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastPlaceableConfig", "D:/DisplayedMap", "D:/Map"),
        "D:/DisplayedMap",
        "Browse XML dialog did not use the directory of the displayed placeables path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastPlaceableConfig", "", "D:/Map"),
        "D:/Map",
        "Browse XML dialog did not fall back to the map path"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastSavegamePlaceablesConfig", "D:/Savegames", "D:/Map"),
        "D:/Savegames",
        "Savegame import dialog did not use the savegame fallback"
    )
    assertEqual(
        MPTPlaceableCreator.getDialogStartPath({settings = {}}, "lastSavegamePlaceablesConfig", "", "D:/Map"),
        "D:/Map",
        "Savegame import dialog did not fall back to the map path"
    )

    local selected, classifyError = MPTPlaceableCreator.classifyModXmlPath(
        "D:/MPTMods/FS25_TestMod/placeables/test.xml",
        "D:/MPTMods"
    )
    assertTrue(selected ~= nil, "Valid extracted-mod XML was rejected: " .. tostring(classifyError))
    assertEqual(selected.modName, "FS25_TestMod", "Mod name was classified incorrectly")
    assertEqual(selected.relativeFilename, "placeables/test.xml", "Mod-relative XML path was classified incorrectly")
    assertEqual(selected.gameFilename, "$moddir$FS25_TestMod/placeables/test.xml", "Game XML path was built incorrectly")

    local outsideSelection, outsideError = MPTPlaceableCreator.classifyModXmlPath(
        "D:/OtherMods/FS25_TestMod/placeables/test.xml",
        "D:/MPTMods"
    )
    assertTrue(outsideSelection == nil and not string.isNilOrWhitespace(outsideError), "XML outside extracted mods folder was accepted")

    local fakeToolkit = {
        settings = {
            modDescFilename = "D:/MPTMap/modDesc.xml"
        }
    }
    local mapFilename, mapSource = MPTPlaceableCreator.convertPreplacedPath(
        fakeToolkit,
        "D:/MPTMap/maps/mapEU/placeables/test.xml"
    )
    assertEqual(mapFilename, "maps/mapEU/placeables/test.xml", "Map placeable path was converted incorrectly")
    assertEqual(mapSource, "map", "Map placeable source type was classified incorrectly")

    local gameFilename, gameSource = MPTPlaceableCreator.convertPreplacedPath(
        fakeToolkit,
        M79Utils.joinPath(EditorUtils.getGameBasePath(), "data/placeables/test/test.xml")
    )
    assertEqual(gameFilename, "$data/placeables/test/test.xml", "Basegame placeable path was converted incorrectly")
    assertEqual(gameSource, "basegame", "Basegame placeable source type was classified incorrectly")

    local sceneFilename = MPTPlaceableCreator.getConvertedSceneFilename
    local bare = "data/placeables/test/test.xml"
    local source = {sourceType = "basegame", filename = bare}
    assertEqual(sceneFilename(source), gameFilename, "Converted basegame source must use the same path as direct placement")
    assertEqual(source.filename, bare, "Conversion must preserve the XML baseline")
    source.filename = "Data\\placeables\\test\\Test.xml"
    assertEqual(sceneFilename(source), "$data/placeables/test/Test.xml", "Conversion lost filename case or separator")
    source.filename = gameFilename
    assertEqual(sceneFilename(source), gameFilename, "Conversion added a second game prefix")
    assertEqual(sceneFilename({sourceType = "map", filename = bare}), bare, "Conversion rewrote map-local data")
    assertEqual(sceneFilename({sourceType = "map", filename = mapFilename}), mapFilename, "Conversion changed the map path")

    local convertible, conversionError = MPTPlaceableCreator.canConvertEntry({
        sourceType = "basegame",
        filename = "$data/placeables/test/test.xml"
    })
    assertTrue(convertible, "Valid Basegame placeable was rejected: " .. tostring(conversionError))
    local modConvertible = MPTPlaceableCreator.canConvertEntry({
        sourceType = "mod",
        filename = "$moddir$FS25_Test/test.xml"
    })
    assertTrue(not modConvertible, "Mod placeable was accepted for preplaced conversion")
    local husbandryConvertible, husbandryError = MPTPlaceableCreator.canConvertEntry({
        sourceType = "basegame",
        filename = "$data/placeables/test/husbandry.xml",
        hasHusbandryFence = true
    })
    assertTrue(husbandryConvertible, "Basegame husbandry was rejected: " .. tostring(husbandryError))
    local mapHusbandryConvertible, mapHusbandryError = MPTPlaceableCreator.canConvertEntry({
        sourceType = "map",
        filename = "maps/test/husbandry.xml",
        hasHusbandryFence = true
    })
    assertTrue(mapHusbandryConvertible, "Map husbandry was rejected: " .. tostring(mapHusbandryError))
    local modHusbandryConvertible = MPTPlaceableCreator.canConvertEntry({
        sourceType = "mod",
        filename = "$moddir$FS25_Test/husbandry.xml",
        hasHusbandryFence = true
    })
    assertTrue(not modHusbandryConvertible, "Mod husbandry was accepted for preplaced conversion")
    local fenceConvertible = MPTPlaceableCreator.canConvertEntry({
        sourceType = "map",
        filename = "maps/test/fence.xml",
        isFence = true
    })
    assertTrue(not fenceConvertible, "Fence placeable was accepted for destructive conversion")
    local riceFieldConvertible = MPTPlaceableCreator.canConvertEntry({
        sourceType = "basegame",
        filename = "$data/placeables/test/riceField.xml",
        isRiceField = true
    })
    assertTrue(not riceFieldConvertible, "Rice field was accepted for destructive conversion")
end

function MPTTest:testRestrictionRecoveryGuidance()
    local _, missingFolderError = MPTPlaceableCreator.classifyModXmlPath(
        "D:/MPTMods/FS25_TestMod/placeables/test.xml",
        ""
    )
    assertTrue(
        hasMessage(missingFolderError, "modsNotSet"),
        "Missing extracted-mod folder restriction did not name its recovery path"
    )

    local _, outsideFolderError = MPTPlaceableCreator.classifyModXmlPath(
        "D:/OtherMods/FS25_TestMod/placeables/test.xml",
        "D:/MPTMods"
    )
    assertTrue(
        hasMessage(outsideFolderError, "outsideMods"),
        "Outside-folder restriction did not name the valid source location"
    )

    local duplicateConvertible, duplicateError = MPTPlaceableCreator.canConvertEntry({
        sourceType = "map",
        filename = "maps/test/placeable.xml",
        status = {duplicateUniqueId = true}
    })
    assertTrue(not duplicateConvertible, "Duplicate uniqueId remained convertible")
    assertTrue(
        hasMessage(duplicateError, "duplicateSelected"),

        "Duplicate uniqueId restriction did not name validation and reload"
    )

    local _, gateContextError = MPTFenceGateEditor.analyze(nil, nil, false, nil, nil)
    assertTrue(
        hasMessage(gateContextError, "gateContext"),
        "Gate insertion context restriction did not name reload"
    )

    local _, gateOpenError = MPTFencePreview.getOpenedSeriesBreak({}, {
        editable = true,
        kind = "joint",
        beforeSegmentIndex = 1,
        afterSegmentIndex = 2,
        gateSegmentIndex = 1
    })
    assertTrue(
        hasMessage(gateOpenError, "gateJoint"),
        "Gate-joint opening restriction did not name the supported selection"
    )

    local boundary = {
        editable = true,
        beforeSegmentIndex = 1,
        afterSegmentIndex = nil,
        seriesIndex = 1,
        position = "0 0 0"
    }
    local _, boundaryError = MPTFencePreview.findSeriesJoinCandidate({boundary}, boundary)
    assertTrue(
        hasMessage(boundaryError, "noMatch"),
        "Fence-boundary restriction did not name the corrective movement"
    )

    local _, sameFileError = MPTSavegameImporter.analyze(
        "D:/MPT/map/placeables.xml",
        "D:/MPT/map/placeables.xml"
    )
    assertTrue(
        hasMessage(sameFileError, "sameSource"),
        "Savegame source restriction did not name the correct source file"
    )
end

function MPTTest:testCreatorTreeRefreshLifecycle()
    local entry = {
        runtimeKey = "placeable:refreshLifecycle",
        uniqueId = "mptRefreshLifecycle",
        hasHusbandryFence = true,
        status = {previewLoaded = false}
    }
    local cacheLoads, previewRebuilds, previewIndexRefreshes = 0, 0, 0
    local selections, fallbackTreeRefreshes, husbandryFenceLoads = 0, 0, 0
    local toolkit = {
        placeablesByUniqueId = {},
        loadPlaceablesCache = function(self, options)
            cacheLoads = cacheLoads + 1
            assertTrue(options ~= nil and options.suppressUIRefresh == true,
                "Creator cache reload did not suppress the premature tree rebuild")
            self.placeablesByUniqueId[entry.uniqueId] = entry
            return true
        end,
        recreateModPlaceableNodeFromConfig = function(self, refreshedEntry)
            previewRebuilds = previewRebuilds + 1
            assertEqual(refreshedEntry, entry, "Creator rebuilt the wrong cache entry")
            refreshedEntry.status.previewLoaded = true
            return true, 4711
        end,
        loadHusbandryFencePreviews = function(_, entries)
            husbandryFenceLoads = husbandryFenceLoads + 1
            assertEqual(entries[1], entry, "Creator loaded the husbandry fence for the wrong entry")
            return {loaded = 1, existing = 0, failed = 0}
        end,
        refreshPreviewNodeIndex = function()
            previewIndexRefreshes = previewIndexRefreshes + 1
        end,
        ui = {
            selectPlaceableByUniqueId = function(_, uniqueId)
                selections = selections + 1
                assertEqual(uniqueId, entry.uniqueId, "Creator selected the wrong new placeable")
                return true
            end,
            refreshWidgets = function()
                fallbackTreeRefreshes = fallbackTreeRefreshes + 1
            end
        }
    }

    local ok, result = MPTPlaceableCreator.finalizeAddedModPlaceable(toolkit, entry.uniqueId)
    assertTrue(ok, "Creator refresh lifecycle failed: " .. tostring(result))
    assertEqual(result.entry, entry, "Creator refresh lifecycle returned the wrong entry")
    assertEqual(result.node, 4711, "Creator refresh lifecycle returned the wrong preview node")
    assertEqual(cacheLoads, 1, "Creator reloaded the cache more than once")
    assertEqual(previewRebuilds, 1, "Creator rebuilt the new preview more than once")
    assertEqual(previewIndexRefreshes, 0, "Creator repeated the global preview-index scan")
    assertEqual(husbandryFenceLoads, 1, "Creator did not load the new mod-stall fence preview")
    assertEqual(selections, 1, "Creator did not perform exactly one final tree selection refresh")
    assertEqual(fallbackTreeRefreshes, 0, "Successful creator path performed a fallback tree refresh")

    entry.status.previewLoaded = false
    toolkit.recreateModPlaceableNodeFromConfig = function()
        previewRebuilds = previewRebuilds + 1
        return false, "fixture preview failure"
    end
    local failed, failureMessage = MPTPlaceableCreator.finalizeAddedModPlaceable(toolkit, entry.uniqueId)
    assertTrue(not failed and tostring(failureMessage):find("fixture preview failure", 1, true) ~= nil,
        "Creator preview failure was not propagated")
    assertEqual(selections, 1, "Failed creator path selected an unavailable preview")
    assertEqual(fallbackTreeRefreshes, 1, "Failed creator path did not expose the unloaded cache entry exactly once")
    assertEqual(previewIndexRefreshes, 0, "Failed creator path repeated the global preview-index scan")
end

function MPTTest:testImportOwner(layout)
    local folder = getAppDataPath() .. "mpt_import_owner_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999)) .. "/"
    local root = folder .. "FS25_MyMap/"
    local source = folder .. "source.xml"
    local ok, err = pcall(function()
        createFolder(folder)
        createFolder(root)
        createFolder(root .. "placeables")
        local path = root
        for part in layout:gmatch("[^/]+") do
            path = path .. part .. "/"
            createFolder(path)
        end
        local target = path .. "placeables.xml"
        createTestXml(target, "placeables")
        createTestXml(root .. "modDesc.xml", "modDesc")
        createTestXml(root .. "placeables/well.xml", "placeable")
        createTestXml(source, "placeables", function(file)
            for i, mod in ipairs({"FS25_MyMap", "FS25_External", "FS25_Wrong"}) do
                local key = "placeables.placeable(" .. (i - 1) .. ")"
                file:setString(key .. "#uniqueId", "well" .. i)
                file:setString(key .. "#modName", mod)
                file:setString(key .. "#filename", "$moddir$" .. (i == 3 and "FS25_MyMap" or mod) .. "/placeables/well.xml")
            end
        end)
        local plan, reason = MPTSavegameImporter.analyze(source, target)
        assertTrue(plan, tostring(reason))
        local rows = plan.missingEntries
        assertEqual(rows[1].importFilename, "placeables/well.xml")
        assertTrue(rows[1].importModName == nil)
        for i = 2, 3 do
            assertEqual(rows[i].importFilename, rows[i].filename, "Rewrote a foreign reference")
            assertEqual(rows[i].importModName, rows[i].modName, "Lost a foreign dependency")
        end
        createTestXml(root .. "placeables/modDesc.xml", "modDesc")
        local nested = assert(MPTSavegameImporter.analyze(source, target))
        assertTrue(not nested.missingEntries[1].importAsMapPlaceable, "Crossed a nested mod boundary")
    end)
    deleteTestFolder(folder)
    if not ok then error(err, 0) end
end

function MPTTest:testDuplicatePreplacedGuards(toolkit, callback)
    local entry
    for _, row in ipairs(toolkit.placeablesCache) do
        if row.isPreplaced and row.sceneNode and not row.ambiguousDetailNode then entry = row break end
    end
    assertTrue(entry, "Expected a real preplaced root on the standard test map")
    local path = toolkit.settings.placeablesConfigFilename
    local before = assert(MPTXmlTransaction.readPlaceablesState(path, "mptGuardBefore"))
    local duplicate = createTransformGroup("MPT_Duplicate_Test")
    local ok, reason = pcall(function()
        local plan = assert(MPTPlaceableDeleter.analyze(path, entry.uniqueId))
        assertTrue(MPTPlaceableDeleter.checkSceneNode(entry))
        assertTrue(toolkit:validatePreplacedSynchronizationForImport())
        link(callback and getRootNode() or entry.sceneNode, duplicate)
        setUserAttribute(duplicate, "uniqueId", UserAttributeType.STRING, entry.uniqueId)
        if callback then setUserAttribute(duplicate, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate") end
        -- Do not reload: simulate a node appearing after confirmation.
        assertTrue(not MPTPlaceableDeleter.checkSceneNode(entry), "Accepted a stale target")
        local blocked = setmetatable({createPlaceablesXmlBackup = function() error("Reached XML backup") end},
            {__index = toolkit})
        local deleted, err = MPTPlaceableDeleter.execute(blocked, plan, true, entry)
        assertTrue(not deleted and hasMessage(err, "ambiguous"), "Deletion reached the XML writer")
        local allowed, _, sync = toolkit:validatePreplacedSynchronizationForImport()
        assertTrue(not allowed and #sync.duplicateSceneUniqueIds == 1, "Import accepted a duplicate")
        local after = assert(MPTXmlTransaction.readPlaceablesState(path, "mptGuardAfter"))
        assertTrue(before.snapshot == after.snapshot and entityExists(entry.sceneNode) and entityExists(duplicate))
    end)
    clearSelection()
    if entityExists(duplicate) then delete(duplicate) end
    if not ok then error(reason, 0) end
    assertTrue(MPTPlaceableDeleter.checkSceneNode(entry))
    assertTrue(toolkit:validatePreplacedSynchronizationForImport())
end

function MPTTest:testSavegamePlaceableImport(toolkit)
    assertTrue(MPTSavegameImporter ~= nil, "MPTSavegameImporter is not loaded")
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local testRoot = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_savegame_import_" .. suffix)
    local mapRoot = testRoot .. "FS25_MPT_Map/"
    local sourceFilename = testRoot .. "savegamePlaceables.xml"
    local targetFilename = mapRoot .. "maps/mapEU/config/placeables.xml"
    local mapLocalPlaceableFilename = mapRoot .. "placeables/nl1622/nl1622.xml"
    local backupFolder = testRoot .. "backups/"
    local backupFilename = nil
    local originalBackupFolder = toolkit.settings.backupFolder
    do
        local _, unavailable = MPTXmlTransaction.updateDependencies({})
        local _, empty = MPTXmlTransaction.updateDependencies({CheckDependencies = function() end})
        local _, failure = MPTXmlTransaction.updateDependencies({CheckDependencies = function() error("test failure") end})
        assertTrue(hasMessage(unavailable, "noDependencyUpdate"), "Missing dependency callback was not reported")
        assertTrue(hasMessage(empty, "noDependencyResult"), "Empty dependency result was not reported")
        assertTrue(failure:find("test failure", 1, true) ~= nil, "Dependency error was lost after XML commit")
    end
    local originalCheckDependencies = toolkit.CheckDependencies
    local dependencyUpdateCount = 0
    local sharedIdentity = "0123456789abcdef0123456789abcdef"
    toolkit.CheckDependencies = function(_, options)
        assertTrue(options ~= nil and options.suppressMessage, "Savegame import dependency update was not silent")
        dependencyUpdateCount = dependencyUpdateCount + 1
        return {added = 1, unused = 0, filename = "D:/MPTMap/modDesc.xml"}
    end
    createFolder(testRoot)
    createFolder(mapRoot)
    createFolder(mapRoot .. "maps")
    createFolder(mapRoot .. "maps/mapEU")
    createFolder(mapRoot .. "maps/mapEU/config")
    createFolder(mapRoot .. "placeables")
    createFolder(mapRoot .. "placeables/nl1622")
    createFolder(backupFolder)

    local ok, err = pcall(function()
        createTestXml(mapRoot .. "modDesc.xml", "modDesc")
        createTestXml(mapLocalPlaceableFilename, "placeable")
        -- An external mod with the same relative filename must stay external.
        createTestXml(mapRoot .. "placeable.xml", "placeable")
        local target = XMLFile.create("mptSavegameImportTargetTest", targetFilename, "placeables")
        assertTrue(target ~= nil, "Could not create map target XML")
        target:setInt("placeables#version", 2)
        target:setString("placeables.placeable(0)#uniqueId", "preplaced_targetExisting_" .. sharedIdentity)
        target:setString("placeables.placeable(0)#filename", "$mapdir$/targetExisting.xml")
        target:setString("placeables.placeable(0).customImage#filename", "$mapdir$/targetExisting.dds")
        target:setString("placeables.placeable(1)#uniqueId", "mptMapOnlyPlaceable")
        target:setString("placeables.placeable(1)#filename", "$mapdir$/mapOnly.xml")
        target:save()
        target:delete()
        markTestSections(targetFilename)

        local source = XMLFile.create("mptSavegameImportSourceTest", sourceFilename, "placeables")
        assertTrue(source ~= nil, "Could not create savegame source XML")
        source:setInt("placeables#version", 1)
        source:setString("placeables.placeable(0)#uniqueId", "placeable" .. sharedIdentity)
        source:setString("placeables.placeable(0)#filename", "$mapdir$/mustNotOverwrite.xml")
        source:setString("placeables.placeable(1)#uniqueId", "mptImportedFence")
        source:setString("placeables.placeable(1)#filename", "$data/placeables/test/fence.xml")
        source:setString("placeables.placeable(1)#position", "1.000 2.000 3.000")
        source:setFloat("placeables.placeable(1)#age", 0)
        source:setFloat("placeables.placeable(1)#price", 106000)
        source:setInt("placeables.placeable(1)#farmId", 1)
        source:setBool("placeables.placeable(1)#boughtWithFarmlandOverwrite", false)
        source:setString("placeables.placeable(1).newFence.segment(0)#start", "1 2 3")
        source:setString("placeables.placeable(1).newFence.segment(0)#end", "4 5 6")
        source:setString("placeables.placeable(1).newFence.segment(0)#id", "SEGMENT")
        source:setString("placeables.placeable(1).newFence.segment(0).animatedObject(0)#id", "door01")
        source:setFloat("placeables.placeable(1).newFence.segment(0).animatedObject(0)#time", 0.5)
        source:setString("placeables.placeable(2)#uniqueId", "mptImportedProduction")
        source:setString("placeables.placeable(2)#modName", "FS25_MPT_ImportTest")
        source:setString("placeables.placeable(2)#filename", "$moddir$FS25_MPT_ImportTest/placeable.xml")
        source:setFloat("placeables.placeable(2).productionPoint.production(0)#productionFactor", 0.75)
        source:setInt("placeables.placeable(2).productionPoint.storage#farmId", 1)
        source:setString("placeables.placeable(3)#uniqueId", "mptImportedMapSilo")
        source:setString("placeables.placeable(3)#modName", "FS25_MPT_Map")
        source:setString("placeables.placeable(3)#filename", "$moddir$FS25_MPT_Map/placeables/nl1622/nl1622.xml")
        source:setString("placeables.placeable(3).silo.storage(0)#index", "1")
        source:save()
        source:delete()

        local plan, planError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
        assertTrue(plan ~= nil, "Savegame import analysis failed: " .. tostring(planError))
        assertEqual(plan.sourceCount, 4, "Savegame import source count differs")
        assertEqual(plan.targetCount, 2, "Savegame import target count differs")
        assertEqual(plan.existingCount, 1, "Existing savegame placeable was not detected")
        assertEqual(plan.mapOnlyCount, 1, "Map-only placeable count differs")
        assertEqual(plan.missingCount, 3, "Missing savegame placeable count differs")

        assertTrue(plan.sourceEntries[1].importedSnapshot == nil and plan.targetEntries[1].importedSnapshot == nil,
            "Import normalization should skip existing source and target entries")
        assertTrue(plan.missingEntries[1].importedSnapshot ~= nil, "Missing import verification snapshot")
        toolkit.settings.backupFolder = backupFolder
        local imported, result = MPTSavegameImporter.execute(toolkit, plan)
        assertTrue(imported, "Savegame import failed: " .. tostring(result))
        assertEqual(result.imported, 3, "Unexpected number of imported savegame placeables")
        assertEqual(result.existing, 1, "Unexpected number of existing savegame placeables")
        assertEqual(dependencyUpdateCount, 1, "Savegame import did not update dependencies exactly once")
        assertTrue(result.dependencySummary ~= nil and result.dependencySummary.added == 1, "Dependency update result is missing")
        assertTrue(result.dependencyError == nil, "Successful dependency update reported an error")
        backupFilename = result.backupFilename
        assertTrue(not string.isNilOrWhitespace(backupFilename) and fileExists(backupFilename), "Savegame import backup is missing")

        local verify = XMLFile.load("mptVerifySavegameImportTest", targetFilename)
        assertTrue(verify ~= nil, "Could not verify imported map XML")
        assertEqual(verify:getNumOfElements("placeables.placeable"), 5, "Imported map XML placeable count differs")
        assertEqual(
            verify:getString("placeables.placeable(0)#uniqueId"),
            "preplaced_targetExisting_" .. sharedIdentity,
            "Prefix-insensitive import changed the existing map uniqueId"
        )
        assertEqual(verify:getString("placeables.placeable(0)#filename"), "$mapdir$/targetExisting.xml", "Existing map placeable was overwritten")
        assertEqual(verify:getString("placeables.placeable(1)#filename"), "$mapdir$/mapOnly.xml", "Map-only placeable was overwritten")
        assertEqual(verify:getString("placeables.placeable(2).newFence.segment(0)#id"), "SEGMENT", "Nested fence data was not imported")
        assertEqual(verify:getString("placeables.placeable(2).newFence.segment(0).animatedObject(0)#id"), "door01", "Nested animated-object data was not imported")
        assertTrue(not verify:hasProperty("placeables.placeable(2)#age"), "Savegame age was imported")
        assertTrue(not verify:hasProperty("placeables.placeable(2)#price"), "Savegame price was imported")
        assertTrue(not verify:hasProperty("placeables.placeable(2)#farmId"), "Savegame farmId was imported")
        assertTrue(verify:getBool("placeables.placeable(2)#boughtWithFarmlandOverwrite"), "boughtWithFarmlandOverwrite was not set")
        assertEqual(verify:getString("placeables.placeable(3)#modName"), "FS25_MPT_ImportTest", "Imported modName is missing")
        assertTrue(math.abs(verify:getFloat("placeables.placeable(3).productionPoint.production(0)#productionFactor") - 0.75) < 0.000001, "Unknown nested production data was not imported")
        assertTrue(verify:hasProperty("placeables.placeable(3).productionPoint.storage"), "Nested storage element was removed with farmId")
        assertTrue(not verify:hasProperty("placeables.placeable(3).productionPoint.storage#farmId"), "Nested savegame farmId was imported")
        assertTrue(not verify:hasProperty("placeables.placeable(4)#modName"), "Map-local savegame placeable retained its modName")
        assertEqual(verify:getString("placeables.placeable(4)#filename"), "placeables/nl1622/nl1622.xml", "Map-local savegame placeable filename was not normalized")
        assertEqual(verify:getString("placeables.placeable(4).silo.storage(0)#index"), "1", "Map-local savegame placeable subtree changed")
        verify:delete()

        local repeatedPlan, repeatedError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
        assertTrue(repeatedPlan ~= nil, "Repeated savegame analysis failed: " .. tostring(repeatedError))
        assertEqual(repeatedPlan.missingCount, 0, "Repeated savegame import still reports missing entries")
        local repeated, repeatedResult = MPTSavegameImporter.execute(toolkit, repeatedPlan)
        assertTrue(repeated, "Repeated no-op savegame import failed: " .. tostring(repeatedResult))
        assertEqual(repeatedResult.imported, 0, "Repeated savegame import created duplicates")
        assertTrue(repeatedResult.backupFilename == nil, "Repeated no-op savegame import created a backup")
        assertEqual(dependencyUpdateCount, 1, "Repeated no-op savegame import updated dependencies")

        local duplicateSource = XMLFile.load("mptSavegameImportDuplicateIdentity", sourceFilename)
        assertTrue(duplicateSource ~= nil, "Could not prepare duplicate savegame identity fixture")
        duplicateSource:setString("placeables.placeable(4)#uniqueId", "preplaced_duplicate_" .. sharedIdentity)
        duplicateSource:setString("placeables.placeable(4)#filename", "$data/placeables/test/duplicate.xml")
        duplicateSource:save()
        duplicateSource:delete()
        local duplicatePlan, duplicateError = MPTSavegameImporter.analyze(sourceFilename, targetFilename)
        assertTrue(duplicatePlan == nil, "Savegame import accepted a duplicate generated uniqueId identity")
        assertTrue(
            hasMessage(duplicateError, "savegameHash"),
            "Duplicate savegame identity did not report its cause"
        )
    end)

    toolkit.settings.backupFolder = originalBackupFolder
    toolkit.CheckDependencies = originalCheckDependencies
    deleteTestFolder(testRoot)
    if not ok then error(err, 0) end
end

function MPTTest:testSelectedPlaceableDeletion(toolkit)
    assertTrue(MPTPlaceableDeleter ~= nil, "MPTPlaceableDeleter is not loaded")
    local suffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local filename = getAppDataPath() .. "mpt_placeable_delete_" .. suffix .. ".xml"
    local backupFolder = M79Utils.ensureTrailingSlash(getAppDataPath() .. "mpt_placeable_delete_backups_" .. suffix)
    local backupFilename = nil
    local originalBackupFolder = toolkit.settings.backupFolder
    local originalCheckDependencies = toolkit.CheckDependencies
    local dependencyUpdateCount = 0
    createFolder(backupFolder)

    local ok, err = pcall(function()
        local xmlFile = XMLFile.create("mptPlaceableDeleteTest", filename, "placeables")
        assertTrue(xmlFile ~= nil, "Could not create placeable deletion test XML")
        xmlFile:setInt("placeables#version", 3)
        xmlFile:setString("placeables.placeable(0)#uniqueId", "mptDeleteKeepBefore")
        xmlFile:setString("placeables.placeable(0)#filename", "$mapdir$/keepBefore.xml")
        xmlFile:setString("placeables.placeable(1)#uniqueId", "mptDeleteTarget")
        xmlFile:setString("placeables.placeable(1)#modName", "FS25_DeleteTarget")
        xmlFile:setString("placeables.placeable(1)#filename", "$moddir$FS25_DeleteTarget/placeable.xml")
        xmlFile:setString("placeables.placeable(1).productionPoint.storage#capacity", "12345")
        xmlFile:setString("placeables.placeable(2)#uniqueId", "mptDeleteKeepAfter")
        xmlFile:setString("placeables.placeable(2)#filename", "$mapdir$/keepAfter.xml")
        xmlFile:setString("placeables.placeable(2).newFence.segment(0)#id", "KEEP_SEGMENT")
        xmlFile:save()
        xmlFile:delete()
        markTestSections(filename)

        local plan, planError = MPTPlaceableDeleter.analyze(filename, "mptDeleteTarget")
        assertTrue(plan ~= nil, "Placeable deletion analysis failed: " .. tostring(planError))
        assertEqual(plan.sourceCount, 3, "Placeable deletion source count differs")
        assertEqual(plan.targetEntry.index, 1, "Placeable deletion selected the wrong XML entry")
        assertEqual(plan.targetEntry.modName, "FS25_DeleteTarget", "Placeable deletion did not retain the target modName")

        do
            local saves, closes = 0, 0
            local file = {
                save = function() saves = saves + 1 return false end,
                delete = function() closes = closes + 1 end
            }
            local edited = MPTXmlTransaction.writeVerifiedXml(file, file.save, function() error("edit failed") end)
            assertTrue(not edited and saves == 0 and closes == 1, "Failed edit must close without saving")
            local saved = MPTXmlTransaction.writeVerifiedXml(file, file.save, function() return 1 end)
            assertTrue(not saved and saves == 1 and closes == 2, "Failed write must close the document once")
        end
        local accepted, conflict = MPTXmlTransaction.openVerifiedXml(filename, plan.sourceSnapshot .. "stale", "conflict")
        if accepted then conflict:delete() end
        assertTrue(not accepted and conflict == "conflict", "Stale placeables snapshot was accepted for writing")

        toolkit.settings.backupFolder = backupFolder
        toolkit.CheckDependencies = function(_, options)
            assertTrue(options ~= nil and options.suppressMessage, "Placeable deletion dependency update was not silent")
            assertTrue(
                options.removableModNames ~= nil and options.removableModNames.FS25_DeleteTarget,
                "Placeable deletion did not restrict removal to the deleted Placeable mod"
            )
            dependencyUpdateCount = dependencyUpdateCount + 1
            return {added = 0, removed = 1, filename = "D:/MPTMap/modDesc.xml"}
        end
        local deleted, result = MPTPlaceableDeleter.execute(toolkit, plan, true)
        assertEqual(dependencyUpdateCount, 0, "Dependency update preceded preview deletion")
        assertTrue(deleted, "Placeable deletion failed: " .. tostring(result))
        MPTPlaceableDeleter.finishDependencies(toolkit, plan, result)
        assertEqual(dependencyUpdateCount, 1, "Placeable deletion did not update dependencies exactly once")
        assertTrue(result.dependencySummary ~= nil and result.dependencySummary.removed == 1, "Placeable deletion dependency result is missing")
        assertTrue(result.dependencyError == nil, "Successful placeable deletion dependency update reported an error")
        backupFilename = result.backupFilename
        assertTrue(not string.isNilOrWhitespace(backupFilename) and fileExists(backupFilename), "Placeable deletion backup is missing")

        local verify = XMLFile.load("mptVerifyPlaceableDeleteTest", filename)
        assertTrue(verify ~= nil, "Could not verify placeable deletion")
        assertEqual(verify:getNumOfElements("placeables.placeable"), 2, "Placeable deletion count differs")
        assertEqual(verify:getString("placeables.placeable(0)#uniqueId"), "mptDeleteKeepBefore", "Entry before deleted placeable changed")
        assertEqual(verify:getString("placeables.placeable(1)#uniqueId"), "mptDeleteKeepAfter", "Entry after deleted placeable changed")
        assertEqual(verify:getString("placeables.placeable(1).newFence.segment(0)#id"), "KEEP_SEGMENT", "Nested data after deleted placeable changed")
        verify:delete()

        local missingPlan, missingError = MPTPlaceableDeleter.analyze(filename, "mptDeleteTarget")
        assertTrue(missingPlan == nil and not string.isNilOrWhitespace(missingError), "Deleted uniqueId still passed deletion analysis")

        local preplacedNode = createTransformGroup("MPT_DeletePreplacedNode")
        link(getRootNode(), preplacedNode)
        local target = {isPreplaced = true, sceneNode = preplacedNode, uniqueId = "expected"}
        setUserAttribute(preplacedNode, "uniqueId", UserAttributeType.STRING, "other")
        setUserAttribute(preplacedNode, "onCreate", UserAttributeType.STRING, "Placeable.onCreate")
        assertTrue(not MPTPlaceableDeleter.deletePreplacedSceneNode(target) and entityExists(preplacedNode),
            "Reassigned Scenegraph node was deleted")
        setUserAttribute(preplacedNode, "uniqueId", UserAttributeType.STRING, "expected")
        setUserAttribute(preplacedNode, "onCreate", UserAttributeType.STRING, "Other.onCreate")
        assertTrue(not MPTPlaceableDeleter.deletePreplacedSceneNode(target) and entityExists(preplacedNode),
            "Changed Scenegraph callback was ignored")
        setUserAttribute(preplacedNode, "onCreate", UserAttributeType.STRING, "Placeable.onCreate")
        local nodeDeleted, nodeError = MPTPlaceableDeleter.deletePreplacedSceneNode(target)
        assertTrue(nodeDeleted, "Preplaced Scenegraph deletion failed: " .. tostring(nodeError))
        assertTrue(not entityExists(preplacedNode), "Preplaced Scenegraph node still exists after deletion")
        assertTrue(MPTPlaceableDeleter.deletePreplacedSceneNode({isPreplaced = false}), "Temporary preview deletion was not delegated to reload")
    end)

    toolkit.settings.backupFolder = originalBackupFolder
    toolkit.CheckDependencies = originalCheckDependencies
    deleteTestFiles({filename, backupFilename})
    deleteTestFolder(backupFolder)
    if not ok then error(err, 0) end
end

function MPTTest:testPreplacedParentValidation()
    local safeParent = createTransformGroup("MPT_PreplacedParent_Safe")
    local temporaryRoot = createTransformGroup("MPT_PreplacedParent_Temporary")
    local temporaryChild = createTransformGroup("MPT_PreplacedParent_TemporaryChild")
    local preplacedRoot = createTransformGroup("preplaced_MPT_ParentValidation")
    local preplacedChild = createTransformGroup("MPT_PreplacedParent_PreplacedChild")
    link(getRootNode(), safeParent)
    link(getRootNode(), temporaryRoot)
    link(temporaryRoot, temporaryChild)
    link(safeParent, preplacedRoot)
    link(preplacedRoot, preplacedChild)
    setUserAttribute(temporaryRoot, "mptTemporary", UserAttributeType.BOOLEAN, true)
    setUserAttribute(preplacedRoot, "onCreate", UserAttributeType.CALLBACK, "Placeable.onCreate")

    local ok, err = pcall(function()
        local valid, validationError = MPTPlaceableCreator.validatePreplacedParent(safeParent)
        assertTrue(valid, "A normal Scenegraph parent was rejected: " .. tostring(validationError))

        valid, validationError = MPTPlaceableCreator.validatePreplacedParent(temporaryRoot)
        assertTrue(not valid and hasMessage(validationError, "temporaryParent"), "The temporary root was accepted as a preplaced parent")

        valid, validationError = MPTPlaceableCreator.validatePreplacedParent(temporaryChild)
        assertTrue(not valid and hasMessage(validationError, "temporaryParent"), "A child inside the temporary tree was accepted as a preplaced parent")

        valid, validationError = MPTPlaceableCreator.validatePreplacedParent(preplacedRoot)
        assertTrue(not valid and hasMessage(validationError, "placedParent"), "A preplaced node was accepted as a preplaced parent")

        valid, validationError = MPTPlaceableCreator.validatePreplacedParent(preplacedChild)
        assertTrue(not valid and hasMessage(validationError, "placedParent"), "A child inside a preplaced node was accepted as a preplaced parent")

        local resolvedParent, wasResolved = MPTPlaceableCreator.resolveSelectedPreplacedParent(safeParent)
        assertTrue(not wasResolved and resolvedParent == safeParent, "A normal parent selection was changed")

        resolvedParent, wasResolved = MPTPlaceableCreator.resolveSelectedPreplacedParent(preplacedRoot)
        assertTrue(wasResolved and resolvedParent == safeParent, "The parent of a selected preplaced node was not resolved")

        resolvedParent, wasResolved = MPTPlaceableCreator.resolveSelectedPreplacedParent(preplacedChild)
        assertTrue(wasResolved and resolvedParent == safeParent, "The parent of a selected preplaced child was not resolved")

        resolvedParent, wasResolved = MPTPlaceableCreator.resolveSelectedPreplacedParent(temporaryChild)
        assertTrue(not wasResolved and resolvedParent == temporaryChild, "A temporary selection was redirected outside the protected tree")
    end)

    if entityExists(safeParent) then delete(safeParent) end
    if entityExists(temporaryRoot) then delete(temporaryRoot) end
    if not ok then error(err, 0) end
end

function MPTTest:testAuxiliarySceneNodesAreHidden()
    local root = createTransformGroup("MPT_AuxiliaryVisibilityTest")
    local nested = createTransformGroup("nested")
    local aiSpline = createTransformGroup("aiSpline")
    local pipeEffect = createTransformGroup("pipeEffect")
    local pipeEffectSmoke = createTransformGroup("PipeEffectSmoke")
    local similarlyNamed = createTransformGroup("pipeEffectSmokeExtra")
    link(root, aiSpline)
    link(root, nested)
    link(nested, pipeEffect)
    link(pipeEffect, pipeEffectSmoke)
    link(nested, similarlyNamed)

    local ok, err = pcall(function()
        local hiddenCount = MPTPreviewManager.hideAuxiliaryNodes(root)
        assertEqual(hiddenCount, 3, "Unexpected auxiliary node hide count")
        assertTrue(not getVisibility(aiSpline), "aiSpline remained visible")
        assertTrue(not getVisibility(pipeEffect), "pipeEffect remained visible")
        assertTrue(not getVisibility(pipeEffectSmoke), "pipeEffectSmoke remained visible")
        assertTrue(getVisibility(similarlyNamed), "A similarly named regular node was hidden")

        hiddenCount = MPTPreviewManager.hideAuxiliaryNodes(root)
        assertEqual(hiddenCount, 3, "Repeated auxiliary node hiding did not remain deterministic")
    end)

    if entityExists(root) then delete(root) end
    if not ok then error(err, 0) end
end

function MPTTest:testFenceControlPointModel(toolkitClass)
    assertTrue(MPTFencePreview ~= nil, "MPTFencePreview is not loaded")
    clearSelection()
    print("[MPT TEST] Fence control-point model entered with safe Scenegraph selection")
    local jumpPointNode = createTransformGroup("MPT_JumpFencePoint")
    local jumpGateNode = createTransformGroup("MPT_JumpFenceGate")
    local jumpObjectNode = createTransformGroup("MPT_JumpObject")
    setUserAttribute(jumpPointNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
    setUserAttribute(jumpGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
    local jumpedNode = nil
    local jumpContext = setmetatable({
        settings = {autoJump = true, autoJumpFencePoints = false},
        jumpCameraToNode = function(_, node)
            jumpedNode = node
            return true
        end
    }, {__index = toolkitClass})
    assertTrue(not jumpContext:jumpCameraToNodeIfEnabled(jumpPointNode), "Disabled fence-point Jump to still moved the camera")
    assertTrue(jumpedNode == nil, "Disabled fence-point Jump to called the camera helper")
    assertTrue(not jumpContext:jumpCameraToNodeIfEnabled(jumpGateNode), "Disabled fence-point Jump to still moved the camera to a gate")
    assertTrue(jumpedNode == nil, "Disabled fence-point Jump to called the camera helper for a gate")
    assertTrue(jumpContext:jumpCameraToNodeIfEnabled(jumpObjectNode), "Object Jump to was disabled together with fence points")
    assertEqual(jumpedNode, jumpObjectNode, "Object Jump to targeted the wrong node")
    jumpContext.settings.autoJumpFencePoints = true
    assertTrue(jumpContext:jumpCameraToNodeIfEnabled(jumpPointNode), "Enabled fence-point Jump to did not move the camera")
    assertEqual(jumpedNode, jumpPointNode, "Fence-point Jump to targeted the wrong node")
    assertTrue(jumpContext:jumpCameraToNodeIfEnabled(jumpGateNode), "Enabled fence-point Jump to did not move the camera to a gate")
    assertEqual(jumpedNode, jumpGateNode, "Fence-point Jump to targeted the wrong gate")
    delete(jumpPointNode)
    delete(jumpGateNode)
    delete(jumpObjectNode)

    self:testFenceGateSaveSelection(toolkitClass)
    self:testFenceControlPointModelContinuation(toolkitClass)
end

function MPTTest:testFenceGateSaveSelection(toolkitClass)
    local wrapper = createTransformGroup("MPT_SaveSelectedGateWrapper")
    local selectedGateNode = createTransformGroup("gate_002")
    link(wrapper, selectedGateNode)
    setUserAttribute(selectedGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
    setUserAttribute(selectedGateNode, "mptFenceGateSegment", UserAttributeType.INTEGER, 2)
    MPTPreviewManager.setPreviewAttribute(selectedGateNode, "runtimeKey", "placeable:saveSelectedGate")
    M79Utils.selectAndRefresh(selectedGateNode)

    local originalSanitizeWrapperTransform = MPTFencePreview.sanitizeWrapperTransform
    local originalSanitizeSeriesTransforms = MPTFencePreview.sanitizeSeriesTransforms
    local originalResetControlPointTilts = MPTFencePreview.resetControlPointTilts
    local originalResetGateTilts = MPTFencePreview.resetGateTilts
    local originalResetLockedControlPoints = MPTFencePreview.resetLockedControlPoints
    local originalGetWholeFenceMove = MPTFencePreview.getWholeFenceMove
    local originalGetPendingXmlPoints = MPTFencePreview.getPendingXmlPoints
    local originalGetMovedScenePoints = MPTFencePreview.getMovedScenePoints
    local restoredScenegraphNode = nil
    local queuedScenegraphNode = nil
    local restoredTreeRuntimeKey = nil
    local restoredTreeGateSegmentIndex = nil
    local saveSelectedGateOk, saveSelectedGateError = pcall(function()
        MPTFencePreview.sanitizeWrapperTransform = function() return false, nil end
        MPTFencePreview.sanitizeSeriesTransforms = function() return 0 end
        MPTFencePreview.resetControlPointTilts = function() return 0 end
        MPTFencePreview.resetGateTilts = function() return 0 end
        MPTFencePreview.resetLockedControlPoints = function() return 0 end
        MPTFencePreview.getWholeFenceMove = function() return nil, nil end
        MPTFencePreview.getPendingXmlPoints = function() return {{index = 1}} end
        MPTFencePreview.getMovedScenePoints = function() return {} end

        local entry = {
            runtimeKey = "placeable:saveSelectedGate",
            uniqueId = "saveSelectedGate",
            isFence = true,
            fenceSegmentChainValid = true,
            fenceControlPoints = {}
        }
        entry.fenceControlPoints.series = {}
        local context = setmetatable({
            settings = {},
            placeablesByRuntimeKey = {[entry.runtimeKey] = entry},
            placeablesByUniqueId = {[entry.uniqueId] = entry},
            previewNodesByRuntimeKey = {[entry.runtimeKey] = wrapper}
        }, {__index = toolkitClass})
        context.ui = {
            refreshEntry = function() return true end,
            selectFromScenegraph = function(_, runtimeKey, _, _, _, gateSegmentIndex)
                restoredTreeRuntimeKey = runtimeKey
                restoredTreeGateSegmentIndex = gateSegmentIndex
                return true
            end
        }
        context.saveFencePointsToXml = function()
            return true, {
                saved = 1,
                backupFilename = "saveSelectedGateBackup.xml",
                fencePlaceableMerges = {}
            }
        end
        context.loadPlaceablesCache = function(self)
            clearSelection()
            delete(selectedGateNode)
            local rebuiltGateNode = createTransformGroup("gate_002")
            link(wrapper, rebuiltGateNode)
            setUserAttribute(rebuiltGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
            setUserAttribute(rebuiltGateNode, "mptFenceGateSegment", UserAttributeType.INTEGER, 2)
            MPTPreviewManager.setPreviewAttribute(rebuiltGateNode, "runtimeKey", entry.runtimeKey)
            local refreshedPoints = {
                {gateSegmentIndex = 2, gateNode = rebuiltGateNode}
            }
            refreshedPoints.series = {}
            local refreshedEntry = {
                runtimeKey = entry.runtimeKey,
                uniqueId = entry.uniqueId,
                isFence = true,
                fenceControlPoints = refreshedPoints
            }
            self.placeablesByRuntimeKey[entry.runtimeKey] = refreshedEntry
            self.placeablesByUniqueId[entry.uniqueId] = refreshedEntry
            return true
        end
        context.selectScenegraphNodeFromUI = function(_, node, refreshAttributePanels)
            restoredScenegraphNode = node
            if refreshAttributePanels then queuedScenegraphNode = node end
            return true
        end
        context.setUIStatus = function() end
        context.setUIError = function(_, message) error(message, 0) end

        assertTrue(context:promptSaveSelectedFencePoints(),
            "Save Selected Changes rejected the selected complete gate")
        assertTrue(restoredScenegraphNode ~= nil and entityExists(restoredScenegraphNode),
            "Save Selected Changes did not restore the rebuilt complete gate")
        assertEqual(queuedScenegraphNode, restoredScenegraphNode,
            "Save Selected Changes queued a different Scenegraph node")
        assertEqual(restoredTreeRuntimeKey, entry.runtimeKey,
            "Save Selected Changes restored the gate below the wrong toolkit entry")
        assertEqual(restoredTreeGateSegmentIndex, 2,
            "Save Selected Changes restored the wrong gate segment")
    end)
    MPTFencePreview.sanitizeWrapperTransform = originalSanitizeWrapperTransform
    MPTFencePreview.sanitizeSeriesTransforms = originalSanitizeSeriesTransforms
    MPTFencePreview.resetControlPointTilts = originalResetControlPointTilts
    MPTFencePreview.resetGateTilts = originalResetGateTilts
    MPTFencePreview.resetLockedControlPoints = originalResetLockedControlPoints
    MPTFencePreview.getWholeFenceMove = originalGetWholeFenceMove
    MPTFencePreview.getPendingXmlPoints = originalGetPendingXmlPoints
    MPTFencePreview.getMovedScenePoints = originalGetMovedScenePoints
    clearSelection()
    if entityExists(wrapper) then delete(wrapper) end
    if not saveSelectedGateOk then error(saveSelectedGateError, 0) end
end

local function prepareAndReadFenceMove(wrapper, auxiliary, segmentChainValid)
    MPTFencePreview.sanitizeWrapperTransform(wrapper, auxiliary)
    return MPTFencePreview.getWholeFenceMove({
        fenceSegmentChainValid = segmentChainValid,
        husbandryFenceSegmentChainValid = segmentChainValid
    }, wrapper, auxiliary)
end

function MPTTest:testFenceControlPointModelContinuation(toolkitClass)
    local selectedUpdateNode = createTransformGroup("MPT_SelectedFencePointUpdate")
    setUserAttribute(selectedUpdateNode, "mptFencePoint", UserAttributeType.BOOLEAN, true)
    setUserAttribute(selectedUpdateNode, "mptFencePointIndex", UserAttributeType.INTEGER, 1)
    MPTPreviewManager.setPreviewAttribute(selectedUpdateNode, "runtimeKey", "placeable:selectedUpdate")
    setWorldTranslation(selectedUpdateNode, 3, 4, 5)
    local selectedUpdatePoint = {
        index = 1,
        node = selectedUpdateNode,
        position = "0.000 0.000 0.000",
        editable = true
    }
    M79Utils.selectAndRefresh(selectedUpdateNode)
    local capturedMovedPoints = nil
    local originalAdoptMovedPoints = MPTFencePreview.adoptMovedPoints
    MPTFencePreview.adoptMovedPoints = function(_, _, _, _, _, options)
        capturedMovedPoints = options.movedPoints
        return true, {}, #capturedMovedPoints
    end
    local selectedUpdateCallOk, selectedUpdateOk, selectedUpdateResult = pcall(
        MPTFencePreview.updateSelectedPoint,
        nil,
        {runtimeKey = "placeable:selectedUpdate", fenceControlPoints = {selectedUpdatePoint}},
        nil,
        nil,
        nil,
        {runtimeKey = "placeable:selectedUpdate", auxiliary = false}
    )
    MPTFencePreview.adoptMovedPoints = originalAdoptMovedPoints
    clearSelection()
    delete(selectedUpdateNode)
    assertTrue(selectedUpdateCallOk and selectedUpdateOk,
        "Selected fence-point update failed: " .. tostring(selectedUpdateResult))
    assertEqual(#(capturedMovedPoints or {}), 1,
        "Selected fence-point update forwarded unrelated fence points")
    assertTrue(capturedMovedPoints[1].point == selectedUpdatePoint,
        "Selected fence-point update forwarded the wrong point")

    local directPathSuffix = getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    local directPathFilename = getAppDataPath() .. "mpt_fence_direct_paths_test_" .. directPathSuffix .. ".xml"
    if fileExists(directPathFilename) then deleteFile(directPathFilename) end
    local directPathXml = XMLFile.create("mptFenceDirectPaths", directPathFilename, "placeable")
    assertTrue(directPathXml ~= nil, "Could not create direct fence-node-path fixture")
    directPathXml:setString("placeable.fence.segment(0)#id", "DIRECT")
    directPathXml:setString("placeable.fence.segment(0)#class", "FenceSegment")
    directPathXml:setString("placeable.fence.segment(0).poles.pole(0)#node", "0>0")
    directPathXml:setString("placeable.fence.segment(0).panels.panel(0)#node", "1>2")
    directPathXml:setFloat("placeable.fence.segment(0).panels.panel(0)#length", 2)
    directPathXml:save()
    directPathXml:delete()
    local directFenceData, directFenceError = MPTFenceDefinition.readFenceData(directPathFilename, {})
    deleteFile(directPathFilename)
    assertTrue(directFenceData ~= nil, "Direct fence-node-path fixture failed: " .. tostring(directFenceError))
    assertEqual(directFenceData.DIRECT.poles[1].nodePath, "0>0", "Direct fence pole path was discarded")
    assertEqual(directFenceData.DIRECT.panels[1].nodePath, "1>2", "Direct fence panel path was discarded")

    assertEqual(MPTFencePreview.resolveTerrainHeight(nil, 2, 3, 7), 7, "Missing terrain did not retain the XML height")
    local sampledHeight = MPTFencePreview.resolveTerrainHeight(123, 2, 3, 7, function(terrainNode, x, y, z)
        assertEqual(terrainNode, 123, "Terrain sampler received wrong terrain node")
        assertEqual(y, 0, "Terrain sampler received a nonzero query height")
        return x + z
    end)
    assertEqual(sampledHeight, 5, "Terrain height was not used for fence rendering")
    local fallbackHeight = MPTFencePreview.resolveTerrainHeight(123, 2, 3, 7, function()
        error("Synthetic terrain sampling failure")
    end)
    assertEqual(fallbackHeight, 7, "Failed terrain sampling did not retain the XML height")

    local drawMove = {
        x = 4,
        y = 4,
        z = 4,
        originalX = 1,
        originalY = 2,
        originalZ = 3,
        originalRotationY = 0.5,
        observedX = 5,
        observedY = 6,
        observedZ = 7,
        observedRotationY = 1
    }
    local localX, localY, localZ = MPTFencePreview.toWrapperLocalPosition("2 3 4", 1, 2, 3, 0.5)
    local expectedX, expectedY, expectedZ = MPTFencePreview.toWorldPosition(localX, localY, localZ, 5, 6, 7, 1)
    local drawX, drawY, drawZ = MPTFencePreview.transformDrawPosition(2, 3, 4, drawMove)
    assertTrue(
        math.abs(drawX - expectedX) < 0.000001
            and math.abs(drawY - expectedY) < 0.000001
            and math.abs(drawZ - expectedZ) < 0.000001,
        "Allocation-free fence draw transform differs from the saved transform model"
    )

    local fenceData = {
        panel = {class = "FenceSegment"},
        gate = {class = "FenceGate"}
    }
    do
        local completeGateNode = createTransformGroup("gate_009")
        local internalGatePointNode = createTransformGroup("gatePoint_009_joint")
        link(completeGateNode, internalGatePointNode)
        setUserAttribute(completeGateNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
        local fallbackGatePoint = {
            gateSegmentIndex = 9,
            node = internalGatePointNode
        }
        local resolvedGateSegmentIndex, resolvedGateNode = MPTFencePreview.resolveGateSelection(
            {fallbackGatePoint},
            nil,
            fallbackGatePoint
        )
        assertEqual(resolvedGateSegmentIndex, 9,
            "Gate-point selection fallback returned the wrong gate segment")
        assertEqual(resolvedGateNode, completeGateNode,
            "Gate-point selection fallback did not promote the internal point to the complete gate")
        delete(completeGateNode)
    end
    local points = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
    }, fenceData, "placeable:test", {
        allowOpenEnds = true,
        allowGatePoints = true
    })

    assertEqual(#points, 4, "Unexpected fence control-point count")
    assertEqual(points[1].name, "fencePoint_001_start", "Fence start point was named incorrectly")
    assertTrue(points[1].editable, "Normal-fence start point is not editable")
    assertTrue(points[2].editable, "Unambiguous inner panel junction is not editable")
    assertEqual(points[2].beforeSegmentIndex, 1, "Editable junction has wrong preceding segment")
    assertEqual(points[2].afterSegmentIndex, 2, "Editable junction has wrong following segment")
    assertTrue(points[3].editable, "Normal-fence gate junction is not editable")
    assertEqual(points[3].name, "gatePoint_003_joint", "Gate junction was not named as editable gate point")
    assertEqual(points[3].gateSegmentIndex, 3, "Gate start point has no gate-segment link")
    assertEqual(points[3].gatePartnerPointIndex, 4, "Gate start point has wrong partner")
    assertEqual(points[4].name, "gatePoint_004_end", "Gate end point was named incorrectly")
    assertTrue(points[4].editable, "Normal-fence gate end point is not editable")
    assertEqual(points[4].gateSegmentIndex, 3, "Gate end point has no gate-segment link")
    assertEqual(points[4].gatePartnerPointIndex, 3, "Gate end point has wrong partner")
    assertTrue(not points[3].gateSeriesBoundary, "Inner gate joint was marked as a series boundary")
    assertTrue(points[4].gateSeriesBoundary, "Gate at the series end was not marked as a joinable boundary")

    local unorderedPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "10 0 0", ["end"] = "12 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"}
    }, fenceData, "placeable:unordered", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertEqual(#unorderedPoints, 5, "Unordered fence topology created a duplicate joint")
    assertEqual(unorderedPoints[1].position, "0 0 0", "Unordered fence run has the wrong cached start")
    assertEqual(unorderedPoints[3].position, "4 0 0", "Unordered fence run was not kept together in the cache")
    assertEqual(unorderedPoints[4].position, "10 0 0", "Large unordered fence gap was not kept as a separate run")
    local unorderedPoint = MPTFencePreview.findControlPointByPosition(unorderedPoints, "2 0 0")
    assertTrue(unorderedPoint ~= nil and unorderedPoint.editable, "Unordered fence connection remained locked")
    assertEqual(unorderedPoint.beforeSegmentIndex, 1, "Unordered fence joint has the wrong preceding segment")
    assertEqual(unorderedPoint.afterSegmentIndex, 3, "Unordered fence joint has the wrong following segment")

    local sameStartPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "0 0 0", ["end"] = "0 0 2"}
    }, fenceData, "placeable:sameStart", {allowOpenEnds = true, allowGatePoints = true})
    assertEqual(#sameStartPoints.series, 2, "Start/start contact merged two fence series")
    assertEqual(#sameStartPoints, 4, "Start/start contact did not retain both independent sides")
    assertTrue(sameStartPoints[1].editable and sameStartPoints[3].editable, "Start/start contact locked an independent start point")
    assertTrue(sameStartPoints[1].seriesIndex ~= sameStartPoints[3].seriesIndex, "Start/start points share one fence-series identity")

    local sameEndPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "4 0 0", ["end"] = "2 0 0"}
    }, fenceData, "placeable:sameEnd", {allowOpenEnds = true, allowGatePoints = true})
    assertEqual(#sameEndPoints.series, 2, "End/end contact merged two fence series")
    assertEqual(#sameEndPoints, 4, "End/end contact did not retain both independent sides")
    assertTrue(sameEndPoints[2].editable and sameEndPoints[4].editable, "End/end contact locked an independent end point")

    local branchPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "2 0 2"}
    }, fenceData, "placeable:branch", {allowOpenEnds = true, allowGatePoints = true})
    assertEqual(#branchPoints.series, 3, "Ambiguous three-way branch merged fence series")
    assertEqual(#branchPoints, 6, "Ambiguous three-way branch discarded a segment side")
    assertTrue(branchPoints[2].editable and branchPoints[3].editable and branchPoints[5].editable,
        "Ambiguous three-way branch did not retain movable boundary points")

    local overlappingGatePoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "10 0 0"},
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
    }, fenceData, "placeable:overlappingGate", {allowOpenEnds = true, allowGatePoints = true})
    assertEqual(#overlappingGatePoints.series, 2, "Contained gate was merged into its carrier series")
    assertEqual(overlappingGatePoints[3].gateSegmentIndex, 2, "Contained gate start lost its rigid-gate identity")
    assertEqual(overlappingGatePoints[4].gateSegmentIndex, 2, "Contained gate end lost its rigid-gate identity")
    assertTrue(overlappingGatePoints[1].seriesIndex ~= overlappingGatePoints[3].seriesIndex,
        "Contained gate and carrier share one fence-series identity")
    assertTrue(not overlappingGatePoints[3].gateSeriesBoundary and not overlappingGatePoints[4].gateSeriesBoundary,
        "Gate in an isolated overlapping series was accepted as a joinable boundary")
    assertTrue(not overlappingGatePoints[3].gateRecoveryBoundary and not overlappingGatePoints[4].gateRecoveryBoundary,
        "Contained gate was exposed as a one-segment recovery boundary")

    local rotatedGatePoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
    }, fenceData, "placeable:rotatedGate", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    for pointIndex, rotatedPoint in ipairs(rotatedGatePoints) do
        rotatedPoint.position = string.format("0 0 %d", -(pointIndex - 1) * 2)
        rotatedPoint.wholeFenceMovePending = true
    end
    local rotatedGatePending = MPTFencePreview.getPendingXmlPoints({fenceControlPoints = rotatedGatePoints}, false)
    local rotatedGateValid, rotatedGateError = MPTFencePreview.validatePendingGateTranslations(
        {fenceControlPoints = rotatedGatePoints},
        false,
        rotatedGatePending
    )
    assertTrue(rotatedGateValid, "Whole-fence rotation did not preserve a valid gate: " .. tostring(rotatedGateError))
    rotatedGatePoints[3].wholeFenceMovePending = false
    rotatedGatePoints[4].wholeFenceMovePending = false
    local rigidGateValid, rigidGateError = MPTFencePreview.validatePendingGateTranslations(
        {fenceControlPoints = rotatedGatePoints},
        false,
        {rotatedGatePoints[3], rotatedGatePoints[4]}
    )
    assertTrue(rigidGateValid, "Rigid gate rotation did not preserve a valid gate: " .. tostring(rigidGateError))
    rotatedGatePoints[3].position = rotatedGatePoints[3].xmlPosition
    rotatedGatePoints[4].position = "4 0 2"
    local pivotGateValid, pivotGateError = MPTFencePreview.validatePendingGateTranslations(
        {fenceControlPoints = rotatedGatePoints},
        false,
        {rotatedGatePoints[4]}
    )
    assertTrue(pivotGateValid, "Gate rotation around an unchanged endpoint was rejected: " .. tostring(pivotGateError))

    local rotationSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "0 0 2"},
        {id = "panel", start = "0 0 2", ["end"] = "3 0 2"}
    }
    local rotationPoint = {
        name = "fencePoint_002_joint",
        beforeSegmentIndex = 1,
        afterSegmentIndex = 2
    }
    local rotationNode = createTransformGroup("MPT_FencePointRotationTest")
    local rotationPole = createTransformGroup("pole")
    link(rotationNode, rotationPole)
    setRotation(rotationPole, 0, 0.75, 0)
    assertTrue(MPTFencePreview.applyControlPointRotation(rotationNode, rotationPoint, rotationSegments, {
        panel = {class = "FenceSegment", poles = {{nodePath = "0"}}}
    }), "Fence control-point rotation could not be applied")
    local rotationX, rotationY, rotationZ = getRotation(rotationNode)
    local poleRotationX, poleRotationY, poleRotationZ = getRotation(rotationPole)
    assertTrue(math.abs(rotationX) < 0.000001 and math.abs(rotationY - math.pi * 0.5) < 0.000001 and math.abs(rotationZ) < 0.000001, "Fence joint did not adopt its outgoing pole orientation")
    assertTrue(math.abs(poleRotationX) < 0.000001 and math.abs(poleRotationY) < 0.000001 and math.abs(poleRotationZ) < 0.000001, "Fence control pole retained a duplicate local rotation")
    rotationPoint.name = "fencePoint_001_start"
    assertTrue(MPTFencePreview.applyControlPointRotation(rotationNode, rotationPoint, rotationSegments, {
        panel = {class = "FenceSegment", poles = {{nodePath = "0"}}}
    }, math.pi * 0.25), "Fence start-point rotation could not be applied")
    rotationX, rotationY, rotationZ = getRotation(rotationNode)
    poleRotationX, poleRotationY, poleRotationZ = getRotation(rotationPole)
    assertTrue(math.abs(rotationX) < 0.000001 and math.abs(rotationY - math.pi * 0.25) < 0.000001 and math.abs(rotationZ) < 0.000001, "Fence start point did not adopt its preview-local pole orientation")
    assertTrue(math.abs(poleRotationX) < 0.000001 and math.abs(poleRotationY) < 0.000001 and math.abs(poleRotationZ) < 0.000001, "Fence start-point pole retained a duplicate local rotation")
    rotationPoint.name = "fencePoint_003_end"
    rotationPoint.beforeSegmentIndex = 2
    rotationPoint.afterSegmentIndex = nil
    assertTrue(MPTFencePreview.applyControlPointRotation(rotationNode, rotationPoint, rotationSegments, {
        panel = {class = "FenceSegment", poles = {{nodePath = "0"}}}
    }, math.pi * 0.25), "Fence end-point rotation could not be applied")
    rotationX, rotationY, rotationZ = getRotation(rotationNode)
    poleRotationX, poleRotationY, poleRotationZ = getRotation(rotationPole)
    assertTrue(math.abs(rotationX) < 0.000001 and math.abs(rotationY - math.pi * 0.25) < 0.000001 and math.abs(rotationZ) < 0.000001, "Fence end point did not align its gizmo with the incoming segment")
    assertTrue(math.abs(poleRotationX) < 0.000001 and math.abs(poleRotationY) < 0.000001 and math.abs(poleRotationZ) < 0.000001, "Fence end-point pole retained a duplicate local rotation")
    setTranslation(rotationNode, 4, 5, 6)
    setRotation(rotationNode, 0.2, math.pi * 0.25, -0.3)
    assertEqual(MPTFencePreview.resetControlPointTilts({fenceControlPoints = {{node = rotationNode}}}, false), 1, "Accidental fence-point X/Z rotation was not reset")
    rotationX, rotationY, rotationZ = getRotation(rotationNode)
    local rotationPointX, rotationPointY, rotationPointZ = getTranslation(rotationNode)
    assertTrue(math.abs(rotationX) < 0.001 and math.abs(rotationY - math.pi * 0.25) < 0.001 and math.abs(rotationZ) < 0.001, "Fence-point rotation was not restored from its expected transform")
    assertEqual(M79Utils.fmtPos(rotationPointX, rotationPointY, rotationPointZ), "4.000 5.000 6.000", "Fence-point tilt reset changed its position")
    delete(rotationNode)

    local gateTiltNode = createTransformGroup("MPT_GateTiltReset")
    local gateTiltStart = createTransformGroup("MPT_GateTiltStart")
    local gateTiltEnd = createTransformGroup("MPT_GateTiltEnd")
    link(gateTiltNode, gateTiltStart)
    link(gateTiltNode, gateTiltEnd)
    setUserAttribute(gateTiltNode, "mptFenceGateControl", UserAttributeType.BOOLEAN, true)
    setWorldRotation(gateTiltNode, 0.2, 0.35, -0.15)
    local gateTiltEntry = {fenceControlPoints = {
        {node = gateTiltStart, gateSegmentIndex = 1},
        {node = gateTiltEnd, gateSegmentIndex = 1}
    }}
    assertEqual(MPTFencePreview.resetGateTilts(gateTiltEntry, false), 1, "Complete gate X/Z rotation was not reset")
    local gateUpX, gateUpY, gateUpZ = localDirectionToWorld(gateTiltNode, 0, 1, 0)
    assertTrue(math.abs(gateUpX) < 0.001 and math.abs(gateUpY - 1) < 0.001 and math.abs(gateUpZ) < 0.001, "Reset gate is still physically tilted")
    setUserAttribute(gateTiltNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(gateTiltNode, "mptFenceExpectedRotation", UserAttributeType.STRING, "0.000 0.350 0.000")
    setUserAttribute(gateTiltNode, "mptFenceExpectedScale", UserAttributeType.STRING, "1.000 1.000 1.000")
    setUserAttribute(gateTiltStart, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(gateTiltStart, "mptFenceExpectedRotation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(gateTiltEnd, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(gateTiltEnd, "mptFenceExpectedRotation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setScale(gateTiltNode, 1.5, 1, 1)
    setTranslation(gateTiltStart, 1, 2, 3)
    assertTrue(MPTFencePreview.resetGateTransform(gateTiltNode, {
        {node = gateTiltStart},
        {node = gateTiltEnd}
    }), "Invalid gate transform could not be restored")
    local resetGateSx, resetGateSy, resetGateSz = getScale(gateTiltNode)
    local resetGatePointX, resetGatePointY, resetGatePointZ = getTranslation(gateTiltStart)
    assertEqual(M79Utils.fmtPos(resetGateSx, resetGateSy, resetGateSz), "1.000 1.000 1.000", "Gate scale was not restored")
    assertEqual(M79Utils.fmtPos(resetGatePointX, resetGatePointY, resetGatePointZ), "0.000 0.000 0.000", "Distorted gate endpoint was not restored")
    setTranslation(gateTiltNode, 4, 0, 5)
    setRotation(gateTiltNode, 0, 0.6, 0)
    setScale(gateTiltNode, 1.5, 1, 1)
    assertTrue(MPTFencePreview.resetGateTransform(gateTiltNode, nil, true), "Isolated gate scale could not be restored")
    local preservedGateX, preservedGateY, preservedGateZ = getTranslation(gateTiltNode)
    local _, preservedGateRy = getRotation(gateTiltNode)
    assertEqual(M79Utils.fmtPos(preservedGateX, preservedGateY, preservedGateZ), "4.000 0.000 5.000", "Gate scale reset removed a valid translation")
    assertTrue(math.abs(preservedGateRy - 0.6) < 0.001, "Gate scale reset removed a valid Y rotation")
    delete(gateTiltNode)

    local movedPointWrapper = createTransformGroup("MPT_FencePointSelectionIndependentWrapper")
    local movedPointNode = createTransformGroup("MPT_FencePointSelectionIndependentTest")
    link(movedPointWrapper, movedPointNode)
    setUserAttribute(movedPointNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, "2.000 0.000 0.000")
    setTranslation(movedPointNode, 2.5, 0, 0)
    points[2].node = movedPointNode
    local movedEntry = {fenceControlPoints = points}
    assertEqual(#MPTFencePreview.getMovedScenePoints(movedEntry, false), 1, "Moved fence point detection unexpectedly depended on selection state")
    assertEqual(#MPTFencePreview.getPendingXmlPoints(movedEntry, false), 0, "Raw Scenegraph movement unexpectedly required prior preview adoption")
    delete(movedPointWrapper)
    points[2].node = nil

    local seriesMoveRoot = createTransformGroup("MPT_FenceSeriesMoveRoot")
    local seriesMovePointA = createTransformGroup("MPT_FenceSeriesMovePointA")
    local seriesMovePointB = createTransformGroup("MPT_FenceSeriesMovePointB")
    link(seriesMoveRoot, seriesMovePointA)
    link(seriesMoveRoot, seriesMovePointB)
    setUserAttribute(seriesMoveRoot, "mptFenceSeries", UserAttributeType.BOOLEAN, true)
    setTranslation(seriesMoveRoot, 3, 0, 4)
    setRotation(seriesMoveRoot, 0, math.pi * 0.5, 0)
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedTranslation", UserAttributeType.STRING, "3.000 0.000 4.000")
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedRotation", UserAttributeType.STRING, M79Utils.fmtPos(0, math.pi * 0.5, 0))
    setTranslation(seriesMovePointA, 0, 0, 0)
    setTranslation(seriesMovePointB, 0, 0, 2)
    setUserAttribute(seriesMovePointA, "mptFenceScenePosition", UserAttributeType.STRING, "3.000 0.000 4.000")
    setUserAttribute(seriesMovePointB, "mptFenceScenePosition", UserAttributeType.STRING, "5.000 0.000 4.000")
    setUserAttribute(seriesMovePointA, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(seriesMovePointB, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 2.000")
    local seriesMoveEntry = {fenceControlPoints = {
        {editable = true, node = seriesMovePointA, position = "3 0 4", seriesNode = seriesMoveRoot},
        {editable = true, node = seriesMovePointB, position = "5 0 4", seriesNode = seriesMoveRoot}
    }}
    local seriesAnchorX, seriesAnchorY, seriesAnchorZ = getWorldTranslation(seriesMoveRoot)
    assertEqual(M79Utils.fmtPos(seriesAnchorX, seriesAnchorY, seriesAnchorZ), "3.000 0.000 4.000",
        "Fence-series root is not positioned at its start point")
    local _, seriesAnchorRotationY = getWorldRotation(seriesMoveRoot)
    assertTrue(math.abs(seriesAnchorRotationY - math.pi * 0.5) < 0.001,
        "Fence-series root is not Y-rotated along its first segment")
    assertEqual(#MPTFencePreview.getMovedScenePoints(seriesMoveEntry, false), 0,
        "Neutral start-anchored fence-series root was reported as moved")
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedRotation", UserAttributeType.STRING,
        M79Utils.fmtPos(0, math.pi * 0.5 - math.pi * 2, 0))
    assertEqual(#MPTFencePreview.getMovedScenePoints(seriesMoveEntry, false), 0,
        "Equivalent wrapped fence-series Y rotation was reported as moved")
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedTranslation", UserAttributeType.STRING, "2.995 0.000 4.000")
    assertEqual(#MPTFencePreview.getMovedScenePoints(seriesMoveEntry, false), 0,
        "Unchanged world positions were reported as moved due to a stale fence-series baseline")
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedTranslation", UserAttributeType.STRING, "3.000 0.000 4.000")
    setUserAttribute(seriesMoveRoot, "mptFenceExpectedRotation", UserAttributeType.STRING,
        M79Utils.fmtPos(0, math.pi * 0.5, 0))
    setTranslation(seriesMoveRoot, 6, 0, 8)
    setRotation(seriesMoveRoot, 0, math.pi, 0)
    assertEqual(#MPTFencePreview.getMovedScenePoints(seriesMoveEntry, false), 2,
        "Whole-series movement did not report exactly its assigned points")
    setRotation(seriesMoveRoot, 0.2, math.pi, -0.3)
    setScale(seriesMoveRoot, 2, 1, 1)
    assertTrue(MPTFencePreview.sanitizeSeriesTransforms(seriesMoveEntry, false),
        "Unsupported fence-series tilt and scale were not reset")
    local seriesRx, seriesRy, seriesRz = getRotation(seriesMoveRoot)
    local seriesSx, seriesSy, seriesSz = getScale(seriesMoveRoot)
    assertTrue(math.abs(seriesRx) < 0.001 and math.abs(seriesRy - math.pi) < 0.001 and math.abs(seriesRz) < 0.001,
        "Fence-series sanitization did not preserve Y rotation")
    assertEqual(M79Utils.fmtPos(seriesSx, seriesSy, seriesSz), "1.000 1.000 1.000",
        "Fence-series sanitization did not restore unit scale")
    delete(seriesMoveRoot)

    local wrapperMovedPoint = createTransformGroup("MPT_FenceWrapperOnlyTransform")
    local wrapperMovedPointNode = createTransformGroup("MPT_FenceWrapperOnlyPoint")
    link(wrapperMovedPoint, wrapperMovedPointNode)
    setTranslation(wrapperMovedPointNode, 2, 0, 0)
    setUserAttribute(wrapperMovedPointNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, "2.000 0.000 0.000")
    points[2].node = wrapperMovedPointNode
    assertTrue(prepareAndReadFenceMove(wrapperMovedPoint, false, true) == nil, "Initial wrapper transform was not captured")
    setTranslation(wrapperMovedPoint, 5, 0, 7)
    setRotation(wrapperMovedPoint, 0, math.pi * 0.5, 0)
    assertEqual(#MPTFencePreview.getMovedScenePoints(movedEntry, false), 0, "Whole-fence transform was misclassified as an individual point movement")
    delete(wrapperMovedPoint)
    points[2].node = nil

    local husbandryPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
    }, fenceData, "placeable:husbandryFence", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertTrue(husbandryPoints[1].editable, "Husbandry-fence start point should be an editable open end")
    assertTrue(husbandryPoints[2].editable, "Husbandry inner panel junction should remain editable")
    assertTrue(husbandryPoints[3].editable, "Husbandry gate junction should be editable as part of the complete gate")
    assertTrue(husbandryPoints[4].editable, "Husbandry gate endpoint should be editable as part of the complete gate")
    assertEqual(husbandryPoints[3].gateSegmentIndex, 3, "Husbandry gate start has no complete-gate link")
    assertEqual(husbandryPoints[4].gateSegmentIndex, 3, "Husbandry gate end has no complete-gate link")
    local husbandryOnlyGatePoints = MPTFencePreview.buildControlPoints({
        {id = "gate", start = "0 0 0", ["end"] = "2 0 0"}
    }, fenceData, "placeable:husbandryOnlyGate", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertTrue(husbandryOnlyGatePoints[1].editable and husbandryOnlyGatePoints[2].editable, "Complete husbandry gate inherited the fence-boundary lock")
    assertEqual(husbandryOnlyGatePoints[1].gateSegmentIndex, 1, "Complete husbandry gate start has no gate link")
    assertEqual(husbandryOnlyGatePoints[2].gateSegmentIndex, 1, "Complete husbandry gate end has no gate link")
    local disconnectedHusbandryGatePoints = MPTFencePreview.buildControlPoints({
        {id = "gate", start = "0 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "4.344 0 0", ["end"] = "8 0 0"},
        {id = "panel", start = "8 0 0", ["end"] = "10 0 0"}
    }, fenceData, "placeable:disconnectedHusbandryGate", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertTrue(disconnectedHusbandryGatePoints[1].editable and disconnectedHusbandryGatePoints[2].editable, "Disconnected husbandry gate was locked")
    assertEqual(disconnectedHusbandryGatePoints[1].gateSegmentIndex, 1, "Disconnected husbandry gate start has no gate link")
    assertEqual(disconnectedHusbandryGatePoints[2].gateSegmentIndex, 1, "Disconnected husbandry gate end has no gate link")
    assertTrue(disconnectedHusbandryGatePoints[3].editable, "Non-gate husbandry run start remained locked")
    assertTrue(disconnectedHusbandryGatePoints[4].editable, "Connected husbandry panel junction became locked")
    assertTrue(disconnectedHusbandryGatePoints[5].editable, "Husbandry fence end remained locked")
    local tolerantHusbandryGatePoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "6 0 0"},
        {id = "panel", start = "6.001 0 0", ["end"] = "8 0 0"}
    }, fenceData, "placeable:tolerantHusbandryGate", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertEqual(#tolerantHusbandryGatePoints, 4, "One-millimetre husbandry gate transition created a separate run")
    assertTrue(tolerantHusbandryGatePoints[2].editable and tolerantHusbandryGatePoints[3].editable, "One-millimetre husbandry gate transition was locked")
    assertEqual(tolerantHusbandryGatePoints[2].gateSegmentIndex, 2, "Tolerant husbandry gate start has no gate link")
    assertEqual(tolerantHusbandryGatePoints[3].gateSegmentIndex, 2, "Tolerant husbandry gate end has no gate link")
    local husbandryWrapper = createTransformGroup("MPT_HusbandryLockedPointResetWrapper")
    local husbandryStartNode = createTransformGroup("MPT_HusbandryLockedStart")
    link(husbandryWrapper, husbandryStartNode)
    local lockedHusbandryPoint = {
        editable = false,
        node = husbandryStartNode
    }
    setUserAttribute(husbandryStartNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, "0.000 0.000 0.000")
    setUserAttribute(husbandryStartNode, "mptFenceExpectedRotation", UserAttributeType.STRING, "0.000 0.250 0.000")
    setTranslation(husbandryStartNode, 4, 5, 6)
    setRotation(husbandryStartNode, 0.4, 0.5, 0.6)
    local husbandryEntry = {husbandryFenceControlPoints = {lockedHusbandryPoint}}
    assertEqual(MPTFencePreview.resetLockedControlPoints(husbandryEntry, husbandryWrapper, true), 1, "Moved husbandry boundary point was not reset")
    local resetX, resetY, resetZ = getTranslation(husbandryStartNode)
    local resetRx, resetRy, resetRz = getRotation(husbandryStartNode)
    assertEqual(M79Utils.fmtPos(resetX, resetY, resetZ), "0.000 0.000 0.000", "Husbandry boundary position was not restored")
    assertEqual(M79Utils.fmtPos(resetRx, resetRy, resetRz), "0.000 0.250 0.000", "Husbandry boundary rotation was not restored")
    delete(husbandryWrapper)

    local interrupted = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "3 0 0", ["end"] = "4 0 0"}
    }, fenceData, "placeable:interrupted", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertEqual(#interrupted, 4, "Interrupted fence must expose both run boundary points")
    assertTrue(interrupted[2].editable and interrupted[3].editable, "Normal-fence run boundaries must remain editable open ends")
    assertEqual(interrupted[2].name, "fencePoint_002_end", "First interrupted run did not receive an end point")
    assertEqual(interrupted[3].name, "fencePoint_003_start", "Second interrupted run did not receive a start point")

    local interruptedGatePoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "8 0 0", ["end"] = "9 0 0"},
        {id = "gate", start = "10 0 0", ["end"] = "12 0 0"},
        {id = "panel", start = "20 0 0", ["end"] = "22 0 0"}
    }, fenceData, "placeable:interruptedGates", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertEqual(#interruptedGatePoints, 9, "Interrupted gate fixture has an unexpected control-point count")
    assertTrue(interruptedGatePoints[2].editable and interruptedGatePoints[3].editable, "Gate at a run end was not kept editable")
    assertEqual(interruptedGatePoints[2].gateSegmentIndex, 2, "Run-end gate start has no gate-segment link")
    assertEqual(interruptedGatePoints[3].gatePartnerPointIndex, 2, "Run-end gate end has the wrong partner")
    assertEqual(interruptedGatePoints[5].name, "fencePoint_005_end", "Run end before an isolated gate was misclassified as a gate point")
    assertTrue(interruptedGatePoints[6].editable and interruptedGatePoints[7].editable, "Isolated gate was not kept editable")
    assertEqual(interruptedGatePoints[6].gatePartnerPointIndex, 7, "Isolated gate start has the wrong partner")
    assertEqual(interruptedGatePoints[7].gatePartnerPointIndex, 6, "Isolated gate end has the wrong partner")

    local anchor = MPTFencePreview.getFenceAnchor({
        {id = "panel", start = "20 1 30", ["end"] = "22 1 30"}
    })
    assertEqual(M79Utils.fmtPos(anchor.x, anchor.y, anchor.z), "20.000 1.000 30.000", "Fence wrapper anchor differs from the first segment start")
    assertTrue(math.abs(anchor.rotationY - math.pi * 0.5) < 0.000001, "Fence wrapper does not follow the first segment orientation")
    local terrainAnchor = MPTFencePreview.getFenceAnchor({
        {id = "panel", start = "20 5 30", ["end"] = "22 5 30"}
    }, 123, true, function(terrainNode, x, y, z)
        assertEqual(terrainNode, 123, "Husbandry-fence anchor used the wrong terrain node")
        assertEqual(M79Utils.fmtPos(x, y, z), "20.000 0.000 30.000", "Husbandry-fence anchor sampled the wrong position")
        return 1
    end)
    assertEqual(M79Utils.fmtPos(terrainAnchor.x, terrainAnchor.y, terrainAnchor.z), "20.000 1.000 30.000", "Husbandry-fence wrapper anchor was not projected onto terrain")
    local terrainPointWrapper = createTransformGroup("MPT_HusbandryTerrainPointWrapper")
    local terrainPointNode = createTransformGroup("MPT_HusbandryTerrainPoint")
    link(terrainPointWrapper, terrainPointNode)
    setTranslation(terrainPointNode, 20, 1, 30)
    setUserAttribute(terrainPointNode, "mptFenceScenePosition", UserAttributeType.STRING, "20.000 1.000 30.000")
    setUserAttribute(terrainPointNode, "mptFenceExpectedTranslation", UserAttributeType.STRING, "20.000 1.000 30.000")
    local terrainPoint = {
        node = terrainPointNode,
        position = "20.000 5.000 30.000",
        editable = true,
        afterSegmentIndex = 1
    }
    local terrainPointEntry = {
        fenceSegments = {{id = "panel", start = terrainPoint.position, ["end"] = "22.000 5.000 30.000"}},
        fenceControlPoints = {terrainPoint}
    }
    assertEqual(#MPTFencePreview.getMovedScenePoints(terrainPointEntry, false), 0, "Untouched terrain-aligned point was reported as moved")
    local stagedTerrainPoint = MPTFencePreview.stageFenceFromScene(terrainPointEntry, terrainPointWrapper, false, false)
    assertEqual(stagedTerrainPoint.points[1].position, "20.000 5.000 30.000", "Terrain-aligned point changed its untouched XML position")
    setTranslation(terrainPointNode, 22, 2, 29)
    local movedTerrainPoints = MPTFencePreview.getMovedScenePoints(terrainPointEntry, false)
    assertEqual(#movedTerrainPoints, 1, "Moved terrain-aligned point was not detected")
    assertEqual(movedTerrainPoints[1].observedPosition, "22.000 6.000 29.000", "Moved terrain-aligned point has the wrong XML delta")
    stagedTerrainPoint = MPTFencePreview.stageFenceFromScene(terrainPointEntry, terrainPointWrapper, false, false)
    assertEqual(stagedTerrainPoint.points[1].position, "22.000 6.000 29.000", "Terrain-aligned point movement was not transferred as an XML-position delta")
    delete(terrainPointWrapper)
    local localX, localY, localZ = MPTFencePreview.toWrapperLocalPosition("22 3 35", anchor.x, anchor.y, anchor.z, anchor.rotationY)
    assertEqual(M79Utils.fmtPos(localX, localY, localZ), "-5.000 2.000 2.000", "Fence point was not converted into preview-local coordinates")
    local worldX, worldY, worldZ = MPTFencePreview.toWorldPosition(localX, localY, localZ, anchor.x, anchor.y, anchor.z, anchor.rotationY)
    assertEqual(M79Utils.fmtPos(worldX, worldY, worldZ), "22.000 3.000 35.000", "Preview-local fence point did not convert back to its world position")

    local wrapper = createTransformGroup("MPT_WholeFenceMoveTest")
    setTranslation(wrapper, 20, 0, 30)
    setRotation(wrapper, 0, anchor.rotationY, 0)
    local noMove, noMoveError = prepareAndReadFenceMove(wrapper, false, true)
    assertTrue(noMove == nil and noMoveError == nil, "Unchanged normal fence reported a complete movement")
    setRotation(wrapper, 0, anchor.rotationY + math.pi * 2, 0)
    local equivalentRotationMove, equivalentRotationError = prepareAndReadFenceMove(wrapper, false, true)
    assertTrue(equivalentRotationMove == nil and equivalentRotationError == nil, "Equivalent whole-fence rotation reported a change")
    setRotation(wrapper, 0, anchor.rotationY, 0)
    setTranslation(wrapper, 30, 2, 27)
    local wholeMove, wholeMoveError = prepareAndReadFenceMove(wrapper, false, true)
    assertTrue(wholeMove ~= nil and wholeMoveError == nil, "Normal-fence translation was not detected")
    assertEqual(M79Utils.fmtPos(wholeMove.x, wholeMove.y, wholeMove.z), "10.000 2.000 -3.000", "Normal-fence translation offset differs")
    setScale(wrapper, 1.5, 1, 1)
    local scaleReset, scaleWarning = MPTFencePreview.sanitizeWrapperTransform(wrapper, false)
    local resetFenceSx, resetFenceSy, resetFenceSz = getScale(wrapper)
    local scaledFenceX, scaledFenceY, scaledFenceZ = getTranslation(wrapper)
    assertTrue(scaleReset and hasMessage(scaleWarning, "fenceScale"), "Unsupported fence scale was not reset")
    assertEqual(M79Utils.fmtPos(resetFenceSx, resetFenceSy, resetFenceSz), "1.000 1.000 1.000", "Fence scale reset restored the wrong scale")
    assertEqual(M79Utils.fmtPos(scaledFenceX, scaledFenceY, scaledFenceZ), "30.000 2.000 27.000", "Fence scale reset removed a valid translation")
    setTranslation(wrapper, 25, 1, 28)
    local invalidChainMove, invalidChainError = prepareAndReadFenceMove(wrapper, false, false)
    local invalidResetX, invalidResetY, invalidResetZ = getTranslation(wrapper)
    assertTrue(invalidChainMove == nil and hasMessage(invalidChainError, "invalidChain"), "Invalid fence chain accepted a complete movement")
    assertEqual(M79Utils.fmtPos(invalidResetX, invalidResetY, invalidResetZ), "20.000 0.000 30.000", "Blocked complete fence movement was not restored")
    local stallWrapper = createTransformGroup("MPT_StallFenceMoveTest")
    setTranslation(stallWrapper, 20, 0, 30)
    setRotation(stallWrapper, 0, anchor.rotationY, 0)
    local initialMove, initialError = prepareAndReadFenceMove(stallWrapper, true, true)
    assertTrue(initialMove == nil and initialError == nil, "Unchanged stall fence reported a movement")
    setTranslation(stallWrapper, 24, 2, 28)
    setRotation(stallWrapper, 0.15, anchor.rotationY + 0.3, -0.2)
    local husbandryMove, husbandryMoveError = prepareAndReadFenceMove(stallWrapper, true, true)
    assertTrue(husbandryMove == nil and husbandryMoveError == nil, "Husbandry preview transform was not reset automatically")
    local husbandryX, husbandryY, husbandryZ = getTranslation(stallWrapper)
    local husbandryRx, husbandryRy, husbandryRz = getRotation(stallWrapper)
    assertEqual(M79Utils.fmtPos(husbandryX, husbandryY, husbandryZ), "20.000 0.000 30.000", "Husbandry preview translation was not restored")
    assertTrue(math.abs(husbandryRx) < 0.001 and math.abs(husbandryRy - anchor.rotationY) < 0.001 and math.abs(husbandryRz) < 0.001, "Husbandry preview rotation was not restored")
    delete(stallWrapper)
    local preciseHusbandryWrapper = createTransformGroup("MPT_PreciseHusbandryReset")
    setTranslation(preciseHusbandryWrapper, 20.123456789, 0, 30.987654321)
    setRotation(preciseHusbandryWrapper, 0, 0.123456789, 0)
    local preciseHusbandryPointNode = createTransformGroup("MPT_PreciseHusbandryResetPoint")
    link(preciseHusbandryWrapper, preciseHusbandryPointNode)
    setTranslation(preciseHusbandryPointNode, 100, 0, 0)
    local precisePointX, precisePointY, precisePointZ = getWorldTranslation(preciseHusbandryPointNode)
    local precisePointPosition = M79Utils.fmtPos(precisePointX, precisePointY, precisePointZ)
    setUserAttribute(preciseHusbandryPointNode, "mptFenceScenePosition", UserAttributeType.STRING,
        string.format("%.9f %.9f %.9f", precisePointX, precisePointY, precisePointZ))
    local preciseHusbandryPoint = {
        node = preciseHusbandryPointNode,
        position = precisePointPosition,
        editable = true,
        afterSegmentIndex = 1
    }
    local preciseHusbandryEntry = {
        husbandryFenceSegments = {{id = "panel", start = precisePointPosition, ["end"] = precisePointPosition}},
        husbandryFenceControlPoints = {preciseHusbandryPoint}
    }
    assertTrue(prepareAndReadFenceMove(preciseHusbandryWrapper, true, true) == nil,
        "Precise husbandry wrapper transform was not captured")
    setRotation(preciseHusbandryWrapper, 0, 0.5, 0)
    local preciseReset, preciseResetWarning = MPTFencePreview.sanitizeWrapperTransform(preciseHusbandryWrapper, true)
    assertTrue(preciseReset and preciseResetWarning ~= nil, "Precise husbandry wrapper rotation was not reset")
    local preciseStage, preciseStageError = MPTFencePreview.stageFenceFromScene(
        preciseHusbandryEntry,
        preciseHusbandryWrapper,
        true,
        false
    )
    assertTrue(preciseStage ~= nil and preciseStageError == nil, "Reset husbandry point could not be staged")
    assertEqual(preciseStage.points[1].position, precisePointPosition,
        "Reset husbandry wrapper rotation created a false fence-point movement")
    delete(preciseHusbandryWrapper)
    local husbandryParent = createTransformGroup("MPT_HusbandryParentTransform")
    local husbandryChild = createTransformGroup("MPT_HusbandryChildPreview")
    link(husbandryParent, husbandryChild)
    setWorldTranslation(husbandryChild, 20, 0, 30)
    setWorldRotation(husbandryChild, 0, anchor.rotationY, 0)
    assertTrue(prepareAndReadFenceMove(husbandryChild, true, true) == nil, "Initial husbandry child transform was not captured")
    setTranslation(husbandryParent, 3, 1, -2)
    setRotation(husbandryParent, 0.2, 0.25, -0.1)
    local parentMove, parentMoveError = prepareAndReadFenceMove(husbandryChild, true, true)
    assertTrue(parentMove ~= nil and parentMoveError == nil, "Husbandry parent transform was not detected")
    local parentUpX, parentUpY, parentUpZ = localDirectionToWorld(husbandryParent, 0, 1, 0)
    assertTrue(math.abs(parentUpX) < 0.001 and math.abs(parentUpY - 1) < 0.001 and math.abs(parentUpZ) < 0.001, "Stall parent X/Z rotation was not reset")
    local childLocalX, childLocalY, childLocalZ = getTranslation(husbandryChild)
    assertEqual(M79Utils.fmtPos(childLocalX, childLocalY, childLocalZ), "20.000 0.000 30.000", "Husbandry child local translation changed with its parent")
    delete(husbandryParent)
    setRotation(wrapper, 0, anchor.rotationY + 0.1, 0)
    local rotatedMove, rotatedMoveError = prepareAndReadFenceMove(wrapper, false, true)
    assertTrue(rotatedMove ~= nil and rotatedMoveError == nil, "Whole-fence Y rotation was not detected")
    assertTrue(math.abs(rotatedMove.rotationY - 0.1) < 0.001, "Whole-fence rotation offset differs")
    setRotation(wrapper, 0.1, anchor.rotationY, 0)
    local tiltReset, tiltWarning = MPTFencePreview.sanitizeWrapperTransform(wrapper, false)
    assertTrue(tiltReset and hasMessage(tiltWarning, "fenceTilt"), "Unsupported whole-fence tilt was not reset")
    local tiltedMove, tiltedMoveError = prepareAndReadFenceMove(wrapper, false, true)
    local resetTiltX, _, resetTiltZ = getRotation(wrapper)
    assertTrue(tiltedMove == nil and tiltedMoveError == nil and math.abs(resetTiltX) < 0.001 and math.abs(resetTiltZ) < 0.001, "Reset whole-fence tilt still reported a movement")
    delete(wrapper)

    points[2].editable = false
    local wholeFenceEntry = {
        fenceSegmentChainValid = true,
        fenceSegments = {
            {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
            {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
            {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
        },
        fenceControlPoints = points
    }
    local sceneWrapper = createTransformGroup("MPT_WholeFenceDirectSceneWrapper")
    setTranslation(sceneWrapper, 1, 2, 3)
    setRotation(sceneWrapper, 0, math.pi * 0.5, 0)
    for pointIndex, point in ipairs(points) do
        local pointNode = createTransformGroup("MPT_WholeFenceDirectScenePoint" .. tostring(pointIndex))
        link(sceneWrapper, pointNode)
        setTranslation(pointNode, 0, 0, (pointIndex - 1) * 2)
        point.node = pointNode
    end
    local staged, stageError = MPTFencePreview.stageFenceFromScene(wholeFenceEntry, sceneWrapper, false, true)
    assertTrue(staged ~= nil and stageError == nil, "Normal whole-fence Scenegraph positions could not be staged")
    assertTrue(MPTFencePreview.applyFenceSceneModel(wholeFenceEntry, staged, false), "Staged whole-fence Scenegraph positions could not be applied")
    assertEqual(wholeFenceEntry.fenceSegments[1].start, "1.000 2.000 3.000", "Whole-fence start was not translated")
    assertEqual(wholeFenceEntry.fenceSegments[3]["end"], "7.000 2.000 3.000", "Whole-fence end was not translated")
    assertEqual(#MPTFencePreview.getPendingXmlPoints(wholeFenceEntry, false), 4, "Whole-fence translation omitted locked control points")
    wholeFenceEntry.husbandryFenceSegmentChainValid = true
    wholeFenceEntry.husbandryFenceSegments = wholeFenceEntry.fenceSegments
    wholeFenceEntry.husbandryFenceControlPoints = wholeFenceEntry.fenceControlPoints
    local husbandryStage, husbandryStageError = MPTFencePreview.stageFenceFromScene(wholeFenceEntry, sceneWrapper, true, true)
    assertTrue(husbandryStage ~= nil and husbandryStageError == nil, "Husbandry parent-driven translation was not staged")
    assertTrue(MPTFencePreview.applyFenceSceneModel(wholeFenceEntry, husbandryStage, true),
        "Husbandry parent-driven translation was not applied")
    if getChild(getRootNode(), "terrain") ~= nil and getChild(getRootNode(), "terrain") ~= 0 then
        assertTrue(math.abs(
                select(2, getWorldTranslation(points[1].node))
                - getTerrainHeightAtWorldPos(
                    getChild(getRootNode(), "terrain"),
                    select(1, getWorldTranslation(points[1].node)),
                    0,
                    select(3, getWorldTranslation(points[1].node))
                )
            ) < 0.001,
            "Husbandry control point was not realigned to terrain after the parent transform")
    end
    wholeFenceEntry.fenceSegmentChainValid = false
    local rejectedStage, rejectedStageError = MPTFencePreview.stageFenceFromScene(wholeFenceEntry, sceneWrapper, false, true)
    assertTrue(rejectedStage == nil and hasMessage(rejectedStageError, "invalidChain"), "Invalid normal-fence coordinates were translated")

    local stallRoot = createTransformGroup("MPT scoped stall root")
    link(sceneWrapper, stallRoot)
    local stall = {
        runtimeKey = "placeable:scopedStall",
        position = "0 0 0",
        rotation = "0 0 0",
        hasHusbandryFence = true,
        husbandryFenceControlPoints = {{editable = true, position = "1 0 0", xmlPosition = "0 0 0"}}
    }
    MPTPreviewManager.applyPreviewAttributes(stallRoot, {runtimeKey = stall.runtimeKey, sourceType = "mod"})
    setTranslation(stallRoot, 2, 0, 0)

    local otherFence = {
        runtimeKey = "placeable:scopedOther",
        isFence = true,
        fenceControlPoints = {{editable = true, position = "2 0 0", xmlPosition = "0 0 0"}}
    }
    local otherWrapper = createTransformGroup("MPT unrelated fence")
    link(sceneWrapper, otherWrapper)
    setRotation(otherWrapper, 0.2, 0, 0)

    local context = {
        placeablesCache = {stall, otherFence},
        placeablesByRuntimeKey = {[stall.runtimeKey] = stall, [otherFence.runtimeKey] = otherFence},
        previewNodesByRuntimeKey = {[stall.runtimeKey] = stallRoot, [otherFence.runtimeKey] = otherWrapper}
    }
    local scoped = toolkitClass.collectUnsavedPreviewChanges(context, stall.runtimeKey)
    assertEqual(#scoped.transforms, 1, "Selected stall transform was not collected from its indexed preview")
    assertEqual(scoped.transforms[1].node, stallRoot, "Selected stall returned a different preview")
    assertEqual(#scoped.pendingFenceGroups, 1, "Selected-stall save retained an unrelated fence")
    assertTrue(scoped.pendingFenceGroups[1].auxiliary, "Selected-stall save lost the auxiliary fence")
    assertEqual(scoped.fencePointChangeCount, 1, "Selected-stall fence point count differs")
    assertTrue(math.abs(getRotation(otherWrapper) - 0.2) < 0.001, "Selected save normalized an unrelated fence")
    local all = toolkitClass.collectUnsavedPreviewChanges(context)
    assertEqual(all.fencePointChangeCount, 2, "Save All failed to collect both fence changes")
    assertTrue(math.abs(getRotation(otherWrapper)) < 0.001, "Save All skipped unrelated fence normalization")
    delete(sceneWrapper)
end

function MPTTest:testAdjacentFenceGates()
    local fenceData = {
        panel = {class = "FenceSegment"},
        gate = {class = "FenceGate"}
    }
    local reorderedSegments = {
        {id = "panel", start = "10 0 0", ["end"] = "20 0 0"},
        {id = "panel", start = "20 0 0", ["end"] = "30 0 0"},
        {id = "panel", start = "0 0 0", ["end"] = "10 0 0"}
    }
    local reorderedPoints = MPTFencePreview.buildControlPoints(
        reorderedSegments,
        fenceData,
        "placeable:reorderedFence",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local reorderedAnchor = MPTFencePreview.getFenceAnchor(
        reorderedSegments,
        nil,
        false,
        nil,
        reorderedPoints
    )
    assertEqual(M79Utils.fmtPos(reorderedAnchor.x, reorderedAnchor.y, reorderedAnchor.z), "0.000 0.000 0.000",
        "Fence wrapper anchor followed XML order instead of the directed-series start")
    assertTrue(math.abs(reorderedAnchor.rotationY - math.pi * 0.5) < 0.000001,
        "Reordered fence wrapper does not follow the logical first segment orientation")
    local adjacentGateSegments = {
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"},
        {id = "panel", start = "6 0 0", ["end"] = "8 0 0"},
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "4 0 0"}
    }
    local adjacentGatePoints = MPTFencePreview.buildControlPoints(adjacentGateSegments, fenceData, "placeable:adjacentGates", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertEqual(#adjacentGatePoints.series, 1, "Adjacent gates were split into separate fence series")
    assertEqual(table.concat(adjacentGatePoints.series[1].segmentIndices, ":"), "3:4:1:2",
        "Adjacent gates changed the directed series order")
    local adjacentGateAnchor = MPTFencePreview.getFenceAnchor(
        adjacentGateSegments,
        nil,
        false,
        nil,
        adjacentGatePoints
    )
    assertEqual(M79Utils.fmtPos(adjacentGateAnchor.x, adjacentGateAnchor.y, adjacentGateAnchor.z), "0.000 0.000 0.000",
        "Adjacent-gate fence wrapper stayed at the first XML segment instead of the directed-series start")
    assertEqual(#adjacentGatePoints, 6, "Adjacent gates did not receive two gate-local shared-joint handles")
    local adjacentGatePairs = {}
    local sharedGateHandles = {}
    for _, adjacentPoint in ipairs(adjacentGatePoints) do
        if adjacentPoint.gateSegmentIndex ~= nil then
            adjacentGatePairs[adjacentPoint.gateSegmentIndex] = adjacentGatePairs[adjacentPoint.gateSegmentIndex] or {}
            table.insert(adjacentGatePairs[adjacentPoint.gateSegmentIndex], adjacentPoint)
        end
        if adjacentPoint.position == "4 0 0" then table.insert(sharedGateHandles, adjacentPoint) end
    end
    assertEqual(#(adjacentGatePairs[1] or {}), 2, "First adjacent gate lost its complete control-point pair")
    assertEqual(#(adjacentGatePairs[4] or {}), 2, "Second adjacent gate lost its complete control-point pair")
    assertEqual(#sharedGateHandles, 2, "Adjacent gates did not retain separate handles at their shared joint")
    assertTrue(sharedGateHandles[1].gateSegmentIndex ~= sharedGateHandles[2].gateSegmentIndex,
        "Shared adjacent-gate handles were assigned to the same gate")
    for gateSegmentIndex, gatePair in pairs(adjacentGatePairs) do
        assertTrue(gatePair[1].editable and gatePair[2].editable,
            string.format("Adjacent gate %d remained locked", gateSegmentIndex))
        assertEqual(gatePair[1].gatePartnerPointIndex, gatePair[2].index,
            string.format("Adjacent gate %d has the wrong first partner", gateSegmentIndex))
        assertEqual(gatePair[2].gatePartnerPointIndex, gatePair[1].index,
            string.format("Adjacent gate %d has the wrong second partner", gateSegmentIndex))
    end
    assertTrue(not sharedGateHandles[1].gateSeriesBoundary and not sharedGateHandles[2].gateSeriesBoundary,
        "Internal adjacent-gate handles were exposed as series boundaries")
    assertEqual(MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, 4, nil).gateSegmentIndex, 4,
        "First adjacent-gate handle could not be restored by its segment side")
    assertEqual(MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, nil, 1).gateSegmentIndex, 1,
        "Second adjacent-gate handle could not be restored by its segment side")

    local firstGateStart = MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, nil, 1)
    local firstGateEnd = MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, 1, nil)
    local allowedDirection = MPTFencePreview.getAdjacentGateCrossing(adjacentGatePoints, 1, {
        {point = firstGateStart, observedPosition = "4.250 0 0"},
        {point = firstGateEnd, observedPosition = "6.250 0 0"}
    }, adjacentGateSegments, fenceData)
    assertEqual(allowedDirection, nil, "Separating adjacent gates was incorrectly treated as a gate crossing")
    local blockedDirection, crossedGateIndex = MPTFencePreview.getAdjacentGateCrossing(adjacentGatePoints, 1, {
        {point = firstGateStart, observedPosition = "3.750 0 0"},
        {point = firstGateEnd, observedPosition = "5.750 0 0"}
    }, adjacentGateSegments, fenceData)
    assertEqual(blockedDirection, "previous", "Moving a gate across its previous adjacent gate was not detected")
    assertEqual(crossedGateIndex, 4, "Gate crossing detection returned the wrong adjacent gate")

    local sharedMoveDirection = MPTFencePreview.getAdjacentGateCrossing(adjacentGatePoints, 1, {
        {point = firstGateStart, observedPosition = "3.200 0 0", positionBeforeSeriesMove = "4 0 0"},
        {point = firstGateEnd, observedPosition = "5.200 0 0", positionBeforeSeriesMove = "6 0 0"}
    }, adjacentGateSegments, fenceData)
    assertEqual(sharedMoveDirection, nil, "A shared series move was treated as a gate crossing")
    local relativeDirection, relativeGateIndex = MPTFencePreview.getAdjacentGateCrossing(adjacentGatePoints, 1, {
        {point = firstGateStart, observedPosition = "4.550 0 0", positionBeforeSeriesMove = "3.750 0 0"},
        {point = firstGateEnd, observedPosition = "6.550 0 0", positionBeforeSeriesMove = "5.750 0 0"}
    }, adjacentGateSegments, fenceData)
    assertEqual(relativeDirection, "previous", "A series move hid a gate crossing within the section")
    assertEqual(relativeGateIndex, 4, "A crossing within a moved section returned the wrong adjacent gate")

    local secondGateStart = MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, nil, 4)
    local secondGateEnd = MPTFencePreview.findControlPointBySegmentSides(adjacentGatePoints, 4, nil)
    blockedDirection, crossedGateIndex = MPTFencePreview.getAdjacentGateCrossing(adjacentGatePoints, 4, {
        {point = secondGateStart, observedPosition = "2.250 0 0"},
        {point = secondGateEnd, observedPosition = "4.250 0 0"}
    }, adjacentGateSegments, fenceData)
    assertEqual(blockedDirection, "next", "Moving a gate across its next adjacent gate was not detected")
    assertEqual(crossedGateIndex, 1, "Reverse gate crossing detection returned the wrong adjacent gate")

    local filledAdjacentGateSegments = {
        {id = "gate", start = "4.5 0 0", ["end"] = "6.5 0 0"},
        {id = "panel", start = "6.5 0 0", ["end"] = "8 0 0"},
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "4 0 0", ["end"] = "4.5 0 0"}
    }
    local filledAdjacentGatePoints = MPTFencePreview.buildControlPoints(
        filledAdjacentGateSegments,
        fenceData,
        "placeable:filledAdjacentGates",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local filledGateStart = MPTFencePreview.findControlPointBySegmentSides(filledAdjacentGatePoints, 5, 1)
    local filledGateEnd = MPTFencePreview.findControlPointBySegmentSides(filledAdjacentGatePoints, 1, 2)
    blockedDirection, crossedGateIndex = MPTFencePreview.getAdjacentGateCrossing(filledAdjacentGatePoints, 1, {
        {point = filledGateStart, observedPosition = "3.750 0 0"},
        {point = filledGateEnd, observedPosition = "5.750 0 0"}
    }, filledAdjacentGateSegments, fenceData)
    assertEqual(blockedDirection, "previous", "A gate crossing over one intervening normal segment was not detected")
    assertEqual(crossedGateIndex, 4, "Filled gate crossing detection returned the wrong adjacent gate")

    local closedAdjacentGatePoints = MPTFencePreview.buildControlPoints({
        {id = "gate", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "0 0 0"}
    }, fenceData, "placeable:closedAdjacentGates", {
        allowOpenEnds = true,
        allowGatePoints = true
    })
    assertTrue(closedAdjacentGatePoints.series[1].closed, "Closed adjacent gates lost their closed-series identity")
    for _, closedGatePoint in ipairs(closedAdjacentGatePoints) do
        assertTrue(closedGatePoint.gateSegmentIndex ~= nil and not closedGatePoint.gateSeriesBoundary,
            "Closed adjacent-gate joint was exposed as an open series boundary")
    end
end

function MPTTest:testFenceOverlapOutlines()
    local outlineStarts = {}
    local emittedLines = 0
    local function captureLine(_, _, z, r, g, b)
        if r == 0 and g == 0.8 and b == 1 then return end
        emittedLines = emittedLines + 1
        if (emittedLines - 1) % 8 == 0 then
            table.insert(outlineStarts, z)
        end
    end
    local function draw(segments, series)
        outlineStarts = {}
        emittedLines = 0
        MPTFencePreview.drawEntry({}, {
            isFence = true,
            runtimeKey = "placeable:mptOverlapOutlineTest",
            status = {previewLoaded = true},
            fenceSegments = segments,
            fenceControlPoints = {segmentSeries = series}
        }, captureLine)
    end

    local first, second = {index = 1}, {index = 2}
    local segments = {
        {start = "1 0 0", ["end"] = "1 0 4"},
        {start = "1.009 0 2", ["end"] = "1.009 0 4"},
        {start = "1.009 0 1", ["end"] = "1.009 0 3"},
        {start = "1.011 0 0", ["end"] = "1.011 0 4"},
        {start = "1 0 4", ["end"] = "1 0 6"},
        {start = "1 0 0", ["end"] = "1 0 4"}
    }
    draw(segments, {first, second, second, second, first, second})
    assertEqual(emittedLines, 24, "Sweep changed overlap detection at the distance tolerance or segment boundary")
    assertEqual(#outlineStarts, 3, "Expected three pairs with outline lines")
    assertTrue(math.abs(outlineStarts[1] - 2) < 0.00001 and math.abs(outlineStarts[2] - 1) < 0.00001,
        "Fence overlaps were drawn in coordinate order instead of segment order")

    local pair, membership = {segments[1], segments[6]}, {first, second}
    draw(pair, membership)
    draw(pair, membership)
    assertEqual(emittedLines, 8, "Repeated draw lost the overlap")
    segments[6].start, segments[6]["end"] = "5 0 0", "5 0 4"
    draw(pair, membership)
    assertEqual(emittedLines, 0, "Moving an existing segment left a stale overlap")
    segments[6].start, segments[6]["end"] = segments[1].start, segments[1]["end"]
    draw(pair, membership)
    assertEqual(emittedLines, 8, "Restoring an existing segment did not restore the overlap")
    pair[3], membership[3] = segments[5], first
    membership[2] = first
    draw(pair, membership)
    assertEqual(emittedLines, 0, "Segments in the same series drew an overlap")
    membership[3] = second
    draw(pair, membership)
    assertEqual(emittedLines, 0, "Touching series drew an overlap")
    membership[2] = second
    draw(pair, membership)
    assertEqual(emittedLines, 8, "Series reassignment did not restore the overlap")

    draw({
        {start = "0 0 0", ["end"] = "4 0 0"},
        {start = "3 0.009 0", ["end"] = "1 0.009 0"}
    }, {first, second})
    assertEqual(emittedLines, 8, "A reversed overlap within the vertical tolerance was pruned")
end

function MPTTest:testPanelAdjustment(toolkitClass)
    if MPTPreviewManager.getTemporaryRoot() ~= nil then
        return skip("A temporary preview root already exists; preserving the current previews")
    end
    local design = "data/placeables/brandless/fences/US/fence01/fence01.xml"
    if not fileExists(gamePath .. design) then return skip("Base-game fence fixture is unavailable") end
    local directory = getAppDataPath() .. "mpt_snap_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999) .. "/"
    local filename = directory .. "placeables.xml"
    local previous = getNumSelected() == 1 and getSelection(0) or nil
    createFolder(directory)
    local xmlId
    local ok, err = pcall(function()
        local key = "placeables.placeable(0)"
        xmlId = createXMLFile("mptSnap", filename, "placeables")
        assertTrue(xmlId ~= nil and xmlId ~= 0, "Could not create panel fixture")
        setXMLString(xmlId, key .. "#filename", "$" .. design)
        setXMLString(xmlId, key .. "#uniqueId", "mptSnap")
        setXMLString(xmlId, key .. "#position", "0 -151 0")
        setXMLString(xmlId, key .. "#rotation", "0 0 0")
        local segment = M79Utils.getFenceSegmentRoot(key, false) .. "(0)"
        setXMLString(xmlId, segment .. "#id", "SEGMENT")
        setXMLString(xmlId, segment .. "#start", "100 60 -400")
        setXMLString(xmlId, segment .. "#end", "104 60 -400")
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not save panel fixture")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil
        local toolkit = toolkitClass.newHeadless()
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = directory
        toolkit.uiErrorPrinter = printWarning
        assertTrue(toolkit:loadPlaceablesCache(), "Panel fixture could not be loaded")
        local entry = toolkit.placeablesByUniqueId.mptSnap
        local check = XMLFile.load("mptRepairConflict", filename)
        local groups = {{entry=entry, points={}, checkRepairLayout=true}}
        local valid = MPTXmlTransaction.verifyFenceGroups(check, groups, false)
        for _, field in ipairs({"filename", "position", "rotation", "modName"}) do
            local changed = XMLFile.load("mptRepairChanged", filename)
            changed:setString(key .. "#" .. field, "changed")
            local accepted = MPTXmlTransaction.verifyFenceGroups(changed, groups, false)
            changed:delete()
            valid = valid and not accepted
        end
        check:delete()
        assertTrue(valid, "Repair did not enforce the cached model and transform")
        assertTrue(toolkit:recreateModPlaceableNodeFromConfig(entry), "Panel preview missing")
        local point = MPTFencePreview.findControlPointBySegmentSides(entry.fenceControlPoints, 1, nil)
        toolkit:selectScenegraphNodeFromUI(point.node)
        local function move(x, expected)
            setWorldTranslation(point.node, x, 60, -400)
            assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
            local actual = getWorldTranslation(point.node)
            assertTrue(math.abs(actual-expected) < 0.001, "Panel point at " .. actual .. " expected " .. expected)
        end
        toolkit.settings.autoPanelLength = true
        local start = MPTFencePreview.findControlPointBySegmentSides(entry.fenceControlPoints, nil, 1)
        toolkit:selectScenegraphNodeFromUI(start.node)
        setWorldTranslation(start.node, 101.3, 60, -400)
        assertTrue(toolkit:updateSelectedFencePreviewFromUI())
        assertTrue(math.abs(getWorldTranslation(start.node) - 101.6) < 0.001, "Start did not snap")
        setWorldTranslation(start.node, 100, 60, -400)
        assertTrue(toolkit:updateSelectedFencePreviewFromUI())
        toolkit:selectScenegraphNodeFromUI(point.node)
        move(102.7, 102.4)
        toolkit.settings.autoPanelLength = false
        move(103.3, 103.3)
        toolkit.settings.autoPanelLength = true
        move(103.2, 103.6)
        local original = MPTPlaceablesCache.load(filename, {})
        assertEqual(original.placeablesByUniqueId.mptSnap.fenceSegments[1]["end"], "104 60 -400")
        assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
        local state = MPTPlaceablesCache.load(filename, {})
        local x = M79Utils.parseVec3(state.placeablesByUniqueId.mptSnap.fenceSegments[1]["end"])
        assertTrue(math.abs(x - 103.6) < 0.001)
    end)
    MPTXmlTransaction.closeXml(xmlId)
    clearSelection()
    MPTPreviewManager.clearTemporaryRoot()
    if previous ~= nil and entityExists(previous) then addSelection(previous) end
    deleteTestFolder(directory)
    if not ok then error(err, 0) end
end

function MPTTest:testTemporaryFenceSnap(toolkitClass, mode, gap)
    if MPTPreviewManager.getTemporaryRoot() ~= nil then
        return skip("A temporary preview root already exists; preserving the current previews")
    end
    local design = "data/placeables/brandless/fences/EU/fence02/fence02.xml"
    if not fileExists(gamePath .. design) then return skip("Base-game fence fixture is unavailable") end
    local directory = getAppDataPath() .. "mpt_snap_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. math.random(1000, 9999) .. "/"
    local filename = directory .. "placeables.xml"
    local previous = getNumSelected() == 1 and getSelection(0) or nil
    createFolder(directory)
    local xmlId
    local ok, err = pcall(function()
        local key = "placeables.placeable(0)"
        xmlId = createXMLFile("mptSnap", filename, "placeables")
        assertTrue(xmlId ~= nil and xmlId ~= 0, "Could not create closed fence")
        setXMLString(xmlId, key .. "#filename", "$" .. design)
        setXMLString(xmlId, key .. "#uniqueId", "mptSnap")
        setXMLString(xmlId, key .. "#position", "0 -151 0")
        setXMLString(xmlId, key .. "#rotation", "0 0 0")
        local corners = {"100 60 -400", "108 60 -400", "108 60 -392", "100 60 -392"}
        for i, corner in ipairs(corners) do
            local segment = M79Utils.getFenceSegmentRoot(key, false) .. "(" .. (i - 1) .. ")"
            setXMLString(xmlId, segment .. "#id", "SEGMENT")
            setXMLString(xmlId, segment .. "#start", corner)
            setXMLString(xmlId, segment .. "#end", corners[i % 4 + 1])
        end
        assertTrue(saveXMLFile(xmlId) ~= false, "Could not save closed fence")
        MPTXmlTransaction.closeXml(xmlId)
        xmlId = nil
        local toolkit = toolkitClass.newHeadless()
        toolkit.settings.placeablesConfigFilename = filename
        toolkit.settings.backupFolder = directory
        toolkit.uiErrorPrinter = printWarning
        assertTrue(toolkit:loadPlaceablesCache(), "Closed fence could not be loaded")
        local entry = toolkit.placeablesByUniqueId.mptSnap
        assertTrue(toolkit:recreateModPlaceableNodeFromConfig(entry), "Closed preview missing")
        local joint = MPTFencePreview.findControlPointBySegmentSides(entry.fenceControlPoints, 4, 1)
        toolkit:selectScenegraphNodeFromUI(joint.node)
        assertTrue(toolkit:openSelectedFenceSeriesAtPointFromUI(), tostring(toolkit.lastUIStatus))
        assertEqual(#entry.fenceControlPoints, 5, "Temporary opening missing")
        local automatic = mode == "autoEnd" or mode == "autoStart"
        local startSide = mode == "all" or mode == "autoStart"
        local boundary = entry.fenceControlPoints[startSide and 1 or 5]
        if startSide then toolkit:selectScenegraphNodeFromUI(boundary.node) end
        assertEqual(getSelection(0), boundary.node, "Unexpected opening selection")
        local x, y, z = getWorldTranslation(boundary.node)
        if gap > 0 then setWorldTranslation(boundary.node, x + gap, y + 0.35, z) end
        if automatic then
            -- No draw tick between opening the section and moving the boundary.
            local updates = 0
            toolkit.ui = {
                refreshEntry = function() end,
                selectFromScenegraph = function() return true end,
                refreshFenceNodeReferences = function() updates = updates + 1 end
            }
            toolkit:updateFencePreviewAfterTransform()
            for _ = 1, 5 do toolkit:updateFencePreviewAfterTransform() end
            assertEqual(updates, 0, "Opening bypassed the six stable frames")
            toolkit:updateFencePreviewAfterTransform()
            assertEqual(updates, gap > 0 and 1 or 0, "Unexpected automatic update count")
            for _ = 1, 8 do toolkit:updateFencePreviewAfterTransform() end
            assertEqual(updates, gap > 0 and 1 or 0, "Repeated automatic update")
            toolkit.ui = nil
        elseif mode == "preview" then
            assertTrue(toolkit:updateSelectedFencePreviewFromUI(), tostring(toolkit.lastUIStatus))
        elseif mode == "all" then
            assertTrue(toolkit:syncAllFromUI(), tostring(toolkit.lastUIStatus))
        else
            assertTrue(toolkit:saveSelectedChangesFromUI(), tostring(toolkit.lastUIStatus))
        end
        local saved = toolkit.placeablesByUniqueId.mptSnap
        local points = saved.fenceControlPoints
        local unchangedSave = gap == 0 and (mode == "selected" or mode == "all")
        local snapped = unchangedSave or (gap > 0 and gap <= 0.5)
        assertEqual(#points, snapped and 4 or 5, "Unexpected point count after snap")
        assertEqual(points.series[1].closed, snapped, "Wrong section topology")
        local pending = automatic and gap > 0.5
        assertEqual(#MPTFencePreview.getPendingXmlPoints(saved, false), pending and 1 or 0, "Unexpected pending XML edit")
        if snapped then
            assertTrue(saved.fenceOpenedSeriesBreaks == nil, "Temporary opening survived snap")
            local restored = MPTFencePreview.findControlPointBySegmentSides(points, 4, 1)
            assertTrue(restored ~= nil and restored.kind == "joint", "Missing restored joint")
            assertEqual(getSelection(0), restored.node, "Selection did not follow the joint")
        end
        local state, loaded = MPTPlaceablesCache.load(filename, {})
        assertTrue(loaded, "Cannot reload snap fixture")
        local segments = state.placeablesByUniqueId.mptSnap.fenceSegments
        local endX = M79Utils.parseVec3(segments[4]["end"])
        assertTrue(math.abs(endX - (not automatic and gap > 0.5 and 100 + gap or 100)) < 0.001, "Unexpected XML endpoint")
    end)
    MPTXmlTransaction.closeXml(xmlId)
    clearSelection()
    MPTPreviewManager.clearTemporaryRoot()
    if previous ~= nil and entityExists(previous) then addSelection(previous) end
    deleteTestFolder(directory)
    if not ok then error(err, 0) end
end

function MPTTest:testClosedFenceSeriesOpening()
    local fenceData = {panel = {class = "FenceSegment"}}
    local closedSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "2 0 2"},
        {id = "panel", start = "2 0 2", ["end"] = "0 0 2"},
        {id = "panel", start = "0 0 2", ["end"] = "0 0 0"}
    }
    local closedPoints = MPTFencePreview.buildControlPoints(
        closedSegments,
        fenceData,
        "placeable:closed",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    assertEqual(#closedPoints.series, 1, "Closed directed fence was split into multiple sections")
    assertTrue(closedPoints.series[1].closed, "Closed directed fence section was not marked as closed")
    assertEqual(#closedPoints, 4, "Closed fence section did not contain joints only")
    local openedLinkKey, openedLinkError = MPTFencePreview.getOpenedSeriesBreak(closedPoints, closedPoints[1])
    assertTrue(openedLinkKey ~= nil, "Closed fence joint could not be prepared for opening: " .. tostring(openedLinkError))
    local openedPoints = MPTFencePreview.buildControlPoints(
        closedSegments,
        fenceData,
        "placeable:opened",
        {
            allowOpenEnds = true,
            allowGatePoints = true,
            openedSeriesBreaks = {[openedLinkKey] = true}
        }
    )
    assertEqual(#openedPoints.series, 1, "Opening one closed joint split the fence into multiple sections")
    assertTrue(not openedPoints.series[1].closed, "Temporarily opened fence section remained marked as closed")
    assertEqual(#openedPoints, 5, "Opened joint did not become two independent boundary points")
    assertEqual(openedPoints[1].kind, "start", "Opened fence section has no independent start point")
    assertEqual(openedPoints[#openedPoints].kind, "end", "Opened fence section has no independent end point")
    assertEqual(openedPoints[1].position, openedPoints[#openedPoints].position,
        "Opening a fence section created an automatic geometric gap")
end

function MPTTest:testFenceSeriesJoining()
    local fenceData = {
        panel = {class = "FenceSegment"},
        gate = {class = "FenceGate"}
    }
    local joinPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.4 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "10 0 0", ["end"] = "12 0 0"},
        {id = "panel", start = "12.3 0 0", ["end"] = "14 0 0"}
    }, fenceData, "placeable:join", {allowOpenEnds = true, allowGatePoints = true})
    local movedJoinEnd = MPTFencePreview.findControlPointByPosition(joinPoints, "2 0 0")
    local joinStart = MPTFencePreview.findControlPointByPosition(joinPoints, "2.4 0 0")
    local untouchedGapEnd = MPTFencePreview.findControlPointByPosition(joinPoints, "12 0 0")
    local untouchedGapStart = MPTFencePreview.findControlPointByPosition(joinPoints, "12.3 0 0")
    local snappedJoinPositions, joinedSeriesCount, ambiguousJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        joinPoints,
        {{point = movedJoinEnd, observedPosition = "2.1 0 0"}},
        0.5
    )
    assertEqual(joinedSeriesCount, 1, "Moved end near a unique start was not accepted for joining")
    assertEqual(ambiguousJoinCount, 0, "Unique moved end-to-start join was reported as ambiguous")
    assertEqual(snappedJoinPositions[movedJoinEnd], joinStart.position, "Moved end did not snap to the stationary start")
    assertTrue(snappedJoinPositions[untouchedGapEnd] == nil and snappedJoinPositions[untouchedGapStart] == nil,
        "Unmoved existing small gap was included in automatic joining")

    local toleranceJoinPositions, toleranceJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        joinPoints,
        {{point = movedJoinEnd, observedPosition = "1.9 0 0"}}
    )
    assertEqual(toleranceJoinCount, 1, "Fence-series join did not include the exact 0.5 m tolerance boundary")
    assertEqual(toleranceJoinPositions[movedJoinEnd], joinStart.position, "Tolerance-boundary join used the wrong target")
    local outsideJoinPositions, outsideJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        joinPoints,
        {{point = movedJoinEnd, observedPosition = "1.899 0 0"}},
        0.5
    )
    assertEqual(outsideJoinCount, 0, "Fence-series join exceeded the 0.5 m tolerance")
    assertTrue(outsideJoinPositions[movedJoinEnd] == nil, "Outside-tolerance end was snapped")

    local movedJoinStart = joinStart
    local startSnapPositions, startJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        joinPoints,
        {{point = movedJoinStart, observedPosition = "2.3 0 0"}},
        0.5
    )
    assertEqual(startJoinCount, 1, "Moved start near a unique end was not accepted for joining")
    assertEqual(startSnapPositions[movedJoinStart], movedJoinEnd.position, "Moved start did not snap to the stationary end")
    local bothMovedPositions, bothMovedJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        joinPoints,
        {
            {point = movedJoinEnd, observedPosition = "2.2 0 0"},
            {point = movedJoinStart, observedPosition = "2.3 0 0"}
        },
        0.5
    )
    assertEqual(bothMovedJoinCount, 1, "Two moved compatible boundaries created more or fewer than one join")
    assertEqual(bothMovedPositions[movedJoinEnd], "2.3 0 0", "Two moved boundaries did not retain the directed start position")
    assertTrue(bothMovedPositions[movedJoinStart] == nil, "Two moved boundaries snapped both sides instead of the directed end")

    local saveJoinSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.4 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "12 0 0", ["end"] = "14 0 0"},
        {id = "panel", start = "14.3 0 0", ["end"] = "16 0 0"}
    }
    local saveJoinPoints = MPTFencePreview.buildControlPoints(
        saveJoinSegments,
        fenceData,
        "placeable:saveJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local saveMovedEnd = MPTFencePreview.findControlPointByPosition(saveJoinPoints, "2 0 0")
    local saveJoinStart = MPTFencePreview.findControlPointByPosition(saveJoinPoints, "2.4 0 0")
    saveMovedEnd.position = "2.1 0 0"
    saveMovedEnd.seriesJoinPending = true
    local preparedJoinCount, preparedAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = saveJoinSegments,
        fenceControlPoints = saveJoinPoints
    }, false, {saveMovedEnd})
    assertEqual(preparedJoinCount, 1, "Pending moved end was not joined during save preparation")
    assertEqual(preparedAmbiguousCount, 0, "Pending unique save join was reported as ambiguous")
    assertEqual(saveMovedEnd.position, saveJoinStart.position, "Save preparation did not snap the moved end")
    local rebuiltJoinPoints = MPTFencePreview.buildControlPoints(
        saveJoinSegments,
        {panel = {class = "FenceSegment"}},
        "mptTest:rebuiltSeriesJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    assertEqual(#rebuiltJoinPoints.series, 3, "Joined save model changed more or fewer than the intended single series pair")
    assertTrue(rebuiltJoinPoints.segmentSeries[1] == rebuiltJoinPoints.segmentSeries[2],
        "Joined save model did not place the connected segments in one fence series")
    assertTrue(rebuiltJoinPoints.segmentSeries[3] ~= rebuiltJoinPoints.segmentSeries[4],
        "Joined save model also closed the unrelated existing small gap")
    local restoredFromEnd = MPTFencePreview.findControlPointBySegmentSides(
        rebuiltJoinPoints,
        saveMovedEnd.beforeSegmentIndex,
        nil
    )
    local restoredFromStart = MPTFencePreview.findControlPointBySegmentSides(
        rebuiltJoinPoints,
        nil,
        saveJoinStart.afterSegmentIndex
    )
    assertTrue(restoredFromEnd ~= nil and restoredFromEnd == restoredFromStart,
        "Disappearing boundary-point selections did not resolve to the rebuilt joint")
    assertEqual(restoredFromEnd.kind, "joint", "Rebuilt fence-series selection did not target the joined control point")
    assertEqual(saveJoinSegments[1]["end"], saveJoinStart.position, "Save preparation did not update the moved XML segment side")
    assertEqual(saveJoinSegments[3]["end"], "14 0 0", "Save preparation changed an unrelated existing gap")

    local selectedOnlySegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.4 0 0", ["end"] = "4 0 0"}
    }
    local selectedOnlyPoints = MPTFencePreview.buildControlPoints(
        selectedOnlySegments,
        fenceData,
        "placeable:selectedOnlyJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local selectedMovedEnd = MPTFencePreview.findControlPointByPosition(selectedOnlyPoints, "2 0 0")
    local excludedPendingStart = MPTFencePreview.findControlPointByPosition(selectedOnlyPoints, "2.4 0 0")
    selectedMovedEnd.position = "2.1 0 0"
    selectedMovedEnd.seriesJoinPending = true
    excludedPendingStart.position = "2.2 0 0"
    excludedPendingStart.seriesJoinPending = true
    local selectedOnlyJoinCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = selectedOnlySegments,
        fenceControlPoints = selectedOnlyPoints
    }, false, {selectedMovedEnd})
    assertEqual(selectedOnlyJoinCount, 0, "Selected-series save joined an excluded unsaved counterpart")
    assertEqual(selectedMovedEnd.position, "2.1 0 0", "Selected-series save moved a boundary toward an excluded counterpart")

    local sameSeriesSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "0.3 0 0"}
    }
    local sameSeriesPoints = MPTFencePreview.buildControlPoints(
        sameSeriesSegments,
        fenceData,
        "placeable:sameSeriesJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    assertEqual(#sameSeriesPoints.series, 1, "Open same-series fixture was split unexpectedly")
    local sameSeriesStart = sameSeriesPoints[1]
    local sameSeriesEnd = sameSeriesPoints[#sameSeriesPoints]
    local sameSeriesPositions, sameSeriesJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        sameSeriesPoints,
        {{point = sameSeriesEnd, observedPosition = "0.2 0 0"}},
        0.5
    )
    assertEqual(sameSeriesJoinCount, 1, "Open ends of the same fence series could not close the section")
    assertEqual(sameSeriesPositions[sameSeriesEnd], sameSeriesStart.position,
        "Same-series end did not snap to its directed start")
    local sameSeriesCandidate, sameSeriesCandidateError = MPTFencePreview.findSeriesJoinCandidate(
        sameSeriesPoints,
        sameSeriesEnd,
        0.5
    )
    assertTrue(sameSeriesCandidateError == nil and sameSeriesCandidate == sameSeriesStart,
        "Open/Close candidate lookup did not find the same-series counterpart")

    local singleSegmentPoints = MPTFencePreview.buildControlPoints(
        {{id = "panel", start = "0 0 0", ["end"] = "0.3 0 0"}},
        fenceData,
        "placeable:singleSegmentJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local singleSegmentPositions, singleSegmentJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        singleSegmentPoints,
        {{point = singleSegmentPoints[#singleSegmentPoints], observedPosition = "0.2 0 0"}},
        0.5
    )
    assertEqual(singleSegmentJoinCount, 0, "A one-segment series collapsed into itself")
    assertTrue(next(singleSegmentPositions) == nil, "A one-segment series received a same-series snap")
    local singleSegmentCandidate = MPTFencePreview.findSeriesJoinCandidate(
        singleSegmentPoints,
        singleSegmentPoints[#singleSegmentPoints],
        0.5
    )
    assertTrue(singleSegmentCandidate == nil, "Open/Close candidate lookup accepted a one-segment self-join")

    local heightDifferenceSegments = {
        {id = "panel", start = "0 10 0", ["end"] = "2 10 0"},
        {id = "gate", start = "2 10 0", ["end"] = "4 10 0"},
        {id = "panel", start = "4.003 10.596 0.002", ["end"] = "6 10.596 0.002"}
    }
    local heightDifferencePoints = MPTFencePreview.buildControlPoints(
        heightDifferenceSegments,
        fenceData,
        "placeable:heightDifferenceJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local stationaryGateEnd = MPTFencePreview.findControlPointByPosition(heightDifferencePoints, "4 10 0")
    local movedNormalStart = MPTFencePreview.findControlPointByPosition(heightDifferencePoints, "4.003 10.596 0.002")
    assertTrue(stationaryGateEnd ~= nil and stationaryGateEnd.gateSeriesBoundary,
        "Stationary gate end was not exposed as a series boundary")
    local heightDifferencePositions, heightDifferenceJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        heightDifferencePoints,
        {{point = movedNormalStart, observedPosition = movedNormalStart.position}},
        0.5
    )
    assertEqual(heightDifferenceJoinCount, 1,
        "Terrain height difference blocked a horizontally compatible normal-start to gate-end join")
    assertEqual(heightDifferencePositions[movedNormalStart], stationaryGateEnd.position,
        "Horizontal join did not adopt all XYZ coordinates from the stationary gate end")

    local excessiveHorizontalSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 50 0.501", ["end"] = "4 50 0.501"}
    }
    local excessiveHorizontalPoints = MPTFencePreview.buildControlPoints(
        excessiveHorizontalSegments,
        fenceData,
        "placeable:excessiveHorizontalJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local excessiveHorizontalEnd = MPTFencePreview.findControlPointByPosition(excessiveHorizontalPoints, "2 0 0")
    local excessiveHorizontalPositions, excessiveHorizontalJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        excessiveHorizontalPoints,
        {{point = excessiveHorizontalEnd, observedPosition = excessiveHorizontalEnd.position}},
        0.5
    )
    assertEqual(excessiveHorizontalJoinCount, 0, "Horizontal X/Z join tolerance was exceeded")
    assertTrue(next(excessiveHorizontalPositions) == nil,
        "Outside-tolerance horizontal boundary was snapped despite its height")

    local gateStartSegments = {
        {id = "gate", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "-2 0 0", ["end"] = "-0.3 0 0"}
    }
    local gateStartPoints = MPTFencePreview.buildControlPoints(
        gateStartSegments,
        fenceData,
        "placeable:gateStartJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local movedGateStart = gateStartPoints[1]
    local movedGateStartPartner = gateStartPoints[movedGateStart.gatePartnerPointIndex]
    assertTrue(movedGateStart.gateSeriesBoundary, "Gate at the series start was not marked as a joinable boundary")
    assertTrue(not movedGateStartPartner.gateSeriesBoundary, "Inner gate endpoint was marked as a series boundary")
    movedGateStart.position = "-0.1 0 0"
    movedGateStartPartner.position = "1.9 0 0"
    movedGateStart.seriesJoinPending = true
    local pendingGateStart = {movedGateStart}
    local gateStartJoinCount, gateStartAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = gateStartSegments,
        fenceControlPoints = gateStartPoints
    }, false, pendingGateStart)
    assertEqual(#pendingGateStart, 2, "Missing rigid partner must be queued exactly once")
    assertTrue(pendingGateStart[2] == movedGateStartPartner and movedGateStartPartner.seriesJoinPending,
        "Gate partner was not marked for saving")
    assertEqual(gateStartJoinCount, 1, "Gate at the series start was not joined to a unique preceding end")
    assertEqual(gateStartAmbiguousCount, 0, "Unique gate-start join was reported as ambiguous")
    assertEqual(movedGateStart.position, "-0.3 0 0", "Gate start did not snap to the preceding series end")
    assertEqual(movedGateStartPartner.position, "1.700000000 0.000000000 0.000000000",
        "Gate-start snap did not translate its rigid partner")
    assertEqual(gateStartSegments[1].start, movedGateStart.position, "Gate-start snap did not update the gate start side")
    assertEqual(gateStartSegments[1]["end"], movedGateStartPartner.position, "Gate-start snap changed the gate width")
    assertEqual(gateStartSegments[2].start, movedGateStartPartner.position,
        "Gate-start snap did not retain the connected following segment")

    local gateEndSegments = {
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "gate", start = "2 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "4.3 0 0", ["end"] = "6 0 0"}
    }
    local gateEndPoints = MPTFencePreview.buildControlPoints(
        gateEndSegments,
        fenceData,
        "placeable:gateEndJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local movedGateEnd = gateEndPoints[3]
    local movedGateEndPartner = gateEndPoints[movedGateEnd.gatePartnerPointIndex]
    assertTrue(movedGateEnd.gateSeriesBoundary, "Gate at the series end was not marked as a joinable boundary")
    assertTrue(not movedGateEndPartner.gateSeriesBoundary, "Inner gate start was marked as a series boundary")
    movedGateEnd.position = "4.1 0 0"
    movedGateEndPartner.position = "2.1 0 0"
    movedGateEnd.seriesJoinPending = true
    local gateEndJoinCount, gateEndAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = gateEndSegments,
        fenceControlPoints = gateEndPoints
    }, false, {movedGateEndPartner, movedGateEnd})
    assertEqual(gateEndJoinCount, 1, "Gate at the series end was not joined to a unique following start")
    assertEqual(gateEndAmbiguousCount, 0, "Unique gate-end join was reported as ambiguous")
    assertEqual(movedGateEnd.position, "4.3 0 0", "Gate end did not snap to the following series start")
    assertEqual(movedGateEndPartner.position, "2.300000000 0.000000000 0.000000000",
        "Gate-end snap did not translate its rigid partner")
    assertEqual(gateEndSegments[1]["end"], movedGateEndPartner.position,
        "Gate-end snap did not retain the connected preceding segment")
    assertEqual(gateEndSegments[2].start, movedGateEndPartner.position, "Gate-end snap changed the gate width")
    assertEqual(gateEndSegments[2]["end"], movedGateEnd.position, "Gate-end snap did not update the gate end side")

    do
    local isolatedGateSegments = {
        {id = "gate", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.3 0 0", ["end"] = "4 0 0"}
    }
    local isolatedGatePoints = MPTFencePreview.buildControlPoints(
        isolatedGateSegments,
        fenceData,
        "placeable:isolatedGateJoin",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    assertTrue(not isolatedGatePoints[1].gateSeriesBoundary and not isolatedGatePoints[2].gateSeriesBoundary,
        "Single-gate section was treated as a gate belonging to another fence series")
    assertTrue(isolatedGatePoints[1].gateRecoveryBoundary and isolatedGatePoints[2].gateRecoveryBoundary,
        "Single-gate section did not expose bounded same-placeable recovery sides")
    isolatedGatePoints[2].seriesJoinPending = true
    local isolatedGateJoinCount, isolatedGateAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = isolatedGateSegments,
        fenceControlPoints = isolatedGatePoints
    }, false, {isolatedGatePoints[1], isolatedGatePoints[2]})
    assertEqual(isolatedGateJoinCount, 1,
        "Moved one-segment gate could not join a unique same-design normal series")
    assertEqual(isolatedGateAmbiguousCount, 0,
        "Unique moved one-segment gate join was reported as ambiguous")
    assertEqual(isolatedGatePoints[2].position, "2.3 0 0",
        "Moved one-segment gate end did not snap to the following normal start")
    assertEqual(isolatedGatePoints[1].position, "0.300000000 0.000000000 0.000000000",
        "Moved one-segment gate did not translate its rigid partner")
    local isolatedNormalStart = MPTFencePreview.findControlPointByPosition(isolatedGatePoints, "2.3 0 0")
    isolatedNormalStart.position = "2.2 0 0"
    isolatedNormalStart.seriesJoinPending = true
    local recoveredGateJoinCount, recoveredGateAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = isolatedGateSegments,
        fenceControlPoints = isolatedGatePoints
    }, false, {isolatedNormalStart})
    assertEqual(recoveredGateJoinCount, 1,
        "Moved normal boundary could not recover a stationary one-segment gate series")
    assertEqual(recoveredGateAmbiguousCount, 0,
        "Unique one-segment gate recovery was reported as ambiguous")
    assertEqual(isolatedNormalStart.position, isolatedGatePoints[2].position,
        "Recovered normal boundary did not snap to the stationary gate end")

    local splitGateRecoverySegments = {
        {id = "gate", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.02 0 0", ["end"] = "3.98 0 0"},
        {id = "gate", start = "4 0 0", ["end"] = "6 0 0"}
    }
    local splitGateRecoveryPoints = MPTFencePreview.buildControlPoints(
        splitGateRecoverySegments,
        fenceData,
        "placeable:splitGateRecovery",
        {allowOpenEnds = true, allowGatePoints = true}
    )
    local recoveryPanelStart = MPTFencePreview.findControlPointByPosition(splitGateRecoveryPoints, "2.02 0 0")
    local recoveryPanelEnd = MPTFencePreview.findControlPointByPosition(splitGateRecoveryPoints, "3.98 0 0")
    recoveryPanelStart.position = "2.01 0 0"
    recoveryPanelEnd.position = "3.99 0 0"
    recoveryPanelStart.seriesJoinPending = true
    recoveryPanelEnd.seriesJoinPending = true
    local recoveredSandwichCount, recoveredSandwichAmbiguousCount = MPTFencePreview.preparePendingSeriesJoins({
        fenceSegments = splitGateRecoverySegments,
        fenceControlPoints = splitGateRecoveryPoints
    }, false, {recoveryPanelStart, recoveryPanelEnd})
    assertEqual(recoveredSandwichCount, 2,
        "Moved middle panel did not recover both stationary one-segment gate series")
    assertEqual(recoveredSandwichAmbiguousCount, 0,
        "Two unique gate-recovery sides were reported as ambiguous")
    assertEqual(splitGateRecoverySegments[2].start, "2 0 0",
        "Recovered middle panel did not snap to the preceding gate end")
    assertEqual(splitGateRecoverySegments[2]["end"], "4 0 0",
        "Recovered middle panel did not snap to the following gate start")
    end

    local sameEndPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "4 0 0", ["end"] = "2 0 0"}
    }, fenceData, "placeable:sameEndJoin", {allowOpenEnds = true, allowGatePoints = true})
    local invalidEndJoinPositions, invalidEndJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        sameEndPoints,
        {{point = sameEndPoints[2], observedPosition = "2.2 0 0"}},
        0.5
    )
    assertEqual(invalidEndJoinCount, 0, "End/end proximity was accepted for joining")
    assertTrue(next(invalidEndJoinPositions) == nil, "End/end proximity changed a fence boundary")
    local sameStartPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "0 0 0", ["end"] = "0 0 2"}
    }, fenceData, "placeable:sameStartJoin", {allowOpenEnds = true, allowGatePoints = true})
    local invalidStartJoinPositions, invalidStartJoinCount = MPTFencePreview.resolveMovedSeriesJoins(
        sameStartPoints,
        {{point = sameStartPoints[1], observedPosition = "0.2 0 0"}},
        0.5
    )
    assertEqual(invalidStartJoinCount, 0, "Start/start proximity was accepted for joining")
    assertTrue(next(invalidStartJoinPositions) == nil, "Start/start proximity changed a fence boundary")

    local ambiguousJoinPoints = MPTFencePreview.buildControlPoints({
        {id = "panel", start = "0 0 0", ["end"] = "2 0 0"},
        {id = "panel", start = "2.3 0 0", ["end"] = "4 0 0"},
        {id = "panel", start = "2.4 0 0", ["end"] = "2.4 0 2"}
    }, fenceData, "placeable:ambiguousJoin", {allowOpenEnds = true, allowGatePoints = true})
    local ambiguousMovedEnd = MPTFencePreview.findControlPointByPosition(ambiguousJoinPoints, "2 0 0")
    local ambiguousPositions, ambiguousJoinedCount, ambiguousMovedCount = MPTFencePreview.resolveMovedSeriesJoins(
        ambiguousJoinPoints,
        {{point = ambiguousMovedEnd, observedPosition = "2.1 0 0"}},
        0.5
    )
    assertEqual(ambiguousJoinedCount, 0, "Ambiguous nearby starts were joined")
    assertEqual(ambiguousMovedCount, 1, "Ambiguous moved boundary was not reported")
    assertTrue(next(ambiguousPositions) == nil, "Ambiguous nearby starts changed a fence boundary")
end

function MPTTest:testAppDataFolderCleanup()
    local verificationFolder = normalizeTestPath(
        getAppDataPath() .. "mpt_cleanup_test_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    )
    createFolder(verificationFolder)
    assertTrue(folderExists(verificationFolder), "Could not create the GE AppData cleanup fixture")

    local cleaned, result = deleteAllAppDataTestFolders()
    assertTrue(cleaned, "GE AppData mpt* test folders could not be removed: " .. tostring(result))
    assertTrue(not folderExists(verificationFolder), "GE AppData cleanup fixture still exists")
    print(string.format("[MPT TEST] Removed %d GE AppData mpt* test folder(s)", result))
end

function MPTTest:testIncrementalPreviewLoadState(toolkitClass)
    local entries = {
        {runtimeKey = "placeable:progressExisting", filename = "existing.xml", status = {previewLoaded = true}},
        {runtimeKey = "placeable:progressLoaded", filename = "loaded.xml", status = {previewLoaded = false}, hasHusbandryFence = true},
        {runtimeKey = "placeable:progressSecond", filename = "second.xml", status = {previewLoaded = false}},
        {
            runtimeKey = "placeable:progressPreplaced",
            uniqueId = "mptProgressPreplaced",
            filename = nil,
            isPreplaced = true,
            status = {previewLoaded = false}
        }
    }
    local previewIndexRefreshes = 0
    local finalIndexOptions = nil
    local loadedRuntimeKeys = {}
    local fixture = setmetatable({placeablesCache = entries}, {__index = toolkitClass})
    fixture.refreshPreviewNodeIndex = function(_, options)
        previewIndexRefreshes = previewIndexRefreshes + 1
        finalIndexOptions = options
        entries[4].status.previewLoaded = true
    end
    fixture.recreateModPlaceableNodeFromConfig = function(_, entry)
        table.insert(loadedRuntimeKeys, entry.runtimeKey)
        return true
    end
    fixture.loadHusbandryFencePreviews = function(_, husbandryEntries)
        assertEqual(#husbandryEntries, 1, "Progress fixture batched multiple husbandry fences")
        assertEqual(husbandryEntries[1].runtimeKey, "placeable:progressLoaded", "Progress fixture loaded the wrong husbandry fence")
        return {loaded = 1, alreadyLoaded = 0, failed = 0}
    end

    local state = fixture:createPlaceablePreviewLoadState({
        skipInitialIndexRefresh = true,
        finalIndexOptions = {syncOptionalMetadata = true}
    })
    assertEqual(state.totalUnits, 10, "Incremental preview progress total differs")
    local completedUnits = 0
    local finalResult = nil
    local stepCount = 0
    while finalResult == nil and stepCount < 20 do
        local stepResult = fixture:stepPlaceablePreviewLoad(state)
        completedUnits = completedUnits + (stepResult.completed or 0)
        stepCount = stepCount + 1
        if stepResult.done then finalResult = stepResult.result end
    end

    assertTrue(finalResult ~= nil, "Incremental preview load did not finish")
    assertEqual(completedUnits, state.totalUnits, "Incremental preview progress did not reach its total")
    assertEqual(#loadedRuntimeKeys, 2, "Incremental preview load recreated the wrong number of placeables")
    assertTrue(loadedRuntimeKeys[1] ~= "placeable:progressPreplaced"
            and loadedRuntimeKeys[2] ~= "placeable:progressPreplaced",
        "Incremental preview load tried to recreate a preplaced entry with an empty cache filename")
    assertEqual(finalResult.loaded, 2, "Incremental preview load success count differs")
    assertEqual(finalResult.alreadyLoaded, 2, "Incremental preview existing/preplaced count differs")
    assertEqual(finalResult.failed, 0, "Incremental preview failure count differs")
    assertEqual(finalResult.husbandryFences.loaded, 1, "Incremental husbandry-fence count differs")
    assertEqual(previewIndexRefreshes, 1, "Incremental preview load refreshed its final index more than once")
    assertTrue(finalIndexOptions ~= nil and finalIndexOptions.syncOptionalMetadata == true,
        "Incremental preview load lost the final preplaced-metadata synchronization option")

    local originalRunProgressTask = MPTDialog.runProgressTask
    local progressOk, progressError = pcall(function()
        local capturedOptions = nil
        local catalogTask = {fixture = true}
        MPTDialog.runProgressTask = function(options)
            capturedOptions = options
            return catalogTask, nil
        end
        local completedCatalog = nil
        assertTrue(fixture:loadCatalogWithProgress(
            "Loading Test Catalog",
            "Scanning test sources...",
            function() return {{id = "testCatalogEntry"}} end,
            function(items) completedCatalog = items end
        ), "Catalog progress task did not start")
        assertEqual(fixture.catalogLoadTask, catalogTask, "Catalog progress task was not retained for cancellation")
        assertTrue(capturedOptions ~= nil and capturedOptions.delayUpdates == 2,
            "Catalog progress task did not defer scanning until the dialog was visible")
        local catalogStep = capturedOptions.step()
        assertTrue(catalogStep.done and catalogStep.completed == 1,
            "Catalog progress task did not finish its scan step")
        capturedOptions.onComplete(catalogStep.result)
        assertTrue(completedCatalog ~= nil and completedCatalog[1].id == "testCatalogEntry",
            "Catalog progress task lost the collected entries")
        assertTrue(fixture.catalogLoadTask == nil, "Completed catalog progress task was not cleared")
    end)
    MPTDialog.runProgressTask = originalRunProgressTask
    if not progressOk then error(progressError, 0) end
end

function MPTTest:testFenceVariantValidation(toolkitClass)
    local parent = createTransformGroup("MPT_FenceVariantValidation")
    link(getRootNode(), parent)
    local ok, err = pcall(function()
        local function check(auxiliary, valid)
            local runtimeKey = "placeable:mptFenceVariantValidation"
            local entry = {
                runtimeKey = runtimeKey,
                isFence = not auxiliary,
                hasHusbandryFence = auxiliary
            }
            if auxiliary then
                entry.husbandryFenceSegmentChainValid = valid
                entry.fenceSegmentChainValid = not valid
            else
                entry.fenceSegmentChainValid = valid
                entry.husbandryFenceSegmentChainValid = not valid
            end
            local stall = createTransformGroup("MPT_ValidationStall")
            link(parent, stall)
            local root = createTransformGroup("MPT_ValidationFence")
            link(auxiliary and stall or parent, root)
            local variantKey = MPTPreviewManager.getFencePreviewRuntimeKey(runtimeKey, auxiliary)
            local context = setmetatable({
                placeablesByRuntimeKey = {[runtimeKey] = entry},
                previewNodesByRuntimeKey = {[variantKey] = root}
            }, {__index = toolkitClass})
            context:collectUnsavedPreviewChanges(runtimeKey)
            setTranslation(auxiliary and stall or root, 2, 0, 0)

            local changes = context:collectUnsavedPreviewChanges(runtimeKey)
            assertEqual(#changes.movedWholeFenceGroups, valid and 1 or 0, "Fence movement used the wrong variant's validity")
            assertEqual(#changes.fenceTransformErrors, valid and 0 or 1, "Fence validation reported the wrong number of errors")
            if valid then return end

            local error = changes.fenceTransformErrors[1]
            assertEqual(error.auxiliary, auxiliary, "Invalid movement was reported on the wrong fence variant")
            assertTrue(hasMessage(error.message, "invalidChain"),
                "Invalid fence movement did not explain the coordinate error")
            assertEqual(getTranslation(root), 0, "A rejected movement displaced the fence root locally")
            if auxiliary then
                local retry = context:collectUnsavedPreviewChanges(runtimeKey)
                assertEqual(#retry.fenceTransformErrors, 1, "A repeated save check should still reject the moved stall")
                assertEqual(getTranslation(root), 0, "Repeated validation displaced the embedded preview")
            end
        end
        check(false, true)
        check(false, false)
        check(true, true)
        check(true, false)
    end)
    clearSelection()
    if entityExists(parent) then delete(parent) end
    if not ok then error(err, 0) end
end

function MPTTest:testHusbandryGateLength(sectionMove, toolkitClass)
    local resolver = {gamePath = gamePath, sourceType = "basegame"}
    local horseXml = gamePath .. "data/placeables/rudolfHormann/horseBarnMedium/horseBarnMedium.xml"
    local definition, fenceXml, resolveError = MPTPathResolver.resolveHusbandryFence(horseXml, resolver)
    assertTrue(definition ~= nil, tostring(resolveError))
    local parent = createTransformGroup("MPT_StallGateLength")
    link(getRootNode(), parent)
    setTranslation(parent, 399.637, 55.901, 772.097)
    local toolkit = toolkitClass and toolkitClass.newHeadless() or {isHeadless = true}
    local previous = getNumSelected() == 1 and getSelection(0) or nil
    local segments = {
        {id = "SEGMENT", start = "404.723 55.907 759.772", ["end"] = "404.723 55.907 758.311"},
        {id = "GATE4m", start = "404.723 55.907 758.311", ["end"] = "404.723 55.907 753.961"},
        -- The next panel starts one millimetre beyond the actual gate end.
        {id = "SEGMENT", start = "404.723 55.907 753.960", ["end"] = "407.994 55.789 753.312"}
    }
    local entry = {
        runtimeKey = "placeable:stallGateLength", filename = horseXml,
        sourceType = "basegame", husbandryFenceSegments = segments
    }
    local options = {
        auxiliary = true, parentNode = parent, segments = segments,
        runtimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, true)
    }
    local ok, err = pcall(function()
        local wrapper = MPTFencePreview.create(toolkit, entry, fenceXml, definition, options)
        assertTrue(wrapper ~= nil, "Missing stall fence preview")
        if toolkitClass then
            entry.husbandryFenceResolvedDefinition = definition
            entry.husbandryFenceResolvedXmlFilename = fenceXml
            toolkit.placeablesByRuntimeKey[entry.runtimeKey] = entry
            toolkit.previewNodesByRuntimeKey[options.runtimeKey] = wrapper
            local node = entry.husbandryFenceControlPoints.series[1].node
            toolkit:selectScenegraphNodeFromUI(node)
            toolkit.ui = {refreshFenceNodeReferences = function() end}
            toolkit:updateFencePreviewAfterTransform()
            local x, y, z = getTranslation(node)
            setTranslation(node, x + 0.21, y, z)
            for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
            local pending = toolkit.pendingScenegraphSelection
            assertTrue(pending and pending.node == node and pending.frames == 1,
                "Stall section still has a stale GE field after reanchoring")
            toolkit:updateSelectionFromScenegraph()
            assertEqual(toolkit.pendingScenegraphSelection, nil, "Section refresh was deferred")
            assertTrue(math.abs(getWorldTranslation(node) - 404.513) < 0.001, "Wrong section displacement")
            setRotation(node, 0, math.rad(0.172), 0)
            for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
            toolkit:updateSelectionFromScenegraph()
            MPTFencePreview.markPointsSaved(MPTFencePreview.getPendingXmlPoints(entry, true))
            local reference = getUserAttribute(wrapper, "mptFenceOriginalLocalRotation")
            local _, heading = M79Utils.parseVec3(reference)
            local gate = getChild(node, "gate_002")
            assertTrue(gate ~= nil and gate ~= 0, "Missing section gate")
            toolkit:selectScenegraphNodeFromUI(wrapper)
            toolkit:updateFencePreviewAfterTransform()
            local wx, wy, wz = getTranslation(wrapper)
            setTranslation(wrapper, wx, wy, wz + 0.000007)
            for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
            toolkit:updateSelectionFromScenegraph()
            local _, _, restoredZ = getTranslation(wrapper)
            assertTrue(math.abs(restoredZ - wz) < 0.000001, "Tab rounding changed the wrapper translation")
            for _, rotation in ipairs({
                {math.rad(4), heading, 0}, {0, math.rad(-88), 0},
                {0, heading + 0.000006, 0}, {0, heading, math.rad(3)}
            }) do
                setRotation(wrapper, rotation[1], rotation[2], rotation[3])
                for _ = 1, 7 do toolkit:updateFencePreviewAfterTransform() end
                toolkit:updateSelectionFromScenegraph()
                assertEqual(getChild(node, "gate_002"), gate, "Rejected wrapper edit rebuilt the gate")
                assertEqual(getUserAttribute(wrapper, "mptFenceOriginalLocalRotation"), reference, "Wrapper reference changed")
                local dx, _, dz = localDirectionToLocal(wrapper, parent, 0, 0, 1)
                assertTrue(math.abs(math.atan2(dx, dz) - heading) < 0.000001, "Wrapper heading was not restored")
                assertEqual(#MPTFencePreview.getPendingXmlPoints(entry, true), 0, "Unexpected gate edits after reset")
            end
            return
        end
        if sectionMove then
            local series = entry.husbandryFenceControlPoints.series[1]
            for step = 1, 3 do
                local x, y, z = getWorldTranslation(series.node)
                setWorldTranslation(series.node, x + 0.21, y, z + 0.08)
                local _, yaw = getRotation(series.node)
                setRotation(series.node, 0, yaw + 0.003, 0)
                options.seriesIndex = series.index
                options.movedPoints = MPTFencePreview.getMovedScenePoints(entry, true)
                local adopted, reason = MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, fenceXml, definition, options)
                assertTrue(adopted, tostring(reason))
                local gate = segments[2]
                local ax, ay, az = M79Utils.parseVec3(gate.start)
                local bx, by, bz = M79Utils.parseVec3(gate["end"])
                local length = math.sqrt((ax-bx)^2 + (ay-by)^2 + (az-bz)^2)
                assertTrue(math.abs(length - 4.35) < 0.000001, "Section move changed gate length to " .. length)
                assertEqual(segments[1]["end"], gate.start, "Section detached gate start")
                assertEqual(segments[3].start, gate["end"], "Section detached gate end")
                local pending = MPTFencePreview.getPendingXmlPoints(entry, true)
                assertTrue(MPTFencePreview.validatePendingGateTranslations(entry, true, pending))
                MPTFencePreview.markPointsSaved(pending)
            end
            return
        end
        for step = 1, 3 do
            setTranslation(parent, 399.637 + step * 0.25, 55.901, 772.097 + step * 0.05)
            setRotation(parent, 0, step * 0.005, 0)
            local move, reason = prepareAndReadFenceMove(wrapper, true, true)
            assertTrue(move ~= nil, tostring(reason))
            local adopted, message = MPTFencePreview.adoptWholeFenceMove(toolkit, entry, wrapper, fenceXml, definition, options, move)
            assertTrue(adopted, tostring(message))
            local gate = segments[2]
            local x, y, z = M79Utils.parseVec3(gate.start)
            local ex, ey, ez = M79Utils.parseVec3(gate["end"])
            local length = math.sqrt((ex-x)^2 + (ey-y)^2 + (ez-z)^2)
            assertTrue(math.abs(length - 4.35) < 0.000001, "Stall movement changed the 4.35 m gate to " .. length)
            assertEqual(segments[1]["end"], gate.start, "Detached panel before gate")
            assertEqual(segments[3].start, gate["end"], "Detached panel after gate")
            assertTrue(math.abs((ex-x) + math.sin(step * 0.005) * 4.35) < 0.00001, "Gate did not follow stall yaw")
            local pending = MPTFencePreview.getPendingXmlPoints(entry, true)
            assertTrue(MPTFencePreview.validatePendingGateTranslations(entry, true, pending), "Invalid gate after stall movement")
            MPTFencePreview.markPointsSaved(pending)
        end

        -- Rotate about the gate start with only 0.5 mm of translation there.
        local x, _, z = M79Utils.parseVec3(segments[2].start)
        local px, py, pz = getTranslation(parent)
        local dx, dz = x - px, z - pz
        local angle = 0.01
        setTranslation(parent, x + 0.0005 - dx * math.cos(angle) - dz * math.sin(angle),
            py, z + dx * math.sin(angle) - dz * math.cos(angle))
        setRotation(parent, 0, 0.015 + angle, 0)
        local move = prepareAndReadFenceMove(wrapper, true, true)
        assertTrue(move ~= nil, "Gate pivot rotation was not detected")
        assertTrue(MPTFencePreview.adoptWholeFenceMove(toolkit, entry, wrapper, fenceXml, definition, options, move),
            "Gate pivot rotation failed")
        local movedX = M79Utils.parseVec3(segments[2].start)
        assertTrue(math.abs(movedX - x - 0.0005) < 0.0002, "Wrong gate pivot displacement")
        local gatePoints = 0
        for _, point in ipairs(MPTFencePreview.getPendingXmlPoints(entry, true)) do
            if point.gateSegmentIndex == 2 then gatePoints = gatePoints + 1 end
        end
        assertEqual(gatePoints, 2, "Sub-millimetre movement lost one gate endpoint")
    end)
    if toolkitClass then
        clearSelection()
        if previous and entityExists(previous) then addSelection(previous) end
    end
    MPTFencePreview.removeDrawListener(toolkit)
    if entityExists(parent) then delete(parent) end
    if not ok then error(err, 0) end
end

function MPTTest:testHusbandryFenceReanchor()
    local resolver = {gamePath = gamePath, sourceType = "basegame"}
    local horseXml = gamePath .. "data/placeables/rudolfHormann/horseBarnBig/horseBarnBig.xml"
    local definition, fenceXml, resolveError = MPTPathResolver.resolveHusbandryFence(horseXml, resolver)
    assertTrue(definition ~= nil, "Could not resolve the basegame stall fence: " .. tostring(resolveError))

    local parent = createTransformGroup("MPT_HusbandryFenceReanchor")
    link(getRootNode(), parent)
    setTranslation(parent, 10, 0, 20)
    local toolkit = {isHeadless = true}
    local entry = {
        runtimeKey = "placeable:mptHusbandryFenceReanchor",
        filename = horseXml,
        sourceType = "basegame",
        husbandryFenceSegments = {
            {id = "SEGMENT", start = "10 0 20", ["end"] = "14 0 20"},
            {id = "SEGMENT", start = "14 0 20", ["end"] = "18 0 20"}
        }
    }
    local options = {
        auxiliary = true,
        parentNode = parent,
        runtimeKey = MPTPreviewManager.getFencePreviewRuntimeKey(entry.runtimeKey, true),
        segments = entry.husbandryFenceSegments
    }
    local ok, err = pcall(function()
        local wrapper = MPTFencePreview.create(toolkit, entry, fenceXml, definition, options)
        assertTrue(wrapper ~= nil, "Could not create the embedded stall-fence preview")
        checkFenceAttributes(entry.husbandryFenceControlPoints)
        local oldLocalPosition = getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation")
        local oldLocalRotation = getUserAttribute(wrapper, "mptFenceOriginalLocalRotation")
        assertTrue(oldLocalPosition ~= nil and oldLocalRotation ~= nil, "Missing initial stall-fence references")
        local point = MPTFencePreview.findControlPointBySegmentSides(entry.husbandryFenceControlPoints, nil, 1)
        assertTrue(point ~= nil and point.editable, "Fence start is not editable in the fixture")
        options.movedPoints = {{point = point, observedPosition = "10.200 0.000 20.150"}}
        options.seriesIndex = point.seriesIndex
        local adopted, adoptError = MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, fenceXml, definition, options)
        assertTrue(adopted, "Section edit could not update the preview anchor: " .. tostring(adoptError))
        assertTrue(getUserAttribute(wrapper, "mptFenceOriginalLocalTranslation") ~= oldLocalPosition,
            "Section edit left the original local translation unchanged")
        assertTrue(getUserAttribute(wrapper, "mptFenceOriginalLocalRotation") ~= oldLocalRotation,
            "Section edit left the original local rotation unchanged")
        MPTFencePreview.markPointsSaved({point})
        local move, moveError = prepareAndReadFenceMove(wrapper, true, true)
        assertTrue(move == nil and moveError == nil, "A saved section was detected as a whole-fence move")
        local x, y, z = getTranslation(wrapper)
        setTranslation(wrapper, x + 0.5, y, z)
        assertTrue(MPTFencePreview.sanitizeWrapperTransform(wrapper, true), "Direct stall-fence movement was accepted")
        assertTrue(math.abs(getTranslation(wrapper) - x) < 0.001, "Direct movement reset to the stale local anchor")

        -- A small section rotation near 90 degrees must survive a wrapper reset.
        options.movedPoints = {{point = point, observedPosition = "10.210 0.000 20.011"}}
        assertTrue(MPTFencePreview.adoptMovedPoints(toolkit, entry, wrapper, fenceXml, definition, options))
        local dx, _, dz = localDirectionToWorld(wrapper, 0, 0, 1)
        setRotation(wrapper, 0.07, 1.54, -0.05)
        setScale(wrapper, 1.5, 2, 1.7)
        assertTrue(MPTFencePreview.sanitizeWrapperTransform(wrapper, true))
        local newX, _, newZ = localDirectionToWorld(wrapper, 0, 0, 1)
        assertTrue(math.abs(newX - dx) + math.abs(newZ - dz) < 0.00001, "Reset changed the section heading")
        assertEqual(MPTFencePreview.getWholeFenceMove(entry, wrapper, true), nil, "Reset created a second fence move")
    end)
    clearSelection()
    MPTFencePreview.removeDrawListener(toolkit)
    if entityExists(parent) then delete(parent) end
    if not ok then error(err, 0) end
end

function MPTTest:testHusbandryFenceCreationModel()
    local filename = getAppDataPath() .. "mpt_husbandry_fence_creation_test.xml"
    deleteTestFiles({filename})
    local xmlFile = XMLFile.create("mptHusbandryFenceCreationTest", filename, "placeable")
    assertTrue(xmlFile ~= nil, "Could not create the husbandry fence definition fixture")
    xmlFile:setString("placeable.fence.segment(0)#id", "testPanel")
    xmlFile:setString("placeable.fence.segment(0)#class", "FenceSegment")
    xmlFile:setFloat("placeable.fence.segment(0).panels#maxScale", 1.5)
    xmlFile:setString("placeable.fence.segment(0).panels.panel(0)#node", "panelNode")
    xmlFile:setFloat("placeable.fence.segment(0).panels.panel(0)#length", 3.6)
    xmlFile:setString("placeable.fence.segment(1)#id", "testGate")
    xmlFile:setString("placeable.fence.segment(1)#class", "FenceGate")
    xmlFile:setFloat("placeable.fence.segment(1).gate#length", 4.35)
    assertTrue(xmlFile:save() ~= false, "Could not save the husbandry fence definition fixture")
    xmlFile:delete()

    local root = createTransformGroup("mptHusbandryCreationRoot")
    local placeable = createTransformGroup("placeable")
    local i3dRoot = createTransformGroup("husbandryI3d")
    link(root, placeable)
    link(placeable, i3dRoot)
    local startNode = createTransformGroup("fenceStart")
    local middleNode = createTransformGroup("fenceMiddle")
    local endNode = createTransformGroup("fenceEnd")
    link(i3dRoot, startNode)
    link(i3dRoot, middleNode)
    link(i3dRoot, endNode)
    setTranslation(middleNode, 10, 0, 0)
    setTranslation(endNode, 20, 0, 0)
    setWorldTranslation(root, 10, 0, 20)

    local definition = {
        i3dMappings = {
            fenceStart = "0>0",
            fenceMiddle = "0>1",
            fenceEnd = "0>2"
        },
        husbandryFence = {
            sections = {{
                index = 0,
                segmentId = "testPanel",
                customizable = true,
                isReversed = false,
                nodes = {"fenceStart", "fenceMiddle", "fenceEnd"}
            }}
        }
    }

    local ok, err = pcall(function()
        local segmentInfo, segmentError = MPTFenceDefinition.getDefaultSegmentInfo(filename)
        assertTrue(segmentInfo ~= nil, "Fence segment metadata was not read: " .. tostring(segmentError))
        assertEqual(segmentInfo.id, "testPanel", "Fence segment metadata returned the wrong id")
        assertTrue(math.abs(segmentInfo.panelLength - 3.6) < 0.000001,
            "Fence segment metadata returned the wrong panel length")
        assertTrue(math.abs(segmentInfo.minimumLength - 1.8) < 0.000001,
            "Fence segment metadata returned the wrong minimum length")

        local standardSegments, standardError = MPTFencePreview.buildHusbandryFenceSegments(
            root,
            definition,
            filename,
            "standard"
        )
        assertTrue(standardSegments ~= nil, "Standard husbandry fence was not built: " .. tostring(standardError))
        assertEqual(#standardSegments, 2, "Standard husbandry fence has the wrong segment count")
        assertTrue(MPTFencePreview.topologyPositionsMatch(standardSegments[1].start, "10 0 20"),
            "Standard husbandry fence start does not match the building marker")
        assertTrue(MPTFencePreview.topologyPositionsMatch(standardSegments[2]["end"], "30 0 20"),
            "Standard husbandry fence end does not match the building marker")

        local stubSegments, stubError, details = MPTFencePreview.buildHusbandryFenceSegments(
            root,
            definition,
            filename,
            "stubs"
        )
        assertTrue(stubSegments ~= nil, "Husbandry fence start/end pieces were not built: " .. tostring(stubError))
        assertTrue(MPTFencePanels.hasOpenStubs(stubSegments, definition.husbandryFence))
        assertTrue(not MPTFencePanels.hasOpenStubs(standardSegments, definition.husbandryFence))
        assertEqual(#stubSegments, 2, "Husbandry fence start/end mode has the wrong segment count")
        assertTrue(math.abs(details.minimumLength - 1.8) < 0.000001,
            "Husbandry fence start/end mode ignored maxScale")
        assertTrue(MPTFencePreview.topologyPositionsMatch(stubSegments[1]["end"], "11.8 0 20"),
            "Start piece does not use the minimum supported panel length")
        assertTrue(MPTFencePreview.topologyPositionsMatch(stubSegments[2].start, "28.2 0 20"),
            "End piece does not use the minimum supported panel length")

        local anchorStart, anchorEnd, anchorError = MPTFencePreview.getHusbandryFenceAnchors(
            root,
            definition,
            filename
        )
        assertTrue(anchorStart ~= nil and anchorEnd ~= nil, "Husbandry fence anchors were not resolved: " .. tostring(anchorError))
        assertTrue(MPTFencePreview.topologyPositionsMatch(anchorStart, "10 0 20"), "Resolved start anchor differs")
        assertTrue(MPTFencePreview.topologyPositionsMatch(anchorEnd, "30 0 20"), "Resolved end anchor differs")

        setTranslation(middleNode, 4.357, 0, 0)
        definition.husbandryFence.sections = {
            {segmentId="testGate", nodes={"fenceStart", "fenceMiddle"}},
            {segmentId="testPanel", customizable=true, nodes={"fenceMiddle", "fenceEnd"}}
        }
        for _, mode in ipairs({"standard", "stubs"}) do
            local gated = assert(MPTFencePreview.buildHusbandryFenceSegments(root, definition, filename, mode))
            assertEqual(gated[1]["end"], gated[2].start)
            assertTrue(math.abs(M79Utils.parseVec3(gated[2].start) - 14.35) < 0.00001)
            assertEqual(MPTFencePanels.hasOpenStubs(gated, definition.husbandryFence), mode == "stubs")
        end
    end)

    if entityExists(root) then delete(root) end
    deleteTestFiles({filename})
    if not ok then error(err, 0) end
end

function MPTTest:start()
    print("\n[MPT TEST] Starting ModPlaceableToolkit smoke tests")

    local toolkitClass = ModPlaceableToolkit
    if toolkitClass == nil then
        printError("[MPT TEST] ModPlaceableToolkit code is not loaded. Start the toolkit once, then run this test script.")
        return
    end

    local originalSettingsPath = toolkitClass.SETTINGS_PATH
    local settingsIsolationRoot = M79Utils.ensureTrailingSlash(
        getAppDataPath() .. "mpt_settings_session_" .. getDate("%Y%m%d_%H%M%S") .. "_" .. tostring(math.random(1000, 9999))
    )
    local isolatedSettingsPath = settingsIsolationRoot .. "modPlaceableToolkit.xml"
    createFolder(settingsIsolationRoot)
    if fileExists(originalSettingsPath) then
        local copyOk, copyResult = pcall(copyFile, originalSettingsPath, isolatedSettingsPath, false)
        if not copyOk or copyResult == false then
            copyOk, copyResult = pcall(copyFile, originalSettingsPath, isolatedSettingsPath)
        end
        if not copyOk or copyResult == false or not fileExists(isolatedSettingsPath) then
            deleteTestFolder(settingsIsolationRoot)
            printError("[MPT TEST] Could not isolate the toolkit settings; tests were not started")
            return
        end
    end
    toolkitClass.SETTINGS_PATH = isolatedSettingsPath
    print("[MPT TEST] Toolkit settings redirected to an isolated test copy")

    local toolkit = g_currentPlaceableToolkitDialog
    if toolkit == nil then
        local toolkitOk, toolkitOrError = pcall(toolkitClass.newHeadless)
        if not toolkitOk or toolkitOrError == nil then
            toolkitClass.SETTINGS_PATH = originalSettingsPath
            deleteTestFolder(settingsIsolationRoot)
            printError("[MPT TEST] Could not create the isolated headless context: " .. tostring(toolkitOrError))
            return
        end
        toolkit = toolkitOrError
        print("[MPT TEST] Toolkit window was closed by GE; using a headless test context")
    end
    local originalToolkitSettings = {}
    for key, value in pairs(toolkit.settings or {}) do
        originalToolkitSettings[key] = value
    end

    self.passed = 0
    self.failed = 0
    self.skipped = 0

    self:run("Localized diagnostics preserve codes, nested causes and literal values", function()
        local cause = MPTLocalization.message("idAmbiguous", "id", "A%20&B")
        local failure = MPTLocalization.message("writeFailed", "reason", cause)
        assertTrue(hasMessage(failure, "idAmbiguous"), "Lost nested failure")
        assertEqual(failure.params[2], cause, "A cause was formatted before display")
        assertTrue(tostring(failure):find("A%20&B", 1, true) ~= nil, "Literal ID changed")
        local ok, caught = pcall(function() error(failure) end)
        assertTrue(not ok and caught == failure, "Protected call lost the original diagnostic")
    end)
    self:run("T01 empty preplaced append performs no XML I/O", function()
        self:testAppendPreplacedWithoutEntries(toolkit)
    end)
    self:run("T02 legacy pending map-save hook is absent", function()
        self:testLegacyPendingSaveHookRemoved(toolkit)
    end)
    self:run("T03 unique IDs include occupied Scenegraph IDs", function()
        self:testUniqueIdUsesOccupiedSceneIds(toolkit)
    end)
    self:run("Preplaced reference owns exactly one editable root ID", function()
        self:testPreplacedModelIdentity(toolkitClass, true)
    end)
    self:run("Preplaced import and guarded legacy model ID repair", function()
        self:testPreplacedModelIdentity(toolkitClass, false)
    end)
    for _, layout in ipairs({"map/config", "maps/mapEU/config", "world/custom/config"}) do
        self:run("Import respects map ownership in " .. layout, function()
            self:testImportOwner(layout)
        end)
    end
    self:run("Duplicate roots block deletion and import", function()
        self:testDuplicatePreplacedGuards(toolkit, true)
    end)
    self:run("A model with a duplicate ID blocks deletion and import", function()
        self:testDuplicatePreplacedGuards(toolkit, false)
    end)
    self:run("T04 synthetic cache classification and validation", function()
        return self:testSyntheticCacheClassification()
    end)
    self:run("Detail decisions cancel safely and respect the draft scope", function()
        local original = MPTDialog.showSaveDiscardCancel
        local ok, err = pcall(function()
            local entry = {uniqueId = "a", runtimeKey = "first"}
            local t = {settings = {}, detailDrafts = {a = {}, b = {}},
                placeablesByUniqueId = {a = entry}, selectedPlaceableRuntimeKey = "first"}
            local answer, resumed, cancelled
            MPTDialog.showSaveDiscardCancel = function(_, _, callback) answer = callback end
            function t:setUIError(message) self.error = message end
            local function decide(target, choice, change)
                resumed, cancelled = false, false
                assertTrue(MPTPlaceableDetail.guard(t, "test", target,
                    function() resumed = true end, function() cancelled = true end), "Missing prompt")
                if change then t.detailRevision = 1 end
                answer(choice)
                assertTrue(resumed ~= cancelled, "Expected exactly one outcome")
            end
            decide(nil, "cancel")
            assertTrue(cancelled and t.detailDrafts.a and t.detailDrafts.b ~= nil, "Cancel lost drafts")
            decide(nil, "discard", true)
            assertTrue(cancelled and t.error ~= nil and t.detailDrafts.a ~= nil, "Stale discard accepted")
            decide(entry, "discard")
            assertTrue(resumed and not t.detailDrafts.a and t.detailDrafts.b ~= nil, "Wrong discard scope")
            decide(nil, "discard")
            assertTrue(resumed and not next(t.detailDrafts), "Global discard left drafts")
        end)
        MPTDialog.showSaveDiscardCancel = original
        if not ok then error(err) end
    end)
    self:run("Details compare raw preplaced flags and images with XML", function()
        local node = createTransformGroup("MPTDetailComparison")
        local ok, err = pcall(function()
            local xml = {canBeDeletedOverwrite = false, displayName = "XML only"}
            local entry = {isPreplaced = true, xmlMetadata = xml}
            local function differs(key)
                for _, def in ipairs(MPTPlaceableMetadata.DEFINITIONS) do
                    if key == def.field then return MPTPlaceableMetadata.nodeDiffers(entry, def, node) end
                end
                error(key)
            end
            assertTrue(differs("canBeDeletedOverwrite"), "Missing flag treated as false")
            assertTrue(not differs("displayName"), "XML-only name compared to GE")
            setUserAttribute(node, "canBeDeletedOverwrite", UserAttributeType.BOOLEAN, false)
            assertTrue(not differs("canBeDeletedOverwrite"), "Matching false flagged")
            xml.canBeDeletedOverwrite = true
            assertTrue(differs("canBeDeletedOverwrite"), "False treated as true")
            setUserAttribute(node, "customImageFilename", UserAttributeType.STRING, "icon.dds")
            assertTrue(differs("customImageFilename"), "Node-only image ignored")
            xml.customImageFilename = "icon.dds"
            assertTrue(not differs("customImageFilename"), "Matching image flagged")
        end)
        delete(node)
        if not ok then error(err) end
    end)
    self:run("UI action errors update status and printError", function()
        return self:testUIErrorReporting(toolkit)
    end)
    self:run("Dialog text wrapping preserves complete content", function()
        return self:testDialogTextWrapping()
    end)
    self:run("Automatic modDesc/placeables.xml detection", function()
        return self:testAutomaticPlaceablesDetection(toolkit)
    end)
    self:run("Editor upgrades share settings and preserve both legacy copies", function()
        local root = getAppDataPath() .. "mpt_upgrade_" .. MPTFileOperations.newSuffix() .. "/"
        local first, second = root .. "GE 1/", root .. "GE 2/"
        local name = "modPlaceableToolkit.xml"
        local previous = toolkitClass.SETTINGS_PATH
        createFolder(root)
        createFolder(first)
        createFolder(second)
        local ok, reason = pcall(function()
            local function fixture(folder, id)
                local xml = assert(XMLFile.create("mptUpgradeFixture", folder .. name, "settings"))
                xml:setString("settings.maps.map(0)#id", id)
                xml:setString("settings.maps.map(0).modExtractFolder", folder)
                xml:setString("settings.maps.map(1)#id", "other")
                xml:save()
                xml:delete()
            end
            fixture(first, "original")
            fixture(second, "different")
            local path = toolkitClass.prepareSettings(first)
            assertEqual(path, root .. "ModPlaceableToolkit/" .. name, "Unexpected shared profile location")
            assertTrue(MPTFileOperations.sameContents(first .. name, path), "Migration lost profile data")
            toolkitClass.SETTINGS_PATH = path
            local function reopen()
                local t = setmetatable({settings = toolkitClass.defaultMapSettings(),
                    settingsMapIdOverride = "original", settingsSceneFilenameOverride = root .. "map.i3d"}, {__index = toolkitClass})
                assertTrue(t:loadSettings(), "Could not reopen shared settings")
                assertEqual(#t.mapSettingsProfiles, 2, "Lost other map")
                return t
            end
            local t = reopen()
            assertEqual(t.settings.modExtractFolder, first, "Lost custom mod directory")
            t.settings.showComments = true
            assertTrue(t:saveSettings(), "Could not save shared settings")
            assertEqual(toolkitClass.prepareSettings(second:sub(1, -2)), path, "Version changed the profile location")
            assertTrue(reopen().settings.showComments, "Upgrade replaced current preferences")
            assertTrue(fileExists(second .. name) and not MPTFileOperations.sameContents(first .. name, path),
                "Saving changed a legacy file")
        end)
        toolkitClass.SETTINGS_PATH = previous
        deleteTestFolder(root)
        if not ok then error(reason, 0) end
    end)
    self:run("Complete map-specific settings merge with map ID and scene-path fallback", function()
        return self:testMapSpecificSettings(toolkit, toolkitClass)
    end)
    self:run("Current placeables cache matches XML", function()
        return self:testCurrentCacheMatchesXml(toolkit)
    end)
    self:run("Phase 2 temporary preview lifecycle", function()
        return self:testTemporaryPreviewLifecycle(toolkit)
    end)
    self:run("Fence attributes survive reindexing, legacy nodes and gate rebuilds", function()
        return self:testFenceActionAfterAutosort(toolkitClass, "attributes")
    end)
    self:run("Section selection distinguishes visible overlap from an exact edit target", function()
        return self:testFenceActionAfterAutosort(toolkitClass, "series")
    end)
    self:run("Explicit section update discards tilt and scale before sampling points", function()
        return self:testFenceActionAfterAutosort(toolkitClass, "tiltedSeries")
    end)
    self:run("Fence coordinates preserve precision and skip unchanged UI writes", function()
        return self:testFenceActionAfterAutosort(toolkitClass, "coordinates")
    end)
    self:run("Panel refresh preserves the adopted endpoint translation", function()
        return self:testFenceActionAfterAutosort(toolkitClass, "panel")
    end)
    for _, scenario in ipairs({"joint", "endpoint", "start"}) do
        for _, saveAll in ipairs({false, true}) do
            self:run("Fence selection after sorting: " .. scenario .. (saveAll and " (all)" or " (selected)"), function()
                return self:testFenceActionAfterAutosort(toolkitClass, scenario, saveAll)
            end)
        end
    end
    self:run("A section edit keeps its target through automatic XML sorting", function()
        return self:testFenceActionAfterAutosort(toolkitClass)
    end)
    for _, scenario in ipairs({"direct", "collapse", "append"}) do
        for _, saveAll in ipairs({false, true}) do
            self:run("Complete gate selection after " .. scenario .. (saveAll and " (all)" or " (selected)"), function()
                return self:testInsertFenceSectionAfterMerge(toolkitClass, scenario, saveAll)
            end)
        end
    end
    self:run("Internal joins, competing merges, preview indexing and insertion survive Save All", function()
        return self:testInsertFenceSectionAfterMerge(toolkitClass)
    end)
    self:run("Phase 3 path resolution strategies", function()
        return self:testPathResolutionStrategies()
    end)
    self:run("Phase 3 parent placeable resolution", function()
        return self:testParentPlaceableResolution()
    end)
    self:run("Dynamically loaded part resolution and preview", function()
        return self:testDynamicallyLoadedPartPreview()
    end)
    self:run("Auxiliary aiSpline and pipe effect nodes are hidden", function()
        return self:testAuxiliarySceneNodesAreHidden()
    end)
    self:run("Ordered placeable, comment and marker ranges", function() self:testPlaceableLayout() end)
    self:run("XML group boundaries and malformed markers", testPlaceableGroups)
    self:run("Group boundaries survive deletion, repair, creation and rollback", testGroupedWriters)
    self:run("Shared XML order, guarded writes and recovery", function() self:testPlaceableOrder() end)
    self:run("Lossless XML group edits, stale files and rollback", testPlaceableGroupWrites)
    self:run("Phase 4 UI model, filters and status", function()
        return self:testPhase4UIModel(toolkit)
    end)
    self:run("Placeable creator path classification", function()
        return self:testPlaceableCreatorPaths()
    end)
    self:run("Restriction messages name the recovery path", function()
        return self:testRestrictionRecoveryGuidance()
    end)
    self:run("Creator refreshes the Toolkit Tree and preview index only once", function()
        return self:testCreatorTreeRefreshLifecycle()
    end)
    self:run("Savegame import normalizes attributes and preserves XML subtrees", function()
        return self:testSavegamePlaceableImport(toolkit)
    end)
    self:run("Selected placeable deletion preserves unrelated XML entries", function()
        return self:testSelectedPlaceableDeletion(toolkit)
    end)
    self:run("Preplaced parent rejects unsafe nodes and resolves existing preplaced selections", function()
        return self:testPreplacedParentValidation()
    end)
    self:run("Fence control-point model and locks", function()
        return self:testFenceControlPointModel(toolkitClass)
    end)
    self:run("Preplaced stall fence scan reads the scene XML without changing the cached filename", function()
        local owner = toolkitClass.newHeadless()
        local entry = {index=0, runtimeKey="placeable:0", isPreplaced=true, filename="",
            husbandryFenceSegments={{id="SEGMENT", start="0 0 0", ["end"]="6 0 0"}}}
        owner.placeablesCache = {entry}
        local node = createTransformGroup("mptTestStallSource")
        local ok, err = pcall(function()
            entry.sceneNode = node
            assertTrue(MPTPathResolver.getSceneDefinitionEntry(entry) == entry)
            setUserAttribute(node, "xmlFilename", UserAttributeType.STRING,
                "$data/placeables/brandless/animalHusbandries/cowBarn/cowBarn.xml")
            local result = {issues={}, errors=0, warnings=0}
            owner:scanFencePanels(result)
            for _, issue in ipairs(result.issues) do
                assertTrue(issue.code ~= "FENCE_PANEL_UNRESOLVED", issue.message)
            end
            assertTrue(string.find(entry.husbandryFenceResolvedXmlFilename or "", "cowFence.xml", 1, true) ~= nil)
            assertEqual(entry.filename, "")
        end)
        delete(node)
        if not ok then error(err) end
    end)
    self:run("Fence validation tolerates small overruns but counts panels at the actual XML threshold", function()
        local panel = {class="FenceSegment", panels={{length=2}}, maxScale=1.2999999523162842}
        local function check(length, expected, gap)
            local count, last, _, high = MPTFencePanels.layout(panel, length)
            assertEqual(count, expected, tostring(length))
            assertEqual(high ~= nil, gap, tostring(length))
            assertTrue(last <= panel.maxScale)
        end
        check(math.sqrt(2.694^2 + 16.380^2), 8, false)
        check(16.6005, 8, false)
        check(16.600501, 8, true)
        check(17.4, 8, true)
        check(17.4000001, 9, false)
        check(1.400000095, 1, false)
        check(1.399, 1, false)
        check(1.390001, 1, false)
        check(1.39, 0, true)
        check(3.399999, 1, true)
        local rigid = {panels={{length=2.4000000953674316}}, maxScale=1}
        local _, _, _, targetLength = MPTFencePanels.layout(rigid, 4.2)
        local count, _, _, remaining = MPTFencePanels.layout(rigid, tonumber(string.format("%.9f", targetLength)))
        assertEqual(count, 2)
        assertEqual(remaining, nil)
        check(17.400061, 9, false)
        check(3.4, 1, true)
        local segments = {
            {id="A", start="0 0 0", ["end"]="0 0 8.6"},
            {id="A", start="0 0 8.6", ["end"]="-7.843 0 18.694"}
        }
        local point = {editable=true, beforeSegmentIndex=1, afterSegmentIndex=2}
        local target = MPTFencePanels.adjust(point, segments[1]["end"], segments, {A=panel}, true)
        assertTrue(target ~= nil)
        local x, _, z = M79Utils.parseVec3(target)
        check(math.sqrt(x*x + z*z), 4, false)
        check(math.sqrt((x+7.843)^2 + (z-18.694)^2), 7, false)
    end)
    self:run("Coordinate parsing rejects partial and overflowing vectors", function()
        for _, value in ipairs({"1 --2 3", "1 2 3.4.5", "1 - 3", "1 2 "..string.rep("9", 400)}) do
            assertEqual(M79Utils.parseVec3(value), nil)
            assertEqual(M79Utils.normalizeVec3(value), nil)
        end
        assertEqual(M79Utils.parseVec2("1 .."), nil)
        local x, y, z = M79Utils.parseVec3(" 1 -2.5 0 ")
        assertTrue(x == 1 and y == -2.5 and z == 0)
    end)
    self:run("Pending choices expire on cache, map, mod directory and toolkit changes", function()
        local owner = {settings={placeablesConfigFilename="a", modDescFilename="b", modExtractFolder="c"}, placeablesCache={}}
        local current = MPTDialog.captureContext(owner)
        assertTrue(current())
        for k, v in pairs(owner.settings) do
            owner.settings[k] = "other"
            assertTrue(not current())
            owner.settings[k] = v
        end
        owner.placeablesCache = {}
        assertTrue(not current())
        current = MPTDialog.captureContext(owner)
        owner.closed = true
        assertTrue(not current())
    end)
    self:run("Panel snapping does not join unrelated endpoints", function()
        local data = {A={class="FenceSegment", panels={{length=2}}, maxScale=1.2}}
        local segments = {{id="A", start="0 0 0", ["end"]="2.7 0 0"}}
        local point = {position="2.7 0 0", editable=true, beforeSegmentIndex=1}
        local other = {position="2.4 0 0", afterSegmentIndex=2}
        local moved, _, _, blocked = MPTFencePanels.snap(point, {point,other}, segments, data, false)
        assertTrue(not moved and blocked)
    end)
    self:run("Terrain confirmation rejects moved or rotated footprints", function()
        local plan = {target=12, areas={{x=1,z=3,dx=1,dz=0}}}
        assertTrue(MPTTerrain.matchesSelection(plan, {{x=1,z=3,dx=1,dz=0}}, 12))
        assertTrue(not MPTTerrain.matchesSelection(plan, {{x=1,z=3,dx=1,dz=0}}, 13))
        assertTrue(not MPTTerrain.matchesSelection(plan, {{x=2,z=3,dx=1,dz=0}}, 12))
        assertTrue(not MPTTerrain.matchesSelection(plan, {{x=1,z=3,dx=0,dz=1}}, 12))
        assertTrue(not MPTTerrain.matchesSelection(plan, nil, nil))
    end)
    self:run("Terrain validation separates slope, gate height, ground and swing", function()
        local info = {class="FenceGate", length=4, swingRadius=2}
        local function scan(fn)
            local result = {issues={}, warnings=0, errors=0}
            MPTTerrain.scan(1, {}, {{id="A",start="0 0 0",["end"]="4 0 0"}}, {A=info}, result, "T", fn)
            local codes = {}
            for _,v in ipairs(result.issues) do codes[v.code] = v.severity end
            return codes
        end
        assertTrue(next(scan(function() return 0 end)) == nil)
        assertTrue(next(scan(function(_,x) return -x*0.0125 end)) == nil)
        assertEqual(scan(function(_,x) return -x*0.05 end).GATE_HEIGHT, "warning")
        assertEqual(scan(function(_,x) return -x*0.06 end).GATE_HEIGHT, "error")
        assertEqual(scan(function(_,x) return x==2 and 0.3 or 0 end).GATE_TERRAIN, "error")
        assertEqual(scan(function(_,x,z) return z*0.1 end).GATE_SWING, "warning")
        info.swingRadius = 0
        assertTrue(next(scan(function(_,x,z) return z*0.1 end)) == nil)
        info = {class="FenceSegment",maxSlopeAngle=45}
        assertEqual(scan(function(_,x) return x==2 and 1.2 or 0 end).FENCE_SLOPE, "warning")
        info.maxSlopeAngle = 85
        assertTrue(next(scan(function(_,x) return x==2 and 1.2 or 0 end)) == nil)
    end)
    self:run("Fixed panels and connected stall corners respect FS25 lengths", function()
        local rigid = {panels={{length=4.2}}}
        local target = MPTFencePanels.adjust({editable=true, beforeSegmentIndex=1}, "7 0 2",
            {{id="A", start="0 0 0"}}, {A=rigid}, false)
        local x, _, z = M79Utils.parseVec3(target)
        local count, _, _, gap = MPTFencePanels.layout(rigid, math.sqrt(x*x+z*z))
        assertEqual(count, 2)
        assertEqual(gap, nil)
        local _, _, low, high = MPTFencePanels.layout(rigid, 5.46)
        assertEqual(low, 4.2)
        assertEqual(high, 8.4)
        local points = {{x=0,y=0,z=0},{x=8,y=0,z=0},{x=8,y=0,z=14.641},
            {x=-22,y=0,z=14.641},{x=-22,y=0,z=0},{x=-11.251,y=0,z=0}}
        local panel = {panels={{length=2}}, maxScale=1.3}
        MPTFencePanels.fitSection(points, panel)
        assertEqual(points[1].x, 0)
        assertEqual(points[6].x, -11.251)
        for i=1,5 do
            local a,b = points[i], points[i+1]
            local _, _, _, gap = MPTFencePanels.layout(panel, math.sqrt((a.x-b.x)^2+(a.z-b.z)^2))
            assertEqual(gap, nil)
        end
    end)
    self:run("FS25 fence01 panel limits and nearest stable endpoints", function()
        -- Measured in FS25 1.26.0.0. Invalid inputs may be truncated on load.
        -- The editor chooses the closer legal endpoint before saving instead.
        local data = {SEGMENT={class="FenceSegment", panels={{length=2}}, maxScale=1.2}}
        local point = {editable=true, beforeSegmentIndex=1}
        local segments = {{id="SEGMENT", start="0 60 0"}}
        local cases = {
            {1.2, 0, 1.6},
            {1.4, 0, 1.6},
            {1.49, 0, 1.6},
            {1.5, 0, 1.6},
            {1.51, 0, 1.6},
            {1.589999, 0, 1.6},
            {1.59, 1.6, 1.59},
            {1.599, 1.6, 1.599},
            {1.6, 1.6, 1.6},
            {1.601, 1.601, 1.601},
            {1.666, 1.666, 1.666},
            {1.667, 1.667, 1.667},
            {2, 2, 2},
            {2.4, 2.4, 2.4},
            {2.401, 2.4, 2.4},
            {2.7, 2.4, 2.4},
            {3, 2.4, 2.4},
            {3.2, 2.4, 3.6},
            {3.333, 2.4, 3.6},
            {3.4, 2.4, 3.6},
            {3.49, 2.4, 3.6},
            {3.5, 2.4, 3.6},
            {3.51, 2.4, 3.6},
            {3.59, 2.4, 3.6},
            {3.599, 2.4, 3.6},
            {3.6, 3.6, 3.6},
            {3.601, 3.601, 3.601},
            {3.65, 3.65, 3.65},
            {3.666, 3.666, 3.666},
            {3.667, 3.667, 3.667},
            {3.8, 3.8, 3.8},
            {4.4, 4.4, 4.4},
            {4.5, 4.4, 4.4},
            {5, 4.4, 4.4},
            {5.599, 4.4, 5.6},
            {5.6, 5.6, 5.6},
            {5.601, 5.601, 5.601},
            {6.4, 6.4, 6.4},
            {7, 6.4, 6.4},
            {7.59, 6.4, 7.6},
            {7.6, 7.6, 7.6},
            {7.601, 7.601, 7.601},
            {7.667, 7.667, 7.667},
            {11.6, 11.6, 11.6},
        }
        for _, case in ipairs(cases) do
            local length, measured, expected = case[1], case[2], case[3]
            local target = MPTFencePanels.adjust(point, tostring(length) .. " 60 0", segments, data, false)
            local corrected = target and M79Utils.parseVec3(target) or length
            assertTrue(math.abs(corrected - expected) < 0.00001, "Unexpected target for " .. length)
            assertEqual(target == nil, length == expected, "Unnecessary movement for " .. length)
            local count, scale, _, gap = MPTFencePanels.layout(data.SEGMENT, corrected)
            assertEqual(gap, nil, "Correction still has a gap")
            assertTrue(math.abs((count - 1 + scale)*2 - math.max(1.6, corrected)) < 0.00001)
            if length >= 1.6 then
                count, scale = MPTFencePanels.layout(data.SEGMENT, length)
                assertTrue(math.abs((count - 1 + scale)*2 - measured) < 0.00001, "Wrong preview for " .. length)
            end
        end
    end)
    self:run("Gate insertion fits only the remainder and preserves rigid neighbours", function()
        local data = {A={class="FenceSegment", panels={{length=2}}, maxScale=1.2}, G={class="FenceGate"}}
        local plan = {entry={runtimeKey="gateFit"}, targetIndex=1, pointKind="end", hasRemainder=true,
            gateStart="8.568 5 0", gateEnd="10.198 5 0",
            segments={{id="A", start="0 5 0", ["end"]="10.198 5 0"}}}
        local fit = MPTFencePanels.fitGateRemainder
        assertEqual(fit(plan, nil), nil)
        local p = fit(plan, data)
        assertEqual(p.position, "0.168000000 5.000000000 0.000000000")
        assertEqual(p.after, 1)
        assertEqual(plan.segments[1].start, "0 5 0")
        plan.auxiliary = true
        assertEqual(fit(plan, data), nil)
        plan.auxiliary = false
        plan.pointKind, plan.gateStart, plan.gateEnd = "start", "0 5 0", "1.630 5 0"
        plan.segments[2] = {id="A", start=plan.segments[1]["end"], ["end"]="10.198 5 4"}
        p = fit(plan, data)
        assertEqual(p.position, "10.030000000 5.000000000 0.000000000")
        assertEqual(p.before, 1)
        assertEqual(p.after, 2)
        plan.segments[2].id = "G"
        assertEqual(fit(plan, data), nil)
        plan.segments[2] = nil
        plan.gateEnd = "1.798 5 0"
        assertEqual(fit(plan, data), nil)
        plan.hasRemainder = false
        assertEqual(fit(plan, data), nil)
    end)
    self:run("Panel lengths respect gaps, neighbours, gates and stall anchors", function()
        local data = {A={class="FenceSegment", panels={{length=2}}, maxScale=1.3}, G={class="FenceGate"}}
        local segments = {{id="A", start="0 0 0", ["end"]="2.7 0 0"}}
        local point = {editable=true, beforeSegmentIndex=1}
        local function check(length, expected)
            local target = MPTFencePanels.adjust(point, tostring(length) .. " 4 0", segments, data, false)
            if not expected then assertEqual(target, nil) return end
            local x, y = M79Utils.parseVec3(target)
            assertTrue(math.abs(x-expected) < 0.00001 and y == 4, tostring(target))
            local _, _, _, gap = MPTFencePanels.layout(data.A, x)
            assertEqual(gap, nil, "Corrected length drifted into a gap")
        end
        check(1, 1.4)
        check(2.5)
        check(2.7, 2.6)
        check(2.9, 2.6)
        check(3.1, 3.4)
        check(3.5)
        check(10.7, 10.6)
        local count, last, low, high = MPTFencePanels.layout(data.A, 7)
        assertEqual(count, 3)
        assertEqual(last, 1.3)
        assertTrue(math.abs(low-6.6) < 0.00001 and math.abs(high-7.4) < 0.00001)
        assertEqual(MPTFencePanels.adjust(point, "2.7 0 0", segments, data, true), nil)
        segments[2] = {id="A", start="2.7 0 0", ["end"]="5.25 0 0"}
        point.afterSegmentIndex = 2
        check(2.7, 3.4)
        -- The EU fence's maxScale as returned by getXMLFloat.
        local eu = {panels={{length=2}}, maxScale=1.2999999523162842}
        local _, _, _, nextLength = MPTFencePanels.layout(eu, 3.4)
        assertEqual(nextLength, 3.401)
        local panels, _, _, remaining = MPTFencePanels.layout(eu, nextLength)
        assertEqual(panels, 2)
        assertEqual(remaining, nil)
        local _, _, _, longer = MPTFencePanels.layout(eu, 5.4)
        assertEqual(longer, 5.401)
        -- A fixed-size neighbour prohibits either joint correction.
        data.B = {class="FenceSegment", panels={{length=2}}, maxScale=1}
        segments[2].id, segments[2]["end"] = "B", "4.7 0 0"
        point.position = "2.7 0 0"
        local start = {editable=true, afterSegmentIndex=1, position="0 0 0"}
        local adjusted, position = MPTFencePanels.snap(point, {start, point}, segments, data, false)
        assertEqual(adjusted, start)
        assertTrue(math.abs(M79Utils.parseVec3(position) - 0.1) < 0.0001)
        assertEqual(MPTFencePanels.snap(point, {start, point}, segments, data, true), nil)
        segments[2].id = "G"
        check(2.7)
        point.editable = false
        point.afterSegmentIndex = nil
        check(2.7)
    end)
    self:run("Fence point preview snaps in both directions, honours opt-out and saves", function()
        return self:testPanelAdjustment(toolkitClass)
    end)
    self:run("Stall continuity excludes fixed sections, open stubs and elevation changes", function()
        local fence = {sections={{nodes={"a","b"}}, {customizable=true, segmentId="A"}}}
        local s = {{}, {id="A",start="0 0 0",["end"]="1 0 0"}, {id="A",start="2 0 0",["end"]="3 0 0"}}
        assertEqual(#MPTFencePanels.husbandryBreaks(s, fence), 0)
        s[4] = {id="A",start="3 1 0",["end"]="4 0 0"}
        local gaps = MPTFencePanels.husbandryBreaks(s, fence)
        assertEqual(#gaps, 1)
        assertEqual(gaps[1].index, 2)
        assertEqual(gaps[1].distance, 1)
    end)
    self:run("Height staging keeps live points intact and samples each coordinate once per save", function()
        local original = _G.getTerrainHeightAtWorldPos
        local calls = 0
        _G.getTerrainHeightAtWorldPos = function() calls = calls + 1 return 60 end
        local point = {position="4 13 0", xmlPosition="5 13 0"}
        local groups = {{entry={}, points={point, {position="4.0 17 0"}}}}
        local ok, err = pcall(MPTFencePreview.alignSaveGroups, groups)
        _G.getTerrainHeightAtWorldPos = original
        assertTrue(ok, tostring(err))
        assertEqual(calls, 1)
        assertEqual(point.position, "4 13 0")
        assertEqual(point.xmlPosition, "5 13 0")
        MPTFencePreview.markPointsSaved(groups[1].points)
        assertEqual(point.position, "4 60.000 0")
        assertEqual(point.xmlPosition, point.position)
    end)
    self:run("Save All ignores terrain sample noise on untouched fence and barn sides", function()
        local original = _G.getTerrainHeightAtWorldPos
        local ok, err = pcall(function()
            _G.getTerrainHeightAtWorldPos = function() return 64.326851 end
            local segment = {start="1.000000001 64.326848249 2", ["end"]="3 64.326855 4"}
            local fence = {fenceSegments={segment}}
            local barn = {hasHusbandryFence=true, husbandryFenceSegments={segment}}
            local groups = {}
            assertEqual(MPTFencePreview.alignSaveGroups(groups, {fence, barn}), 0)
            assertEqual(#groups, 0)
            _G.getTerrainHeightAtWorldPos = function() return 64.3269 end
            assertEqual(MPTFencePreview.alignSaveGroups(groups, {fence, barn}), 4)
            assertEqual(groups[1].points[1].position, "1.000000001 64.326900 2")
            assertEqual(groups[2].points[2].position, "3 64.326900 4")
        end)
        _G.getTerrainHeightAtWorldPos = original
        assertTrue(ok, tostring(err))
    end)
    self:run("Save All still aligns edited points precisely beside an untouched endpoint", function()
        local original = _G.getTerrainHeightAtWorldPos
        _G.getTerrainHeightAtWorldPos = function() return 60 end
        local entry = {fenceSegments={{start="0 60 0", ["end"]="8 60.000004 0"}}}
        local point = {afterSegmentIndex=1, position="1 60.000004 0"}
        local groups = {{entry=entry, points={point}}}
        local ok, added = pcall(MPTFencePreview.alignSaveGroups, groups, {entry})
        _G.getTerrainHeightAtWorldPos = original
        assertTrue(ok, tostring(added))
        assertEqual(added, 0)
        assertEqual(#groups[1].points, 1)
        assertEqual(groups[1].points[1].position, "1 60.000 0")
        assertEqual(point.position, "1 60.000004 0")
    end)
    self:run("Terrain alignment leaves pending gate plans unchanged before commit", function()
        local fill = {beforeGateSegmentIndex=1, afterGateSegmentIndex=2, start="0 720 0", ["end"]="2 720 0"}
        local removal = {beforeGateSegmentIndex=1, afterGateSegmentIndex=2, joinedPosition=fill.start}
        local entry = {fenceSegments={{["end"]=fill.start}, {start=fill["end"]}}}
        local groups = {{entry=entry, points={}, segmentInsertions={fill}},
            {entry=entry, points={}, segmentRemovals={removal}}}
        MPTFencePreview.alignSaveGroups(groups)
        assertEqual(fill.start, "0 720 0")
        assertEqual(fill["end"], "2 720 0")
        assertEqual(removal.joinedPosition, fill.start)
        assertTrue(groups[1].segmentInsertions[1].start ~= fill.start)
        assertTrue(groups[2].segmentRemovals[1].joinedPosition ~= removal.joinedPosition)
    end)
    self:run("Height-only saves preserve both XML sides, scope and out-of-bounds points", function()
        local terrain = getChild(getRootNode(), "terrain")
        local height = getTerrainHeightAtWorldPos(terrain, 0, 0, 0)
        local entry = {hasHusbandryFence=true, husbandryFenceSegments={{
            start="0.000000001 720 0.000", ["end"]="0 721 0"
        }, {start="0 721 0", ["end"]="9999999 722 0"}}}
        local groups = {}
        assertEqual(MPTFencePreview.alignSaveGroups(groups, {entry}), 3)
        assertEqual(#groups, 1)
        assertTrue(groups[1].terrainOnly and groups[1].auxiliary)
        local points = groups[1].points
        assertTrue(points[1].position:match("^0%.000000001 %S+ 0%.000$") ~= nil)
        local _, y = M79Utils.parseVec3(points[1].position)
        assertTrue(math.abs(y-height) < 0.00001)
        assertEqual(points[2].beforeSegmentIndex, 1)
        assertEqual(points[3].afterSegmentIndex, 2)
        assertEqual(entry.husbandryFenceSegments[1].start, "0.000000001 720 0.000")
        assertEqual(entry.husbandryFenceSegments[2]["end"], "9999999 722 0")
    end)
    self:run("Anchor prompt lists each stall once and reports signed corrections in centimetres", function()
        local show, scan = MPTDialog.showYesNo, MPTValidation.scan
        local ok, reason = pcall(function()
            local repairs, body, confirm = {}
            local t = setmetatable({settings = {}, placeablesCache = {}, setUIStatus = function() end,
                loadPlaceablesCache = function() return true end,
                scanHusbandryFenceAnchors = function() return repairs, {} end}, {__index = toolkitClass})
            MPTValidation.scan = function() return {issues = {}, errors = 0, warnings = 0} end
            MPTDialog.showYesNo = function(_, prompt, callback) body, confirm = prompt, callback end
            for i = 1, 2 do
                repairs[i] = {entry = {index = i, runtimeKey = "placeable:" .. i, displayName = "Stable"},
                    group = {points = i == 1 and {{}, {}} or {{}}},
                    startMismatch = true, currentStart = "0 0 0", expectedStart = "0.03 0 -0.04",
                    endMismatch = i == 1, currentEnd = "0 1 0", expectedEnd = "0.025 0.975 0"}
            end
            local result = t:runReadOnlyValidation()
            assertEqual(result.warnings, 3)
            local _, count = body:gsub("Stable", "")
            assertEqual(count, 2, "Expected one name per stall")
            assertTrue(body:find("[001] Stable", 1, true) and body:find("[002] Stable", 1, true))
            local first = tostring(result.issues[1].message):gsub(",", ".")
            local last = tostring(result.issues[2].message):gsub(",", ".")
            assertTrue(first:find("[001] Stable", 1, true) and first:find("5.0 cm", 1, true)
                and first:find("X +3.0", 1, true) and first:find("Z -4.0", 1, true), first)
            assertTrue(last:find("X +2.5", 1, true) and not last:find("Y ", 1, true), last)
            confirm(false)
            repairs[1].manual = true
            body = nil
            result = t:runReadOnlyValidation()
            assertEqual(#result.husbandryFenceAnchorRepairs, 1)
            assertEqual(result.husbandryFenceAnchorRepairs[1], repairs[2])
            assertTrue(body:find("[002] Stable", 1, true) and not body:find("[001] Stable", 1, true))
            confirm(false)
            repairs[2].manual = true
            body = nil
            result = t:runReadOnlyValidation()
            assertEqual(#result.husbandryFenceAnchorRepairs, 0)
            assertEqual(body, nil)
            repairs[1].manual, repairs[2].manual = nil, nil
            for i = 3, 14 do
                repairs[i] = {entry = {index = i, filename = "barn.xml"}, group = {points = {{}}}}
            end
            t:promptRepairHusbandryFenceAnchors(repairs)
            assertTrue(body:find("[003] barn", 1, true))
            assertTrue(body:find(MPTLocalization.text("moreStallsInLog", "count", 2), 1, true))
            t.placeablesCache = {}
            t.setUIError = function(_, message) t.failure = message end
            confirm(true)
            assertEqual(t.failure, MPTLocalization.text("stale"))
        end)
        MPTDialog.showYesNo, MPTValidation.scan = show, scan
        if not ok then error(reason, 0) end
    end)
    self:run("Husbandry fence anchors and panel-derived creation lengths", function()
        return self:testHusbandryFenceCreationModel()
    end)
    self:run("Fence movement validation uses the selected fence variant", function()
        return self:testFenceVariantValidation(toolkitClass)
    end)
    self:run("Stall movement preserves gate length at an offset panel joint", function()
        return self:testHusbandryGateLength()
    end)
    self:run("Moving a stall fence section preserves both original gate endpoints", function()
        return self:testHusbandryGateLength(true)
    end)
    self:run("Reanchored stall sections refresh GE fields in the same frame", function()
        return self:testHusbandryGateLength(false, toolkitClass)
    end)
    self:run("A saved stall-fence section keeps its local transform reference", function()
        return self:testHusbandryFenceReanchor()
    end)
    self:run("Adjacent gates keep separate rigid controls in one fence series", function()
        return self:testAdjacentFenceGates()
    end)
    self:run("Closed fence sections open into two temporary boundary points", function()
        return self:testClosedFenceSeriesOpening()
    end)
    for _, case in ipairs({
        {"selected", 0}, {"all", 0}, {"selected", 0.49}, {"all", 0.49}, {"preview", 0.5}, {"selected", 0.51},
        {"autoEnd", 0}, {"autoEnd", 0.49}, {"autoStart", 0.49}, {"autoEnd", 0.51}
    }) do
        self:run("Temporary fence opening: " .. case[1] .. " at " .. case[2] .. " m", function()
            return self:testTemporaryFenceSnap(toolkitClass, case[1], case[2])
        end)
    end
    self:run("Fence overlap outlines preserve tolerance and order", function()
        return self:testFenceOverlapOutlines()
    end)
    self:run("Moved fence series join only at unique directed boundaries", function()
        return self:testFenceSeriesJoining()
    end)
    self:run("Matching fence placeables merge atomically at directed boundaries", function()
        return self:testFencePlaceableMerging(toolkit)
    end)
    self:run("Runtime keys and preplaced Scenegraph detection", function()
        return self:testPreplacedScenegraphIndex(toolkit)
    end)
    self:run("Phase 5 read-only validation and XML safety", function()
        return self:testPhase5ValidationAndXmlSafety(toolkit)
    end)
    self:run("Preplaced synchronization repairs XML and removes orphan counterparts", function()
        return self:testPreplacedSynchronizationRepair(toolkit)
    end)
    self:run("Preplaced sync updates metadata but not transforms", function()
        return self:testPreplacedTransformSyncIsBlocked(toolkit)
    end)
    self:run("Detail overrides on regular and preplaced objects preserve false and unset", function()
        return self:testDetailBooleanOverrides(toolkitClass)
    end)
    self:run("T93 geometry roots share protected metadata saves", function()
        return self:testGeometryRootMetadata(toolkitClass)
    end)
    self:run("Staged archive copy handles partial writes, corruption and conflicts", testArchiveCopyFailures)
    self:run("Invalid XML keeps the current configuration and mod paths supply missing names", function()
        local filename = getAppDataPath() .. MPTFileOperations.newSuffix() .. ".xml"
        local ok, reason = pcall(function()
            local document = XMLFile.create("mptWrongRoot", filename, "vehicles")
            document:save()
            document:delete()
            local cache = {}
            local context = setmetatable({settings = {placeablesConfigFilename = "original.xml"},
                placeablesCache = cache, setUIError = function() end}, {__index = toolkitClass})
            assertEqual(context:setPlaceableConfigFile(filename), false, "Wrong XML root accepted")
            assertEqual(context.settings.placeablesConfigFilename, "original.xml", "Path changed on failure")
            assertEqual(context.placeablesCache, cache, "Discarded previous cache")
            local id = MPTXmlTransaction.openPlaceablesXml(filename, "mptWrongRootEdit")
            assertTrue(not id, "Transaction accepted invalid root")
            local result, loaded = MPTPlaceablesCache.load(filename)
            assertTrue(not loaded and result.validationIssues[1].code == "INVALID_ROOT", "Wrong root not diagnosed")
            document = XMLFile.create("mptEmbeddedMod", filename, "placeables")
            document:setString("placeables.placeable(0)#filename", "$moddir$FS25_MissingName/test.xml")
            document:save()
            document:delete()
            result, loaded = MPTPlaceablesCache.load(filename)
            local entry = result.placeablesCache[1]
            assertTrue(loaded and M79Utils.isBlank(entry.modName), "Raw mod attribute changed")
            assertEqual(entry.effectiveModName, "FS25_MissingName", "Embedded name missing")
            assertEqual(result.modNames[1], entry.effectiveModName, "Filter missed embedded name")
        end)
        deleteTestFiles({filename})
        if not ok then error(reason, 0) end
    end)
    self:run("Standalone XML requires confirmation and rechecks the target before switching", function()
        local filename = getAppDataPath() .. MPTFileOperations.newSuffix() .. ".xml"
        local original = MPTDialog.showYesNo
        local ok, reason = pcall(function()
            local callback, failure
            MPTDialog.showYesNo = function(_, _, fn) callback = fn end
            local context = setmetatable({settings={placeablesConfigFilename="previous.xml",
                modDescFilename="map/modDesc.xml"}, placeablesCache={},
                setUIError=function(_, text) failure = text end}, {__index=toolkitClass})
            local document = XMLFile.create("mptExternalConfig", filename, "placeables")
            document:setString("placeables.placeable(0)#filename", "$data/test.xml")
            document:save()
            document:delete()
            assertEqual(context:setPlaceableConfigFile(filename:gsub("/", "\\")), false)
            assertTrue(callback ~= nil, "Standalone XML did not ask for confirmation")
            callback(false)
            assertEqual(context.settings.placeablesConfigFilename, "previous.xml")
            context.placeablesCache = {}
            callback(true)
            assertEqual(failure, MPTLocalization.text("stale"))
            context:setPlaceableConfigFile(filename)
            deleteFile(filename)
            callback(true)
            assertEqual(failure, MPTLocalization.text("selectMapXml"))
            assertEqual(context.settings.placeablesConfigFilename, "previous.xml")
            assertEqual(M79Utils.absolutePickerPath("D:/map/../other/config.xml"), nil)
        end)
        MPTDialog.showYesNo = original
        deleteTestFiles({filename})
        if not ok then error(reason, 0) end
    end)
    self:run("Cancelled or stale XML dialogs and failed rebuilds preserve configuration", function()
        local original = MPTDialog.showSaveDiscardCancel
        local ok, reason = pcall(function()
            local callback, resumed, writes, restores = nil, 0, 0, 0
            MPTDialog.showSaveDiscardCancel = function(_, _, fn) callback = fn end
            local settings = {placeablesConfigFilename = "old.xml", lastPlaceableConfig = "previous"}
            local context = {settings = settings, placeablesCache = {}, setUIError = function() end,
                saveSettings = function() writes = writes + 1 return true end}
            local changes = {transforms = {}, metadata = {}, fencePointChangeCount = 1}
            local function resume() resumed = resumed + 1 end
            MPTConfiguration.confirmReload(context, changes, resume)
            callback("cancel")
            MPTConfiguration.confirmReload(context, changes, resume)
            context.placeablesCache = {}
            callback("discard")
            assertEqual(resumed, 0, "Cancelled or stale dialog resumed a reload")
            function context:reloadFromUI(options)
                if options.prepared then
                    self.placeablesCache = options.prepared.placeablesCache
                    return false
                end
                assertEqual(settings.placeablesConfigFilename, "old.xml", "Rebuilt the wrong XML")
                restores = restores + 1
                return true
            end
            assertTrue(not MPTConfiguration.switch(context, "config/other.xml", {placeablesCache = {}}))
            assertEqual(writes, 0, "Failed rebuild persisted the new XML")
            assertEqual(restores, 1, "Old previews were not restored")
            assertEqual(settings.lastPlaceableConfig, "previous", "Lost previous dialog directory")
        end)
        MPTDialog.showSaveDiscardCancel = original
        if not ok then error(reason, 0) end
    end)
    self:run("Preview identity rejects reused rows, changed paths and incompatible types", function()
        local node = createTransformGroup("mptIdentity")
        local ok, reason = pcall(function()
            local entry = {uniqueId = "a", filename = "a.xml", sourceType = "map", runtimeKey = "placeable:0"}
            MPTPreviewManager.applyPreviewAttributes(node, {uniqueId = "a", xmlFilename = "a.xml",
                sourceType = "map", runtimeKey = entry.runtimeKey, metadataEditable = false})
            local matches = MPTPreviewManager.matchesEntry
            assertTrue(matches(node, entry), "Matching preview rejected")
            entry.uniqueId = "b"
            assertTrue(not matches(node, entry), "Reused runtime key accepted")
            entry.uniqueId, entry.filename = "a", "b.xml"
            assertTrue(not matches(node, entry), "Changed path accepted")
            entry.filename, entry.isFence = "a.xml", true
            assertTrue(not matches(node, entry), "Object accepted as a fence")
        end)
        delete(node)
        if not ok then error(reason, 0) end
    end)
    self:run("Configured backup folder and retention", function()
        return self:testConfiguredBackupFolderAndRetention()
    end)
    self:run("Dependency synchronization preserves unrelated and removes obsolete placeable entries", function()
        return self:testDependencySynchronization(toolkit)
    end)
    self:run("Add missing unique IDs with XML safety checks", function()
        return self:testAddMissingUniqueIds(toolkit)
    end)
    self:run("Save fence points with backup and XML conflict checks", function()
        return self:testFencePointXmlSafety(toolkit)
    end)
    self:run("Fence points, gates and sections are edited atomically", function()
        return self:testFenceSegmentJointEditing(toolkit)
    end)
    self:run("Fence gates are discovered and inserted atomically at selected points", function()
        return self:testFenceGateInsertion(toolkit)
    end)
    self:run("Fence sorting refreshes cached segment classes after invalidation", function()
        return self:testFenceDefinitionCache()
    end)
    self:run("Changed fences are written in directed order with consistent XML attributes", function()
        return self:testFenceXmlOrdering(toolkit)
    end)
    self:run("Atomic XML transaction saves once and rolls back verification failures", function()
        return self:testAtomicXmlTransaction(toolkit)
    end)
    self:run("Placeable conversion is atomic and preserves child elements", function()
        return self:testPlaceableConversionTransaction(toolkit)
    end)
    self:run("RiceField world-space preview model", function()
        return self:testRiceFieldPreviewModel()
    end)
    self:run("Debug geometry uses only the placeable subtree", function()
        return self:testDebugGeometryRoot()
    end)
    self:run("Placeable previews load incrementally with complete progress accounting", function()
        return self:testIncrementalPreviewLoadState(toolkitClass)
    end)
    self:run("GE AppData mpt* test folders are removed", function()
        return self:testAppDataFolderCleanup()
    end)

    for key in pairs(toolkit.settings or {}) do
        toolkit.settings[key] = nil
    end
    for key, value in pairs(originalToolkitSettings) do
        toolkit.settings[key] = value
    end
    toolkitClass.SETTINGS_PATH = originalSettingsPath
    deleteTestFolder(settingsIsolationRoot)
    print(string.format("[MPT TEST] Finished: %d passed, %d failed, %d skipped\n", self.passed, self.failed, self.skipped))
end

MPTTest:start()
