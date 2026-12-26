local ROLE = {}

ROLE.nameraw = "changeling"
ROLE.name = "Changeling"
ROLE.nameplural = "Changelings"
ROLE.nameext = "a Changeling"
ROLE.nameshort = "clg"

ROLE.desc = [[You are {role}! You can choose a player
whose role is unknown and become that role
after a short delay.

If you die before the delay finishes,
however, your role remains unchanged.

Press {menukey} to open your {role} menu!]]
ROLE.shortdesc = "Chooses a player whose role they will copy after a short delay"

ROLE.team = ROLE_TEAM_INNOCENT

ROLE.convars = {
    {
        cvar = "ttt_changeling_change_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["changeling_hud"] = "Time until change: {time}",
        ["changeling_target_label"] = "Changeling Target",
        ["changeling_target_placeholder"] = "- Select Target Player -",
        ["changeling_target_select"] = "Select Target"
    }
}

RegisterRole(ROLE)

------------------
-- ROLE CONVARS --
------------------

CreateConVar("ttt_changeling_change_time", "60", FCVAR_REPLICATED, "How long (in seconds) before a Changeling changes to their target's role", 1, 120)