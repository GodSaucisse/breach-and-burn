class_name LobbedProjectile
extends Node3D
## Projectile thrown in an arc (molotov, mortar shell). Lands exactly at `target`
## after `flight_time`, where a GroundMarker already shows the impact zone.

signal landed(pos: Vector3)

var start: Vector3
var target: Vector3
var flight_time: float = 1.0
var arc_height: float = 4.0
var color: Color = Color(1.0, 0.5, 0.1)
var size: float = 0.15
var _t: float = 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	_mesh.mesh = sm
	_mesh.material_override = Util.material(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0), 0.0, true)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 3.0
	add_child(light)
	global_position = start


func _process(delta: float) -> void:
	_t += delta
	var k: float = clampf(_t / flight_time, 0.0, 1.0)
	var p: Vector3 = start.lerp(target, k)
	p.y += sin(k * PI) * arc_height
	global_position = p
	_mesh.rotation.x += delta * 12.0
	if k >= 1.0:
		landed.emit(target)
		queue_free()
