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

## True when the last input came from a gamepad (switches button prompts and aim assist).
var using_gamepad: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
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
		# First launch: integrated GPUs (laptops) start in medium quality to keep 60 FPS.
		if DisplayServer.get_name() != "headless" and RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			quality = 1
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
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = clampf(render_scale, 0.5, 1.0)
	vp.msaa_3d = Viewport.MSAA_2X if quality >= 2 else Viewport.MSAA_DISABLED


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
