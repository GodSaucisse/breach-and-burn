extends Node3D
## Phase 0 boot scene: proves the project launches.


func _ready() -> void:
	print("[Main] Breach & Burn started")
	if "--smoke-test" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		print("[Main] smoke test OK")
		get_tree().quit(0)
