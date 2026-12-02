extends Node
## Debug helpers. Disabled in exported release builds.
##
## Command line (after `--`):
##   --capture=<path.png> [--capture-delay=<frames>]  save a screenshot then quit
##   --room=<n>        start in room n
##   --god             invincible player
##   --smoke-test      quit after a few frames
##   --test            run the integration test (tests/integration_test.gd)
## In game (debug builds): F1 god mode, F2 kill all enemies, F3 next room, F4 boss room, F5 FPS.

var enabled: bool = OS.is_debug_build()
var args: Dictionary = {}
var show_fps: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	args = _parse_user_args()
	if not enabled:
		args.clear()
		return
	if args.has("quality"):
		Settings.quality = int(args["quality"])
		Settings.apply_all()
	if args.has("capture"):
		var delay: int = int(args.get("capture-delay", "30"))
		_capture_after(str(args["capture"]), delay)


func has_arg(arg_name: String) -> bool:
	return args.has(arg_name)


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
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		print("[Debug] camera pos=%s fps=%d draw_calls=%d" % [cam.global_position, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for c: Node in cam.get_children():
			for v: Node in c.get_children():
				if v is Node3D:
					print("[Debug]   %s/%s visible=%s pos=%s" % [c.name, v.name, (v as Node3D).is_visible_in_tree(), (v as Node3D).position])
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(path)
	print("[Debug] capture saved: %s (err=%d)" % [path, err])
	get_tree().quit(0 if err == OK else 1)
