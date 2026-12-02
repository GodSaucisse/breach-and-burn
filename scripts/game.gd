extends Node3D
## Game scene: generates the sector from the run seed, spawns the player and UI,
## drives the run flow (perk choice after rooms, shop, implant after the boss, end summary).

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")
const START_WEAPON: String = "res://data/weapons/assault_rifle.tres"
const START_SIDEARM: String = "res://data/weapons/pistol.tres"
const START_TACTICAL: String = "res://data/tactical/frag.tres"
const HUB_SCENE: String = "res://scenes/hub/hub.tscn"

var level: Level
var sector_index: int = 0
var sector: SectorData
var player: Player
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _rain: GPUParticles3D
var hud: Hud
var pause_menu: PauseMenu
var _ended: bool = false
var _menu_open: bool = false


func _ready() -> void:
	add_to_group("game")
	get_tree().paused = false
	Engine.time_scale = 1.0
	Fx.clear_all()
	RunManager.start_run(int(Debug.args.get("seed", "0")))
	sector_index = clampi(int(Debug.args.get("sector", "1")) - 1, 0, SectorGenerator.SECTORS.size() - 1)
	_setup_environment()
	_build_sector(sector_index)

	player = PLAYER_SCENE.instantiate() as Player
	add_child(player)
	var op: OperatorData = RunManager.current_operator()
	player.apply_operator(op)
	player.weapons.give(WeaponInstance.create(op.start_weapon if op.start_weapon != null else load(START_WEAPON) as WeaponData))
	player.weapons.give(WeaponInstance.create(load(START_SIDEARM) as WeaponData))
	player.weapons.equip(0)
	player.set_tactical(load(START_TACTICAL) as TacticalData)
	player.god_mode = Debug.has_arg("god")

	var start_room: int = clampi(int(Debug.args.get("room", "0")), 0, level.rooms.size() - 1)
	if Debug.args.get("room", "") == "boss":
		start_room = level.rooms.size() - 1
	player.global_transform = level.get_start_transform(start_room)
	if Debug.has_arg("enter"):
		player.global_position += Vector3(0, 0, -6.0)
	for i: int in start_room:
		level.rooms[i].status = Room.Status.CLEARED
		level.rooms[i].open_exit()
	if Debug.args.has("money"):
		RunManager.add_money(int(Debug.args["money"]))

	hud = Hud.new()
	add_child(hud)
	hud.setup(player)
	var details: RunDetails = RunDetails.new()
	details.player = player
	add_child(details)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(func() -> void: restart(false))

	EventBus.player_died.connect(_on_player_died)
	EventBus.room_cleared.connect(_on_room_cleared)
	EventBus.shop_requested.connect(_open_shop)
	# Dynamic music: calm while exploring, intense in combat, boss theme.
	AudioManager.play_music(&"explore")
	EventBus.room_entered.connect(func(i: int) -> void:
		if not level.rooms[i].is_boss_room():
			AudioManager.play_music(&"combat"))
	EventBus.boss_spawned.connect(func(_b: Node3D) -> void: AudioManager.play_music(&"boss"))
	EventBus.room_cleared.connect(func(_i: int) -> void: AudioManager.play_music(&"explore"))
	EventBus.player_died.connect(func() -> void: AudioManager.play_music(&""))
	_connect_radio()

	if start_room == 0:
		_announce_sector()
	if Debug.args.has("show"):
		get_tree().create_timer(0.8).timeout.connect(_debug_show.bind(str(Debug.args["show"])))
	if Debug.has_arg("fire"):
		get_tree().create_timer(1.0).timeout.connect(func() -> void: Input.action_press(&"fire"))
	if Debug.has_arg("use-ability"):
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			player.ability_cooldown_left = 0.0
			player._use_ability())
	if Debug.has_arg("smoke-test"):
		_smoke_test()
	if Debug.has_arg("test"):
		var t: Node = (load("res://tests/integration_test.gd") as GDScript).new()
		add_child(t)


func _unhandled_input(event: InputEvent) -> void:
	if not Debug.enabled or not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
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
		KEY_F6:
			RunManager.add_money(100)


## Restarts with a new seed, or replays the same seed.
## Same seed: restart the run immediately. Otherwise go back to the HQ.
func restart(same_seed: bool) -> void:
	if RunManager.running:
		RunManager.finish_run(false)  # abandoned run still banks its Helix Data
	get_tree().paused = false
	Engine.time_scale = 1.0
	if same_seed:
		RunManager.next_seed = RunManager.seed_value
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(HUB_SCENE)


# --- Run flow ----------------------------------------------------------------------------

func _on_room_cleared(index: int) -> void:
	var room: Room = level.rooms[index]
	if room.is_boss_room():
		_on_boss_room_cleared()
		return
	player.add_tactical_charge(1)
	await get_tree().create_timer(1.0).timeout
	if _ended:
		return
	var offers: Array[PerkData] = RunManager.roll_perk_offers(3)
	if offers.is_empty():
		room.open_exit()
		return
	var menu: ChoiceMenu = _open_choice(tr("PERK_TITLE"), tr("PERK_SUBTITLE"), offers, true)
	menu.chosen.connect(func(item: Resource) -> void:
		RunManager.add_perk(item as PerkData)
		_menu_open = false
		room.open_exit())


func _on_boss_room_cleared() -> void:
	var last: bool = sector_index >= SectorGenerator.SECTORS.size() - 1
	if last:
		_ended = true
		player.god_mode = true
	EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_VICTORY" if last else "RADIO_SECTOR_CLEARED")
	await get_tree().create_timer(2.5).timeout
	var offers: Array[ImplantData] = RunManager.roll_implant_offers(3)
	var next: Callable = func() -> void:
		_menu_open = false
		if last:
			_show_end(true)
		else:
			_next_sector()
	if offers.is_empty():
		next.call()
		return
	var menu: ChoiceMenu = _open_choice(tr("IMPLANT_TITLE"), tr("IMPLANT_SUBTITLE"), offers, false)
	menu.chosen.connect(func(item: Resource) -> void:
		RunManager.add_implant(item as ImplantData)
		next.call())


## Builds the rooms of a sector and applies its look.
func _build_sector(i: int) -> void:
	sector_index = i
	sector = SectorGenerator.sector(i)
	RunManager.sector_index = i
	if level != null:
		level.queue_free()
		remove_child(level)
	Fx.clear_all()
	level = Level.new()
	level.name = "Level"
	level.theme = sector.theme
	add_child(level)
	level.build(SectorGenerator.generate(sector, RunManager.rng), RunManager.rng)
	_apply_sector_look()


## Moves the squad to the next sector (keeps weapons, perks, implants, money).
func _next_sector() -> void:
	_build_sector(sector_index + 1)
	player.teleport(level.get_start_transform(0).origin)
	player.health.heal(player.health.max_health * 0.5)
	player.add_tactical_charge(2)
	AudioManager.play_music(&"explore")
	_announce_sector()


func _announce_sector() -> void:
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		EventBus.banner.emit(tr(sector.display_name))
		EventBus.subtitle.emit("SPEAKER_COMMANDER", sector.radio_intro)
		if sector_index == 0:
			if RunManager.alert_level > 0:
				EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_ALERT")
			var op: OperatorData = player.operator if player != null else null
			if op != null and op.line_start != "":
				EventBus.subtitle.emit(op.codename, op.line_start))


## Commander remarks during the run: low health, squad leader down, death.
func _connect_radio() -> void:
	var leader_cd: Array[float] = [0.0]
	EventBus.player_damaged.connect(func(_info: DamageInfo) -> void:
		if player != null and not player.health.is_dead and player.health.ratio() < 0.3 \
				and RunManager.radio_once(StringName("low_hp_%d" % sector_index)):
			EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_LOW_HP_%d" % (randi() % 3 + 1)))
	EventBus.enemy_killed.connect(func(e: Node3D) -> void:
		var en: Enemy = e as Enemy
		if en == null or en.data == null or not (en.data.aura or en.data.id == &"technician"):
			return
		var now: float = Time.get_ticks_msec() / 1000.0
		if now > leader_cd[0]:
			leader_cd[0] = now + 30.0
			EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_LEADER_DOWN"))
	EventBus.player_died.connect(func() -> void:
		EventBus.subtitle.emit("SPEAKER_COMMANDER", "RADIO_DEATH_%d" % (randi() % 3 + 1)))


func _apply_sector_look() -> void:
	if _env == null:
		return
	_sky_mat.sky_top_color = sector.sky_top
	_sky_mat.sky_horizon_color = sector.sky_horizon
	_sky_mat.ground_horizon_color = sector.ground_horizon
	_env.ambient_light_energy = sector.ambient_energy
	_env.fog_light_color = sector.fog_color
	_env.fog_density = sector.fog_density
	_sun.light_color = sector.sun_color
	_sun.light_energy = sector.sun_energy
	_sun.rotation_degrees = Vector3(sector.sun_pitch, -35.0, 0.0)
	if sector.rain and _rain == null:
		_rain = _make_rain()
		add_child(_rain)
	elif not sector.rain and _rain != null:
		_rain.queue_free()
		_rain = null


func _process(_delta: float) -> void:
	if _rain != null and player != null:
		_rain.global_position = player.global_position + Vector3(0, 10, 0)


func _make_rain() -> GPUParticles3D:
	var p: GPUParticles3D = GPUParticles3D.new()
	p.amount = 1500
	p.lifetime = 1.2
	p.visibility_aabb = AABB(Vector3(-25, -20, -25), Vector3(50, 30, 50))
	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(20, 0.5, 20)
	pm.direction = Vector3(0.1, -1, 0)
	pm.spread = 3.0
	pm.initial_velocity_min = 18.0
	pm.initial_velocity_max = 22.0
	pm.gravity = Vector3(0, -10, 0)
	p.process_material = pm
	var qm: QuadMesh = QuadMesh.new()
	qm.size = Vector2(0.015, 0.5)
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.7, 0.8, 1.0, 0.35)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	qm.material = m
	p.draw_pass_1 = qm
	return p


func _open_choice(title: String, subtitle: String, items: Array, reroll: bool) -> ChoiceMenu:
	var menu: ChoiceMenu = ChoiceMenu.new()
	menu.setup(title, subtitle, items, reroll)
	_menu_open = true
	add_child(menu)
	return menu


func _open_shop(merchant: Node3D) -> void:
	if _menu_open or get_tree().paused:
		return
	var shop: ShopMenu = ShopMenu.new()
	shop.merchant = merchant as Merchant
	shop.player = player
	add_child(shop)


func _on_player_died() -> void:
	_ended = true
	await get_tree().create_timer(1.5).timeout
	_show_end(false)


func _show_end(victory: bool) -> void:
	RunManager.finish_run(victory)
	var screen: EndScreen = EndScreen.new()
	screen.victory = victory
	screen.restart_requested.connect(restart)
	add_child(screen)


# --- Debug -------------------------------------------------------------------------------

## Opens a screen directly (used for screenshot checks): perk, implant, shop, end.
func _debug_show(what: String) -> void:
	RunManager.add_perk(Database.find(Database.perks(), &"kindling") as PerkData)
	RunManager.add_perk(Database.find(Database.perks(), &"firepower") as PerkData)
	match what:
		"perk":
			_open_choice(tr("PERK_TITLE"), tr("PERK_SUBTITLE"), RunManager.roll_perk_offers(3), true)
		"implant":
			_open_choice(tr("IMPLANT_TITLE"), tr("IMPLANT_SUBTITLE"), RunManager.roll_implant_offers(3), false)
		"shop":
			var m: Merchant = get_tree().get_first_node_in_group("merchant") as Merchant
			RunManager.add_money(250)
			_open_shop(m)
		"end":
			_show_end(true)
		"enemies":
			var r0: Room = level.rooms[0]
			var ids: Array = [["technical", &""], ["molotov", &"armored"], ["sniper", &""], ["thug", &"volatile"], ["charger", &"swift"]]
			for i: int in ids.size():
				var e: Enemy = r0._spawn_enemy(StringName(ids[i][0]), player.global_position + Vector3(-8.0 + i * 4.0, 0.2, -10.0), ids[i][1])
				e.set_physics_process(false)
		"weapon":
			var w: Pickup = Pickup.create(Pickup.Kind.WEAPON, WeaponInstance.roll(load("res://data/weapons/shotgun.tres") as WeaponData, Rarity.LEGENDARY, RunManager.loot_rng))
			add_child(w)
			w.global_position = player.global_position + Vector3(0, 1.0, -2.0)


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
		r.open_exit()
	player.teleport(level.get_start_transform(index).origin)


# --- Environment -------------------------------------------------------------------------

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
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.82, 0.6)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	_env = env
	_sky_mat = sky_mat
	_sun = sun
	add_child(sun)
	Settings.apply_quality(env, sun)
	Settings.graphics_changed.connect(func() -> void: Settings.apply_quality(env, sun))


func _smoke_test() -> void:
	for i: int in 10:
		await get_tree().physics_frame
	print("[Game] seed=%d rooms=%d nav_polygons=%d" % [RunManager.seed_value, level.rooms.size(), level.nav_region.navigation_mesh.get_polygon_count()])
	print("[Game] smoke test OK")
	get_tree().quit(0)
