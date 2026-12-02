extends Node
## Headless gameplay test, launched by game.gd with `-- --test`.
## Walks through: room activation, enemy spawn + navigation, hitscan damage, room clear,
## player damage, boss phases and victory. Exits with code 0 on success, 1 on failure.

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
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	await _wait(0.3)
	var level: Level = game.get("level")
	var player: Player = game.get("player")
	_check(level.rooms.size() == 5, "5 rooms built")
	_check(level.nav_region.navigation_mesh.get_polygon_count() > 10, "navigation mesh baked (%d polys)" % level.nav_region.navigation_mesh.get_polygon_count())
	_check(player.weapons.current_data() != null and player.weapons.current_data().id == &"assault_rifle", "player starts with the assault rifle")
	_check(get_tree().get_nodes_in_group("weapon_pickup").size() == 2, "2 weapon pickups in start room")

	# Weapon pickup
	var pickup: Pickup = get_tree().get_nodes_in_group("weapon_pickup")[0] as Pickup
	var picked_id: StringName = pickup.weapon.id
	pickup.collect(player)
	_check(player.weapons.current_data().id == picked_id, "weapon pickup replaces equipped weapon")
	await _wait(0.1)
	_check(get_tree().get_nodes_in_group("weapon_pickup").size() == 2, "replaced weapon dropped on the ground")
	player.weapons.give(load("res://data/weapons/assault_rifle.tres") as WeaponData)

	# Enter room 1
	var room: Room = level.rooms[1]
	level.rooms[0].exit_door.open(true)
	player.teleport(room.global_position + Vector3(0, 0.2, -8.0))
	await _wait(2.5)
	_check(room.status == Room.Status.ACTIVE, "room 1 activated on entry")
	_check(room.entrance_door != null and not room.entrance_door.is_open, "entrance door locked")
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemy")
	_check(enemies.size() >= 3, "wave 1 spawned (%d enemies)" % enemies.size())
	if enemies.is_empty():
		_finish()
		return

	# Enemies should move (navigation)
	var e: Enemy = enemies[0] as Enemy
	var start_pos: Vector3 = e.global_position
	player.god_mode = true
	await _wait(1.5)
	_check(e.global_position.distance_to(start_pos) > 0.3 or e.state != Enemy.State.CHASE, "enemy moves or attacks")

	# Hitscan: move next to the enemy (no cover in between), aim at its body and fire
	player.teleport(e.global_position + Vector3(0, 0, 4.0))
	await get_tree().physics_frame
	var hp_before: float = e.health.health
	_aim_at(player, e.global_position + Vector3.UP * e.height * 0.4)
	await get_tree().process_frame
	player.weapons._fire(player.weapons.current_slot())
	_check(e.health.health < hp_before, "hitscan shot damages enemy (%.0f -> %.0f)" % [hp_before, e.health.health])

	# Headshot crit
	if not e.health.is_dead:
		hp_before = e.health.health
		_aim_at(player, e.global_position + Vector3.UP * (e.height - 0.2))
		await get_tree().process_frame
		player.weapons._fire(player.weapons.current_slot())
		_check(hp_before - e.health.health > 30.0 or e.health.is_dead, "headshot deals critical damage")

	# Clear the room
	for i: int in 30:
		room.kill_all()
		await _wait(0.5)
		if room.status == Room.Status.CLEARED:
			break
	_check(room.status == Room.Status.CLEARED, "room 1 cleared after all waves")
	await _wait(0.8)
	_check(room.exit_door.is_open, "exit door opens")

	# Player damage from projectile
	player.god_mode = false
	var hp: float = player.health.health + player.health.armor
	Fx.enemy_projectile(player.global_position + Vector3(0, 1.0, -3.0), Vector3(0, 0, 30), 10.0, null)
	await _wait(0.4)
	_check(player.health.health + player.health.armor < hp, "enemy projectile damages player")
	player.god_mode = true

	# Movement: jump leaves the ground
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	await _wait(0.15)
	_check(not player.is_on_floor(), "jump leaves the ground")
	await _wait(1.0)

	# Boss room
	var boss_room: Room = level.rooms[4]
	for i: int in range(1, 4):
		level.rooms[i].status = Room.Status.CLEARED
		level.rooms[i].exit_door.open(true)
	player.teleport(boss_room.global_position + Vector3(0, 0.2, -8.0))
	await _wait(3.0)
	var boss: BossBrute = get_tree().get_first_node_in_group("boss") as BossBrute
	_check(boss != null, "boss spawned")
	if boss != null:
		boss.health.apply_damage(DamageInfo.make(boss.health.max_health * 0.55, player, boss.global_position))
		await _wait(0.2)
		_check(boss.phase == 2, "boss enters phase 2 below 50% HP")
		await _wait(2.5)
		boss.health.apply_damage(DamageInfo.make(99999.0, player, boss.global_position))
		await _wait(0.5)
		_check(boss_room.status == Room.Status.CLEARED, "boss room cleared after boss death")
		_check(bool(game.get("_ended")), "victory triggered")
	_finish()


func _aim_at(player: Player, target: Vector3) -> void:
	var cam_pos: Vector3 = player.camera.global_position
	var d: Vector3 = target - cam_pos
	player.rotation.y = atan2(-d.x, -d.z)
	player.set("_pitch", atan2(d.y, Vector2(d.x, d.z).length()))
	player.head.rotation.x = player.get("_pitch")
	player.weapons.set("_bloom", 0.0)
	player.velocity = Vector3.ZERO


func _finish() -> void:
	print("Integration: %s" % ("ALL PASSED" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)
