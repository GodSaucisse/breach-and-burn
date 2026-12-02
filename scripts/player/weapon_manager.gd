class_name WeaponManager
extends Node3D
## Two weapon slots, hitscan firing, reload, aim-down-sights and view model animation.
## Child of the player camera.

const SLOT_COUNT: int = 2
## View models are scaled down so they don't fill the screen.
const VIEW_SCALE: float = 0.7


class WeaponSlot:
	var data: WeaponData
	var mag: int = 0
	var reserve: int = 0

	func _init(p_data: WeaponData) -> void:
		data = p_data
		mag = p_data.magazine_size
		reserve = p_data.reserve_ammo

	func has_reserve() -> bool:
		return data.infinite_reserve or reserve > 0


var player: Player
var slots: Array[WeaponSlot] = []
var current: int = 0
var aim_progress: float = 0.0
var time_since_shot: float = 10.0
var reload_left: float = 0.0

var _cooldown: float = 0.0
var _draw_left: float = 0.0
var _bloom: float = 0.0
var _trigger_was_down: bool = false
var _view: Node3D
var _muzzle: Node3D
var _flash_mesh: MeshInstance3D
var _flash_light: OmniLight3D
var _flash_time: float = 0.0
var _kick: float = 0.0
var _sway: Vector2 = Vector2.ZERO
var _mouse_delta: Vector2 = Vector2.ZERO
var _sprint_blend: float = 0.0


func setup(p: Player) -> void:
	player = p
	slots.resize(SLOT_COUNT)
	_flash_mesh = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	_flash_mesh.mesh = sm
	var fm: StandardMaterial3D = StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(3.0, 2.2, 1.0)
	_flash_mesh.material_override = fm
	_flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flash_mesh.visible = false
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = Color(1.0, 0.75, 0.4)
	_flash_light.omni_range = 6.0
	_flash_light.light_energy = 0.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_delta += (event as InputEventMouseMotion).relative


# --- Public API ----------------------------------------------------------------------

func current_slot() -> WeaponSlot:
	if slots.is_empty():
		return null
	return slots[current]


func current_data() -> WeaponData:
	var s: WeaponSlot = current_slot()
	return s.data if s != null else null


## Gives a weapon. Fills an empty slot, or replaces the equipped weapon.
## Returns the replaced WeaponData (to drop on the ground) or null.
func give(data: WeaponData) -> WeaponData:
	for i: int in SLOT_COUNT:
		if slots[i] == null:
			slots[i] = WeaponSlot.new(data)
			equip(i)
			return null
	var old: WeaponData = slots[current].data
	slots[current] = WeaponSlot.new(data)
	equip(current)
	return old


func equip(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT or slots[index] == null:
		return
	current = index
	reload_left = 0.0
	_draw_left = slots[index].data.draw_time
	_bloom = 0.0
	_build_view_model(slots[index].data)
	AudioManager.play(&"weapon_draw", -8.0)


## Refills a fraction of a magazine into the reserve of every weapon. Returns true if useful.
func add_ammo(mag_fraction: float) -> bool:
	var useful: bool = false
	for s: WeaponSlot in slots:
		if s == null or s.data.infinite_reserve:
			continue
		if s.reserve < s.data.reserve_ammo:
			s.reserve = mini(s.data.reserve_ammo, s.reserve + maxi(1, int(ceil(s.data.magazine_size * mag_fraction))))
			useful = true
	return useful


func is_aiming() -> bool:
	return aim_progress > 0.2


func is_scoped() -> bool:
	var d: WeaponData = current_data()
	return d != null and d.has_scope and aim_progress > 0.9


func get_aim_zoom() -> float:
	var d: WeaponData = current_data()
	return d.aim_zoom if d != null else 1.0


func get_sensitivity_scale() -> float:
	return lerpf(1.0, 1.0 / get_aim_zoom(), aim_progress)


func get_move_speed_mult() -> float:
	return lerpf(1.0, 0.6, aim_progress)


## Current spread cone in degrees (used for firing and the crosshair).
func get_spread_deg() -> float:
	var d: WeaponData = current_data()
	if d == null:
		return 0.0
	var base: float = lerpf(d.spread_hip, d.spread_aim, aim_progress)
	var hs: float = Vector2(player.velocity.x, player.velocity.z).length()
	var move: float = d.spread_move_add * clampf(hs / player.walk_speed, 0.0, 1.5) * (1.0 - aim_progress * 0.7)
	var air: float = 0.0 if player.is_on_floor() else d.spread_move_add * 1.5
	return base + move + air + _bloom


# --- Update --------------------------------------------------------------------------

func _process(delta: float) -> void:
	var slot: WeaponSlot = current_slot()
	if slot == null or player.health.is_dead:
		return
	var d: WeaponData = slot.data
	_cooldown -= delta
	time_since_shot += delta
	_draw_left = maxf(0.0, _draw_left - delta)
	_bloom = maxf(0.0, _bloom - d.spread_recovery * delta * (1.0 if time_since_shot > 0.15 else 0.2))

	# Weapon switching
	if Input.is_action_just_pressed("weapon_next") or Input.is_action_just_pressed("weapon_prev"):
		_switch_to((current + 1) % SLOT_COUNT)
	elif Input.is_action_just_pressed("weapon_1"):
		_switch_to(0)
	elif Input.is_action_just_pressed("weapon_2"):
		_switch_to(1)
	slot = current_slot()
	d = slot.data

	# Reload
	if reload_left > 0.0:
		reload_left -= delta
		if reload_left <= 0.0:
			_finish_reload(slot)
	elif Input.is_action_just_pressed("reload"):
		start_reload()

	# Aim
	var want_aim: bool = Input.is_action_pressed("aim") and reload_left <= 0.0 and _draw_left <= 0.0
	aim_progress = move_toward(aim_progress, 1.0 if want_aim else 0.0, delta / maxf(0.01, d.aim_time))

	# Fire
	var trigger: bool = Input.is_action_pressed("fire")
	var just_pulled: bool = trigger and not _trigger_was_down
	_trigger_was_down = trigger
	if trigger:
		player.notify_fired()
	var ready_to_fire: bool = _cooldown <= 0.0 and reload_left <= 0.0 and _draw_left <= 0.0 and not player.is_mantling
	if trigger and ready_to_fire and (d.fire_mode == WeaponData.FireMode.AUTO or just_pulled):
		if slot.mag > 0:
			_fire(slot)
		elif just_pulled:
			AudioManager.play(&"empty", -6.0)
			start_reload()
	# Auto reload on empty magazine
	if slot.mag == 0 and reload_left <= 0.0 and _cooldown <= 0.0 and slot.has_reserve():
		start_reload()

	_animate(delta, d)


func _switch_to(index: int) -> void:
	if index != current and slots[index] != null:
		equip(index)


func start_reload() -> void:
	var slot: WeaponSlot = current_slot()
	if slot == null or reload_left > 0.0 or slot.mag >= slot.data.magazine_size or not slot.has_reserve():
		return
	reload_left = slot.data.reload_time
	AudioManager.play(&"reload", -4.0)


func _finish_reload(slot: WeaponSlot) -> void:
	reload_left = 0.0
	var needed: int = slot.data.magazine_size - slot.mag
	if slot.data.infinite_reserve:
		slot.mag = slot.data.magazine_size
	else:
		var taken: int = mini(needed, slot.reserve)
		slot.mag += taken
		slot.reserve -= taken


func _fire(slot: WeaponSlot) -> void:
	var d: WeaponData = slot.data
	slot.mag -= 1
	_cooldown = 1.0 / d.fire_rate
	time_since_shot = 0.0
	var cam: Camera3D = player.camera
	var origin: Vector3 = cam.global_position
	var spread: float = get_spread_deg()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var muzzle_pos: Vector3 = _muzzle.global_position if _muzzle != null else origin
	# Accumulate damage per target so a shotgun blast shows one number per enemy.
	var hits: Dictionary = {}
	for i: int in maxi(1, d.pellets):
		var dir: Vector3 = Util.cone_in_basis(cam.global_basis, spread)
		var to: Vector3 = origin + dir * d.max_range
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, to, Layers.WORLD | Layers.ENEMY_HURTBOX, [player.get_rid()])
		q.collide_with_areas = true
		var hit: Dictionary = space.intersect_ray(q)
		var end: Vector3 = to
		if not hit.is_empty():
			end = hit["position"]
			var col: Object = hit["collider"]
			if col is Hurtbox and (col as Hurtbox).health != null and not (col as Hurtbox).health.is_dead:
				var hb: Hurtbox = col
				var dist: float = origin.distance_to(end)
				var falloff: float = 1.0
				if dist > d.falloff_start:
					falloff = lerpf(1.0, d.falloff_min, clampf((dist - d.falloff_start) / maxf(1.0, d.max_range - d.falloff_start), 0.0, 1.0))
				var dmg: float = d.damage * falloff * hb.damage_multiplier
				if hb.is_weak_point:
					dmg *= d.crit_multiplier
				var entry: Dictionary = hits.get(hb.health, {"damage": 0.0, "crit": false, "pos": end, "box": hb})
				entry["damage"] = float(entry["damage"]) + dmg
				entry["crit"] = bool(entry["crit"]) or hb.is_weak_point
				hits[hb.health] = entry
				Fx.impact(end, hit["normal"], Color(1.0, 0.35, 0.15))
			else:
				Fx.impact(end, hit["normal"], Color(0.95, 0.85, 0.65))
		Fx.tracer(muzzle_pos, end, d.tracer_color)
	for h: HealthComponent in hits:
		var e: Dictionary = hits[h]
		var crit: bool = e["crit"]
		var info: DamageInfo = DamageInfo.make(e["damage"], player, e["pos"], crit)
		h.apply_damage(info)
		Fx.damage_number(e["pos"], e["damage"], crit)
		EventBus.enemy_hit.emit(crit, h.is_dead)
		if h.is_dead:
			AudioManager.play(&"kill", -2.0, 0.0)
		elif crit:
			AudioManager.play(&"hit_crit", -4.0, 0.0)
		else:
			AudioManager.play(&"hit", -6.0, 0.0)
	AudioManager.play(d.sound, -2.0)
	player.apply_recoil(d.recoil_pitch * (1.0 - 0.4 * aim_progress), d.recoil_yaw, d.recoil_recovery)
	player.add_trauma(d.shake)
	_bloom = minf(_bloom + d.spread_per_shot, d.spread_max_bloom)
	_kick = d.kick_back
	_flash_time = 0.05


# --- View model ------------------------------------------------------------------------

func _build_view_model(d: WeaponData) -> void:
	if _flash_mesh.get_parent() != null:
		_flash_mesh.get_parent().remove_child(_flash_mesh)
		_flash_light.get_parent().remove_child(_flash_light)
	if _view != null:
		_view.queue_free()
	_view = WeaponModels.build(d)
	WeaponModels.disable_shadows(_view)
	_view.scale = Vector3.ONE * VIEW_SCALE
	add_child(_view)
	_muzzle = _view.get_node("Muzzle") as Node3D
	_muzzle.add_child(_flash_mesh)
	_muzzle.add_child(_flash_light)
	_view.position = d.view_offset + Vector3(0, -0.3, 0)


func _animate(delta: float, d: WeaponData) -> void:
	if _view == null:
		return
	var smooth: float = 1.0 - exp(-18.0 * delta)
	# Sway from mouse movement
	var target_sway: Vector2 = (-_mouse_delta * 0.0007).limit_length(0.06) * (1.0 - aim_progress * 0.8)
	_mouse_delta = Vector2.ZERO
	_sway = _sway.lerp(target_sway, smooth * 0.5)
	# Bob
	var hs: float = Vector2(player.velocity.x, player.velocity.z).length()
	var amp: float = clampf(hs / player.walk_speed, 0.0, 1.5) * (1.0 - aim_progress * 0.9) if player.is_on_floor() else 0.0
	var bob: Vector3 = Vector3(sin(player.bob_time) * 0.012, -absf(cos(player.bob_time)) * 0.014, 0.0) * amp
	# Aim position: weapon centered under the line of sight
	var ads: Vector3 = Vector3(0.0, (-d.body_size.y * 0.5 - 0.045) * VIEW_SCALE, -0.28)
	var pos: Vector3 = d.view_offset.lerp(ads, ease(aim_progress, -2.0))
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
	pos += bob + Vector3(_sway.x, _sway.y, _kick)
	var rot: Vector3 = Vector3(_kick * 1.5, _sway.x * 2.0, _sway.x * 1.5)
	# Sprint pose
	_sprint_blend = lerpf(_sprint_blend, 1.0 if player.is_sprinting else 0.0, smooth * 0.6)
	pos += Vector3(-0.05, -0.03, 0.02) * _sprint_blend
	rot += Vector3(-0.25, 0.6, 0.15) * _sprint_blend
	# Reload / draw dips
	if reload_left > 0.0:
		var p: float = 1.0 - reload_left / d.reload_time
		var dip: float = sin(p * PI)
		pos.y -= 0.12 * dip
		rot.x -= 0.4 * dip
		rot.z += 0.6 * dip
	if _draw_left > 0.0:
		var k: float = _draw_left / maxf(0.01, d.draw_time)
		pos.y -= 0.25 * k
		rot.x -= 0.7 * k
	_view.position = pos
	_view.rotation = rot
	_view.visible = not is_scoped()
	# Muzzle flash
	_flash_time -= delta
	var flashing: bool = _flash_time > 0.0 and not is_scoped()
	_flash_mesh.visible = flashing
	if flashing:
		_flash_mesh.scale = Vector3.ONE * randf_range(0.8, 1.5)
	_flash_light.light_energy = 3.0 if _flash_time > 0.0 else 0.0
