class_name StatusEffects
extends Node
## Burn (damage over time) and shock (short stun) on an enemy.

const TICK: float = 0.5

var enemy: Enemy
var _burn_time: float = 0.0
var _burn_dps: float = 0.0
var _tick: float = 0.0
var _shock_time: float = 0.0


func ignite(dps: float, duration: float = 4.0) -> void:
	_burn_dps = maxf(_burn_dps, dps)
	_burn_time = maxf(_burn_time, duration)


func shock(duration: float) -> void:
	_shock_time = maxf(_shock_time, duration)


func is_burning() -> bool:
	return _burn_time > 0.0


func is_shocked() -> bool:
	return _shock_time > 0.0


func _process(delta: float) -> void:
	if enemy == null or enemy.state == Enemy.State.DEAD:
		return
	_shock_time = maxf(0.0, _shock_time - delta)
	if _burn_time > 0.0:
		_burn_time -= delta
		_tick -= delta
		if _tick <= 0.0:
			_tick = TICK
			var pos: Vector3 = enemy.global_position + Vector3.UP * enemy.height * 0.7
			Combat.damage_enemy(enemy, _burn_dps * TICK * (1.0 + RunManager.stats.get_mult(Stat.BURN_DAMAGE)), null, pos, false, Combat.BURN_COLOR)
		if _burn_time <= 0.0:
			_burn_dps = 0.0
