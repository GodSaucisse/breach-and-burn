class_name ShopMenu
extends CanvasLayer
## Merchant shop. Pauses the game; close with Escape / interact / the close button.

var merchant: Merchant
var player: Player
var _list: VBoxContainer
var _money: Label
var _closing: bool = false


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = UiStyle.dim_layer(self)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.3, 1.0, 0.5)))
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -560
	panel.offset_right = 560
	panel.offset_top = -380
	panel.offset_bottom = 380
	dim.add_child(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)
	var title: Label = UiStyle.label(tr("SHOP_TITLE"), 38, Color(0.4, 1.0, 0.6))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_money = UiStyle.label("", 30, Color(1.0, 0.85, 0.25), HORIZONTAL_ALIGNMENT_RIGHT)
	_money.custom_minimum_size.x = 300
	top.add_child(_money)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	var close: Button = UiStyle.button(tr("SHOP_CLOSE"))
	close.pressed.connect(_close)
	vb.add_child(close)
	close.grab_focus.call_deferred()
	_refresh()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _refresh() -> void:
	_money.text = "%s %d" % [tr("HUD_MONEY"), RunManager.money]
	for c: Node in _list.get_children():
		c.queue_free()
	for i: int in merchant.stock.size():
		_list.add_child(_make_row(i, merchant.stock[i]))


func _make_row(i: int, item: Dictionary) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var title: String = ""
	var desc: String = ""
	var color: Color = Color.WHITE
	match str(item["type"]):
		"weapon":
			var w: WeaponInstance = item["weapon"]
			title = w.display_name()
			desc = w.describe().replace("\n", "   ")
			color = w.color()
		"tactical":
			var t: TacticalData = item["tactical"]
			title = tr("SHOP_TACTICAL").format({"name": tr(t.display_name)})
			desc = tr(t.description)
			color = t.color.lightened(0.3)
		_:
			title = tr("SHOP_" + str(item["type"]).to_upper())
			desc = tr("SHOP_" + str(item["type"]).to_upper() + "_DESC")
	info.add_child(UiStyle.label(title, 24, color))
	info.add_child(UiStyle.label(desc, 16, Color(0.8, 0.8, 0.8)))
	var sold: bool = bool(item.get("sold", false))
	var b: Button = UiStyle.button(tr("SHOP_SOLD") if sold else "%d $" % int(item["price"]))
	b.custom_minimum_size.x = 150
	b.disabled = sold or RunManager.money < int(item["price"])
	b.pressed.connect(func() -> void: _buy(i))
	row.add_child(b)
	return row


func _buy(i: int) -> void:
	var item: Dictionary = merchant.stock[i]
	if bool(item.get("sold", false)) or not RunManager.spend(int(item["price"])):
		AudioManager.play(&"deny")
		return
	var one_shot: bool = true
	match str(item["type"]):
		"weapon":
			var dropped: WeaponInstance = player.weapons.give(item["weapon"] as WeaponInstance)
			if dropped != null:
				var p: Pickup = Pickup.create(Pickup.Kind.WEAPON, dropped)
				merchant.get_parent().add_child(p)
				p.global_position = merchant.global_position + Vector3(-2.0, 1.0, 2.0)
		"heal":
			player.health.heal(50.0)
			one_shot = false
		"armor":
			player.health.add_armor(player.health.max_armor)
			one_shot = false
		"ammo":
			player.weapons.refill_all()
			one_shot = false
		"tactical_charge":
			player.add_tactical_charge(1)
			one_shot = false
		"tactical":
			player.set_tactical(item["tactical"] as TacticalData)
		"reroll":
			RunManager.reroll_tokens += 1
			one_shot = false
	if one_shot:
		item["sold"] = true
	else:
		item["price"] = int(round(int(item["price"]) * 1.4))
	AudioManager.play(&"buy", -2.0)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if _closing:
		return
	_closing = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()
