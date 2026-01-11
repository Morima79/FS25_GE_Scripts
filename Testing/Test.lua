-- Author:Morima79
-- Name:Test
-- Namespace: local
-- Description:Testcode
-- Icon:
-- Hide: no
-- AlwaysLoaded: no


source("editorUtils.lua")
local gamePath = EditorUtils.getGameBasePath()
if gamePath == nil then
    return
end

source(gamePath .. "dataS/scripts/std.lua")
source(gamePath .. "dataS/scripts/shared/class.lua")
source(gamePath .. "dataS/scripts/misc/Logging.lua")
source(gamePath .. "dataS/scripts/xml/XMLFile.lua")
source(gamePath .. "dataS/scripts/xml/XMLManager.lua")
source(gamePath .. "dataS/scripts/Files.lua")
source(gamePath .. "dataS/scripts/io.lua")
source(gamePath .. "dataS/scripts/i3d/I3DManager.lua")
source(gamePath .. "dataS/scripts/CollisionFlag.lua")
source(gamePath .. "dataS/scripts/utils/Utils.lua")

test = {}

function test:start()

    if EditorUtils ~= nil then
      for k,v in pairs(EditorUtils) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("EditorUtils." .. k)
        -- end
      end
    end

    if std ~= nil then
      for k,v in pairs(std) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("std." .. k)
        -- end
      end
    end

    if Files ~= nil then
      for k,v in pairs(Files) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("Files." .. k)
        -- end
      end
    else
      print("Files is nil")
    end

    if io ~= nil then
      for k,v in pairs(io) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("io." .. k)
        -- end
      end
    else
      print("io is nil")
    end

    if I3DManager ~= nil then
      for k,v in pairs(I3DManager) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("I3DManager." .. k)
        -- end
      end
    end


    if XMLFile ~= nil then
      for k,v in pairs(XMLFile) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("XMLFile." .. k)
        -- end
      end
    end

    if XMLManager ~= nil then
      for k,v in pairs(XMLManager) do
        -- if type(v) == "function" and string.find(string.lower(k), "zip") then
          print("XMLManager." .. k)
        -- end
      end
    end

end

test.start()

