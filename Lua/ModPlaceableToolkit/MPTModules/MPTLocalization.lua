-- Author: Morima79
-- Name: MPTLocalization
-- Description: Toolkit-owned GE translations
-- Hide: yes

if StartParams == nil then source("dataS/scripts/StartParams.lua") end
if I18N == nil then source("dataS/scripts/I18N.lua") end

local function getEditorLanguage()
    if type(getLanguage) ~= "function" or type(getLanguageCode) ~= "function" then
        return "en"
    end
    local languageOk, language = pcall(getLanguage)
    if not languageOk then return "en" end
    local codeOk, languageCode = pcall(getLanguageCode, language)
    return codeOk and not string.isNilOrWhitespace(languageCode) and languageCode or "en"
end

MPTLocalization = {languageCode = getEditorLanguage()}
local english, translated
local warned = {}

local function loadCatalog(directory, code)
    local filename = directory .. "l10n/l10n_" .. code .. ".xml"
    if not fileExists(filename) then return nil end
    local catalog = I18N.new()
    catalog:loadFromXMLFile(filename)
    return catalog
end

function MPTLocalization.initialize(directory)
    english = loadCatalog(directory, "en")
    translated = nil
    if MPTLocalization.languageCode == "de" then
        translated = loadCatalog(directory, "de")
    end
end

local function lookup(catalog, key)
    if catalog and catalog:hasText(key) then
        local value = catalog:getText(key)
        if not string.isNilOrWhitespace(value) then return value end
    end
end

function MPTLocalization.text(key, ...)
    local value = lookup(translated, key) or lookup(english, key)
    if not value then
        if not warned[key] then
            printWarning("[MPT] Missing translation: " .. key)
            warned[key] = true
        end
        return key
    end
    if select("#", ...) == 0 then return value end
    return string.namedFormat(value, ...)
end
