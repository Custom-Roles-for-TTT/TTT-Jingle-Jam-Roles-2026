local UPGRADE = {}
UPGRADE.id = "rmb_detonator"
UPGRADE.class = "weapon_dnr_detonator"
UPGRADE.name = "RMB Detonator"
UPGRADE.desc = "Drops active RMBs at everyone's feet instead of explosions"

function UPGRADE:Apply(SWEP)
    -- Do nothing, the logic is handled elsewhere
end

function UPGRADE:Condition()
    return util.IsValidModel("models/jenssons/props/redmatter.mdl")
end

TTTPAP:Register(UPGRADE)