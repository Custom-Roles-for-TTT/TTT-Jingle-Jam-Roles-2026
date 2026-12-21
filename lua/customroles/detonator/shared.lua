AddCSLuaFile()

local ROLE = {}

ROLE.nameraw = "detonator"
ROLE.name = "Detonator"
ROLE.nameplural = "Detonators"
ROLE.nameext = "a Detonator"
ROLE.nameshort = "dnr"

ROLE.desc = [[You are {role}! {comrades}

Get close to other players to automatically
plant a bomb on them.

Once every player has had a bomb planted on
them, you can use your detonator to explode
them all. Try not to kill your friends!

Press {menukey} to receive your special equipment!]]
ROLE.shortdesc = "Can plant bombs on their enemies and detonate them all at once"

ROLE.team = ROLE_TEAM_TRAITOR
ROLE.startingcredits = 2

ROLE.convars =
{
    {
        cvar = "ttt_detonator_plant_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_plant_distance",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_plant_notify_delay_min",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_plant_notify_delay_max",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_early_detonate",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detectives_search_only_detonatorplant",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detonator_plant_require_los",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detonator_plant_corpses",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detonator_plant_float_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_plant_cooldown",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_detonate_on_death",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detonator_detonate_on_death_notify",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_detonator_detonate_on_death_timer",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_detonator_beep_delay",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        -- Weapons
        ["detonator_help_pri"] = "Press {primaryfire} to detonate players with bombs planted on them. Can only be used once.",
        ["detonator_help_sec"] = "",
        ["detonator_help_sec_ondeath"] = "Press {secondaryfire} to toggle automatic detonation on death.",

        -- Body Search
        ["detonator_body_planted"] = "They had a bomb planted on them {time} ago by {adetonator}!",

        -- Events
        ["ev_dnrondetonate"] = "Everyone was detonated by the {detonator}",

        -- HUD
        ["dnrplant_planting"] = "PLANTING A BOMB ON {target}",
        ["dnrplant_planting_corpse"] = "PLANTING A BOMB ON {target}'s CORPSE",
        ["dnrplant_planted"] = "PLANTED",
        ["dnrplant_failed"] = "PLANTING FAILED",
        ["detonator_hud"] = "Planting complete. Detonator active.",
        ["detonator_ondeath_hud"] = "Detonator on-death trigger active."
    }
}

RegisterRole(ROLE)

-------------------
-- ROLE FEATURES --
-------------------

DETONATOR_UNPLANTED = 0
DETONATOR_PLANTING = 1
DETONATOR_PLANTING_LOSING = 2
DETONATOR_PLANTING_LOST = 3
DETONATOR_PLANTED = 4

------------------
-- ROLE CONVARS --
------------------

CreateConVar("ttt_detonator_early_detonate", "0", FCVAR_REPLICATED, "Whether to allow the detonator to use their detonator without planting a bomb on everyone first", 0, 1)
CreateConVar("ttt_detonator_plant_time", "8", FCVAR_REPLICATED, "The amount of time (in seconds) the detonator takes to plant a bomb on someone", 0, 60)
CreateConVar("ttt_detonator_plant_notify_delay_min", "10", FCVAR_REPLICATED, "The minimum delay before a player is notified they've had a bomb planted on them", 0, 30)
CreateConVar("ttt_detonator_plant_notify_delay_max", "30", FCVAR_REPLICATED, "The maximum delay before a player is notified they've had a bomb planted on them", 3, 60)
CreateConVar("ttt_detonator_plant_corpses", "1", FCVAR_REPLICATED)
CreateConVar("ttt_detectives_search_only_detonatorplant", "0", FCVAR_REPLICATED)