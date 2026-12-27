AddCSLuaFile()

local hook = hook
local player = player
local util = util
local timer = timer

local AddHook = hook.Add
local PlayerIterator = player.Iterator

local ROLE = {}

ROLE.nameraw = "agitator"
ROLE.name = "Agitator"
ROLE.nameplural = "Agitators"
ROLE.nameext = "an Agitator"
ROLE.nameshort = "agi"

ROLE.desc = [[You are {role}! {comrades}

You can force another player to fire their
weapon when you are close enough to them.

Press {menukey} to receive your special equipment!]]
ROLE.shortdesc = "Can force other players to shoot their weapon"

ROLE.team = ROLE_TEAM_TRAITOR

ROLE.convars = {
    {
        cvar = "ttt_agitator_shoot_time",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_agitator_shoot_cooldown",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_agitator_shoot_radius",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

ROLE.translations = {
    ["english"] = {
        ["agitator_shoot"] = "Press {usekey} to make them shoot.",
        ["agitator_shoot_cooldown"] = "Shoot cooldown: {time}"
    }
}

-------------
-- CONVARS --
-------------

local shoot_time = CreateConVar("ttt_agitator_shoot_time", "3", FCVAR_REPLICATED, "How long (in seconds) a player should shoot for when triggered", 1, 10)
local shoot_cooldown = CreateConVar("ttt_agitator_shoot_cooldown", "30", FCVAR_REPLICATED, "How long (in seconds) after a player's shooting is triggered before it can be triggered again", 1, 180)
local shoot_radius = CreateConVar("ttt_agitator_shoot_radius", "6", FCVAR_NONE, "This distance (in meters) the Agitator has to be within to trigger another player to shoot", 1, 30)

local function IsWithinRange(ply, tgt)
    local radius = shoot_radius:GetInt() * UNITS_PER_METER
    local radiusSqr = radius * radius
    return ply:GetPos():DistToSqr(tgt:GetPos()) <= radiusSqr
end

if SERVER then

    -------------------
    -- ROLE FEATURES --
    -------------------

    local function Agitator_KeyPress(ply, key)
        if not IsPlayer(ply) then return end
        if key ~= IN_USE then return end
        if not ply:Alive() or ply:IsSpec() then return end

        local tr = util.TraceLine({
            start = ply:GetShootPos(),
            endpos = ply:GetShootPos() + ply:GetAimVector() * 1000,
            filter = ply,
            mask = MASK_SHOT
        })

        if not tr.Hit or not IsPlayer(tr.Entity) then return end
        if tr.Entity.TTTAgitatorCooldown and tr.Entity.TTTAgitatorCooldown > CurTime() then return end
        if not IsWithinRange(ply, tr.Entity) then return end

        tr.Entity:ConCommand("+attack")
        timer.Create("TTTAgitatorShoot_" .. tr.Entity:SteamID64(), shoot_time:GetInt(), 1, function()
            tr.Entity:ConCommand("-attack")
        end)
        tr.Entity:SetProperty("TTTAgitatorCooldown", CurTime() + shoot_cooldown:GetInt(), ply)
    end

    -------------
    -- CLEANUP --
    -------------

    AddHook("TTTPrepareRound", "Agitator_PrepareRound", function()
        for _, v in PlayerIterator() do
            v:ClearProperty("TTTAgitatorCooldown")
            timer.Remove("TTTAgitatorShoot_" .. v:SteamID64())
        end
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["KeyPress"] = Agitator_KeyPress
    }

end

if CLIENT then

    ---------------
    -- TARGET ID --
    ---------------

    local function Agitator_TTTTargetIDPlayerText(ent, cli, text, col)
        if not IsPlayer(ent) then return end
        if not IsPlayer(cli) then return end
        if not cli:IsActiveAgitator() then return end
        if not IsWithinRange(cli, ent) then return end

        local shootText
        if ent.TTTAgitatorCooldown and ent.TTTAgitatorCooldown > CurTime() then
            local remaining = ent.TTTAgitatorCooldown - CurTime()
            shootText = LANG.GetParamTranslation("agitator_shoot_cooldown", { time = util.SimpleTime(remaining, "%02i:%02i") })
        else
            shootText = LANG.GetParamTranslation("agitator_shoot", { usekey = Key("+use", "USE") })
        end

        if text then
            return text, col, shootText, COLOR_WHITE
        end
        return shootText, COLOR_WHITE
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Agitator_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_AGITATOR then return end
        local T = LANG.GetTranslation
        local roleColor = GetRoleTeamColor(ROLE_TEAM_TRAITOR)

        return "The " .. ROLE_STRINGS[ROLE_AGITATOR] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("traitor") .. " team</span> whose goal is to help their team win by forcing other players to fire their weapon."
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["TTTTargetIDPlayerText"] = Agitator_TTTTargetIDPlayerText
    }

end

RegisterRole(ROLE)
