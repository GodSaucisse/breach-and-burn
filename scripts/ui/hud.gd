class_name Hud
extends CanvasLayer
## In-game HUD: health/armor, ammo, crosshair, hitmarker, damage direction, dash, boss bar,
## banners, radio subtitles, interaction prompt, end screens.

const FONT_COLOR: Color = Color(1, 1, 1)
const ACCENT: Color = Color(1.0, 0.55, 0.15)

var player: Player

var _overlay: Control
var _hp_bar: ProgressBar
var _armor_bar: ProgressBar
var _hp_label: Label
var _weapon_label: Label
var _ammo_label: Label
var _reload_label: Label
var _dash_bar: ProgressBar
var _dash_label: Label
var _tactical_label: Label
var _ability_label: Label
var _money_label: Label
var _money_time: float = 0.0
var _prompt: Label
var _banner: Label
var _subtitle: Label
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var _fps: Label
var _end_panel: PanelContainer
var _end_title: Label
var _end_body: Label

var _boss: Enemy
var _hit_time: float = 0.0
var _hit_color: Color = Color.WHITE
var _damage_marks: Array[Dictionary] = []
var _banner_tween: Tween
var _subtitle_time: float = 0.0
## Radio lines waiting for the current one to finish: [speaker_key, text_key].
var _subtitle_queue: Array = []
var _cloak_tint: ColorRect


func setup(p: Player) -> void:
	player = p


func _ready() -> void:
	layer = 10
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)

	# Bottom-left: health / armor / dash
	var left: VBoxContainer = VBoxContainer.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left.offset_left = 40
	left.offset_top = -150
	left.offset_right = 420
	left.offset_bottom = -40
	left.add_theme_constant_override("separation", 6)
	root.add_child(left)
	_hp_label = _label(28)
	left.add_child(_hp_label)
	_armor_bar = _bar(Color(0.3, 0.65, 1.0), 10)
	left.add_child(_armor_bar)
	_hp_bar = _bar(Color(0.35, 1.0, 0.45), 18)
	left.add_child(_hp_bar)
	var dash_row: HBoxContainer = HBoxContainer.new()
	_dash_label = _label(16)
	_dash_label.text = tr("HUD_DASH")
	dash_row.add_child(_dash_label)
	_dash_bar = _bar(ACCENT, 6)
	_dash_bar.custom_minimum_size.x = 110
	_dash_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dash_row.add_child(_dash_bar)
	left.add_child(dash_row)
	_tactical_label = _label(18)
	left.add_child(_tactical_label)
	_ability_label = _label(18)
	left.add_child(_ability_label)
	left.offset_top = -215

	# Top-right: run money
	_money_label = _label(30, HORIZONTAL_ALIGNMENT_RIGHT)
	_money_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_money_label.offset_left = -400
	_money_label.offset_right = -40
	_money_label.offset_top = 30
	_money_label.offset_bottom = 70
	_money_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	_money_label.modulate.a = 0.0
	root.add_child(_money_label)
	RunManager.money_changed.connect(func(_m: int, _d: int) -> void: _money_time = 3.0)

	# Bottom-right: weapon / ammo
	var right: VBoxContainer = VBoxContainer.new()
	right.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	right.offset_left = -460
	right.offset_top = -150
	right.offset_right = -40
	right.offset_bottom = -40
	right.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(right)
	_reload_label = _label(20, HORIZONTAL_ALIGNMENT_RIGHT)
	_reload_label.modulate = ACCENT
	right.add_child(_reload_label)
	_weapon_label = _label(22, HORIZONTAL_ALIGNMENT_RIGHT)
	right.add_child(_weapon_label)
	_ammo_label = _label(44, HORIZONTAL_ALIGNMENT_RIGHT)
	right.add_child(_ammo_label)

	# Center: interaction prompt, banner
	_prompt = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.offset_left = -400
	_prompt.offset_right = 400
	_prompt.offset_top = 90
	_prompt.offset_bottom = 260
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.add_theme_font_size_override("font_size", 22)
	_prompt.add_theme_constant_override("outline_size", 9)
	root.add_child(_prompt)
	_banner = _label(46, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -600
	_banner.offset_right = 600
	_banner.offset_top = 170
	_banner.offset_bottom = 240
	_banner.modulate.a = 0.0
	root.add_child(_banner)

	# Invisibility tint (Flicker)
	_cloak_tint = ColorRect.new()
	_cloak_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cloak_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloak_tint.color = Color(0.3, 0.8, 1.0, 0.0)
	root.add_child(_cloak_tint)
	# Bottom center: radio subtitles
	_subtitle = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_subtitle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_subtitle.offset_left = -700
	_subtitle.offset_right = 700
	_subtitle.offset_top = -230
	_subtitle.offset_bottom = -180
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Dark box behind subtitles for readability.
	var sub_bg: StyleBoxFlat = StyleBoxFlat.new()
	sub_bg.bg_color = Color(0, 0, 0, 0.55)
	sub_bg.set_corner_radius_all(6)
	sub_bg.content_margin_left = 14
	sub_bg.content_margin_right = 14
	sub_bg.content_margin_top = 4
	sub_bg.content_margin_bottom = 4
	_subtitle.add_theme_stylebox_override("normal", sub_bg)
	_subtitle.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_apply_subtitle_size()
	Settings.graphics_changed.connect(_apply_subtitle_size)
	_subtitle.modulate = Color(0.75, 1.0, 0.8, 0.0)
	root.add_child(_subtitle)

	# Top center: boss bar
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -450
	_boss_box.offset_right = 450
	_boss_box.offset_top = 40
	_boss_box.offset_bottom = 110
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = _label(26, HORIZONTAL_ALIGNMENT_CENTER)
	_boss_box.add_child(_boss_name)
	_boss_bar = _bar(Color(1.0, 0.25, 0.1), 16)
	_boss_box.add_child(_boss_bar)

	_fps = _label(18)
	_fps.position = Vector2(12, 8)
	_fps.visible = false
	root.add_child(_fps)

	# End screen
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.offset_left = -480
	_end_panel.offset_right = 480
	_end_panel.offset_top = -170
	_end_panel.offset_bottom = 170
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.07, 0.88)
	sb.border_color = ACCENT
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(30)
	_end_panel.add_theme_stylebox_override("panel", sb)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	_end_panel.add_child(vb)
	_end_title = _label(56, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_end_title)
	_end_body = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	_end_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_end_body)
	_end_panel.visible = false
	root.add_child(_end_panel)

	EventBus.enemy_hit.connect(_on_enemy_hit)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_defeated.connect(func() -> void: _boss_box.visible = false)
	EventBus.banner.connect(show_banner)
	EventBus.subtitle.connect(show_subtitle)
	# Flashbang: white screen that fades out.
	var flash: ColorRect = ColorRect.new()
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	EventBus.flashbang.connect(func(intensity: float) -> void:
		flash.color.a = intensity * Settings.flash_intensity
		AudioManager.play(&"windup", 4.0, 0.0)
		var tw: Tween = create_tween()
		tw.tween_interval(0.4 * intensity)
		tw.tween_property(flash, "color:a", 0.0, 2.2 * intensity))


func _label(font_size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", FONT_COLOR)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(4, font_size / 6))
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _bar(color: Color, height: float) -> ProgressBar:
	var b: ProgressBar = ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, height)
	b.max_value = 1.0
	b.step = 0.0
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fill)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _process(delta: float) -> void:
	if player == null:
		return
	var h: HealthComponent = player.health
	_hp_bar.value = h.health / h.max_health
	_armor_bar.value = h.armor / maxf(1.0, h.max_armor)
	_hp_label.text = "%d  |  %d" % [ceili(h.health), ceili(h.armor)]
	_dash_bar.value = player.dash_ratio()

	var slot: WeaponInstance = player.weapons.current_slot()
	if slot != null:
		_weapon_label.text = slot.display_name()
		_weapon_label.modulate = slot.color()
		var reserve: String = tr("HUD_INFINITE") if slot.data.infinite_reserve else str(slot.reserve)
		_ammo_label.text = "%d / %s" % [slot.mag, reserve]
		_ammo_label.modulate = Color(1, 0.35, 0.25) if slot.mag <= player.weapons.magazine_size(slot) / 4 else Color.WHITE
		if player.weapons.reload_left > 0.0:
			_reload_label.text = tr("HUD_RELOADING")
		elif slot.mag == 0 and not slot.has_reserve():
			_reload_label.text = tr("HUD_NO_AMMO")
		else:
			_reload_label.text = ""

	var key: String = Settings.action_label(&"interact")
	if player.nearby_merchant != null:
		_prompt.text = tr("PROMPT_MERCHANT").format({"key": key})
		_prompt.modulate = Color(0.5, 1.0, 0.6)
	elif player.nearby_pickup != null and player.nearby_pickup.weapon != null:
		var w: WeaponInstance = player.nearby_pickup.weapon
		_prompt.text = tr("PROMPT_PICKUP").format({"key": key, "name": w.display_name()}) + "\n" + w.describe()
		_prompt.modulate = w.color().lightened(0.3)
	else:
		_prompt.text = ""

	# Money (shown briefly when it changes) and tactical equipment
	_money_time -= delta
	_money_label.text = "%s %d" % [tr("HUD_MONEY"), RunManager.money]
	_money_label.modulate.a = clampf(_money_time, 0.0, 1.0)
	if player.tactical != null:
		_tactical_label.text = "[%s] %s  ×%d" % [Settings.action_label(&"tactical"), tr(player.tactical.display_name), player.tactical_charges]
		_tactical_label.modulate = Color.WHITE if player.tactical_charges > 0 else Color(1, 1, 1, 0.4)
	if player.operator != null:
		var ready: bool = player.ability_cooldown_left <= 0.0
		var state_txt: String = tr("HUD_READY") if ready else "%d s" % ceili(player.ability_cooldown_left)
		_ability_label.text = "[%s] %s  —  %s" % [Settings.action_label(&"ability"), tr(player.operator.ability_name), state_txt]
		_ability_label.modulate = player.operator.color.lightened(0.3) if ready else Color(1, 1, 1, 0.45)
	var max_dash: int = player.max_dash_charges()
	_dash_label.text = tr("HUD_DASH") + ("  %d/%d" % [player.dash_charges, max_dash] if max_dash > 1 else "")

	if _boss != null and is_instance_valid(_boss):
		_boss_bar.value = _boss.health.ratio()

	_subtitle_time -= delta
	if _subtitle_time <= 0.0:
		if not _subtitle_queue.is_empty():
			var next: Array = _subtitle_queue.pop_front()
			_display_subtitle(next[0], next[1])
		else:
			_subtitle.modulate.a = move_toward(_subtitle.modulate.a, 0.0, delta * 2.0)
	var tint: float = 0.12 + 0.04 * sin(Time.get_ticks_msec() * 0.01) if player.is_cloaked() else 0.0
	_cloak_tint.color.a = move_toward(_cloak_tint.color.a, tint, delta * 2.0)

	_fps.visible = Debug.show_fps
	if _fps.visible:
		_fps.text = "FPS %d" % Engine.get_frames_per_second()

	_hit_time = maxf(0.0, _hit_time - delta)
	for m: Dictionary in _damage_marks:
		m["t"] = float(m["t"]) - delta
	_damage_marks = _damage_marks.filter(func(m: Dictionary) -> bool: return float(m["t"]) > 0.0)
	_overlay.queue_redraw()


func _draw_overlay() -> void:
	if player == null:
		return
	var size: Vector2 = _overlay.size
	var c: Vector2 = size * 0.5
	var wm: WeaponManager = player.weapons

	# Low health vignette
	var ratio: float = player.health.ratio()
	if ratio < 0.35 and not player.health.is_dead:
		var a: float = (0.35 - ratio) / 0.35 * (0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.008))
		var col: Color = Color(0.8, 0.0, 0.0, a)
		var t: float = 60.0
		_overlay.draw_rect(Rect2(0, 0, size.x, t), col)
		_overlay.draw_rect(Rect2(0, size.y - t, size.x, t), col)
		_overlay.draw_rect(Rect2(0, 0, t, size.y), col)
		_overlay.draw_rect(Rect2(size.x - t, 0, t, size.y), col)

	if player.health.is_dead:
		return

	# Sniper scope
	if wm.is_scoped():
		var r: float = size.y * 0.45
		var big: float = size.x
		_overlay.draw_arc(c, r + big * 0.5, 0.0, TAU, 96, Color.BLACK, big)
		_overlay.draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color(0, 0, 0, 0.9), 2.0)
		_overlay.draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), Color(0, 0, 0, 0.9), 2.0)
		_overlay.draw_circle(c, 2.5, Color(1, 0.2, 0.1))
	elif not player.is_sprinting:
		# Crosshair sized from the real spread cone
		var spread: float = wm.get_spread_deg()
		var half_fov: float = deg_to_rad(player.camera.fov * 0.5)
		var gap: float = tan(deg_to_rad(spread)) / tan(half_fov) * (size.y * 0.5) + 4.0
		var length: float = 10.0
		var alpha: float = 1.0 - wm.aim_progress * 0.6
		var cc: Color = Color(1, 1, 1, alpha)
		var shadow: Color = Color(0, 0, 0, alpha * 0.6)
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a0: Vector2 = c + dir * gap
			var a1: Vector2 = c + dir * (gap + length)
			_overlay.draw_line(a0 + Vector2(1, 1), a1 + Vector2(1, 1), shadow, 3.0)
			_overlay.draw_line(a0, a1, cc, 2.0)
		_overlay.draw_circle(c, 1.5, cc)

	# Hitmarker
	if _hit_time > 0.0:
		var hc: Color = _hit_color
		hc.a = _hit_time / 0.25
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var n: Vector2 = d.normalized()
			_overlay.draw_line(c + n * 9.0, c + n * 20.0, hc, 3.0)

	# Damage direction indicators
	for m: Dictionary in _damage_marks:
		var src: Vector3 = m["pos"]
		var local: Vector3 = player.global_basis.inverse() * (src - player.global_position)
		var ang: float = atan2(local.x, -local.z) - PI * 0.5
		var a2: float = clampf(float(m["t"]) / 1.2, 0.0, 1.0)
		_overlay.draw_arc(c, 150.0, ang - 0.3, ang + 0.3, 16, Color(1.0, 0.15, 0.05, a2 * 0.85), 10.0)


func _on_enemy_hit(is_crit: bool, killed: bool) -> void:
	_hit_time = 0.25
	if killed:
		_hit_color = Color(1.0, 0.2, 0.15)
	elif is_crit:
		_hit_color = Color(1.0, 0.85, 0.1)
	else:
		_hit_color = Color.WHITE


func _on_player_damaged(info: DamageInfo) -> void:
	var pos: Vector3 = info.position
	if info.source != null and is_instance_valid(info.source):
		pos = info.source.global_position
	_damage_marks.append({"pos": pos, "t": 1.2})


func _on_boss_spawned(boss: Node3D) -> void:
	_boss = boss as Enemy
	_boss_name.text = tr(_boss.data.display_name)
	_boss_box.visible = true


func show_banner(text: String) -> void:
	_banner.text = text
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner.modulate.a = 0.0
	_banner.scale = Vector2.ONE
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(1.4)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


func _apply_subtitle_size() -> void:
	var fs: int = [20, 25, 32][clampi(Settings.subtitle_size, 0, 2)]
	_subtitle.add_theme_font_size_override("font_size", fs)
	_subtitle.add_theme_constant_override("outline_size", maxi(4, fs / 6))


func show_subtitle(speaker_key: String, text_key: String) -> void:
	if not Settings.subtitles:
		return
	# A line is still being read: queue this one (keep the queue short).
	if _subtitle_time > 0.8:
		if _subtitle_queue.size() < 3:
			_subtitle_queue.append([speaker_key, text_key])
		return
	_display_subtitle(speaker_key, text_key)


func _display_subtitle(speaker_key: String, text_key: String) -> void:
	_subtitle.text = "[%s]  %s" % [tr(speaker_key).to_upper(), tr(text_key)]
	_subtitle.modulate.a = 1.0
	_subtitle_time = clampf(1.5 + tr(text_key).length() * 0.035, 2.5, 5.5)
	AudioManager.play(&"zap", -18.0, 0.1, &"Voice")


func show_end_screen(title: String, body: String) -> void:
	_end_title.text = title
	_end_body.text = body
	_end_panel.visible = true
	_boss_box.visible = false
	_end_panel.modulate.a = 0.0
	create_tween().tween_property(_end_panel, "modulate:a", 1.0, 0.6)
