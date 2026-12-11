extends Control
## Modern alt gezinme: yuzen cam cubuk, secili sekme ikon+yazi hapina genisler (animasyonlu), rozetler.

const UIIcons = preload("res://scripts/ui/ui_icons.gd")
const UIStyle = preload("res://scripts/ui/ui_style.gd")

signal selected(index: int)

const ITEMS := [["market", "Market"], ["upgrade", "Yükseltme"], ["business", "İşletme"], ["quest", "Görevler"]]
const ACTIVE_W := 236.0

var current := 0
var badges: Dictionary = {}
var _w: Array = [ACTIVE_W, 100.0, 100.0, 100.0]
var _press := -1
var _sb := StyleBoxFlat.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sb.anti_aliasing = true


func set_current(i: int) -> void:
	current = i
	queue_redraw()


func _targets() -> Array:
	var avail := size.x - 24.0
	var other := (avail - ACTIVE_W) / 3.0
	var t: Array = []
	for i in 4:
		t.append(ACTIVE_W if i == current else other)
	return t


func _process(delta: float) -> void:
	var t := _targets()
	var changed := false
	for i in 4:
		if absf(float(_w[i]) - float(t[i])) > 0.4:
			_w[i] = lerpf(float(_w[i]), float(t[i]), 1.0 - exp(-14.0 * delta))
			changed = true
	if changed:
		queue_redraw()


func _index_at(x: float) -> int:
	var cx := 12.0
	for i in 4:
		if x >= cx and x < cx + float(_w[i]):
			return i
		cx += float(_w[i])
	return clampi(int(x / (size.x / 4.0)), 0, 3)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var idx := _index_at(event.position.x)
		if event.pressed:
			_press = idx
			queue_redraw()
		else:
			var was := _press
			_press = -1
			queue_redraw()
			if was == idx:
				GameState.vibrate(10)
				selected.emit(idx)


func _draw() -> void:
	_sb.bg_color = UIStyle.GLASS
	_sb.set_corner_radius_all(int(size.y * 0.5))
	_sb.border_color = UIStyle.EDGE
	_sb.set_border_width_all(2)
	_sb.shadow_color = Color(0, 0, 0, 0.4)
	_sb.shadow_size = 14
	_sb.shadow_offset = Vector2(0, 6)
	draw_style_box(_sb, Rect2(Vector2.ZERO, size))
	var f := ThemeDB.fallback_font
	var cx := 12.0
	for i in 4:
		var w: float = _w[i]
		var active := i == current
		var cell := Rect2(Vector2(cx, 10.0), Vector2(w, size.y - 20.0))
		var col := UIStyle.TEXT_DIM
		if active:
			_sb.bg_color = UIStyle.ACCENT
			_sb.set_corner_radius_all(int(cell.size.y * 0.5))
			_sb.shadow_size = 0
			_sb.border_color = Color(1, 1, 1, 0.25)
			draw_style_box(_sb, cell)
			col = Color.WHITE
		elif _press == i:
			col = Color.WHITE
		var isz := 40.0
		var icon_x := cell.position.x + 22.0 if active else cell.position.x + cell.size.x * 0.5 - isz * 0.5
		var icon_rect := Rect2(Vector2(icon_x, cell.position.y + (cell.size.y - isz) * 0.5), Vector2(isz, isz))
		UIIcons.draw(self, ITEMS[i][0], icon_rect, col)
		if active:
			var alpha := clampf((w - 150.0) / 70.0, 0.0, 1.0)
			draw_string(f, Vector2(icon_x + isz + 10.0, cell.position.y + cell.size.y * 0.5 + 8.0), ITEMS[i][1], HORIZONTAL_ALIGNMENT_LEFT, w - isz - 40.0, 23, Color(1, 1, 1, alpha))
		var b := int(badges.get(i, 0))
		if b > 0 and not active:
			var bp := Vector2(icon_rect.end.x + 2.0, icon_rect.position.y + 2.0)
			draw_circle(bp, 10.0, Color(0.96, 0.28, 0.32))
			draw_circle(bp, 10.0, Color(1, 1, 1, 0.0))
			if b > 1:
				draw_string(f, bp + Vector2(-20, 6), str(b), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color.WHITE)
		cx += w
