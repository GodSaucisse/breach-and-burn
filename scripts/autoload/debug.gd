extends Node
## Debug helpers. Disabled in exported release builds.
##
## Capture mode: run the game with `-- --capture=<path.png> [--capture-delay=<frames>]`
## to save the viewport as a PNG, then quit. Used for automated visual checks.

var enabled: bool = OS.is_debug_build()


func _ready() -> void:
	if not enabled:
		return
	var args: Dictionary = _parse_user_args()
	if args.has("capture"):
		var delay: int = int(args.get("capture-delay", "30"))
		_capture_after(str(args["capture"]), delay)


func _parse_user_args() -> Dictionary:
	var result: Dictionary = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			result[parts[0]] = parts[1] if parts.size() > 1 else ""
	return result


func _capture_after(path: String, frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	print("[Debug] capture saved: %s (err=%d)" % [path, err])
	get_tree().quit(0 if err == OK else 1)
