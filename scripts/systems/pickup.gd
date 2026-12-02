class_name Pickup
extends Node3D
## Item on the ground. Health/armor/ammo/money are collected by walking over them (with a magnet);
## weapons need the interact key.

enum Kind { HEALTH, ARMOR, AMMO, WEAPON, MONEY }

const MAGNET_RANGE: float = 4.5
const COLLECT_RANGE: float = 1.1

var kind: Kind = Kind.AMMO
var weapon: WeaponInstance
var amount: int = 0
var _visual: Node3D
var _t: float = 0.0
var _magnet: bool = false
var _velocity: Vector3 = Vector3.ZERO


static func create(p_kind: Kind, p_weapon: WeaponInstance = null) -> Pickup:
	var p: Pickup = Pickup.new()
	p.kind = p_kind
	p.weapon = p_weapon
	return p


## Spawns a random consumable drop with probability `chance`.
static func drop_random(parent: Node, pos: Vector3, chance: float) -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	if rng.randf() > chance:
		return
	var r: float = rng.randf()
	var k: Kind = Kind.AMMO
	if r < 0.3:
		k = Kind.HEALTH
	elif r < 0.45:
		k = Kind.ARMOR
	var p: Pickup = Pickup.create(k)
	parent.add_child(p)
	p.global_position = pos + Vector3(0, 0.6, 0)


## Spawns coins worth `total` money, scattered around `pos`.
static func drop_money(parent: Node, pos: Vector3, total: int) -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	var left: int = total
	while left > 0:
		var v: int = mini(left, 5 if total < 40 else 20)
		left -= v
		var p: Pickup = Pickup.create(Kind.MONEY)
		p.amount = v
		parent.add_child(p)
		p.global_position = pos + Vector3(rng.randf_range(-0.6, 0.6), 0.8, rng.randf_range(-0.6, 0.6))
		p._velocity = Vector3(rng.randf_range(-3, 3), rng.randf_range(3, 5), rng.randf_range(-3, 3))


func _ready() -> void:
	_t = randf() * TAU
	_visual = Node3D.new()
	add_child(_visual)
	var color: Color
	match kind:
		Kind.HEALTH:
			color = Color(0.2, 1.0, 0.35)
			Util.add_box_mesh(_visual, Vector3(0.45, 0.14, 0.14), Vector3.ZERO, Util.material(color, 1.5))
			Util.add_box_mesh(_visual, Vector3(0.14, 0.45, 0.14), Vector3.ZERO, Util.material(color, 1.5))
		Kind.ARMOR:
			color = Color(0.25, 0.6, 1.0)
			Util.add_box_mesh(_visual, Vector3(0.35, 0.4, 0.12), Vector3.ZERO, Util.material(color, 1.5))
		Kind.AMMO:
			color = Color(1.0, 0.8, 0.15)
			Util.add_box_mesh(_visual, Vector3(0.4, 0.25, 0.25), Vector3.ZERO, Util.material(color, 1.2))
		Kind.MONEY:
			color = Color(1.0, 0.85, 0.2)
			var coin: MeshInstance3D = MeshInstance3D.new()
			var cm: CylinderMesh = CylinderMesh.new()
			cm.top_radius = 0.12 if amount < 20 else 0.2
			cm.bottom_radius = cm.top_radius
			cm.height = 0.04
			coin.mesh = cm
			coin.material_override = Util.material(color, 2.0)
			coin.rotation.x = PI * 0.5
			_visual.add_child(coin)
		Kind.WEAPON:
			color = weapon.color()
			add_to_group("weapon_pickup")
			var model: Node3D = WeaponModels.build(weapon.data)
			model.scale = Vector3.ONE * 1.6
			model.rotation.y = PI * 0.5
			_visual.add_child(model)
			# Rarity beam
			var beam: MeshInstance3D = MeshInstance3D.new()
			var bm: CylinderMesh = CylinderMesh.new()
			bm.top_radius = 0.05
			bm.bottom_radius = 0.12
			bm.height = 3.0
			beam.mesh = bm
			beam.material_override = Util.material(Color(color.r, color.g, color.b, 0.35), 0.0, true)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			beam.position.y = 1.3
			add_child(beam)
			var label: Label3D = Label3D.new()
			label.text = weapon.display_name()
			label.modulate = color
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 28
			label.outline_size = 8
			label.pixel_size = 0.006
			label.position = Vector3(0, 0.55, 0)
			add_child(label)
	if kind != Kind.MONEY:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.8
		light.omni_range = 2.0
		add_child(light)


func _process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * (5.0 if kind == Kind.MONEY else 1.6)
	if kind != Kind.MONEY:
		_visual.position.y = sin(_t * 2.5) * 0.08
	if kind == Kind.WEAPON:
		return
	# Money pops out then falls to the ground.
	if kind == Kind.MONEY and not _magnet and _velocity != Vector3.ZERO:
		_velocity.y -= 18.0 * delta
		var next: Vector3 = global_position + _velocity * delta
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(global_position, next + Vector3.DOWN * 0.15, Layers.WORLD)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if hit.is_empty():
			global_position = next
		else:
			global_position = (hit["position"] as Vector3) + Vector3.UP * 0.2
			_velocity = Vector3.ZERO
	var player: Player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health.is_dead:
		return
	var target: Vector3 = player.global_position + Vector3(0, 0.9, 0)
	var d: float = global_position.distance_to(target)
	if d < COLLECT_RANGE:
		if _apply(player):
			AudioManager.play(&"coin" if kind == Kind.MONEY else &"pickup", -8.0 if kind == Kind.MONEY else -6.0)
			queue_free()
			return
		_magnet = false
	elif d < MAGNET_RANGE * (1.6 if kind == Kind.MONEY else 1.0) and _is_useful(player):
		_magnet = true
	if _magnet:
		global_position = global_position.move_toward(target, delta * 16.0)


func _is_useful(player: Player) -> bool:
	match kind:
		Kind.HEALTH:
			return player.health.health < player.health.max_health
		Kind.ARMOR:
			return player.health.armor < player.health.max_armor
		_:
			return true


func _apply(player: Player) -> bool:
	match kind:
		Kind.HEALTH:
			if player.health.health >= player.health.max_health:
				return false
			player.health.heal(25.0)
		Kind.ARMOR:
			if player.health.armor >= player.health.max_armor:
				return false
			player.health.add_armor(25.0)
		Kind.AMMO:
			return player.weapons.add_ammo(1.0)
		Kind.MONEY:
			RunManager.add_money(amount)
	return true


## Weapon pickup: equip it, drop the replaced weapon here.
func collect(player: Player) -> void:
	if kind != Kind.WEAPON:
		return
	var dropped: WeaponInstance = player.weapons.give(weapon)
	AudioManager.play(&"pickup", -4.0)
	if dropped != null:
		var p: Pickup = Pickup.create(Kind.WEAPON, dropped)
		get_parent().add_child(p)
		p.global_position = global_position
	queue_free()
