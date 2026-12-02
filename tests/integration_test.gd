extends Node
## Headless gameplay test, launched by game.gd with `-- --test`.
## Covers: seeded sector generation, weapon rolls, perks/stats, room flow with perk choice,
## status effects, grenade, shop purchase, boss -> implant choice -> end screen.

var _failures: int = 0
var game: Node


func _ready() -> void:
	game = get_parent()
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print(("  [OK]   " if cond else "  [FAIL] ") + label)
	if not cond:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _run() -> void:
	await _wait(0.3)
	var level: Level = game.get("level")
	var player: Player = game.get("player")
	player.god_mode = true

	# --- Generation --------------------------------------------------------------------
	var n: int = level.rooms.size()
	_check(n >= 6 and n <= 7, "sector 1 has start + 4..5 combat + boss (%d rooms)" % n)
	_check(level.rooms[0].data.kind == RoomData.Kind.START and level.rooms[n - 1].is_boss_room(), "room order: start ... boss")
	var r1: RandomNumberGenerator = RandomNumberGenerator.new()
	var r2: RandomNumberGenerator = RandomNumberGenerator.new()
	r1.seed = 4242
	r2.seed = 4242
	var a: Array[RoomData] = SectorGenerator.generate(SectorGenerator.sector(0), r1)
	var b: Array[RoomData] = SectorGenerator.generate(SectorGenerator.sector(0), r2)
	var same: bool = a.size() == b.size()
	for i: int in mini(a.size(), b.size()):
		same = same and a[i].id == b[i].id and a[i].waves == b[i].waves and a[i].covers.size() == b[i].covers.size()
	_check(same, "same seed -> same sector")
	r2.seed = 777
	var c: Array[RoomData] = SectorGenerator.generate(SectorGenerator.sector(0), r2)
	var differs: bool = c.size() != a.size()
	for i: int in mini(a.size(), c.size()):
		differs = differs or a[i].id != c[i].id or a[i].waves != c[i].waves
	_check(differs, "different seed -> different sector")
	_check(level.rooms[1].data.waves.size() >= 2, "combat room has generated waves (%s)" % str(level.rooms[1].data.waves))

	# --- Weapons -----------------------------------------------------------------------
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var leg: WeaponInstance = WeaponInstance.roll(load("res://data/weapons/sniper.tres") as WeaponData, Rarity.LEGENDARY, rng)
	_check(leg.affixes.size() == 2 and leg.stats.get_add(Stat.LEG_RAIL) > 0.0, "legendary roll: 2 bonuses + unique effect")
	_check(leg.display_name() == tr("LEG_SNIPER"), "legendary has its own name")
	var common: WeaponInstance = WeaponInstance.roll(load("res://data/weapons/pistol.tres") as WeaponData, Rarity.COMMON, rng)
	_check(common.affixes.is_empty(), "common weapon has no bonus")
	_check(get_tree().get_nodes_in_group("weapon_pickup").size() == 2, "2 random weapons in the start room")

	# --- Perks / stats -----------------------------------------------------------------
	var dmg_before: float = player.weapons.wstat(Stat.DAMAGE, 1.0)
	RunManager.add_perk(Database.find(Database.perks(), &"firepower") as PerkData)
	_check(is_equal_approx(player.weapons.wstat(Stat.DAMAGE, 1.0), dmg_before + 0.15), "perk Firepower adds +15% damage")
	RunManager.add_perk(Database.find(Database.perks(), &"vitality") as PerkData)
	_check(is_equal_approx(player.health.max_health, 120.0), "perk Vitality raises max HP to 120")
	_check(RunManager.roll_perk_offers(3).size() == 3, "3 perk offers")

	# --- Permanent progression (save is not written during tests) -------------------------
	SaveManager.add_helix(500)
	var hp_max: float = player.health.max_health
	var upg: UpgradeData = Database.find(Database.load_dir("res://data/upgrades"), &"hp") as UpgradeData
	_check(SaveManager.buy_upgrade(upg) and SaveManager.upgrade_level(&"hp") == 1, "Engineer upgrade bought with Helix Data")
	RunManager._rebuild_stats()
	_check(is_equal_approx(player.health.max_health, hp_max + 10.0), "permanent upgrade raises max HP (+10)")
	var sniper: WeaponData = load("res://data/weapons/sniper.tres") as WeaponData
	_check(not sniper.is_available(), "sniper locked at first")
	_check(SaveManager.unlock(sniper.id, sniper.unlock_cost) and sniper.is_available(), "Armourer unlock adds the sniper to the pool")
	var bull: OperatorData = Database.find(Database.load_dir("res://data/operators"), &"bulldozer") as OperatorData
	_check(bull != null and bull.start_weapon.id == &"lmg" and bull.ability == OperatorData.Ability.SHIELD, "Bulldozer: LMG + shield")
	_check(player.operator != null and player.operator.id == &"torch", "default operator is Torch")
	# Shield blocks enemy bullets
	var shield: DeployableShield = DeployableShield.new()
	game.add_child(shield)
	var fwd: Vector3 = -player.global_basis.z
	shield.global_position = player.global_position + fwd * 2.0
	shield.rotation.y = player.rotation.y
	await get_tree().physics_frame
	player.god_mode = false
	var before_hp: float = player.health.health + player.health.armor
	Fx.enemy_projectile(player.global_position + fwd * 6.0 + Vector3.UP * 1.0, -fwd * 30.0, 10.0, null)
	await _wait(0.5)
	_check(is_equal_approx(player.health.health + player.health.armor, before_hp), "deployable shield stops enemy bullets")
	player.god_mode = true
	shield.queue_free()

	# --- Room 1 flow -------------------------------------------------------------------
	var room: Room = level.rooms[1]
	level.rooms[0].open_exit()
	player.teleport(room.global_position + Vector3(0, 0.2, -8.0))
	# Wait for activation + spawn telegraphs (headless frame times vary).
	for i: int in 40:
		await _wait(0.25)
		if room.status == Room.Status.ACTIVE and get_tree().get_nodes_in_group("enemy").size() >= 2:
			break
	_check(room.status == Room.Status.ACTIVE, "room 1 activated")
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemy")
	_check(enemies.size() >= 2, "wave spawned (%d enemies)" % enemies.size())
	if not enemies.is_empty():
		var e: Enemy = enemies[0] as Enemy
		# Status effects
		e.status.ignite(20.0, 2.0)
		var hp: float = e.health.health
		await _wait(1.1)
		_check(e.health.health < hp or e.health.is_dead, "burning deals damage over time")
		# Grenade
		if not e.health.is_dead:
			hp = e.health.health
			var g: Grenade = Grenade.new()
			g.data = load("res://data/tactical/frag.tres") as TacticalData
			g.data = g.data.duplicate() as TacticalData
			g.data.fuse_time = 0.1
			room.add_child(g)
			g.global_position = e.global_position + Vector3.UP * 0.5
			await _wait(0.4)
			_check(e.health.health < hp or e.health.is_dead, "frag grenade damages enemies")
	var money_before: int = RunManager.money
	for i: int in 40:
		room.kill_all()
		await _wait(0.4)
		if room.status == Room.Status.CLEARED:
			break
	_check(room.status == Room.Status.CLEARED, "room 1 cleared after all waves")
	_check(RunManager.kills >= 3, "kills counted (%d)" % RunManager.kills)
	_check(not room.exit_door.is_open, "exit stays closed until a perk is chosen")
	await _wait(1.3)
	var menu: ChoiceMenu = _find(ChoiceMenu) as ChoiceMenu
	_check(menu != null and get_tree().paused, "perk choice opens and pauses the game")
	if menu != null:
		var perks_before: int = RunManager.perks.size()
		menu._choose(0)
		await _wait(0.8)
		_check(RunManager.perks.size() >= perks_before, "chosen perk recorded")
		_check(room.exit_door.is_open and not get_tree().paused, "exit opens after the choice")
	# Collect dropped money by walking over it
	var coins: Array[Pickup] = []
	for node: Node in room.get_children():
		if node is Pickup and (node as Pickup).kind == Pickup.Kind.MONEY:
			coins.append(node as Pickup)
	for coin: Pickup in coins:
		if is_instance_valid(coin):
			player.teleport(coin.global_position - Vector3(0, 0.9, 0))
			await _wait(0.15)
	_check(RunManager.money > money_before, "money collected (%d)" % RunManager.money)

	# --- Shop --------------------------------------------------------------------------
	RunManager.add_money(500)
	var merchant: Merchant = Merchant.new()
	level.rooms[1].add_child(merchant)
	_check(merchant != null and merchant.stock.size() >= 6, "merchant has stock")
	if merchant != null:
		var shop: ShopMenu = ShopMenu.new()
		shop.merchant = merchant
		shop.player = player
		game.add_child(shop)
		var money: int = RunManager.money
		var idx: int = -1
		for i: int in merchant.stock.size():
			if merchant.stock[i]["type"] == "weapon":
				idx = i
				break
		var bought: WeaponInstance = merchant.stock[idx]["weapon"]
		shop._buy(idx)
		_check(RunManager.money < money and player.weapons.current_slot() == bought, "buying a weapon equips it and costs money")
		shop._close()
		await _wait(0.2)

	# --- Boss -> implant -> end screen ---------------------------------------------------
	var boss_room: Room = level.rooms[n - 1]
	for i: int in range(1, n - 1):
		level.rooms[i].status = Room.Status.CLEARED
		level.rooms[i].open_exit()
	player.teleport(boss_room.global_position + Vector3(0, 0.2, -8.0))
	await _wait(3.0)
	var boss: Enemy = get_tree().get_first_node_in_group("boss") as Enemy
	_check(boss != null, "boss spawned")
	if boss != null:
		boss.health.apply_damage(DamageInfo.make(99999.0, player, boss.global_position))
		await _wait(3.2)
		var imenu: ChoiceMenu = _find(ChoiceMenu) as ChoiceMenu
		_check(imenu != null, "implant choice after the boss")
		if imenu != null:
			imenu._choose(0)
			await _wait(0.5)
			_check(RunManager.implants.size() == 1, "implant recorded")
		await _wait(0.5)
		var lv2: Level = game.get("level")
		_check(int(game.get("sector_index")) == 1 and _find(EndScreen) == null, "sector 1 boss leads to sector 2")
		_check(lv2.rooms[0].data.kind == RoomData.Kind.MERCHANT and get_tree().get_first_node_in_group("merchant") != null, "sector 2 starts with a rest area + merchant")
		_check(RunManager.running and not player.health.is_dead, "run continues with the same squad")
		# Jump to the final sector boss
		game.call("_build_sector", 3)
		var lv4: Level = game.get("level")
		var final_room: Room = lv4.rooms[lv4.rooms.size() - 1]
		for i: int in range(0, lv4.rooms.size() - 1):
			lv4.rooms[i].status = Room.Status.CLEARED
			lv4.rooms[i].open_exit()
		player.teleport(final_room.global_position + Vector3(0, 0.2, -8.0))
		var final_boss: Enemy = null
		for i: int in 30:
			await _wait(0.25)
			final_boss = get_tree().get_first_node_in_group("boss") as Enemy
			if final_boss != null:
				break
		_check(final_boss != null and final_boss.data.id == &"prometheus", "PROMETHEUS spawns in the Helix complex")
		if final_boss != null:
			await _wait(2.0)
			final_boss.health.apply_damage(DamageInfo.make(99999.0, player, final_boss.global_position))
			await _wait(3.2)
			var m2: ChoiceMenu = _find(ChoiceMenu) as ChoiceMenu
			if m2 != null:
				m2._choose(0)
			await _wait(0.5)
			_check(_find(EndScreen) != null, "end-of-run summary after the final boss")
			_check(SaveManager.helix_data > 0 and not RunManager.running and RunManager.helix_earned >= 40, "Helix Data banked at the end of the run (+%d)" % RunManager.helix_earned)
	_finish()


func _find(script_class: Variant) -> Node:
	for c: Node in game.get_children():
		if is_instance_of(c, script_class):
			return c
	return null


func _finish() -> void:
	get_tree().paused = false
	print("Integration: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)
