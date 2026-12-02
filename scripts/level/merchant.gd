class_name Merchant
extends Node3D
## Merchant NPC of the rest area. Interact (F) to open the shop. Stock is rolled with the run seed.

var stock: Array[Dictionary] = []


func _ready() -> void:
	add_to_group("merchant")
	# Body (friendly colors: blue/green, no red)
	var body: MeshInstance3D = MeshInstance3D.new()
	var cm: CapsuleMesh = CapsuleMesh.new()
	cm.radius = 0.45
	cm.height = 1.5
	body.mesh = cm
	body.material_override = Util.material(Color(0.2, 0.45, 0.55))
	body.position.y = 0.75
	add_child(body)
	var head: MeshInstance3D = MeshInstance3D.new()
	var hm: SphereMesh = SphereMesh.new()
	hm.radius = 0.24
	hm.height = 0.48
	head.mesh = hm
	head.material_override = Util.material(Color(0.85, 0.7, 0.55))
	head.position.y = 1.72
	add_child(head)
	Util.add_box_mesh(self, Vector3(0.55, 0.12, 0.55), Vector3(0, 1.98, 0), Util.material(Color(0.25, 0.8, 0.4)))
	# Counter
	Util.add_box_mesh(self, Vector3(3.0, 1.0, 0.8), Vector3(0, 0.5, 1.0), Util.material(Color(0.45, 0.32, 0.2)))
	var label: Label3D = Label3D.new()
	label.text = tr("MERCHANT_NAME")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 10
	label.pixel_size = 0.006
	label.modulate = Color(0.4, 1.0, 0.6)
	label.position.y = 2.5
	add_child(label)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(0.5, 1.0, 0.7)
	light.light_energy = 1.5
	light.omni_range = 5.0
	light.position = Vector3(0, 2.5, -1.5)
	add_child(light)
	_roll_stock()


func _roll_stock() -> void:
	var rng: RandomNumberGenerator = RunManager.loot_rng
	stock.clear()
	for i: int in 2:
		var w: WeaponInstance = WeaponInstance.roll_random(rng, 0.5, Rarity.RARE)
		stock.append({"type": "weapon", "weapon": w, "price": w.price()})
	stock.append({"type": "heal", "price": 35})
	stock.append({"type": "armor", "price": 30})
	stock.append({"type": "ammo", "price": 20})
	stock.append({"type": "tactical_charge", "price": 25})
	var tacticals: Array[Resource] = Database.tacticals()
	var t: TacticalData = tacticals[rng.randi() % tacticals.size()] as TacticalData
	stock.append({"type": "tactical", "tactical": t, "price": t.price})
	stock.append({"type": "reroll", "price": 40})
