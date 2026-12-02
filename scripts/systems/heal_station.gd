class_name HealStation
extends Node3D
## Patch's healing station: a pad on the ground that heals (then repairs armor)
## while the player stands in it.

const DURATION: float = 9.0
const RADIUS: float = 3.2
const HEAL_PER_SEC: float = 14.0
const ARMOR_PER_SEC: float = 8.0

var player: Player
var _t: float = 0.0
var _zone_mat: StandardMaterial3D
var _cross: Node3D
var _light: OmniLight3D


func _ready() -> void:
	var base: StandardMaterial3D = Util.material(Color(0.85, 0.88, 0.9))
	var green: StandardMaterial3D = Util.material(Color(0.3, 1.0, 0.45), 2.5, true)
	# Pad
	var pad: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.5
	cyl.bottom_radius = 0.6
	cyl.height = 0.18
	pad.mesh = cyl
	pad.material_override = base
	pad.position.y = 0.09
	add_child(pad)
	# Floating cross
	_cross = Node3D.new()
	_cross.position.y = 1.2
	add_child(_cross)
	Util.add_box_mesh(_cross, Vector3(0.5, 0.15, 0.15), Vector3.ZERO, green)
	Util.add_box_mesh(_cross, Vector3(0.15, 0.5, 0.15), Vector3.ZERO, green)
	# Healing zone
	_zone_mat = Util.material(Color(0.3, 1.0, 0.45, 0.18), 1.0, true)
	_zone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_zone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var zone: MeshInstance3D = MeshInstance3D.new()
	var zc: CylinderMesh = CylinderMesh.new()
	zc.top_radius = RADIUS
	zc.bottom_radius = RADIUS
	zc.height = 0.05
	zc.cap_bottom = false
	zone.mesh = zc
	zone.material_override = _zone_mat
	zone.position.y = 0.04
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(zone)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.3, 1.0, 0.45)
	_light.light_energy = 1.5
	_light.omni_range = RADIUS + 1.0
	_light.position.y = 1.0
	add_child(_light)
	scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(&"pickup", global_position, 0.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_cross.rotate_y(delta * 2.0)
	_cross.position.y = 1.2 + sin(_t * 3.0) * 0.1
	_zone_mat.albedo_color.a = 0.15 + 0.06 * sin(_t * 6.0)
	if DURATION - _t < 1.5:
		_zone_mat.albedo_color.a *= 0.5 + 0.5 * float(int(_t * 10.0) % 2)
	if player != null and is_instance_valid(player) and not player.health.is_dead:
		if Util.flat(player.global_position - global_position).length() < RADIUS and absf(player.global_position.y - global_position.y) < 2.5:
			if player.health.health < player.health.max_health:
				player.health.heal(HEAL_PER_SEC * delta)
			else:
				player.health.add_armor(ARMOR_PER_SEC * delta)
	if _t >= DURATION:
		queue_free()
