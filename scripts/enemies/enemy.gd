class_name Enemy
extends CharacterBody3D
## Generic enemy driven by EnemyData. Simple readable state machine:
## CHASE (reposition) -> WINDUP (telegraph) -> ATTACK -> CHASE, plus CHARGE for chargers.
## Subclasses (bosses) override `_ai()`.

enum State { CHASE, WINDUP, ATTACK, CHARGE_WINDUP, CHARGE, RECOVER, DEAD }

const GRAVITY: float = 24.0
const HEALTH_BAR_SHADER: Shader = preload("res://assets/shaders/billboard_bar.gdshader")

var data: EnemyData
var health: HealthComponent
var status: StatusEffects
var agent: NavigationAgent3D
var player: Player
var state: State = State.CHASE
var height: float = 1.8
var radius: float = 0.45

var _state_time: float = 0.0
var _cooldown: float = 1.0
var _burst_left: int = 0
var _burst_timer: float = 0.0
var _repath: float = 0.0
var _strafe_sign: float = 1.0
var _strafe_timer: float = 0.0
var _charge_dir: Vector3 = Vector3.ZERO
var _charge_hit: bool = false
var _los: bool = false
var _los_timer: float = 0.0
var _hit_flash: float = 0.0
var _telegraph: float = 0.0

var _visual: Node3D
var _visor_mat: StandardMaterial3D
var _body_mat: StandardMaterial3D
var _body_mesh: MeshInstance3D
var _gun_tip: Node3D
var _laser: MeshInstance3D
var _health_bar: MeshInstance3D
var _hurtboxes: Array[Hurtbox] = []


## Must be called before adding the enemy to the tree.
func setup(p_data: EnemyData) -> void:
	data = p_data


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.ENEMY
	var s: float = data.scale_factor
	height = 1.8 * s
	radius = 0.45 * s

	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	col.position.y = height * 0.5
	add_child(col)

	health = HealthComponent.new()
	health.max_health = data.max_health
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	status = StatusEffects.new()
	status.enemy = self
	add_child(status)

	_build_visual(s)
	if RunManager.stat(Stat.XRAY) > 0.0:
		enable_xray()
	_build_hurtboxes(s)

	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.8
	agent.target_desired_distance = 1.0
	agent.radius = radius
	agent.height = height
	add_child(agent)

	player = get_tree().get_first_node_in_group("player") as Player
	_cooldown = randf_range(0.6, 1.4)
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0


# --- Construction ------------------------------------------------------------------

func _build_visual(s: float) -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_body_mat = Util.material(data.body_color).duplicate() as StandardMaterial3D
	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = data.accent_color
	_visor_mat.emission_enabled = true
	_visor_mat.emission = data.accent_color
	_visor_mat.emission_energy_multiplier = 1.5
	if data.model_scene != null:
		_visual.add_child(data.model_scene.instantiate())
	else:
		_body_mesh = MeshInstance3D.new()
		var cm: CapsuleMesh = CapsuleMesh.new()
		cm.radius = radius
		cm.height = height * 0.78
		_body_mesh.mesh = cm
		_body_mesh.material_override = _body_mat
		_body_mesh.position.y = height * 0.39
		_visual.add_child(_body_mesh)
		var head: MeshInstance3D = MeshInstance3D.new()
		var hm: SphereMesh = SphereMesh.new()
		hm.radius = 0.22 * s
		hm.height = 0.44 * s
		head.mesh = hm
		head.material_override = _body_mat
		head.position.y = height - 0.22 * s
		_visual.add_child(head)
		# Visor (glows during telegraphs)
		Util.add_box_mesh(_visual, Vector3(0.32, 0.08, 0.12) * s, Vector3(0, height - 0.2 * s, -0.17 * s), _visor_mat)
		# Shoulder pads (red accents = enemy)
		var pad_mat: StandardMaterial3D = Util.material(data.accent_color.darkened(0.15))
		Util.add_box_mesh(_visual, Vector3(0.2, 0.1, 0.28) * s, Vector3(-radius - 0.02, height * 0.72, 0), pad_mat)
		Util.add_box_mesh(_visual, Vector3(0.2, 0.1, 0.28) * s, Vector3(radius + 0.02, height * 0.72, 0), pad_mat)
		# Gun
		Util.add_box_mesh(_visual, Vector3(0.09, 0.11, 0.6) * s, Vector3(radius * 0.7, height * 0.55, -0.35 * s), Util.material(Color(0.15, 0.15, 0.15)))
	_gun_tip = Node3D.new()
	_gun_tip.position = Vector3(radius * 0.7, height * 0.55, -0.7 * s)
	_visual.add_child(_gun_tip)

	if data.has_laser:
		_laser = MeshInstance3D.new()
		var lb: BoxMesh = BoxMesh.new()
		lb.size = Vector3(0.025, 0.025, 1.0)
		_laser.mesh = lb
		_laser.material_override = Util.material(Color(3.0, 0.2, 0.1), 0.0, true)
		_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_laser.top_level = true
		_laser.visible = false
		add_child(_laser)

	_health_bar = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(1.0, 0.12)
	_health_bar.mesh = qm
	var bar_mat: ShaderMaterial = ShaderMaterial.new()
	bar_mat.shader = HEALTH_BAR_SHADER
	_health_bar.material_override = bar_mat
	_health_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_health_bar.position.y = height + 0.35
	_health_bar.visible = false
	add_child(_health_bar)


func _build_hurtboxes(s: float) -> void:
	var body: Hurtbox = Hurtbox.new()
	var bs: CapsuleShape3D = CapsuleShape3D.new()
	bs.radius = radius + 0.05
	bs.height = height * 0.76
	var bc: CollisionShape3D = CollisionShape3D.new()
	bc.shape = bs
	bc.position.y = height * 0.38
	body.add_child(bc)
	body.health = health
	body.enemy = self
	add_child(body)
	_hurtboxes.append(body)

	var head: Hurtbox = Hurtbox.new()
	var hs: SphereShape3D = SphereShape3D.new()
	hs.radius = 0.27 * s
	var hc: CollisionShape3D = CollisionShape3D.new()
	hc.shape = hs
	hc.position.y = height - 0.22 * s
	head.add_child(hc)
	head.health = health
	head.enemy = self
	head.is_weak_point = true
	add_child(head)
	_hurtboxes.append(head)


# --- Update ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player
		if player == null:
			return
	_state_time += delta
	_cooldown -= delta
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	_los_timer -= delta
	if _los_timer <= 0.0:
		_los = _check_los()
		_los_timer = 0.2
	var to_player: Vector3 = Util.flat(player.global_position - global_position)
	_telegraph = 0.0
	if player.health.is_dead or status.is_shocked():
		_set_hvel(Vector3.ZERO, delta * 3.0)
	else:
		_ai(delta, to_player.length(), to_player)
	move_and_slide()
	_update_visuals(delta)


## Default AI for RANGED and CHARGER behaviors.
func _ai(delta: float, dist: float, to_player: Vector3) -> void:
	match state:
		State.CHASE:
			if data.behavior == EnemyData.Behavior.CHARGER:
				_set_hvel(_nav_velocity(player.global_position, data.move_speed), delta)
				_face(to_player, delta)
				if _los and _cooldown <= 0.0:
					if dist < data.attack_range:
						_enter(State.WINDUP)
					elif dist < data.charge_range and dist > 5.0:
						_enter(State.CHARGE_WINDUP)
			else:
				_set_hvel(_nav_velocity(_ranged_target(dist, to_player, delta), data.move_speed), delta)
				_face(to_player, delta)
				if _los and dist <= data.attack_range and _cooldown <= 0.0:
					_enter(State.WINDUP)
		State.WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			_telegraph = _state_time / data.windup_time
			if _state_time >= data.windup_time:
				_burst_left = data.burst_count
				_burst_timer = 0.0
				_enter(State.ATTACK)
		State.ATTACK:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			_burst_timer -= delta
			if _burst_left > 0 and _burst_timer <= 0.0:
				_shoot()
				_burst_left -= 1
				_burst_timer = data.burst_interval
			if _burst_left <= 0 and _burst_timer <= 0.0:
				_cooldown = data.attack_cooldown * randf_range(0.8, 1.25)
				_enter(State.CHASE)
		State.CHARGE_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 3.0)
			_telegraph = _state_time / (data.windup_time * 1.3)
			if _state_time >= data.windup_time * 1.3:
				_charge_dir = to_player.normalized()
				_charge_hit = false
				_enter(State.CHARGE)
		State.CHARGE:
			_telegraph = 1.0
			velocity.x = _charge_dir.x * data.charge_speed
			velocity.z = _charge_dir.z * data.charge_speed
			_face(_charge_dir, delta * 4.0)
			if not _charge_hit and dist < radius + 1.3:
				_charge_hit = true
				player.take_damage(DamageInfo.make(data.melee_damage, self, global_position))
				player.apply_knockback(_charge_dir * 12.0 + Vector3.UP * 5.0)
				_enter(State.RECOVER)
			elif _state_time > data.charge_duration or (_state_time > 0.15 and is_on_wall()):
				if is_on_wall():
					EventBus.camera_shake.emit(0.15)
				_enter(State.RECOVER)
		State.RECOVER:
			_set_hvel(Vector3.ZERO, delta * 0.5)
			if _state_time > 0.9:
				_cooldown = data.attack_cooldown
				_enter(State.CHASE)


## Where a ranged enemy wants to stand: approach, back off, or strafe.
func _ranged_target(dist: float, to_player: Vector3, delta: float) -> Vector3:
	if not _los or dist > data.preferred_distance + 3.0:
		return player.global_position
	if dist < data.preferred_distance - 3.0:
		return global_position - to_player.normalized() * 4.0
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = randf_range(1.2, 2.5)
	var side: Vector3 = to_player.normalized().cross(Vector3.UP) * _strafe_sign
	return global_position + side * 3.0


func _enter(s: State) -> void:
	state = s
	_state_time = 0.0
	if s == State.WINDUP or s == State.CHARGE_WINDUP:
		AudioManager.play_3d(&"windup", global_position + Vector3.UP * height, -6.0)


func _nav_velocity(target: Vector3, speed: float) -> Vector3:
	_repath -= get_physics_process_delta_time()
	if _repath <= 0.0:
		agent.target_position = target
		_repath = 0.3
	if agent.is_navigation_finished():
		return Vector3.ZERO
	var next: Vector3 = agent.get_next_path_position()
	var dir: Vector3 = Util.flat(next - global_position)
	if dir.length() < 0.05:
		return Vector3.ZERO
	return dir.normalized() * speed


func _set_hvel(v: Vector3, delta: float) -> void:
	var h: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(Util.flat(v), 30.0 * delta)
	velocity.x = h.x
	velocity.z = h.z


func _face(dir: Vector3, delta: float) -> void:
	if dir.length() < 0.01:
		return
	var yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-10.0 * delta))


func _check_los() -> bool:
	var from: Vector3 = global_position + Vector3.UP * (height * 0.85)
	var to: Vector3 = player.global_position + Vector3.UP * 1.4
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _aim_point() -> Vector3:
	return player.global_position + Vector3.UP * 1.1


func _shoot() -> void:
	var from: Vector3 = _gun_tip.global_position
	var dir: Vector3 = (_aim_point() - from).normalized()
	for i: int in maxi(1, data.pellets):
		Fx.enemy_projectile(from, Util.spread_dir(dir, data.spread_deg) * data.projectile_speed, data.damage, self)
	AudioManager.play_3d(&"enemy_shot", from, -2.0)


func _update_visuals(delta: float) -> void:
	_hit_flash = maxf(0.0, _hit_flash - delta)
	var t: float = clampf(_telegraph, 0.0, 1.0)
	_visor_mat.emission_energy_multiplier = 1.5 + 10.0 * t * (0.7 + 0.3 * sin(_state_time * 40.0))
	if _hit_flash > 0.0:
		_body_mat.albedo_color = Color(1.5, 1.5, 1.5)
	elif status.is_shocked():
		_body_mat.albedo_color = Color(0.5, 0.8, 1.6) if fmod(_state_time * 20.0, 1.0) < 0.5 else data.body_color
	elif status.is_burning():
		_body_mat.albedo_color = data.body_color.lerp(Color(1.6, 0.6, 0.1), 0.45 + 0.2 * sin(_state_time * 25.0))
	else:
		_body_mat.albedo_color = data.body_color.lerp(Color(1.0, 0.45, 0.2), t * 0.5)
	if _laser != null:
		var show_laser: bool = state == State.WINDUP and player != null
		_laser.visible = show_laser
		if show_laser:
			var from: Vector3 = _gun_tip.global_position
			var to: Vector3 = _aim_point()
			var length: float = from.distance_to(to)
			if length > 0.1:
				var b: Basis = Basis.looking_at(to - from, Vector3.UP)
				b.z *= length
				b.x *= 0.5 + t
				b.y *= 0.5 + t
				_laser.global_transform = Transform3D(b, (from + to) * 0.5)


## "Helix eye" implant: red silhouette visible through walls.
func enable_xray() -> void:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.albedo_color = Color(1.0, 0.15, 0.1, 0.3)
	m.render_priority = -1
	for c: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_overlay = m


func _on_damaged(_amount: float, _info: DamageInfo) -> void:
	_hit_flash = 0.06
	_health_bar.visible = true
	_health_bar.set_instance_shader_parameter("fill", health.ratio())


func _on_died(_info: DamageInfo) -> void:
	state = State.DEAD
	collision_layer = 0
	collision_mask = Layers.WORLD
	velocity = Vector3.ZERO
	for hb: Hurtbox in _hurtboxes:
		hb.collision_layer = 0
	_health_bar.visible = false
	if _laser != null:
		_laser.visible = false
	_visor_mat.emission_energy_multiplier = 0.0
	RunManager.kills += 1
	EventBus.enemy_killed.emit(self)
	Pickup.drop_random(get_parent(), global_position, data.loot_chance)
	Pickup.drop_money(get_parent(), global_position, data.money)
	if RunManager.loot_rng.randf() < 0.04:
		var w: Pickup = Pickup.create(Pickup.Kind.WEAPON, WeaponInstance.roll_random(RunManager.loot_rng, 0.2))
		get_parent().add_child(w)
		w.global_position = global_position + Vector3(0, 0.8, 0)
	var tw: Tween = create_tween()
	tw.tween_property(_visual, "rotation:x", PI * 0.5, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.8)
	tw.tween_property(_visual, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	tw.tween_callback(queue_free)
