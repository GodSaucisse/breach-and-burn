class_name ChoiceMenu
extends CanvasLayer
## "Pick 1 of 3" cards for perks (after each room) and implants (after a boss).
## Pauses the game. Click a card or press 1/2/3. Optional reroll button.

signal chosen(item: Resource)

var _title: String
var _subtitle: String
var _items: Array = []
var _allow_reroll: bool = false
var _cards: HBoxContainer
var _reroll_button: Button
var _box: VBoxContainer


## items: Array of ModifierData. Perks show their next level.
func setup(title: String, subtitle: String, items: Array, allow_reroll: bool) -> void:
	_title = title
	_subtitle = subtitle
	_items = items
	_allow_reroll = allow_reroll


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim: ColorRect = UiStyle.dim_layer(self)
	_box = VBoxContainer.new()
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_box.offset_left = -640
	_box.offset_right = 640
	_box.offset_top = -280
	_box.offset_bottom = 280
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_theme_constant_override("separation", 18)
	dim.add_child(_box)
	_box.add_child(UiStyle.label(_title, 44, UiStyle.ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	_box.add_child(UiStyle.label(_subtitle, 20, Color(0.85, 0.85, 0.85), HORIZONTAL_ALIGNMENT_CENTER))
	_cards = HBoxContainer.new()
	_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards.add_theme_constant_override("separation", 22)
	_box.add_child(_cards)
	_reroll_button = UiStyle.button("")
	_reroll_button.custom_minimum_size.x = 320
	_reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll_button.pressed.connect(_on_reroll)
	_reroll_button.visible = _allow_reroll
	_box.add_child(_reroll_button)
	_build_cards()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play(&"perk", -4.0)


func _build_cards() -> void:
	for c: Node in _cards.get_children():
		c.queue_free()
	for i: int in _items.size():
		_cards.add_child(_make_card(i, _items[i] as ModifierData))
	if _cards.get_child_count() > 0:
		(_cards.get_child(_cards.get_child_count() - _items.size()) as Control).grab_focus.call_deferred()
	_reroll_button.text = tr("PERK_REROLL").format({"n": RunManager.reroll_tokens})
	_reroll_button.disabled = RunManager.reroll_tokens <= 0


func _make_card(i: int, m: ModifierData) -> Control:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(380, 330)
	var normal: StyleBoxFlat = UiStyle.panel(m.color, 3)
	var hover: StyleBoxFlat = UiStyle.panel(Color.WHITE, 4)
	hover.bg_color = Color(m.color.r * 0.25, m.color.g * 0.25, m.color.b * 0.25, 0.96)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.pressed.connect(func() -> void: _choose(i))
	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 22
	vb.offset_right = -22
	vb.offset_top = 20
	vb.offset_bottom = -20
	vb.add_theme_constant_override("separation", 12)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vb)
	var level: int = 1
	if m is PerkData:
		level = RunManager.perk_level(m.id) + 1
	vb.add_child(_ignore(UiStyle.label("[%d]" % (i + 1), 18, Color(0.7, 0.7, 0.7))))
	vb.add_child(_ignore(UiStyle.label(tr(m.display_name), 30, m.color)))
	if m is PerkData:
		var lv: String = tr("PERK_NEW") if level == 1 else tr("PERK_LEVEL").format({"n": level, "max": (m as PerkData).max_level})
		vb.add_child(_ignore(UiStyle.label(lv, 18, Color(1, 1, 1, 0.8))))
	vb.add_child(_ignore(UiStyle.label(m.describe(level), 21)))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)
	vb.add_child(_ignore(UiStyle.label(m.tags_text(), 16, Color(0.75, 0.75, 0.75))))
	return b


func _ignore(c: Control) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var k: Key = (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_3 and k - KEY_1 < _items.size():
			_choose(k - KEY_1)
			get_viewport().set_input_as_handled()


func _on_reroll() -> void:
	if RunManager.reroll_tokens <= 0:
		return
	RunManager.reroll_tokens -= 1
	_items = RunManager.roll_perk_offers(_items.size())
	AudioManager.play(&"perk", -6.0)
	_build_cards()


func _choose(i: int) -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	chosen.emit(_items[i] as Resource)
	queue_free()
