class_name HubPanel
extends CanvasLayer
## Panel of an HQ character:
## commander (briefing + launch), armourer (unlock weapons/perks), engineer (permanent upgrades),
## recruiter (unlock / select operators). Everything is paid with Helix Data and saved immediately.

signal closed

const GAME_SCENE: String = "res://scenes/game.tscn"

var npc: String = "commander"
var _list: VBoxContainer
var _helix: Label
var _seed_edit: LineEdit
var _closing: bool = false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var dim: ColorRect = UiStyle.dim_layer(self)
	var accent: Color = {"commander": Color(1.0, 0.4, 0.25), "armourer": Color(1.0, 0.6, 0.15), "engineer": Color(0.3, 0.9, 1.0), "recruiter": Color(0.45, 1.0, 0.55)}[npc]
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(accent))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -620
	panel.offset_right = 620
	panel.offset_top = -400
	panel.offset_bottom = 400
	dim.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)
	var title: Label = UiStyle.label("%s — %s" % [tr("NPC_" + npc.to_upper()), tr("NPC_" + npc.to_upper() + "_ROLE")], 34, accent)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_helix = UiStyle.label("", 26, Color(0.3, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_helix.custom_minimum_size.x = 340
	_helix.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_helix)
	# Character line (personality)
	var line_idx: int = randi() % 3
	vb.add_child(UiStyle.label("« %s »" % tr("NPC_%s_LINE_%d" % [npc.to_upper(), line_idx]), 19, Color(0.9, 0.88, 0.8)))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var close: Button = UiStyle.button(tr("SHOP_CLOSE"))
	close.pressed.connect(_close)
	vb.add_child(close)
	close.grab_focus.call_deferred()
	_refresh()


func _refresh() -> void:
	_helix.text = "◆ %d" % SaveManager.helix_data
	for c: Node in _list.get_children():
		c.queue_free()
	match npc:
		"commander": _build_commander()
		"armourer": _build_armourer()
		"engineer": _build_engineer()
		"recruiter": _build_recruiter()


func _row(title: String, desc: String, color: Color, button_text: String, enabled: bool, cb: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiStyle.label(title, 23, color))
	if desc != "":
		info.add_child(UiStyle.label(desc, 16, Color(0.8, 0.8, 0.8)))
	row.add_child(info)
	var b: Button = UiStyle.button(button_text, 19)
	b.custom_minimum_size.x = 230
	b.disabled = not enabled
	b.pressed.connect(func() -> void:
		cb.call()
		_refresh())
	row.add_child(b)
	_list.add_child(row)


func _section(text: String) -> void:
	_list.add_child(UiStyle.label(text, 24, UiStyle.ACCENT))


func _buy_text(cost: int) -> String:
	return "◆ %d" % cost


# --- Commander ---------------------------------------------------------------------------

func _build_commander() -> void:
	var op: OperatorData = RunManager.current_operator()
	_list.add_child(UiStyle.label(tr("BRIEFING_S1"), 19))
	_list.add_child(UiStyle.label(tr("BRIEFING_OPERATOR").format({"name": tr(op.codename), "ability": tr(op.ability_name)}), 19, op.color.lightened(0.3)))
	var s: Dictionary = SaveManager.stats
	_list.add_child(UiStyle.label(tr("BRIEFING_STATS").format({"runs": s.get("runs", 0), "wins": s.get("wins", 0), "best": s.get("best_rooms", 0)}), 17, Color(0.75, 0.75, 0.75)))
	if SaveManager.max_alert <= 0:
		_list.add_child(UiStyle.label(tr("BRIEFING_ALERT"), 17, Color(0.7, 0.7, 0.7)))
	else:
		_build_alert_selector()
	var seed_row: HBoxContainer = HBoxContainer.new()
	seed_row.add_child(_nowrap(tr("MENU_SEED"), 19))
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = tr("MENU_SEED_HINT")
	_seed_edit.custom_minimum_size.x = 260
	seed_row.add_child(_seed_edit)
	_list.add_child(seed_row)
	var launch: Button = UiStyle.button(tr("BRIEFING_LAUNCH"), 28)
	launch.custom_minimum_size.y = 64
	launch.pressed.connect(_launch)
	_list.add_child(launch)
	launch.grab_focus.call_deferred()
	var intro: Button = UiStyle.button(tr("BRIEFING_INTRO"), 17)
	intro.pressed.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ui/intro.tscn"))
	_list.add_child(intro)


## Alert level: - / + buttons, list of active modifiers and the reward bonus.
func _build_alert_selector() -> void:
	var lv: int = SaveManager.selected_alert
	var red: Color = Color(1.0, 0.35, 0.25)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_nowrap(tr("ALERT_LEVEL"), 22, red))
	var minus: Button = UiStyle.button("-", 22)
	minus.custom_minimum_size.x = 56
	minus.disabled = lv <= 0
	minus.pressed.connect(func() -> void:
		SaveManager.set_alert(lv - 1)
		AudioManager.play_ui(&"ui_click")
		_refresh())
	row.add_child(minus)
	row.add_child(_nowrap("%d / %d" % [lv, SaveManager.max_alert], 26))
	var plus: Button = UiStyle.button("+", 22)
	plus.custom_minimum_size.x = 56
	plus.disabled = lv >= SaveManager.max_alert
	plus.pressed.connect(func() -> void:
		SaveManager.set_alert(lv + 1)
		AudioManager.play_ui(&"ui_click")
		_refresh())
	row.add_child(plus)
	row.add_child(_nowrap(tr("ALERT_REWARD").format({"v": int(round((RunManager.alert_helix_mult(lv) - 1.0) * 100.0))}), 18, Color(0.3, 0.95, 1.0)))
	_list.add_child(row)
	if lv == 0:
		_list.add_child(UiStyle.label(tr("ALERT_NONE"), 16, Color(0.75, 0.75, 0.75)))
	for i: int in range(1, lv + 1):
		_list.add_child(UiStyle.label("▲ " + tr("ALERT_MOD_%d" % i), 16, red.lightened(0.3)))
	if SaveManager.max_alert < RunManager.MAX_ALERT:
		_list.add_child(UiStyle.label(tr("ALERT_NEXT"), 15, Color(0.6, 0.6, 0.6)))


func _nowrap(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l: Label = UiStyle.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _launch() -> void:
	var t: String = _seed_edit.text.strip_edges() if _seed_edit != null else ""
	RunManager.next_seed = int(t) if t.is_valid_int() else 0
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


# --- Armourer ------------------------------------------------------------------------------

func _build_armourer() -> void:
	_section(tr("ARMOURER_WEAPONS"))
	for r: Resource in Database.weapons():
		var w: WeaponData = r as WeaponData
		var ok: bool = w.is_available()
		_row(tr(w.display_name), tr(w.legendary_description) if w.legendary_description != "" else "",
			Color.WHITE if ok else Color(0.7, 0.7, 0.7),
			tr("HUB_AVAILABLE") if ok else _buy_text(w.unlock_cost),
			not ok and SaveManager.helix_data >= w.unlock_cost,
			func() -> void: _unlock(w.id, w.unlock_cost))
	_section(tr("ARMOURER_PERKS"))
	for r: Resource in Database.perks():
		var p: PerkData = r as PerkData
		if p.unlock_cost <= 0:
			continue
		var ok: bool = p.is_available()
		_row(tr(p.display_name), p.describe(1) + "   [" + p.tags_text() + "]", p.color if ok else p.color.darkened(0.3),
			tr("HUB_AVAILABLE") if ok else _buy_text(p.unlock_cost),
			not ok and SaveManager.helix_data >= p.unlock_cost,
			func() -> void: _unlock(p.id, p.unlock_cost))


func _unlock(id: StringName, cost: int) -> void:
	if SaveManager.unlock(id, cost):
		AudioManager.play_ui(&"buy")
	else:
		AudioManager.play_ui(&"deny")


# --- Engineer -------------------------------------------------------------------------------

func _build_engineer() -> void:
	for r: Resource in Database.load_dir("res://data/upgrades"):
		var u: UpgradeData = r as UpgradeData
		var lv: int = SaveManager.upgrade_level(u.id)
		var maxed: bool = lv >= u.max_level()
		var title: String = "%s   %s" % [tr(u.display_name), "■".repeat(lv) + "□".repeat(u.max_level() - lv)]
		var desc: String = (tr("HUB_CURRENT") + " " + u.describe(lv) + "   ") if lv > 0 else ""
		if not maxed:
			desc += "→ " + tr("HUB_NEXT") + " " + u.describe(lv + 1)
		_row(title, desc, u.color, tr("HUB_MAXED") if maxed else _buy_text(u.cost(lv)),
			not maxed and SaveManager.helix_data >= u.cost(lv),
			func() -> void:
				if SaveManager.buy_upgrade(u):
					AudioManager.play_ui(&"perk")
				else:
					AudioManager.play_ui(&"deny"))


# --- Recruiter -----------------------------------------------------------------------------

func _build_recruiter() -> void:
	for r: Resource in Database.operators():
		var op: OperatorData = r as OperatorData
		var ok: bool = SaveManager.is_unlocked(op.id, op.unlock_cost)
		var selected: bool = SaveManager.selected_operator == op.id
		var title: String = "%s — %s" % [tr(op.codename), tr(op.role)]
		var passive: String = ("\n" + tr("OP_PASSIVE") + " : " + tr(op.passive_description)) if op.passive_description != "" else ""
		var desc: String = "%s\n%s : %s%s\n%s" % [tr(op.description), tr(op.ability_name), tr(op.ability_description), passive,
			tr("OP_STATS").format({"hp": int(op.max_health), "armor": int(op.max_armor), "weapon": tr(op.start_weapon.display_name)})]
		var btn: String = tr("HUB_SELECTED") if selected else (tr("HUB_SELECT") if ok else _buy_text(op.unlock_cost))
		var enabled: bool = not selected and (ok or SaveManager.helix_data >= op.unlock_cost)
		_row(title, desc, op.color.lightened(0.2), btn, enabled, func() -> void:
			if not ok and not SaveManager.unlock(op.id, op.unlock_cost):
				AudioManager.play_ui(&"deny")
				return
			SaveManager.select_operator(op.id)
			AudioManager.play_ui(&"ui_click" if ok else &"buy"))


# --- Close -------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()
