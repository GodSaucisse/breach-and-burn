class_name SectorGenerator
## Builds the room sequence of a sector from a seed:
## entry (start room for sector 1, rest area with the merchant for the others)
## -> N random combat rooms -> boss.
## Randomizes room order, decor variants (optional covers, tint), waves and enemy spawns.
## Sectors without their own combat layouts reuse the sector 1 layouts with their own palette.

const BASE_DIR: String = "res://data/rooms/sector1"
const SECTORS: Array[String] = [
	"res://data/sectors/s1_city.tres",
	"res://data/sectors/s2_base.tres",
	"res://data/sectors/s3_port.tres",
	"res://data/sectors/s4_helix.tres",
]


static func sector(index: int) -> SectorData:
	return load(SECTORS[clampi(index, 0, SECTORS.size() - 1)]) as SectorData


static func _rooms(dir: String) -> Dictionary:
	var out: Dictionary = {"combat": [] as Array[RoomData]}
	for r: Resource in Database.load_dir(dir):
		var rd: RoomData = r as RoomData
		match rd.kind:
			RoomData.Kind.START: out["start"] = rd
			RoomData.Kind.MERCHANT: out["merchant"] = rd
			RoomData.Kind.BOSS: out["boss"] = rd
			_: (out["combat"] as Array[RoomData]).append(rd)
	return out


static func generate(s: SectorData, rng: RandomNumberGenerator) -> Array[RoomData]:
	var base: Dictionary = _rooms(BASE_DIR)
	var own: Dictionary = _rooms(s.rooms_dir) if s.rooms_dir != BASE_DIR else base
	var combat: Array[RoomData] = own["combat"]
	var recolor: bool = combat.is_empty()
	if recolor:
		combat = (base["combat"] as Array[RoomData]).duplicate()
	# Shuffle with the run RNG (Array.shuffle would use the global RNG).
	for i: int in range(combat.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: RoomData = combat[i]
		combat[i] = combat[j]
		combat[j] = tmp
	var count: int = mini(rng.randi_range(s.combat_rooms_min, s.combat_rooms_max), combat.size())
	var entry: RoomData = (base["start"] if s.index == 0 else own.get("merchant", base["merchant"])) as RoomData
	var result: Array[RoomData] = [_apply_palette(entry.duplicate(true) as RoomData, s, s.index > 0)]
	for i: int in count:
		result.append(_apply_palette(_make_combat_room(combat[i], i, count, s, rng), s, recolor))
	var boss: RoomData = own.get("boss", base["boss"]) as RoomData
	result.append(_apply_palette(boss.duplicate(true) as RoomData, s, s.rooms_dir == BASE_DIR and s.index > 0))
	return result


static func _apply_palette(rd: RoomData, s: SectorData, force: bool) -> RoomData:
	if force:
		rd.floor_color = s.floor_color
		rd.wall_color = s.wall_color
		rd.cover_color = s.cover_color
	return rd


static func _make_combat_room(template: RoomData, depth: int, count: int, s: SectorData, rng: RandomNumberGenerator) -> RoomData:
	var rd: RoomData = template.duplicate(true) as RoomData
	# Decor variants
	for c: AABB in template.optional_covers:
		if rng.randf() < 0.5:
			rd.covers.append(c)
	rd.optional_covers.clear()
	var tint: float = rng.randf_range(-0.06, 0.06)
	rd.floor_color = rd.floor_color.lightened(tint) if tint > 0.0 else rd.floor_color.darkened(-tint)
	# Waves from a threat budget that grows with depth and with the sector.
	var waves_count: int = 2 if depth < count / 2 else 3
	var budget: int = s.base_budget + depth * 2
	rd.waves.clear()
	for w: int in waves_count:
		var wave_budget: int = budget + w
		var ids: PackedStringArray = PackedStringArray()
		while wave_budget > 0 and ids.size() < 7:
			var id: String = _pick_enemy(s, rng, wave_budget, ids, depth)
			if id == "":
				break
			ids.append(id)
			wave_budget -= _threat(id)
		rd.waves.append(",".join(ids))
	return rd


static func _pick_enemy(s: SectorData, rng: RandomNumberGenerator, budget: int, current: PackedStringArray, depth: int) -> String:
	var ids: Array[String] = []
	var weights: Array[float] = []
	var total: float = 0.0
	for key: Variant in s.enemy_pool:
		var id: String = str(key)
		if int(s.min_depth.get(id, 0)) > depth:
			continue
		if s.max_per_wave.has(id) and current.count(id) >= int(s.max_per_wave[id]):
			continue
		if _threat(id) <= budget:
			ids.append(id)
			weights.append(float(s.enemy_pool[key]))
			total += float(s.enemy_pool[key])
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
	return maxi(1, ed.threat) if ed != null else 1
