class_name OperatorData
extends Resource
## Playable operator: starting weapon, stats, special ability (Q / RB), personality.

enum Ability { SUPER_FRAG, SHIELD, CLOAK, RECON, HEAL_STATION, TURRET }

@export var id: StringName = &""
## Code name (Torch, Bulldozer...) and translation keys.
@export var codename: String = ""
@export var role: String = ""
@export var description: String = ""
@export var ability_name: String = ""
@export var ability_description: String = ""
@export var start_weapon: WeaponData
@export var max_health: float = 100.0
@export var max_armor: float = 50.0
@export var speed_mult: float = 1.0
@export var ability: Ability = Ability.SUPER_FRAG
@export var ability_cooldown: float = 18.0
## Always-on bonus of the operator: {stat: Vector2(add, mult)} + its translation key.
@export var passive_stats: Dictionary = {}
@export var passive_description: String = ""
## Helix Data needed at the Recruiter (0 = available from the start).
@export var unlock_cost: int = 0
@export var color: Color = Color(1.0, 0.5, 0.15)
## Translation keys of short voice lines (kill, reload, ability).
@export var line_ability: String = ""
@export var line_kill: String = ""
@export var line_start: String = ""
