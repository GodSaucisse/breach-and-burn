class_name RunDetails
extends CanvasLayer
## Run details shown while Tab is held: money, weapons and their bonuses, perks, implants, tactical.

var player: Player
var _panel: PanelContainer
var _text: RichTextLabel


func _ready() -> void:
	layer = 12
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.panel())
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.offset_left = -620
	_panel.offset_right = 620
	_panel.offset_top = -380
	_panel.offset_bottom = 380
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = false
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 20)
	_text.add_theme_font_size_override("bold_font_size", 26)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_text)
	visible = false


func _process(_delta: float) -> void:
	var want: bool = Input.is_action_pressed("run_details") and not get_tree().paused
	if want and not visible:
		_text.text = _build_text()
	visible = want


func _c(text: String, color: Color) -> String:
	return "[color=#%s]%s[/color]" % [color.to_html(false), text]


func _build_text() -> String:
	var s: String = "[b]%s[/b]    %s\n\n" % [_c(tr("DETAILS_TITLE"), UiStyle.ACCENT), _c("%s %d   ·   Seed %d" % [tr("HUD_MONEY"), RunManager.money, RunManager.seed_value], Color(1, 0.85, 0.3))]
	s += "[b]%s[/b]\n" % tr("DETAILS_WEAPONS")
	for w: WeaponInstance in player.weapons.slots:
		if w != null:
			s += _c("• " + w.display_name(), w.color()) + "\n"
			s += "   " + w.describe().replace("\n", "\n   ") + "\n"
	s += "\n[b]%s[/b]\n" % tr("DETAILS_PERKS")
	if RunManager.perks.is_empty():
		s += _c(tr("DETAILS_NONE"), Color(0.6, 0.6, 0.6)) + "\n"
	for id: Variant in RunManager.perks:
		var p: PerkData = Database.find(Database.perks(), StringName(str(id))) as PerkData
		var lv: int = int(RunManager.perks[id])
		s += "%s %s — %s\n" % [_c("• " + tr(p.display_name), p.color), _c("(%d/%d)" % [lv, p.max_level], Color(0.7, 0.7, 0.7)), p.describe(lv)]
	s += "\n[b]%s[/b]\n" % tr("DETAILS_IMPLANTS")
	if RunManager.implants.is_empty():
		s += _c(tr("DETAILS_NONE"), Color(0.6, 0.6, 0.6)) + "\n"
	for imp: ImplantData in RunManager.implants:
		s += "%s — %s\n" % [_c("• " + tr(imp.display_name), imp.color), imp.describe()]
	if player.tactical != null:
		s += "\n[b]%s[/b]\n%s (%d/%d)\n" % [tr("DETAILS_TACTICAL"), tr(player.tactical.display_name), player.tactical_charges, player.max_tactical_charges()]
	return s
