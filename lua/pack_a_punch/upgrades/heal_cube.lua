local UPGRADE = {}
UPGRADE.id = "heal_cube"
UPGRADE.class = "weapon_trn_friendcube"
UPGRADE.name = "Heal Cube"
UPGRADE.desc = "Heals and re-arms your Friend after each battle"

function UPGRADE:Apply(SWEP)
    -- Do nothing, the logic is handled elsewhere
end

TTTPAP:Register(UPGRADE)