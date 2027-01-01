local UPGRADE = {}
UPGRADE.id = "healing_pouch"
UPGRADE.class = "weapon_roo_grabber"
UPGRADE.name = "Healing Pouch"
UPGRADE.desc = "Automatically heals a player when they are placed in your pouch"

function UPGRADE:Apply(SWEP)
    -- Do nothing, the logic is handled elsewhere
end

TTTPAP:Register(UPGRADE)