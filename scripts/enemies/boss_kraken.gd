class_name BossKraken
extends BossBase
## Sector 3 boss "Kraken": mercenary commander in heavy armor.
## Ground slam (ring), rocket barrage, telegraphed charge (stunned on walls), shield phase
## (front blocked: flank him), calls mercenaries.


func _init() -> void:
	phase_attacks = [[], [&"slam", &"barrage", &"charge"], [&"shield", &"slam", &"charge", &"barrage"], [&"charge", &"slam", &"shield", &"barrage", &"sweep"]]
	summon_ids = [["merc", "merc"], ["merc", "rocketeer", "heavy"]]
	speaker = "SPEAKER_KRAKEN"
	line_prefix = "KRAKEN"
	cooldown_by_phase = [1.8, 1.8, 1.4, 1.0]


func _build_visual(s: float) -> void:
	_boss_visual("res://assets/models/generated/characters/militia_soldier.glb", s)
	# Heavy armor plates + diving helmet look.
	var plate: StandardMaterial3D = Util.material(data.accent_color.darkened(0.3))
	Util.add_box_mesh(_visual, Vector3(1.3, 0.9, 0.5) * s * 0.5, Vector3(0, height * 0.72, -0.25 * s), plate)
	Util.add_box_mesh(_visual, Vector3(0.6, 0.5, 0.6) * s * 0.5, Vector3(0, height - 0.15 * s, 0), Util.material(Color(0.6, 0.5, 0.2), 0.3))
	Util.add_box_mesh(_visual, Vector3(0.35, 0.12, 0.06) * s * 0.5, Vector3(0, height - 0.15 * s, -0.16 * s), _visor_mat)


func _build_hurtboxes(s: float) -> void:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = radius + 0.1
	body.height = height * 0.75
	_add_hurtbox(body, Vector3.ZERO, Vector3(0, height * 0.38, 0), 0.8, false)
	var head: SphereShape3D = SphereShape3D.new()
	head.radius = 0.3 * s
	_add_hurtbox(head, Vector3.ZERO, Vector3(0, height - 0.2 * s, 0), 1.0, true)
	# Back power pack: weak point, always better from behind.
	weak_box = _add_hurtbox(BoxShape3D.new(), Vector3(0.8, 0.9, 0.5) * s * 0.6, Vector3(0, height * 0.65, 0.35 * s), 1.5, false)
