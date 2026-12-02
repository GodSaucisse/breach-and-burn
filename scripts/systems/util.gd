class_name Util
## Small shared helpers (math, prototype materials).

static var _material_cache: Dictionary = {}
static var _grid_shader: Shader = preload("res://assets/shaders/proto_grid.gdshader")


## Returns a random direction inside a cone of `deg` degrees around `dir`.
static func spread_dir(dir: Vector3, deg: float) -> Vector3:
	var up: Vector3 = Vector3.UP if absf(dir.normalized().y) < 0.99 else Vector3.RIGHT
	var b: Basis = Basis.looking_at(dir, up)
	return cone_in_basis(b, deg)


## Random direction in a cone around -Z of the given basis.
static func cone_in_basis(b: Basis, deg: float) -> Vector3:
	var r: float = deg_to_rad(deg) * sqrt(randf())
	var a: float = randf() * TAU
	return (b * Vector3(sin(r) * cos(a), sin(r) * sin(a), -cos(r))).normalized()


static func flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Flat colored material, optionally glowing. Cached per parameters.
static func material(color: Color, emission: float = 0.0, unshaded: bool = false) -> StandardMaterial3D:
	var key: String = "%s|%s|%s" % [color.to_html(), emission, unshaded]
	if _material_cache.has(key):
		return _material_cache[key]
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.7
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_cache[key] = m
	return m


## World-space grid material used for prototype level geometry.
static func grid_material(color: Color) -> Material:
	if OS.get_cmdline_user_args().has("--nogrid"):
		return material(color)
	var key: String = "grid|" + color.to_html()
	if _material_cache.has(key):
		return _material_cache[key]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _grid_shader
	m.set_shader_parameter("albedo", color)
	_material_cache[key] = m
	return m


## Adds a box mesh child (no collision) and returns it.
static func add_box_mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
