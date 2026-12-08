---------------------------------
-- JUST COPY AND PASTE THIS FILE
-- (Declares weapons on engine)
---------------------------------


#version 2

#include "script/PWB2_Definitions.lua"

----------------------------------------------------------------------------------------------
-- WHITESPACE STUBS (define to prevent errors)
----------------------------------------------------------------------------------------------

local function leftShift(bits) return 0
end

local function rightShift(bits) return 0
end

WEAPON_NOALTAMMO = 0
WEAPON_NOCLIP    = -1

FWPN_NONE = 0

FWPN_CLICK_PRIM = leftShift(0)
FWPN_CLICK_SEC  = leftShift(1)
FWPN_NOHUD      = leftShift(2)

FWPN_SV_CALLONCE_PRIM = leftShift(3)
FWPN_SV_CALLONCE_SEC  = leftShift(4)

FWPN_NOAUTORELOAD    = leftShift(5)
FWPN_NOALTACTIONPOSE = leftShift(6)

-- TEMP ENT IMPACT SFX
FSFX_NONE  = 0
FSFX_BRASS = leftShift(0)
FSFX_SHTGN = leftShift(1)

-- ENT FLAGS
FENT_NONE        = 0
FENT_FAKEPHYSICS = leftShift(0)

function hasFlag(var, flag) 
    return 0
end

function hasFlags_OR(var, ...)
	return false
end

function hasFlags_AND(var, ...)
	return false
end

function addFlag(var, flag) 
    return 0
end

function addFlags(var, ...)
	return 0
end

function clearFlag(var, flag)
    return 0
end

function clearFlags(var, ...)
	return 0
end

----------------------------------------------------------------------------------------------

local function deepEqual(t1, t2)
    if t1 == t2 then return true end

    if type(t1) ~= "table" or type(t2) ~= "table" then return false end

    for k, v in pairs(t1) do
        if not deepEqual(v, t2[k]) then
            return false
        end
    end


    for k in pairs(t2) do
        if t1[k] == nil then
            return false
        end
    end

    return true
end

local TYPE_WEAPON = 1
local TYPE_ENTITY = 2

function server.init()
    local thisModDefinitions = GetModDefinitions()
    GetModDefinitions = nil -- free it for next mod

	local modIDs = ListKeys("mods.available")

    for i=1, #modIDs do
        local modID = modIDs[i]

        local mod_active = GetBool(string.format('mods.available.%s.active', modID))
        if mod_active then
            local mod_root = GetString(string.format('mods.available.%s.path', modID))
            local mod_PWB2root = mod_root .. '/script/PWB2_Definitions.lua'

            local chunk, error_message = loadfile(mod_PWB2root)
            if chunk then
                local ok, message = pcall(chunk)

                if ok then
                    local definitions = GetModDefinitions()
                    GetModDefinitions = nil -- free it for next mod

                    local samePack = deepEqual(thisModDefinitions, definitions)

                    if samePack then
                        loadPWB2DefinitionsGroup(mod_root .. "/script/wpns/", modID, definitions.wpns,     TYPE_WEAPON)
                    end
                end
            end
        end
	end
end

function loadPWB2DefinitionsGroup(path, modID, group, group_type)
    for i=1, #group do
        loadPWB2File(path .. group[i], group_type, modID)
    end
end

function loadPWB2File(path, group_type, modID)
    local chunk, error_message = loadfile(path .. ".lua")

    if chunk then
        local env = setmetatable({}, {__index = _G, __newindex = _G})

        setfenv(chunk, env)
        local ok, message = pcall(chunk)

        if ok then -- Register the tool

            local prefix = "C_"

            for k, v in pairs(_G) do
                if type(k) == "string" and type(v) == "table" and string.sub(k, 1, #prefix) == prefix then
                    if type(v.modID) ~= "string" then
                        DebugPrint(v.toolID .. " " .. v.model)
                        RegisterTool(v.toolID, v.toolName, "MOD/models/xml/" .. v.model, v.toolSlot)
                        SetToolAmmoPickupAmount(v.toolID, v.ammoPickupSize)

                        _G[k] = nil
                    end
                end
            end
        end
    else
        error(error_message)
    end
end