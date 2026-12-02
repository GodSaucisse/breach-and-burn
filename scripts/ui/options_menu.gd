class_name OptionsMenu
extends CanvasLayer
## Full options: controls, audio, graphics, key/button remapping. Saved on close.
## Used by the title screen and the pause menu.

signal closed

var _tabs: TabContainer
var _waiting_action: StringName = &""
var _waiting_pad: bool = false
var _waiting_button: Button
var _bind_list: VBoxContainer


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = UiStyle.dim_layer(self)
	dim.color = Color(0, 0, 0, 0.8)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -600
	panel.offset_right = 600
	panel.offset_top = -420
	panel.offset_bottom = 420
	dim.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(UiStyle.label(tr("OPT_TITLE"), 40, UiStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_size_override("font_size", 20)
	vb.add_child(_tabs)
	_build_controls_tab()
	_build_audio_tab()
	_build_graphics_tab()
	_build_access_tab()
	_build_bindings_tab()
	var back: Button = UiStyle.button(tr("OPT_BACK"))
	back.pressed.connect(close)
	vb.add_child(back)
	back.grab_focus.call_deferred()


func _page(title: String) -> VBoxContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var page: VBoxContainer = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	scroll.add_child(page)
	return page


func _slider(page: VBoxContainer, label_key: String, min_v: float, max_v: float, step: float, value: float, fmt: String, on_change: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = UiStyle.label(tr(label_key), 20)
	l.custom_minimum_size.x = 420
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	var s: HSlider = HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var v: Label = UiStyle.label(fmt % value, 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	v.custom_minimum_size.x = 90
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(v)
	s.value_changed.connect(func(x: float) -> void:
		v.text = fmt % x
		on_change.call(x))
	page.add_child(row)


func _option(page: VBoxContainer, label_key: String, items: Array, selected: int, on_change: Callable) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var l: Label = UiStyle.label(tr(label_key), 20)
	l.custom_minimum_size.x = 420
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	var o: OptionButton = OptionButton.new()
	o.add_theme_font_size_override("font_size", 20)
	for it: Variant in items:
		o.add_item(str(it))
	o.selected = selected
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.item_selected.connect(func(i: int) -> void: on_change.call(i))
	row.add_child(o)
	page.add_child(row)


func _check(page: VBoxContainer, label_key: String, value: bool, on_change: Callable) -> void:
	var c: CheckButton = CheckButton.new()
	c.text = tr(label_key)
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 20)
	c.toggled.connect(func(b: bool) -> void: on_change.call(b))
	page.add_child(c)


func _build_controls_tab() -> void:
	var p: VBoxContainer = _page(tr("OPT_TAB_CONTROLS"))
	_slider(p, "OPT_SENS", 0.1, 3.0, 0.05, Settings.mouse_sensitivity, "%.2f", func(x: float) -> void: Settings.mouse_sensitivity = x)
	_slider(p, "OPT_PAD_SENS", 0.2, 3.0, 0.05, Settings.gamepad_sensitivity, "%.2f", func(x: float) -> void: Settings.gamepad_sensitivity = x)
	_slider(p, "OPT_AIM_ASSIST", 0.0, 1.0, 0.05, Settings.aim_assist, "%.2f", func(x: float) -> void: Settings.aim_assist = x)
	_slider(p, "OPT_FOV", 70.0, 110.0, 1.0, Settings.fov, "%d", func(x: float) -> void: Settings.fov = x)
	_check(p, "OPT_INVERT_Y", Settings.invert_y, func(b: bool) -> void: Settings.invert_y = b)


func _build_audio_tab() -> void:
	var p: VBoxContainer = _page(tr("OPT_TAB_AUDIO"))
	for bus: String in Settings.AUDIO_BUSES:
		_slider(p, "OPT_VOL_" + bus.to_upper(), 0.0, 1.0, 0.05, float(Settings.volumes[bus]), "%.2f", func(x: float) -> void:
			Settings.volumes[bus] = x
			Settings.apply_audio())


func _build_graphics_tab() -> void:
	var p: VBoxContainer = _page(tr("OPT_TAB_GRAPHICS"))
	_option(p, "OPT_QUALITY", [tr("OPT_LOW"), tr("OPT_MEDIUM"), tr("OPT_HIGH")], Settings.quality, func(i: int) -> void:
		Settings.quality = i
		Settings.apply_all())
	_option(p, "OPT_DISPLAY", [tr("OPT_WINDOWED"), tr("OPT_FULLSCREEN"), tr("OPT_BORDERLESS")], Settings.display_mode, func(i: int) -> void:
		Settings.display_mode = i
		Settings.apply_display())
	var res: Array = []
	for r: Vector2i in Settings.RESOLUTIONS:
		res.append("%d × %d" % [r.x, r.y])
	_option(p, "OPT_RESOLUTION", res, Settings.resolution_index, func(i: int) -> void:
		Settings.resolution_index = i
		Settings.apply_display())
	_slider(p, "OPT_RENDER_SCALE", 0.5, 1.0, 0.05, Settings.render_scale, "%.2f", func(x: float) -> void:
		Settings.render_scale = x
		Settings.apply_display())
	var fps: Array = []
	for f: int in Settings.FPS_CHOICES:
		fps.append(tr("OPT_UNLIMITED") if f == 0 else str(f))
	_option(p, "OPT_MAX_FPS", fps, maxi(0, Settings.FPS_CHOICES.find(Settings.max_fps)), func(i: int) -> void:
		Settings.max_fps = Settings.FPS_CHOICES[i]
		Settings.apply_display())
	_check(p, "OPT_VSYNC", Settings.vsync, func(b: bool) -> void:
		Settings.vsync = b
		Settings.apply_display())
	_slider(p, "OPT_BRIGHTNESS", 0.6, 1.4, 0.05, Settings.brightness, "%.2f", func(x: float) -> void:
		Settings.brightness = x
		Settings.apply_filter())


func _build_access_tab() -> void:
	var p: VBoxContainer = _page(tr("OPT_TAB_ACCESS"))
	_option(p, "OPT_COLORBLIND", [tr("OPT_CB_OFF"), tr("OPT_CB_PROTAN"), tr("OPT_CB_DEUTAN"), tr("OPT_CB_TRITAN")], Settings.colorblind, func(i: int) -> void:
		Settings.colorblind = i
		Settings.apply_filter())
	_check(p, "OPT_SUBTITLES", Settings.subtitles, func(b: bool) -> void: Settings.subtitles = b)
	_option(p, "OPT_SUBTITLE_SIZE", [tr("OPT_SMALL"), tr("OPT_MEDIUM"), tr("OPT_LARGE")], Settings.subtitle_size, func(i: int) -> void:
		Settings.subtitle_size = i
		Settings.graphics_changed.emit())
	_slider(p, "OPT_SHAKE", 0.0, 1.0, 0.05, Settings.screen_shake, "%.2f", func(x: float) -> void: Settings.screen_shake = x)
	_slider(p, "OPT_FLASH", 0.2, 1.0, 0.05, Settings.flash_intensity, "%.2f", func(x: float) -> void: Settings.flash_intensity = x)


func _build_bindings_tab() -> void:
	var p: VBoxContainer = _page(tr("OPT_TAB_BINDINGS"))
	p.add_child(UiStyle.label(tr("OPT_BIND_HELP"), 17, Color(0.8, 0.8, 0.8)))
	_bind_list = VBoxContainer.new()
	_bind_list.add_theme_constant_override("separation", 4)
	p.add_child(_bind_list)
	var reset: Button = UiStyle.button(tr("OPT_BIND_RESET"))
	reset.pressed.connect(func() -> void:
		Settings.reset_bindings()
		_refresh_bindings())
	p.add_child(reset)
	_refresh_bindings()


func _refresh_bindings() -> void:
	for c: Node in _bind_list.get_children():
		c.queue_free()
	for a: StringName in Settings.REMAPPABLE:
		var row: HBoxContainer = HBoxContainer.new()
		var l: Label = UiStyle.label(tr("ACTION_" + String(a).to_upper()), 19)
		l.custom_minimum_size.x = 420
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(l)
		for pad: bool in [false, true]:
			var b: Button = UiStyle.button(Settings.action_label(a, pad), 18)
			b.custom_minimum_size = Vector2(230, 38)
			b.pressed.connect(_start_rebind.bind(a, pad, b))
			row.add_child(b)
		_bind_list.add_child(row)


func _start_rebind(action: StringName, pad: bool, b: Button) -> void:
	_waiting_action = action
	_waiting_pad = pad
	_waiting_button = b
	b.text = tr("OPT_PRESS_KEY")


func _input(event: InputEvent) -> void:
	if _waiting_action == &"":
		return
	var accept: bool = false
	if _waiting_pad:
		accept = event is InputEventJoypadButton and event.is_pressed()
		if event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.6:
			var m: InputEventJoypadMotion = (event as InputEventJoypadMotion).duplicate() as InputEventJoypadMotion
			m.axis_value = signf(m.axis_value)
			event = m
			accept = true
	else:
		accept = (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed()
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE and _waiting_action != &"pause":
			_waiting_action = &""
			_refresh_bindings()
			get_viewport().set_input_as_handled()
			return
	if not accept:
		return
	var ev: InputEvent = event.duplicate() as InputEvent
	if ev is InputEventKey:
		var k: InputEventKey = ev
		var clean: InputEventKey = InputEventKey.new()
		clean.physical_keycode = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		ev = clean
	elif ev is InputEventMouseButton:
		var mb: InputEventMouseButton = InputEventMouseButton.new()
		mb.button_index = (ev as InputEventMouseButton).button_index
		ev = mb
	ev.device = -1
	Settings.rebind(_waiting_action, ev)
	_waiting_action = &""
	get_viewport().set_input_as_handled()
	_refresh_bindings.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _waiting_action == &"" and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()
