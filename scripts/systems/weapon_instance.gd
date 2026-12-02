class_name WeaponInstance
extends RefCounted
## A concrete weapon: base WeaponData + rarity + random bonuses + its own ammo.

var data: WeaponData
var rarity: int = Rarity.COMMON
var affixes: Array[AffixData] = []
var mag: int = 0
var reserve: int = 0
## Stat modifiers of this weapon only (rarity scaling, bonuses, legendary effect).
var stats: StatBlock = StatBlock.new()


static func create(p_data: WeaponData, p_rarity: int = Rarity.COMMON, p_affixes: Array[AffixData] = []) -> WeaponInstance:
	var w: WeaponInstance = WeaponInstance.new()
	w.data = p_data
	w.rarity = p_rarity
	w.affixes = p_affixes
	w._rebuild_stats()
	w.mag = w.base_magazine()
	w.reserve = p_data.reserve_ammo
	return w


## Random bonuses according to rarity.
static func roll(p_data: WeaponData, p_rarity: int, rng: RandomNumberGenerator) -> WeaponInstance:
	var pool: Array[AffixData] = []
	for r: Resource in Database.affixes():
		var a: AffixData = r as AffixData
		if a.allowed_weapons.is_empty() or a.allowed_weapons.has(String(p_data.id)):
			pool.append(a)
	var picked: Array[AffixData] = []
	for i: int in mini(Rarity.AFFIX_COUNT[p_rarity], pool.size()):
		picked.append(pool.pop_at(rng.randi() % pool.size()))
	return create(p_data, p_rarity, picked)


## Random weapon of a random type.
static func roll_random(rng: RandomNumberGenerator, luck: float = 0.0, min_rarity: int = Rarity.COMMON) -> WeaponInstance:
	luck += RunManager.stats.get_add(Stat.LUCK)
	var all: Array[WeaponData] = []
	for r: Resource in Database.weapons():
		if (r as WeaponData).is_available():
			all.append(r as WeaponData)
	var d: WeaponData = all[rng.randi() % all.size()]
	return roll(d, Rarity.roll(rng, luck, min_rarity), rng)


func _rebuild_stats() -> void:
	stats.clear()
	stats.add(Stat.DAMAGE, 0.0, Rarity.DAMAGE_MULT[rarity] - 1.0)
	for a: AffixData in affixes:
		stats.add_all(a.stats)
	if is_legendary() and data.legendary_stats.size() > 0:
		stats.add_all(data.legendary_stats)


func is_legendary() -> bool:
	return rarity == Rarity.LEGENDARY


func display_name() -> String:
	if is_legendary() and data.legendary_name != "":
		return tr(data.legendary_name)
	return tr(data.display_name)


func color() -> Color:
	return Rarity.color(rarity)


## Magazine size with this weapon's own bonuses (player perks applied by WeaponManager).
func base_magazine() -> int:
	return maxi(1, int(round(stats.apply(Stat.MAGAZINE, float(data.magazine_size)))))


func has_reserve() -> bool:
	return data.infinite_reserve or reserve > 0


## Multi-line description: rarity, bonuses, legendary effect.
func describe() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s — %s" % [tr(Rarity.KEYS[rarity]), tr(data.display_name)])
	if is_legendary() and data.legendary_description != "":
		lines.append("★ " + tr(data.legendary_description))
	for a: AffixData in affixes:
		lines.append("+ " + a.describe())
	return "\n".join(lines)


func price() -> int:
	return Rarity.PRICE[rarity]
