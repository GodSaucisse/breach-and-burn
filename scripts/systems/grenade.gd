class_name Grenade
extends RigidBody3D
## Thrown tactical grenade (frag or incendiary). Explodes after `data.fuse_time`.

var data: TacticalData
var _fuse: float = 0.0
var _light: OmniLight3D


func _ready() -> void:
	collision_layer = Layers.PLAYER_PROJECTILE
	collision_mask = Layers.WORLD | Layers.ENEMY
	mass = 0.4
	continuous_cd = true
	var mat: PhysicsMaterial = PhysicsMaterial.new()
	mat.bounce = 0.35
	mat.friction = 0.8
	physics_material_override = mat
	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = 0.12
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	add_child(col)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	mesh.mesh = sm
	mesh.material_override = Util.material(data.color, 0.5)
	add_child(mesh)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.2, 0.1)
	_light.omni_range = 2.0
	add_child(_light)
	_fuse = data.fuse_time


func _physics_process(delta: float) -> void:
	_fuse -= delta
	# Blinking red light = clear warning.
	_light.light_energy = 2.0 if fmod(_fuse * (6.0 if _fuse > 0.5 else 14.0), 1.0) < 0.5 else 0.0
	if _fuse <= 0.0:
		_detonate()


func _detonate() -> void:
	var pos: Vector3 = global_position + Vector3.UP * 0.2
	match data.kind:
		TacticalData.Kind.FRAG:
			Fx.explosion(pos, data.radius, Color(1.0, 0.55, 0.15), 0.5)
			AudioManager.play_3d(&"explosion", pos, 2.0)
			Combat.area_damage(pos, data.radius, data.damage, self)
		TacticalData.Kind.INCENDIARY:
			Fx.explosion(pos, data.radius * 0.6, Color(1.0, 0.35, 0.05), 0.2)
			AudioManager.play_3d(&"explosion", pos, -4.0)
			var zone: FireZone = FireZone.new()
			zone.radius = data.radius
			zone.dps = data.damage
			zone.duration = data.duration
			get_parent().add_child(zone)
			zone.global_position = global_position
	queue_free()
