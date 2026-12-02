class_name EnemyData
extends Resource
## Static definition of an enemy type.

enum Behavior { RANGED, CHARGER, BOSS }

@export var id: StringName = &""
## Translation key of the enemy name.
@export var display_name: String = ""
@export var behavior: Behavior = Behavior.RANGED
## Optional custom controller script (must extend Enemy). Uses Enemy if empty.
@export var controller: Script

@export_group("Stats")
@export var max_health: float = 80.0
@export var move_speed: float = 4.0
@export var scale_factor: float = 1.0

@export_group("Attack")
@export var preferred_distance: float = 10.0
@export var attack_range: float = 20.0
@export var damage: float = 8.0
@export var pellets: int = 1
@export var projectile_speed: float = 30.0
@export var burst_count: int = 1
@export var burst_interval: float = 0.12
@export var attack_cooldown: float = 1.5
## Telegraph time before an attack (glow, sound, laser).
@export var windup_time: float = 0.5
@export var spread_deg: float = 2.0
@export var has_laser: bool = false

@export_group("Charge")
@export var charge_speed: float = 16.0
@export var charge_duration: float = 1.0
@export var charge_range: float = 16.0
@export var melee_damage: float = 25.0

@export_group("Loot")
@export var loot_chance: float = 0.35
## Run money dropped on death.
@export var money: int = 6
## Cost in the wave budget of the sector generator.
@export var threat: int = 1

@export_group("Visual")
## Optional custom model scene. Procedural capsule body if empty.
@export var model_scene: PackedScene
@export var body_color: Color = Color(0.45, 0.4, 0.3)
@export var accent_color: Color = Color(1.0, 0.25, 0.1)
