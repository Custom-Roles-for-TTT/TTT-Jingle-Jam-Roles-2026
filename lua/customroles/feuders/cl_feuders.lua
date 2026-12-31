local hook = hook
local player = player
local table = table

local AddHook = hook.Add
local PlayerIterator = player.Iterator
local TableInsert = table.insert

-------------
-- CONVARS --
-------------

local feuders_limited_loot = GetConVar("ttt_feuders_limited_loot")

---------------
-- TARGET ID --
---------------

local function GetAlliedRole(ply)
    local role = ply:GetRole()
    local allies = ROLE_ALLIED_ROLES[role]
    if not allies or #allies ~= 1 then return end
    return allies[1]
end

local function Feuders_TTTTargetIDPlayerRoleIcon(ply, cli, role, noz, colorRole, hideBeggar, showJester, hideBodysnatcher)
    if not cli:IsActiveFeuder() then return end
    if ply == cli then return end

    if ply:IsActiveHatfield() then
        return ROLE_HATFIELD
    elseif ply:IsActiveMcCoy() then
        return ROLE_MCCOY
    end

    local ally = GetAlliedRole(cli)
    if ally and ply:IsRole(ally) then
        return ally
    end
end

local function Feuders_TTTTargetIDPlayerRing(ent, cli, ringVisible)
    if not IsPlayer(ent) then return end
    if not cli:IsActiveFeuder() then return end
    if ent == cli then return end

    local ally = GetAlliedRole(cli)
    local role = ent:GetRole()
    if ent:IsActiveFeuder() or (ally == role) then
        return true, ROLE_COLORS_RADAR[role]
    end
end

local function Feuders_TTTTargetIDPlayerText(ent, cli, text, col)
    if not IsPlayer(ent) then return end
    if not cli:IsActiveFeuder() then return end
    if ent == cli then return end

    local ally = GetAlliedRole(cli)
    local role = ent:GetRole()
    if ent:IsActiveFeuder() or (ally == role) then
        return utf8.upper(ROLE_STRINGS[role]), ROLE_COLORS_RADAR[role]
    end
end

ROLE_IS_TARGETID_OVERRIDDEN[ROLE_HATFIELD] = function(ply, target, showJester)
    if not IsPlayer(target) then return end

    local ally = GetAlliedRole(ply)
    if ply:IsActiveHatfield() and (target:IsActiveFeuder() or (ally and target:IsRole(ally))) then
        return true, true, true
    end
end

ROLE_IS_TARGETID_OVERRIDDEN[ROLE_MCCOY] = function(ply, target, showJester)
    if not IsPlayer(target) then return end

    local ally = GetAlliedRole(ply)
    if ply:IsActiveMcCoy() and (target:IsActiveFeuder() or (ally and target:IsRole(ally))) then
        return true, true, true
    end
end

----------------
-- SCOREBOARD --
----------------

local function Feuders_TTTScoreboardPlayerRole(ply, cli, color, roleFileName)
    if not cli:IsActiveFeuder() then return end
    if ply == cli then return end

    local ally = GetAlliedRole(cli)
    local role = ply:GetRole()
    if ply:IsFeuder() or (ally == role) then
        return ROLE_COLORS_SCOREBOARD[role], ROLE_STRINGS_SHORT[role]
    end
end

ROLE_IS_SCOREBOARD_INFO_OVERRIDDEN[ROLE_HATFIELD] = function(ply, target)
    local ally = GetAlliedRole(ply)
    return false, ply:IsActiveHatfield() and (target:IsActiveFeuder() or (ally and target:IsRole(ally)))
end

ROLE_IS_SCOREBOARD_INFO_OVERRIDDEN[ROLE_MCCOY] = function(ply, target)
    local ally = GetAlliedRole(ply)
    return false, ply:IsActiveMcCoy() and (target:IsActiveFeuder() or (ally and target:IsRole(ally)))
end

-------------
-- SCORING --
-------------

AddHook("TTTSyncEventIDs", "Feuders_TTTSyncEventIDs", function()
    EVENT_FEUDERCHANGED = EVENTS_BY_ROLE[ROLE_HATFIELD]

    local traitor_icon = Material("icon16/user_gray.png")
    local Event = CLSCORE.DeclareEventDisplay
    local PT = LANG.GetParamTranslation

    Event(EVENT_FEUDERCHANGED, {
        text = function(e)
            return PT("ev_feuders", {
                nick = e.nic,
                role = ROLE_STRINGS_EXT[e.rol],
                teamname = e.tname
            })
        end,
        icon = function(e)
            return traitor_icon, "Changed Teams"
        end})
end)

----------------
-- WIN CHECKS --
----------------

-- If the feuder's ally has their own win, show this feuder as winning also for clarity
local function Feuders_TTTScoringSecondaryWins(wintype, secondary_wins)
    local feuder
    for _, p in PlayerIterator() do
        if not IsPlayer(p) then continue end
        if not p:Alive() or p:IsSpec() then continue end
        if not p:IsFeuder() then continue end

        feuder = p
        break
    end

    if not IsPlayer(feuder) then return end

    local ally = GetAlliedRole(feuder)
    if not ally then return end
    if not WINS_BY_ROLE[ally] then return end
    if WINS_BY_ROLE[ally] ~= wintype then return end

    TableInsert(secondary_wins, feuder:GetRole())
end

--------------
-- TUTORIAL --
--------------

AddHook("TTTTutorialRoleText", "Feuders_TTTTutorialRoleText", function(role, titleLabel)
    if role ~= ROLE_HATFIELD and role ~= ROLE_MCCOY then return end

    local otherRole = role == ROLE_HATFIELD and ROLE_MCCOY or ROLE_HATFIELD
    local roleColor = ROLE_COLORS[role]
    local traitorColor = ROLE_COLORS[ROLE_TRAITOR]

    local html = "The " .. ROLE_STRINGS[role] .. " is an <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>independent role</span> who is in the middle of generational feud with <span style='color: rgb(" .. traitorColor.r .. ", " .. traitorColor.g .. ", " .. traitorColor.b .. ")'>THOSE DARN " .. ROLE_STRINGS_PLURAL[otherRole] .. "</span>!"

    html = html .. "<span style='display: block; margin-top: 10px;'>The feuders <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>cannot damage each other</span> and must recruit other players to do it for them.</span>"

    html = html .. "<span style='display: block; margin-top: 10px;'>Once your rival has been killed, you <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>join the team of their killer</span>!</span>"

    html = html .. "<span style='display: block; margin-top: 10px;'>Once the " .. ROLE_STRINGS[role] .. " joins a team, they have the ability to buy crates <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>full of weapons</span> to give to their allies.</span>"

    html = html .. "<span style='display: block; margin-top: 10px;'>" .. ROLE_STRINGS_PLURAL[role] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>cannot open the crates they drop</span>, however, so be sure to <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>keep your new allies well-stocked</span>.</span>"

    if feuders_limited_loot:GetBool() then
        html = html .. "<span style='display: block; margin-top: 10px;'>Each player can only <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>open one crate per round</span> so make sure you give them something good.</span>"
    end

    return html
end)

------------------
-- REGISTRATION --
------------------

local hooks = {
    ["TTTScoreboardPlayerRole"] = Feuders_TTTScoreboardPlayerRole,
    ["TTTScoringSecondaryWins"] = Feuders_TTTScoringSecondaryWins,
    ["TTTTargetIDPlayerRing"] = Feuders_TTTTargetIDPlayerRing,
    ["TTTTargetIDPlayerRoleIcon"] = Feuders_TTTTargetIDPlayerRoleIcon,
    ["TTTTargetIDPlayerText"] = Feuders_TTTTargetIDPlayerText
}

ROLE_REGISTERED_HOOKS[ROLE_HATFIELD] = hooks
ROLE_REGISTERED_HOOKS[ROLE_MCCOY] = hooks