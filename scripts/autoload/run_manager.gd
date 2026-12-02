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

## Alert level of the run (0 = normal). Each level adds a modifier on top of the previous ones.
const MAX_ALERT: int = 5
var alert_level: int = 0
## Radio lines already played this run (one-shot commander remarks).
var _radio_done: Dictionary = {}


func start_run(p_seed: int = 0) -> void:
	if p_seed == 0:
		p_seed = next_seed
	next_seed = 0
	if p_seed == 0:
		randomize()
		p_seed = randi_range(100000, 999999)
	seed_value = p_seed
	alert_level = clampi(SaveManager.selected_alert, 0, SaveManager.max_alert)
	if Debug.args.has("alert"):
		alert_level = clampi(int(Debug.args["alert"]), 0, MAX_ALERT)
	rng.seed = p_seed
	loot_rng.seed = p_seed * 7919 + 17
	perks.clear()
	implants.clear()
	_radio_done.clear()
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


## True the first time `key` is asked during the run (for one-shot radio lines).
func radio_once(key: StringName) -> bool:
	if _radio_done.has(key):
		return false
	_radio_done[key] = true
	return true


func award_helix(amount: int) -> void:
	helix_earned += amount


## Saves the run results (Helix Data + statistics). Called once by the end screen.
func finish_run(victory: bool) -> void:
	if not running:
		return
	running = false
	if victory:
		helix_earned += 25
	helix_earned = int(round(helix_earned * alert_helix_mult()))
	SaveManager.add_helix(helix_earned)
	SaveManager.record_run(victory, rooms_cleared, kills, alert_level)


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
	# Passive bonus of the deployed operator.
	var op: OperatorData = current_operator()
	if op != null and not op.passive_stats.is_empty():
		stats.add_all(op.passive_stats)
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


# --- Alert levels ----------------------------------------------------------------------------
# 1: more elites · 2: faster enemies · 3: less healing · 4: tougher enemies · 5: stronger bosses + harder hits

func alert_elite_bonus() -> float:
	return 0.08 if alert_level >= 1 else 0.0


func alert_speed_mult() -> float:
	return 1.15 if alert_level >= 2 else 1.0


func alert_heal_mult() -> float:
	return 0.6 if alert_level >= 3 else 1.0


func alert_health_mult(is_boss: bool) -> float:
	var m: float = 1.25 if alert_level >= 4 else 1.0
	if is_boss and alert_level >= 5:
		m *= 1.4
	return m


func alert_damage_mult() -> float:
	return 1.15 if alert_level >= 5 else 1.0


## Helix Data reward bonus: +25% per alert level.
func alert_helix_mult(level: int = -1) -> float:
	return 1.0 + 0.25 * (alert_level if level < 0 else level)
