AddCSLuaFile()

local hook = hook
local player = player
local timer = timer
local util = util

local PlayerIterator = player.Iterator

if CLIENT then
    SWEP.PrintName          = "Detonator"
    SWEP.Slot               = 8

    SWEP.ViewModelFOV       = 60
    SWEP.DrawCrosshair      = false
    SWEP.ViewModelFlip      = false
else
    util.AddNetworkString("TTT_DetonatorDetonated")
end

SWEP.ViewModel              = "models/weapons/c_slam.mdl"
SWEP.WorldModel             = "models/weapons/w_slam.mdl"
SWEP.Weight                 = 2

SWEP.Base                   = "weapon_tttbase"
SWEP.Category               = WEAPON_CATEGORY_ROLE

SWEP.Spawnable              = false
SWEP.AutoSpawnable          = false
SWEP.HoldType               = "slam"
SWEP.Kind                   = WEAPON_ROLE

SWEP.DeploySpeed            = 4
SWEP.AllowDrop              = false
SWEP.NoSights               = true
SWEP.UseHands               = true
SWEP.LimitedStock           = true
SWEP.AmmoEnt                = nil

SWEP.Primary.Delay          = 1
SWEP.Primary.Automatic      = false
SWEP.Primary.Cone           = 0
SWEP.Primary.Ammo           = nil
SWEP.Primary.ClipSize       = -1
SWEP.Primary.ClipMax        = -1
SWEP.Primary.DefaultClip    = -1
SWEP.Primary.Sound          = ""

SWEP.Secondary.Delay        = 1
SWEP.Secondary.Automatic    = false
SWEP.Secondary.Cone         = 0
SWEP.Secondary.Ammo         = nil
SWEP.Secondary.ClipSize     = -1
SWEP.Secondary.ClipMax      = -1
SWEP.Secondary.DefaultClip  = -1
SWEP.Secondary.Sound        = ""

SWEP.InLoadoutFor           = {ROLE_DETONATOR}
SWEP.InLoadoutForDefault    = {ROLE_DETONATOR}

local detonator_early_detonate = GetConVar("ttt_detonator_early_detonate")
local detonator_detonate_on_death = CreateConVar("ttt_detonator_detonate_on_death", "0", FCVAR_REPLICATED, "Whether to allow the detonator to enable automatic triggering of their detonator on death", 0, 1)
local detonator_detonate_on_death_timer = CreateConVar("ttt_detonator_detonate_on_death_timer", "0", FCVAR_REPLICATED, "How long after the detonator's death to trigger their detonator. Set to 0 to trigger instantly", 0, 180)
local detonator_detonate_on_death_notify = CreateConVar("ttt_detonator_detonate_on_death_notify", "1", FCVAR_REPLICATED, "Whether to notify other players that the detonator's detonator is going to be triggered", 0, 1)

local function NotifyEveryone(message)
    for _, v in PlayerIterator() do
        v:QueueMessage(MSG_PRINTBOTH, message)
    end
end

function SWEP:Initialize()
    self:SendWeaponAnim(ACT_SLAM_DETONATOR_DRAW)
    if CLIENT then
        local secondary_name = "detonator_help_sec"
        if detonator_detonate_on_death:GetBool() then
            secondary_name = secondary_name .. "_ondeath"
        end
        self:AddHUDHelp("detonator_help_pri", secondary_name, true)
    elseif detonator_detonate_on_death:GetBool() then
        hook.Add("PlayerDeath", "Detonator_Trigger_PlayerDeath_" .. self:EntIndex(), function(ply, infl, att)
            if not IsValid(self) then return end
            -- Don't run this if it hasn't been activated
            if not self:GetOnDeath() then return end

            if not IsPlayer(ply) then return end
            -- We only care if an detonator has been killed and this detonator has been dropped (no owner)
            if not ply:IsDetonator() or IsValid(self:GetOwner()) then return end
            if ply:IsRoleAbilityDisabled() then return end

            -- Don't detonate if all players don't have bombs planted unless early detonation is enabled
            if not detonator_early_detonate:GetBool() and not ply:GetNWBool("TTTDetonatorPlantComplete", false) then
                ply:QueueMessage(MSG_PRINTBOTH, "Not all players have had bombs planted on them so your detonator does not trigger")
                return
            end

            local death_notify = detonator_detonate_on_death_notify:GetBool()
            local death_timer = detonator_detonate_on_death_timer:GetInt()
            if death_timer > 0 then
                if death_notify then
                    NotifyEveryone(string.Capitalize(ROLE_STRINGS_EXT[ROLE_DETONATOR]) .. "'s detonator activated on their death! You have " .. death_timer .. " seconds to find and de-activate it!")
                end
                timer.Create("TTTDetonatorAutomaticTrigger_" .. self:EntIndex(), death_timer, 1, function()
                    if death_notify then
                        NotifyEveryone("The " .. ROLE_STRINGS[ROLE_DETONATOR] .. "'s detonator was not deactivated in time and has triggered!")
                    end
                    self:Trigger(self.OrigOwner or ply, not death_notify)
                end)
            else
                if death_notify then
                    NotifyEveryone(string.Capitalize(ROLE_STRINGS_EXT[ROLE_DETONATOR]) .. "'s detonator triggered on their death!")
                end
                self:Trigger(self.OrigOwner or ply, not death_notify)
            end
        end)
    end
    return self.BaseClass.Initialize(self)
end

function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "OnDeath")
end

function SWEP:PreDrop()
    -- Save the original owner so we can use it in case someone else accidentally triggers the detonation
    self.OrigOwner = self:GetOwner()
    return self.BaseClass.PreDrop(self)
end

function SWEP:OnDrop()
    -- If detonate-on-death is enabled with a delay and it has been activated on this weapon, let the weapon drop
    -- so another player can pick it up and try to stop it
    if detonator_detonate_on_death:GetBool() and detonator_detonate_on_death_timer:GetInt() > 0 and self:GetOnDeath() then
        return
    end

    self:Remove()
end

function SWEP:OnRemove()
    timer.Remove("TTTDetonatorAutomaticTrigger_" .. self:EntIndex())
    self.OrigOwner = nil
end

function SWEP:Deploy()
    self:SendWeaponAnim(ACT_SLAM_DETONATOR_DRAW)
    return true
end

function SWEP:Trigger(owner, notify)
    if CLIENT then return end

    local detonateCount = 0
    for _, p in PlayerIterator() do
        -- Explode the detonator and all players with bombs
        if p ~= owner and p:GetNWInt("TTTDetonatorPlantStage", DETONATOR_UNPLANTED) ~= DETONATOR_PLANTED then continue end

        detonateCount = detonateCount + 1

        local pos = nil
        if p:Alive() then
            pos = p:GetPos()
        else
            local body = p.server_ragdoll or p:GetRagdollEntity()
            if IsValid(body) then
                pos = body:GetPos()
                body:Remove()
            end
        end

        if pos ~= nil then
            local explode
            if self.PAPUpgrade then
                explode = ents.Create("ttt_rmgrenade_proj")
            end

            if not IsValid(explode) then
                explode = ents.Create("env_explosion")
            end

            explode:SetPos(pos)
            explode:SetOwner(owner)
            explode:Spawn()

            if explode:GetClass() == "env_explosion" then
                explode:SetKeyValue("iMagnitude", "230")
                explode:Fire("Explode", 0, 0)
                explode:EmitSound("ambient/explosions/explode_4.wav", 400, 400)
            else
                explode:SetThrower(owner)
                explode:SetDetonateExact()
            end
        end

        if notify and p ~= owner then
            p:QueueMessage(MSG_PRINTBOTH, "You have been detonated by the " .. ROLE_STRINGS[ROLE_DETONATOR] .. "!")
        end

        -- Remove the notification delay timer since the message above already tells them the same thing
        timer.Remove("TTTDetonatorNotifyDelay_" .. p:SteamID64())
    end

    -- Log the event
    net.Start("TTT_DetonatorDetonated")
    net.Broadcast()

    -- Make sure this player still exists in case this was called after a delay
    if IsPlayer(owner) then
        local message = "You have exploded " .. detonateCount .. " player(s)!"
        if detonateCount == 0 then
            message = "No players had bombs planted on them so your detonator just fizzles out"
        end
        owner:QueueMessage(MSG_PRINTBOTH, message)

        -- Set the owner as "complete" so we stop dousing players
        owner:SetNWBool("TTTDetonatorPlantComplete", true)
        owner:SetNWString("TTTDetonatorPlantTarget", "")
        owner:SetNWFloat("TTTDetonatorPlantStartTime", -1)
    end

    self:Remove()
end

function SWEP:PrimaryAttack()
    if self:GetNextPrimaryFire() > CurTime() then return end
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)

    if GetRoundState() ~= ROUND_ACTIVE then return end

    local owner = self:GetOwner()
    if not IsPlayer(owner) then return end

    if owner:IsRoleAbilityDisabled() then return end

    -- Don't detonate if all players aren't planted unless early detonation is enabled
    if not detonator_early_detonate:GetBool() and not owner:GetNWBool("TTTDetonatorPlantComplete", false) then
        if not owner:IsDetonator() then
            self:SendWeaponAnim(ACT_SLAM_DETONATOR_DETONATE)
            self:Remove()
        elseif SERVER then
            owner:QueueMessage(MSG_PRINTBOTH, "Not all players have had bombs planted on them yet")
        end
        return
    end

    self:SendWeaponAnim(ACT_SLAM_DETONATOR_DETONATE)
    -- Use the original owner if there is one because that can only be the detonator this weapon was given to
    -- at the start of the round and can only be set if the weapon was dropped which can only happen
    -- when that detonator was killed
    self:Trigger(self.OrigOwner or owner, true)
end

function SWEP:SecondaryAttack()
    if CLIENT then return end
    if not detonator_detonate_on_death:GetBool() then return end

    if self:GetNextSecondaryFire() > CurTime() then return end
    self:SetNextSecondaryFire(CurTime() + self.Secondary.Delay)

    if GetRoundState() ~= ROUND_ACTIVE then return end

    local owner = self:GetOwner()
    if not IsPlayer(owner) then return end

    if owner:IsRoleAbilityDisabled() then return end

    if timer.Exists("TTTDetonatorAutomaticTrigger_" .. self:EntIndex()) then
        self:SetOnDeath(false)
        if detonator_detonate_on_death_notify:GetBool() then
            NotifyEveryone(owner:Nick() .. " has de-activated the " .. ROLE_STRINGS[ROLE_DETONATOR] .. "'s detonator!")
        end
        self:Remove()
    elseif owner:IsDetonator() then
        self:SetOnDeath(not self:GetOnDeath())
    end
end

function SWEP:DryFire() return false end