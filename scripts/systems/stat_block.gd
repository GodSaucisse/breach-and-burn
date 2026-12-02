class_name StatBlock
extends RefCounted
## Additive + multiplicative modifiers: value = (base + sum(add)) * (1 + sum(mult)).
## Perks, implants, weapon bonuses and (later) permanent upgrades all feed StatBlocks.

var _add: Dictionary = {}
var _mult: Dictionary = {}


func clear() -> void:
	_add.clear()
	_mult.clear()


func add(stat: StringName, add_value: float, mult_value: float, times: float = 1.0) -> void:
	_add[stat] = float(_add.get(stat, 0.0)) + add_value * times
	_mult[stat] = float(_mult.get(stat, 0.0)) + mult_value * times


## Adds every stat of a modifier dictionary {stat: Vector2(add, mult)}.
func add_all(stats: Dictionary, times: float = 1.0) -> void:
	for s: Variant in stats:
		var v: Vector2 = stats[s]
		add(StringName(str(s)), v.x, v.y, times)


func get_add(stat: StringName) -> float:
	return float(_add.get(stat, 0.0))


func get_mult(stat: StringName) -> float:
	return float(_mult.get(stat, 0.0))


func apply(stat: StringName, base: float) -> float:
	return (base + get_add(stat)) * (1.0 + get_mult(stat))


## Combines two blocks (e.g. player + equipped weapon).
static func apply_both(a: StatBlock, b: StatBlock, stat: StringName, base: float) -> float:
	var add_sum: float = a.get_add(stat) + (b.get_add(stat) if b != null else 0.0)
	var mult_sum: float = a.get_mult(stat) + (b.get_mult(stat) if b != null else 0.0)
	return (base + add_sum) * (1.0 + mult_sum)
