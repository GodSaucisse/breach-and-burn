class_name Stat
## Names of every stat used by modifiers. Mult stats are percentages (0.15 = +15%),
## add stats are raw values (chances 0..1, damage, counts...).

# Weapon handling (mult)
const DAMAGE: StringName = &"damage"
const FIRE_RATE: StringName = &"fire_rate"
const RELOAD_SPEED: StringName = &"reload_speed"
const MAGAZINE: StringName = &"magazine"
const CRIT_DAMAGE: StringName = &"crit_damage"
const DAMAGE_VS_BURNING: StringName = &"damage_vs_burning"
const DAMAGE_VS_SHOCKED: StringName = &"damage_vs_shocked"
# Weapon behaviors (add)
const AMMO_SAVE: StringName = &"ammo_save"            # chance to not consume ammo
const LIFESTEAL: StringName = &"lifesteal"            # fraction of damage healed
const BURN_CHANCE: StringName = &"burn_chance"
const SHOCK_CHANCE: StringName = &"shock_chance"
const PIERCE: StringName = &"pierce"                  # extra enemies pierced
const RICOCHET: StringName = &"ricochet"              # bounces off walls
const EXPLODE_ON_KILL: StringName = &"explode_on_kill"  # explosion damage
const EXPLOSIVE_CRIT: StringName = &"explosive_crit"  # explosion damage on crit
const ENDMAG_RATE: StringName = &"endmag_rate"        # fire rate bonus when mag < 30%
# Legendary effects (add, value = strength)
const LEG_LAST_WORD: StringName = &"leg_last_word"
const LEG_STORM: StringName = &"leg_storm"
const LEG_DRAGON: StringName = &"leg_dragon"
const LEG_RAIL: StringName = &"leg_rail"
# Player (mult unless noted)
const MOVE_SPEED: StringName = &"move_speed"
const MAX_HEALTH: StringName = &"max_health"          # add
const MAX_ARMOR: StringName = &"max_armor"            # add
const DASH_COOLDOWN: StringName = &"dash_cooldown"    # mult (negative = faster)
const DASH_CHARGES: StringName = &"dash_charges"      # add
const REGEN: StringName = &"regen"                    # add, HP per second
const ARMOR_ON_KILL: StringName = &"armor_on_kill"    # add
const HEAL_ON_KILL: StringName = &"heal_on_kill"      # add
const BLADE_DASH: StringName = &"blade_dash"          # add, damage
const SHOCKWAVE_JUMP: StringName = &"shockwave_jump"  # add, damage
const MONEY_GAIN: StringName = &"money_gain"          # mult
const TACTICAL_CHARGES: StringName = &"tactical_charges"  # add
const ABILITY_COOLDOWN: StringName = &"ability_cooldown"  # mult (negative = faster)
const TACTICAL_ON_KILL: StringName = &"tactical_on_kill"  # add, chance to regain a tactical charge
const EXECUTE: StringName = &"execute"                # mult, damage vs enemies under 35% HP
const CLOSE_DAMAGE: StringName = &"close_damage"      # mult, damage within 8 m
const FAR_DAMAGE: StringName = &"far_damage"          # mult, damage beyond 25 m
const AIR_DAMAGE: StringName = &"air_damage"          # mult, damage while airborne
const BURN_DAMAGE: StringName = &"burn_damage"        # mult, burn damage over time
# Implants (add, 1 = active)
const SLOW_AIM: StringName = &"slow_aim"
const DASH_RELOAD: StringName = &"dash_reload"
const XRAY: StringName = &"xray"
const REVIVE: StringName = &"revive"                  # add, number of revives per run
const DASH_ON_KILL: StringName = &"dash_on_kill"      # add, kills refill a dash charge
const ARMOR_REGEN: StringName = &"armor_regen"        # add, armor per second out of combat
const DASH_CLOAK: StringName = &"dash_cloak"          # add, seconds of invisibility after a dash
const DASH_DAMAGE_BUFF: StringName = &"dash_damage_buff"  # mult, damage for 2 s after a dash
# Permanent upgrades (add)
const START_MONEY: StringName = &"start_money"
const REROLL_TOKENS: StringName = &"reroll_tokens"
const LUCK: StringName = &"luck"                      # shifts weapon rarity rolls
