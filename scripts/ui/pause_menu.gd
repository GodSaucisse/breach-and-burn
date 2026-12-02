class_name PauseMenu
extends CanvasLayer
## Pause menu (Escape / Start): resume, options, restart, main menu, quit.

signal restart_requested

const TITLE_SCENE: String = "res://scenes/ui/title_screen.tscn"

var _first: Button
var _options_open: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = UiStyle.dim_layer(self)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -260
	panel.offset_right = 260
	panel.offset_top = -250
	panel.offset_bottom = 250
	dim.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UiStyle.label(tr("PAUSE_TITLE"), 44, UiStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	var entries: Array = [
		["PAUSE_RESUME", resume],
		["MENU_OPTIONS", _open_options],
		["PAUSE_RESTART", func() -> void: restart_requested.emit()],
		["PAUSE_MAIN_MENU", _to_title],
		["PAUSE_QUIT", func() -> void: get_tree().quit()],
	]
	for e: Array in entries:
		var b: Button = UiStyle.button(tr(e[0]))
		var cb: Callable = e[1]
		b.pressed.connect(func() -> void:
			AudioManager.play_ui(&"ui_click")
			cb.call())
		b.mouse_entered.connect(b.grab_focus)
		vb.add_child(b)
		if _first == null:
			_first = b
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _options_open:
		return
	if event.is_action_pressed("pause"):
		if visible:
			resume()
		elif not get_tree().paused:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_first.grab_focus()


func resume() -> void:
	visible = false
	get_tree().paused = false
	Settings.save_settings()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_options() -> void:
	_options_open = true
	var o: OptionsMenu = OptionsMenu.new()
	add_child(o)
	o.closed.connect(func() -> void:
		_options_open = false
		_first.grab_focus())


func _to_title() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(TITLE_SCENE)
