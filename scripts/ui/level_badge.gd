extends Control
## Seviye rozeti: XP ilerleme halkasi + seviye numarasi.

var level := 1
var progress := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_values(l: int, p: float) -> void:
	if l != level or absf(p - progress) > 0.002:
		level = l
		progress = p
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 8.0
	draw_circle(c, r + 6.0, Color(0.04, 0.09, 0.11, 0.92))
	draw_circle(c, r - 2.0, Color(0.12, 0.24, 0.29))
	draw_arc(c, r, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 8.0, true)
	if progress > 0.001:
		draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(progress, 0.0, 1.0), 48, Color(0.35, 0.90, 0.85), 8.0, true)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(0, c.y - 12.0), "SV", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.62, 0.76, 0.78))
	draw_string(f, Vector2(0, c.y + 22.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, size.x, 36, Color.WHITE)
