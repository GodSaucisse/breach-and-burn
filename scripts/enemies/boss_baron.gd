class_name BossBaron
extends Enemy
## Sector 1 boss "Le Baron": militia chief standing in the turret of an improvised armored truck.
## Phase 1: machine-gun sweep, mortar barrage (ground markers), ram (stunned on wall hit -> exposed engine).
## Phase 2 (< 60%): reinforcements, more shells. Phase 3 (< 25%): rage, faster patterns.

enum B { DRIVE, SWEEP_WINDUP, SWEEP, MORTAR_WINDUP, MORTAR, RAM_WINDUP, RAM, STUNNED, ROAR }

const ENGINE_NORMAL_MULT: float = 0.4
const ENGINE_EXPOSED_MULT: float = 3.0

var phase: int = 1
var _b: B = B.DRIVE
var _pattern_index: int = 0
var _drive_target: Vector3
var _drive_timer: float = 0.0
var _sweep_base: float = 0.0
var _fire_timer: float = 0.0
var _turret: Node3D
var _engine_box: Hurtbox
var _engine_mat: StandardMaterial3D
var _line_marker: MeshInstance3D
var _smoke: CPUParticles3D


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_health_bar.position.y = 100.0  # the HUD boss bar is used instead
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.albedo_color = Color(1.0, 0.15, 0.05, 0.45)
	_line_marker = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(3.4, 1.0)
	pm.center_offset = Vector3(0, 0, -0.5)
	_line_marker.mesh = pm
	_line_marker.material_override = red
	_line_marker.top_level = true
	_line_marker.visible = false
	_line_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line_marker)
	_cooldown = 2.0
	_drive_timer = 0.0
	EventBus.boss_spawned.emit(self)
	EventBus.subtitle.emit("SPEAKER_BARON", "BARON_INTRO")


# --- Model -----------------------------------------------------------------------------

func _build_visual(_s: float) -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_body_mat = Util.material(data.body_color).duplicate() as StandardMaterial3D
	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = data.accent_color
	_visor_mat.emission_enabled = true
	_visor_mat.emission = data.accent_color
	_visor_mat.emission_energy_multiplier = 1.5
	var plate: StandardMaterial3D = Util.material(data.accent_color.darkened(0.35))
	var dark: StandardMaterial3D = Util.material(Color(0.1, 0.1, 0.1))
	var rust: StandardMaterial3D = Util.material(Color(0.45, 0.28, 0.16))
	# Hull + welded armor plates (front = -Z)
	Util.add_box_mesh(_visual, Vector3(3.2, 1.5, 5.4), Vector3(0, 1.2, 0), _body_mat)
	var front: MeshInstance3D = Util.add_box_mesh(_visual, Vector3(3.3, 1.2, 0.3), Vector3(0, 1.3, -2.8), plate)
	front.rotation.x = deg_to_rad(-20)
	Util.add_box_mesh(_visual, Vector3(0.25, 1.1, 4.6), Vector3(-1.7, 1.25, 0.1), plate)
	Util.add_box_mesh(_visual, Vector3(0.25, 1.1, 4.6), Vector3(1.7, 1.25, 0.1), plate)
	# Ram spikes
	for x: float in [-1.1, 0.0, 1.1]:
		var spike: MeshInstance3D = MeshInstance3D.new()
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.18
		cm.height = 0.8
		spike.mesh = cm
		spike.material_override = rust
		spike.rotation.x = -PI * 0.5
		spike.position = Vector3(x, 0.9, -3.25)
		_visual.add_child(spike)
	# Wheels
	for x: float in [-1.55, 1.55]:
		for z: float in [-1.8, 0.0, 1.8]:
			var w: MeshInstance3D = MeshInstance3D.new()
			var wm: CylinderMesh = CylinderMesh.new()
			wm.top_radius = 0.55
			wm.bottom_radius = 0.55
			wm.height = 0.45
			w.mesh = wm
			w.material_override = dark
			w.rotation.z = PI * 0.5
			w.position = Vector3(x, 0.55, z)
			_visual.add_child(w)
	# Engine vent at the back: weak point, glows when exposed
	_engine_mat = StandardMaterial3D.new()
	_engine_mat.albedo_color = Color(1.0, 0.45, 0.1)
	_engine_mat.emission_enabled = true
	_engine_mat.emission = Color(1.0, 0.4, 0.05)
	_engine_mat.emission_energy_multiplier = 0.6
	Util.add_box_mesh(_visual, Vector3(1.6, 0.8, 0.2), Vector3(0, 1.3, 2.75), _engine_mat)
	# Turret with the Baron
	_turret = Node3D.new()
	_turret.position = Vector3(0, 2.0, 0.4)
	_visual.add_child(_turret)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var rm: CylinderMesh = CylinderMesh.new()
	rm.top_radius = 1.0
	rm.bottom_radius = 1.1
	rm.height = 0.5
	ring.mesh = rm
	ring.material_override = plate
	_turret.add_child(ring)
	var baron: MeshInstance3D = MeshInstance3D.new()
	var bm: CapsuleMesh = CapsuleMesh.new()
	bm.radius = 0.45
	bm.height = 1.5
	baron.mesh = bm
	baron.material_override = Util.material(Color(0.3, 0.22, 0.18))
	baron.position = Vector3(0, 0.75, 0.2)
	_turret.add_child(baron)
	var head: MeshInstance3D = MeshInstance3D.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.27
	hm.height = 0.54
	head.mesh = hm
	head.material_override = Util.material(Color(0.85, 0.65, 0.5))
	head.position = Vector3(0, 1.7, 0.2)
	_turret.add_child(head)
	# Officer cap (red) + visor glow
	Util.add_box_mesh(_turret, Vector3(0.62, 0.14, 0.62), Vector3(0, 1.95, 0.2), Util.material(Color(0.85, 0.12, 0.08)))
	Util.add_box_mesh(_turret, Vector3(0.36, 0.07, 0.1), Vector3(0, 1.72, -0.03), _visor_mat)
	# Twin machine guns
	for x: float in [-0.35, 0.35]:
		Util.add_box_mesh(_turret, Vector3(0.14, 0.14, 1.6), Vector3(x, 0.55, -0.9), dark)
	Util.add_box_mesh(_turret, Vector3(1.1, 0.6, 0.08), Vector3(0, 0.6, -0.4), plate)
	_gun_tip = Node3D.new()
	_gun_tip.position = Vector3(0, 0.55, -1.75)
	_turret.add_child(_gun_tip)
	# Smoke when damaged
	_smoke = CPUParticles3D.new()
	_smoke.amount = 24
	_smoke.lifetime = 1.6
	_smoke.direction = Vector3.UP
	_smoke.spread = 20.0
	_smoke.initial_velocity_min = 1.5
	_smoke.initial_velocity_max = 3.0
	_smoke.gravity = Vector3(0, 0.5, 0)
	_smoke.scale_amount_min = 1.5
	_smoke.scale_amount_max = 3.0
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.15, 0.13, 0.12, 0.5)
	sm.material = smat
	_smoke.mesh = sm
	_smoke.position = Vector3(0, 2.0, 2.4)
	_smoke.emitting = false
	_visual.add_child(_smoke)
	_health_bar = MeshInstance3D.new()
	_health_bar.visible = false
	add_child(_health_bar)
	# Aiming laser shown before the machine-gun sweep.
	_laser = MeshInstance3D.new()
	var lb: BoxMesh = BoxMesh.new()
	lb.size = Vector3(0.04, 0.04, 1.0)
	_laser.mesh = lb
	_laser.material_override = Util.material(Color(3.0, 0.2, 0.1), 0.0, true)
	_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_laser.top_level = true
	_laser.visible = false
	add_child(_laser)


func _build_hurtboxes(_s: float) -> void:
	_add_hurtbox(BoxShape3D.new(), Vector3(3.3, 1.6, 5.5), Vector3(0, 1.2, 0), 0.6, false)
	_engine_box = _add_hurtbox(BoxShape3D.new(), Vector3(1.8, 1.0, 0.6), Vector3(0, 1.3, 2.75), ENGINE_NORMAL_MULT, false)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.5
	body.height = 1.5
	_add_hurtbox(body, Vector3.ZERO, Vector3(0, 2.75, 0.6), 1.0, false)
	var head: SphereShape3D = SphereShape3D.new()
	head.radius = 0.32
	_add_hurtbox(head, Vector3.ZERO, Vector3(0, 3.7, 0.6), 1.0, true)


func _add_hurtbox(shape: Shape3D, size: Vector3, pos: Vector3, mult: float, weak: bool) -> Hurtbox:
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = size
	var hb: Hurtbox = Hurtbox.new()
	var c: CollisionShape3D = CollisionShape3D.new()
	c.shape = shape
	c.position = pos
	hb.add_child(c)
	hb.health = health
	hb.enemy = self
	hb.damage_multiplier = mult
	hb.is_weak_point = weak
	add_child(hb)
	_hurtboxes.append(hb)
	return hb


# --- Damage / phases -------------------------------------------------------------------

func _on_damaged(amount: float, info: DamageInfo) -> void:
	super._on_damaged(amount, info)
	_health_bar.visible = false
	var r: float = health.ratio()
	if phase == 1 and r < 0.6:
		phase = 2
		_begin(B.ROAR)
	elif phase == 2 and r < 0.25:
		phase = 3
		_begin(B.ROAR)


func _on_died(info: DamageInfo) -> void:
	_line_marker.visible = false
	Fx.explosion(global_position + Vector3.UP * 2.0, 6.0, Color(1.0, 0.5, 0.1), 0.8)
	AudioManager.play_3d(&"explosion", global_position, 4.0)
	EventBus.subtitle.emit("SPEAKER_BARON", "BARON_DEATH")
	RunManager.award_helix(40)
	super._on_died(info)
	EventBus.boss_defeated.emit()


func _begin(s: B) -> void:
	_b = s
	_state_time = 0.0
	_line_marker.visible = false
	state = State.WINDUP if s == B.SWEEP_WINDUP else State.CHASE
	_set_engine_exposed(s == B.STUNNED)
	match s:
		B.SWEEP_WINDUP, B.MORTAR_WINDUP, B.RAM_WINDUP:
			AudioManager.play_3d(&"windup", global_position + Vector3.UP * 3.0, 0.0)
		B.ROAR:
			health.invulnerable = true
			AudioManager.play_3d(&"boss_roar", global_position, 2.0)
			EventBus.subtitle.emit("SPEAKER_BARON", "BARON_PHASE%d" % phase)
			EventBus.camera_shake.emit(0.4)
			_smoke.emitting = true


func _set_engine_exposed(exposed: bool) -> void:
	_engine_box.damage_multiplier = ENGINE_EXPOSED_MULT if exposed else ENGINE_NORMAL_MULT
	_engine_box.is_weak_point = exposed
	_engine_mat.emission_energy_multiplier = 6.0 if exposed else 0.6


# --- AI -------------------------------------------------------------------------------------

func _speed() -> float:
	return [1.0, 1.0, 1.2, 1.45][phase]


func _ai(delta: float, dist: float, to_player: Vector3) -> void:
	# The turret always tracks the player (except while ramming).
	if _b != B.RAM and _b != B.STUNNED:
		var local: Vector3 = to_local(player.global_position)
		var target_yaw: float = atan2(-local.x, -local.z)
		if _b == B.SWEEP:
			target_yaw = _sweep_base + sin(_state_time / 1.6 * PI - PI * 0.5) * deg_to_rad(40.0)
		_turret.rotation.y = lerp_angle(_turret.rotation.y, target_yaw, 1.0 - exp(-6.0 * delta))
	match _b:
		B.DRIVE:
			_drive_timer -= delta
			if _drive_timer <= 0.0 or global_position.distance_to(_drive_target) < 3.0:
				_pick_drive_target()
			var v: Vector3 = _nav_velocity(_drive_target, data.move_speed * _speed())
			_set_hvel(v, delta * 0.5)
			if v.length() > 0.5:
				_face(v, delta * 0.4)
			if _cooldown <= 0.0:
				_pick_attack()
		B.SWEEP_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = _state_time / 0.9
			if _state_time >= 0.9:
				_sweep_base = _turret.rotation.y
				_fire_timer = 0.0
				_begin(B.SWEEP)
		B.SWEEP:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = 0.6
			_fire_timer -= delta
			if _fire_timer <= 0.0:
				_fire_timer = 0.07 / _speed()
				var dir: Vector3 = -_gun_tip.global_basis.z
				dir.y = ((_aim_point() - _gun_tip.global_position).normalized()).y
				Fx.enemy_projectile(_gun_tip.global_position, Util.spread_dir(dir.normalized(), 1.5) * 40.0, data.damage, self)
				AudioManager.play_3d(&"enemy_shot", _gun_tip.global_position, -4.0)
			if _state_time >= 1.6:
				_end_attack()
		B.MORTAR_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = _state_time / 0.5
			if _state_time >= 0.5:
				_fire_mortars()
				_begin(B.MORTAR)
		B.MORTAR:
			_set_hvel(Vector3.ZERO, delta)
			if _state_time >= 1.0:
				_end_attack()
		B.RAM_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			var wind: float = 1.2 / (_speed() * 0.9)
			_telegraph = _state_time / wind
			if _state_time < wind - 0.35:
				_face(to_player, delta * 3.0)
				_charge_dir = to_player.normalized()
			_show_line_marker()
			if _state_time >= wind:
				_charge_hit = false
				AudioManager.play_3d(&"engine", global_position, 2.0)
				_begin(B.RAM)
		B.RAM:
			_telegraph = 1.0
			velocity.x = _charge_dir.x * data.charge_speed * _speed()
			velocity.z = _charge_dir.z * data.charge_speed * _speed()
			if not _charge_hit and dist < 3.4:
				_charge_hit = true
				player.take_damage(DamageInfo.make(data.melee_damage, self, global_position))
				player.apply_knockback(_charge_dir * 18.0 + Vector3.UP * 7.0)
			if _state_time > 0.25 and is_on_wall():
				EventBus.camera_shake.emit(0.7)
				AudioManager.play_3d(&"boss_slam", global_position, 2.0)
				EventBus.banner.emit(tr("BARON_STUNNED"))
				_begin(B.STUNNED)
			elif _state_time > data.charge_duration:
				_end_attack()
		B.STUNNED:
			_set_hvel(Vector3.ZERO, delta * 3.0)
			_visual.rotation.z = sin(_state_time * 14.0) * 0.04
			if _state_time > 2.4:
				_visual.rotation.z = 0.0
				_end_attack()
		B.ROAR:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = 1.0
			if _state_time > 1.5:
				health.invulnerable = false
				var level: Node = get_tree().get_first_node_in_group("level")
				if level != null and level.has_method("spawn_reinforcements"):
					var ids: Array = ["thug", "molotov", "thug"] if phase == 2 else ["charger", "rifleman", "molotov"]
					level.call("spawn_reinforcements", ids)
				_end_attack()


func _pick_drive_target() -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	var a: float = rng.randf() * TAU
	_drive_target = player.global_position + Vector3(cos(a), 0, sin(a)) * rng.randf_range(10.0, 15.0)
	_drive_timer = rng.randf_range(2.0, 3.5)


func _pick_attack() -> void:
	var patterns: Array = [
		[],
		[B.SWEEP_WINDUP, B.MORTAR_WINDUP, B.RAM_WINDUP],
		[B.MORTAR_WINDUP, B.SWEEP_WINDUP, B.RAM_WINDUP, B.MORTAR_WINDUP],
		[B.RAM_WINDUP, B.MORTAR_WINDUP, B.SWEEP_WINDUP, B.RAM_WINDUP],
	]
	var p: Array = patterns[phase]
	_begin(p[_pattern_index % p.size()] as B)
	_pattern_index += 1


func _end_attack() -> void:
	_cooldown = [0.0, 2.2, 1.6, 1.1][phase] * randf_range(0.85, 1.15)
	_drive_timer = 0.0
	_begin(B.DRIVE)


## Shells land around the player; every impact zone is shown on the ground first.
func _fire_mortars() -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	var count: int = 3 + phase * 2
	var parent: Node = get_parent()
	var from: Vector3 = _turret.global_position + Vector3.UP * 1.0
	AudioManager.play_3d(&"throw", from, 2.0)
	for i: int in count:
		var target: Vector3 = player.global_position
		if i > 0:
			var a: float = rng.randf() * TAU
			target += Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.5, 8.0)
		target.y = global_position.y
		var flight: float = 1.3 + i * 0.12
		GroundMarker.spawn(parent, target, 2.8, flight)
		var shell: LobbedProjectile = LobbedProjectile.new()
		shell.start = from
		shell.target = target
		shell.flight_time = flight
		shell.arc_height = 9.0
		shell.color = Color(1.0, 0.3, 0.1)
		parent.add_child(shell)
		shell.landed.connect(func(pos: Vector3) -> void:
			Fx.explosion(pos + Vector3.UP * 0.4, 2.8, Color(1.0, 0.5, 0.15), 0.15)
			AudioManager.play_3d(&"explosion", pos, -2.0)
			var p: Player = parent.get_tree().get_first_node_in_group("player") as Player
			if p != null and p.global_position.distance_to(pos) < 2.8:
				p.take_damage(DamageInfo.make(22.0, null, pos)))


func _show_line_marker() -> void:
	_line_marker.visible = true
	var b: Basis = Basis.looking_at(_charge_dir, Vector3.UP)
	b.z *= 28.0
	_line_marker.global_transform = Transform3D(b, global_position + Vector3.UP * 0.06)
