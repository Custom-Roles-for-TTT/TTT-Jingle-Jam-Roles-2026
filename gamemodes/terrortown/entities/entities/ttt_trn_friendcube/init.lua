AddCSLuaFile("cl_init.lua")
AddCSLuaFile("shared.lua")

include("shared.lua")

ENT.DidCollide = false

function ENT:Initialize()
    self:SetModel("models/linnaeus/tungsten_cube.mdl")
    self:PhysicsInit(SOLID_VPHYSICS)
    self:SetMoveType(MOVETYPE_VPHYSICS)
    self:SetSolid(SOLID_VPHYSICS)
    self:SetMaterial("materials/models/linnaeus/tungsten/tungstencube.vmt")

    local phys = self:GetPhysicsObject()
    if IsValid(phys) then
        phys:Wake()
        phys:SetMass(20)
    end
end

function ENT:PhysicsCollide(data, collider)
    if not self.DidCollide and data.DeltaTime >= 0.15 and data.Speed >= 250 then
        local thrower = self:GetThrower()
        if IsPlayer(thrower) then
            local ent = data.HitEntity
            if IsPlayer(ent) and ent ~= thrower then
                self.DidCollide = true
                self:EmitSound("phx/hmetal" .. math.random(1, 3) .. ".wav")

                if thrower:TrainerHasFriend() then
                    local pos = self:GetPos()
                    pos = FindRespawnLocation(pos) or pos

                    -- Angles to make the player face the target
                    local ang = self:GetPos() - pos
                    thrower:TrainerBattle(ent, pos, ang)
                else
                    thrower:TrainerCapture(ent)
                end
            end
        end
    end

    self:Remove()
end