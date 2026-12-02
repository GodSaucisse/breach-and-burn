class_name BossVulture
extends BossBase
## Sector 2 boss "Vautour": army attack helicopter. Flies above the arena:
## minigun sweeps (laser), rocket barrages (ground circles), drops soldiers.
## Cockpit = critical spot; strafing low lets you hit the exposed tail after a barrage.


func _init() -> void:
	fly_height = 8.0
	phase_attacks = [[], [&"sweep", &"barrage"], [&"barrage", &"sweep", &"summon", &"barrage"], [&"sweep", &"barrage", &"barrage", &"summon"]]
	summon_ids = [["soldier", "soldier"], ["soldier", "machine_gunner", "soldier"]]
	speaker = "SPEAKER_VULTURE"
	line_prefix = "VULTURE"
	cooldown_by_phase = [2.0, 1.8, 1.4, 1.0]


func _ready() -> void:
	super._ready()
	global_position.y += fly_height
	collision_mask = Layers.WORLD


func _build_visual(_s: float) -> void:
	_boss_visual("res://assets/models/generated/bosses/vulture.glb", 1.0)


func _build_hurtboxes(_s: float) -> void:
	_add_hurtbox(BoxShape3D.new(), Vector3(2.2, 2.0, 5.5), Vector3(0, height * 0.0 + 0.2, -0.3), 1.0, false)
	_add_hurtbox(SphereShape3D.new(), Vector3.ZERO, Vector3(0, 0.4, -2.6), 1.0, true).get_child(0).shape.radius = 0.9
	weak_box = _add_hurtbox(BoxShape3D.new(), Vector3(0.8, 0.8, 4.0), Vector3(0, 0.4, 3.6), 0.5, false)


func _barrage(count: int) -> void:
	super._barrage(count + 2)
	set_exposed(2.0)
