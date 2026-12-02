class_name Door
extends StaticBody3D
## Sliding door that sinks into the floor. Red light = locked, green = open.

const WIDTH: float = 4.0
const HEIGHT: float = 4.0

var is_open: bool = false
var _closed_y: float = 0.0
var _light_mat: StandardMaterial3D
var _tween: Tween


func _ready() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDTH, HEIGHT, 0.5)
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	Util.add_box_mesh(self, Vector3(WIDTH, HEIGHT, 0.5), Vector3.ZERO, Util.grid_material(Color(0.32, 0.3, 0.3)))
	_light_mat = StandardMaterial3D.new()
	_light_mat.emission_enabled = true
	_light_mat.emission_energy_multiplier = 3.0
	for z: float in [0.26, -0.26]:
		Util.add_box_mesh(self, Vector3(WIDTH * 0.8, 0.15, 0.04), Vector3(0, 0.6, z), _light_mat)
	_closed_y = position.y
	_set_color(false)


func open(instant: bool = false) -> void:
	_move(true, instant)


func close(instant: bool = false) -> void:
	_move(false, instant)


func _move(opening: bool, instant: bool) -> void:
	if is_open == opening and not instant:
		return
	is_open = opening
	_set_color(opening)
	var target_y: float = _closed_y - HEIGHT - 0.1 if opening else _closed_y
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if instant:
		position.y = target_y
		return
	AudioManager.play_3d(&"door", global_position, -2.0)
	_tween = create_tween()
	_tween.tween_property(self, "position:y", target_y, 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)


func _set_color(open_state: bool) -> void:
	var c: Color = Color(0.2, 1.0, 0.3) if open_state else Color(1.0, 0.2, 0.1)
	_light_mat.albedo_color = c
	_light_mat.emission = c
