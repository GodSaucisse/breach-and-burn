class_name AutoTurret
extends Node3D
## Sprocket's automatic turret: shoots the closest visible enemy for a limited time.
## Damage scales with the run's damage bonuses.

const DURATION: float = 16.0
const RANGE: float = 30.0
const FIRE_RATE: float = 6.0
const DAMAGE: float = 10.0
const COLOR: Color = Color(1.0, 0.8, 0.25)

var _t: float = 0.0
var _cd: float = 0.6
var _retarget: float = 0.0
var _target: Enemy
var _head: Node3D
var _muzzle: Node3D
var _lamp_mat: StandardMaterial3D


func _ready() -> void:
	var metal: StandardMaterial3D = Util.material(Color(0.32, 0.34, 0.36))
	var yellow: StandardMaterial3D = Util.material(Color(0.95, 0.7, 0.15))
	var dark: StandardMaterial3D = Util.material(Color(0.12, 0.12, 0.13))
	# Tripod
	for i: int in 3:
		var a: float = TAU * i / 3.0
		var leg: MeshInstance3D = Util.add_box_mesh(self, Vector3(0.08, 0.8, 0.08), Vector3(sin(a) * 0.35, 0.35, cos(a) * 0.35), dark)
		leg.rotation = Vector3(cos(a) * 0.5, 0, -sin(a) * 0.5)
	Util.add_box_mesh(self, Vector3(0.3, 0.35, 0.3), Vector3(0, 0.75, 0), metal)
	_head = Node3D.new()
	_head.position.y = 1.05
	add_child(_head)
	Util.add_box_mesh(_head, Vector3(0.45, 0.3, 0.55), Vector3.ZERO, yellow)
	Util.add_box_mesh(_head, Vector3(0.08, 0.08, 0.6), Vector3(0.1, 0.02, -0.5), dark)
	Util.add_box_mesh(_head, Vector3(0.08, 0.08, 0.6), Vector3(-0.1, 0.02, -0.5), dark)
	_lamp_mat = Util.material(Color(0.3, 1.0, 0.4), 3.0, true)
	Util.add_box_mesh(_head, Vector3(0.2, 0.06, 0.02), Vector3(0, 0.08, -0.28), _lamp_mat)
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0, 0.02, -0.82)
	_head.add_child(_muzzle)
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AudioManager.play_3d(&"weapon_draw", global_position, 2.0)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		scale = scale.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
		if _t >= DURATION + 0.4:
			queue_free()
		return
	# Blink in the last 2 seconds.
	_lamp_mat.albedo_color = Color(1.0, 0.3, 0.2) if (DURATION - _t < 2.0 and int(_t * 8.0) % 2 == 0) else Color(0.3, 1.0, 0.4)
	_retarget -= delta
	if _retarget <= 0.0 or not _valid(_target):
		_retarget = 0.3
		_target = _find_target()
	if _target == null:
		_head.rotate_y(delta * 0.8)
		return
	var aim: Vector3 = _aim_point(_target)
	var to: Vector3 = aim - _head.global_position
	var yaw: float = atan2(-to.x, -to.z) - global_rotation.y
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, 1.0 - exp(-14.0 * delta))
	_head.rotation.x = lerp_angle(_head.rotation.x, atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - exp(-14.0 * delta))
	_cd -= delta
	if _cd <= 0.0:
		_cd = 1.0 / FIRE_RATE
		_fire(aim)


func _fire(aim: Vector3) -> void:
	var from: Vector3 = _muzzle.global_position
	var dir: Vector3 = Util.spread_dir((aim - from).normalized(), 1.2)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + dir * RANGE, Layers.WORLD | Layers.ENEMY_HURTBOX)
	q.collide_with_areas = true
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = from + dir * RANGE
	if not hit.is_empty():
		end = hit["position"]
		var hb: Hurtbox = hit["collider"] as Hurtbox
		if hb != null and hb.enemy != null:
			var dmg: float = DAMAGE * (1.0 + RunManager.stats.get_mult(Stat.DAMAGE))
			Combat.damage_enemy(hb.enemy, dmg, self, end, false, COLOR)
		Fx.impact(end, hit.get("normal", Vector3.UP), COLOR)
	Fx.tracer(from, end, COLOR * 1.5)
	AudioManager.play_3d(&"shot_pistol", from, -10.0)


func _valid(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.state != Enemy.State.DEAD


func _aim_point(e: Enemy) -> Vector3:
	return e.global_position + Vector3.UP * e.height * 0.6


func _find_target() -> Enemy:
	var best: Enemy = null
	var best_d: float = RANGE
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var eye: Vector3 = global_position + Vector3.UP * 1.05
	for n: Node in get_tree().get_nodes_in_group("enemy"):
		var e: Enemy = n as Enemy
		if not _valid(e):
			continue
		var d: float = eye.distance_to(_aim_point(e))
		if d >= best_d:
			continue
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, _aim_point(e), Layers.WORLD)
		if space.intersect_ray(q).is_empty():
			best = e
			best_d = d
	return best
