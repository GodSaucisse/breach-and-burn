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


## Shared stylized surface (see assets/shaders/stylized.gdshader). Cached per color + pattern.
static var _stylized_shader: Shader = preload("res://assets/shaders/stylized.gdshader")
static var _noise: NoiseTexture2D


static func stylized(color: Color, pattern: int = 0, scale: float = 1.0) -> Material:
	var key: String = "sty|%s|%d|%s" % [color.to_html(), pattern, scale]
	if _material_cache.has(key):
		return _material_cache[key]
	if _noise == null:
		_noise = NoiseTexture2D.new()
		_noise.width = 256
		_noise.height = 256
		_noise.seamless = true
		var fn: FastNoiseLite = FastNoiseLite.new()
		fn.frequency = 0.02
		fn.fractal_octaves = 4
		_noise.noise = fn
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = _stylized_shader
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("pattern_scale", scale)
	m.set_shader_parameter("noise_tex", _noise)
	_material_cache[key] = m
	return m


## Stylized material reading colors from the mesh vertex colors (single-material kit models).
static func stylized_vertex_color() -> ShaderMaterial:
	var key: String = "sty|vc"
	if _material_cache.has(key):
		return _material_cache[key]
	var m: ShaderMaterial = stylized(Color.WHITE, 0, 1.0).duplicate() as ShaderMaterial
	m.set_shader_parameter("use_vertex_color", true)
	_material_cache[key] = m
	return m


## Replaces every imported material of a model by the stylized shader of the same color,
## so external / generated assets share one consistent look.
static func stylize_model(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		if mi.mesh != null:
			for s: int in mi.mesh.get_surface_count():
				var src: Material = mi.get_active_material(s)
				if src != null and src.resource_name.begins_with("emit") and src is StandardMaterial3D:
					var ec: Color = (src as StandardMaterial3D).albedo_color
					mi.set_surface_override_material(s, material(Color(ec.r, ec.g, ec.b), 3.0, true))
					continue
				if src != null and src.resource_name == "vc":
					mi.set_surface_override_material(s, stylized_vertex_color())
					continue
				if src is StandardMaterial3D:
					var std: StandardMaterial3D = src
					var c: Color = std.albedo_color
					# Keep glassy / emissive surfaces readable.
					if std.roughness < 0.45:
						continue
					mi.set_surface_override_material(s, stylized(Color(c.r, c.g, c.b)))
	for child: Node in node.get_children():
		stylize_model(child)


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
