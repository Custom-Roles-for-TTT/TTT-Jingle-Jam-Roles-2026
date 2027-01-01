AddCSLuaFile()

local ipairs = ipairs
local table = table
local util = util

local TableInsert = table.insert

if CLIENT then
    SWEP.PrintName          = "Grabber"
    SWEP.Slot               = 8

    SWEP.ViewModelFOV        = 10
end

SWEP.ViewModel              = "models/weapons/v_crowbar.mdl"
SWEP.WorldModel             = "models/weapons/w_crowbar.mdl"

SWEP.Base                   = "weapon_tttbase"
SWEP.Category               = WEAPON_CATEGORY_ROLE

SWEP.Spawnable              = false
SWEP.AutoSpawnable          = false
SWEP.HoldType               = "normal"
SWEP.Kind                   = WEAPON_ROLE

SWEP.DeploySpeed            = 4
SWEP.AllowDrop              = false
SWEP.NoSights               = true
SWEP.LimitedStock           = true
SWEP.AmmoEnt                = nil

SWEP.Primary.Delay          = 0.2
SWEP.Primary.Automatic      = false
SWEP.Primary.Cone           = 0
SWEP.Primary.Ammo           = nil
SWEP.Primary.ClipSize       = -1
SWEP.Primary.ClipMax        = -1
SWEP.Primary.DefaultClip    = -1
SWEP.Primary.Sound          = ""

SWEP.InLoadoutFor           = {ROLE_KANGAROO}
SWEP.InLoadoutForDefault    = {ROLE_KANGAROO}

SWEP.DeviceCooldownConVar = CreateConVar("ttt_kangaroo_eat_cooldown", "10", FCVAR_REPLICATED, "The amount of time (in seconds) between uses of the Kangaroo's Kangarooizer", 0, 60)

function SWEP:Initialize()
    if CLIENT then
        self:AddHUDHelp("roo_grabber_help_pri", "roo_grabber_help_sec", true)
    end
    return self.BaseClass.Initialize(self)
end

function SWEP:SetupDataTables()
    self:NetworkVar("Float", 0, "DeviceCooldownEnd")
    if SERVER then
        self:SetDeviceCooldownEnd(CurTime())
    end
end

function SWEP:OnDrop()
    self:Remove()
end

function SWEP:Deploy()
    if SERVER and IsValid(self:GetOwner()) then
        self:GetOwner():DrawViewModel(false)
    end

    if CLIENT then
        self.DeployTime = CurTime()
    end

    self:DrawShadow(false)

    return true
end

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)

    if CurTime() < self:GetDeviceCooldownEnd() then return end

    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    if not owner:IsActiveKangaroo() or owner:IsRoleAbilityDisabled() then return end
    if owner.TTTKangarooHeld then return end

    local spos = owner:GetShootPos()
    local sdest = spos + (owner:GetAimVector() * 70)
    local kmins = Vector(1,1,1) * -10
    local kmaxs = Vector(1,1,1) * 10

    local tr_main = util.TraceHull({start=spos, endpos=sdest, filter=owner, mask=MASK_SHOT_HULL, mins=kmins, maxs=kmaxs})
    local hitEnt = tr_main.Entity

    if SERVER and IsPlayer(hitEnt) then
        hitEnt:Spectate(OBS_MODE_CHASE)
        hitEnt:SpectateEntity(owner)
        hitEnt:DrawViewModel(false)
        hitEnt:DrawWorldModel(false)
        if IsValid(hitEnt.hat) then
            hitEnt.hat:SetNoDraw(true)
        end

        local sID64 = hitEnt:SteamID64()

        KANGAROO.playerWeapons[sID64] = {}

        for _, v in ipairs(hitEnt:GetWeapons()) do
            local class = WEPS.GetClass(v)
            TableInsert(KANGAROO.playerWeapons[sID64], {
                class = class,
                clip1 = v:Clip1(),
                clip2 = v:Clip2(),
                PAPUpgrade = v.PAPUpgrade
            })
            hitEnt:StripWeapon(class)
        end

        hitEnt:SetFOV(0, 0.2)

        hitEnt.TTTKangarooCredits = hitEnt:GetCredits()
        hitEnt.TTTKangarooEquipment = hitEnt.equipment_items
        hitEnt:SetProperty("TTTKangarooGrabbed", owner:SteamID64(), hitEnt)
        hitEnt:SetProperty("TTTKangarooGrabStart", CurTime(), hitEnt)
        hitEnt:QueueMessage(MSG_PRINTBOTH, "You have been grabbed by " .. owner:Nick() .. ", the " .. ROLE_STRINGS[ROLE_KANGAROO] .. "!")
        owner:SetProperty("TTTKangarooHeld", hitEnt:SteamID64(), owner)

        if self.PAPUpgrade then
            hitEnt:QueueMessage(MSG_PRINTBOTH, "The " .. ROLE_STRINGS[ROLE_KANGAROO] .. " has healed you to full health!")
            hitEnt:SetHealth(hitEnt:GetMaxHealth())
        end

        local cooldown = self.DeviceCooldownConVar:GetInt()
        if cooldown > 0 then
            self:SetDeviceCooldownEnd(CurTime() + cooldown)
        end
    end
end

function SWEP:SecondaryAttack()
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    self:SetNextSecondaryFire(CurTime() + self.Primary.Delay)

    local owner = self:GetOwner()
    if not IsValid(owner) then return end
    if not owner:IsActiveKangaroo() then return end

    if SERVER then
        local grabbed = player.GetBySteamID64(owner.TTTKangarooHeld)
        if not grabbed or not IsPlayer(grabbed) then return end

        owner:ReleaseKangarooPlayer(owner:Nick() .. " has dropped you.")
    end
end

function SWEP:DrawWorldModel(flags)
    return false
end

function SWEP:DrawWorldModelTranslucent(flags)
    return false
end

if CLIENT then
    local readyColor = Color(0, 255, 0, 155)
    function SWEP:DrawHUD()
        self.BaseClass.DrawHUD(self)

        local owner = self:GetOwner()
        if not IsValid(owner) then return end
        if owner.TTTKangarooHeld then return end

        local cooldown = self.DeviceCooldownConVar:GetInt()
        if cooldown == 0 then return end

        local x = ScrW() / 2.0
        local y = ScrH() / 2.0

        y = y + (y / 3)

        local w = 255

        local cooldownLeft = self:GetDeviceCooldownEnd() - CurTime()
        local progress = 1 - (cooldownLeft / cooldown)
        if cooldownLeft > -3 or (self.DeployTime and self.DeployTime > CurTime() - 3) then
            if progress > 1 then
                CRHUD:PaintProgressBar(x, y, w, readyColor, "READY TO GRAB", 1)
            else
                CRHUD:PaintProgressBar(x, y, w, Color(200 + math.sin(CurTime() * 32) * 50, 0, 0, 155), "TOO TIRED", progress)
            end
        end
    end
end
