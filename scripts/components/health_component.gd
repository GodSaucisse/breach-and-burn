class_name HealthComponent
extends Node
## Health + armor. Armor absorbs damage first.

signal damaged(amount: float, info: DamageInfo)
signal died(info: DamageInfo)
signal changed

@export var max_health: float = 100.0
@export var max_armor: float = 0.0

var health: float = 0.0
var armor: float = 0.0
var invulnerable: bool = false
## Multiplies every heal (alert level 3: less healing).
var heal_mult: float = 1.0
var is_dead: bool = false


func _ready() -> void:
	health = max_health
	armor = max_armor


## Applies damage and returns the amount actually taken.
func apply_damage(info: DamageInfo) -> float:
	if is_dead or invulnerable or info.amount <= 0.0:
		return 0.0
	var amount: float = info.amount
	var absorbed: float = minf(armor, amount)
	armor -= absorbed
	health -= amount - absorbed
	damaged.emit(info.amount, info)
	if health <= 0.0:
		health = 0.0
		is_dead = true
		changed.emit()
		died.emit(info)
	else:
		changed.emit()
	return info.amount


func heal(amount: float) -> void:
	if is_dead:
		return
	health = minf(max_health, health + amount * heal_mult)
	changed.emit()


func add_armor(amount: float) -> void:
	if is_dead:
		return
	armor = minf(max_armor, armor + amount)
	changed.emit()


func ratio() -> float:
	return health / max_health if max_health > 0.0 else 0.0
