class_name GroundMarker
extends Node3D
## Red circle on the ground announcing an incoming area attack (molotov, mortar, slam).
## The inner disc fills up until impact, then the marker frees itself.

var radius: float = 3.0
var duration: float = 1.0
var color: Color = Color(1.0, 0.15, 0.05)
var _t: float = 0.0
var _fill: MeshInstance3D
var _fill_mat: StandardMaterial3D


static func spawn(parent: Node, pos: Vector3, p_radius: float, p_duration: float) -> GroundMarker:
	var m: GroundMarker = GroundMarker.new()
	m.radius = p_radius
	m.duration = p_duration
	parent.add_child(m)
	m.global_position = pos + Vector3.UP * 0.06
	return m


func _ready() -> void:
	var ring: MeshInstance3D = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = radius - 0.15
	tm.outer_radius = radius
	tm.rings = 32
	ring.mesh = tm
	ring.scale = Vector3(1, 0.08, 1)
	ring.material_override = Util.material(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0), 0.0, true)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_fill = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.02
	_fill.mesh = cm
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill_mat.albedo_color = Color(color.r, color.g, color.b, 0.4)
	_fill.material_override = _fill_mat
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill.scale = Vector3(0.05, 1, 0.05)
	add_child(_fill)


func _process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / duration, 0.0, 1.0)
	_fill.scale = Vector3(k, 1.0, k)
	_fill_mat.albedo_color.a = 0.25 + 0.25 * k + 0.1 * sin(_t * 25.0)
	if _t >= duration:
		queue_free()
