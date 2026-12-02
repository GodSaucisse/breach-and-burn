class_name FireZone
extends Node3D
## Burning area left by an incendiary grenade: ignites enemies standing in it.

var radius: float = 4.5
var dps: float = 14.0
var duration: float = 5.0
## Hostile zones (molotovs) burn the player instead of enemies.
var hostile: bool = false
var _tick: float = 0.0
var _disc: MeshInstance3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_disc = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.05
	_disc.mesh = cm
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(2.0, 0.6, 0.1, 0.45)
	_disc.material_override = _mat
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disc.position.y = 0.05
	add_child(_disc)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.1)
	light.light_energy = 2.0
	light.omni_range = radius * 1.5
	light.position.y = 1.0
	add_child(light)


func _process(delta: float) -> void:
	duration -= delta
	_mat.albedo_color.a = clampf(duration, 0.0, 1.0) * (0.35 + 0.1 * sin(Time.get_ticks_msec() * 0.02))
	if duration <= 0.0:
		queue_free()
		return
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	if hostile:
		var p: Player = get_tree().get_first_node_in_group("player") as Player
		if p != null and Util.flat(p.global_position - global_position).length() < radius and p.global_position.y - global_position.y < 1.5:
			p.take_damage(DamageInfo.make(dps * 0.5, null, global_position))
		return
	for n: Node in get_tree().get_nodes_in_group("enemy"):
		var e: Enemy = n as Enemy
		if e.state != Enemy.State.DEAD and Util.flat(e.global_position - global_position).length() < radius + e.radius:
			e.status.ignite(dps, 2.0)
