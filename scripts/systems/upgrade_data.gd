class_name UpgradeData
extends Resource
## Permanent upgrade bought from the Engineer with Helix Data.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
## {stat: Vector2(add, mult)} granted per level.
@export var stats: Dictionary = {}
## Helix Data cost of each level (its size = max level).
@export var costs: PackedInt32Array = PackedInt32Array([20, 40, 70])
@export var display_value: float = 0.0
@export var color: Color = Color(0.3, 0.9, 1.0)


func max_level() -> int:
	return costs.size()


func cost(level: int) -> int:
	return costs[clampi(level, 0, costs.size() - 1)]


func describe(level: int) -> String:
	return tr(description).format({"v": str(int(display_value * maxi(level, 1)))})
