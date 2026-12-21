-- Tells the base what to load and that this is a PWB2 pack

GLOBAL_HEADSHOTMULT = 3.0
--[[-----------------------------------------------------------------------------------------
-- DOCUMENTATION:

    Filepaths of this pack's weapons, entities and util lua files (FORMATTED IN LOAD ORDER).

    Leave subtables with no files empty, DO NOT REMOVE THEM.

    The file's mod ID is assigned to a empty string global variable using the prefix 'MODID_'
    (only if it exists). This is useful if you need to load sounds outside of weapons.


MAKE SURE CLASSES AND GLOBAL VARIABLES (such as the MODID_X variable) HAVE UNIQUE NAMES!!
Otherwise your pack may conflict with another pack. This applies to baseWeap class extensions too,
as they directly modify the class. Stacking extensions that use the same functions WILL cause issues.
--------------------------------------------------------------------------------------------]]

function GetModDefinitions() -- Filepath/names to this pack's weapons/ents/utils (SUBTABLES IN LOAD ORDER)
    return {
        util = { -- Files containing helper functions (script/yourFolderHere/file) (utils/file.lua)

        },

        ticks = { -- Functions found in a util file that should be ran every frame on both SV/CL

        },

        updates = { -- Functions found in a util file that should be ran 60 FPS on both SV/CL

        },

        wpns = { -- files containing weapon defintions (script/wpns/file)
            'ar',
            'smg',
            'pistol',
            'python',
            'deagle',
            'sniper',
            'shotgun',
            'rpg',
            'hivehand',
            'displacer',
            'snark',
            'saw'
        },

        wpnUtil = { -- Files containing helper functions for weapons (is loaded after weapons) (anim files use this)
            'anims/shotgun',
            'anims/pistol',
            'anims/deagle',
            'anims/smg'
        },

        ents = { -- Files containing entity defintions (script/ents/file)
            'rocket',
            'hornet',
            'displacerball',
            'snark'
        },

        -- LOADED AFTER MAIN PWB2 FILES (Base weapon/entity and keyframe animmator)

        wpnExtension = { -- Files containing new baseWeap functions (script/file)
            'overrides' -- just increases headshot damage to match HLDM
        }
    }
end