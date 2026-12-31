local hook = hook

local AddHook = hook.Add

-----------------
-- TEAM CHANGE --
-----------------

if SERVER then
    util.AddNetworkString("TTT_FeuderTeamChange")
end

function SetFeuderTeam(ply, sourceRole)
    local role =  ply:GetRole()
    local roleTeam = player.GetRoleTeam(sourceRole, true)
    if roleTeam == ROLE_TEAM_TRAITOR then
        TRAITOR_ROLES[role] = true
        ROLE_SHOP_SYNC_ROLES[role] = {ROLE_TRAITOR}
        ROLE_HAS_PASSIVE_WIN[role] = nil
    elseif roleTeam == ROLE_TEAM_INNOCENT then
        INNOCENT_ROLES[role] = true
        ROLE_SHOP_SYNC_ROLES[role] = {ROLE_DETECTIVE}
        ROLE_HAS_PASSIVE_WIN[role] = nil
    else
        MONSTER_ROLES[role] = roleTeam == ROLE_TEAM_MONSTER
        -- This should never happen, but just in case...
        JESTER_ROLES[role] = roleTeam == ROLE_TEAM_JESTER
        INDEPENDENT_ROLES[role] = roleTeam == ROLE_TEAM_INDEPENDENT
        ROLE_SHOP_SYNC_ROLES[role] = {sourceRole}

        -- Jesters and Independents aren't really teams so we use this
        -- to mark the specific source role as our ally
        -- Also mark them as having a passive win so they don't stop their
        -- ally's win condition from going through
        if not MONSTER_ROLES[role] then
            ROLE_ALLIED_ROLES[role] = {sourceRole}
            ROLE_HAS_PASSIVE_WIN[role] = true
        end
    end

    -- Bust the weapons cache so the sync role changes take effect
    WEPS.ResetWeaponsCache()

    UpdateRoleColours()

    if SERVER then
        ply:ConCommand("ttt_reset_weapons_cache")
        net.Start("TTT_FeuderTeamChange")
            net.WriteInt(sourceRole, util.RoleBits())
            net.WritePlayer(ply)
        net.Broadcast()
    end
end

if CLIENT then
    net.Receive("TTT_FeuderTeamChange", function()
        local sourceRole = net.ReadInt(util.RoleBits())
        local roleTeam = player.GetRoleTeam(sourceRole, true)
        local roleTeamName = GetRoleTeamName(roleTeam)
        local ply = net.ReadPlayer()
        local role = ply:GetRole()
        CLSCORE:AddEvent({
            id = EVENT_FEUDERCHANGED,
            rol = role,
            nic = ply:Nick(),
            tname = roleTeamName
        })

        SetFeuderTeam(ply, sourceRole)
    end)
end

local function ResetFeuderTeam(role)
    TRAITOR_ROLES[role] = false
    MONSTER_ROLES[role] = false
    JESTER_ROLES[role] = false
    INNOCENT_ROLES[role] = false

    INDEPENDENT_ROLES[role] = true
    ROLE_SHOP_SYNC_ROLES[role] = nil
    ROLE_ALLIED_ROLES[role] = nil
    ROLE_HAS_PASSIVE_WIN[role] = nil
end

AddHook("TTTPrepareRound", "Feuders_ResetTeam_TTTPrepareRound", function()
    ResetFeuderTeam(ROLE_HATFIELD)
    ResetFeuderTeam(ROLE_MCCOY)
end)

-------------
-- CONVARS --
-------------

CreateConVar("ttt_feuders_enabled", "0", FCVAR_REPLICATED)
CreateConVar("ttt_feuders_limited_loot", "0", FCVAR_REPLICATED)

-----------------------
-- ROLE REGISTRATION --
-----------------------

local ROLE = {}

ROLE.nameraw = "hatfield"
ROLE.name = "Hatfield"
ROLE.nameplural = "Hatfields"
ROLE.nameext = "a Hatfield"
ROLE.nameshort = "hfd"

ROLE.desc = [[You are {role}! You're in the middle of
a generational feud with those DARN McCoys!

Try and get someone to help you by takin' them out.
If they do, you'll join their team and give them
some weapons you've been stockin' up on.

Press {menukey} to choose the weapons to give out!]]
ROLE.shortdesc = "Part of a pair of feuders, fightin' against those darn McCoys!"

ROLE.team = ROLE_TEAM_INDEPENDENT

ROLE.startingcredits = 2
ROLE.blockspawnconvars = true
ROLE.hookregistrationkey = "Feuders"

ROLE.convars = {
    {
        cvar = "ttt_feuders_enabled",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_feuders_spawn_chance",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 2
    },
    {
        cvar = "ttt_feuders_min_players",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_feuder_set_crate_owner",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_feuders_limited_loot",
        type = ROLE_CONVAR_TYPE_BOOL
    }
}

ROLE.translations = {
    ["english"] = {
        ["ev_feuders"] = "{nick} ({role}) changed to the {teamname} team",
        ["feuder_crate_name"] = "Weapons Crate",
        ["feuder_crate_hint"] = "Press '{usekey}' to receive item"
    }
}

RegisterRole(ROLE)

-- Override the McCoy's specific fields
ROLE.nameraw = "mccoy"
ROLE.name = "McCoy"
ROLE.nameplural = "McCoys"
ROLE.nameext = "a McCoy"
ROLE.nameshort = "mcy"

ROLE.desc = [[You are {role}! You're in the middle of
a generational feud with those ROTTEN Hatfields!

Try and get someone to help you by takin' them out.
If they do, you'll join their team and give them
some weapons you've been stockin' up on.

Press {menukey} to choose the weapons to give out!]]
ROLE.shortdesc = "Part of a pair of feuders, fightin' against those rotten Hatfields!"

RegisterRole(ROLE)

--------------------
-- PLAYER METHODS --
--------------------

local plymeta = FindMetaTable("Player")

function plymeta:GetFeuder() return self:GetHatfield() or self:GetMcCoy() end
plymeta.IsFeuder = plymeta.GetFeuder
function plymeta:IsActiveFeuder() return self:IsActive() and self:GetFeuder() end

AddHook("TTTRoleSpawnsArtificially", "Feuders_TTTRoleSpawnsArtificially", function(role)
    if role == ROLE_HATFIELD or role == ROLE_MCCOY then
        if GetConVar("ttt_feuders_enabled"):GetBool() then
            return true
        end
    end
end)