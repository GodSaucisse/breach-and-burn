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
## Highest alert level unlocked (each victory at level N unlocks N + 1) and the chosen one.
var max_alert: int = 0
var selected_alert: int = 0
## The intro is shown once, before the first visit to the HQ.
var intro_seen: bool = false
var stats: Dictionary = {"runs": 0, "wins": 0, "best_rooms": 0, "total_kills": 0, "helix_total": 0}


func _ready() -> void:
	if not _arg("fresh-save") and not _arg("test"):
		load_game()
	# Debug overrides (screenshots): --operator=<id>, --max-alert=<n>
	for a: String in (OS.get_cmdline_user_args() if OS.is_debug_build() else PackedStringArray()):
		if a.begins_with("--operator="):
			selected_operator = StringName(a.get_slice("=", 1))
		elif a.begins_with("--max-alert="):
			max_alert = int(a.get_slice("=", 1))
			selected_alert = max_alert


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
	max_alert = int(d.get("max_alert", 0))
	selected_alert = int(d.get("selected_alert", 0))
	intro_seen = bool(d.get("intro_seen", false))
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
		"max_alert": max_alert,
		"selected_alert": selected_alert,
		"intro_seen": intro_seen,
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

func record_run(victory: bool, rooms: int, kills: int, alert: int = 0) -> void:
	stats["runs"] = int(stats.get("runs", 0)) + 1
	if victory:
		stats["wins"] = int(stats.get("wins", 0)) + 1
		max_alert = clampi(maxi(max_alert, alert + 1), 0, 5)
	stats["best_rooms"] = maxi(int(stats.get("best_rooms", 0)), rooms)
	stats["total_kills"] = int(stats.get("total_kills", 0)) + kills
	_touch()


func set_alert(level: int) -> void:
	selected_alert = clampi(level, 0, max_alert)
	_touch()


func mark_intro_seen() -> void:
	intro_seen = true
	_touch()


func select_operator(id: StringName) -> void:
	selected_operator = id
	_touch()


func _arg(name: String) -> bool:
	return OS.get_cmdline_user_args().has("--" + name)
