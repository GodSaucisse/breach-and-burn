extends Node3D
## Phase 1 game scene: builds the prototype level, spawns the player and UI, handles death/victory.

const ROOM_PATHS: Array[String] = [
	"res://data/rooms/proto_00_start.tres",
	"res://data/rooms/proto_01_courtyard.tres",
	"res://data/rooms/proto_02_warehouse.tres",
	"res://data/rooms/proto_03_plaza.tres",
	"res://data/rooms/proto_04_boss.tres",
]
const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const START_WEAPONS: Array[String] = ["res://data/weapons/assault_rifle.tres", "res://data/weapons/pistol.tres"]

var level: Level
var player: Player
var hud: Hud
var pause_menu: PauseMenu
var kills: int = 0
var elapsed: float = 0.0
var _ended: bool = false


func _ready() -> void:
	add_to_group("game")
	get_tree().paused = false
	Fx.clear_all()
	RunManager.start_run(int(Debug.args.get("seed", "0")))
	_setup_environment()

	level = Level.new()
	level.name = "Level"
	add_child(level)
	var datas: Array[RoomData] = []
	for p: String in ROOM_PATHS:
		datas.append(load(p) as RoomData)
	level.build(datas, RunManager.rng)

	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	var start_room: int = int(Debug.args.get("room", "0"))
	player.global_transform = level.get_start_transform(start_room)
	if Debug.has_arg("enter"):
		player.global_position += Vector3(0, 0, -6.0)
	if Debug.args.has("yaw"):
		player.rotation.y = deg_to_rad(float(Debug.args["yaw"]))
	for i: int in range(start_room - 1, -1, -1):
		if level.rooms[i].exit_door != null:
			level.rooms[i].exit_door.open(true)
		level.rooms[i].status = Room.Status.CLEARED
	for w: String in START_WEAPONS:
		player.weapons.give(load(w) as WeaponData)
	player.weapons.equip(0)
	player.god_mode = Debug.has_arg("god")

	hud = Hud.new()
	add_child(hud)
	hud.setup(player)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(restart)

	EventBus.player_died.connect(_on_player_died)
	EventBus.boss_defeated.connect(_on_victory)
	EventBus.enemy_killed.connect(func(_e: Node3D) -> void: kills += 1)

	if start_room == 0:
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_START"))

	if "o" in str(Debug.args.get("envoff", "")):
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			for n: Node in find_children("*", "OmniLight3D", true, false):
				(n as OmniLight3D).visible = false
			for n: Node in Fx.find_children("*", "OmniLight3D", true, false):
				(n as OmniLight3D).visible = false)
	if Debug.has_arg("smoke-test"):
		_smoke_test()
	if Debug.has_arg("test"):
		var t: Node = (load("res://tests/integration_test.gd") as GDScript).new()
		add_child(t)


func _process(delta: float) -> void:
	if not _ended:
		elapsed += delta


func _unhandled_input(event: InputEvent) -> void:
	if _ended and (event.is_action_pressed("reload") or event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")):
		restart()
		return
	if Debug.enabled and event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_F1:
				player.god_mode = not player.god_mode
				EventBus.banner.emit("GOD MODE %s" % ("ON" if player.god_mode else "OFF"))
			KEY_F2:
				var r: Room = level.active_room()
				if r != null:
					r.kill_all()
			KEY_F3:
				_debug_goto(_next_room_index())
			KEY_F4:
				_debug_goto(level.rooms.size() - 1)
			KEY_F5:
				Debug.show_fps = not Debug.show_fps


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _next_room_index() -> int:
	for i: int in level.rooms.size():
		if level.rooms[i].status != Room.Status.CLEARED:
			return mini(i + 1, level.rooms.size() - 1)
	return level.rooms.size() - 1


func _debug_goto(index: int) -> void:
	for i: int in index:
		var r: Room = level.rooms[i]
		r.kill_all()
		r.status = Room.Status.CLEARED
		if r.exit_door != null:
			r.exit_door.open(true)
	player.teleport(level.get_start_transform(index).origin)


func _on_player_died() -> void:
	_ended = true
	await get_tree().create_timer(1.2).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_end_screen(tr("DEATH_TITLE"), _stats_text())


func _on_victory() -> void:
	_ended = true
	player.god_mode = true
	EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_VICTORY")
	await get_tree().create_timer(2.5).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.show_end_screen(tr("VICTORY_TITLE"), _stats_text())


func _stats_text() -> String:
	var t: int = int(elapsed)
	var stats: String = tr("END_STATS").format({"kills": kills, "time": "%d:%02d" % [t / 60, t % 60], "seed": RunManager.seed_value})
	return stats + "\n\n" + tr("END_RESTART").format({"key": Settings.action_label(&"reload")})


func _setup_environment() -> void:
	var env: Environment = Environment.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.24, 0.45)
	sky_mat.sky_horizon_color = Color(0.95, 0.55, 0.3)
	sky_mat.ground_horizon_color = Color(0.55, 0.35, 0.25)
	sky_mat.ground_bottom_color = Color(0.15, 0.12, 0.1)
	sky_mat.sun_angle_max = 20.0
	sky_mat.energy_multiplier = 0.9
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.2
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.85, 0.55, 0.35)
	env.fog_density = 0.002
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.1
	var flags: String = str(Debug.args.get("envoff", ""))
	if "f" in flags:
		env.fog_enabled = false
	if "s" in flags:
		env.ssao_enabled = false
	if "g" in flags:
		env.glow_enabled = false
	if "a" in flags:
		env.adjustment_enabled = false
	if "m" in flags:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if "k" in flags:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.5, 0.45, 0.5)
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	if "h" in flags:
		sun.shadow_enabled = false
	if "d" in flags:
		sun.visible = false
	add_child(sun)


func _smoke_test() -> void:
	for i: int in 10:
		await get_tree().physics_frame
	print("[Game] rooms=%d nav_polygons=%d" % [level.rooms.size(), level.nav_region.navigation_mesh.get_polygon_count()])
	print("[Game] smoke test OK")
	get_tree().quit(0)
