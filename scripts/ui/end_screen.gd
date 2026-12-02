class_name EndScreen
extends CanvasLayer
## End-of-run summary: result, statistics, seed, build. New run / replay seed / quit.

signal restart_requested(same_seed: bool)

var victory: bool = false


func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = UiStyle.dim_layer(self)
	var color: Color = Color(0.4, 1.0, 0.5) if victory else Color(1.0, 0.3, 0.2)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(color))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -520
	panel.offset_right = 520
	panel.offset_top = -360
	panel.offset_bottom = 360
	dim.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UiStyle.label(tr("VICTORY_TITLE") if victory else tr("DEATH_TITLE"), 52, color, HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(UiStyle.label(tr("END_SUBTITLE_WIN") if victory else tr("END_SUBTITLE_LOSE"), 20, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)
	var t: int = int(RunManager.elapsed)
	var rows: Array = [
		["END_ROOMS", str(RunManager.rooms_cleared)],
		["END_KILLS", str(RunManager.kills)],
		["END_DAMAGE", str(int(RunManager.damage_dealt))],
		["END_MONEY", str(RunManager.money_earned)],
		["END_TIME", "%d:%02d" % [t / 60, t % 60]],
		["END_SEED", str(RunManager.seed_value)],
		["END_HELIX", "+%d" % RunManager.helix_earned],
		["END_ALERT", str(RunManager.alert_level)],
	]
	for r: Array in rows:
		var k: Label = UiStyle.label(tr(r[0]), 22, Color(0.8, 0.8, 0.8))
		k.autowrap_mode = TextServer.AUTOWRAP_OFF
		grid.add_child(k)
		var v: Label = UiStyle.label(r[1], 22, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.custom_minimum_size.x = 160
		grid.add_child(v)
	var build: PackedStringArray = PackedStringArray()
	for id: Variant in RunManager.perks:
		var p: PerkData = Database.find(Database.perks(), StringName(str(id))) as PerkData
		build.append("%s %d" % [tr(p.display_name), int(RunManager.perks[id])])
	for imp: ImplantData in RunManager.implants:
		build.append("◆ " + tr(imp.display_name))
	if not build.is_empty():
		vb.add_child(UiStyle.label(tr("END_BUILD") + " : " + ", ".join(build), 17, Color(0.85, 0.75, 0.6), HORIZONTAL_ALIGNMENT_CENTER))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 14)
	vb.add_child(buttons)
	var b_new: Button = UiStyle.button(tr("END_TO_HQ").format({"key": Settings.action_label(&"reload")}))
	b_new.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_new.pressed.connect(func() -> void: restart_requested.emit(false))
	buttons.add_child(b_new)
	var b_seed: Button = UiStyle.button(tr("END_REPLAY_SEED"))
	b_seed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_seed.pressed.connect(func() -> void: restart_requested.emit(true))
	buttons.add_child(b_seed)
	var b_quit: Button = UiStyle.button(tr("PAUSE_QUIT"))
	b_quit.pressed.connect(func() -> void: get_tree().quit())
	buttons.add_child(b_quit)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.5)
	b_new.grab_focus.call_deferred()
	AudioManager.play_music(&"menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reload"):
		restart_requested.emit(false)
