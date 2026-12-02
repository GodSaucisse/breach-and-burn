class_name WeaponData
extends Resource
## Static definition of a weapon. New weapons = new .tres files, no code needed.

enum FireMode { SEMI, AUTO }

@export var id: StringName = &""
## Translation key of the weapon name.
@export var display_name: String = ""
## Helix Data needed at the Armourer to find it in runs (0 = available from the start).
@export var unlock_cost: int = 0


func is_available() -> bool:
	if unlock_cost <= 0:
		return true
	var sm: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("SaveManager")
	return sm != null and bool(sm.call("is_unlocked", id, unlock_cost))

@export_group("Firing")
@export var fire_mode: FireMode = FireMode.AUTO
@export var damage: float = 20.0
@export var pellets: int = 1
## Shots per second.
@export var fire_rate: float = 10.0
@export var max_range: float = 150.0
@export var crit_multiplier: float = 2.0
## Distance where damage starts to fall off, down to `falloff_min` at `max_range`.
@export var falloff_start: float = 30.0
@export var falloff_min: float = 0.5

@export_group("Ammo")
@export var magazine_size: int = 30
@export var reserve_ammo: int = 180
@export var infinite_reserve: bool = false
@export var reload_time: float = 1.6

@export_group("Accuracy")
## Spread cone in degrees.
@export var spread_hip: float = 2.5
@export var spread_aim: float = 0.3
@export var spread_move_add: float = 1.5
@export var spread_per_shot: float = 0.4
@export var spread_max_bloom: float = 3.0
@export var spread_recovery: float = 8.0

@export_group("Recoil")
## Degrees of camera kick per shot.
@export var recoil_pitch: float = 1.0
@export var recoil_yaw: float = 0.4
@export var recoil_recovery: float = 8.0
@export var kick_back: float = 0.06
@export var shake: float = 0.05

@export_group("Aim")
@export var aim_zoom: float = 1.3
@export var aim_time: float = 0.15
@export var has_scope: bool = false

@export_group("Legendary")
## Unique name/effect when this weapon rolls Legendary (translation keys).
@export var legendary_name: String = ""
@export var legendary_description: String = ""
## {stat: Vector2(add, mult)} granted by the legendary effect.
@export var legendary_stats: Dictionary = {}

@export_group("Visual")
## Optional custom model scene (must contain a "Muzzle" Node3D). Procedural if empty.
@export var view_model: PackedScene
@export var body_size: Vector3 = Vector3(0.07, 0.12, 0.5)
@export var body_color: Color = Color(0.25, 0.25, 0.28)
@export var accent_color: Color = Color(1.0, 0.5, 0.1)
@export var view_offset: Vector3 = Vector3(0.2, -0.2, -0.42)
@export var tracer_color: Color = Color(1.0, 0.8, 0.4)
@export var sound: StringName = &"shot_rifle"
@export var draw_time: float = 0.35
