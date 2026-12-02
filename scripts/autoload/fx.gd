extends Node
## Pooled visual effects: damage numbers, tracers, impacts, enemy projectiles, ground markers.

const NUMBER_POOL: int = 48
const TRACER_POOL: int = 32
const IMPACT_POOL: int = 24
const PROJECTILE_POOL: int = 96

var _numbers: Array[Label3D] = []
var _tracers: Array[MeshInstance3D] = []
var _tracer_life: Array[float] = []
var _impacts: Array[CPUParticles3D] = []
var _projectiles: Array[EnemyProjectile] = []
var _i_num: int = 0
var _i_tracer: int = 0
var _i_impact: int = 0
var _i_proj: int = 0


func _ready() -> void:
	for i: int in NUMBER_POOL:
		var l: Label3D = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.pixel_size = 0.0009
		l.font_size = 40
		l.outline_size = 10
		l.outline_modulate = Color(0, 0, 0, 0.85)
		l.render_priority = 10
		l.outline_render_priority = 9
		l.visible = false
		add_child(l)
		_numbers.append(l)
	for i: int in TRACER_POOL:
		var t: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.018, 0.018, 1.0)
		t.mesh = bm
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.material_override = m
		t.visible = false
		add_child(t)
		_tracers.append(t)
		_tracer_life.append(0.0)
	for i: int in IMPACT_POOL:
		var p: CPUParticles3D = CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.amount = 10
		p.lifetime = 0.35
		p.explosiveness = 1.0
		p.direction = Vector3(0, 0, 1)
		p.spread = 50.0
		p.initial_velocity_min = 2.5
		p.initial_velocity_max = 6.0
		p.gravity = Vector3(0, -12, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.2
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		sm.radial_segments = 6
		sm.rings = 3
		var pm: StandardMaterial3D = StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.vertex_color_use_as_albedo = true
		sm.material = pm
		p.mesh = sm
		p.local_coords = false
		add_child(p)
		_impacts.append(p)
	for i: int in PROJECTILE_POOL:
		var pr: EnemyProjectile = EnemyProjectile.new()
		add_child(pr)
		_projectiles.append(pr)


func _process(delta: float) -> void:
	for i: int in _tracers.size():
		if _tracer_life[i] > 0.0:
			_tracer_life[i] -= delta
			var m: StandardMaterial3D = _tracers[i].material_override
			m.albedo_color.a = clampf(_tracer_life[i] / 0.06, 0.0, 1.0)
			if _tracer_life[i] <= 0.0:
				_tracers[i].visible = false


## Hides every active effect (called when a level starts).
func clear_all() -> void:
	for l: Label3D in _numbers:
		l.visible = false
	for t: MeshInstance3D in _tracers:
		t.visible = false
	for p: EnemyProjectile in _projectiles:
		p.deactivate()


## `color` with alpha 0 = default (white, yellow for crits).
func damage_number(pos: Vector3, amount: float, is_crit: bool, color: Color = Color(0, 0, 0, 0)) -> void:
	var l: Label3D = _numbers[_i_num]
	_i_num = (_i_num + 1) % _numbers.size()
	if l.has_meta("tween"):
		var tw_old: Tween = l.get_meta("tween") as Tween
		if tw_old != null and tw_old.is_valid():
			tw_old.kill()
	l.text = str(int(round(amount)))
	l.modulate = Color(1.0, 0.85, 0.1) if is_crit else Color(1, 1, 1)
	if color.a > 0.0:
		l.modulate = color
	l.font_size = 56 if is_crit else (32 if color.a > 0.0 else 40)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3))
	l.scale = Vector3.ONE * (1.6 if is_crit else 1.2)
	l.visible = true
	var tw: Tween = create_tween()
	l.set_meta("tween", tw)
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector3.ONE, 0.12)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 0.9, 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.hide)


func tracer(from: Vector3, to: Vector3, color: Color) -> void:
	var length: float = from.distance_to(to)
	if length < 0.5:
		return
	var i: int = _i_tracer
	_i_tracer = (_i_tracer + 1) % _tracers.size()
	var t: MeshInstance3D = _tracers[i]
	var dir: Vector3 = (to - from) / length
	var up: Vector3 = Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	var b: Basis = Basis.looking_at(dir, up)
	b.z *= length
	t.global_transform = Transform3D(b, (from + to) * 0.5)
	var m: StandardMaterial3D = t.material_override
	m.albedo_color = Color(color.r * 1.5, color.g * 1.5, color.b * 1.5, 1.0)
	t.visible = true
	_tracer_life[i] = 0.06


func impact(pos: Vector3, normal: Vector3, color: Color) -> void:
	var p: CPUParticles3D = _impacts[_i_impact]
	_i_impact = (_i_impact + 1) % _impacts.size()
	p.global_position = pos + normal * 0.02
	if normal.length() > 0.1:
		var up: Vector3 = Vector3.UP if absf(normal.y) < 0.99 else Vector3.RIGHT
		p.global_basis = Basis.looking_at(-normal, up)
	p.color = color
	p.restart()


func enemy_projectile(pos: Vector3, velocity: Vector3, damage: float, source: Node3D, radius: float = 0.0, color: Color = Color(2.2, 0.9, 0.25)) -> void:
	var pr: EnemyProjectile = _projectiles[_i_proj]
	_i_proj = (_i_proj + 1) % _projectiles.size()
	pr.fire(pos, velocity, damage, source, radius, color)


## Short-lived explosion flash (sphere + light).
func explosion(pos: Vector3, radius: float, color: Color = Color(1.0, 0.55, 0.15), shake: float = 0.5) -> void:
	var root: Node3D = Node3D.new()
	add_child(root)
	root.global_position = pos
	var mi: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	mi.mesh = sm
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 0.8)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.2
	root.add_child(mi)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 6.0
	light.omni_range = radius * 2.5
	root.add_child(light)
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * radius, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_property(light, "light_energy", 0.0, 0.4)
	tw.chain().tween_callback(root.queue_free)
	if shake > 0.0:
		EventBus.camera_shake.emit(shake)


## Red pillar shown where an enemy is about to spawn. Calls `on_done` after `duration`.
func spawn_marker(pos: Vector3, duration: float, on_done: Callable) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.6
	cm.bottom_radius = 0.6
	cm.height = 4.0
	mi.mesh = cm
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.2, 0.1, 0.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3(0, 2.0, 0)
	mi.scale = Vector3(0.2, 1.0, 0.2)
	AudioManager.play_3d(&"spawn", pos, -4.0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(m, "albedo_color:a", 0.45, duration * 0.8)
	tw.tween_property(mi, "scale", Vector3(1.0, 1.0, 1.0), duration)
	tw.chain().tween_callback(func() -> void:
		mi.queue_free()
		# The room that asked for the spawn may be gone (sector change, restart).
		if on_done.is_valid():
			on_done.call())
