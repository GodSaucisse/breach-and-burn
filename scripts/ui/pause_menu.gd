class_name PauseMenu
extends CanvasLayer
## Pause menu (Escape): resume, quick options (sensitivity, FOV), restart, quit.

signal restart_requested

var _panel: PanelContainer
var _sens_label: Label
var _fov_label: Label


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.offset_left = -300
	_panel.offset_right = 300
	_panel.offset_top = -260
	_panel.offset_bottom = 260
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.09, 0.95)
	sb.border_color = Hud.ACCENT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", sb)
	dim.add_child(_panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	_panel.add_child(vb)

	var title: Label = Label.new()
	title.text = tr("PAUSE_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	vb.add_child(title)

	_sens_label = Label.new()
	vb.add_child(_sens_label)
	var sens: HSlider = HSlider.new()
	sens.min_value = 0.1
	sens.max_value = 3.0
	sens.step = 0.05
	sens.value = Settings.mouse_sensitivity
	sens.value_changed.connect(func(v: float) -> void:
		Settings.mouse_sensitivity = v
		_refresh_labels())
	vb.add_child(sens)

	_fov_label = Label.new()
	vb.add_child(_fov_label)
	var fov: HSlider = HSlider.new()
	fov.min_value = 70.0
	fov.max_value = 110.0
	fov.step = 1.0
	fov.value = Settings.fov
	fov.value_changed.connect(func(v: float) -> void:
		Settings.fov = v
		_refresh_labels())
	vb.add_child(fov)

	for entry: Array in [["PAUSE_RESUME", resume], ["PAUSE_RESTART", func() -> void: restart_requested.emit()], ["PAUSE_QUIT", func() -> void: get_tree().quit()]]:
		var b: Button = Button.new()
		b.text = tr(entry[0])
		b.custom_minimum_size.y = 48
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(entry[1] as Callable)
		vb.add_child(b)
	_refresh_labels()
	visible = false


func _refresh_labels() -> void:
	_sens_label.text = "%s : %.2f" % [tr("OPT_SENS"), Settings.mouse_sensitivity]
	_fov_label.text = "%s : %d" % [tr("OPT_FOV"), int(Settings.fov)]


func _unhandled_input(event: InputEvent) -> void:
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


func resume() -> void:
	visible = false
	get_tree().paused = false
	Settings.save_settings()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
