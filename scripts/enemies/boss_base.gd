class_name BossBase
extends Enemy
## Shared boss machinery: phases, telegraphed attacks, exposed weak point, movement (walk / fly).
## Subclasses set `phase_attacks`, `phase_thresholds`, visuals and hurtboxes.
## Attacks: sweep, barrage, charge, slam, beam, shield, summon. Every one is announced
## (laser, ground circles, lane marker, ring) before dealing damage.

enum A { MOVE, WINDUP, ACT, RECOVER, ROAR }

## Attack names per phase (index 1..3).
var phase_attacks: Array = [[], [&"sweep", &"barrage"], [&"sweep", &"barrage"], [&"sweep", &"barrage"]]
## Health ratios that start phase 2 and 3.
var phase_thresholds: Array[float] = [0.6, 0.3]
var summon_ids: Array = [["soldier", "soldier"], ["soldier", "dog", "soldier"]]
var fly_height: float = 0.0
var speed_by_phase: Array[float] = [1.0, 1.0, 1.2, 1.4]
var cooldown_by_phase: Array[float] = [2.0, 2.0, 1.5, 1.1]
var speaker: String = ""
var line_prefix: String = ""
var weak_box: Hurtbox
var weak_mult: float = 3.0

var phase: int = 1
var _a: A = A.MOVE
var _atk: StringName = &""
var _pattern: int = 0
var _fire_t: float = 0.0
var _sweep_base: Vector3
var _move_target: Vector3
var _move_t: float = 0.0
var _marker: MeshInstance3D
var _beam: MeshInstance3D
var _shielded: bool = false
var _exposed_t: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	if _health_bar != null:
		_health_bar.position.y = 200.0
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.albedo_color = Color(1.0, 0.15, 0.05, 0.45)
	_marker = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(3.0, 1.0)
	pm.center_offset = Vector3(0, 0, -0.5)
	_marker.mesh = pm
	_marker.material_override = red
	_marker.top_level = true
	_marker.visible = false
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_marker)
	_beam = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.6, 0.6, 1.0)
	_beam.mesh = bm
	_beam.material_override = Util.material(Color(0.5, 2.2, 3.0), 0.0, true)
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_cooldown = 2.5
	EventBus.boss_spawned.emit(self)
	if speaker != "":
		EventBus.subtitle.emit(speaker, line_prefix + "_INTRO")


# --- Damage / phases -------------------------------------------------------------------

func _on_damaged(amount: float, info: DamageInfo) -> void:
	super._on_damaged(amount, info)
	if _health_bar != null:
		_health_bar.visible = false
	var r: float = health.ratio()
	if phase <= phase_thresholds.size() and r < phase_thresholds[phase - 1]:
		phase += 1
		_begin(A.ROAR, &"")


func _on_died(info: DamageInfo) -> void:
	_marker.visible = false
	_beam.visible = false
	Fx.explosion(global_position + Vector3.UP * (height * 0.6 + fly_height), 7.0, Color(1.0, 0.5, 0.1), 0.8)
	AudioManager.play_3d(&"explosion", global_position, 6.0)
	if speaker != "":
		EventBus.subtitle.emit(speaker, line_prefix + "_DEATH")
	RunManager.award_helix(40 + 10 * RunManager.sector_index)
	super._on_died(info)
	EventBus.boss_defeated.emit()


func set_exposed(t: float) -> void:
	_exposed_t = t
	if weak_box != null:
		weak_box.damage_multiplier = weak_mult
		weak_box.is_weak_point = true
	EventBus.banner.emit(tr("BOSS_WEAK_POINT"))


func _begin(a: A, atk: StringName) -> void:
	_a = a
	_atk = atk
	_state_time = 0.0
	_marker.visible = false
	_beam.visible = false
	state = State.WINDUP if a == A.WINDUP and (atk == &"sweep" or atk == &"beam") else State.CHASE
	if a == A.WINDUP:
		AudioManager.play_3d(&"windup", global_position + Vector3.UP * 3.0, 2.0)
	elif a == A.ROAR:
		health.invulnerable = true
		AudioManager.play_3d(&"boss_roar", global_position, 2.0)
		EventBus.camera_shake.emit(0.4)
		if speaker != "":
			EventBus.subtitle.emit(speaker, "%s_PHASE%d" % [line_prefix, phase])


# --- AI --------------------------------------------------------------------------------------

func _ai(delta: float, dist: float, to_player: Vector3) -> void:
	var spd: float = speed_by_phase[phase]
	if _exposed_t > 0.0:
		_exposed_t -= delta
		if _exposed_t <= 0.0 and weak_box != null:
			weak_box.damage_multiplier = 0.5
			weak_box.is_weak_point = false
	if fly_height > 0.0:
		velocity.y = clampf((player.global_position.y + fly_height - global_position.y) * 2.0, -5.0, 5.0)
	match _a:
		A.MOVE:
			_move_t -= delta
			if _move_t <= 0.0 or global_position.distance_to(_move_target) < 3.0:
				var ang: float = randf() * TAU
				_move_target = player.global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(9.0, 15.0)
				_move_t = randf_range(2.0, 3.5)
			var v: Vector3
			if fly_height > 0.0:
				v = Util.flat(_move_target - global_position).limit_length(data.move_speed * spd)
			else:
				v = _nav_velocity(_move_target, data.move_speed * spd)
			_set_hvel(v, delta * 0.6)
			_face(to_player, delta * 0.8)
			if _cooldown <= 0.0:
				var list: Array = phase_attacks[phase]
				_begin(A.WINDUP, list[_pattern % list.size()])
				_pattern += 1
		A.WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			var wind: float = _windup_of(_atk) / spd
			_telegraph = _state_time / wind
			_windup_visual(to_player)
			if _state_time >= wind:
				_start_attack(to_player)
				_begin(A.ACT, _atk)
		A.ACT:
			_telegraph = 0.7
			if _act(delta, dist, to_player, spd):
				_begin(A.RECOVER, &"")
		A.RECOVER:
			_set_hvel(Vector3.ZERO, delta)
			if _state_time > 0.6:
				_cooldown = cooldown_by_phase[phase] * randf_range(0.85, 1.15)
				_begin(A.MOVE, &"")
		A.ROAR:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = 1.0
			if _state_time > 1.6:
				health.invulnerable = false
				var level: Node = get_tree().get_first_node_in_group("level")
				if level != null and level.has_method("spawn_reinforcements"):
					level.call("spawn_reinforcements", summon_ids[clampi(phase - 2, 0, summon_ids.size() - 1)])
				_begin(A.MOVE, &"")


func _windup_of(atk: StringName) -> float:
	match atk:
		&"charge": return 1.2
		&"slam": return 1.1
		&"beam": return 1.3
		&"barrage": return 0.6
		&"summon": return 0.8
		&"shield": return 0.5
	return 0.9


func _windup_visual(to_player: Vector3) -> void:
	match _atk:
		&"charge":
			if _state_time < _windup_of(&"charge") - 0.35:
				_charge_dir = to_player.normalized()
			_show_lane(global_position, _charge_dir, 30.0)
		&"beam":
			_charge_dir = to_player.normalized()
			_show_lane(global_position, _charge_dir, 40.0)
		&"slam":
			_visual.scale = Vector3(1.05, 0.9, 1.05)


func _start_attack(to_player: Vector3) -> void:
	_visual.scale = Vector3.ONE
	_fire_t = 0.0
	match _atk:
		&"sweep":
			_sweep_base = to_player.normalized()
		&"barrage":
			_barrage(3 + phase * 2)
		&"slam":
			GroundMarker.spawn(get_parent(), Vector3(global_position.x, global_position.y - fly_height, global_position.z), 9.0, 0.01)
			_slam()
		&"summon":
			var level: Node = get_tree().get_first_node_in_group("level")
			if level != null:
				level.call("spawn_reinforcements", summon_ids[0])
		&"shield":
			_shielded = true
		&"beam":
			_sweep_base = _charge_dir


## Returns true when the attack is over.
func _act(delta: float, dist: float, to_player: Vector3, spd: float) -> bool:
	match _atk:
		&"sweep":
			_set_hvel(Vector3.ZERO, delta)
			_fire_t -= delta
			var a: float = sin(_state_time / 1.6 * PI - PI * 0.5) * deg_to_rad(40.0)
			var dir: Vector3 = _sweep_base.rotated(Vector3.UP, a)
			if _fire_t <= 0.0:
				_fire_t = 0.07 / spd
				var from: Vector3 = _gun_tip.global_position
				var aim: Vector3 = dir
				aim.y = ((_aim_point() - from).normalized()).y
				Fx.enemy_projectile(from, Util.spread_dir(aim.normalized(), 1.5) * 40.0, data.damage, self, 0.0, data.projectile_color)
				AudioManager.play_3d(&"enemy_shot", from, -4.0)
			return _state_time >= 1.6
		&"charge":
			velocity.x = _charge_dir.x * data.charge_speed * spd
			velocity.z = _charge_dir.z * data.charge_speed * spd
			if not _charge_hit and dist < radius + 2.2:
				_charge_hit = true
				player.take_damage(DamageInfo.make(data.melee_damage, self, global_position))
				player.apply_knockback(_charge_dir * 16.0 + Vector3.UP * 7.0)
			if _state_time > 0.25 and is_on_wall():
				EventBus.camera_shake.emit(0.6)
				AudioManager.play_3d(&"boss_slam", global_position, 2.0)
				set_exposed(2.5)
				return true
			return _state_time > data.charge_duration
		&"beam":
			_set_hvel(Vector3.ZERO, delta)
			var a2: float = sin(_state_time / 1.8 * PI - PI * 0.5) * deg_to_rad(35.0)
			var bdir: Vector3 = _sweep_base.rotated(Vector3.UP, a2)
			var from2: Vector3 = _gun_tip.global_position
			var length: float = 40.0
			var b: Basis = Basis.looking_at(bdir, Vector3.UP)
			b.z *= length
			_beam.visible = true
			_beam.global_transform = Transform3D(b, from2 + bdir * length * 0.5 + Vector3.DOWN * (from2.y - player.global_position.y - 1.0) * 0.5)
			# Player hit if close to the beam line (jump or take cover to dodge).
			var p: Vector3 = Util.flat(player.global_position - global_position)
			var along: float = p.dot(bdir)
			var off: float = (p - bdir * along).length()
			if along > 0.0 and along < length and off < 1.3 and player.global_position.y - global_position.y < 2.0:
				_fire_t -= delta
				if _fire_t <= 0.0:
					_fire_t = 0.25
					player.take_damage(DamageInfo.make(12.0, self, global_position))
			if _state_time >= 1.8:
				_beam.visible = false
				set_exposed(2.5)
				return true
			return false
		&"shield":
			_set_hvel(Vector3.ZERO, delta)
			_visor_mat.emission_energy_multiplier = 8.0
			if _state_time >= 4.0:
				_shielded = false
				return true
			return false
	return _state_time >= 0.8


func _barrage(count: int) -> void:
	var parent: Node = get_parent()
	var from: Vector3 = global_position + Vector3.UP * (height + 0.5)
	AudioManager.play_3d(&"throw", from, 2.0)
	for i: int in count:
		var target: Vector3 = player.global_position
		if i > 0:
			var ang: float = randf() * TAU
			target += Vector3(cos(ang), 0, sin(ang)) * randf_range(2.5, 8.0)
		target.y = player.global_position.y - 0.05 if player.is_on_floor() else global_position.y - fly_height
		var flight: float = 1.3 + i * 0.1
		GroundMarker.spawn(parent, target, 2.8, flight)
		var shell: LobbedProjectile = LobbedProjectile.new()
		shell.start = from
		shell.target = target
		shell.flight_time = flight
		shell.arc_height = 6.0
		shell.color = Color(1.0, 0.3, 0.1)
		parent.add_child(shell)
		shell.landed.connect(func(pos: Vector3) -> void:
			Fx.explosion(pos + Vector3.UP * 0.4, 2.8, Color(1.0, 0.5, 0.15), 0.15)
			AudioManager.play_3d(&"explosion", pos, -2.0)
			var pl: Player = parent.get_tree().get_first_node_in_group("player") as Player
			if pl != null and pl.global_position.distance_to(pos) < 2.8:
				pl.take_damage(DamageInfo.make(22.0, null, pos)))


func _slam() -> void:
	var center: Vector3 = Vector3(global_position.x, global_position.y - fly_height, global_position.z)
	Fx.explosion(center + Vector3.UP * 0.3, 6.0, Color(1.0, 0.4, 0.1), 0.6)
	AudioManager.play_3d(&"boss_slam", center, 4.0)
	var to_p: Vector3 = Util.flat(player.global_position - center)
	if to_p.length() < 9.0 and player.is_on_floor():
		player.take_damage(DamageInfo.make(30.0, self, center))
		player.apply_knockback(to_p.normalized() * 10.0 + Vector3.UP * 8.0)


func _show_lane(from: Vector3, dir: Vector3, length: float) -> void:
	_marker.visible = true
	var b: Basis = Basis.looking_at(dir, Vector3.UP)
	b.z *= length
	_marker.global_transform = Transform3D(b, Vector3(from.x, global_position.y - fly_height + 0.06, from.z))


# --- Model helpers -------------------------------------------------------------------------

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


## Shared visual setup for model-based bosses (no default capsule).
func _boss_visual(model_path: String, model_scale: float) -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_body_mat = Util.material(data.body_color).duplicate() as StandardMaterial3D
	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = data.accent_color
	_visor_mat.emission_enabled = true
	_visor_mat.emission = data.accent_color
	_visor_mat.emission_energy_multiplier = 1.5
	var ps: PackedScene = load(model_path) as PackedScene
	if ps != null:
		_setup_model(ps.instantiate() as Node3D, model_scale)
	if _gun_tip == null:
		_gun_tip = Node3D.new()
		_gun_tip.position = Vector3(0, height * 0.6, -1.5)
		_visual.add_child(_gun_tip)
	_health_bar = MeshInstance3D.new()
	_health_bar.visible = false
	add_child(_health_bar)
	_laser = MeshInstance3D.new()
	var lb: BoxMesh = BoxMesh.new()
	lb.size = Vector3(0.05, 0.05, 1.0)
	_laser.mesh = lb
	_laser.material_override = Util.material(Color(3.0, 0.2, 0.1), 0.0, true)
	_laser.top_level = true
	_laser.visible = false
	add_child(_laser)


func blocks_front() -> bool:
	return _shielded or super.blocks_front()
