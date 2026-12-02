class_name SectorGenerator
## Builds the room sequence of a sector from a seed:
## start -> 4..6 random combat rooms -> merchant -> boss.
## Randomizes room order, decor variants (optional covers, tint), waves and enemy spawns.

const SECTOR_DIR: String = "res://data/rooms/sector1"
## Enemy pool of the sector: id -> weight. Threat cost comes from EnemyData.threat.
const ENEMY_POOL: Dictionary = {"thug": 3.0, "rifleman": 2.0, "charger": 1.5, "molotov": 1.3, "sniper": 0.9, "technical": 0.35}
## Max of each enemy per wave (keeps waves readable).
const MAX_PER_WAVE: Dictionary = {"sniper": 2, "technical": 1, "molotov": 2}
## First room index (0-based among combat rooms) where an enemy can appear.
const MIN_DEPTH: Dictionary = {"technical": 2, "sniper": 1}


static func generate(rng: RandomNumberGenerator) -> Array[RoomData]:
	var start: RoomData = null
	var merchant: RoomData = null
	var boss: RoomData = null
	var combat: Array[RoomData] = []
	for r: Resource in Database.load_dir(SECTOR_DIR):
		var rd: RoomData = r as RoomData
		match rd.kind:
			RoomData.Kind.START: start = rd
			RoomData.Kind.MERCHANT: merchant = rd
			RoomData.Kind.BOSS: boss = rd
			_: combat.append(rd)
	# Shuffle with the run RNG (Array.shuffle would use the global RNG).
	for i: int in range(combat.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: RoomData = combat[i]
		combat[i] = combat[j]
		combat[j] = tmp
	var count: int = mini(rng.randi_range(4, 6), combat.size())
	var result: Array[RoomData] = [start.duplicate(true) as RoomData]
	for i: int in count:
		result.append(_make_combat_room(combat[i], i, count, rng))
	result.append(merchant.duplicate(true) as RoomData)
	result.append(boss.duplicate(true) as RoomData)
	return result


static func _make_combat_room(template: RoomData, depth: int, count: int, rng: RandomNumberGenerator) -> RoomData:
	var rd: RoomData = template.duplicate(true) as RoomData
	# Decor variants
	for c: AABB in template.optional_covers:
		if rng.randf() < 0.5:
			rd.covers.append(c)
	rd.optional_covers.clear()
	var tint: float = rng.randf_range(-0.06, 0.06)
	rd.floor_color = rd.floor_color.lightened(tint) if tint > 0.0 else rd.floor_color.darkened(-tint)
	rd.cover_color = rd.cover_color.lerp(Color(rng.randf(), rng.randf() * 0.6, rng.randf() * 0.3), 0.15)
	# Waves from a threat budget that grows with depth.
	var waves_count: int = 2 if depth < count / 2 else 3
	var budget: int = 5 + depth * 2
	rd.waves.clear()
	for w: int in waves_count:
		var wave_budget: int = budget + w
		var ids: PackedStringArray = PackedStringArray()
		while wave_budget > 0 and ids.size() < 6:
			var id: String = _pick_enemy(rng, wave_budget, ids, depth)
			if id == "":
				break
			ids.append(id)
			wave_budget -= _threat(id)
		rd.waves.append(",".join(ids))
	return rd


static func _pick_enemy(rng: RandomNumberGenerator, budget: int, current: PackedStringArray, depth: int) -> String:
	var ids: Array[String] = []
	var weights: Array[float] = []
	var total: float = 0.0
	for id: String in ENEMY_POOL:
		if int(MIN_DEPTH.get(id, 0)) > depth:
			continue
		if MAX_PER_WAVE.has(id) and current.count(id) >= int(MAX_PER_WAVE[id]):
			continue
		if _threat(id) <= budget:
			ids.append(id)
			weights.append(ENEMY_POOL[id])
			total += float(ENEMY_POOL[id])
	if ids.is_empty():
		return ""
	var r: float = rng.randf() * total
	for i: int in ids.size():
		r -= weights[i]
		if r <= 0.0:
			return ids[i]
	return ids[0]


static func _threat(id: String) -> int:
	var ed: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
	return maxi(1, ed.threat)
