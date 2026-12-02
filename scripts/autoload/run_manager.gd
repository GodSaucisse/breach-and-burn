extends Node
## Owns the current run: seed + RNG streams, money, perks, implants, run statistics.

signal money_changed(amount: int, delta: int)
signal modifiers_changed

## Seed of the current run, shown on the summary screen.
var seed_value: int = 0
## Level generation (rooms, covers, waves). Consumed at the start of the run only.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Loot, rewards, perk offers, shop stock.
var loot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Seed to use for the next run (0 = random). Set by "replay this seed".
var next_seed: int = 0

var money: int = 0
var reroll_tokens: int = 0
## perk id -> level
var perks: Dictionary = {}
var implants: Array[ImplantData] = []
## Player-wide stat modifiers from perks + implants.
var stats: StatBlock = StatBlock.new()

# Statistics
var kills: int = 0
var damage_dealt: float = 0.0
var money_earned: int = 0
var rooms_cleared: int = 0
var elapsed: float = 0.0
var running: bool = false


func start_run(p_seed: int = 0) -> void:
	if p_seed == 0:
		p_seed = next_seed
	next_seed = 0
	if p_seed == 0:
		randomize()
		p_seed = randi_range(100000, 999999)
	seed_value = p_seed
	rng.seed = p_seed
	loot_rng.seed = p_seed * 7919 + 17
	perks.clear()
	implants.clear()
	kills = 0
	damage_dealt = 0.0
	money_earned = 0
	rooms_cleared = 0
	elapsed = 0.0
	helix_earned = 0
	running = true
	_rebuild_stats()
	money = int(stats.get_add(Stat.START_MONEY))
	reroll_tokens = 1 + int(stats.get_add(Stat.REROLL_TOKENS))


## The operator chosen at the HQ.
func current_operator() -> OperatorData:
	var op: Resource = Database.find(Database.load_dir("res://data/operators"), SaveManager.selected_operator)
	if op == null:
		op = Database.find(Database.load_dir("res://data/operators"), &"torch")
	return op as OperatorData


## Helix Data earned during the run (saved when the run ends).
var helix_earned: int = 0
## Index of the current sector (0..3).
var sector_index: int = 0


func award_helix(amount: int) -> void:
	helix_earned += amount


## Saves the run results (Helix Data + statistics). Called once by the end screen.
func finish_run(victory: bool) -> void:
	if not running:
		return
	running = false
	if victory:
		helix_earned += 25
	SaveManager.add_helix(helix_earned)
	SaveManager.record_run(victory, rooms_cleared, kills)


func _process(delta: float) -> void:
	if running and not get_tree().paused:
		elapsed += delta


func stat(name: StringName, base: float = 0.0) -> float:
	return stats.apply(name, base)


func add_money(amount: int) -> void:
	var gained: int = int(round(amount * (1.0 + stats.get_mult(Stat.MONEY_GAIN))))
	money += gained
	money_earned += gained
	money_changed.emit(money, gained)


func spend(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money, -amount)
	return true


func perk_level(id: StringName) -> int:
	return int(perks.get(id, 0))


func add_perk(perk: PerkData) -> void:
	perks[perk.id] = mini(perk.max_level, perk_level(perk.id) + 1)
	_rebuild_stats()


func add_implant(implant: ImplantData) -> void:
	if not implants.has(implant):
		implants.append(implant)
	_rebuild_stats()


func _rebuild_stats() -> void:
	stats.clear()
	for id: Variant in perks:
		var p: PerkData = Database.find(Database.perks(), StringName(str(id))) as PerkData
		if p != null:
			stats.add_all(p.stats, float(perks[id]))
	for imp: ImplantData in implants:
		stats.add_all(imp.stats)
	# Permanent upgrades bought from the Engineer.
	for r: Resource in Database.load_dir("res://data/upgrades"):
		var u: UpgradeData = r as UpgradeData
		var lv: int = SaveManager.upgrade_level(u.id)
		if lv > 0:
			stats.add_all(u.stats, float(lv))
	modifiers_changed.emit()


## Draws `count` perk offers, weighted toward tags the player already owns (synergies).
func roll_perk_offers(count: int = 3) -> Array[PerkData]:
	var owned_tags: Dictionary = {}
	for id: Variant in perks:
		var p: PerkData = Database.find(Database.perks(), StringName(str(id))) as PerkData
		if p != null:
			for t: String in p.tags:
				owned_tags[t] = true
	var pool: Array[PerkData] = []
	var weights: Array[float] = []
	for r: Resource in Database.perks():
		var p: PerkData = r as PerkData
		if perk_level(p.id) >= p.max_level or not p.is_available():
			continue
		var w: float = p.weight
		for t: String in p.tags:
			if owned_tags.has(t):
				w *= 1.8
		pool.append(p)
		weights.append(w)
	var result: Array[PerkData] = []
	while result.size() < count and not pool.is_empty():
		var total: float = 0.0
		for w: float in weights:
			total += w
		var r: float = loot_rng.randf() * total
		var idx: int = 0
		for i: int in weights.size():
			r -= weights[i]
			if r <= 0.0:
				idx = i
				break
		result.append(pool.pop_at(idx))
		weights.remove_at(idx)
	return result


func roll_implant_offers(count: int = 3) -> Array[ImplantData]:
	var pool: Array[ImplantData] = []
	for r: Resource in Database.implants():
		if not implants.has(r):
			pool.append(r as ImplantData)
	var result: Array[ImplantData] = []
	while result.size() < count and not pool.is_empty():
		result.append(pool.pop_at(loot_rng.randi() % pool.size()))
	return result
