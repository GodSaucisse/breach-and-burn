class_name WeaponManager
extends Node3D
## Two weapon slots, hitscan firing (with bonuses: fire, shock, pierce, ricochet, explosions,
## legendary effects), reload, aim-down-sights and view model animation. Child of the player camera.

const SLOT_COUNT: int = 2
## View models are scaled down so they don't fill the screen.
const VIEW_SCALE: float = 0.7
const RICOCHET_DAMAGE: float = 0.7
const PIERCE_DAMAGE: float = 0.8

const TUCK_DISTANCE: float = 0.95
var _tuck: float = 0.0
var player: Player
var slots: Array[WeaponInstance] = []
var current: int = 0
var aim_progress: float = 0.0
var time_since_shot: float = 10.0
var reload_left: float = 0.0

var _cooldown: float = 0.0
var _draw_left: float = 0.0
var _bloom: float = 0.0
var _trigger_was_down: bool = false
var _shot_counter: int = 0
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

func current_slot() -> WeaponInstance:
	if slots.is_empty():
		return null
	return slots[current]


func current_data() -> WeaponData:
	var s: WeaponInstance = current_slot()
	return s.data if s != null else null


## Stat value combining run modifiers (perks, implants) and the equipped weapon's bonuses.
func wstat(stat: StringName, base: float = 0.0) -> float:
	var s: WeaponInstance = current_slot()
	return StatBlock.apply_both(RunManager.stats, s.stats if s != null else null, stat, base)


func magazine_size(w: WeaponInstance) -> int:
	return maxi(1, int(round(StatBlock.apply_both(RunManager.stats, w.stats, Stat.MAGAZINE, float(w.data.magazine_size)))))


## Gives a weapon. Fills an empty slot, or replaces the equipped weapon.
## Returns the replaced weapon (to drop on the ground) or null.
func give(w: WeaponInstance) -> WeaponInstance:
	w.mag = mini(w.mag, magazine_size(w)) if w.mag > 0 else magazine_size(w)
	for i: int in SLOT_COUNT:
		if slots[i] == null:
			slots[i] = w
			equip(i)
			return null
	var old: WeaponInstance = slots[current]
	slots[current] = w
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
	for s: WeaponInstance in slots:
		if s == null or s.data.infinite_reserve:
			continue
		if s.reserve < s.data.reserve_ammo:
			s.reserve = mini(s.data.reserve_ammo, s.reserve + maxi(1, int(ceil(magazine_size(s) * mag_fraction))))
			useful = true
	return useful


## Fully refills every weapon (shop).
func refill_all() -> void:
	for s: WeaponInstance in slots:
		if s != null:
			s.reserve = s.data.reserve_ammo
			s.mag = magazine_size(s)


## "Reflex loader" implant: instant reload of the equipped weapon.
func instant_reload() -> void:
	var s: WeaponInstance = current_slot()
	if s != null and s.mag < magazine_size(s):
		_finish_reload(s)
		AudioManager.play(&"reload", -6.0)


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
	var slot: WeaponInstance = current_slot()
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
	var slot: WeaponInstance = current_slot()
	if slot == null or reload_left > 0.0 or slot.mag >= magazine_size(slot) or not slot.has_reserve():
		return
	reload_left = slot.data.reload_time / maxf(0.1, wstat(Stat.RELOAD_SPEED, 1.0))
	AudioManager.play(&"reload", -4.0)


func reload_duration() -> float:
	var s: WeaponInstance = current_slot()
	return s.data.reload_time / maxf(0.1, wstat(Stat.RELOAD_SPEED, 1.0)) if s != null else 1.0


func _finish_reload(slot: WeaponInstance) -> void:
	reload_left = 0.0
	var size: int = magazine_size(slot)
	var needed: int = size - slot.mag
	if slot.data.infinite_reserve:
		slot.mag = size
	else:
		var taken: int = mini(needed, slot.reserve)
		slot.mag += taken
		slot.reserve -= taken


# --- Firing --------------------------------------------------------------------------

func _fire(slot: WeaponInstance) -> void:
	var d: WeaponData = slot.data
	var last_round: bool = slot.mag == 1
	if RunManager.loot_rng.randf() >= wstat(Stat.AMMO_SAVE):
		slot.mag -= 1
	var rate: float = d.fire_rate * wstat(Stat.FIRE_RATE, 1.0)
	if float(slot.mag) < magazine_size(slot) * 0.3:
		rate *= 1.0 + wstat(Stat.ENDMAG_RATE)
	_cooldown = 1.0 / rate
	time_since_shot = 0.0
	_shot_counter += 1

	var cam: Camera3D = player.camera
	var origin: Vector3 = cam.global_position
	var spread: float = get_spread_deg()
	var muzzle_pos: Vector3 = _muzzle.global_position if _muzzle != null else origin
	var pellet_damage: float = d.damage * wstat(Stat.DAMAGE, 1.0)
	var crit_mult: float = d.crit_multiplier * (1.0 + RunManager.stats.get_mult(Stat.CRIT_DAMAGE) + slot.stats.get_mult(Stat.CRIT_DAMAGE))
	var last_word: bool = last_round and wstat(Stat.LEG_LAST_WORD) > 0.0
	if last_word:
		pellet_damage *= 3.0
	# Accumulate damage per enemy so a shotgun blast gives one number per enemy.
	var hits: Dictionary = {}
	for i: int in maxi(1, d.pellets):
		var dir: Vector3 = Util.cone_in_basis(cam.global_basis, spread)
		_trace(origin, dir, d.max_range, pellet_damage, crit_mult, d, hits, muzzle_pos)
	for e: Enemy in hits:
		_resolve_hit(slot, e, hits[e], last_word)
	AudioManager.play(d.sound, -2.0)
	player.apply_recoil(d.recoil_pitch * (1.0 - 0.4 * aim_progress), d.recoil_yaw, d.recoil_recovery)
	player.add_trauma(d.shake)
	_bloom = minf(_bloom + d.spread_per_shot, d.spread_max_bloom)
	_kick = d.kick_back
	_flash_time = 0.05
	_eject_casing(d)


## One ray with pierce and ricochet. Fills `hits` {Enemy: {damage, crit, pos}}.
func _trace(origin: Vector3, dir: Vector3, max_range: float, damage: float, crit_mult: float, d: WeaponData, hits: Dictionary, tracer_from: Vector3) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var pierce_left: int = int(wstat(Stat.PIERCE))
	var bounces_left: int = int(wstat(Stat.RICOCHET))
	var exclude: Array[RID] = [player.get_rid()]
	var from: Vector3 = origin
	var range_left: float = max_range
	var tracer_start: Vector3 = tracer_from
	for step: int in 12:
		var to: Vector3 = from + dir * range_left
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.ENEMY_HURTBOX, exclude)
		q.collide_with_areas = true
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			Fx.tracer(tracer_start, to, d.tracer_color)
			return
		var pos: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		var col: Object = hit["collider"]
		range_left -= from.distance_to(pos)
		if col is Hurtbox and (col as Hurtbox).enemy != null:
			var hb: Hurtbox = col
			var dist: float = origin.distance_to(pos)
			var falloff: float = 1.0
			if dist > d.falloff_start:
				falloff = lerpf(1.0, d.falloff_min, clampf((dist - d.falloff_start) / maxf(1.0, d.max_range - d.falloff_start), 0.0, 1.0))
			var dmg: float = damage * falloff * hb.damage_multiplier
			if hb.is_weak_point:
				dmg *= crit_mult
			var entry: Dictionary = hits.get(hb.enemy, {"damage": 0.0, "crit": false, "pos": pos})
			entry["damage"] = float(entry["damage"]) + dmg
			entry["crit"] = bool(entry["crit"]) or hb.is_weak_point
			hits[hb.enemy] = entry
			Fx.impact(pos, normal, Color(1.0, 0.35, 0.15))
			# Never hit the same enemy twice with one ray.
			for b: Node in hb.enemy.find_children("*", "Hurtbox", false, false):
				exclude.append((b as Hurtbox).get_rid())
			if pierce_left <= 0:
				Fx.tracer(tracer_start, pos, d.tracer_color)
				return
			pierce_left -= 1
			damage *= PIERCE_DAMAGE
			from = pos
		else:
			Fx.impact_surface(pos, normal, col)
			Fx.tracer(tracer_start, pos, d.tracer_color)
			if bounces_left <= 0 or range_left < 1.0:
				return
			bounces_left -= 1
			dir = dir.bounce(normal).normalized()
			# Ricochets seek the closest visible enemy in front of the bounce.
			var target: Enemy = _closest_enemy_in_cone(pos, dir, 25.0, 45.0)
			if target != null:
				dir = ((target.global_position + Vector3.UP * target.height * 0.6) - pos).normalized()
			damage *= RICOCHET_DAMAGE
			from = pos + normal * 0.05
			tracer_start = from


func _closest_enemy_in_cone(pos: Vector3, dir: Vector3, max_dist: float, max_angle_deg: float) -> Enemy:
	var best: Enemy = null
	var best_d: float = max_dist
	for n: Node in get_tree().get_nodes_in_group("enemy"):
		var e: Enemy = n as Enemy
		if e.state == Enemy.State.DEAD:
			continue
		var to_e: Vector3 = (e.global_position + Vector3.UP * e.height * 0.6) - pos
		var dist: float = to_e.length()
		if dist < best_d and rad_to_deg(dir.angle_to(to_e)) < max_angle_deg:
			best_d = dist
			best = e
	return best


## Applies accumulated damage to one enemy and triggers on-hit / on-kill effects.
func _resolve_hit(slot: WeaponInstance, e: Enemy, entry: Dictionary, last_word: bool) -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	var dmg: float = entry["damage"]
	var crit: bool = entry["crit"]
	var pos: Vector3 = entry["pos"]
	if wstat(Stat.LEG_DRAGON) > 0.0:
		dmg *= 1.15
	var killed: bool = Combat.damage_enemy(e, dmg, player, pos, crit)
	EventBus.enemy_hit.emit(crit, killed)
	if killed:
		AudioManager.play(&"kill", -2.0, 0.0)
	elif crit:
		AudioManager.play(&"hit_crit", -4.0, 0.0)
	else:
		AudioManager.play(&"hit", -6.0, 0.0)
	# Lifesteal
	var lifesteal: float = wstat(Stat.LIFESTEAL)
	if lifesteal > 0.0:
		player.health.heal(dmg * lifesteal)
	# Fire / electricity
	if not killed and rng.randf() < wstat(Stat.BURN_CHANCE):
		e.status.ignite(maxf(8.0, slot.data.damage * 0.3))
	var storm: bool = wstat(Stat.LEG_STORM) > 0.0 and _shot_counter % 4 == 0
	if storm or rng.randf() < wstat(Stat.SHOCK_CHANCE):
		if not killed:
			e.status.shock(0.6)
		Combat.chain_lightning(e, maxf(10.0, dmg * 0.4), 3 if storm else 2)
		AudioManager.play_3d(&"zap", pos, -4.0)
	# Explosions
	var crit_boom: float = wstat(Stat.EXPLOSIVE_CRIT)
	if crit and crit_boom > 0.0:
		_explode(pos, 2.5, crit_boom)
	if last_word:
		_explode(pos, 3.5, slot.data.damage * 2.0)
	if killed:
		var boom: float = wstat(Stat.EXPLODE_ON_KILL)
		if boom > 0.0:
			_explode(e.global_position + Vector3.UP * e.height * 0.5, 3.5, boom)
		if wstat(Stat.LEG_RAIL) > 0.0:
			slot.mag = mini(slot.mag + 1, magazine_size(slot))


func _explode(pos: Vector3, radius: float, damage: float) -> void:
	Fx.explosion(pos, radius, Color(1.0, 0.5, 0.15), 0.15)
	AudioManager.play_3d(&"explosion", pos, -8.0)
	Combat.area_damage(pos, radius, damage, player)


# --- View model ------------------------------------------------------------------------

## Shell casing thrown to the right of the weapon (not for launchers / scoped view).
func _eject_casing(d: WeaponData) -> void:
	if _view == null or is_scoped():
		return
	var b: Basis = player.camera.global_basis
	var pos: Vector3 = _view.global_position + b.x * 0.04 + b.y * 0.06 - b.z * 0.12
	var dir: Vector3 = (b.x * 1.0 + b.y * 0.7 + b.z * 0.2).normalized()
	var shell: bool = d.pellets > 1
	var size: float = 1.6 if d.id == &"sniper" else 1.0
	Fx.casing(pos, dir, size, shell)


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
		var p: float = 1.0 - reload_left / reload_duration()
		var dip: float = sin(clampf(p, 0.0, 1.0) * PI)
		pos.y -= 0.12 * dip
		rot.x -= 0.4 * dip
		rot.z += 0.6 * dip
	if _draw_left > 0.0:
		var k: float = _draw_left / maxf(0.01, d.draw_time)
		pos.y -= 0.25 * k
		rot.x -= 0.7 * k
	# Wall tuck: pull the weapon back and down when standing against a wall, so it never clips through.
	var cam: Camera3D = player.camera
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * TUCK_DISTANCE, Layers.WORLD)
	var wall: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	var tuck_target: float = 0.0
	if not wall.is_empty():
		tuck_target = 1.0 - cam.global_position.distance_to(wall["position"]) / TUCK_DISTANCE
	_tuck = lerpf(_tuck, tuck_target, 1.0 - exp(-16.0 * delta))
	pos += Vector3(0.03, -0.1, 0.32) * _tuck
	rot += Vector3(0.35, 0.5, 0.2) * _tuck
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
