class_name RoomData
extends Resource
## Layout + encounter of one room.
## Local space: floor at y=0, entrance wall at z=0, the room extends toward -Z, doors centered on x=0.

enum Kind { START, COMBAT, MERCHANT, BOSS }

@export var id: StringName = &""
@export var kind: Kind = Kind.COMBAT
## Extra covers, each kept with 50% chance by the sector generator (decor variants).
@export var optional_covers: Array[AABB] = []
## Width (x) and depth (z) in meters.
@export var size: Vector2 = Vector2(24, 28)
@export var wall_height: float = 7.0
@export var has_entrance: bool = true
@export var floor_color: Color = Color(0.62, 0.52, 0.4)
@export var wall_color: Color = Color(0.78, 0.64, 0.46)
@export var cover_color: Color = Color(0.55, 0.42, 0.3)
## Covers/platforms. AABB position = min corner in room local space.
@export var covers: Array[AABB] = []
@export var spawn_points: Array[Vector3] = []
## Each wave is a comma-separated list of enemy ids, e.g. "thug,thug,rifleman".
@export var waves: Array[String] = []
## Enemy id of the boss (empty = normal room).
@export var boss_id: StringName = &""
@export var boss_spawn: Vector3 = Vector3.ZERO
## WeaponData resources placed at `pickup_points`.
@export var weapon_pickups: Array[Resource] = []
@export var pickup_points: Array[Vector3] = []
## Translation key of a hint text shown on the back wall.
@export var hint_key: String = ""
