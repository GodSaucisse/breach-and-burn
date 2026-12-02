class_name Hurtbox
extends Area3D
## Damageable zone hit by hitscan rays. Weak points (heads) deal critical damage.

var health: HealthComponent
## Enemy owning this hurtbox.
var enemy: Enemy
var damage_multiplier: float = 1.0
var is_weak_point: bool = false


func _init() -> void:
	monitoring = false
	monitorable = true
	collision_layer = Layers.ENEMY_HURTBOX
	collision_mask = 0
