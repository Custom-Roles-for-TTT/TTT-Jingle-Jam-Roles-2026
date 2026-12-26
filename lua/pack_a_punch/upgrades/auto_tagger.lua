local UPGRADE = {}
UPGRADE.id = "auto_tagger"
UPGRADE.class = "weapon_cyz_tranqgun"
UPGRADE.name = "Auto-Tagger"
UPGRADE.desc = "Automatically tags players when they are shot instead of knocking them unconscious"
UPGRADE.firerateMult = 10

function UPGRADE:Apply(SWEP)
    -- Do nothing, the logic is handled elsewhere
end

TTTPAP:Register(UPGRADE)