class_name BossPrometheus
extends BossBase
## Final boss "PROMETHEUS": Helix combat mech driven by an AI.
## Laser beam sweep (lane marker; jump or hide), missile swarm (ground circles), ground slam,
## drone squadrons. After a beam or a wall-stun, its core vents and is exposed (x3 damage).


func _init() -> void:
	phase_attacks = [[], [&"beam", &"barrage", &"slam"], [&"beam", &"summon", &"barrage", &"charge"], [&"beam", &"barrage", &"beam", &"slam", &"summon"]]
	phase_thresholds = [0.66, 0.33]
	summon_ids = [["drone", "drone", "drone"], ["exo", "drone", "drone", "exo"]]
	speaker = "SPEAKER_PROMETHEUS"
	line_prefix = "PROMETHEUS"
	weak_mult = 3.0
	cooldown_by_phase = [1.8, 1.8, 1.4, 1.0]


func _build_visual(_s: float) -> void:
	_boss_visual("res://assets/models/generated/bosses/prometheus.glb", 1.0)


func _build_hurtboxes(_s: float) -> void:
	_add_hurtbox(BoxShape3D.new(), Vector3(3.6, 5.8, 2.2), Vector3(0, 2.9, 0), 0.5, false)
	var head: SphereShape3D = SphereShape3D.new()
	head.radius = 0.6
	_add_hurtbox(head, Vector3.ZERO, Vector3(0, 5.3, -0.4), 1.0, true)
	# Chest core (front): protected until it vents.
	weak_box = _add_hurtbox(BoxShape3D.new(), Vector3(0.9, 0.9, 0.4), Vector3(0, 4.2, -0.95), 0.4, false)
