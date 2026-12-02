class_name Pickup
extends Node3D
## Item on the ground. Health/armor/ammo are collected by walking over them (with a magnet);
## weapons need the interact key.

enum Kind { HEALTH, ARMOR, AMMO, WEAPON }

const MAGNET_RANGE: float = 4.0
const COLLECT_RANGE: float = 1.1

var kind: Kind = Kind.AMMO
var weapon: WeaponData
var _visual: Node3D
var _t: float = 0.0
var _base_y: float = 0.0
var _magnet: bool = false


static func create(p_kind: Kind, p_weapon: WeaponData = null) -> Pickup:
	var p: Pickup = Pickup.new()
	p.kind = p_kind
	p.weapon = p_weapon
	return p


## Spawns a random consumable drop with probability `chance`.
static func drop_random(parent: Node, pos: Vector3, chance: float) -> void:
	if randf() > chance:
		return
	var r: float = randf()
	var k: Kind = Kind.AMMO
	if r < 0.3:
		k = Kind.HEALTH
	elif r < 0.45:
		k = Kind.ARMOR
	var p: Pickup = Pickup.create(k)
	parent.add_child(p)
	p.global_position = pos + Vector3(0, 0.6, 0)


func _ready() -> void:
	_base_y = position.y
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
		Kind.WEAPON:
			color = Color(1.0, 1.0, 1.0)
			add_to_group("weapon_pickup")
			var model: Node3D = WeaponModels.build(weapon)
			model.scale = Vector3.ONE * 1.6
			model.rotation.y = PI * 0.5
			_visual.add_child(model)
			var label: Label3D = Label3D.new()
			label.text = tr(weapon.display_name)
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 28
			label.outline_size = 8
			label.pixel_size = 0.006
			label.position = Vector3(0, 0.55, 0)
			add_child(label)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.8
	light.omni_range = 2.0
	add_child(light)


func _process(delta: float) -> void:
	_t += delta
	_visual.rotation.y += delta * 1.6
	_visual.position.y = sin(_t * 2.5) * 0.08
	if kind == Kind.WEAPON:
		return
	var player: Player = get_tree().get_first_node_in_group("player") as Player
	if player == null or player.health.is_dead:
		return
	var target: Vector3 = player.global_position + Vector3(0, 0.9, 0)
	var d: float = global_position.distance_to(target)
	if d < COLLECT_RANGE:
		if _apply(player):
			AudioManager.play(&"pickup", -6.0)
			queue_free()
			return
		_magnet = false
	elif d < MAGNET_RANGE and _is_useful(player):
		_magnet = true
	if _magnet:
		global_position = global_position.move_toward(target, delta * 14.0)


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
	return true


## Weapon pickup: equip it, drop the replaced weapon here.
func collect(player: Player) -> void:
	if kind != Kind.WEAPON:
		return
	var dropped: WeaponData = player.weapons.give(weapon)
	AudioManager.play(&"pickup", -4.0)
	if dropped != null:
		var p: Pickup = Pickup.create(Kind.WEAPON, dropped)
		get_parent().add_child(p)
		p.global_position = global_position
	queue_free()
