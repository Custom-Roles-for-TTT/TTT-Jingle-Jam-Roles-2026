AddCSLuaFile()

local hook = hook
local net = net
local player = player

local AddHook = hook.Add
local PlayerIterator = player.Iterator

local ROLE = {}

ROLE.nameraw = "milkman"
ROLE.name = "Milkman"
ROLE.nameplural = "Milkmen"
ROLE.nameext = "a Milkman"
ROLE.nameshort = "mil"

ROLE.desc = [[You are {role}! As {adetective}, HQ has given
you special resources to find the {traitors}.

However, if it looks like loss is inevitable,
you are perfectly comfortable with jumping
ship and allying with the {traitors} instead.

Press {menukey} to receive your equipment!]]
ROLE.shortdesc = "Changes to the traitor team when doing so would make them win"

ROLE.team = ROLE_TEAM_DETECTIVE

local function SetMilkmanTeam(traitor)
    TRAITOR_ROLES[ROLE_MILKMAN] = traitor
    DETECTIVE_ROLES[ROLE_MILKMAN] = not traitor
    INNOCENT_ROLES[ROLE_MILKMAN] = not traitor

    UpdateRoleColours()

    if SERVER then
        net.Start("TTT_MilkmanTeamChange")
            net.WriteBool(traitor)
        net.Broadcast()
    end
end

if SERVER then

    util.AddNetworkString("TTT_MilkmanTeamChange")

    -------------------
    -- ROLE FEATURES --
    -------------------

    -- Change the milkman's team automatically if they are the last living innocent and changing teams would make the traitors win
    local function Milkman_DoPlayerDeath(ply, attacker, dmginfo)
        if not IsPlayer(attacker) then return end

        -- The Milkman switches team when they are the only innocent left and there are still traitors,
        -- but no monsters or or non-passive independents
        -- Basically if the traitors would win by the Milkman changing teams, they should do it
        local traitor_alive, innocent_alive, indep_alive, monster_alive, _ = player.TeamLivingCount(true)
        if innocent_alive > 1 then return end
        if traitor_alive <= 0 then return end
        if monster_alive > 0 then return end
        if indep_alive > 0 then return end

        local change = false
        for _, p in PlayerIterator() do
            if not IsPlayer(p) then continue end
            if not p:Alive() or p:IsSpec() then continue end
            if not p:IsMilkman() then continue end
            if p:IsRoleAbilityDisabled() then continue end

            p:QueueMessage(MSG_PRINTBOTH, "You realized that loss was inevitable and have decided to join the " .. string.lower(ROLE_STRINGS_PLURAL[ROLE_TRAITOR]) .. " instead.")
            change = true
        end

        if change then
            SetMilkmanTeam(true)
        end
    end

    -- Reset the role back to the innocent team
    AddHook("TTTPrepareRound", "Milkman_PrepareRound", function()
        SetMilkmanTeam(false)
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["DoPlayerDeath"] = Milkman_DoPlayerDeath
    }

end

if CLIENT then

    net.Receive("TTT_MilkmanTeamChange", function()
        SetMilkmanTeam(net.ReadBool())
    end)

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Milkman_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_MILKMAN then return end

        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_DETECTIVE)
        local innocentColor = ROLE_COLORS[ROLE_INNOCENT]
        local traitorColor = ROLE_COLORS[ROLE_TRAITOR]

        return "The " .. ROLE_STRINGS[ROLE_MILKMAN] .. " is a <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("detective") .. " role</span> who that starts as an <span style='color: rgb(" .. innocentColor.r .. ", " .. innocentColor.g .. ", " .. innocentColor.b .. ")'>" .. string.lower(T("innocent")) .. "</span> but automatically switches to be a <span style='color: rgb(" .. traitorColor.r .. ", " .. traitorColor.g .. ", " .. traitorColor.b .. ")'>" .. string.lower(T("traitor")) .. "</span> when no other <span style='color: rgb(" .. innocentColor.r .. ", " .. innocentColor.g .. ", " .. innocentColor.b .. ")'>" .. string.lower(T("innocents"))  .. "</span> remain."
    end)

end

RegisterRole(ROLE)