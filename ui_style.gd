extends RefCounted
## Renk paleti ve StyleBox / Label / Button yardimcilari.

const BG := Color(0.055, 0.115, 0.145)
const PANEL := Color(0.095, 0.185, 0.225)
const PANEL_LIGHT := Color(0.145, 0.265, 0.315)
const GLASS := Color(0.065, 0.13, 0.165, 0.93)
const EDGE := Color(1, 1, 1, 0.11)
const TEXT := Color(0.94, 0.97, 0.97)
const TEXT_DIM := Color(0.62, 0.76, 0.78)
const GREEN := Color(0.22, 0.76, 0.48)
const GREEN_DARK := Color(0.13, 0.54, 0.33)
const GOLD := Color(1.0, 0.80, 0.30)
const GOLD_DARK := Color(0.38, 0.31, 0.14)
const DISABLED := Color(0.19, 0.29, 0.33)
const ACCENT := Color(0.16, 0.70, 0.72)


static func box(color: Color, radius: int = 16, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


static func style_button(btn: Button, normal: Color, pressed: Color, disabled: Color, font_color: Color = TEXT, radius: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", box(normal, radius, 8))
	btn.add_theme_stylebox_override("hover", box(normal, radius, 8))
	btn.add_theme_stylebox_override("pressed", box(pressed, radius, 8))
	btn.add_theme_stylebox_override("disabled", box(disabled, radius, 8))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		btn.add_theme_color_override(c, font_color)


static func make_label(text: String, font_size: int, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l


static func box_top(color: Color, radius: int = 28, margin: int = 0) -> StyleBoxFlat:
	var sb := box(color, 0, margin)
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 12
	return sb


static func box_shadow(color: Color, radius: int = 20, margin: int = 0) -> StyleBoxFlat:
	var sb := box(color, radius, margin)
	sb.shadow_color = Color(0, 0, 0, 0.30)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


## Cam efektli kart: yari saydam koyu zemin + ince acik kenar + golge.
static func box_glass(radius: int = 24, margin: int = 0) -> StyleBoxFlat:
	var sb := box(GLASS, radius, margin)
	sb.border_color = EDGE
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return sb
