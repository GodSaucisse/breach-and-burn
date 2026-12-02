class_name Player
extends CharacterBody3D
## First-person controller: movement (sprint, jump, double jump, crouch, slide, dash, mantle),
## camera feel (FOV, bob, shake, recoil) and health. Weapons are handled by WeaponManager.

@export_group("Movement")
@export var walk_speed: float = 7.5
@export var sprint_speed: float = 11.0
@export var crouch_speed: float = 4.0
@export var ground_accel: float = 75.0
@export var ground_decel: float = 55.0
@export var air_accel: float = 28.0
@export var gravity: float = 26.0
@export var fall_gravity_mult: float = 1.35
@export var jump_velocity: float = 9.0
@export var double_jump_velocity: float = 8.5
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

@export_group("Dash")
@export var dash_speed: float = 26.0
@export var dash_time: float = 0.16
@export var dash_cooldown: float = 1.1

@export_group("Slide")
@export var slide_boost: float = 3.5
@export var slide_friction: float = 7.0
@export var slide_min_speed: float = 6.0
@export var slide_max_time: float = 1.1

@export_group("Body")
@export var stand_height: float = 1.8
@export var crouch_height: float = 1.0
@export var eye_offset: float = 0.15
@export var max_health: float = 100.0
@export var max_armor: float = 50.0

@export_group("Camera")
@export var gamepad_look_speed: float = 3.2

var health: HealthComponent
var head: Node3D
var camera: Camera3D
var weapons: WeaponManager
var collider: CollisionShape3D
var capsule: CapsuleShape3D

var is_sprinting: bool = false
var is_sliding: bool = false
var is_crouching: bool = false
var is_dashing: bool = false
var is_mantling: bool = false
var god_mode: bool = false
var dash_cooldown_left: float = 0.0
var nearby_pickup: Pickup
var bob_time: float = 0.0

var _coyote: float = 0.0
var _jump_buffer: float = 0.0
var _air_jumps: int = 1
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _slide_dir: Vector3 = Vector3.ZERO
var _slide_speed: float = 0.0
var _slide_time: float = 0.0
var _height: float = 1.8
var _pitch: float = 0.0
var _recoil_accum: float = 0.0
var _recoil_recovery: float = 8.0
var _trauma: float = 0.0
var _fire_block_sprint: float = 0.0
var _was_on_floor: bool = true
var _prev_vel_y: float = 0.0
var _land_dip: float = 0.0
var _roll: float = 0.0
var _fov_kick: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.ENEMY
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(50.0)
	_height = stand_height

	capsule = CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = stand_height
	collider = CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = stand_height * 0.5
	add_child(collider)

	head = Node3D.new()
	head.name = "Head"
	head.position.y = stand_height - eye_offset
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.03
	camera.far = 400.0
	camera.fov = Settings.fov
	head.add_child(camera)
	camera.current = true

	health = HealthComponent.new()
	health.name = "Health"
	health.max_health = max_health
	health.max_armor = max_armor
	add_child(health)
	health.died.connect(_on_died)

	weapons = WeaponManager.new()
	weapons.name = "Weapons"
	camera.add_child(weapons)
	weapons.setup(self)

	EventBus.camera_shake.connect(add_trauma)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if health.is_dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		var sens: float = 0.0022 * Settings.mouse_sensitivity * weapons.get_sensitivity_scale()
		var y_sign: float = -1.0 if Settings.invert_y else 1.0
		rotate_y(-motion.relative.x * sens)
		_pitch = clampf(_pitch - motion.relative.y * sens * y_sign, -1.55, 1.55)


func _physics_process(delta: float) -> void:
	if health.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		velocity.y -= gravity * delta
		move_and_slide()
		return
	if is_mantling:
		return
	_gamepad_look(delta)

	dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
	_fire_block_sprint = maxf(0.0, _fire_block_sprint - delta)
	_jump_buffer = maxf(0.0, _jump_buffer - delta)

	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish: Vector3 = global_basis * Vector3(input.x, 0.0, input.y)
	wish.y = 0.0
	var on_floor: bool = is_on_floor()
	var hvel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var hspeed: float = hvel.length()

	if on_floor:
		_coyote = coyote_time
		_air_jumps = 1
	else:
		_coyote = maxf(0.0, _coyote - delta)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time

	# Sprint (forward only, cancelled by aiming / firing).
	is_sprinting = Input.is_action_pressed("sprint") and input.y < -0.3 and not is_sliding \
		and not Input.is_action_pressed("crouch") and not weapons.is_aiming() and _fire_block_sprint <= 0.0

	# Dash
	if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0:
		_dash_dir = wish.normalized() if wish.length() > 0.1 else -global_basis.z
		_dash_dir.y = 0.0
		_dash_dir = _dash_dir.normalized()
		_dash_timer = dash_time
		dash_cooldown_left = dash_cooldown
		is_dashing = true
		_fov_kick = 1.0
		if is_sliding:
			_stop_slide()
		AudioManager.play(&"dash", -4.0)

	# Slide / crouch
	var crouch_held: bool = Input.is_action_pressed("crouch")
	if not is_sliding and Input.is_action_just_pressed("crouch") and on_floor and hspeed > walk_speed + 0.5:
		_start_slide(hvel)
	var low: bool = crouch_held or is_sliding
	if not low and _height < stand_height - 0.01 and not _space_free(global_position, stand_height):
		low = true
	is_crouching = low
	_update_height(low, delta)

	# Horizontal movement
	if _dash_timer > 0.0:
		_dash_timer -= delta
		hvel = _dash_dir * dash_speed
		velocity.y = 0.0
		if _dash_timer <= 0.0:
			is_dashing = false
			hvel = _dash_dir * sprint_speed * 1.05
	elif is_sliding:
		_slide_time += delta
		_slide_speed = maxf(0.0, _slide_speed - slide_friction * delta)
		if wish.length() > 0.1:
			_slide_dir = _slide_dir.slerp(wish.normalized(), clampf(1.5 * delta, 0.0, 1.0)).normalized()
		hvel = _slide_dir * _slide_speed
		if _slide_speed < slide_min_speed or not crouch_held or not on_floor or _slide_time > slide_max_time:
			_stop_slide()
	else:
		var target_speed: float = walk_speed
		if is_sprinting:
			target_speed = sprint_speed
		elif is_crouching:
			target_speed = crouch_speed
		target_speed *= weapons.get_move_speed_mult()
		if on_floor:
			var rate: float = ground_accel if wish.length() > 0.05 else ground_decel
			hvel = hvel.move_toward(wish * target_speed, rate * delta)
		elif wish.length() > 0.05:
			# Air control that preserves momentum (dash / slide jumps keep their speed).
			var cap: float = maxf(target_speed, hspeed)
			hvel = hvel.move_toward(wish * cap, air_accel * delta).limit_length(cap)

	# Vertical movement
	if _dash_timer <= 0.0:
		if not on_floor:
			velocity.y -= gravity * (fall_gravity_mult if velocity.y < 0.0 else 1.0) * delta
		if _jump_buffer > 0.0:
			if on_floor or _coyote > 0.0:
				if is_sliding:
					_stop_slide()
				_jump(jump_velocity)
			elif _air_jumps > 0:
				_air_jumps -= 1
				_jump(double_jump_velocity)
				if wish.length() > 0.1:
					hvel = wish.normalized() * maxf(hspeed, walk_speed)
		if Input.is_action_just_released("jump") and velocity.y > 0.0:
			velocity.y *= 0.55

	velocity = Vector3(hvel.x, velocity.y, hvel.z)
	_prev_vel_y = velocity.y
	move_and_slide()

	var now_on_floor: bool = is_on_floor()
	if now_on_floor and not _was_on_floor:
		_on_landed(crouch_held)
	_was_on_floor = now_on_floor

	# Mantle: in the air pushing forward, or walking into a low obstacle.
	if input.y < -0.5 and _dash_timer <= 0.0:
		if not now_on_floor and velocity.y < 6.0:
			_try_mantle(2.1)
		elif now_on_floor and is_on_wall():
			_try_mantle(1.25)

	_update_interaction()


func _process(delta: float) -> void:
	# Recoil recovery (only once the player stops shooting).
	if _recoil_accum > 0.0 and weapons.time_since_shot > 0.1:
		var rec: float = minf(_recoil_accum, deg_to_rad(_recoil_recovery) * delta * 3.0)
		_pitch -= rec
		_recoil_accum -= rec
	head.rotation.x = _pitch

	# FOV
	var base_fov: float = Settings.fov
	var target_fov: float = base_fov
	if is_sprinting:
		target_fov += 6.0
	if is_sliding:
		target_fov += 8.0
	_fov_kick = maxf(0.0, _fov_kick - delta * 3.0)
	target_fov += 14.0 * _fov_kick
	target_fov = lerpf(target_fov, base_fov / weapons.get_aim_zoom(), weapons.aim_progress)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-14.0 * delta))

	# Head bob
	var hs: float = Vector2(velocity.x, velocity.z).length()
	var bob: Vector3 = Vector3.ZERO
	if is_on_floor() and not is_sliding and hs > 1.0:
		bob_time += delta * hs * 1.3
		var amp: float = clampf(hs / walk_speed, 0.0, 1.5) * (1.0 - weapons.aim_progress * 0.8)
		bob = Vector3(sin(bob_time) * 0.025, -absf(cos(bob_time)) * 0.035, 0.0) * amp

	# Landing dip
	_land_dip = lerpf(_land_dip, 0.0, 1.0 - exp(-10.0 * delta))

	# Shake + slide roll
	_trauma = maxf(0.0, _trauma - delta * 1.8)
	var shake: float = _trauma * _trauma
	var target_roll: float = 0.05 if is_sliding else 0.0
	_roll = lerpf(_roll, target_roll, 1.0 - exp(-10.0 * delta))
	camera.rotation.z = _roll + randf_range(-1.0, 1.0) * shake * 0.05
	camera.position = bob + Vector3(randf_range(-1.0, 1.0) * shake * 0.1, randf_range(-1.0, 1.0) * shake * 0.1 - _land_dip, 0.0)


func _gamepad_look(delta: float) -> void:
	var look: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look.length() < 0.01:
		return
	look = look * look.length()  # response curve
	var speed: float = gamepad_look_speed * Settings.gamepad_sensitivity * weapons.get_sensitivity_scale()
	var y_sign: float = -1.0 if Settings.invert_y else 1.0
	rotate_y(-look.x * speed * delta)
	_pitch = clampf(_pitch - look.y * speed * 0.7 * delta * y_sign, -1.55, 1.55)


func _jump(v: float) -> void:
	velocity.y = v
	_jump_buffer = 0.0
	_coyote = 0.0
	_land_dip = -0.04


func _on_landed(crouch_held: bool) -> void:
	var impact: float = clampf(-_prev_vel_y / 25.0, 0.0, 1.0)
	_land_dip = 0.12 * impact
	if impact > 0.3:
		AudioManager.play(&"land", -8.0)
	var hvel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if crouch_held and hvel.length() > walk_speed + 0.5:
		_start_slide(hvel)


func _start_slide(hvel: Vector3) -> void:
	is_sliding = true
	_slide_dir = hvel.normalized()
	_slide_speed = minf(hvel.length() + slide_boost, sprint_speed + slide_boost + 2.0)
	_slide_time = 0.0
	AudioManager.play(&"mantle", -6.0)


func _stop_slide() -> void:
	is_sliding = false


func _update_height(low: bool, delta: float) -> void:
	var target: float = crouch_height if low else stand_height
	_height = move_toward(_height, target, 7.0 * delta)
	capsule.height = _height
	collider.position.y = _height * 0.5
	head.position.y = _height - eye_offset


## True if a capsule of the given height fits with its feet at `feet_pos`.
func _space_free(feet_pos: Vector3, height: float) -> bool:
	var shape: CapsuleShape3D = CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = height
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, feet_pos + Vector3.UP * (height * 0.5 + 0.02))
	q.collision_mask = Layers.WORLD | Layers.ENEMY
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _try_mantle(max_height: float) -> void:
	var fwd: Vector3 = -global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var hit: Dictionary = {}
	for h: float in [0.9, 0.4]:
		var o: Vector3 = global_position + Vector3.UP * h
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(o, o + fwd * 0.9, Layers.WORLD, [get_rid()])
		hit = space.intersect_ray(q)
		if not hit.is_empty():
			break
	if hit.is_empty():
		return
	var n: Vector3 = hit["normal"]
	if absf(n.y) > 0.3:
		return
	var probe: Vector3 = (hit["position"] as Vector3) - Vector3(n.x, 0.0, n.z).normalized() * 0.45
	var top: Vector3 = Vector3(probe.x, global_position.y + max_height + 0.1, probe.z)
	var q2: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, Vector3(probe.x, global_position.y + 0.2, probe.z), Layers.WORLD, [get_rid()])
	var hit2: Dictionary = space.intersect_ray(q2)
	if hit2.is_empty() or (hit2["normal"] as Vector3).y < 0.7:
		return
	var ledge_y: float = (hit2["position"] as Vector3).y
	var h: float = ledge_y - global_position.y
	if h < 0.3 or h > max_height:
		return
	var target: Vector3 = Vector3(probe.x, ledge_y + 0.05, probe.z)
	if not _space_free(target, stand_height):
		return
	_do_mantle(target, h)


func _do_mantle(target: Vector3, h: float) -> void:
	is_mantling = true
	if is_sliding:
		_stop_slide()
	velocity = Vector3.ZERO
	AudioManager.play(&"mantle", -4.0)
	_land_dip = 0.08
	var up_pos: Vector3 = Vector3(global_position.x, target.y, global_position.z)
	var tw: Tween = create_tween()
	tw.tween_property(self, "global_position", up_pos, clampf(0.08 + h * 0.08, 0.1, 0.25)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "global_position", target, 0.1)
	tw.tween_callback(func() -> void:
		is_mantling = false
		var fwd: Vector3 = -global_basis.z
		velocity = Vector3(fwd.x, 0.0, fwd.z).normalized() * walk_speed * 0.8)


func _update_interaction() -> void:
	nearby_pickup = null
	var best: float = 2.6
	for node: Node in get_tree().get_nodes_in_group("weapon_pickup"):
		var p: Pickup = node as Pickup
		var d: float = global_position.distance_to(p.global_position)
		if d < best:
			best = d
			nearby_pickup = p
	if nearby_pickup != null and Input.is_action_just_pressed("interact"):
		nearby_pickup.collect(self)


# --- Called by other systems ------------------------------------------------------

func take_damage(info: DamageInfo) -> void:
	if god_mode or health.is_dead:
		return
	health.apply_damage(info)
	EventBus.player_damaged.emit(info)
	add_trauma(clampf(info.amount / 40.0, 0.15, 0.5))
	AudioManager.play(&"hurt", -3.0)


func apply_knockback(impulse: Vector3) -> void:
	if is_mantling:
		return
	velocity += impulse


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Camera kick from a shot. Degrees.
func apply_recoil(pitch_deg: float, yaw_deg: float, recovery: float) -> void:
	var p: float = deg_to_rad(pitch_deg)
	_pitch = clampf(_pitch + p, -1.55, 1.55)
	_recoil_accum += p
	_recoil_recovery = recovery
	rotate_y(deg_to_rad(yaw_deg * randf_range(-1.0, 1.0)))


func notify_fired() -> void:
	_fire_block_sprint = 0.3
	is_sprinting = false


func teleport(pos: Vector3, yaw: float = 0.0) -> void:
	global_position = pos
	rotation.y = yaw
	velocity = Vector3.ZERO


func _on_died(_info: DamageInfo) -> void:
	EventBus.player_died.emit()
	weapons.visible = false
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(head, "position:y", 0.35, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(head, "rotation:z", 0.6, 0.6)
