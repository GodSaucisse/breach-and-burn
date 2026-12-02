extends Node
## Persistent progression saved as JSON in user://save.json (auto-saved on every change).
## `version` allows migrating old saves in future updates.

signal changed

const SAVE_PATH: String = "user://save.json"
const SAVE_VERSION: int = 1

var helix_data: int = 0
## Ids of weapons / perks / operators bought at the HQ (items with unlock_cost 0 are always available).
var unlocked: Dictionary = {}
## upgrade id -> level
var upgrades: Dictionary = {}
var selected_operator: StringName = &"torch"
var stats: Dictionary = {"runs": 0, "wins": 0, "best_rooms": 0, "total_kills": 0, "helix_total": 0}


func _ready() -> void:
	if not _arg("fresh-save") and not _arg("test"):
		load_game()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if not (data is Dictionary):
		push_warning("Save file unreadable, starting fresh.")
		return
	var d: Dictionary = _migrate(data as Dictionary)
	helix_data = int(d.get("helix_data", 0))
	unlocked = d.get("unlocked", {})
	upgrades = d.get("upgrades", {})
	selected_operator = StringName(str(d.get("selected_operator", "torch")))
	var s: Dictionary = d.get("stats", {})
	for k: Variant in s:
		stats[k] = s[k]


func save_game() -> void:
	if _arg("fresh-save") or _arg("test"):
		return  # tests never touch the player's save
	var d: Dictionary = {
		"version": SAVE_VERSION,
		"helix_data": helix_data,
		"unlocked": unlocked,
		"upgrades": upgrades,
		"selected_operator": String(selected_operator),
		"stats": stats,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, "\t"))


## Upgrades old save formats to the current one.
func _migrate(d: Dictionary) -> Dictionary:
	var v: int = int(d.get("version", 1))
	# (future versions: transform `d` step by step here)
	if v > SAVE_VERSION:
		push_warning("Save made by a newer version of the game.")
	return d


func _touch() -> void:
	save_game()
	changed.emit()


# --- Helix data -----------------------------------------------------------------------

func add_helix(amount: int) -> void:
	helix_data += amount
	stats["helix_total"] = int(stats.get("helix_total", 0)) + amount
	_touch()


func spend_helix(amount: int) -> bool:
	if helix_data < amount:
		return false
	helix_data -= amount
	_touch()
	return true


# --- Unlocks ----------------------------------------------------------------------------

func is_unlocked(id: StringName, cost: int) -> bool:
	return cost <= 0 or unlocked.has(String(id))


func unlock(id: StringName, cost: int) -> bool:
	if is_unlocked(id, cost) or not spend_helix(cost):
		return false
	unlocked[String(id)] = true
	_touch()
	return true


# --- Upgrades ---------------------------------------------------------------------------

func upgrade_level(id: StringName) -> int:
	return int(upgrades.get(String(id), 0))


func buy_upgrade(u: UpgradeData) -> bool:
	var lv: int = upgrade_level(u.id)
	if lv >= u.max_level() or not spend_helix(u.cost(lv)):
		return false
	upgrades[String(u.id)] = lv + 1
	_touch()
	return true


func total_upgrade_levels() -> int:
	var n: int = 0
	for k: Variant in upgrades:
		n += int(upgrades[k])
	return n


# --- Run results ------------------------------------------------------------------------

func record_run(victory: bool, rooms: int, kills: int) -> void:
	stats["runs"] = int(stats.get("runs", 0)) + 1
	if victory:
		stats["wins"] = int(stats.get("wins", 0)) + 1
	stats["best_rooms"] = maxi(int(stats.get("best_rooms", 0)), rooms)
	stats["total_kills"] = int(stats.get("total_kills", 0)) + kills
	_touch()


func select_operator(id: StringName) -> void:
	selected_operator = id
	_touch()


func _arg(name: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + name)
