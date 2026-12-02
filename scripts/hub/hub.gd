extends Node3D
## Headquarters: a hangar the player walks around between runs.
## Four characters (Commander, Armourer, Engineer, Recruiter) open their panels with the interact key.
## The hangar gets more equipped as permanent progression grows.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const SOLDIER: String = "res://assets/models/generated/characters/militia_soldier.glb"
const W: float = 36.0
const D: float = 30.0
const H: float = 11.0

## id, position, facing yaw, cloth color, accent color
const NPCS: Array = [
	["commander", Vector3(0, 0, -11.5), PI, Color(0.25, 0.3, 0.22), Color(0.85, 0.15, 0.1)],
	["armourer", Vector3(-13.5, 0, -4), -PI * 0.5, Color(0.3, 0.24, 0.18), Color(1.0, 0.55, 0.1)],
	["engineer", Vector3(13.5, 0, -4), PI * 0.5, Color(0.2, 0.28, 0.38), Color(0.2, 0.85, 1.0)],
	["recruiter", Vector3(-13.5, 0, 7), -PI * 0.5, Color(0.28, 0.28, 0.3), Color(0.4, 1.0, 0.5)],
]

var player: Player
var _npc_nodes: Dictionary = {}
var _nearby: String = ""
var _panel_open: bool = false
var _prompt: Label
var _helix_label: Label
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("hub")
	get_tree().paused = false
	Engine.time_scale = 1.0
	_rng.seed = 42
	_build_environment()
	_build_hangar()
	_build_stations()
	_build_progress_decor()
	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	player.global_position = Vector3(0, 0.1, 9.0)
	player.rotation.y = 0.0
	player.weapons.visible = false
	player.weapons.set_process(false)
	_build_ui()
	var pause: PauseMenu = PauseMenu.new()
	add_child(pause)
	pause.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	AudioManager.play_music(&"explore")
	SaveManager.changed.connect(_refresh_helix)
	if Debug.args.has("look"):
		# Screenshot helper: stand in front of a station, facing it.
		var target: Node3D = _npc_nodes.get(str(Debug.args["look"])) as Node3D
		if target != null:
			var to: Vector3 = target.global_position + Vector3(6.5, 0, 1.6)
			player.global_position = Vector3(to.x, 0.1, to.z)
			player.rotation.y = PI * 0.5
	if Debug.args.has("panel"):
		get_tree().create_timer(0.5).timeout.connect(func() -> void: open_panel(str(Debug.args["panel"])))


func _process(_delta: float) -> void:
	if player == null or _panel_open:
		return
	_nearby = ""
	for id: String in _npc_nodes:
		if player.global_position.distance_to((_npc_nodes[id] as Node3D).global_position) < 3.2:
			_nearby = id
	if _nearby != "":
		_prompt.text = tr("HUB_TALK").format({"key": Settings.action_label(&"interact"), "name": tr("NPC_" + _nearby.to_upper())})
	else:
		_prompt.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if _nearby != "" and not _panel_open and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		open_panel(_nearby)


func open_panel(id: String) -> void:
	_panel_open = true
	_prompt.text = ""
	var p: HubPanel = HubPanel.new()
	p.npc = id
	p.closed.connect(func() -> void: _panel_open = false)
	add_child(p)


# --- UI --------------------------------------------------------------------------------------

func _build_ui() -> void:
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	_prompt = UiStyle.label("", 26, Color(0.6, 1.0, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -500
	_prompt.offset_right = 500
	_prompt.offset_top = 80
	_prompt.offset_bottom = 130
	ui.add_child(_prompt)
	_helix_label = UiStyle.label("", 28, Color(0.3, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_helix_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_helix_label.offset_left = -520
	_helix_label.offset_right = -36
	_helix_label.offset_top = 26
	_helix_label.offset_bottom = 70
	ui.add_child(_helix_label)
	var hint: Label = UiStyle.label(tr("HUB_HINT"), 20, Color(1, 1, 1, 0.75))
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hint.offset_left = 36
	hint.offset_top = 26
	hint.offset_right = 900
	hint.offset_bottom = 70
	ui.add_child(hint)
	_refresh_helix()


func _refresh_helix() -> void:
	_helix_label.text = "◆ %s : %d" % [tr("HELIX_DATA"), SaveManager.helix_data]


# --- Hangar -----------------------------------------------------------------------------------

func _box(center: Vector3, size: Vector3, mat: Material, collide: bool = true) -> Node3D:
	var root: Node3D
	if collide:
		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = Layers.WORLD
		var cs: CollisionShape3D = CollisionShape3D.new()
		var bs: BoxShape3D = BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		root = body
	else:
		root = Node3D.new()
	root.position = center
	Util.add_box_mesh(root, size, Vector3.ZERO, mat)
	add_child(root)
	return root


func _build_hangar() -> void:
	var floor_mat: Material = Util.stylized(Color(0.36, 0.34, 0.32), 5)
	var wall_mat: Material = Util.stylized(Color(0.33, 0.38, 0.3), 5, 0.5)
	var beam_mat: Material = Util.stylized(Color(0.3, 0.28, 0.26), 0)
	_box(Vector3(0, -0.5, 0), Vector3(W + 2, 1, D + 2), floor_mat)
	_box(Vector3(-W * 0.5 - 0.5, H * 0.5, 0), Vector3(1, H, D + 2), wall_mat)
	_box(Vector3(W * 0.5 + 0.5, H * 0.5, 0), Vector3(1, H, D + 2), wall_mat)
	_box(Vector3(0, H * 0.5, -D * 0.5 - 0.5), Vector3(W + 2, H, 1), wall_mat)
	# Front: big open hangar door frame (the sunset is visible outside)
	_box(Vector3(-W * 0.35, H * 0.5, D * 0.5 + 0.5), Vector3(W * 0.3, H, 1), wall_mat)
	_box(Vector3(W * 0.35, H * 0.5, D * 0.5 + 0.5), Vector3(W * 0.3, H, 1), wall_mat)
	_box(Vector3(0, H - 1.5, D * 0.5 + 0.5), Vector3(W * 0.4, 3, 1), wall_mat)
	# Roof beams + roof
	for i: int in 7:
		var z: float = -D * 0.5 + 2.0 + i * (D - 4.0) / 6.0
		_box(Vector3(0, H - 0.4, z), Vector3(W, 0.5, 0.4), beam_mat, false)
	_box(Vector3(0, H + 0.3, 0), Vector3(W + 2, 0.6, D + 2), wall_mat)
	# Yellow floor markings
	var paint: Material = Util.stylized(Color(0.95, 0.75, 0.15), 0)
	for i: int in 6:
		_box(Vector3(0, 0.01, -9.0 + i * 3.4), Vector3(0.25, 0.02, 1.6), paint, false)
	# Squad emblem on the back wall
	var emblem: Label3D = Label3D.new()
	emblem.text = tr("HUB_EMBLEM")
	emblem.font_size = 96
	emblem.outline_size = 16
	emblem.pixel_size = 0.02
	emblem.modulate = Color(1.0, 0.55, 0.15)
	emblem.position = Vector3(0, 7.5, -D * 0.5 + 0.05)
	add_child(emblem)
	# Ceiling lights
	for x: float in [-10.0, 0.0, 10.0]:
		for z: float in [-8.0, 4.0]:
			var l: OmniLight3D = OmniLight3D.new()
			l.position = Vector3(x, H - 1.2, z)
			l.light_color = Color(1.0, 0.85, 0.65)
			l.light_energy = 2.4
			l.omni_range = 14.0
			add_child(l)
			_box(Vector3(x, H - 0.9, z), Vector3(1.2, 0.15, 0.5), Util.material(Color(1.0, 0.9, 0.7), 4.0), false)
	# Some kit props along the walls
	for p: Array in [["crates", Vector3(-15, 0, -12)], ["barrel_red", Vector3(-16.5, 0, 12)], ["barrel_blue", Vector3(-15.5, 0, 13)],
			["sandbags", Vector3(15, 0, 12)], ["crates", Vector3(15.5, 0, -12.5)], ["barrel_red", Vector3(6, 0, -13.5)]]:
		var n: Node3D = CityDresser.instance(p[0])
		if n != null:
			add_child(n)
			n.position = p[1]
			n.rotation.y = _rng.randf() * TAU


func _build_stations() -> void:
	var ps: PackedScene = load(SOLDIER) as PackedScene
	for n: Array in NPCS:
		var id: String = n[0]
		var root: Node3D = Node3D.new()
		root.position = n[1]
		root.rotation.y = n[2]
		add_child(root)
		_npc_nodes[id] = root
		if ps != null:
			var model: Node3D = ps.instantiate() as Node3D
			root.add_child(model)
			_recolor(model, n[3], n[4])
		var tag: Label3D = Label3D.new()
		tag.text = "%s\n%s" % [tr("NPC_" + id.to_upper()), tr("NPC_" + id.to_upper() + "_ROLE")]
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.font_size = 34
		tag.outline_size = 10
		tag.pixel_size = 0.006
		tag.modulate = (n[4] as Color).lightened(0.3)
		tag.position = Vector3(0, 2.45, 0)
		root.add_child(tag)
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = n[4]
		light.light_energy = 1.0
		light.omni_range = 4.5
		light.position = Vector3(0, 2.6, -1.0)
		root.add_child(light)
		_station_props(id, root, n[4])


func _station_props(id: String, root: Node3D, accent: Color) -> void:
	var wood: Material = Util.stylized(Color(0.45, 0.32, 0.2))
	var metal: Material = Util.stylized(Color(0.3, 0.32, 0.34))
	match id:
		"commander":
			# Map table with a glowing sector map
			Util.add_box_mesh(root, Vector3(3.0, 0.9, 1.6), Vector3(0, 0.45, -1.4), wood)
			Util.add_box_mesh(root, Vector3(2.8, 0.03, 1.4), Vector3(0, 0.92, -1.4), Util.material(Color(0.3, 0.8, 0.5), 1.5))
			for i: int in 4:
				Util.add_box_mesh(root, Vector3(0.12, 0.2, 0.12), Vector3(-1.0 + i * 0.65, 1.05, -1.4 + (i % 2) * 0.3), Util.material(Color(1.0, 0.3, 0.1), 2.0))
		"armourer":
			# Weapon rack showing every weapon
			Util.add_box_mesh(root, Vector3(4.0, 2.2, 0.3), Vector3(0, 1.1, 1.3), metal)
			var i: int = 0
			for r: Resource in Database.weapons():
				var w: Node3D = WeaponModels.build(r as WeaponData)
				root.add_child(w)
				w.position = Vector3(-1.5 + (i % 3) * 1.5, 0.7 + (i / 3) * 0.8, 1.1)
				w.rotation.y = PI * 0.5
				w.scale = Vector3.ONE * 1.4
				i += 1
		"engineer":
			# Workbench + holographic screen
			Util.add_box_mesh(root, Vector3(3.0, 0.95, 1.2), Vector3(0, 0.475, -1.3), metal)
			Util.add_box_mesh(root, Vector3(1.6, 0.9, 0.05), Vector3(0, 1.7, -1.6), Util.material(Color(accent.r, accent.g, accent.b, 0.6), 2.5, true))
		"recruiter":
			# Operator line-up (silhouettes in operator colors)
			var j: int = 0
			for r: Resource in Database.operators():
				var op: OperatorData = r as OperatorData
				# Operator line-up: soldier model in the operator's colors, dark silhouette while locked.
				var unlocked: bool = SaveManager.is_unlocked(op.id, op.unlock_cost)
				var ps: PackedScene = load(SOLDIER) as PackedScene
				var holder: Node3D = Node3D.new()
				holder.position = Vector3(1.0 + j * 1.1, 0.0, 1.6)
				holder.rotation.y = PI
				var size: float = {&"bulldozer": 1.15, &"flicker": 0.93}.get(op.id, 1.0)
				holder.scale = Vector3.ONE * size
				root.add_child(holder)
				if ps != null:
					var model: Node3D = ps.instantiate() as Node3D
					holder.add_child(model)
					if unlocked:
						_recolor(model, op.color.darkened(0.25), op.color.lightened(0.2))
					else:
						_recolor(model, Color(0.1, 0.1, 0.11), Color(0.2, 0.2, 0.22))
				if SaveManager.selected_operator == op.id:
					var spot: OmniLight3D = OmniLight3D.new()
					spot.light_color = op.color
					spot.light_energy = 1.6
					spot.omni_range = 2.2
					spot.position = Vector3(0, 2.3, -0.4)
					holder.add_child(spot)
				j += 1


## Extra equipment appears as the squad progresses (upgrades + unlocks).
func _build_progress_decor() -> void:
	var progress: int = SaveManager.total_upgrade_levels() + SaveManager.unlocked.size()
	if progress >= 2:
		for x: float in [-8.0, 8.0]:
			var banner: MeshInstance3D = Util.add_box_mesh(self, Vector3(2.0, 4.0, 0.05), Vector3(x, 6.5, -D * 0.5 + 0.1), Util.material(Color(0.8, 0.25, 0.1)))
			banner.name = "Banner"
	if progress >= 6:
		var car: Node3D = CityDresser.instance("car_wreck")
		if car != null:
			add_child(car)
			car.position = Vector3(9.0, 0, 8.0)
			car.rotation.y = 0.4
	if progress >= 12:
		for z: float in [-2.0, 2.0]:
			var n: Node3D = CityDresser.instance("crates")
			if n != null:
				add_child(n)
				n.position = Vector3(-6.0, 0, z)


func _recolor(model: Node3D, cloth: Color, accent: Color) -> void:
	for n: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for i: int in mi.mesh.get_surface_count():
			var src: Material = mi.mesh.surface_get_material(i)
			var mname: String = src.resource_name if src != null else ""
			match mname:
				"cloth": mi.set_surface_override_material(i, Util.stylized(cloth))
				"cloth_dark": mi.set_surface_override_material(i, Util.stylized(cloth.darkened(0.35)))
				"accent": mi.set_surface_override_material(i, Util.material(accent, 0.8))
				_:
					if src is StandardMaterial3D:
						var c: Color = (src as StandardMaterial3D).albedo_color
						mi.set_surface_override_material(i, Util.stylized(Color(c.r, c.g, c.b)))


func _build_environment() -> void:
	var env: Environment = Environment.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.24, 0.45)
	sky_mat.sky_horizon_color = Color(0.95, 0.55, 0.3)
	sky_mat.ground_horizon_color = Color(0.55, 0.35, 0.25)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.48)
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.75, 0.5)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-20.0, 180.0, 0.0)
	add_child(sun)
	Settings.apply_quality(env, sun)
	env.fog_density = 0.002
	env.fog_light_color = Color(0.9, 0.7, 0.5)
	env.fog_sky_affect = 0.0
	env.adjustment_contrast = 1.1
