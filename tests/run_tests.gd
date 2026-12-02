extends SceneTree
## Minimal headless test runner.
## Usage: godot --headless --path . --script res://tests/run_tests.gd

var _failures: int = 0


func _init() -> void:
	_check(ProjectSettings.get_setting("rendering/renderer/rendering_method") == "forward_plus", "renderer is Forward+")
	for action: String in ["move_forward", "jump", "fire", "aim", "dash", "ability", "pause"]:
		_check(InputMap.has_action(action), "input action '%s' exists" % action)
	_check(ProjectSettings.get_setting("layer_names/3d_physics/layer_1") == "world", "physics layer 1 named 'world'")
	_check(ResourceLoader.exists("res://scenes/main.tscn"), "main scene exists")
	TranslationServer.set_locale("fr")
	print("Tests: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	print(("  [OK]   " if cond else "  [FAIL] ") + label)
	if not cond:
		_failures += 1
