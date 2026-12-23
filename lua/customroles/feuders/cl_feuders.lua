local hook = hook

local AddHook = hook.Add

-------------
-- CONVARS --
-------------

local feuders_limited_loot = GetConVar("ttt_feuders_limited_loot")

---------------
-- TARGET ID --
---------------

local function Feuders_TTTTargetIDPlayerRoleIcon(ply, cli, role, noz, colorRole, hideBeggar, showJester, hideBodysnatcher)
    if not cli:IsActiveFeuder() then return end
    if ply == cli then return end

    if ply:IsActiveHatfield() then
        return ROLE_HATFIELD, false
    elseif ply:IsActiveMcCoy() then
        return ROLE_MCCOY, cli:IsActiveMcCoy()
    end
end

local function Feuders_TTTTargetIDPlayerRing(ent, cli, ringVisible)
    if not IsPlayer(ent) then return end
    if not cli:IsActiveFeuder() then return end
    if ent == cli then return end

    if ent:IsActiveFeuder() then
        return true, ROLE_COLORS_RADAR[ent:GetRole()]
    end
end

local function Feuders_TTTTargetIDPlayerText(ent, cli, text, col)
    if not IsPlayer(ent) then return end
    if not cli:IsActiveFeuder() then return end
    if ent == cli then return end

    if ent:IsActiveFeuder() then
        local role = ent:GetRole()
        return utf8.upper(ROLE_STRINGS[role]), ROLE_COLORS_RADAR[role]
    end
end

ROLE_IS_TARGETID_OVERRIDDEN[ROLE_HATFIELD] = function(ply, target, showJester)
    if not IsPlayer(target) then return end

    if ply:IsActiveHatfield() and target:IsActiveFeuder() then
        return true, true, true
    end
end

ROLE_IS_TARGETID_OVERRIDDEN[ROLE_MCCOY] = function(ply, target, showJester)
    if not IsPlayer(target) then return end

    if ply:IsActiveMcCoy() and target:IsActiveFeuder() then
        return true, true, true
    end
end

----------------
-- SCOREBOARD --
----------------

local function Feuders_TTTScoreboardPlayerRole(ply, cli, color, roleFileName)
    if not cli:IsActiveFeuder() then return end
    if ply == cli then return end

    if ply:IsFeuder() then
        local role = ply:GetRole()
        return ROLE_COLORS_SCOREBOARD[role], ROLE_STRINGS_SHORT[role]
    end
end

ROLE_IS_SCOREBOARD_INFO_OVERRIDDEN[ROLE_HATFIELD] = function(ply, target)
    return false, ply:IsActiveHatfield() and target:IsActiveFeuder()
end

ROLE_IS_SCOREBOARD_INFO_OVERRIDDEN[ROLE_MCCOY] = function(ply, target)
    return false, ply:IsActiveMcCoy() and target:IsActiveFeuder()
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
                role = ROLE_STRINGS_EXT[e.rol]
            })
        end,
        icon = function(e)
            return traitor_icon, "Changed Teams"
        end})
end)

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
    ["TTTHUDInfoPaint"] = Feuders_TTTHUDInfoPaint,
    ["TTTScoreboardPlayerRole"] = Feuders_TTTScoreboardPlayerRole,
    ["TTTTargetIDPlayerRing"] = Feuders_TTTTargetIDPlayerRing,
    ["TTTTargetIDPlayerRoleIcon"] = Feuders_TTTTargetIDPlayerRoleIcon,
    ["TTTTargetIDPlayerText"] = Feuders_TTTTargetIDPlayerText
}

ROLE_REGISTERED_HOOKS[ROLE_HATFIELD] = hooks
ROLE_REGISTERED_HOOKS[ROLE_MCCOY] = hooks