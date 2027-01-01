# _Custom Roles for TTT_ Roles Pack for Jingle Jam 2026
A pack of [Custom Roles for TTT](https://github.com/Custom-Roles-for-TTT/TTT-Custom-Roles) roles created based on the generous donations of our community members in support of [Jingle Jam 2026](https://www.jinglejam.co.uk/).

# Roles

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/agi/tab_agi.png) Agitator
_Suggested by_: matt.who\
The Agitator is a special traitor who can force other places who they are near to fire their weapon periodically.
\
\
**ConVars**
```cpp
ttt_agitator_enabled             0   // Whether or not an Agitator should spawn
ttt_agitator_spawn_weight        1   // The weight assigned to spawning an Agitator
ttt_agitator_min_players         0   // The minimum number of players required to spawn an Agitator
ttt_agitator_starting_health     100 // The amount of health an Agitator starts with
ttt_agitator_max_health          100 // The maximum amount of health an Agitator can have
ttt_agitator_shoot_cooldown      30  // How long (in seconds) after a player's shooting is triggered before it can be triggered again
ttt_agitator_shoot_radius        6   // This distance (in meters) the Agitator has to be within to trigger another player to shoot
ttt_agitator_shoot_time          3   // How long (in seconds) a player should shoot for when triggered
ttt_agitator_credits_starting    2   // The number of credits a Agitator should start with
ttt_agitator_shop_sync           0   // Whether Agitators should have all weapons that vanilla Traitors have in their weapon shop
ttt_agitator_shop_random_percent 0   // The percent chance that a weapon in the shop will not be shown for the Agitator
ttt_agitator_shop_random_enabled 0   // Whether shop randomization should run for the Agitator
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/ahb/tab_ahb.png) Ahab
_Suggested by_: Turbo Man\
Ahab is a jester role that, once damaged beyond a given threshold, becomes an independent who must hunt down and kill the player that damaged them. Ahab can only use harpoons, which they are given either on a timer or by spending long enough in close proximity to their target.

By default, this role supports the [Traitor Harpoon ("ttt_m9k_harpoon")](https://steamcommunity.com/sharedfiles/filedetails/?id=456189236) and [Jenssons Hwapoon ("weapon_ttt_hwapoon")](https://steamcommunity.com/sharedfiles/filedetails/?id=1625876886) harpoons. You can specify another weapon for Ahab to be given with the `ttt_ahab_harpoon_weaponid <weapon_id_here>` console command.
\
\
**ConVars**
```cpp
ttt_ahab_enabled                     0   // Whether or not Ahab should spawn
ttt_ahab_spawn_weight                1   // The weight assigned to spawning Ahab
ttt_ahab_min_players                 0   // The minimum number of players required to spawn Ahab
ttt_ahab_starting_health             100 // The amount of health Ahab starts with
ttt_ahab_max_health                  100 // The maximum amount of health Ahab can have
ttt_ahab_initial_harpoon_delay       30  // Delay (seconds) after activating before Ahab gets their first harpoon (immune to all damage during this time)
ttt_ahab_harpoon_refill_proximity    0   // Whether Ahab gets harpoons by staying near their target instead of a timer after throwing
ttt_ahab_harpoon_refill_delay        30  // Timer length or time in proximity to target (seconds) before Ahab is given a new harpoon
ttt_ahab_activation_damage_threshold 50  // Percentage of Ahab's max health at which they will activate
ttt_ahab_heal_on_activate            1   // Whether to heal Ahab to full health upon activation
ttt_ahab_prevent_instadeath          1   // Whether to leave an unactivated Ahab on 1 HP instead of dying to one-hit damage
ttt_ahab_target_suicide_success      1   // Whether Ahab's target killing themselves counts as Ahab succeeding
ttt_ahab_kill_on_fail                1   // Whether Ahab dies if they fail to kill their target
ttt_ahab_kill_on_success             1   // Whether Ahab dies upon successfully killing their target
ttt_ahab_harpoon_refill_radius       10  // Distance (meters) Ahab must be within of their target to get a harpoon
ttt_ahab_harpoon_weaponid            ""  // Id of the harpoon weapon to give to Ahab
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/amn/tab_amn.png) Amnesiac
_Contributed By_: Nick\
The Amnesiac is a special innocent role that has an unknown randomly generated ability that is slowly revealed over time.
\
\
**ConVars**
```cpp
ttt_amnesiac_enabled                     0   // Whether or not an Amnesiac should spawn
ttt_amnesiac_spawn_weight                1   // The weight assigned to spawning an Amnesiac
ttt_amnesiac_min_players                 0   // The minimum number of players required to spawn an Amnesiac
ttt_amnesiac_starting_health             100 // The amount of health an Amnesiac starts with
ttt_amnesiac_max_health                  100 // The maximum amount of health an Amnesiac can have
ttt_amnesiac_ability_reveal_time         300 // How long it takes (in seconds) for the Amnesiac's ability to be fully revealed to them
ttt_amnesiac_ability_success_sound       1   // Whether a sound plays for the player whose Amnesiac ability successfully runs
ttt_amnesiac_show_status_effects         1   // Whether particles and sounds play for buffs and debuffs from Amnesiac abilities
ttt_amnesiac_airborne_enabled            1   // Whether the "While you are in the air" trigger is enabled
ttt_amnesiac_attack_enabled              1   // Whether the "When you attack" trigger is enabled
ttt_amnesiac_beinglookedat_enabled       1   // Whether the "While another player is looking at you" trigger is enabled
ttt_amnesiac_close_enabled               1   // Whether the "When you get close to another player" trigger is enabled
ttt_amnesiac_crouch_enabled              1   // Whether the "When you crouch" trigger is enabled
ttt_amnesiac_crouching_enabled           1   // Whether the "While you are crouching" trigger is enabled
ttt_amnesiac_dealdamage_enabled          1   // Whether the "When you damage another player" trigger is enabled
ttt_amnesiac_death_enabled               1   // Whether the "When you die" trigger is enabled
ttt_amnesiac_emptyclip_enabled           1   // Whether the "When you empty a clip" trigger is enabled
ttt_amnesiac_fullhealth_enabled          1   // Whether the "When you are at full health" trigger is enabled
ttt_amnesiac_jump_enabled                1   // Whether the "When you jump" trigger is enabled
ttt_amnesiac_lookat_enabled              1   // Whether the "When you look at another player" trigger is enabled
ttt_amnesiac_lookedat_enabled            1   // Whether the "When another player looks at you" trigger is enabled
ttt_amnesiac_lookingat_enabled           1   // Whether the "While you are looking at another player" trigger is enabled
ttt_amnesiac_lowhealth_enabled           1   // Whether the "When you are at or below 25% health" trigger is enabled
ttt_amnesiac_outofammo_enabled           1   // Whether the "When you run out of ammo" trigger is enabled
ttt_amnesiac_reload_enabled              1   // Whether the "When you reload" trigger is enabled
ttt_amnesiac_searchbody_enabled          1   // Whether the "When you search a body" trigger is enabled
ttt_amnesiac_sprint_enabled              1   // Whether the "When you sprint" trigger is enabled
ttt_amnesiac_sprinting_enabled           1   // Whether the "While you are sprinting" trigger is enabled
ttt_amnesiac_standingstill_enabled       1   // Whether the "While you are standing still for more than 5 seconds" trigger is enabled
ttt_amnesiac_standstill_enabled          1   // Whether the "When you stand still for 5 seconds" trigger is enabled
ttt_amnesiac_stayingclose_enabled        1   // Whether the "While you are close to another player" trigger is enabled
ttt_amnesiac_takedamage_enabled          1   // Whether the "When you take damage" trigger is enabled
ttt_amnesiac_throwgrenade_enabled        1   // Whether the "When you throw a grenade" trigger is enabled
ttt_amnesiac_weaponswitch_enabled        1   // Whether the "When you switch weapons" trigger is enabled
ttt_amnesiac_blind_enabled               1   // Whether the "Blind" effect is enabled
ttt_amnesiac_damage_enabled              1   // Whether the "Damage" effect is enabled
ttt_amnesiac_damageboost_enabled         1   // Whether the "Damage boost (Instant)" effect is enabled
ttt_amnesiac_damageboosting_enabled      1   // Whether the "Damage boost (Ongoing)" effect is enabled
ttt_amnesiac_damageresist_enabled        1   // Whether the "Resist boost (Instant)" effect is enabled
ttt_amnesiac_damageresisting_enabled     1   // Whether the "Resist boost (Ongoing)" effect is enabled
ttt_amnesiac_damagevulnerable_enabled    1   // Whether the "Resist debuff (Instant)" effect is enabled
ttt_amnesiac_damagevulnerableing_enabled 1   // Whether the "Resist debuff (Ongoing)" effect is enabled
ttt_amnesiac_damageweaken_enabled        1   // Whether the "Damage debuff (Instant)" effect is enabled
ttt_amnesiac_damageweakening_enabled     1   // Whether the "Damage debuff (Ongoing)" effect is enabled
ttt_amnesiac_disablerole_enabled         1   // Whether the "Disable role ability (Instant)" effect is enabled
ttt_amnesiac_disableshop_enabled         1   // Whether the "Disable shop (Instant)" effect is enabled
ttt_amnesiac_disablingrole_enabled       1   // Whether the "Disable role ability (Ongoing)" effect is enabled
ttt_amnesiac_disablingshop_enabled       1   // Whether the "Disable shop (Ongoing)" effect is enabled
ttt_amnesiac_drainclip_enabled           1   // Whether the "Empty clip" effect is enabled
ttt_amnesiac_dropweapon_enabled          1   // Whether the "Drop weapon" effect is enabled
ttt_amnesiac_fast_enabled                1   // Whether the "Speed boost (Instant)" effect is enabled
ttt_amnesiac_fasting_enabled             1   // Whether the "Speed boost (Ongoing)" effect is enabled
ttt_amnesiac_fling_enabled               1   // Whether the "Fling" effect is enabled
ttt_amnesiac_freeze_enabled              1   // Whether the "Freeze" effect is enabled
ttt_amnesiac_fullammo_enabled            1   // Whether the "Full ammo" effect is enabled
ttt_amnesiac_ghost_enabled               1   // Whether the "Ghost (Instant)" effect is enabled
ttt_amnesiac_ghosting_enabled            1   // Whether the "Ghost (Ongoing)" effect is enabled
ttt_amnesiac_heal_enabled                1   // Whether the "Heal" effect is enabled
ttt_amnesiac_ignite_enabled              1   // Whether the "Ignite" effect is enabled
ttt_amnesiac_invulnerable_enabled        1   // Whether the "Invulnerability" effect is enabled
ttt_amnesiac_packapunch_enabled          1   // Whether the "Pack-a-Punch" effect is enabled
ttt_amnesiac_poison_enabled              1   // Whether the "Poison" effect is enabled
ttt_amnesiac_ragdoll_enabled             1   // Whether the "Ragdoll" effect is enabled
ttt_amnesiac_regenerate_enabled          1   // Whether the "Regenerate" effect is enabled
ttt_amnesiac_respawn_enabled             1   // Whether the "Respawn" effect is enabled
ttt_amnesiac_shopitem_enabled            1   // Whether the "Free shop item" effect is enabled
ttt_amnesiac_slow_enabled                1   // Whether the "Speed debuff (Instant)" effect is enabled
ttt_amnesiac_slowing_enabled             1   // Whether the "Speed debuff (Ongoing)" effect is enabled
ttt_amnesiac_swap_enabled                1   // Whether the "Swap positions" effect is enabled
ttt_amnesiac_unlimitedammo_enabled       1   // Whether the "Unlimited ammo" effect is enabled
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/clg/tab_clg.png) Changeling
_Suggested by_: Spaaz\
The Changeling is a special innocent role can choose a player whose role is unknown and become that role after a short delay. If they die before the delay finishes, however, their role remains unchanged.
\
\
**ConVars**
```cpp
ttt_changeling_enabled         0   // Whether or not a Changeling should spawn
ttt_changeling_spawn_weight    1   // The weight assigned to spawning a Changeling
ttt_changeling_min_players     0   // The minimum number of players required to spawn a Changeling
ttt_changeling_starting_health 100 // The amount of health a Changeling starts with
ttt_changeling_max_health      100 // The maximum amount of health a Changeling can have
ttt_changeling_change_time     60  // How long (in seconds) before a Changeling changes to their target's role
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/cyz/tab_cyz.png) Cryptozoologist
_Suggested by_: .lanka\
The Cryptozoologist is an independent role that can use their Tranquilizer Dart Gun to temporarily knock other players unconscious. Once they are unconscious, the Cryptozoologist then tags the player for further research. If they tag all other players (or their corpses) before the round ends, they win!
\
\
**ConVars**
```cpp
ttt_cryptozoologist_enabled           0   // Whether or not a Cryptozoologist should spawn
ttt_cryptozoologist_spawn_weight      1   // The weight assigned to spawning a Cryptozoologist
ttt_cryptozoologist_min_players       0   // The minimum number of players required to spawn a Cryptozoologist
ttt_cryptozoologist_starting_health   100 // The amount of health a Cryptozoologist starts with
ttt_cryptozoologist_max_health        100 // The maximum amount of health a Cryptozoologist can have
ttt_cryptozoologist_tag_time          3   // How long (in seconds) the Cryptozoologist needs to concentrate to tag a player
ttt_cryptozoologist_can_see_jesters   0   // Whether jesters are revealed (via head icons, color/icon on the scoreboard, etc.) to Cryptozoologists
ttt_cryptozoologist_update_scoreboard 0   // Whether Cryptozoologists show dead players as missing in action
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/dnr/tab_dnr.png) Detonator
_Suggested By_: Sparth\
The Detonator is an special traitor role that has the ability to plant bombs on other players. Once all players have a bomb planted on them, the Detonator can sacrifice themselves to blow up all the planted bombs.
\
\
**ConVars**
```cpp
ttt_detonator_enabled                     0   // Whether or not an Detonator should spawn
ttt_detonator_spawn_weight                1   // The weight assigned to spawning an Detonator
ttt_detonator_min_players                 0   // The minimum number of players required to spawn an Detonator
ttt_detonator_starting_health             100 // The amount of health an Detonator starts with
ttt_detonator_max_health                  100 // The maximum amount of health an Detonator can have
ttt_detectives_search_only_detonatorplant 0   // Whether only detectives can see information about whether a corpse had a bomb planted on it by a Detonator and when. Once a detective searches a body, this information will be available to all players. Ignored when "ttt_detectives_search_only" is enabled.
ttt_detonator_beep_delay                  5   // How often (in seconds) someone who has a bomb planted on them should beep
ttt_detonator_detonate_on_death           0   // Whether to allow the Detonator to enable automatic triggering of their detonator on death
ttt_detonator_detonate_on_death_notify    1   // Whether to notify other players that the Detonator's detonator is going to be triggered
ttt_detonator_detonate_on_death_timer     0   // How long after the Detonator's death to trigger their detonator. Set to 0 to trigger instantly
ttt_detonator_early_detonate              0   // Whether to allow the Detonator to use their detonator without planting a bomb on everyone first
ttt_detonator_plant_cooldown              3   // The amount of time (in seconds) the Detonator's bomb planting goes on cooldown for after they lose their target
ttt_detonator_plant_corpses               1   // Whether the Detonator can plant bombs on corpses of dead players
ttt_detonator_plant_distance              250 // The maximum distance away the bomb planting target can be
ttt_detonator_plant_float_time            3   // The amount of time (in seconds) it takes for the Detonator to lose their target after getting out of range
ttt_detonator_plant_notify_delay_max      30  // The maximum delay before a player is notified they've had a bomb planted on them
ttt_detonator_plant_notify_delay_min      10  // The minimum delay before a player is notified they've had a bomb planted on them
ttt_detonator_plant_require_los           1   // Whether the Detonator requires line of sight with their target in order to plant a bomb on them
ttt_detonator_plant_time                  8   // The amount of time (in seconds) the Detonator takes to plant a bomb on someone
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/hfd/tab_hfd.png) Feuders (Hatfield / McCoy)
_Suggested By_: Corvatile\
The Feuders are independent roles that are stuck in the middle of a generational feud. The each want the other to die, but can't seem to do it themselves. When a player kills their feud rival, they join the team of that player and can give out weapons from their stash.
\
\
**ConVars**
```cpp
ttt_feuders_enabled          0   // Whether or not the Feuders should spawn
ttt_feuders_spawn_chance     0.1 // The chance that the feuders will spawn
ttt_feuders_min_players      0   // The minimum number of players required to spawn the Feuders
ttt_feuders_limited_loot     0   // Whether players can only open a single Feuder crate per round
ttt_feuder_set_crate_owner   0   // Whether crates given by the feuder should be owned by them for the purposes of roles that react to the original weapon buyer (e.g the beggar)
ttt_hatfield_starting_health 100 // The amount of health a Hatfield starts with
ttt_hatfield_max_health      100 // The maximum amount of health a Hatfield can have
ttt_mccoy_starting_health    100 // The amount of health a McCoy starts with
ttt_mccoy_max_health         100 // The maximum amount of health a McCoy can have
```

## ![Jekyll Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/jek/tab_jek.png) Jekyll / ![Hyde Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/hyd/tab_hyd.png) Hyde
_Suggested by_: BoboMcGraw\
Dr. Jekyll is a special innocent role who accidentally created their special traitor counterpart, Mr. Hyde when an experiment went wrong. Now Dr. Jekyll and Mr. Hyde constantly fight for control while also trying to provide help to whichever is their current team.
\
\
**ConVars**
```cpp
ttt_jekyll_enabled           0   // Whether or not Dr. Jekyll should spawn
ttt_jekyll_spawn_weight      1   // The weight assigned to spawning Dr. Jekyll
ttt_jekyll_min_players       0   // The minimum number of players required to spawn Dr. Jekyll
ttt_jekyll_starting_health   100 // The amount of health Dr. Jekyll starts with
ttt_jekyll_max_health        100 // The maximum amount of health Dr. Jekyll can have
ttt_jekyll_credits_starting  2   // The number of credits Dr. Jekyll (and therefore Mr. Hyde) should start with
ttt_jekyll_change_time       60  // How long (in seconds) before Dr. Jekyll changes to Mr. Hyde
ttt_hyde_change_time         0   // How long (in seconds) before Mr. Hyde changes back to Dr. Jekyll. 0 = use the value of "ttt_jekyll_change_time"
ttt_hyde_shop_sync           0   // Whether Mr. Hyde should have all weapons that vanilla Traitors have in their weapon shop
ttt_hyde_shop_random_percent 0   // The percent chance that a weapon in the shop will not be shown for Mr. Hyde
ttt_hyde_shop_random_enabled 0   // Whether shop randomization should run for Mr. Hyde
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/roo/tab_roo.png) Kangaroo
_Suggested by_: CamelChip\
The Kangaroo is a special detective role that can protect another player by grabbing them and placing them in their pouch.\
The Kangaroo can let their held player out at any time, and the held player can choose to leave after being in the pouch for some time.
\
\
**ConVars**
```cpp
ttt_kangaroo_enabled             0   // Whether or not a Kangaroo should spawn
ttt_kangaroo_spawn_weight        1   // The weight assigned to spawning a Kangaroo
ttt_kangaroo_min_players         0   // The minimum number of players required to spawn a Kangaroo
ttt_kangaroo_starting_health     100 // The amount of health a Kangaroo starts with
ttt_kangaroo_max_health          100 // The maximum amount of health a Kangaroo can have
ttt_kangaroo_credits_starting    1   // The number of credits a Kangaroo should start with
ttt_kangaroo_jump_bonus          40  // The amount of extra jump power a Kangaroo should have
ttt_kangaroo_melee_damage_bonus  1   // Damage bonus that the Kangaroo has when using melee weapons (e.g. 0.5 = 50% extra damage)
ttt_kangaroo_melee_push_bonus    395 // The amount of extra melee push power a Kangaroo should have
ttt_kangaroo_release_time        15  // The amount of time (in seconds) before a Kangaroo's held player can release themselves
ttt_kangaroo_shop_sync           0   // Whether Kangaroos should have all weapons that vanilla Detectives have in their weapon shop
ttt_kangaroo_shop_random_percent 0   // The percent chance that a weapon in the shop will not be shown for the Kangaroo
ttt_kangaroo_shop_random_enabled 0   // Whether shop randomization should run for the Kangaroo
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/mil/tab_mil.png) Milkman
_Suggested by_: MarioXHK\
The Milkman is a special detective role that only has a tenuous link to the innocent team. When times are tough and they see that loss is inevitable, they will automatically jump teams and become a special traitor instead.
\
\
**ConVars**
```cpp
ttt_milkman_enabled             0   // Whether or not a Milkman should spawn
ttt_milkman_spawn_weight        1   // The weight assigned to spawning a Milkman
ttt_milkman_min_players         0   // The minimum number of players required to spawn a Milkman
ttt_milkman_starting_health     100 // The amount of health a Milkman starts with
ttt_milkman_max_health          100 // The maximum amount of health a Milkman can have
ttt_milkman_credits_starting    1   // The number of credits a Milkman should start with
ttt_milkman_shop_sync           0   // Whether Milkmen should have all weapons that vanilla Detectives have in their weapon shop
ttt_milkman_shop_random_percent 0   // The percent chance that a weapon in the shop will not be shown for the Milkman
ttt_milkman_shop_random_enabled 0   // Whether shop randomization should run for the Milkman
```

## ![Role Icon](/gamemodes/terrortown/content/materials/vgui/ttt/roles/trn/tab_trn.png) Trainer
_Suggested by_: ZenLOSER\
The Trainer is a jester role that can capture a Friend with their Friend Cube and then *encourage* them to battle on the Trainer's behalf. If the Friend wins their battle, the Trainer gets a secondary win for the round. However, if the Friend is killed, so is the Trainer.
\
\
**ConVars**
```cpp
ttt_trainer_enabled         0   // Whether or not a Trainer should spawn
ttt_trainer_spawn_weight    1   // The weight assigned to spawning a Trainer
ttt_trainer_min_players     0   // The minimum number of players required to spawn a Trainer
ttt_trainer_starting_health 100 // The amount of health a Trainer starts with
ttt_trainer_max_health      100 // The maximum amount of health a Trainer can have
ttt_trainer_battle_time     30  // How long (in seconds) a battle should last at maximum. 0 = no maximum
ttt_trainer_damage_scale    1.5 // The damage scale for a Trainer's Friend when attacking their assigned target
```

# Special Thanks
- [Game icons](https://game-icons.net/) for most of the role icons
- [Fahrul Saputra](https://www.flaticon.com/authors/fahrul-saputra) for the [Detonator](https://www.flaticon.com/free-icon/detonator_12565083) icon used by the Detonator's body search icon
- [GFXSounds.com](https://gfxsounds.com) for:
    - The Trainer's Friend summon and return sounds:
        - [Arcane summoning magic spell](https://gfxsounds.com/sound-effect/arcane-summoning-magic-spell/) by [Mark Shwedow](https://gfxsounds.com/blog/mark-shwedow/)
- [Linnaeus](https://steamcommunity.com/id/BORDRES) for the [Throwable Tungsten Cube](https://steamcommunity.com/sharedfiles/filedetails/?id=3637760560) used by the Trainer's Friend Cube and the Trainers role icon
