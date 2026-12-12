AddCSLuaFile()

if CLIENT then
    SWEP.PrintName          = "Friend Cube"
    SWEP.Slot               = 8

    SWEP.DrawCrosshair      = false
    SWEP.ViewModelFlip      = false
end

SWEP.UseHands      = true
SWEP.ViewModel     = "models/linnaeus/weaps/v_tungsten.mdl"
SWEP.WorldModel    = "models/linnaeus/weaps/w_tungsten.mdl"
SWEP.HoldType      = "melee"

SWEP.Base          = "weapon_tttbase"
SWEP.Category      = WEAPON_CATEGORY_ROLE
SWEP.Kind          = WEAPON_ROLE

SWEP.InLoadoutFor  = {ROLE_TRAINER}

SWEP.AllowDrop     = false
SWEP.AutoSpawnable = false

function SWEP:PrimaryAttack()
    self:SetNextPrimaryFire(CurTime() + 3)
    self:SendWeaponAnim(ACT_VM_THROW)

    if not SERVER then return end

    local ent = ents.Create("ttt_trn_friendcube")
    if not IsValid(ent) then return end

    local owner = self:GetOwner()
    if not IsPlayer(owner) then return end

    local fwd = owner:EyeAngles():Forward()
    ent:SetPos(owner:GetShootPos() + fwd * 20)
    ent:SetAngles(owner:EyeAngles())
    ent:SetPhysicsAttacker(owner)
    ent:SetThrower(owner)
    ent:Spawn()

    local phys = ent:GetPhysicsObject()
    if IsValid(phys) then
        phys:SetVelocity(owner:GetAimVector() * 1200)
    end

    owner:EmitSound("weapons/slam/throw.wav")
end

function SWEP:CanSecondaryAttack()
    return false
end

function SWEP:Reload()
    return false
end

function SWEP:OnRemove()
    if CLIENT and IsValid(self:GetOwner()) and self:GetOwner() == LocalPlayer() and self:GetOwner():Alive() then
        RunConsoleCommand("lastinv")
    end
end

function SWEP:OnDrop()
    self:Remove()
end