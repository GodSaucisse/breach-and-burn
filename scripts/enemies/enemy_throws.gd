class_name EnemyThrows
## Impact of thrown enemy projectiles: fire zone (molotov), explosion (grenade), flashbang.
## Static so the effect still happens if the thrower died meanwhile.


static func on_landed(pos: Vector3, zone: EnemyData.Zone, r: float, dps: float, dur: float, parent: Node) -> void:
	if not is_instance_valid(parent):
		return
	var pl: Player = parent.get_tree().get_first_node_in_group("player") as Player
	if zone == EnemyData.Zone.EXPLOSION:
		AudioManager.play_3d(&"explosion", pos, 0.0)
		Fx.explosion(pos + Vector3.UP * 0.3, r, Color(1.0, 0.55, 0.15), 0.3)
		if pl != null and pl.global_position.distance_to(pos) < r:
			pl.take_damage(DamageInfo.make(30.0, null, pos))
	elif zone == EnemyData.Zone.FLASH:
		AudioManager.play_3d(&"explosion", pos, -4.0)
		Fx.explosion(pos + Vector3.UP * 0.3, 2.0, Color(2.0, 2.0, 2.0), 0.0)
		if pl != null and pl.global_position.distance_to(pos) < 14.0:
			var to_flash: Vector3 = (pos - pl.camera.global_position).normalized()
			var facing: float = to_flash.dot(-pl.camera.global_basis.z)
			EventBus.flashbang.emit(clampf(0.35 + facing, 0.2, 1.0))
	else:
		AudioManager.play_3d(&"explosion", pos, -8.0)
		Fx.explosion(pos + Vector3.UP * 0.3, r * 0.5, Color(1.0, 0.4, 0.05), 0.05)
		var z: FireZone = FireZone.new()
		z.hostile = true
		z.radius = r
		z.dps = dps
		z.duration = dur
		parent.add_child(z)
		z.global_position = pos
