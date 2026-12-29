-- Name: MPTConfiguration
-- Description: Validate and switch map XML without saving a failed selection
-- Hide: yes

MPTConfiguration = {}

function MPTConfiguration.install(ModPlaceableToolkit)
    function ModPlaceableToolkit:setPlaceableConfigFile(path)
        if M79Utils.isBlank(path) or self.previewLoadTask or self.rebuildingPreviews then return false end
        local selected = M79Utils.absolutePickerPath(path)
        if not selected then
            self:setUIError(MPTLocalization.text("invalidMapPath", "path", path))
            return false
        end
        return self:reloadFromUI({switchPath = selected})
    end
end

function MPTConfiguration.prepare(toolkit, path, reload)
    local settings = toolkit.settings
    if M79Utils.isBlank(path) or not fileExists(path) then
        toolkit:setUIError(MPTLocalization.text("selectMapXml"))
        return nil
    end
    local external = false
    if not reload or toolkit.sessionMapXml then
        if fileExists(M79Utils.joinPath(M79Utils.dirname(path), "careerSavegame.xml")) then
            toolkit:setUIError(MPTLocalization.text("mapXmlSavegame"))
            return nil
        end
        if not M79Utils.isBlank(settings.modDescFilename) then
            local owner = MPTDependencies.owner(path)
            if owner and owner:lower() ~= M79Utils.normalizeSlashes(settings.modDescFilename):lower() then
                toolkit:setUIError(MPTLocalization.text("otherMapXml", "path", path))
                return nil
            end
            external = not owner
        end
    end
    local called, result, loaded = pcall(MPTPlaceablesCache.load, path, {
        modExtractFolder = settings.modExtractFolder, readGroups = true
    })
    if not called or not loaded or (not reload and result.groupWarning) then
        local issue = called and result.validationIssues[1]
        toolkit:setUIError(called and (result.groupWarning or (issue and issue.message)) or MPTLocalization.text("mapReloadFailed"))
        return nil
    end
    return result, external
end

function MPTConfiguration.confirmReload(toolkit, changes, resume)
    local original, cache, revision = toolkit.settings.placeablesConfigFilename, toolkit.placeablesCache, toolkit.detailRevision
    local prompt = MPTLocalization.text("reloadPrompt", "objects", #changes.transforms,
        "metadata", #changes.metadata, "points", changes.fencePointChangeCount)
    MPTDialog.showSaveDiscardCancel(MPTLocalization.text("saveBeforeReload"), prompt, function(choice)
        if choice ~= "save" and choice ~= "discard" then return end
        if original ~= toolkit.settings.placeablesConfigFilename or cache ~= toolkit.placeablesCache
            or revision ~= toolkit.detailRevision or toolkit.previewLoadTask or toolkit.rebuildingPreviews then
            toolkit:setUIError(MPTLocalization.text("stale"))
            return
        end
        if choice == "save" then
            local saved, reason = toolkit:saveUnsavedPreviewChanges(toolkit:collectUnsavedPreviewChanges(), {suppressUIRefresh = true})
            if not saved then
                toolkit:setUIError(MPTLocalization.text("reloadCancelled", "reason", reason))
                return
            end
        end
        resume()
    end)
end

local function displayPath(toolkit)
    if toolkit.placeablesConfigFilenameText then
        toolkit.placeablesConfigFilenameText:setValue(toolkit.settings.placeablesConfigFilename)
    end
    if M79Utils.isBlank(toolkit.settings.backupFolder) and toolkit.backupFolderText then
        toolkit.backupFolderText:setValue(toolkit:getBackupFolder())
    end
end

function MPTConfiguration.switch(toolkit, path, prepared, external)
    local settings = toolkit.settings
    local old, directory = settings.placeablesConfigFilename, settings.lastPlaceableConfig
    local previous = toolkit.sessionMapXml
    -- Keep the last map-owned selection in the profile across all settings saves.
    toolkit.sessionMapXml = external and (previous or old) or nil
    settings.placeablesConfigFilename = path
    settings.lastPlaceableConfig = MPTPlaceableCreator.getDialogDirectory(path)
    local ok, rebuilt = pcall(toolkit.reloadFromUI, toolkit, {skipUnsavedCheck = true, prepared = prepared})
    if ok and rebuilt and toolkit:saveSettings() then
        displayPath(toolkit)
        return true
    end
    toolkit.sessionMapXml = previous
    settings.placeablesConfigFilename, settings.lastPlaceableConfig = old, directory
    displayPath(toolkit)
    if not ok then printWarning("[MPT] XML switch failed: " .. tostring(rebuilt)) end
    if toolkit.placeablesCache == prepared.placeablesCache or not ok then
        toolkit:reloadFromUI({skipUnsavedCheck = true})
    end
    toolkit:setUIError(MPTLocalization.text("mapReloadFailed"))
    return false
end
