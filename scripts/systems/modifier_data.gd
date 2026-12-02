class_name ModifierData
extends Resource
## Base of perks, implants and weapon bonuses: a set of stat modifiers.

@export var id: StringName = &""
## Translation keys.
@export var display_name: String = ""
@export var description: String = ""
## Tags drive synergies (fire, electric, mobility, crit, defense, explosive, ammo, economy).
@export var tags: PackedStringArray = PackedStringArray()
## {stat: Vector2(add, mult)} applied once per level.
@export var stats: Dictionary = {}
## Number shown in the description as {v} (multiplied by level).
@export var display_value: float = 0.0
@export var color: Color = Color(1, 0.6, 0.2)
## Helix Data needed at the Armourer to add it to the pool (0 = available from the start).
@export var unlock_cost: int = 0


func is_available() -> bool:
	if unlock_cost <= 0:
		return true
	var sm: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("SaveManager")
	return sm != null and bool(sm.call("is_unlocked", id, unlock_cost))


func describe(level: int = 1) -> String:
	var v: float = display_value * level
	var shown: String = str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v
	return tr(description).format({"v": shown})


func tags_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for t: String in tags:
		parts.append(tr("TAG_" + t.to_upper()))
	return " · ".join(parts)
