AddCSLuaFile()

local hook = hook

local AddHook = hook.Add

local ROLE = {}

ROLE.nameraw = "friend"
ROLE.name = "Friend"
ROLE.nameplural = "Friends"
ROLE.nameext = "a Friend"
ROLE.nameshort = "fnd"

ROLE.desc = [[You are {role}! Wait for commands
from your Trainer and battle to the death!]]
ROLE.shortdesc = "A Trainer's Friend, summoned by them for battle"

ROLE.team = ROLE_TEAM_INDEPENDENT
ROLE.blockspawnconvars = true
ROLE.blockhealthconvars = true
ROLE.blockshopconvars = true

AddHook("TTTRoleSpawnsArtificially", "Friend_TTTRoleSpawnsArtificially", function(role)
    if role == ROLE_FRIEND and util.CanRoleSpawn(ROLE_TRAINER) then
        return true
    end
end)

if CLIENT then

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Friend_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_FRIEND then return end

        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_INDEPENDENT)

        local html = "The " .. ROLE_STRINGS[ROLE_TRAINER] .. " is an <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("independent") .. " role</span> who was captured by a " .. ROLE_STRINGS[ROLE_TRAINER] .. "."

        html = html .. "<span style='display: block; margin-top: 10px;'>During a battle, the " .. ROLE_STRINGS[ROLE_FRIEND] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>can only damage the target</span>.</span>"
        html = html .. "<span style='display: block; margin-top: 10px;'>If the " .. ROLE_STRINGS[ROLE_FRIEND] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>wins the battle</span>, they and the " .. ROLE_STRINGS[ROLE_TRAINER] .. " get a secondary round win.</span>"
        html = html .. "<span style='display: block; margin-top: 10px;'>However, if the " .. ROLE_STRINGS[ROLE_FRIEND] .. " or " .. ROLE_STRINGS[ROLE_TRAINER] .. " <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>die during the round</span>, their partner dies too and they both lose the round!</span>"

        return html
    end)

end

RegisterRole(ROLE)