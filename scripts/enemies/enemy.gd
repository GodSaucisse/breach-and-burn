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


## Elite modifiers (empty = normal enemy).
const ELITE_MODS: Array[StringName] = [&"armored", &"swift", &"volatile"]

var elite_mod: StringName = &""
var damage_taken_mult: float = 1.0
var speed_mult: float = 1.0
var cooldown_mult: float = 1.0
## Seconds left of the recon mark (Hawk): visible through walls, takes more damage.
var marked_time: float = 0.0
var _saved_overlays: Dictionary = {}
var windup_mult: float = 1.0
var _throw_target: Vector3


## Must be called before adding the enemy to the tree.
func setup(p_data: EnemyData) -> void:
	data = p_data


## Turns this enemy into an elite (call before adding to the tree).
func make_elite(mod: StringName) -> void:
	elite_mod = mod
	match mod:
		&"armored":
			damage_taken_mult = 0.6
		&"swift":
			speed_mult = 1.4
			cooldown_mult = 0.7
			windup_mult = 0.85


func is_elite() -> bool:
	return elite_mod != &""


func _windup() -> float:
	return data.windup_time * windup_mult


func _ready() -> void:
	add_to_group("enemy")
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD | Layers.PLAYER | Layers.ENEMY
	var s: float = data.scale_factor * (1.12 if is_elite() else 1.0)
	height = 1.8 * s
	radius = 0.45 * s
	var col: CollisionShape3D = CollisionShape3D.new()
	if data.vehicle:
		height = 3.0
		radius = 1.6
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(2.4, 1.8, 4.2)
		col.shape = box
		col.position.y = 0.9
	else:
		var shape: CapsuleShape3D = CapsuleShape3D.new()
		shape.radius = radius
		shape.height = height
		col.shape = shape
		col.position.y = height * 0.5
	add_child(col)

	health = HealthComponent.new()
	health.max_health = data.max_health * (2.2 if is_elite() else 1.0) * RunManager.alert_health_mult(self is BossBase)
	speed_mult *= RunManager.alert_speed_mult()
	cooldown_mult /= RunManager.alert_speed_mult()
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	status = StatusEffects.new()
	status.enemy = self
	add_child(status)

	if data.vehicle:
		_build_vehicle()
	else:
		_build_visual(s)
		_build_hurtboxes(s)
	if is_elite():
		_decorate_elite()
	damage_taken_mult *= data.damage_taken
	if data.front_shield:
		# Riot / energy shield carried in front (frontal hits are blocked in Combat).
		var shield_mat: StandardMaterial3D = Util.material(data.accent_color.lightened(0.2), 1.2)
		var sh: MeshInstance3D = Util.add_box_mesh(_visual, Vector3(0.95, 1.45, 0.08) * s, Vector3(0.05, height * 0.5, -0.55 * s), shield_mat)
		sh.name = "Shield"
	if data.aura:
		# Officer: tall banner on the back so the player can spot (and focus) him.
		Util.add_box_mesh(_visual, Vector3(0.04, 1.4, 0.04), Vector3(-0.18, height + 0.3, 0.2), Util.material(Color(0.15, 0.15, 0.15)))
		Util.add_box_mesh(_visual, Vector3(0.5, 0.35, 0.03), Vector3(0.05, height + 0.8, 0.2), Util.material(data.accent_color, 1.5))
	if RunManager.stat(Stat.XRAY) > 0.0:
		enable_xray()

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
		_setup_model(data.model_scene.instantiate() as Node3D, s)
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
	if _gun_tip == null:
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


## Segmented soldier model (tools/blender/city_kit.py): recolors cloth/accent per enemy type,
## uses its "Muzzle" as gun tip and keeps references to limbs for procedural animation.
var _parts: Dictionary = {}
var _anim_phase: float = 0.0


func _setup_model(model: Node3D, s: float) -> void:
	_visual.add_child(model)
	model.scale = Vector3.ONE * s
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		_parts[mi.name] = mi
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			var mname: String = src.resource_name if src != null else ""
			match mname:
				"cloth":
					mi.set_surface_override_material(i, _body_mat)
				"cloth_dark":
					var dm: StandardMaterial3D = Util.material(data.body_color.darkened(0.4))
					mi.set_surface_override_material(i, dm)
				"accent":
					mi.set_surface_override_material(i, _visor_mat)
				_:
					if src is StandardMaterial3D:
						var c: Color = (src as StandardMaterial3D).albedo_color
						mi.set_surface_override_material(i, Util.stylized(Color(c.r, c.g, c.b)))
	var muzzle: Node3D = model.find_child("Muzzle", true, false) as Node3D
	if muzzle != null:
		_gun_tip = muzzle


## Walk cycle / aim pose for the segmented soldier.
func _animate_model(delta: float) -> void:
	if _parts.is_empty() or state == State.DEAD:
		return
	var speed: float = Vector2(velocity.x, velocity.z).length()
	var k: float = clampf(speed / 4.0, 0.0, 1.2)
	_anim_phase += delta * (4.0 + speed * 2.2)
	var swing: float = sin(_anim_phase) * 0.7 * k
	if _parts.has("Leg_L"):
		(_parts["Leg_L"] as Node3D).rotation.x = swing
		(_parts["Leg_R"] as Node3D).rotation.x = -swing
	if _parts.has("Arm_L"):
		(_parts["Arm_L"] as Node3D).rotation.x = -swing * 0.25
	if _parts.has("Torso"):
		var t: Node3D = _parts["Torso"]
		t.rotation.y = sin(_anim_phase) * 0.08 * k
		# Lean forward when charging, recoil-ish shake when attacking.
		var lean: float = 0.35 if state == State.CHARGE else (0.08 * k)
		if state == State.ATTACK:
			lean -= 0.05 + randf() * 0.03
		t.rotation.x = lerpf(t.rotation.x, lean, 1.0 - exp(-10.0 * delta))
	if _parts.has("Hips") and data.behavior != EnemyData.Behavior.DRONE:
		(_parts["Hips"] as Node3D).position.y = absf(sin(_anim_phase)) * 0.04 * k
	for i: int in 4:
		var key: String = "Rotor%d" % i
		if i == 0 and _parts.has("Rotor"):
			(_parts["Rotor"] as Node3D).rotation.y += delta * 25.0
			if _parts.has("TailRotor"):
				(_parts["TailRotor"] as Node3D).rotation.x += delta * 35.0
		if _parts.has(key):
			(_parts[key] as Node3D).rotation.y += delta * 40.0


## Armed pickup truck ("technical"): rusty truck with a gunner on a mounted machine gun.
func _build_vehicle() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	_body_mat = Util.material(data.body_color).duplicate() as StandardMaterial3D
	_visor_mat = StandardMaterial3D.new()
	_visor_mat.albedo_color = data.accent_color
	_visor_mat.emission_enabled = true
	_visor_mat.emission = data.accent_color
	_visor_mat.emission_energy_multiplier = 1.5
	var dark: StandardMaterial3D = Util.material(Color(0.12, 0.12, 0.12))
	var accent: StandardMaterial3D = Util.material(data.accent_color.darkened(0.1))
	Util.add_box_mesh(_visual, Vector3(2.4, 0.9, 4.2), Vector3(0, 0.95, 0), _body_mat)
	Util.add_box_mesh(_visual, Vector3(2.2, 1.0, 1.6), Vector3(0, 1.85, -1.1), _body_mat)
	Util.add_box_mesh(_visual, Vector3(2.0, 0.5, 0.05), Vector3(0, 2.0, -1.92), Util.material(Color(0.4, 0.6, 0.7)))
	Util.add_box_mesh(_visual, Vector3(2.5, 0.25, 0.3), Vector3(0, 0.7, -2.15), accent)
	for x: float in [-1.15, 1.15]:
		for z: float in [-1.4, 1.4]:
			var w: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.45
			cm.bottom_radius = 0.45
			cm.height = 0.35
			w.mesh = cm
			w.material_override = dark
			w.rotation.z = PI * 0.5
			w.position = Vector3(x, 0.45, z)
			_visual.add_child(w)
	# Mounted gun + gunner
	Util.add_box_mesh(_visual, Vector3(0.15, 0.8, 0.15), Vector3(0, 1.8, 0.6), dark)
	Util.add_box_mesh(_visual, Vector3(0.18, 0.2, 1.3), Vector3(0, 2.25, 0.1), dark)
	Util.add_box_mesh(_visual, Vector3(0.7, 0.5, 0.06), Vector3(0, 2.3, -0.3), accent)
	var gunner: MeshInstance3D = MeshInstance3D.new()
	var gm: CapsuleMesh = CapsuleMesh.new()
	gm.radius = 0.35
	gm.height = 1.2
	gunner.mesh = gm
	gunner.material_override = Util.material(Color(0.22, 0.24, 0.3))
	gunner.position = Vector3(0, 2.0, 1.2)
	_visual.add_child(gunner)
	var head: MeshInstance3D = MeshInstance3D.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.22
	hm.height = 0.44
	head.mesh = hm
	head.material_override = Util.material(Color(0.22, 0.24, 0.3))
	head.position = Vector3(0, 2.78, 1.2)
	_visual.add_child(head)
	Util.add_box_mesh(_visual, Vector3(0.32, 0.08, 0.12), Vector3(0, 2.8, 1.03), _visor_mat)
	_gun_tip = Node3D.new()
	_gun_tip.position = Vector3(0, 2.25, -0.6)
	_visual.add_child(_gun_tip)
	_health_bar = MeshInstance3D.new()
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(1.6, 0.14)
	_health_bar.mesh = qm
	var bar_mat: ShaderMaterial = ShaderMaterial.new()
	bar_mat.shader = HEALTH_BAR_SHADER
	_health_bar.material_override = bar_mat
	_health_bar.position.y = 3.5
	_health_bar.visible = false
	add_child(_health_bar)
	# Hurtboxes: armored chassis (reduced damage), exposed gunner head (critical)
	var body: Hurtbox = Hurtbox.new()
	var bs: BoxShape3D = BoxShape3D.new()
	bs.size = Vector3(2.5, 2.0, 4.3)
	var bc: CollisionShape3D = CollisionShape3D.new()
	bc.shape = bs
	bc.position.y = 1.1
	body.add_child(bc)
	body.health = health
	body.enemy = self
	body.damage_multiplier = 0.8
	add_child(body)
	_hurtboxes.append(body)
	var gunner_box: Hurtbox = Hurtbox.new()
	var gs: CapsuleShape3D = CapsuleShape3D.new()
	gs.radius = 0.4
	gs.height = 1.3
	var gc: CollisionShape3D = CollisionShape3D.new()
	gc.shape = gs
	gc.position = Vector3(0, 2.1, 1.2)
	gunner_box.add_child(gc)
	gunner_box.health = health
	gunner_box.enemy = self
	gunner_box.damage_multiplier = 1.2
	add_child(gunner_box)
	_hurtboxes.append(gunner_box)
	var hb: Hurtbox = Hurtbox.new()
	var hs: SphereShape3D = SphereShape3D.new()
	hs.radius = 0.28
	var hc: CollisionShape3D = CollisionShape3D.new()
	hc.shape = hs
	hc.position = Vector3(0, 2.78, 1.2)
	hb.add_child(hc)
	hb.health = health
	hb.enemy = self
	hb.is_weak_point = true
	add_child(hb)
	_hurtboxes.append(hb)


## Elite look: glowing outline + name tag.
func _decorate_elite() -> void:
	var outline: StandardMaterial3D = StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.cull_mode = BaseMaterial3D.CULL_FRONT
	outline.grow = true
	outline.grow_amount = 0.05
	outline.albedo_color = Color(2.0, 1.4, 0.2)
	for c: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_overlay = outline
	var tag: Label3D = Label3D.new()
	tag.text = "★ %s — %s" % [tr("ELITE"), tr("ELITE_" + String(elite_mod).to_upper())]
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.fixed_size = true
	tag.pixel_size = 0.0008
	tag.font_size = 30
	tag.outline_size = 8
	tag.modulate = Color(1.0, 0.8, 0.2)
	tag.no_depth_test = false
	tag.position.y = height + 0.65
	add_child(tag)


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
	if data.behavior == EnemyData.Behavior.DRONE:
		pass
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	_los_timer -= delta
	if _los_timer <= 0.0:
		_los = _check_los()
		_los_timer = 0.2
	var to_player: Vector3 = Util.flat(player.global_position - global_position)
	_telegraph = 0.0
	if marked_time > 0.0:
		marked_time -= delta
		if marked_time <= 0.0:
			_unmark()
	# Invisible player (Flicker): regular enemies lose track and hold position. Bosses keep going.
	var lost: bool = player.is_cloaked() and not (self is BossBase)
	if lost and state == State.WINDUP:
		_enter(State.CHASE)
	if player.health.is_dead or status.is_shocked() or lost:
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
			elif data.behavior == EnemyData.Behavior.DRONE:
				_drone_move(delta, to_player)
				if _los and dist <= data.attack_range and _cooldown <= 0.0:
					_enter(State.WINDUP)
			else:
				var target: Vector3 = _tactical_target(dist, to_player, delta) if data.behavior == EnemyData.Behavior.TACTICAL else _ranged_target(dist, to_player, delta)
				var spd: float = data.move_speed * (1.3 if _retreating else 1.0) * (1.15 if _buff_time > 0.0 else 1.0)
				_set_hvel(_nav_velocity(target, spd), delta)
				_face(to_player, delta)
				# Grenade when the player hides too long.
				if data.can_grenade and _no_los_time > 3.0 and _cooldown <= 0.0 and dist < 25.0:
					_throwing_grenade = true
					_no_los_time = 0.0
					_enter(State.WINDUP)
				elif _los and dist <= data.attack_range and _cooldown <= 0.0:
					_throwing_grenade = false
					_enter(State.WINDUP)
		State.WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 2.0)
			_telegraph = _state_time / _windup()
			if _state_time >= _windup():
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
				_cooldown = data.attack_cooldown * cooldown_mult * randf_range(0.8, 1.25)
				_enter(State.CHASE)
		State.CHARGE_WINDUP:
			_set_hvel(Vector3.ZERO, delta)
			_face(to_player, delta * 3.0)
			_telegraph = _state_time / (_windup() * 1.3)
			if _state_time >= _windup() * 1.3:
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
				_cooldown = data.attack_cooldown * cooldown_mult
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
	# Thrower: pick the landing spot now (slightly leading the player) and mark it on the ground.
	if s == State.WINDUP and (data.behavior == EnemyData.Behavior.THROWER or _throwing_grenade) and player != null:
		var lead: Vector3 = Util.flat(player.velocity) * 0.5
		_throw_target = player.global_position + lead
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_throw_target + Vector3.UP * 2.0, _throw_target + Vector3.DOWN * 6.0, Layers.WORLD)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			_throw_target = hit["position"]
		GroundMarker.spawn(get_parent(), _throw_target, 3.5 if _throwing_grenade else data.zone_radius, _windup() + data.throw_time)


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
	return dir.normalized() * speed * speed_mult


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
	if data.behavior == EnemyData.Behavior.THROWER or _throwing_grenade:
		_throw()
		return
	if data.melee_attack:
		# Bite / punch: hits only if the player is still close after the telegraph.
		if Util.flat(player.global_position - global_position).length() < radius + 1.6:
			player.take_damage(DamageInfo.make(data.melee_damage * _damage_mult(), self, global_position))
			player.apply_knockback(Util.flat(player.global_position - global_position).normalized() * 6.0)
		AudioManager.play_3d(&"hit", global_position + Vector3.UP, -2.0)
		return
	var from: Vector3 = _gun_tip.global_position
	var dir: Vector3 = (_aim_point() - from).normalized()
	for i: int in maxi(1, data.pellets):
		Fx.enemy_projectile(from, Util.spread_dir(dir, data.spread_deg) * data.projectile_speed, data.damage * _damage_mult(), self, data.explode_radius, data.projectile_color)
	AudioManager.play_3d(&"enemy_shot", from, -2.0 + (4.0 if data.explode_radius > 0.0 else 0.0))


# --- Faction features (phase 5) ---------------------------------------------------------------

var _throwing_grenade: bool = false
var _no_los_time: float = 0.0
var _role_flank: bool = false
var _role_set: bool = false
var _retreating: bool = false
var _buff_time: float = 0.0
var _support_timer: float = 4.0
var _drones_spawned: int = 0
var _cover_target: Vector3 = Vector3.INF
var _cover_timer: float = 0.0


func _damage_mult() -> float:
	return (1.25 if _buff_time > 0.0 else 1.0) * RunManager.alert_damage_mult()


## Officer aura, technician support, timers. Called every physics frame.
func _faction_update(delta: float) -> void:
	_buff_time = maxf(0.0, _buff_time - delta)
	_no_los_time = 0.0 if _los else _no_los_time + delta
	if data.aura and Engine.get_physics_frames() % 15 == 0:
		for n: Node in get_tree().get_nodes_in_group("enemy"):
			var e: Enemy = n as Enemy
			if e != self and e.state != State.DEAD and e.global_position.distance_to(global_position) < 11.0:
				e._buff_time = 0.6
	if data.support:
		_support_timer -= delta
		if _support_timer <= 0.0:
			_support_timer = 7.0
			for n: Node in get_tree().get_nodes_in_group("enemy"):
				var e: Enemy = n as Enemy
				if e != self and e.state != State.DEAD and e.global_position.distance_to(global_position) < 9.0:
					e.health.heal(30.0)
					Fx.impact(e.global_position + Vector3.UP * e.height, Vector3.UP, Color(0.3, 1.0, 0.6))
			var room: Room = get_parent() as Room
			if room != null and _drones_spawned < 2:
				_drones_spawned += 1
				room.spawn_reinforcements(["drone"])


## Tactical position: cover facing away from the player, or a flanking spot.
func _tactical_target(dist: float, to_player: Vector3, delta: float) -> Vector3:
	if not _role_set:
		_role_set = true
		var room: Room = get_parent() as Room
		var ratio: float = room.flank_ratio() if room != null else 0.2
		_role_flank = RunManager.loot_rng.randf() < ratio
	# Retreat when badly hurt (once).
	if health.ratio() < 0.3 and not _retreating:
		_retreating = true
		_cover_target = Vector3.INF
		_cover_timer = 0.0
	if _role_flank and not _retreating:
		var side: Vector3 = to_player.normalized().cross(Vector3.UP) * _strafe_sign
		return player.global_position - to_player.normalized() * data.preferred_distance * 0.6 + side * data.preferred_distance * 0.8
	_cover_timer -= delta
	if _cover_timer <= 0.0 or _cover_target == Vector3.INF:
		_cover_timer = 2.5
		_cover_target = _find_cover(_retreating)
	if _cover_target == Vector3.INF:
		return _ranged_target(dist, to_player, delta)
	return _cover_target


func _find_cover(far: bool) -> Vector3:
	var room: Room = get_parent() as Room
	if room == null:
		return Vector3.INF
	var best: Vector3 = Vector3.INF
	var best_score: float = INF
	for c: AABB in room.cover_boxes():
		var center: Vector3 = c.get_center()
		var away: Vector3 = Util.flat(center - player.global_position).normalized()
		var spot: Vector3 = Vector3(center.x, room.global_position.y, center.z) + away * (maxf(c.size.x, c.size.z) * 0.5 + 0.9)
		var d_player: float = spot.distance_to(player.global_position)
		if d_player < 6.0:
			continue
		var score: float = spot.distance_to(global_position) + absf(d_player - (data.preferred_distance + (8.0 if far else 0.0))) * 0.8
		if score < best_score:
			best_score = score
			best = spot
	return best


func _update_visuals(delta: float) -> void:
	_faction_update(delta)
	_update_visuals_base(delta)


## Molotov: lobbed bottle that leaves a burning zone where the marker was.
func _throw() -> void:
	var p: LobbedProjectile = LobbedProjectile.new()
	p.start = _gun_tip.global_position + Vector3.UP * 0.3
	p.target = _throw_target
	p.flight_time = data.throw_time
	p.arc_height = 3.0 + p.start.distance_to(_throw_target) * 0.15
	get_parent().add_child(p)
	AudioManager.play_3d(&"throw", p.start, -2.0)
	var dps: float = data.zone_dps
	var r: float = data.zone_radius
	var dur: float = data.zone_duration
	var parent: Node = get_parent()
	var zone: EnemyData.Zone = EnemyData.Zone.EXPLOSION if _throwing_grenade else data.zone_type
	if _throwing_grenade:
		r = 3.5
		_burst_left = 0
		_throwing_grenade = false
	p.color = Color(0.9, 0.9, 0.95) if zone == EnemyData.Zone.FLASH else (Color(0.4, 0.5, 0.3) if zone == EnemyData.Zone.EXPLOSION else Color(1.0, 0.5, 0.1))
	p.landed.connect(EnemyThrows.on_landed.bind(zone, r, dps, dur, parent))


## Flying drone: hovers around the player at its preferred distance.
func _drone_move(delta: float, to_player: Vector3) -> void:
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = randf_range(1.5, 3.0)
	var dist: float = to_player.length()
	var side: Vector3 = to_player.normalized().cross(Vector3.UP) * _strafe_sign
	var radial: Vector3 = to_player.normalized() * clampf(dist - data.preferred_distance, -1.0, 1.0)
	var desired: Vector3 = (side + radial).normalized() * data.move_speed
	var target_y: float = player.global_position.y + data.hover_height + sin(_state_time * 2.0) * 0.4
	velocity.x = move_toward(velocity.x, desired.x, 12.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 12.0 * delta)
	velocity.y = clampf((target_y - global_position.y) * 3.0, -4.0, 4.0)
	_face(to_player, delta)


func _update_visuals_base(delta: float) -> void:
	_animate_model(delta)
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


## Recon mark (Hawk's drone): silhouette through walls + bonus damage for `seconds`.
func mark(seconds: float) -> void:
	if marked_time <= 0.0 and RunManager.stat(Stat.XRAY) <= 0.0:
		_saved_overlays.clear()
		for c: Node in _visual.find_children("*", "MeshInstance3D", true, false):
			_saved_overlays[c] = (c as MeshInstance3D).material_overlay
		enable_xray()
	marked_time = maxf(marked_time, seconds)


func _unmark() -> void:
	if RunManager.stat(Stat.XRAY) > 0.0:
		return
	for c: Variant in _saved_overlays:
		if is_instance_valid(c):
			(c as MeshInstance3D).material_overlay = _saved_overlays[c]
	_saved_overlays.clear()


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
	if data.aura:
		# Officer down: the squad loses its coordination.
		for n: Node in get_tree().get_nodes_in_group("enemy"):
			var e: Enemy = n as Enemy
			if e != self and e.state != State.DEAD and e.get_parent() == get_parent():
				e.cooldown_mult *= 1.4
				e.windup_mult *= 1.15
				e._role_flank = false
		EventBus.banner.emit(tr("SQUAD_DISORGANIZED"))
	if is_elite():
		RunManager.award_helix(4)
	EventBus.enemy_killed.emit(self)
	Pickup.drop_random(get_parent(), global_position, 1.0 if is_elite() else data.loot_chance)
	Pickup.drop_money(get_parent(), global_position, data.money * (3 if is_elite() else 1))
	if elite_mod == &"volatile":
		# Telegraphed death explosion: red circle, then boom.
		var pos: Vector3 = global_position
		var parent: Node = get_parent()
		GroundMarker.spawn(parent, pos, 3.5, 0.9)
		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			Fx.explosion(pos + Vector3.UP * 0.5, 3.5, Color(1.0, 0.4, 0.1), 0.3)
			AudioManager.play_3d(&"explosion", pos)
			var p: Player = parent.get_tree().get_first_node_in_group("player") as Player
			if p != null and p.global_position.distance_to(pos) < 3.5:
				p.take_damage(DamageInfo.make(25.0, null, pos)))
	if RunManager.loot_rng.randf() < 0.04:
		var w: Pickup = Pickup.create(Pickup.Kind.WEAPON, WeaponInstance.roll_random(RunManager.loot_rng, 0.2))
		get_parent().add_child(w)
		w.global_position = global_position + Vector3(0, 0.8, 0)
	var tw: Tween = create_tween()
	tw.tween_property(_visual, "rotation:x", PI * 0.5, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.8)
	tw.tween_property(_visual, "scale", Vector3(0.01, 0.01, 0.01), 0.3)
	tw.tween_callback(queue_free)


## True when hits from the front are blocked (riot shield, boss shield phase).
func blocks_front() -> bool:
	return data.front_shield
