local halo = halo
local hook = hook
local math = math
local net = net
local player = player
local table = table
local timer = timer
local util = util

local AddHook = hook.Add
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

ROLE.shop = {}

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
    }
}

-- Use the first harpoon class that the server actually has
local defaultHarpoonClasses = {"ttt_m9k_harpoon", "weapon_ttt_hwapoon"}
local harpoonClass = nil

for _, v in pairs(defaultHarpoonClasses) do
    if util.WeaponForClass(v) ~= nil then
        harpoonClass = v
        break
    end
end

local function GetHarpoonClass()
    if harpoonClass then return harpoonClass end

    for _, v in pairs(defaultHarpoonClasses) do
        if util.WeaponForClass(v) ~= nil or weapons.GetStored(v) ~= nil then
            harpoonClass = v
            return harpoonClass
        end
    end

    return nil
end

ROLE.selectionpredicate = function()
    for _, v in pairs(defaultHarpoonClasses) do
        if util.WeaponForClass(v) ~= nil then
            return true
        end
    end

    return false
end

local function IsWorkingAhab(ply)
    return ply:IsActiveAhab() and ply:GetNWBool("AhabActive", false) and not ply:IsRoleAbilityDisabled()
end

-- Shared convars
local ahab_initial_harpoon_delay = CreateConVar("ttt_ahab_initial_harpoon_delay", "30", FCVAR_REPLICATED, "Delay in seconds after activating before Ahab gets their first harpoon (immune to all damage during this time)", 0, 120)
local ahab_harpoon_refill_proximity = CreateConVar("ttt_ahab_harpoon_refill_proximity", "0", FCVAR_REPLICATED, "Whether Ahab gets harpoons by staying near their target instead of a timer after throwing", 0, 1)
local ahab_harpoon_refill_delay = CreateConVar("ttt_ahab_harpoon_refill_delay", "30", FCVAR_REPLICATED, "Seconds required for a new harpoon (either after throwing or near target)", 1, 120)
local ahab_activation_damage_threshold = CreateConVar("ttt_ahab_activation_damage_threshold", "50", FCVAR_REPLICATED, "Percentage of max health another player must deal to activate Ahab", 1, 100)
local ahab_heal_on_activate = CreateConVar("ttt_ahab_heal_on_activate", "1", FCVAR_REPLICATED, "Whether to heal Ahab to full health upon activation", 0, 1)
local ahab_prevent_instadeath = CreateConVar("ttt_ahab_prevent_instadeath", "1", FCVAR_REPLICATED, "Whether to leave unactivated Ahab on 1 HP instead of dying to one-hit damage", 0, 1)
local ahab_target_suicide_success = CreateConVar("ttt_ahab_target_suicide_success", "1", FCVAR_REPLICATED, "Whether Ahab's target killing themselves counts as Ahab succeeding", 0, 1)
local ahab_kill_on_fail = CreateConVar("ttt_ahab_kill_on_fail", "1", FCVAR_REPLICATED, "Whether Ahab dies if they fail to kill their target", 0, 1)
local ahab_kill_on_success = CreateConVar("ttt_ahab_kill_on_success", "1", FCVAR_REPLICATED, "Whether Ahab dies upon successfully killing their target", 0, 1)
local ahab_harpoon_refill_radius = CreateConVar("ttt_ahab_harpoon_refill_radius", "10", FCVAR_REPLICATED, "Distance (in meters) Ahab must be within of their target to get a harpoon", 1, 500)

function SetAhabTeam(isIndependent)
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

    local function GiveAhabHarpoon(ply)
        if not IsWorkingAhab(ply) then return end

        local class = GetHarpoonClass()
        if not class then return end

        if not ply:HasWeapon(class) then
            ply:Give(class)
        end

        ply:SelectWeapon(class)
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
        ply.harpoonTimerRunning = false

        ahabProximityTime[sid64] = nil
        ahabLastProgressSent[sid64] = nil
        SendHarpoonProgress(ply, 0)
    end

    local function StartHarpoonRefillTimer(ply, isFirstHarpoon)
        if not IsWorkingAhab(ply) then return end

        local sid64 = ply:SteamID64()
        ahabProximityTime[sid64] = 0
        SendHarpoonProgress(ply, 0)

        if ahab_harpoon_refill_proximity:GetBool() and not isFirstHarpoon then
            return
        end

        if ply.harpoonTimerRunning then return end

        local delay = isFirstHarpoon and ahab_initial_harpoon_delay:GetInt() or ahab_harpoon_refill_delay:GetInt()
        timer.Create("AhabHarpoonRefill_" .. sid64, delay, 1, function()
            if IsWorkingAhab(ply) then
                GiveAhabHarpoon(ply)
            end

            ply.harpoonTimerRunning = false
        end)

        net.Start("TTT_Ahab_HarpoonThrown")
            net.WriteFloat(delay)
        net.Send(ply)
        ply.harpoonTimerRunning = true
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

        for _, wep in ipairs(ply:GetWeapons()) do
            ply:StripWeapon(wep:GetClass())
        end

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

        if class == "weapon_ttt_hwapoon" or
            class == "ttt_m9k_harpoon" or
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

    local function Ahab_PlayerDroppedWeapon(ply, wep)
        timer.Simple(0, function()
            if IsValid(wep) then wep:Remove() end
            StartHarpoonRefillTimer(ply)
        end)
    end

    local function Ahab_KeyPress(ply, key)
        if key == IN_ATTACK2 then
            if IsWorkingAhab(ply) then
                return
            elseif ply:IsAhab() then
                local target = nil
                for _, t in player.Iterator() do
                    if t ~= ply then target = t end
                end

                ActivateAhab(ply, target)
            end
        end

        if not IsWorkingAhab(ply) then return end

        if key == IN_ATTACK then
            StartHarpoonRefillTimer(ply)
        end
    end

    -----------
    -- DEATH --
    -----------

    local function AhabSuccess(ahab, target, msg)
        if not IsPlayer(ahab) then return end
        ClearAhabTimers(ahab)
        ahab:SetNWBool("AhabSuccess", true)
        ahab:QueueMessage(MSG_PRINTBOTH, msg)

        if ahab_kill_on_success:GetBool() and ahab:Alive() and not ahab:IsSpec() then
            ahab:Kill()
            ahab:QueueMessage(MSG_PRINTBOTH, "Yer hunt is complete, and ye can rest at last...")
        end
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
        ahabDamageTaken = {}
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

    ROLE.registeredhooks = {
        ["PlayerDeath"] = Ahab_PlayerDeath,
        ["PlayerDisconnected"] = Ahab_PlayerDisconnected,
        ["EntityTakeDamage"] = Ahab_EntityTakeDamage,
        ["Think"] = Ahab_Think,
        ["TTTCheckForWin"] = Ahab_TTTCheckForWin,
        ["TTTPrintResultMessage"] = Ahab_TTTPrintResultMessage,
        ["TTTWinCheckBlocks"] = Ahab_TTTWinCheckBlocks,
        ["PlayerDroppedWeapon"] = Ahab_PlayerDroppedWeapon,
        ["KeyPress"] = Ahab_KeyPress,
        ["PlayerCanPickupWeapon"] = Ahab_PlayerCanPickupWeapon,
        ["PrepareRound"] = Ahab_PrepareRound
    }
end

if CLIENT then
    local harpoonThrowTime = 0
    local harpoonRefillDuration = 0
    local proximityProgress = 0
    local ahabTargetPlayer = nil

    local function GetAhabTarget(client)
        local targetSID = client:GetNWString("AhabTarget", "")
        if not targetSID or #targetSID == 0 then return nil end

        for _, ply in PlayerIterator() do
            if IsValid(ply) and ply:Alive() and not ply:IsSpec() and ply:SteamID64() == targetSID then
                return ply
            end
        end

        return nil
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

    local function Ahab_OnSpawnMenuOpen()
        local client = LocalPlayer()
        if not IsValid(client) or not client:IsRoleActive() then return end

        local wep = client:GetActiveWeapon()
        if IsValid(wep) and wep:GetClass() == harpoonClass then
            return false
        end
    end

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

    AddHook("PreDrawHalos", "Ahab_PreDrawHalos", function()
        local client = LocalPlayer()
        if not client:IsRoleActive() then return end

        local target = GetAhabTarget(client)
        if not IsValid(target) then return end

        halo.Add({target}, COLOR_WHITE, 1, 1, 1, true, true)
    end)

    -------------------------------
    -- INVULNERABILITY PARTICLES --
    -------------------------------

    local function ShouldEmit(ahabPly)
        local client = LocalPlayer()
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
        local client = LocalPlayer()
        if not IsValid(client) or not IsPlayer(client) then return end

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
            local html = ROLE_STRINGS[ROLE_AHAB] .. " starts on the <span style='color: rgb(" .. jesterColor.r .. ", " .. jesterColor.g .. ", " .. jesterColor.b .. ")'>Jester team</span>."
            html = html .. "<span style='display: block; margin-top: 10px;'>Once another player deals enough damage to them, they become an <span style='color: rgb(" .. indepColor.r .. ", " .. indepColor.g .. ", " .. indepColor.b .. ")'>Independent</span> who must hunt their attacker down with harpoons.</span>"
            return html
        end
    end)

    net.Receive("TTT_Ahab_TeamChange", function()
        local independent = net.ReadBool()
        SetAhabTeam(independent)
    end)

    ROLE.registeredhooks = {
        ["TTTEventFinishIconText"] = Ahab_TTTEventFinishIconText,
        ["TTTEventFinishText"] = Ahab_TTTEventFinishText,
        ["TTTScoringWinTitle"] = Ahab_TTTScoringWinTitle,
        ["TTTTargetIDPlayerTargetIcon"] = Ahab_TTTTargetIDPlayerTargetIcon,
        ["OnSpawnMenuOpen"] = Ahab_OnSpawnMenuOpen,
        ["HUDPaint"] = Ahab_HUDPaint,
        ["TTTScoringSecondaryWins"] = Ahab_TTTScoringSecondaryWins,
        ["Think"] = {
            ["Ahab_InvulnerableEmitter_Think"] = Ahab_InvulnerableEmitter_Think,
            ["Ahab_Radius_Think"] = Ahab_Radius_Think
        }
    }

    net.Receive("TTT_Ahab_HarpoonThrown", function()
        local delay = net.ReadFloat()
        harpoonThrowTime = CurTime()
        harpoonRefillDuration = delay
        proximityProgress = 0
    end)

    net.Receive("TTT_Ahab_HarpoonProgress", function()
        proximityProgress = net.ReadFloat()
    end)
end

RegisterRole(ROLE)