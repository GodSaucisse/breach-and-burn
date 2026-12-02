class_name ReconDrone
extends Node3D
## Hawk's recon drone: hovers above the player and marks every enemy in the room
## (visible through walls, +20% damage taken, see Combat) for a few seconds.

const DURATION: float = 9.0

var player: Player
var _t: float = 0.0
var _scan: float = 0.0
var _rotors: Array[Node3D] = []
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


func _ready() -> void:
	var body: StandardMaterial3D = Util.material(Color(0.22, 0.28, 0.35))
	var accent: StandardMaterial3D = Util.material(Color(0.3, 0.8, 1.0), 2.5, true)
	Util.add_box_mesh(self, Vector3(0.5, 0.14, 0.5), Vector3.ZERO, body)
	Util.add_box_mesh(self, Vector3(0.18, 0.08, 0.06), Vector3(0, -0.06, -0.27), accent)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.4, 0.4]:
			Util.add_box_mesh(self, Vector3(0.08, 0.04, 0.08), Vector3(x, 0.05, z), body)
			var rotor: Node3D = Node3D.new()
			rotor.position = Vector3(x, 0.1, z)
			add_child(rotor)
			Util.add_box_mesh(rotor, Vector3(0.42, 0.01, 0.05), Vector3.ZERO, Util.material(Color(0.1, 0.1, 0.1)))
			_rotors.append(rotor)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.3, 0.8, 1.0)
	light.light_energy = 0.8
	light.omni_range = 3.0
	add_child(light)
	# Expanding scan ring (top level so it stays flat on the ground).
	_ring_mat = Util.material(Color(0.3, 0.85, 1.0, 0.5), 2.0, true)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.95
	torus.outer_radius = 1.0
	_ring.mesh = torus
	_ring.material_override = _ring_mat
	_ring.top_level = true
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	AudioManager.play(&"spawn", -4.0)


func _physics_process(delta: float) -> void:
	_t += delta
	for r: Node3D in _rotors:
		r.rotate_y(delta * 40.0)
	if player != null and is_instance_valid(player):
		var target: Vector3 = player.global_position + Vector3.UP * 3.2 + player.global_basis.x * 0.8
		global_position = global_position.lerp(target, 1.0 - exp(-4.0 * delta))
	position.y += sin(_t * 3.0) * 0.003
	# Pulse every second: marks every enemy currently alive.
	_scan -= delta
	if _scan <= 0.0 and _t < DURATION:
		_scan = 1.0
		for n: Node in get_tree().get_nodes_in_group("enemy"):
			var e: Enemy = n as Enemy
			if e != null and e.state != Enemy.State.DEAD:
				e.mark(1.5)
		_ring.global_position = Vector3(global_position.x, global_position.y - 3.0, global_position.z)
	var k: float = 1.0 - _scan
	_ring.scale = Vector3.ONE * (1.0 + k * 25.0)
	_ring_mat.albedo_color.a = 0.5 * (1.0 - k)
	if _t >= DURATION:
		scale = scale.lerp(Vector3.ZERO, 1.0 - exp(-10.0 * delta))
		if _t >= DURATION + 0.5:
			queue_free()
