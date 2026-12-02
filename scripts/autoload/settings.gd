extends Node
## Player options, saved to user://settings.cfg.

const PATH: String = "user://settings.cfg"

var mouse_sensitivity: float = 1.0
var gamepad_sensitivity: float = 1.0
var invert_y: bool = false
var fov: float = 90.0


func _ready() -> void:
	load_settings()


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	gamepad_sensitivity = float(cfg.get_value("controls", "gamepad_sensitivity", gamepad_sensitivity))
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	fov = float(cfg.get_value("video", "fov", fov))


func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("controls", "gamepad_sensitivity", gamepad_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("video", "fov", fov)
	cfg.save(PATH)


## Name of the first key/button bound to an action, as printed on the user's keyboard
## (physical keys are converted with the current layout: W shows "Z" on AZERTY).
func action_label(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	for ev: InputEvent in InputMap.action_get_events(action):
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
	return "?"


## Combined label of the four movement keys (e.g. "ZQSD" or "WASD").
func movement_label() -> String:
	var s: String = ""
	for a: StringName in [&"move_forward", &"move_left", &"move_back", &"move_right"]:
		s += action_label(a)
	return s
