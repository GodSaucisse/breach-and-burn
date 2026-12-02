class_name Combat
## Shared player-side damage helpers: single target, area, chain lightning.
## Applies conditional bonuses (vs burning / vs shocked) and tracks run statistics.

const BURN_COLOR: Color = Color(1.0, 0.55, 0.15)
const SHOCK_COLOR: Color = Color(0.5, 0.85, 1.0)


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## Damages an enemy. Returns true if this hit killed it.
static func damage_enemy(e: Enemy, amount: float, source: Node3D, pos: Vector3, crit: bool = false, number_color: Color = Color(0, 0, 0, 0)) -> bool:
	if e == null or not is_instance_valid(e) or e.state == Enemy.State.DEAD:
		return false
	if e.status != null:
		if e.status.is_burning():
			amount *= 1.0 + RunManager.stats.get_mult(Stat.DAMAGE_VS_BURNING)
		if e.status.is_shocked():
			amount *= 1.0 + RunManager.stats.get_mult(Stat.DAMAGE_VS_SHOCKED)
	amount *= _situational_mult(e, source, pos)
	amount *= e.damage_taken_mult
	# Frontal shield: hits coming from the front are mostly blocked.
	if e.blocks_front() and source != null and is_instance_valid(source):
		var to_src: Vector3 = Util.flat(source.global_position - e.global_position).normalized()
		if to_src.dot(-e.global_basis.z) > 0.45:
			amount *= 0.2
			Fx.impact(pos, to_src, Color(0.6, 0.85, 1.0))
			AudioManager.play_3d(&"impact_metal", pos, -6.0)
	e.health.apply_damage(DamageInfo.make(amount, source, pos, crit))
	RunManager.damage_dealt += amount
	Fx.damage_number(pos, amount, crit, number_color)
	return e.health.is_dead


## Damages every enemy in a sphere. Returns the number of kills.
static func area_damage(center: Vector3, radius: float, amount: float, source: Node3D, number_color: Color = Color(1.0, 0.6, 0.3)) -> int:
	var kills: int = 0
	for n: Node in _tree().get_nodes_in_group("enemy"):
		var e: Enemy = n as Enemy
		if e.state == Enemy.State.DEAD:
			continue
		var c: Vector3 = e.global_position + Vector3.UP * e.height * 0.5
		if c.distance_to(center) < radius + e.radius:
			if damage_enemy(e, amount, source, c, false, number_color):
				kills += 1
	return kills


## Lightning jumping from `from` to up to `jumps` nearby enemies.
static func chain_lightning(from: Enemy, amount: float, jumps: int, jump_range: float = 7.0) -> void:
	var hit: Array[Enemy] = [from]
	var current: Enemy = from
	for i: int in jumps:
		var best: Enemy = null
		var best_d: float = jump_range
		for n: Node in _tree().get_nodes_in_group("enemy"):
			var e: Enemy = n as Enemy
			if e.state == Enemy.State.DEAD or hit.has(e):
				continue
			var d: float = e.global_position.distance_to(current.global_position)
			if d < best_d:
				best_d = d
				best = e
		if best == null:
			return
		var a: Vector3 = current.global_position + Vector3.UP * current.height * 0.6
		var b: Vector3 = best.global_position + Vector3.UP * best.height * 0.6
		Fx.tracer(a, b, SHOCK_COLOR * 2.0)
		Fx.impact(b, Vector3.UP, SHOCK_COLOR)
		if best.status != null:
			best.status.shock(0.5)
		damage_enemy(best, amount, null, b, false, SHOCK_COLOR)
		hit.append(best)
		current = best


## Perk / implant / recon bonuses that depend on the situation (distance, airborne, low HP...).
static func _situational_mult(e: Enemy, source: Node3D, pos: Vector3) -> float:
	var st: StatBlock = RunManager.stats
	var m: float = 1.0
	if e.health.max_health > 0.0 and e.health.ratio() < 0.35:
		m *= 1.0 + st.get_mult(Stat.EXECUTE)
	if e.marked_time > 0.0:
		m *= 1.2  # Hawk's recon drone
	var p: Player = source as Player
	if p != null and is_instance_valid(p):
		var d: float = p.global_position.distance_to(pos)
		if d < 8.0:
			m *= 1.0 + st.get_mult(Stat.CLOSE_DAMAGE)
		elif d > 25.0:
			m *= 1.0 + st.get_mult(Stat.FAR_DAMAGE)
		if not p.is_on_floor():
			m *= 1.0 + st.get_mult(Stat.AIR_DAMAGE)
		if p.kinetic_left > 0.0:
			m *= 1.0 + st.get_mult(Stat.DASH_DAMAGE_BUFF)
	return m
