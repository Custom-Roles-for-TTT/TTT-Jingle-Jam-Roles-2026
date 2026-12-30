AddCSLuaFile()

local hook = hook
local math = math
local player = player
local table = table

local AddHook = hook.Add
local MathCos = math.cos
local MathSin = math.sin
local PlayerIterator = player.Iterator
local TableHasValue = table.HasValue

local ROLE = {}

ROLE.nameraw = "bodyguard"
ROLE.name = "Bodyguard"
ROLE.nameplural = "Bodyguards"
ROLE.nameext = "a Bodyguard"
ROLE.nameshort = "bdy"

ROLE.desc = [[You are {role}! You provide a
protective aura which intercepts all
damage that is targeting nearby detectives
and detective-like roles.

Even weapons that would normally cause
instant death will redirect.]]
ROLE.shortdesc = "Provides a protective aura which intercepts damage targeting nearby detectives"

ROLE.team = ROLE_TEAM_INNOCENT

ROLE.convars = {
    {
        cvar = "ttt_bodyguard_aura_radius",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    }
}

-------------
-- CONVARS --
-------------

local bodyguard_aura_radius = CreateConVar("ttt_bodyguard_aura_radius", "6", FCVAR_REPLICATED, "The radius of the bodyguard's aura in meters", 1, 30)

if SERVER then

    ---------------------
    -- DAMAGE TRANSFER --
    ---------------------

    local function ShouldRedirectDamage(bodyguard, victim)
        if not victim:IsDetectiveLike() then return false end

        local radius = bodyguard_aura_radius:GetFloat() * UNITS_PER_METER
        local radiusSqr = radius * radius

        if victim:GetPos():DistToSqr(bodyguard:GetPos()) <= radiusSqr then
            if bodyguard:IsRoleAbilityDisabled() then
                return false
            end
            return true
        end

        return false
    end

    local removeClasses = {"weepingangel"}
    local function Bodyguard_EntityTakeDamage(target, dmginfo)
        if not IsPlayer(target) then return end
        -- Don't transfer damage done to bodyguards, even if two bodyguards are next to each other
        -- This prevents an infinite loop of transferring the damage back and forth
        if target:IsBodyguard() then return end

        -- Check if this player is within the radius of any living bodyguard
        for _, p in PlayerIterator() do
            if p == target then continue end
            if not p:Alive() or p:IsSpec() then continue end
            if not p:IsBodyguard() then continue end

            if not ShouldRedirectDamage(p, target) then continue end

            p:TakeDamageInfo(dmginfo)
            dmginfo:SetDamage(0)

            -- If we have an entity causing damage that persists after killing the bodyguard,
            -- remove it so it cannot continue
            local att = dmginfo:GetAttacker()
            if IsValid(att) and TableHasValue(removeClasses, att:GetClass()) then
                SafeRemoveEntity(att)
            end
        end
    end

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["EntityTakeDamage"] = Bodyguard_EntityTakeDamage
    }

end

if CLIENT then

    -------------------
    -- ROLE FEATURES --
    -------------------

    local particleVelocity = Vector(0, 0, 20)
    local posOffset = Vector(0, 0, 30)
    local function Bodyguard_RoleFeatures_TTTPlayerAliveClientThink(client, ply)
        if ply:GetDisplayedRole() == ROLE_BODYGUARD and ply:GetObserverMode() == OBS_MODE_NONE then
            if not ply.BodyguardAuraEmitter then ply.BodyguardAuraEmitter = ParticleEmitter(ply:GetPos()) end
            if not ply.BodyguardAuraNextPart then ply.BodyguardAuraNextPart = CurTime() end
            if not ply.BodyguardAuraDir then ply.BodyguardAuraDir = 0 end
            local pos = ply:GetPos() + posOffset
            -- Use DistToSqr as it's more efficient and this is called very frequently
            -- 9000000 = 3000^2
            if ply.BodyguardAuraNextPart < CurTime() and client:GetPos():DistToSqr(pos) <= 9000000 then
                ply.BodyguardAuraEmitter:SetPos(pos)
                ply.BodyguardAuraNextPart = CurTime() + 0.02
                ply.BodyguardAuraDir = ply.BodyguardAuraDir + 0.05
                local radius = bodyguard_aura_radius:GetFloat() * UNITS_PER_METER
                local vec = Vector(MathSin(ply.BodyguardAuraDir) * radius, MathCos(ply.BodyguardAuraDir) * radius, 10)
                local particle = ply.BodyguardAuraEmitter:Add("particle/bodyguard.vmt", ply:GetPos() + vec)
                particle:SetVelocity(particleVelocity)
                particle:SetDieTime(1)
                particle:SetStartAlpha(200)
                particle:SetEndAlpha(0)
                particle:SetStartSize(3)
                particle:SetEndSize(2)
                particle:SetRoll(0)
                particle:SetRollDelta(0)
                particle:SetColor(ROLE_COLORS[ROLE_BODYGUARD].r, ROLE_COLORS[ROLE_BODYGUARD].g, ROLE_COLORS[ROLE_BODYGUARD].b)
            end
        elseif ply.BodyguardAuraEmitter then
            ply.BodyguardAuraEmitter:Finish()
            ply.BodyguardAuraEmitter = nil
            ply.BodyguardAuraDir = nil
            ply.BodyguardAuraNextPart = nil
        end
    end

    local client = nil
    local bodyguard = Material("particle/bodyguard.vmt")
    local function Bodyguard_HUDPaintBackground()
        if not client then client = LocalPlayer() end

        if not IsPlayer(client) then return end
        if not client:Alive() then return end
        if client:IsBodyguard() then return end
        if not client:IsDetectiveLike() then return end

        local inside = false
        local radius = (bodyguard_aura_radius:GetFloat() * UNITS_PER_METER)
        local radiusSqr = radius * radius
        for _, p in PlayerIterator() do
            if p:IsActive() and p:IsBodyguard() and p:GetObserverMode() == OBS_MODE_NONE and client:GetPos():DistToSqr(p:GetPos()) <= radiusSqr then
                inside = true
                break
            end
        end
        CRHUD:PaintStatusEffect(inside, ROLE_COLORS[ROLE_BODYGUARD], bodyguard, "BodyguardAura")
    end

    --------------
    -- TUTORIAL --
    --------------

    AddHook("TTTTutorialRoleText", "Bodyguard_TTTTutorialRoleText", function(role, titleLabel)
        if role ~= ROLE_BODYGUARD then return end

        local T = LANG.GetTranslation
        local roleColor = ROLE_COLORS[ROLE_INNOCENT]

        local html = "The " .. ROLE_STRINGS[ROLE_BODYGUARD] .. " is a member of the <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>" .. T("innocent") .. " team</span> who has has an aura that redirects damage being done to nearby detective and detective-like roles."

        html = html .. "<span style='display: block; margin-top: 10px;'>The aura even attempts to <span style='color: rgb(" .. roleColor.r .. ", " .. roleColor.g .. ", " .. roleColor.b .. ")'>prevent one-shot kills</span>!"

        return html
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["HUDPaintBackground"] = Bodyguard_HUDPaintBackground,
        ["TTTPlayerAliveClientThink"] = Bodyguard_RoleFeatures_TTTPlayerAliveClientThink
    }

end

RegisterRole(ROLE)