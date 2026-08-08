-- Author:Morima79
-- Name:Test MPT Dialogs
-- Namespace: local
-- Description:Sequential visual checks for ModPlaceableToolkit dialogs
-- Icon:
-- Hide: no
-- AlwaysLoaded: no

local function getScriptDirectory()
    if debug == nil then return "" end
    local filename = nil
    if debug.info ~= nil then
        filename = debug.info(getScriptDirectory, "s")
    elseif debug.getinfo ~= nil then
        local info = debug.getinfo(1, "S")
        filename = info ~= nil and info.source or nil
    end
    if filename == nil then return "" end
    filename = filename:gsub("^@", ""):gsub("\\", "/")
    return filename:match("^(.*)/[^/]*$") or ""
end

local scriptDirectory = getScriptDirectory()
local candidates = {}
if scriptDirectory ~= "" then
    table.insert(candidates, scriptDirectory .. "/../ModPlaceableToolkit/MPTModules/MPTDialog.lua")
end
table.insert(candidates, "Lua/ModPlaceableToolkit/MPTModules/MPTDialog.lua")
table.insert(candidates, "../ModPlaceableToolkit/MPTModules/MPTDialog.lua")
local loaded = false
for _, candidate in ipairs(candidates) do
    if candidate ~= nil and fileExists(candidate) then
        source(candidate)
        loaded = MPTDialog ~= nil
        if loaded then break end
    end
end
if not loaded then
    printError("[MPT DIALOG TEST] MPTDialog.lua could not be loaded")
    return
end

MPTDialog.configurePosition(nil, nil, function()
    return 100, 100, 1166, 1059
end, nil)

local longPath = "D:/LS25Workspace/Projects/FS25_GE_Scripts/Lua/ModPlaceableToolkit/MPTModules/Examples/ExtremelyLongPlaceableDirectory/AnotherDirectory/placeables.xml"
local longUniqueId = "placeable2f8e803f076eed71817e60a742b054ab_placeable2f8e803f076eed71817e60a742b054ab"
local tests = {
    {
        kind = "message",
        title = "MPT Dialog Test 1/6 - Short text",
        text = "This is a short information message. The complete sentence and the OK button must be visible. Move this first dialog before closing it; every following dialog must open at the new position."
    },
    {
        kind = "message",
        title = "MPT Dialog Test 2/6 - Paragraphs",
        text = "This dialog contains several paragraphs.\n\nThe blank line between these paragraphs must remain visible. The window width should match the first dialog while the height grows to fit the additional lines.\n\nNo text may touch or cross the window border."
    },
    {
        kind = "message",
        title = "MPT Dialog Test 3/6 - Automatic wrapping",
        text = "This deliberately long paragraph has no manual line breaks and verifies that the toolkit wraps normal prose at a predictable width. Every word through the final marker must remain visible inside the dialog. FINAL-MARKER-THREE"
    },
    {
        kind = "message",
        title = "MPT Dialog Test 4/6 - Paths and IDs",
        text = "Long path:\n" .. longPath .. "\n\nLong uniqueId:\n" .. longUniqueId .. "\n\nBoth values and this final line must be completely visible."
    },
    {
        kind = "message",
        title = "MPT Dialog Test 5/6 - Tall content",
        text = table.concat({
            "The dialog must grow vertically for this longer content.",
            "",
            "01 - First visible checklist line",
            "02 - Second visible checklist line",
            "03 - Third visible checklist line",
            "04 - Fourth visible checklist line",
            "05 - Fifth visible checklist line",
            "06 - Sixth visible checklist line",
            "07 - Seventh visible checklist line",
            "08 - Eighth visible checklist line",
            "09 - Ninth visible checklist line",
            "10 - Tenth visible checklist line",
            "",
            "FINAL-MARKER-FIVE must be visible above the OK button."
        }, "\n")
    },
    {
        kind = "yesNo",
        title = "MPT Dialog Test 6/6 - Confirmation",
        text = "This is the shared confirmation-dialog layout. Verify the same width, complete text, equal button sizes and sufficient spacing. Either button finishes the visual sequence.",
        yesText = "Confirm",
        noText = "Cancel"
    }
}

local currentIndex = 0
local function showNext()
    currentIndex = currentIndex + 1
    local test = tests[currentIndex]
    if test == nil then
        print("[MPT DIALOG TEST] Finished all 6 visual dialog checks")
        MPTDialog.showMessage(
            "MPT Dialog Test complete",
            "All visual dialog checks have been displayed. Please report any clipped text, inconsistent width or overlapping controls."
        )
        return
    end

    print(string.format("[MPT DIALOG TEST] Showing %d/%d: %s", currentIndex, #tests, test.title))
    if test.kind == "yesNo" then
        MPTDialog.showYesNo(test.title, test.text, function(value)
            print(string.format("[MPT DIALOG TEST] Confirmation result: %s", tostring(value)))
            showNext()
        end, test.yesText, test.noText)
    else
        MPTDialog.showMessage(test.title, test.text, showNext)
    end
end

print("[MPT DIALOG TEST] Starting sequential visual dialog checks")
showNext()
