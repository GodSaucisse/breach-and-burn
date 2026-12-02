class_name BossBrute
extends Enemy
## Mini-boss "Brutus" (militia lieutenant).
## Phase 1: projectile fans + telegraphed charge (stunned if he hits a wall).
## Phase 2 (< 50% HP): roar + reinforcements, adds a ground slam (jump to dodge).

enum B { WALK, VOLLEY_WINDUP, VOLLEY, CHARGE_WINDUP, CHARGE, STUNNED, SLAM_WINDUP, SLAM_RECOVER, ROAR }

const SLAM_RADIUS: float = 9.0

var phase: int = 1
var _b: B = B.WALK
var _pattern_index: int = 0
var _volleys_left: int = 0
var _volley_timer: float = 0.0
var _line_marker: MeshInstance3D
var _ring_marker: MeshInstance3D
var _ring_outline: MeshInstance3D


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_health_bar.visible = false
	_health_bar.position.y = 100.0  # HUD boss bar is used instead
	var red: StandardMaterial3D = StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	red.albedo_color = Color(1.0, 0.15, 0.05, 0.45)
	red.no_depth_test = false
	# Charge lane marker
	_line_marker = MeshInstance3D.new()
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(2.8, 1.0)
	pm.center_offset = Vector3(0, 0, -0.5)
	_line_marker.mesh = pm
	_line_marker.material_override = red
	_line_marker.top_level = true
	_line_marker.visible = false
	_line_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_line_marker)
	# Slam area marker (filling disc + outline)
	_ring_marker = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	_ring_marker.mesh = cm
	_ring_marker.material_override = red
	_ring_marker.top_level = true
	_ring_marker.visible = false
	_ring_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_marker)
	_ring_outline = MeshInstance3D.new()
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = SLAM_RADIUS - 0.25
	tm.outer_radius = SLAM_RADIUS
	_ring_outline.mesh = tm
	_ring_outline.material_override = Util.material(Color(2.0, 0.2, 0.05), 0.0, true)
	_ring_outline.top_level = true
	_ring_outline.visible = false
	_ring_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_outline.scale = Vector3(1, 0.1, 1)
	add_child(_ring_outline)
	_cooldown = 1.5
	EventBus.boss_spawned.emit(self)


func _on_damaged(amount: float, info: DamageInfo) -> void:
	super._on_damaged(amount, info)
	_health_bar.visible = false
	if phase == 1 and health.ratio() < 0.5:
		phase = 2
		_begin(B.ROAR)


func _on_died(info: DamageInfo) -> void:
	_line_marker.visible = false
	_ring_marker.visible = false
	_ring_outline.visible = false
	Fx.explosion(global_position + Vector3.UP * 2.0, 5.0)
	AudioManager.play_3d(&"explosion", global_position)
	super._on_died(info)
	EventBus.boss_defeated.emit()


func _begin(s: B) -> void:
	_b = s
	_state_time = 0.0
	_line_marker.visible = false
	_ring_marker.visible = false
	_ring_outline.visible = false
	match s:
		B.VOLLEY_WINDUP, B.CHARGE_WINDUP, B.SLAM_WINDUP:
			AudioManager.play_3d(&"windup", global_position + Vector3.UP * height, 0.0)
		B.ROAR:
			health.invulnerable = true
			AudioManager.play_3d(&"boss_roar", global_position, 2.0)
			EventBus.subtitle.emit("SPEAKER_BRUTUS", "BRUTUS_ROAR")
			EventBus.camera_shake.emit(0.4)


func _ai(delta: float, dist: float, to_player: Vector3) -> void:
	var speed_mult: float = 1.0 if phase == 1 else 1.25
	match _b:
		B.WALK:
			_set_hvel(_nav_velocity(player.global_position, data.move_speed * speed_mult), delta)
			_face(to_player, delta)
			if _cooldown <= 0.0:
				_pick_attack()
		B.VOLLEY_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			_telegraph = _state_time / data.windup_time
			if _state_time >= data.windup_time:
				_volleys_left = data.burst_count + (1 if phase == 2 else 0)
				_volley_timer = 0.0
				_begin(B.VOLLEY)
		B.VOLLEY:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			_telegraph = 0.6
			_volley_timer -= delta
			if _volleys_left > 0 and _volley_timer <= 0.0:
				_fire_fan(_volleys_left % 2 == 0)
				_volleys_left -= 1
				_volley_timer = data.burst_interval
			if _volleys_left <= 0 and _volley_timer <= 0.0:
				_end_attack()
		B.CHARGE_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			var wind: float = data.windup_time * 1.25
			_telegraph = _state_time / wind
			if _state_time < wind - 0.3:
				_face(to_player, delta * 3.0)
				_charge_dir = to_player.normalized()
			_show_line_marker()
			if _state_time >= wind:
				_charge_hit = false
				_begin(B.CHARGE)
		B.CHARGE:
			_telegraph = 1.0
			velocity.x = _charge_dir.x * data.charge_speed * speed_mult
			velocity.z = _charge_dir.z * data.charge_speed * speed_mult
			if not _charge_hit and dist < radius + 1.4:
				_charge_hit = true
				player.take_damage(DamageInfo.make(data.melee_damage, self, global_position))
				player.apply_knockback(_charge_dir * 16.0 + Vector3.UP * 7.0)
			if _state_time > 0.2 and is_on_wall():
				EventBus.camera_shake.emit(0.6)
				AudioManager.play_3d(&"explosion", global_position, -4.0)
				_begin(B.STUNNED)
			elif _state_time > data.charge_duration:
				_end_attack()
		B.STUNNED:
			_set_hvel(Vector3.ZERO, delta * 3.0)
			_visual.rotation.z = sin(_state_time * 12.0) * 0.08
			if _state_time > 1.8:
				_visual.rotation.z = 0.0
				_end_attack()
		B.SLAM_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			var wind_s: float = 1.1
			_telegraph = _state_time / wind_s
			_visual.scale = Vector3(1.0 + 0.1 * _telegraph, 1.0 - 0.15 * _telegraph, 1.0 + 0.1 * _telegraph)
			_show_ring_marker(_telegraph)
			if _state_time >= wind_s:
				_visual.scale = Vector3.ONE
				_slam()
				_begin(B.SLAM_RECOVER)
		B.SLAM_RECOVER:
			_set_hvel(Vector3.ZERO, delta)
			if _state_time > 0.8:
				_end_attack()
		B.ROAR:
			_set_hvel(Vector3.ZERO, delta)
			_telegraph = 1.0
			_visual.scale = Vector3.ONE * (1.0 + 0.06 * sin(_state_time * 30.0))
			if _state_time > 1.5:
				_visual.scale = Vector3.ONE
				health.invulnerable = false
				var level: Node = get_tree().get_first_node_in_group("level")
				if level != null and level.has_method("spawn_reinforcements"):
					level.call("spawn_reinforcements", ["thug", "thug", "thug"])
				_end_attack()


func _pick_attack() -> void:
	var pattern: Array = [B.VOLLEY_WINDUP, B.CHARGE_WINDUP] if phase == 1 else [B.VOLLEY_WINDUP, B.SLAM_WINDUP, B.CHARGE_WINDUP]
	var next: B = pattern[_pattern_index % pattern.size()] as B
	_pattern_index += 1
	_begin(next)


func _end_attack() -> void:
	_cooldown = (1.6 if phase == 1 else 1.0) * randf_range(0.8, 1.2)
	_begin(B.WALK)


func _fire_fan(offset: bool) -> void:
	var from: Vector3 = _gun_tip.global_position
	var dir: Vector3 = Util.flat(_aim_point() - from).normalized()
	var count: int = data.pellets
	var half: float = deg_to_rad(data.spread_deg) * 0.5
	var shift: float = (half * 2.0 / float(count)) * 0.5 if offset else 0.0
	for i: int in count:
		var a: float = lerpf(-half, half, float(i) / float(count - 1)) + shift
		var d: Vector3 = dir.rotated(Vector3.UP, a)
		d.y = ((_aim_point() - from).normalized()).y
		Fx.enemy_projectile(from, d.normalized() * data.projectile_speed, data.damage, self)
	AudioManager.play_3d(&"enemy_shot", from, 2.0)


func _show_line_marker() -> void:
	_line_marker.visible = true
	var length: float = 24.0
	var pos: Vector3 = global_position + Vector3.UP * 0.06
	var b: Basis = Basis.looking_at(_charge_dir, Vector3.UP)
	b.z *= length
	_line_marker.global_transform = Transform3D(b, pos)


func _show_ring_marker(t: float) -> void:
	var pos: Vector3 = global_position + Vector3.UP * 0.05
	_ring_marker.visible = true
	_ring_outline.visible = true
	var r: float = SLAM_RADIUS * clampf(t, 0.05, 1.0)
	_ring_marker.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(r, 1.0, r)), pos)
	_ring_outline.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.1, 1.0)), pos + Vector3.UP * 0.02)


func _slam() -> void:
	Fx.explosion(global_position + Vector3.UP * 0.3, SLAM_RADIUS * 0.6, Color(1.0, 0.4, 0.1))
	AudioManager.play_3d(&"explosion", global_position, 2.0)
	var to_p: Vector3 = Util.flat(player.global_position - global_position)
	if to_p.length() < SLAM_RADIUS and player.is_on_floor():
		player.take_damage(DamageInfo.make(30.0, self, global_position))
		player.apply_knockback(to_p.normalized() * 10.0 + Vector3.UP * 8.0)
