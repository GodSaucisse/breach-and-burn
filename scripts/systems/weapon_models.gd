class_name WeaponModels
## Builds weapon models. Uses WeaponData.view_model if set, otherwise a procedural primitive model.
## The returned root always has a child Node3D named "Muzzle".


static func build(data: WeaponData) -> Node3D:
	if data.view_model != null:
		var custom: Node3D = data.view_model.instantiate() as Node3D
		# Weapons keep their own (metallic) materials.
		if custom.get_node_or_null("Muzzle") == null:
			var m: Node3D = Node3D.new()
			m.name = "Muzzle"
			m.position = Vector3(0, 0, -0.5)
			custom.add_child(m)
		return custom
	var root: Node3D = Node3D.new()
	var s: Vector3 = data.body_size
	var body_mat: StandardMaterial3D = Util.material(data.body_color)
	var dark_mat: StandardMaterial3D = Util.material(data.body_color.darkened(0.45))
	var accent_mat: StandardMaterial3D = Util.material(data.accent_color, 0.6)
	# Receiver/body: extends forward (-Z) from the grip.
	Util.add_box_mesh(root, s, Vector3(0, 0, -s.z * 0.5 + 0.08), body_mat)
	# Grip
	var grip: MeshInstance3D = Util.add_box_mesh(root, Vector3(s.x * 0.8, 0.13, 0.06), Vector3(0, -s.y * 0.5 - 0.05, 0.03), dark_mat)
	grip.rotation.x = deg_to_rad(-15)
	# Magazine
	if s.z > 0.3:
		Util.add_box_mesh(root, Vector3(s.x * 0.7, 0.14, 0.07), Vector3(0, -s.y * 0.5 - 0.06, -0.12), dark_mat)
	# Accent stripe on top
	Util.add_box_mesh(root, Vector3(s.x * 1.05, 0.02, s.z * 0.55), Vector3(0, s.y * 0.5, -s.z * 0.45), accent_mat)
	# Barrel
	var barrel_len: float = maxf(0.08, s.z * 0.25)
	var barrel: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = s.x * 0.28
	cyl.bottom_radius = s.x * 0.28
	cyl.height = barrel_len
	barrel.mesh = cyl
	barrel.material_override = dark_mat
	barrel.rotation.x = PI * 0.5
	var front_z: float = -s.z + 0.08
	barrel.position = Vector3(0, s.y * 0.15, front_z - barrel_len * 0.5)
	root.add_child(barrel)
	# Scope
	if data.has_scope:
		var scope: MeshInstance3D = MeshInstance3D.new()
		var sc: CylinderMesh = CylinderMesh.new()
		sc.top_radius = 0.035
		sc.bottom_radius = 0.035
		sc.height = 0.3
		scope.mesh = sc
		scope.material_override = dark_mat
		scope.rotation.x = PI * 0.5
		scope.position = Vector3(0, s.y * 0.5 + 0.05, -s.z * 0.35)
		root.add_child(scope)
	var muzzle: Node3D = Node3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = Vector3(0, s.y * 0.15, front_z - barrel_len)
	root.add_child(muzzle)
	return root


## Disables shadows on every mesh of a model (view models).
static func disable_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node in node.get_children():
		disable_shadows(c)
