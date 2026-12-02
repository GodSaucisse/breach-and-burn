class_name EnemyProjectile
extends Node3D
## Slow, visible, dodgeable enemy bullet. Moves with ray sweeps (no tunneling). Pooled by Fx.

const LIFETIME: float = 4.0

var velocity: Vector3 = Vector3.ZERO
var damage: float = 0.0
var source: Node3D
var _life: float = 0.0
var _active: bool = false
var _mesh: MeshInstance3D

static var _shared_mesh: SphereMesh
static var _shared_mat: StandardMaterial3D


func _ready() -> void:
	if _shared_mesh == null:
		_shared_mesh = SphereMesh.new()
		_shared_mesh.radius = 0.1
		_shared_mesh.height = 0.2
		_shared_mesh.radial_segments = 8
		_shared_mesh.rings = 4
		_shared_mat = StandardMaterial3D.new()
		_shared_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_mat.albedo_color = Color(2.2, 0.9, 0.25)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _shared_mesh
	_mesh.material_override = _shared_mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh.scale = Vector3(1.0, 1.0, 3.0)
	add_child(_mesh)
	deactivate()


var explode_radius: float = 0.0
static var _mats: Dictionary = {}


func fire(pos: Vector3, vel: Vector3, dmg: float, src: Node3D, radius: float = 0.0, color: Color = Color(2.2, 0.9, 0.25)) -> void:
	explode_radius = radius
	if not _mats.has(color):
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		_mats[color] = m
	_mesh.material_override = _mats[color]
	_mesh.scale = Vector3(2.0, 2.0, 4.0) if radius > 0.0 else Vector3(1.0, 1.0, 3.0)
	global_position = pos
	velocity = vel
	damage = dmg
	source = src
	_life = LIFETIME
	_active = true
	visible = true
	if vel.length() > 0.01:
		var up: Vector3 = Vector3.UP if absf(vel.normalized().y) < 0.99 else Vector3.RIGHT
		global_basis = Basis.looking_at(vel, up)


func deactivate() -> void:
	_active = false
	visible = false


func _physics_process(delta: float) -> void:
	if not _active:
		return
	_life -= delta
	if _life <= 0.0:
		deactivate()
		return
	var from: Vector3 = global_position
	var to: Vector3 = from + velocity * delta
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.PLAYER | Layers.SHIELD)
	if is_instance_valid(source) and source is CollisionObject3D:
		q.exclude = [(source as CollisionObject3D).get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col is Player:
			var src: Node3D = source if is_instance_valid(source) else null
			(col as Player).take_damage(DamageInfo.make(damage, src, from))
		Fx.impact(hit["position"], hit["normal"], Color(1.0, 0.6, 0.2))
		if explode_radius > 0.0:
			_explode(hit["position"])
		deactivate()
		return
	global_position = to


## Rockets: area damage around the impact point.
func _explode(pos: Vector3) -> void:
	Fx.explosion(pos, explode_radius, Color(1.0, 0.5, 0.15), 0.25)
	AudioManager.play_3d(&"explosion", pos, -2.0)
	var p: Player = get_tree().get_first_node_in_group("player") as Player
	if p != null and p.global_position.distance_to(pos) < explode_radius + 0.5:
		var src: Node3D = source if is_instance_valid(source) else null
		p.take_damage(DamageInfo.make(damage * 0.7, src, pos))
