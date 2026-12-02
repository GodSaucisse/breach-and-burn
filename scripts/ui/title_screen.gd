extends Control
## Title screen: play (optional seed), options, quit.

const GAME_SCENE: String = "res://scenes/game.tscn"
const HUB_SCENE: String = "res://scenes/hub/hub.tscn"
const INTRO_SCENE: String = "res://scenes/ui/intro.tscn"

var _seed_edit: LineEdit
var _play_button: Button
var _t: float = 0.0
var _bg: Control


func _ready() -> void:
	if Debug.has_arg("intro"):
		get_tree().change_scene_to_file.call_deferred(INTRO_SCENE)
		return
	if Debug.has_arg("hub"):
		get_tree().change_scene_to_file.call_deferred(HUB_SCENE)
		return
	# Debug/test command lines go straight to the game.
	for a: String in ["test", "smoke-test", "room", "show", "seed", "god", "enter", "money"]:
		if Debug.has_arg(a):
			get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
			return
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.draw.connect(_draw_bg)
	_debug_options.call_deferred()
	add_child(_bg)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	vb.offset_left = 140
	vb.offset_right = 760
	vb.offset_top = -300
	vb.offset_bottom = 330
	vb.add_theme_constant_override("separation", 14)
	add_child(vb)
	var title: Label = UiStyle.label(tr("TITLE_GAME"), 110, Color(1.0, 0.62, 0.2))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_constant_override("outline_size", 18)
	vb.add_child(title)
	vb.add_child(UiStyle.label(tr("TITLE_TAGLINE"), 24, Color(0.9, 0.85, 0.8)))
	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 30
	vb.add_child(spacer)
	var play: Button = _menu_button(vb, tr("MENU_PLAY"), _on_play)
	_play_button = play
	_menu_button(vb, tr("MENU_OPTIONS"), _on_options)
	_menu_button(vb, tr("PAUSE_QUIT"), func() -> void: get_tree().quit())
	var seed_row: HBoxContainer = HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 10)
	vb.add_child(seed_row)
	var sl: Label = UiStyle.label(tr("MENU_SEED"), 18, Color(0.8, 0.8, 0.8))
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	seed_row.add_child(sl)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = tr("MENU_SEED_HINT")
	_seed_edit.custom_minimum_size.x = 240
	_seed_edit.add_theme_font_size_override("font_size", 18)
	seed_row.add_child(_seed_edit)

	var ver: Label = UiStyle.label("v" + str(ProjectSettings.get_setting("application/config/version")), 16, Color(1, 1, 1, 0.5), HORIZONTAL_ALIGNMENT_RIGHT)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -300
	ver.offset_top = -50
	ver.offset_right = -24
	ver.offset_bottom = -16
	add_child(ver)
	play.grab_focus.call_deferred()
	AudioManager.play_music(&"menu")


func _menu_button(parent: Container, text: String, cb: Callable) -> Button:
	var b: Button = UiStyle.button(text, 28)
	b.custom_minimum_size = Vector2(420, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void:
		AudioManager.play_ui(&"ui_click")
		cb.call())
	b.focus_entered.connect(func() -> void: AudioManager.play_ui(&"ui_hover", -8.0))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	parent.add_child(b)
	return b


func _process(delta: float) -> void:
	_t += delta
	_bg.queue_redraw()


func _draw_bg() -> void:
	var s: Vector2 = _bg.size
	# Sunset gradient
	var steps: int = 24
	for i: int in steps:
		var k: float = float(i) / steps
		var c: Color = Color(0.1, 0.08, 0.2).lerp(Color(0.85, 0.35, 0.15), pow(k, 1.6))
		_bg.draw_rect(Rect2(0, s.y * k, s.x, s.y / steps + 1), c)
	# Ruined skyline silhouettes (parallax)
	for layer: int in 3:
		var col: Color = Color(0.06, 0.04, 0.08, 0.55 + 0.2 * layer)
		var base_y: float = s.y * (0.62 + 0.1 * layer)
		var x: float = -fmod(_t * (8.0 + layer * 14.0), 240.0)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 31 + layer
		while x < s.x + 240.0:
			var w: float = rng.randf_range(60, 180)
			var h: float = rng.randf_range(60, 260) * (1.0 - 0.2 * layer)
			_bg.draw_rect(Rect2(x, base_y - h, w, s.y - base_y + h), col)
			# Broken top
			_bg.draw_colored_polygon(PackedVector2Array([Vector2(x, base_y - h), Vector2(x + w * 0.4, base_y - h - rng.randf_range(10, 40)), Vector2(x + w * 0.7, base_y - h)]), col)
			x += w + rng.randf_range(0, 40)
	# Embers
	for i: int in 40:
		var px: float = fmod(i * 97.0 + _t * (20.0 + i % 7 * 6.0), s.x)
		var py: float = s.y - fmod(i * 53.0 + _t * (30.0 + i % 5 * 10.0), s.y)
		_bg.draw_circle(Vector2(px, py), 1.5 + i % 3, Color(1.0, 0.6, 0.2, 0.5))


func _on_play() -> void:
	var t: String = _seed_edit.text.strip_edges()
	RunManager.next_seed = int(t) if t.is_valid_int() else 0
	get_tree().change_scene_to_file(HUB_SCENE if SaveManager.intro_seen else INTRO_SCENE)


func _on_options() -> void:
	var o: OptionsMenu = OptionsMenu.new()
	add_child(o)
	o.closed.connect(func() -> void: _play_button.grab_focus())


## Screenshot helper: --options=<tab index> opens the options on that tab.
func _debug_options() -> void:
	if not Debug.args.has("options"):
		return
	_on_options()
	for c: Node in get_children():
		if c is OptionsMenu:
			(c as OptionsMenu)._tabs.current_tab = int(Debug.args["options"])
