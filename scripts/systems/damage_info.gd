class_name DamageInfo
extends RefCounted
## Describes one instance of damage.

var amount: float = 0.0
var source: Node3D
var position: Vector3 = Vector3.ZERO
var is_crit: bool = false


static func make(p_amount: float, p_source: Node3D, p_position: Vector3, p_crit: bool = false) -> DamageInfo:
	var d: DamageInfo = DamageInfo.new()
	d.amount = p_amount
	d.source = p_source
	d.position = p_position
	d.is_crit = p_crit
	return d
