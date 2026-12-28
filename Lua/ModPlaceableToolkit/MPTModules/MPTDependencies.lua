-- Name: MPTDependencies
-- Description: Synchronize map dependencies after committed edits
-- Hide: yes

MPTDependencies = {}

local function verifyDependencies(filename, root, expected)
    local file = XMLFile.load("mptVerifyDependencies", filename)
    if file == nil then return false end
    local index = 0
    local matches = true
    for _, key in file:iterator(root .. ".dependency") do
        index = index + 1
        if file:getString(key) ~= expected[index] then matches = false end
    end
    file:delete()
    return matches and index == #expected
end

function MPTDependencies.update(self, options)
    options = options or {}
    local removableModNames = options.removableModNames or {}
    if string.isNilOrWhitespace(self.settings.placeablesConfigFilename) then
        printError("[MPT] CheckDependencies: placeablesConfigFilename ist nicht gesetzt.")
        return nil
    end

    -- 1) Collect required mods from placeables.xml.
    local requiredMods = {}

    local cfg = XMLFile.load("placeableConfig", self.settings.placeablesConfigFilename)
    if cfg == nil then
        printError("[MPT] CheckDependencies: Konnte placeables.xml nicht laden: " .. tostring(self.settings.placeablesConfigFilename))
        return nil
    end

    for _, key in cfg:iterator("placeables.placeable") do
        local modName = cfg:getString(key .. "#modName")
        if not string.isNilOrWhitespace(modName) then
            requiredMods[modName] = true
        end
    end

    cfg:delete()

    -- Keep dependencies used by vehicles in the adjacent vehicles.xml and add
    -- any that are missing. A mod can provide both vehicles and placeables.
    local vehiclesConfigFilename = options.vehiclesConfigFilename
    if string.isNilOrWhitespace(vehiclesConfigFilename) then
        vehiclesConfigFilename = M79Utils.dirname(self.settings.placeablesConfigFilename) .. "/vehicles.xml"
    end
    vehiclesConfigFilename = M79Utils.normalizeSlashes(vehiclesConfigFilename)
    if fileExists(vehiclesConfigFilename) then
        local vehicles = XMLFile.load("vehicleConfig", vehiclesConfigFilename)
        if vehicles == nil then
            printError("[MPT] CheckDependencies: Konnte vehicles.xml nicht laden: " .. tostring(vehiclesConfigFilename))
            return nil
        end
        for _, key in vehicles:iterator("vehicles.vehicle") do
            local modName = vehicles:getString(key .. "#modName")
            if not string.isNilOrWhitespace(modName) then
                requiredMods[modName] = true
            end
        end
        vehicles:delete()
    end

    -- 2) Resolve the modDesc.xml path, using the override when provided.
    local modDescFilename = self.settings.modDescFilename
    if string.isNilOrWhitespace(modDescFilename) then
        local p = M79Utils.normalizeSlashes(self.settings.placeablesConfigFilename)

        -- Use the directory before "/maps/" as the mod root.
        local modRoot = p:match("^(.-)/maps/")
        if not string.isNilOrWhitespace(modRoot) then
            modDescFilename = modRoot .. "/modDesc.xml"
        else
            -- Fall back to moving four directories up from placeables.xml.
            local up = p
            for i = 1, 4 do
                up = M79Utils.dirname(up)
            end
            modDescFilename = M79Utils.normalizeSlashes(up) .. "/modDesc.xml"
        end
    end

    modDescFilename = M79Utils.normalizeSlashes(modDescFilename)
    local ownModName = M79Utils.dirname(modDescFilename):match("([^/]+)$")
    if not string.isNilOrWhitespace(ownModName) then
        requiredMods[ownModName] = nil
    end

    -- 3) Load modDesc.xml.
    local suffix = MPTFileOperations.newSuffix()
    local original = MPTFileOperations.hash(modDescFilename, suffix)
    local md = XMLFile.load("modDesc", modDescFilename)
    if md == nil then
        printError("[MPT] CheckDependencies: Konnte modDesc.xml nicht laden: " .. tostring(modDescFilename))
        return nil
    end

    -- Find the dependency element under either supported XML root.
    local depRoot = "modDesc.dependencies"
    if not md:hasProperty(depRoot) and md:hasProperty("dependencies") then
        depRoot = "dependencies"
    end

    -- 4) Read existing dependencies in their original order.
    local depEntries = {}

    if md:hasProperty(depRoot) then
        for _, dkey in md:iterator(depRoot .. ".dependency") do
            local name = md:getString(dkey)
            table.insert(depEntries, {
                key = dkey,
                name = name
            })
        end
    end

    -- 5) Keep existing dependencies except duplicates, the map mod itself,
    --    and explicitly removable placeable mods that are no longer required.
    --    Other dependencies may still be needed, for example by vehicles.xml.
    local desiredDependencies = {}
    local desiredSet = {}
    local removedNames = {}
    for _, e in ipairs(depEntries) do
        local shouldKeep = not string.isNilOrWhitespace(e.name)
            and e.name ~= ownModName
            and not desiredSet[e.name]
            and (requiredMods[e.name] or not removableModNames[e.name])
        if shouldKeep then
            desiredSet[e.name] = true
            table.insert(desiredDependencies, e.name)
        else
            table.insert(removedNames, tostring(e.name or ""))
        end
    end

    -- 6) Append missing dependencies in sorted order.
    local missing = {}
    for modName, _ in pairs(requiredMods) do
        if not desiredSet[modName] then
            table.insert(missing, modName)
        end
    end
    table.sort(missing)

    for _, modName in ipairs(missing) do
        desiredSet[modName] = true
        table.insert(desiredDependencies, modName)
    end

    local added = #missing
    local removed = #removedNames
    local backup, reason
    if added > 0 or removed > 0 then
        backup, reason = MPTValidation.createXmlBackup(modDescFilename, {
            backupFolder = self:getBackupFolder(), maxBackups = 10, modDesc = true
        })
        if backup == nil or original == nil or MPTFileOperations.hash(backup, suffix) ~= original then
            md:delete()
            return nil, reason or MPTLocalization.message("afterBackup")
        end
        local ok, saved = pcall(function()
            for index = #depEntries, 1, -1 do
                md:removeProperty(depEntries[index].key)
            end
            for index, modName in ipairs(desiredDependencies) do
                md:setString(string.format("%s.dependency(%d)", depRoot, index - 1), modName)
            end
            return md:save()
        end)
        md:delete()
        local verified, matches = pcall(verifyDependencies, modDescFilename, depRoot, desiredDependencies)
        if not ok or saved == false or not verified or not matches then
            local _, message = MPTXmlTransaction.rollback(backup, modDescFilename,
                not ok and tostring(saved) or MPTLocalization.message("dependencyVerification"))
            return nil, message
        end
    else
        md:delete()
    end

    if not options.suppressMessage then
        self:setUIStatusSilent(MPTLocalization.text("dependenciesUpdated", "added", added, "removed", removed))
    end
    print(string.format("[MPT] CheckDependencies: modDesc.xml abgeglichen. Added=%d Removed=%d (%s)", added, removed, modDescFilename))
    return {added = added, removed = removed, unused = removed, filename = modDescFilename, backupFilename = backup}
end
