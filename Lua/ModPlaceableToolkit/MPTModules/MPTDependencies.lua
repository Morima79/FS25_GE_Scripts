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

local isBlank = M79Utils.isBlank

-- The closest modDesc owns the selected XML. Never cross a nested mod
-- boundary or fall back to a different map's saved profile.
function MPTDependencies.owner(filename, configured)
    if isBlank(filename) then return nil end
    local path = M79Utils.normalizeSlashes(filename)
    if ("/" .. path .. "/"):find("/../", 1, true) then return nil end
    local directory = M79Utils.dirname(path)
    while not isBlank(directory) do
        local candidate = M79Utils.joinPath(directory, "modDesc.xml")
        if fileExists(candidate) then
            if isBlank(configured) or candidate:lower() == M79Utils.normalizeSlashes(configured):lower() then
                return candidate
            end
            return nil
        end
        local parent = M79Utils.dirname(directory)
        if parent == directory then break end
        directory = parent
    end
end

function MPTDependencies.modName(name, filename)
    local embedded = M79Utils.parseModDirFilename(M79Utils.normalizeSlashes(filename or ""))
    return embedded or name
end

function MPTDependencies.collect(placeables, modDesc, vehicles)
    local required = {}
    local function collectFile(filename, root, element)
        local xml = XMLFile.load("mptRequiredMods", filename)
        if not xml then return false end
        local valid = xml:getRootName() == root
        if valid then
            for _, key in xml:iterator(root .. "." .. element) do
                local name = MPTDependencies.modName(xml:getString(key .. "#modName"), xml:getString(key .. "#filename"))
                if not isBlank(name) then required[name] = true end
            end
        end
        xml:delete()
        return valid
    end
    if not collectFile(placeables, "placeables", "placeable") then return nil end
    if isBlank(vehicles) then vehicles = M79Utils.joinPath(M79Utils.dirname(placeables), "vehicles.xml") end
    if fileExists(vehicles) and not collectFile(vehicles, "vehicles", "vehicle") then return nil end
    local ownName = M79Utils.dirname(modDesc):match("([^/]+)$")
    if not isBlank(ownName) then required[ownName] = nil end
    return required, ownName
end

function MPTDependencies.update(self, options)
    options = options or {}
    local removableModNames = options.removableModNames or {}
    local path = self.settings.placeablesConfigFilename
    local modDescFilename = MPTDependencies.owner(path, self.settings.modDescFilename)
    if not modDescFilename then return nil, MPTLocalization.message("foreignMapConfig") end
    local requiredMods, ownModName = MPTDependencies.collect(path, modDescFilename, options.vehiclesConfigFilename)
    if not requiredMods then return nil, MPTLocalization.message("dependencyVerification") end

    local suffix = MPTFileOperations.newSuffix()
    local original = MPTFileOperations.hash(modDescFilename, suffix)
    local md = XMLFile.load("modDesc", modDescFilename)
    if md == nil then
        printError("[MPT] CheckDependencies: Konnte modDesc.xml nicht laden: " .. tostring(modDescFilename))
        return nil
    end

    if md:getRootName() ~= "modDesc" and md:getRootName() ~= "dependencies" then
        md:delete()
        return nil, MPTLocalization.message("dependencyVerification")
    end
    -- Find the dependency element under either supported XML root.
    local depRoot = "modDesc.dependencies"
    if not md:hasProperty(depRoot) and md:hasProperty("dependencies") then
        depRoot = "dependencies"
    end

    -- Read existing dependencies in their original order.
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

    -- Keep existing dependencies except duplicates, the map mod itself,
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

    -- Append missing dependencies in sorted order.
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
        local guard, conflict = MPTFileOperations.prepareWrite(modDescFilename, backup)
        if not guard then
            md:delete()
            return nil, conflict
        end
        local ok, saved = pcall(function()
            for index = #depEntries, 1, -1 do
                md:removeProperty(depEntries[index].key)
            end
            for index, modName in ipairs(desiredDependencies) do
                md:setString(string.format("%s.dependency(%d)", depRoot, index - 1), modName)
            end
            return guard.save(md)
        end)
        md:delete()
        local verified, matches = pcall(verifyDependencies, modDescFilename, depRoot, desiredDependencies)
        if not ok or saved == false or not verified or not matches then
            if not guard.restore(modDescFilename, backup) then
                return nil, MPTLocalization.message("unsafeRecovery", "path", backup)
            end
            return nil, MPTLocalization.message("originalRestored",
                "reason", not ok and tostring(saved) or MPTLocalization.message("dependencyVerification"))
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
