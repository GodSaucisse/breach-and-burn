extends Control
## Short intro shown before the first visit to the HQ: radio transmissions from the Commander
## over a tactical map. Confirm = next line, Esc / Start = skip. Texts: INTRO_1..INTRO_N.

const HUB_SCENE: String = "res://scenes/hub/hub.tscn"
const LINES: int = 5
const CHARS_PER_SEC: float = 55.0

var _index: int = 0
var _shown: float = 0.0
var _t: float = 0.0
var _header: Label
var _speaker: Label
var _text: Label
var _hint: Label
var _bg: Control
var _done: bool = false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black: ColorRect = ColorRect.new()
	black.color = Color(0.02, 0.03, 0.04)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_bg = Control.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.draw.connect(_draw_bg)
	add_child(_bg)

	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -640
	box.offset_right = 640
	box.offset_top = -330
	box.offset_bottom = -90
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	_header = UiStyle.label(tr("INTRO_HEADER"), 20, Color(0.3, 0.95, 1.0))
	box.add_child(_header)
	_speaker = UiStyle.label(tr("SPEAKER_COMMANDER").to_upper(), 30, UiStyle.ACCENT)
	box.add_child(_speaker)
	_text = UiStyle.label("", 28)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = 140
	box.add_child(_text)
	_hint = UiStyle.label(tr("INTRO_HINT"), 17, Color(0.6, 0.6, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	box.add_child(_hint)
	_show_line(0)


func _show_line(i: int) -> void:
	_index = i
	_shown = 0.0
	_text.text = tr("INTRO_%d" % (i + 1))
	_text.visible_characters = 0
	AudioManager.play_ui(&"zap", -10.0)


func _process(delta: float) -> void:
	_t += delta
	_shown += delta * CHARS_PER_SEC
	_text.visible_characters = int(_shown)
	# Radio flicker on the header.
	_header.modulate.a = 0.75 + 0.25 * sin(_t * 9.0) * sin(_t * 3.1)
	_bg.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
		return
	var confirm: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if not confirm:
		return
	get_viewport().set_input_as_handled()
	if _text.visible_characters >= 0 and _text.visible_characters < _text.text.length():
		_shown = _text.text.length()  # finish the line first
	elif _index + 1 < LINES:
		_show_line(_index + 1)
	else:
		_finish()


func _finish() -> void:
	_done = true
	SaveManager.mark_intro_seen()
	get_tree().change_scene_to_file(HUB_SCENE)


## Tactical map: grid, region outline, sector markers lighting up one by one, Helix logo pulse.
func _draw_bg() -> void:
	var s: Vector2 = _bg.size
	var grid: Color = Color(0.2, 0.6, 0.8, 0.08)
	var step: float = 48.0
	var x: float = fmod(_t * 6.0, step)
	while x < s.x:
		_bg.draw_line(Vector2(x, 0), Vector2(x, s.y), grid, 1.0)
		x += step
	var y: float = 0.0
	while y < s.y:
		_bg.draw_line(Vector2(0, y), Vector2(s.x, y), grid, 1.0)
		y += step
	# Region outline
	var c: Vector2 = Vector2(s.x * 0.5, s.y * 0.36)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 13:
		var a: float = TAU * i / 12.0
		var r: float = 230.0 + 40.0 * sin(a * 3.0 + 1.0) + 25.0 * cos(a * 5.0)
		pts.append(c + Vector2(cos(a) * r * 1.6, sin(a) * r * 0.75))
	_bg.draw_polyline(pts, Color(0.3, 0.9, 1.0, 0.35), 2.0)
	# Sector markers (city, base, port, Helix) reveal as the lines advance.
	var sectors: Array[Vector2] = [Vector2(-280, 60), Vector2(-90, -70), Vector2(120, 70), Vector2(300, -40)]
	var colors: Array[Color] = [Color(1.0, 0.6, 0.25), Color(0.6, 0.75, 0.4), Color(0.3, 0.6, 1.0), Color(0.3, 1.0, 1.0)]
	for i: int in sectors.size():
		var p: Vector2 = c + sectors[i]
		var lit: bool = _index >= 1 + i * 0.75
		var col: Color = colors[i] if lit else Color(0.4, 0.4, 0.4, 0.4)
		var pulse: float = 1.0 + 0.25 * sin(_t * 4.0 + i)
		_bg.draw_circle(p, 9.0 * pulse, col)
		_bg.draw_arc(p, 20.0 * pulse, 0, TAU, 24, Color(col, 0.5), 2.0)
		if i > 0:
			_bg.draw_dashed_line(c + sectors[i - 1], p, Color(col, 0.4), 2.0, 10.0)
	# Helix mark over the last sector
	var hp: Vector2 = c + sectors[3]
	for k: int in 3:
		_bg.draw_arc(hp, 34.0 + k * 10.0, _t * (1.0 + k * 0.4), _t * (1.0 + k * 0.4) + PI * 1.2, 20, Color(1.0, 0.25, 0.2, 0.5), 2.0)
	# Scanline
	var sl: float = fmod(_t * 160.0, s.y)
	_bg.draw_rect(Rect2(0, sl, s.x, 3), Color(0.3, 0.9, 1.0, 0.06))
