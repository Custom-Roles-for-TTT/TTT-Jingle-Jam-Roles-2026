AddCSLuaFile()

local hook = hook
local math = math
local net = net
local player = player
local table = table
local timer = timer
local util = util

local AddHook = hook.Add
local RemoveHook = hook.Remove
local PlayerIterator = player.Iterator
local TableInsert = table.insert

local ROLE = {}

ROLE.nameraw = "ahab"
ROLE.name = "Ahab"
ROLE.nameplural = "Ahabs"
ROLE.nameext = "Ahab"
ROLE.nameshort = "ahb"

ROLE.desc = [[You are {role}! Traitors think ye are {ajester}, and
ye deal no damage... but, if some scallywag harms ye bad enough,
ye become an {independent}, huntin' down yer white whale.
Grab yer whalin' irons an slay Moby Dick... thar she blows!]]
ROLE.shortdesc = "Starts as a Jester but becomes an Independent when damaged enough, hunting their target with harpoons."

ROLE.team = ROLE_TEAM_JESTER

ROLE.isactive = function(ply)
    return ply:IsIndependentTeam()
end

ROLE.shouldactlikejester = function(ply)
    if not IsPlayer(ply) or not ply:IsAhab() then return end

    if not ply:GetNWBool("AhabActive", false) or ply:IsRoleAbilityDisabled() then
        return true
    end
end

ROLE.convars = {
    {
        cvar = "ttt_ahab_initial_harpoon_delay",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_ahab_harpoon_refill_proximity",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_harpoon_refill_delay",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_ahab_activation_damage_threshold",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 0
    },
    {
        cvar = "ttt_ahab_heal_on_activate",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_prevent_instadeath",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_target_suicide_success",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_kill_on_fail",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_kill_on_success",
        type = ROLE_CONVAR_TYPE_BOOL
    },
    {
        cvar = "ttt_ahab_harpoon_refill_radius",
        type = ROLE_CONVAR_TYPE_NUM,
        decimal = 1
    },
    {
        cvar = "ttt_ahab_harpoon_weaponid",
        type = ROLE_CONVAR_TYPE_TEXT
    }
}

-- Shared convars
local ahab_initial_harpoon_delay = CreateConVar("ttt_ahab_initial_harpoon_delay", "30", FCVAR_REPLICATED, "Delay (seconds) after activating before Ahab gets their first harpoon (immune to all damage during this time)", 0, 120)
local ahab_harpoon_refill_proximity = CreateConVar("ttt_ahab_harpoon_refill_proximity", "0", FCVAR_REPLICATED, "Whether Ahab gets harpoons by staying near their target instead of a timer after throwing", 0, 1)
local ahab_harpoon_refill_delay = CreateConVar("ttt_ahab_harpoon_refill_delay", "30", FCVAR_REPLICATED, "Timer length or time in proximity to target (seconds) before Ahab is given a new harpoon", 1, 120)
local ahab_activation_damage_threshold = CreateConVar("ttt_ahab_activation_damage_threshold", "50", FCVAR_REPLICATED, "Percentage of Ahab's max health at which they will activate", 1, 100)
local ahab_heal_on_activate = CreateConVar("ttt_ahab_heal_on_activate", "1", FCVAR_REPLICATED, "Whether to heal Ahab to full health upon activation", 0, 1)
local ahab_prevent_instadeath = CreateConVar("ttt_ahab_prevent_instadeath", "1", FCVAR_REPLICATED, "Whether to leave an unactivated Ahab on 1 HP instead of dying to one-hit damage", 0, 1)
local ahab_target_suicide_success = CreateConVar("ttt_ahab_target_suicide_success", "1", FCVAR_REPLICATED, "Whether Ahab's target killing themselves counts as Ahab succeeding", 0, 1)
local ahab_kill_on_fail = CreateConVar("ttt_ahab_kill_on_fail", "1", FCVAR_REPLICATED, "Whether Ahab dies if they fail to kill their target", 0, 1)
local ahab_kill_on_success = CreateConVar("ttt_ahab_kill_on_success", "1", FCVAR_REPLICATED, "Whether Ahab dies upon successfully killing their target", 0, 1)
local ahab_harpoon_refill_radius = CreateConVar("ttt_ahab_harpoon_refill_radius", "10", FCVAR_REPLICATED, "Distance (meters) Ahab must be within of their target to get a harpoon", 1, 500)
local ahab_harpoon_weaponid = CreateConVar("ttt_ahab_harpoon_weaponid", "ttt_m9k_harpoon", FCVAR_REPLICATED, "Id of the harpoon weapon to give to Ahab", 1, 500)

-- Use the first harpoon class that the server actually has
local default_weaponids = {"ttt_m9k_harpoon", "weapon_ttt_hwapoon"}
local harpoonClass

local function GetHarpoonClass()
    if harpoonClass then return harpoonClass end

    local config_weapon = ahab_harpoon_weaponid:GetString()
    local weapon_options = table.Add({}, default_weaponids)
    -- Insert this ID at the start of the table if it's not already there
    if not table.HasValue(weapon_options, config_weapon) then
        table.insert(weapon_options, 0, config_weapon)
    end

    -- Find the first weapon in the list (which has the config value first) that exists
    for _, v in pairs(weapon_options) do
        if util.WeaponForClass(v) ~= nil then
            harpoonClass = v
            return harpoonClass
        end
    end
end

ROLE.selectionpredicate = function()
    return IsValid(GetHarpoonClass())
end

local function IsWorkingAhab(ply)
    return IsPlayer(ply) and ply:IsActiveAhab() and ply:GetNWBool("AhabActive", false) and not ply:IsRoleAbilityDisabled()
end

local function SetAhabTeam(isIndependent)
    INDEPENDENT_ROLES[ROLE_AHAB] = isIndependent
    JESTER_ROLES[ROLE_AHAB] = not isIndependent

    UpdateRoleColours()

    if SERVER then
        net.Start("TTT_Ahab_TeamChange")
            net.WriteBool(isIndependent)
        net.Broadcast()
    end
end

if SERVER then
    util.AddNetworkString("TTT_Ahab_TeamChange")
    util.AddNetworkString("TTT_Ahab_HarpoonThrown")
    util.AddNetworkString("TTT_Ahab_HarpoonProgress")

    local ahabProximityTime = {}
    local ahabLastProgressSent = {}

    local function SendHarpoonProgress(ply, progress)
        if not IsPlayer(ply) then return end
        local sid64 = ply:SteamID64()
        progress = math.Clamp(progress, 0, 1)
        if ahabLastProgressSent[sid64] == progress then return end
        ahabLastProgressSent[sid64] = progress

        net.Start("TTT_Ahab_HarpoonProgress")
            net.WriteFloat(progress)
        net.Send(ply)
    end

    local StartHarpoonRefillTimer

    local function GiveAhabHarpoon(ply)
        if not IsWorkingAhab(ply) then return end

        local class = GetHarpoonClass()
        if not class then return end

        if not ply:HasWeapon(class) then
            ply:Give(class)
            ply:SelectWeapon(class)

            for _, wep in ipairs(ply:GetWeapons()) do
                if wep:GetClass() == class then
                    wep.AllowDrop = false

                    local oldPrimaryAttack = wep.PrimaryAttack
                    wep.PrimaryAttack = function(self, ...)
                        local owner = self:GetOwner()
                        oldPrimaryAttack(self, ...)

                        if IsPlayer(owner) and IsWorkingAhab(owner) then
                            timer.Simple(0, function()
                                if IsWorkingAhab(owner) and not owner:HasWeapon(class) then
                                    StartHarpoonRefillTimer(owner)
                                end
                            end)
                        end
                    end
                end
            end
        end

        ply:SetNWFloat("AhabImmuneUntil", 0)
        ahabProximityTime[ply:SteamID64()] = 0
        SendHarpoonProgress(ply, 0)
        ply:QueueMessage(MSG_PRINTBOTH, "Yer first mate has handed ye a new whalin' iron!")
    end

    local function ClearAhabTimers(ply)
        if not IsPlayer(ply) then return end

        local sid64 = ply:SteamID64()
        timer.Remove("AhabInitialHarpoon_" .. sid64)
        timer.Remove("AhabHarpoonRefill_" .. sid64)

        ahabProximityTime[sid64] = nil
        ahabLastProgressSent[sid64] = nil
        SendHarpoonProgress(ply, 0)
    end

    StartHarpoonRefillTimer = function(ply, isFirstHarpoon)
        if not IsWorkingAhab(ply) then return end

        local sid64 = ply:SteamID64()
        ahabProximityTime[sid64] = 0
        SendHarpoonProgress(ply, 0)

        if ahab_harpoon_refill_proximity:GetBool() and not isFirstHarpoon then
            return
        end

        if timer.Exists("AhabHarpoonRefill_" .. sid64) and timer.TimeLeft("AhabHarpoonRefill_" .. sid64) > 0 then return end

        local delay = isFirstHarpoon and ahab_initial_harpoon_delay:GetInt() or ahab_harpoon_refill_delay:GetInt()
        timer.Create("AhabHarpoonRefill_" .. sid64, delay, 1, function()
            if IsWorkingAhab(ply) then
                GiveAhabHarpoon(ply)
            end
        end)

        net.Start("TTT_Ahab_HarpoonThrown")
            net.WriteFloat(delay)
        net.Send(ply)
    end

    local function ActivateAhab(ply, target)
        if not IsPlayer(ply) or not ply:IsAhab() or not IsPlayer(target) then return end
        if ply:GetNWBool("AhabActive", false) then return end

        ply:SetNWBool("AhabActive", true)
        ply:SetNWString("AhabTarget", target:SteamID64())
        ply:SetNWBool("AhabSuccess", false)
        ply:SetNWFloat("AhabImmuneUntil", CurTime() + math.max(0, ahab_initial_harpoon_delay:GetInt()))

        if not ply:IsIndependentTeam() then
            SetAhabTeam(true)
        end

        if ahab_heal_on_activate:GetBool() then
            ply:SetHealth(ply:GetMaxHealth())
        end

        ply:StripWeapons()

        ply:Give("weapon_ttt_unarmed")
        ply:Give("weapon_zm_carry")
        ply:Give("weapon_zm_improvised")

        ply:SelectWeapon("weapon_zm_improvised")

        local initialDelay = ahab_initial_harpoon_delay:GetInt()
        if initialDelay <= 0 then
            GiveAhabHarpoon(ply)
        else
            StartHarpoonRefillTimer(ply, true)
        end

        ply:QueueMessage(MSG_PRINTBOTH, "Avast! The scallywag " .. target:Nick() .. " be yer white whale! Scuttle 'em with yer whalin' iron!")
        target:QueueMessage(MSG_PRINTBOTH, "Shiver me timbers! " .. ROLE_STRINGS[ROLE_AHAB] .. " (" .. ply:Nick() .. ") is huntin' ye down!")
    end

    local function Ahab_PlayerCanPickupWeapon(ply, wep)
        if not IsValid(wep) then return false end
        if not IsWorkingAhab(ply) then return end

        local class = WEPS.GetClass(wep)

        if class == GetHarpoonClass() or
            class == "weapon_ttt_unarmed" or
            class == "weapon_zm_carry" or
            class == "weapon_zm_improvised" then

            return true
        end

        return false
    end

    ------------
    -- DAMAGE --
    ------------

    local function Ahab_EntityTakeDamage(victim, dmg)
        if not IsPlayer(victim) or not IsValid(dmg) then return end

        local attacker = dmg:GetAttacker()
        local dmgReceived = dmg:GetDamage()
        local victimHealth = victim:Health()

        if victim:IsAhab() and not victim:GetNWBool("AhabActive", false) and not victim:IsRoleAbilityDisabled() then
            if IsPlayer(attacker) and attacker ~= victim and GetRoundState() == ROUND_ACTIVE and dmgReceived > 0 then
                -- Leave on 1 HP instead of killing if prevent instadeath is enabled
                if ahab_prevent_instadeath:GetBool() and dmgReceived >= victimHealth then
                    dmg:SetDamage(math.max(0, victimHealth - 1))
                    dmgReceived = dmg:GetDamage()
                end

                -- Activate if health after this damage is at/below threshold
                local maxHealth = victim:GetMaxHealth()
                local thresholdPct = math.Clamp(ahab_activation_damage_threshold:GetFloat(), 0, 100)
                local triggerHP = maxHealth - (maxHealth * (thresholdPct / 100))

                if (victimHealth - dmgReceived) <= triggerHP then
                    timer.Simple(0, function()
                        if IsPlayer(victim) and victim:Alive() and not victim:IsSpec()
                            and victim:IsAhab() and not victim:GetNWBool("AhabActive", false)
                            and not victim:IsRoleAbilityDisabled() then
                            ActivateAhab(victim, attacker)
                        end
                    end)
                end
            end
            return
        end

        if IsWorkingAhab(victim) and IsPlayer(attacker) and attacker ~= victim then
            -- Immune to all player damage during initial harpoon delay
            if CurTime() < victim:GetNWFloat("AhabImmuneUntil", 0) then
                dmg:SetDamage(0)
                return
            end

            -- Only take player damage from target
            if attacker:SteamID64() ~= victim:GetNWString("AhabTarget", "") then
                dmg:SetDamage(0)
                return
            end
        end

        -- Only damage their target
        if IsWorkingAhab(attacker) and victim ~= attacker then
            if victim:SteamID64() ~= attacker:GetNWString("AhabTarget", "") then
                dmg:SetDamage(0)
                return
            end
        end
    end

    local function Ahab_ScalePlayerDamage(ply, hitgroup, dmginfo)
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not IsPlayer(ply) then return end

        local att = dmginfo:GetAttacker()
        if not IsPlayer(att) then return end
        if ply == att then return end
        if not att:IsAhab() then return end

        -- Scale Player Damage is not called for harpoons so this is other types of weapons
        dmginfo:SetDamage(0)
        dmginfo:ScaleDamage(0)
    end

    ---------------------
    -- HARPOON REFILLS --
    ---------------------

    local function Ahab_Think()
        if GetRoundState() ~= ROUND_ACTIVE then return end
        if not ahab_harpoon_refill_proximity:GetBool() then return end

        local requiredTime = math.max(1, ahab_harpoon_refill_delay:GetFloat())
        local radius = ahab_harpoon_refill_radius:GetFloat() * UNITS_PER_METER
        local radiusSqr = radius * radius

        local class = GetHarpoonClass()

        for _, ply in PlayerIterator() do
            if not IsWorkingAhab(ply) then continue end

            local sid64 = ply:SteamID64()
            if ply:HasWeapon(class) then
                ahabProximityTime[sid64] = 0
                SendHarpoonProgress(ply, 0)
                continue
            end

            local target = player.GetBySteamID64(ply:GetNWString("AhabTarget", ""))
            if not IsPlayer(target) or not target:Alive() or target:IsSpec() then continue end

            local current = ahabProximityTime[sid64] or 0
            if ply:GetPos():DistToSqr(target:GetPos()) <= radiusSqr then
                current = current + FrameTime()
                if current >= requiredTime then
                    ahabProximityTime[sid64] = 0
                    GiveAhabHarpoon(ply)
                else
                    ahabProximityTime[sid64] = current
                    SendHarpoonProgress(ply, current / requiredTime)
                end
            else
                SendHarpoonProgress(ply, current / requiredTime)
            end
        end
    end

    -----------
    -- DEATH --
    -----------

    local function AhabSuccess(ahab, target, msg)
        if not IsPlayer(ahab) then return end
        ClearAhabTimers(ahab)
        ahab:SetNWBool("AhabSuccess", true)

        local messageSuffix = ""

        if ahab_kill_on_success:GetBool() and ahab:Alive() and not ahab:IsSpec() then
            ahab:Kill()
            messageSuffix = " Ye can rest at last..."
        end

        ahab:QueueMessage(MSG_PRINTBOTH, msg .. messageSuffix)
    end

    local function Ahab_PlayerDeath(victim, infl, attacker)
        if GetRoundState() ~= ROUND_ACTIVE then return end

        -- Did they kill their target?
        if IsPlayer(attacker) and IsWorkingAhab(attacker) then
            if victim:SteamID64() == attacker:GetNWString("AhabTarget", "") then
                AhabSuccess(attacker, victim, "Yer white whale has blown its last thar!")
                return
            end
        end

        -- Did target die to someone else or suicide?
        for _, ply in PlayerIterator() do
            if not IsWorkingAhab(ply) then continue end
            if victim:SteamID64() == ply:GetNWString("AhabTarget", "") then
                if attacker == victim and ahab_target_suicide_success:GetBool() then
                    AhabSuccess(ply, victim, "Shiver me timbers, yer white whale took its own life!")
                else
                    if not IsPlayer(ply) then return end
                    ClearAhabTimers(ply)
                    ply:SetNWBool("AhabSuccess", false)

                    local messageSuffix = "!"

                    if ahab_kill_on_fail:GetBool() and ply:Alive() and not ply:IsSpec() then
                        ply:Kill()
                        messageSuffix = ", and ye perish!"
                    end

                    ply:QueueMessage(MSG_PRINTBOTH, "Yer white whale was slain by another whaler" .. messageSuffix)
                end
            end
        end
    end

    local function Ahab_PlayerDisconnected(ply)
        if not IsPlayer(ply) then return end
        local leftSid = ply:SteamID64()

        if ply:IsAhab() then
            ClearAhabTimers(ply)
        end

        for _, ahab in PlayerIterator() do
            if IsWorkingAhab(ahab) and ahab:GetNWString("AhabTarget", "") == leftSid then
                ClearAhabTimers(ahab)
                ahab:SetNWString("AhabTarget", "")
                ahab:SetNWBool("AhabActive", false)
                ahab:SetNWFloat("AhabImmuneUntil", 0)
                SetAhabTeam(false)
                ahab:QueueMessage(MSG_PRINTBOTH, "Yer lily-livered white whale has fled!")
            end
        end
    end

    -------------
    -- CLEANUP --
    -------------

    local function Ahab_PrepareRound()
        SetAhabTeam(false)
        ahabProximityTime = {}

        for _, ply in PlayerIterator() do
            ClearAhabTimers(ply)
            ply:SetNWBool("AhabActive", false)
            ply:SetNWString("AhabTarget", "")
            ply:SetNWBool("AhabSuccess", false)
            ply:SetNWFloat("AhabImmuneUntil", 0)
        end
    end

    AddHook("TTTPlayerRoleChanged", "Ahab_TTTPlayerRoleChanged", function(ply, oldRole, newRole)
        if oldRole == ROLE_AHAB and newRole ~= ROLE_AHAB then
            ClearAhabTimers(ply)
            ply:SetNWBool("AhabActive", false)
            ply:SetNWString("AhabTarget", "")
            ply:SetNWBool("AhabSuccess", false)
            ply:SetNWFloat("AhabImmuneUntil", 0)
        end
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["EntityTakeDamage"] = Ahab_EntityTakeDamage,
        ["PlayerCanPickupWeapon"] = Ahab_PlayerCanPickupWeapon,
        ["PlayerDeath"] = Ahab_PlayerDeath,
        ["PlayerDisconnected"] = Ahab_PlayerDisconnected,
        ["PrepareRound"] = Ahab_PrepareRound,
        ["ScalePlayerDamage"] = Ahab_ScalePlayerDamage,
        ["Think"] = Ahab_Think
    }
end

if CLIENT then
    local draw = draw
    local halo = halo
    local render = render
    local surface = surface

    local HaloAdd = halo.Add

    local harpoonThrowTime = 0
    local harpoonRefillDuration = 0
    local proximityProgress = 0
    local ahabTargetPlayer = nil

    local function GetAhabTarget(client)
        local targetSID = client:GetNWString("AhabTarget", "")
        if not targetSID then return nil end

        return player.GetBySteamID64(targetSID)
    end

    local radiusVelocity = Vector(0, 0, 80)
    local function DrawRadius(ply, ent, radius)
        if not ent.RadiusEmitter then ent.RadiusEmitter = ParticleEmitter(ent:GetPos()) end
        if not ent.RadiusNextPart then ent.RadiusNextPart = CurTime() end
        if not ent.RadiusDir then ent.RadiusDir = 0 end
        local pos = ent:GetPos() + Vector(0, 0, 30)

        if ent.RadiusNextPart < CurTime() and ply:GetPos():DistToSqr(pos) <= 9000000 then
            for _ = 1, 24 do
                ent.RadiusEmitter:SetPos(pos)
                ent.RadiusNextPart = CurTime() + 0.02
                ent.RadiusDir = ent.RadiusDir + math.pi / 12
                local vec = Vector(math.sin(ent.RadiusDir) * radius, math.cos(ent.RadiusDir) * radius, 10)
                local particle = ent.RadiusEmitter:Add("particle/wisp.vmt", ent:GetPos() + vec)
                particle:SetVelocity(radiusVelocity)
                particle:SetDieTime(0.5)
                particle:SetStartAlpha(200)
                particle:SetEndAlpha(0)
                particle:SetStartSize(3)
                particle:SetEndSize(2)
                particle:SetRoll(math.Rand(0, math.pi))
                particle:SetRollDelta(0)
                local color = COLOR_WHITE
                particle:SetColor(color.r, color.g, color.b)
            end
            ent.RadiusDir = ent.RadiusDir + 0.02
        end
    end

    local function RemoveRadius(ent)
        if ent.RadiusEmitter then
            ent.RadiusEmitter:Finish()
            ent.RadiusEmitter = nil
            ent.RadiusDir = nil
            ent.RadiusNextPart = nil
        end
    end

    local function IsInHarpoonRadius(ply, target)
        if not IsValid(ply) or not IsValid(target) then return false end
        local radius = ahab_harpoon_refill_radius:GetFloat() * UNITS_PER_METER
        return ply:GetPos():DistToSqr(target:GetPos()) <= (radius * radius)
    end

    local function Ahab_Radius_Think()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() or not IsWorkingAhab(ply) or not ahab_harpoon_refill_proximity:GetBool() then
            if IsValid(ahabTargetPlayer) then
                RemoveRadius(ahabTargetPlayer)
                ahabTargetPlayer = nil
            end
            return
        end

        -- Don't show proximity radius during initial harpoon delay
        if CurTime() < ply:GetNWFloat("AhabImmuneUntil", 0) then
            if IsValid(ahabTargetPlayer) then
                RemoveRadius(ahabTargetPlayer)
                ahabTargetPlayer = nil
            end
            return
        end

        local hasHarpoon = IsValid(ply:GetWeapon(GetHarpoonClass() or ""))
        if hasHarpoon or proximityProgress >= 1 then
            if IsValid(ahabTargetPlayer) then
                RemoveRadius(ahabTargetPlayer)
                ahabTargetPlayer = nil
            end
            return
        end

        local target = GetAhabTarget(ply)
        if IsValid(target) then
            ahabTargetPlayer = target
            local radius = ahab_harpoon_refill_radius:GetFloat() * UNITS_PER_METER
            DrawRadius(ply, target, radius)
        elseif IsValid(ahabTargetPlayer) then
            RemoveRadius(ahabTargetPlayer)
            ahabTargetPlayer = nil
        end
    end

    local harpoonWidth = 592
    local harpoonHeight = 30
    local harpoonX = ScrW() / 2 - harpoonWidth / 2
    local harpoonY = 30

    local harpoonFillMat = Material("vgui/ttt/roles/ahb/ahab_harpoon", "noclamp smooth")
    local harpoonOutlineMat = Material("vgui/ttt/roles/ahb/ahab_harpoon_outline", "noclamp smooth")

    local function Ahab_HUDPaint()
        local ply = LocalPlayer()
        if not IsValid(ply) or not ply:Alive() or not IsWorkingAhab(ply) then return end
        if GAMEMODE.round_state ~= ROUND_ACTIVE then return end

        local inInitialDelay = CurTime() < ply:GetNWFloat("AhabImmuneUntil", 0)
        local useProximity = ahab_harpoon_refill_proximity:GetBool() and not inInitialDelay

        local progress = 0
        if useProximity then
            progress = math.Clamp(proximityProgress, 0, 1)
        elseif harpoonRefillDuration > 0 then
            local elapsed = math.Clamp(CurTime() - harpoonThrowTime, 0, harpoonRefillDuration)
            progress = elapsed / harpoonRefillDuration
        end

        local target = GetAhabTarget(ply)
        local inRadius = IsInHarpoonRadius(ply, target)
        local hasHarpoon = IsValid(ply:GetWeapon(harpoonClass or ""))
        local needsProximity = useProximity and not hasHarpoon and progress < 1 and not inRadius

        local flashColor = Color(255, 255, 255, 220)
        if needsProximity then
            local flash = (math.sin(CurTime() * 14) + 1) * 0.5
            flashColor = Color(255, math.floor(255 * flash), math.floor(255 * flash), 235)
        end

        -- Harpoon outline shadow
        surface.SetDrawColor(0, 0, 0, 220)
        surface.SetMaterial(harpoonOutlineMat)
        surface.DrawTexturedRect(harpoonX + 2, harpoonY + 2, harpoonWidth, harpoonHeight)

        -- Harpoon outline
        surface.SetDrawColor(flashColor.r, flashColor.g, flashColor.b, flashColor.a)
        surface.SetMaterial(harpoonOutlineMat)
        surface.DrawTexturedRect(harpoonX, harpoonY, harpoonWidth, harpoonHeight)

        -- Inner harpoon progress bar
        local fillWidth = math.floor(harpoonWidth * progress)
        if fillWidth > 0 then
            local scissorStartX = math.floor(harpoonX)
            local scissorStartY = math.floor(harpoonY)
            local scissorEndX = math.floor(harpoonX + fillWidth)
            local scissorEndY = math.floor(harpoonY + harpoonHeight)

            render.SetScissorRect(scissorStartX, scissorStartY, scissorEndX, scissorEndY, true)
                surface.SetDrawColor(flashColor.r, flashColor.g, flashColor.b, flashColor.a)
                surface.SetMaterial(harpoonFillMat)
                surface.DrawTexturedRect(harpoonX, harpoonY, harpoonWidth, harpoonHeight)
            render.SetScissorRect(0, 0, 0, 0, false)
        end

        if needsProximity then
            draw.SimpleTextOutlined("Stay near yer white whale to earn another whalin' iron!", "Trebuchet24", ScrW() / 2, harpoonY + harpoonHeight + 12, COLOR_WHITE, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP, 1, COLOR_BLACK)
        end
    end

    AddHook("Initialize", "Ahab_Translations_Initialize", function()
        LANG.AddToLanguage("english", "win_ahab", "{role} slayed their white whale! Y'arrrr!")
        LANG.AddToLanguage("english", "ev_win_ahab", "The {role} has won the round!")
    end)

    ---------------
    -- TARGET ID --
    ---------------

    local function Ahab_TTTTargetIDPlayerTargetIcon(ply, client, showJester)
        if client:IsRoleActive() and IsPlayer(ply) and ply:SteamID64() == client:GetNWString("AhabTarget", "") then
            return "kill", true, ROLE_COLORS_SPRITE[ROLE_AHAB], "down"
        end
    end

    ----------------
    -- WHITE HALO --
    ----------------

    local client = nil
    local vision_enabled = false

    local function EnableAhabTargetHighlights(target)
        AddHook("PreDrawHalos", "Ahab_Highlight_PreDrawHalos", function()
            HaloAdd({target}, COLOR_WHITE, 1, 1, 1, true, true)
        end)
    end

    AddHook("TTTUpdateRoleState", "Ahab_Highlight_TTTUpdateRoleState", function()
        if not IsPlayer(client) then
            client = LocalPlayer()
        end

        -- Disable highlights on role change
        if vision_enabled then
            RemoveHook("PreDrawHalos", "Ahab_Highlight_PreDrawHalos")
            vision_enabled = false
        end
    end)

    local function Ahab_Highlight_Think()
        if not IsPlayer(client) then
            client = LocalPlayer()
        end
        if not IsPlayer(client) then return end

        local target = GetAhabTarget(client)
        if client:IsAhab() and client:Alive() and not client:IsSpec() and client:IsRoleActive() and IsPlayer(target) and target:Alive() and not target:IsSpec() and not client:IsRoleAbilityDisabled() then
            if not vision_enabled then
                EnableAhabTargetHighlights(target)
                vision_enabled = true
            end
        else
            vision_enabled = false
        end

        if not vision_enabled then
            RemoveHook("PreDrawHalos", "Ahab_Highlight_PreDrawHalos")
        end
    end

    ROLE.istargethighlighted = function(ply, target)
        local tgt = GetAhabTarget(ply)
        if not IsPlayer(tgt) then return end
        if tgt ~= target then return end
        if not target:Alive() or target:IsSpec() then return end
        if not ply:Alive() or ply:IsSpec() then return end

        return ply:IsActiveAhab() and ply:IsRoleActive() and not ply:IsRoleAbilityDisabled()
    end

    -------------------------------
    -- INVULNERABILITY PARTICLES --
    -------------------------------

    local function ShouldEmit(ahabPly)
        if not IsPlayer(ahabPly) or not IsPlayer(client) or ahabPly == client then return false end
        if not ahabPly:Alive() or ahabPly:IsSpec() then return false end
        if not ahabPly:IsAhab() or not ahabPly:GetNWBool("AhabActive", false) or ahabPly:IsRoleAbilityDisabled() then
            return false
        end

        -- Immune to everyone during the initial harpoon delay
        if CurTime() < ahabPly:GetNWFloat("AhabImmuneUntil", 0) then
            return true
        end

        -- Immune to everyone except their target
        return client:SteamID64() ~= ahabPly:GetNWString("AhabTarget", "")
    end

    local function Ahab_InvulnerableEmitter_Think()
        if not IsPlayer(client) then
            client = LocalPlayer()
        end
        if not IsPlayer(client) then return end

        for _, v in PlayerIterator() do
            if ShouldEmit(v) then
                if not v.Ahab_InvEmitter then v.Ahab_InvEmitter = ParticleEmitter(v:GetPos()) end
                if not v.Ahab_InvNextPart then v.Ahab_InvNextPart = CurTime() end

                local pos = v:GetPos()
                if v.Ahab_InvNextPart < CurTime() and client:GetPos():DistToSqr(pos) <= 9000000 then
                    v.Ahab_InvEmitter:SetPos(pos)
                    v.Ahab_InvNextPart = CurTime() + math.Rand(0.0005, 0.02)

                    local vec = Vector(math.Rand(-8, 8), math.Rand(-8, 8), math.Rand(-25, 25))
                    local particle = v.Ahab_InvEmitter:Add("particle/wisp.vmt", v:LocalToWorld(vec + Vector(0, 0, 35)))
                    if particle then
                        particle:SetVelocity(vec:GetNormalized() * 50)
                        particle:SetDieTime(math.Rand(0.2, 0.5))
                        particle:SetStartAlpha(math.random(150, 220))
                        particle:SetEndAlpha(0)
                        local size = math.random(2, 5)
                        particle:SetStartSize(size)
                        particle:SetEndSize(size + 1)
                        particle:SetRoll(math.Rand(0, math.pi))
                        particle:SetRollDelta(0)
                        particle:SetColor(0, 255, 255)
                    end
                end
            elseif v.Ahab_InvEmitter then
                v.Ahab_InvEmitter:Finish()
                v.Ahab_InvEmitter = nil
            end
        end
    end

    ----------------
    -- WIN CHECKS --
    ----------------

    local function Ahab_TTTScoringSecondaryWins(wintype, secondary_wins)
        for _, ply in player.Iterator() do
            if not ply:IsAhab() then continue end

            if ply:GetNWBool("AhabSuccess", false) then
                TableInsert(secondary_wins, ROLE_AHAB)
                return
            end
        end
    end

    AddHook("TTTTutorialRoleText", "Ahab_TTTTutorialRoleText", function(role)
        if role == ROLE_AHAB then
            local jesterColor = GetRoleTeamColor(ROLE_TEAM_JESTER)
            local indepColor = GetRoleTeamColor(ROLE_TEAM_INDEPENDENT)
            local html = ROLE_STRINGS[ROLE_AHAB] .. " starts on the <span style='color: rgb(" .. jesterColor.r .. ", " .. jesterColor.g .. ", " .. jesterColor.b .. ")'>" .. LANG.GetTranslation("jester") .. " team</span>."
            html = html .. "<span style='display: block; margin-top: 10px;'>Once another player deals enough damage to them, they become an <span style='color: rgb(" .. indepColor.r .. ", " .. indepColor.g .. ", " .. indepColor.b .. ")'>" .. LANG.GetTranslation("independent") .. "</span> who must hunt their attacker down with harpoons.</span>"
            html = html .. "<span style='display: block; margin-top: 10px;'>After throwing a harpoon, " .. ROLE_STRINGS[ROLE_AHAB] .. " is given a new harpoon after a set time or, optionally, after spending a set time in close proximity to their target.</span>"
            return html
        end
    end)

    net.Receive("TTT_Ahab_TeamChange", function()
        local independent = net.ReadBool()
        SetAhabTeam(independent)
    end)

    net.Receive("TTT_Ahab_HarpoonThrown", function()
        local delay = net.ReadFloat()
        harpoonThrowTime = CurTime()
        harpoonRefillDuration = delay
        proximityProgress = 0
    end)

    net.Receive("TTT_Ahab_HarpoonProgress", function()
        proximityProgress = net.ReadFloat()
    end)

    ------------------
    -- REGISTRATION --
    ------------------

    ROLE.registeredhooks = {
        ["HUDPaint"] = Ahab_HUDPaint,
        ["Think"] = {
            ["Ahab_InvulnerableEmitter_Think"] = Ahab_InvulnerableEmitter_Think,
            ["Ahab_Radius_Think"] = Ahab_Radius_Think,
            ["Ahab_Highlight_Think"] = Ahab_Highlight_Think
        },
        ["TTTScoringSecondaryWins"] = Ahab_TTTScoringSecondaryWins,
        ["TTTTargetIDPlayerTargetIcon"] = Ahab_TTTTargetIDPlayerTargetIcon
    }
end

RegisterRole(ROLE)