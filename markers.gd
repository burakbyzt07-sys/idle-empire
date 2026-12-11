extends Control
## Henuz acilmamis reyon/isletmeler icin ekran-uzayi etiketleri (okunakli, ust uste binmeyen).
## Tiklanabilir: main.gd hit_test() ile yakalar. 3D sahnede kucuk yazi gerekmez.

const UIIcons = preload("res://scripts/ui/ui_icons.gd")
const UIStyle = preload("res://scripts/ui/ui_style.gd")

var world = null
var clip_bottom := 100000.0

var _markers: Array = []
var _hits: Array = []
var _timer := 0.0
var _t := 0.0
var _sb := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sb.anti_aliasing = true


func _process(delta: float) -> void:
	if world == null:
		return
	_t += delta
	_timer += delta
	if _timer >= 0.3:
		_timer = 0.0
		_markers = world.get_markers()
	queue_redraw()


func hit_test(pos: Vector2) -> Dictionary:
	for h in _hits:
		if (h["rect"] as Rect2).grow(8.0).has_point(pos):
			return h["data"]
	return {}


func _draw() -> void:
	_hits.clear()
	if world == null:
		return
	var f := ThemeDB.fallback_font
	for m in _markers:
		var sp: Vector2 = world.world_to_screen(m["pos"])
		if sp.x < -400.0 or sp.y > clip_bottom or sp.y < 80.0:
			continue
		var locked: bool = m["locked"]
		var text := ("Sv.%d" % int(m["req"])) if locked else ("$" + GameConfig.format_number(m["cost"]))
		var afford := (not locked) and GameState.can_afford(float(m["cost"]))
		var w := 70.0 + float(text.length()) * 13.0
		var pulse := 1.0 + (0.05 * sin(_t * 5.0) if afford else 0.0)
		var rect := Rect2(sp - Vector2(w * 0.5, 62.0) * pulse, Vector2(w, 50.0) * pulse)
		var bg := Color(0.07, 0.13, 0.16, 0.94)
		var fg := UIStyle.TEXT_DIM
		var icon := "lock"
		if afford:
			bg = UIStyle.GREEN
			fg = Color.WHITE
			icon = "plus"
		elif not locked:
			bg = Color(0.30, 0.24, 0.10, 0.94)
			fg = UIStyle.GOLD
			icon = "coin"
		_sb.bg_color = bg
		_sb.set_corner_radius_all(25)
		_sb.shadow_color = Color(0, 0, 0, 0.35)
		_sb.shadow_size = 6
		_sb.shadow_offset = Vector2(0, 3)
		_sb.border_color = Color(1, 1, 1, 0.22)
		_sb.set_border_width_all(2)
		draw_style_box(_sb, rect)
		draw_colored_polygon(PackedVector2Array([sp + Vector2(-9, -12), sp + Vector2(9, -12), sp + Vector2(0, -2)]), bg)
		UIIcons.draw(self, icon, Rect2(rect.position + Vector2(10, 8) * pulse, Vector2(34, 34)), fg)
		draw_string(f, Vector2(rect.position.x + 46.0, rect.position.y + 34.0 * pulse), text, HORIZONTAL_ALIGNMENT_LEFT, w - 50.0, 24, fg)
		_hits.append({"rect": rect, "data": m})
