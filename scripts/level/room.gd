class_name Room
extends Node3D
## One combat room: locks its doors when the player enters, runs enemy waves,
## then opens the exit. Geometry is built by Level.

enum Status { IDLE, ACTIVE, CLEARED }

const SPAWN_TELEGRAPH: float = 0.9

var data: RoomData
var index: int = 0
var entrance_door: Door
var exit_door: Door
var status: Status = Status.IDLE
var rng: RandomNumberGenerator

var _wave: int = -1
var _pending_spawns: int = 0
var _alive: Array[Enemy] = []
var _next_wave_delay: float = -1.0


func is_boss_room() -> bool:
	return data.boss_id != &""


func _process(delta: float) -> void:
	if status != Status.ACTIVE or is_boss_room():
		return
	_alive = _alive.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.state != Enemy.State.DEAD)
	if _pending_spawns > 0 or not _alive.is_empty():
		return
	if _next_wave_delay < 0.0:
		_next_wave_delay = 0.8
	_next_wave_delay -= delta
	if _next_wave_delay <= 0.0:
		_next_wave_delay = -1.0
		if _wave + 1 < data.waves.size():
			_start_wave(_wave + 1)
		else:
			_clear()


func on_player_entered() -> void:
	if status != Status.IDLE:
		return
	if data.kind == RoomData.Kind.START or data.kind == RoomData.Kind.MERCHANT or (data.waves.is_empty() and not is_boss_room()):
		_clear(true)
		if data.kind == RoomData.Kind.MERCHANT:
			EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_MERCHANT")
		return
	status = Status.ACTIVE
	if entrance_door != null:
		entrance_door.close()
	EventBus.room_entered.emit(index)
	if is_boss_room():
		EventBus.subtitle.emit("SPEAKER_COMMANDER", SectorGenerator.sector(RunManager.sector_index).radio_boss)
		EventBus.banner.emit(tr("BANNER_BOSS"))
		EventBus.boss_defeated.connect(_on_boss_defeated, CONNECT_ONE_SHOT)
		get_tree().create_timer(1.2).timeout.connect(func() -> void:
			_spawn_enemy(data.boss_id, to_global(data.boss_spawn)))
	else:
		_next_wave_delay = 0.6


func _start_wave(w: int) -> void:
	_wave = w
	EventBus.wave_started.emit(index, w)
	EventBus.banner.emit(tr("BANNER_WAVE").format({"n": w + 1, "total": data.waves.size()}))
	var ids: PackedStringArray = data.waves[w].split(",", false)
	var points: Array[Vector3] = data.spawn_points.duplicate()
	for i: int in ids.size():
		if points.is_empty():
			points = data.spawn_points.duplicate()
		var id: StringName = StringName(ids[i].strip_edges())
		var ed: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
		var idx: int = rng.randi() % points.size()
		if ed != null and ed.prefers_high:
			# Snipers take the highest free spot (rooftops, platforms).
			for j: int in points.size():
				if points[j].y > points[idx].y:
					idx = j
		var p: Vector3 = points.pop_at(idx)
		if ed == null or not ed.vehicle:
			p += Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		var elite: StringName = &""
		if ed != null and ed.elite_allowed and RunManager.loot_rng.randf() < 0.06 + 0.04 * index + RunManager.alert_elite_bonus():
			elite = Enemy.ELITE_MODS[RunManager.loot_rng.randi() % Enemy.ELITE_MODS.size()]
		_telegraph_spawn(id, to_global(p), elite)


## Spawns extra enemies at random spawn points (used by the boss).
func spawn_reinforcements(ids: Array) -> void:
	for id: Variant in ids:
		var p: Vector3 = data.spawn_points[rng.randi() % data.spawn_points.size()]
		_telegraph_spawn(StringName(str(id)), to_global(p))


func _telegraph_spawn(id: StringName, pos: Vector3, elite: StringName = &"") -> void:
	_pending_spawns += 1
	Fx.spawn_marker(pos, SPAWN_TELEGRAPH, func() -> void:
		_pending_spawns -= 1
		if status == Status.ACTIVE:
			_spawn_enemy(id, pos, elite))


func _spawn_enemy(id: StringName, pos: Vector3, elite: StringName = &"") -> Enemy:
	var ed: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
	if ed == null:
		push_error("Unknown enemy id: %s" % id)
		return null
	var e: Enemy
	if ed.controller != null:
		e = ed.controller.new() as Enemy
	else:
		e = Enemy.new()
	e.setup(ed)
	if elite != &"":
		e.make_elite(elite)
		if RunManager.radio_once(&"elite"):
			EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_ELITE")
	add_child(e)
	e.global_position = pos + Vector3.UP * 0.1
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var d: Vector3 = Util.flat(player.global_position - pos)
		if d.length() > 0.1:
			e.rotation.y = atan2(-d.x, -d.z)
	_alive.append(e)
	return e


func _on_boss_defeated() -> void:
	for e: Enemy in _alive:
		if is_instance_valid(e) and e.state != Enemy.State.DEAD:
			e.health.apply_damage(DamageInfo.make(99999.0, null, e.global_position))
	_clear()


func _clear(silent: bool = false) -> void:
	status = Status.CLEARED
	if silent:
		open_exit()
		return
	AudioManager.play(&"room_clear", -2.0)
	RunManager.rooms_cleared += 1
	RunManager.award_helix(2)
	if not is_boss_room():
		EventBus.banner.emit(tr("BANNER_CLEARED"))
		EventBus.subtitle.emit("SPEAKER_TORCH", "TORCH_CLEAR_%d" % (RunManager.loot_rng.randi() % 3))
		_spawn_reward()
	# The game shows the perk choice, then calls open_exit().
	EventBus.room_cleared.emit(index)


func open_exit() -> void:
	if exit_door != null:
		exit_door.open()


## Room reward in the middle of the room: money, a weapon, or health + armor.
func _spawn_reward() -> void:
	var r: RandomNumberGenerator = RunManager.loot_rng
	var center: Vector3 = to_global(Vector3(0, 0.8, -data.size.y * 0.5))
	var roll: float = r.randf()
	if roll < 0.4:
		Pickup.drop_money(self, center, r.randi_range(20, 40) + index * 5)
	elif roll < 0.75:
		var w: Pickup = Pickup.create(Pickup.Kind.WEAPON, WeaponInstance.roll_random(r, 0.1 * index))
		add_child(w)
		w.global_position = center + Vector3(0, 0.3, 0)
	else:
		for k: Pickup.Kind in [Pickup.Kind.HEALTH, Pickup.Kind.ARMOR, Pickup.Kind.AMMO]:
			var p: Pickup = Pickup.create(k)
			add_child(p)
			p.global_position = center + Vector3(r.randf_range(-1.5, 1.5), 0, r.randf_range(-1.5, 1.5))


func kill_all() -> void:
	for e: Enemy in _alive:
		if is_instance_valid(e) and e.state != Enemy.State.DEAD:
			e.health.apply_damage(DamageInfo.make(99999.0, null, e.global_position))


## Cover boxes in world space (used by tactical AI).
func cover_boxes() -> Array[AABB]:
	var out: Array[AABB] = []
	for c: AABB in data.covers:
		out.append(AABB(to_global(c.position), c.size))
	return out


## Share of tactical units that flank (sector faction setting).
func flank_ratio() -> float:
	return SectorGenerator.sector(RunManager.sector_index).flank_ratio
