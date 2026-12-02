class_name UiStyle
## Shared look for menus (Valorant/Overwatch-like: dark panels, bright accents).

const ACCENT: Color = Color(1.0, 0.55, 0.15)
const PANEL_BG: Color = Color(0.06, 0.06, 0.08, 0.94)


static func panel(border: Color = ACCENT, width: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(22)
	return sb


static func label(text: String, size: int, color: Color = Color.WHITE, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", maxi(3, size / 7))
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, size: int = 22) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", size)
	var normal: StyleBoxFlat = panel(Color(1, 1, 1, 0.25), 2)
	normal.set_content_margin_all(10)
	var hover: StyleBoxFlat = panel(ACCENT, 2)
	hover.set_content_margin_all(10)
	hover.bg_color = Color(0.16, 0.11, 0.07, 0.95)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("pressed", hover)
	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.05, 0.05, 0.05, 0.8)
	b.add_theme_stylebox_override("disabled", disabled)
	return b


## Full-screen dim layer that blocks the game while a menu is open.
static func dim_layer(parent: CanvasLayer) -> ColorRect:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dim)
	return dim
