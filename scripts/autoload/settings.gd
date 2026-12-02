extends Node
## Player options, saved to user://settings.cfg: controls (sensitivity, invert, FOV, aim assist,
## key bindings), audio volumes, graphics (quality, display mode, resolution, render scale).

signal graphics_changed

const PATH: String = "user://settings.cfg"
const AUDIO_BUSES: Array[String] = ["Master", "Music", "SFX", "Voice", "UI"]
const RESOLUTIONS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
## Actions shown in the remapping menu (in order).
const REMAPPABLE: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"jump", &"sprint", &"crouch", &"dash",
	&"fire", &"aim", &"reload", &"weapon_next", &"weapon_prev", &"interact", &"tactical", &"ability",
	&"run_details", &"pause",
]
const JOY_NAMES: Dictionary = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}

# Controls
var mouse_sensitivity: float = 1.0
var gamepad_sensitivity: float = 1.0
var invert_y: bool = false
var fov: float = 90.0
## 0 = off, 1 = strong. Gamepad only.
var aim_assist: float = 0.5
# Audio (linear 0..1)
var volumes: Dictionary = {"Master": 0.8, "Music": 0.6, "SFX": 0.8, "Voice": 0.8, "UI": 0.7}
# Graphics
## 0 = low, 1 = medium, 2 = high
var quality: int = 2
## 0 = windowed, 1 = fullscreen, 2 = borderless fullscreen
var display_mode: int = 0
var resolution_index: int = 0
var render_scale: float = 1.0
var vsync: bool = true
## 0 = unlimited, otherwise frames per second.
var max_fps: int = 0
const FPS_CHOICES: Array[int] = [0, 30, 60, 120, 144]
var brightness: float = 1.0
# Accessibility
var subtitles: bool = true
## 0 = small, 1 = medium, 2 = large
var subtitle_size: int = 1
## Multiplies camera shake (0 = none).
var screen_shake: float = 1.0
## Multiplies the flashbang white-out (0.2 minimum so it stays readable as an event).
var flash_intensity: float = 1.0
## 0 = off, 1 = protanopia, 2 = deuteranopia, 3 = tritanopia
var colorblind: int = 0
var _filter_layer: CanvasLayer
var _filter_mat: ShaderMaterial

## True when the last input came from a gamepad (switches button prompts and aim assist).
var using_gamepad: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	# Debug overrides for performance checks: --quality=0..2 --scale=0.5..1
	if OS.is_debug_build():
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--quality="):
				quality = int(arg.get_slice("=", 1))
			elif arg.begins_with("--scale="):
				render_scale = float(arg.get_slice("=", 1))
			elif arg.begins_with("--colorblind="):
				colorblind = int(arg.get_slice("=", 1))
	apply_all()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4):
		using_gamepad = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0):
		using_gamepad = false


# --- Persistence ------------------------------------------------------------------------

func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		# First launch: integrated GPUs (laptops) start in medium quality at 80% resolution (FSR) to keep 60 FPS.
		if DisplayServer.get_name() != "headless" and is_low_power_gpu():
			quality = 1
			render_scale = 0.8
		return
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	gamepad_sensitivity = float(cfg.get_value("controls", "gamepad_sensitivity", gamepad_sensitivity))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	aim_assist = float(cfg.get_value("controls", "aim_assist", aim_assist))
	fov = float(cfg.get_value("video", "fov", fov))
	quality = int(cfg.get_value("video", "quality", quality))
	display_mode = int(cfg.get_value("video", "display_mode", display_mode))
	resolution_index = int(cfg.get_value("video", "resolution_index", resolution_index))
	render_scale = float(cfg.get_value("video", "render_scale", render_scale))
	vsync = bool(cfg.get_value("video", "vsync", vsync))
	max_fps = int(cfg.get_value("video", "max_fps", max_fps))
	brightness = float(cfg.get_value("video", "brightness", brightness))
	subtitles = bool(cfg.get_value("access", "subtitles", subtitles))
	subtitle_size = int(cfg.get_value("access", "subtitle_size", subtitle_size))
	screen_shake = float(cfg.get_value("access", "screen_shake", screen_shake))
	flash_intensity = float(cfg.get_value("access", "flash_intensity", flash_intensity))
	colorblind = int(cfg.get_value("access", "colorblind", colorblind))
	for bus: String in AUDIO_BUSES:
		volumes[bus] = float(cfg.get_value("audio", bus, volumes[bus]))
	var bindings: Dictionary = cfg.get_value("bindings", "actions", {})
	for action: Variant in bindings:
		var a: StringName = StringName(str(action))
		if not InputMap.has_action(a):
			continue
		InputMap.action_erase_events(a)
		for d: Variant in bindings[action]:
			var ev: InputEvent = _deserialize(d as Dictionary)
			if ev != null:
				InputMap.action_add_event(a, ev)


## Integrated / laptop GPU. The adapter type alone is unreliable (D3D12 reports Intel Iris as discrete),
## so the adapter name is checked too.
func is_low_power_gpu() -> bool:
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return true
	var name: String = RenderingServer.get_video_adapter_name().to_lower()
	for k: String in ["iris", "uhd graphics", "hd graphics", "radeon(tm) graphics", "radeon graphics", "vega"]:
		if name.contains(k):
			return true
	return false


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "gamepad_sensitivity", gamepad_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "aim_assist", aim_assist)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "display_mode", display_mode)
	cfg.set_value("video", "resolution_index", resolution_index)
	cfg.set_value("video", "render_scale", render_scale)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "max_fps", max_fps)
	cfg.set_value("video", "brightness", brightness)
	cfg.set_value("access", "subtitles", subtitles)
	cfg.set_value("access", "subtitle_size", subtitle_size)
	cfg.set_value("access", "screen_shake", screen_shake)
	cfg.set_value("access", "flash_intensity", flash_intensity)
	cfg.set_value("access", "colorblind", colorblind)
	for bus: String in AUDIO_BUSES:
		cfg.set_value("audio", bus, volumes[bus])
	var bindings: Dictionary = {}
	for a: StringName in REMAPPABLE:
		var list: Array = []
		for ev: InputEvent in InputMap.action_get_events(a):
			var d: Dictionary = _serialize(ev)
			if not d.is_empty():
				list.append(d)
		bindings[String(a)] = list
	cfg.set_value("bindings", "actions", bindings)
	cfg.save(PATH)


# --- Apply ------------------------------------------------------------------------------

func apply_all() -> void:
	apply_audio()
	apply_display()
	apply_filter()
	graphics_changed.emit()


func apply_audio() -> void:
	for bus: String in AUDIO_BUSES:
		var idx: int = AudioServer.get_bus_index(bus)
		if idx >= 0:
			var v: float = clampf(float(volumes[bus]), 0.0, 1.0)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(idx, v <= 0.001)


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match display_mode:
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var size: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
			var screen: Vector2i = DisplayServer.screen_get_size()
			size = Vector2i(mini(size.x, screen.x), mini(size.y, screen.y))
			DisplayServer.window_set_size(size)
			DisplayServer.window_set_position((screen - size) / 2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = max_fps
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = clampf(render_scale, 0.5, 1.0)
	# FSR upscaling keeps the picture sharp when rendering below native resolution.
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if render_scale < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.fsr_sharpness = 0.4
	vp.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED


## Brightness + colour-blind filter: a full-screen pass on top of everything, only when needed.
func apply_filter() -> void:
	var needed: bool = colorblind > 0 or not is_equal_approx(brightness, 1.0)
	if needed and _filter_layer == null:
		_filter_layer = CanvasLayer.new()
		_filter_layer.layer = 120
		add_child(_filter_layer)
		var rect: ColorRect = ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_filter_mat = ShaderMaterial.new()
		_filter_mat.shader = load("res://assets/shaders/screen_filter.gdshader") as Shader
		rect.material = _filter_mat
		_filter_layer.add_child(rect)
	if _filter_layer != null:
		_filter_layer.visible = needed
		_filter_mat.set_shader_parameter("mode", colorblind)
		_filter_mat.set_shader_parameter("brightness", brightness)


## Applies the graphics quality to an environment and a sun light (called by the game scene).
func apply_quality(env: Environment, sun: DirectionalLight3D) -> void:
	env.ssao_enabled = quality >= 2
	env.glow_enabled = quality >= 1
	env.fog_enabled = quality >= 1
	if sun != null:
		sun.shadow_enabled = quality >= 1
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if quality == 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS


func reset_bindings() -> void:
	InputMap.load_from_project_settings()


# --- Labels -----------------------------------------------------------------------------

## Name of the binding of an action, for the current device (keyboard/mouse or gamepad).
## Physical keys are converted with the keyboard layout: W shows "Z" on AZERTY.
func action_label(action: StringName, gamepad: Variant = null) -> String:
	if not InputMap.has_action(action):
		return "?"
	var pad: bool = using_gamepad if gamepad == null else bool(gamepad)
	for ev: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if is_pad == pad:
			return event_label(ev)
	return "—"


func event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var k: InputEventKey = ev
		var code: Key = k.keycode
		if k.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(k.physical_keycode)
		elif k.physical_keycode != KEY_NONE:
			code = k.physical_keycode
		return OS.get_keycode_string(code).to_upper()
	if ev is InputEventMouseButton:
		return tr("MOUSE_%d" % (ev as InputEventMouseButton).button_index)
	if ev is InputEventJoypadButton:
		return str(JOY_NAMES.get((ev as InputEventJoypadButton).button_index, "B%d" % (ev as InputEventJoypadButton).button_index))
	if ev is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = ev
		match m.axis:
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return tr("PAD_LEFT_STICK")
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y: return tr("PAD_RIGHT_STICK")
	return "?"


## Combined label of the four movement keys (e.g. "ZQSD" or "WASD").
func movement_label() -> String:
	if using_gamepad:
		return tr("PAD_LEFT_STICK")
	var s: String = ""
	for a: StringName in [&"move_forward", &"move_left", &"move_back", &"move_right"]:
		s += action_label(a, false)
	return s


## Replaces the keyboard/mouse (or gamepad) binding of an action.
func rebind(action: StringName, ev: InputEvent) -> void:
	var pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
	for old: InputEvent in InputMap.action_get_events(action):
		var old_pad: bool = old is InputEventJoypadButton or old is InputEventJoypadMotion
		if old_pad == pad:
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, ev)


func _serialize(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		var k: InputEventKey = ev
		return {"t": "key", "p": int(k.physical_keycode), "k": int(k.keycode)}
	if ev is InputEventMouseButton:
		return {"t": "mouse", "b": int((ev as InputEventMouseButton).button_index)}
	if ev is InputEventJoypadButton:
		return {"t": "jb", "b": int((ev as InputEventJoypadButton).button_index)}
	if ev is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = ev
		return {"t": "jm", "a": int(m.axis), "v": m.axis_value}
	return {}


func _deserialize(d: Dictionary) -> InputEvent:
	match str(d.get("t", "")):
		"key":
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = int(d.get("p", 0)) as Key
			k.keycode = int(d.get("k", 0)) as Key
			return k
		"mouse":
			var mb: InputEventMouseButton = InputEventMouseButton.new()
			mb.button_index = int(d["b"]) as MouseButton
			return mb
		"jb":
			var jb: InputEventJoypadButton = InputEventJoypadButton.new()
			jb.button_index = int(d["b"]) as JoyButton
			jb.device = -1
			return jb
		"jm":
			var jm: InputEventJoypadMotion = InputEventJoypadMotion.new()
			jm.axis = int(d["a"]) as JoyAxis
			jm.axis_value = float(d["v"])
			jm.device = -1
			return jm
	return null
