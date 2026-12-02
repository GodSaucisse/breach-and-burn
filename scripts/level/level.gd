class_name Level
extends Node3D
## Builds a linear chain of rooms (from RoomData) connected by corridors, then bakes navigation.
## Prototype geometry = boxes with a grid material.

const CORRIDOR_LENGTH: float = 8.0
const DOOR_WIDTH: float = 4.0
const DOOR_HEIGHT: float = 4.0
const WALL: float = 1.0
const NAV_GROUP: StringName = &"nav_source"

var rooms: Array[Room] = []
var nav_region: NavigationRegion3D
var _geometry: Node3D
var _rng: RandomNumberGenerator
## Decor theme (city, military, port, helix) passed to CityDresser.
var theme: StringName = &"city"


func build(room_datas: Array[RoomData], rng: RandomNumberGenerator) -> void:
	add_to_group("level")
	CityDresser.theme = theme
	_rng = rng
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Navigation"
	add_child(nav_region)
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	nav_region.add_child(_geometry)

	var origin_z: float = 0.0
	for i: int in room_datas.size():
		var rd: RoomData = room_datas[i]
		var room: Room = Room.new()
		room.name = "Room%d_%s" % [i, rd.id]
		room.data = rd
		room.index = i
		room.rng = rng
		room.position = Vector3(0, 0, origin_z)
		add_child(room)
		_build_room(room, i < room_datas.size() - 1)
		rooms.append(room)
		var d: float = rd.size.y
		if i < room_datas.size() - 1:
			_build_corridor(origin_z - d - WALL, rd.floor_color, rd.wall_color)
		origin_z -= d + WALL + CORRIDOR_LENGTH + WALL
	_bake_navigation()


## Player start position (center of the first room, near the back wall).
func get_start_transform(room_index: int = 0) -> Transform3D:
	var room: Room = rooms[clampi(room_index, 0, rooms.size() - 1)]
	return Transform3D(Basis.IDENTITY, room.global_position + Vector3(0, 0.1, -2.5))


func spawn_reinforcements(ids: Array) -> void:
	for r: Room in rooms:
		if r.status == Room.Status.ACTIVE:
			r.spawn_reinforcements(ids)
			return


func active_room() -> Room:
	for r: Room in rooms:
		if r.status == Room.Status.ACTIVE:
			return r
	return null


# --- Geometry ------------------------------------------------------------------------

func _build_room(room: Room, has_exit: bool) -> void:
	var rd: RoomData = room.data
	var w: float = rd.size.x
	var d: float = rd.size.y
	var h: float = rd.wall_height
	var oz: float = room.position.z
	var wall_mat: Material = Util.stylized(rd.wall_color, 2)
	var floor_pattern: int = [3, 4, 4, 5][_rng.randi() % 4]
	# Floor
	_box(Vector3(0, -0.5, oz - d * 0.5), Vector3(w + WALL * 2.0, 1.0, d + WALL * 2.0), Util.stylized(rd.floor_color, floor_pattern), floor_surface())
	# Side walls
	_box(Vector3(-w * 0.5 - WALL * 0.5, h * 0.5, oz - d * 0.5), Vector3(WALL, h, d + WALL * 2.0), wall_mat)
	_box(Vector3(w * 0.5 + WALL * 0.5, h * 0.5, oz - d * 0.5), Vector3(WALL, h, d + WALL * 2.0), wall_mat)
	# Entrance / exit walls (with a door gap)
	_end_wall(oz + WALL * 0.5, w, h, rd.has_entrance, wall_mat)
	_end_wall(oz - d - WALL * 0.5, w, h, has_exit, wall_mat)
	# Covers
	for c: AABB in rd.covers:
		var center: Vector3 = c.position + c.size * 0.5
		var tall: bool = c.size.y > 2.6
		var tall_mat: Material = Util.stylized(Color(0.58, 0.36, 0.27), 1) if theme == &"city" else Util.stylized(rd.cover_color.lightened(0.1), 5)
		var cover_mat: Material = tall_mat if tall else Util.stylized(rd.cover_color.lerp(Color(0.55, 0.53, 0.5), 0.6), 5)
		var body: StaticBody3D = _box(Vector3(center.x, center.y, oz + center.z), c.size, cover_mat)
		var box_mesh: MeshInstance3D = body.get_child(1) as MeshInstance3D
		if rd.kind != RoomData.Kind.START and CityDresser.dress_cover(body, c.size, _rng):
			box_mesh.visible = false
	# Building facades on the walls (inner surfaces), with gaps for the doors.
	var hw: float = w * 0.5
	var gap: float = DOOR_WIDTH * 0.5 + 0.2
	CityDresser.dress_wall(_geometry, Vector3(-hw, 0, oz), Vector3(-hw, 0, oz - d), Vector3.RIGHT, h, _rng)
	CityDresser.dress_wall(_geometry, Vector3(hw, 0, oz - d), Vector3(hw, 0, oz), Vector3.LEFT, h, _rng)
	for end: Array in [[oz, Vector3.FORWARD, rd.has_entrance], [oz - d, Vector3.BACK, has_exit]]:
		var z: float = end[0]
		var n: Vector3 = end[1]
		var sign_x: float = -1.0 if n == Vector3.FORWARD else 1.0
		if rd.hint_key != "" and n == Vector3.BACK:
			continue  # keep the controls hint readable
		if end[2]:
			CityDresser.dress_wall(_geometry, Vector3(-hw * sign_x, 0, z), Vector3(-gap * sign_x, 0, z), n, h, _rng)
			CityDresser.dress_wall(_geometry, Vector3(gap * sign_x, 0, z), Vector3(hw * sign_x, 0, z), n, h, _rng)
		elif rd.hint_key == "":
			CityDresser.dress_wall(_geometry, Vector3(-hw * sign_x, 0, z), Vector3(hw * sign_x, 0, z), n, h, _rng)
	CityDresser.decorate_room(_geometry, Vector3(0, 0, oz), w, d, _rng)
	# Doors (children of the room so the room can lock/unlock them)
	if rd.has_entrance:
		room.entrance_door = _door(room, Vector3(0, DOOR_HEIGHT * 0.5, WALL * 0.5))
		room.entrance_door.open(true)
	if has_exit:
		room.exit_door = _door(room, Vector3(0, DOOR_HEIGHT * 0.5, -d - WALL * 0.5))
	# Player trigger (fully inside the room, so the entrance can close behind the player)
	var trigger: Area3D = Area3D.new()
	trigger.collision_layer = Layers.TRIGGER
	trigger.collision_mask = Layers.PLAYER
	var ts: BoxShape3D = BoxShape3D.new()
	var depth: float = d - 4.5 if rd.has_entrance else d
	ts.size = Vector3(w - 2.0, 6.0, depth)
	var tc: CollisionShape3D = CollisionShape3D.new()
	tc.shape = ts
	trigger.add_child(tc)
	trigger.position = Vector3(0, 3.0, -d + depth * 0.5)
	room.add_child(trigger)
	trigger.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			room.on_player_entered())
	# Light
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0, h - 0.5, -d * 0.5)
	light.omni_range = maxf(w, d) * 0.8
	light.light_energy = 0.6
	light.light_color = Color(1.0, 0.85, 0.65)
	room.add_child(light)
	# Weapon pickups
	# Start room: random weapons on the pedestals.
	if rd.kind == RoomData.Kind.START:
		for pt: Vector3 in rd.pickup_points:
			var p: Pickup = Pickup.create(Pickup.Kind.WEAPON, WeaponInstance.roll_random(_rng, 0.0, Rarity.RARE))
			room.add_child(p)
			p.position = pt
	# Merchant room
	if rd.kind == RoomData.Kind.MERCHANT:
		var m: Merchant = Merchant.new()
		m.position = Vector3(3.0, 0.0, -d + 3.0)
		room.add_child(m)
	# Hint text on the back wall
	if rd.hint_key != "":
		var label: Label3D = Label3D.new()
		label.text = tr(rd.hint_key).format(_key_names())
		label.font_size = 32
		label.outline_size = 10
		label.pixel_size = 0.01
		label.modulate = Color(1, 0.95, 0.85)
		# Back wall, above the exit door, facing the player.
		label.position = Vector3(0, DOOR_HEIGHT + 1.6, -d + 0.05)
		room.add_child(label)


func _end_wall(z: float, w: float, h: float, has_door: bool, mat: Material) -> void:
	var full_w: float = w + WALL * 2.0
	if not has_door:
		_box(Vector3(0, h * 0.5, z), Vector3(full_w, h, WALL), mat)
		return
	var side_w: float = (full_w - DOOR_WIDTH) * 0.5
	_box(Vector3(-DOOR_WIDTH * 0.5 - side_w * 0.5, h * 0.5, z), Vector3(side_w, h, WALL), mat)
	_box(Vector3(DOOR_WIDTH * 0.5 + side_w * 0.5, h * 0.5, z), Vector3(side_w, h, WALL), mat)
	_box(Vector3(0, (DOOR_HEIGHT + h) * 0.5, z), Vector3(DOOR_WIDTH, h - DOOR_HEIGHT, WALL), mat)


func _build_corridor(start_z: float, floor_color: Color, wall_color: Color) -> void:
	var mid_z: float = start_z - CORRIDOR_LENGTH * 0.5
	var wall_mat: Material = Util.stylized(wall_color.darkened(0.15), 1)
	var cw: float = DOOR_WIDTH
	_box(Vector3(0, -0.5, mid_z), Vector3(cw + WALL * 2.0, 1.0, CORRIDOR_LENGTH), Util.stylized(floor_color.darkened(0.2), 3), floor_surface())
	_box(Vector3(-cw * 0.5 - WALL * 0.5, DOOR_HEIGHT * 0.5 + 0.25, mid_z), Vector3(WALL, DOOR_HEIGHT + 0.5, CORRIDOR_LENGTH), wall_mat)
	_box(Vector3(cw * 0.5 + WALL * 0.5, DOOR_HEIGHT * 0.5 + 0.25, mid_z), Vector3(WALL, DOOR_HEIGHT + 0.5, CORRIDOR_LENGTH), wall_mat)
	_box(Vector3(0, DOOR_HEIGHT + 0.5, mid_z), Vector3(cw + WALL * 2.0, 1.0, CORRIDOR_LENGTH), wall_mat)
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(0, DOOR_HEIGHT - 0.4, mid_z)
	light.omni_range = 7.0
	light.light_energy = 1.2
	light.light_color = Color(1.0, 0.6, 0.3)
	_geometry.add_child(light)


## Floor / wall material for impacts and footsteps (Helix complex = metal panels).
func floor_surface() -> StringName:
	return &"metal" if theme == &"helix" else &"concrete"


func _box(center: Vector3, size: Vector3, mat: Material, surface: StringName = &"") -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.set_meta(&"surface", surface if surface != &"" else floor_surface())
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = center
	body.add_to_group(NAV_GROUP)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	Util.add_box_mesh(body, size, Vector3.ZERO, mat)
	_geometry.add_child(body)
	return body


func _door(room: Room, local_pos: Vector3) -> Door:
	var door: Door = Door.new()
	door.position = local_pos
	room.add_child(door)
	return door


func _key_names() -> Dictionary:
	var names: Dictionary = {"move": Settings.movement_label()}
	for a: String in ["jump", "sprint", "crouch", "dash", "fire", "aim", "reload", "interact", "pause", "tactical"]:
		names[a] = Settings.action_label(StringName(a))
	names["details"] = Settings.action_label(&"run_details")
	return names


func _bake_navigation() -> void:
	var nm: NavigationMesh = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = Layers.WORLD
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nm.geometry_source_group_name = NAV_GROUP
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)
