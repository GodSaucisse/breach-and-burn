class_name DeployableShield
extends StaticBody3D
## Bulldozer's deployable energy shield: blocks enemy projectiles (not the player's shots,
## not movement) for a few seconds.

var duration: float = 8.0
var _t: float = 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	collision_layer = Layers.SHIELD
	collision_mask = 0
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(3.2, 2.4, 0.3)
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.2
	add_child(col)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.4, 0.75, 1.6, 0.35)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh: MeshInstance3D = Util.add_box_mesh(self, Vector3(3.2, 2.4, 0.08), Vector3(0, 1.2, 0), _mat)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Emitter base
	Util.add_box_mesh(self, Vector3(3.3, 0.2, 0.4), Vector3(0, 0.1, 0), Util.material(Color(0.25, 0.3, 0.38)))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.4, 0.7, 1.0)
	light.light_energy = 1.2
	light.omni_range = 4.0
	light.position.y = 1.2
	add_child(light)
	scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(&"zap", global_position + Vector3.UP, 0.0)


func _process(delta: float) -> void:
	_t += delta
	_mat.albedo_color.a = 0.3 + 0.08 * sin(_t * 8.0)
	# Flicker during the last second as a warning.
	if duration - _t < 1.0:
		_mat.albedo_color.a *= 0.5 + 0.5 * float(int(_t * 12.0) % 2)
	if _t >= duration:
		queue_free()
