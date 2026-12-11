extends Control
## Cizilen ikon gosterici. clickable=true ise pressed sinyali verir.

const UIIcons = preload("res://scripts/ui/ui_icons.gd")

signal pressed

var kind := "coin"
var color := Color.WHITE
var inset := 0.0
var clickable := false
var _down := false


func setup(p_kind: String, p_color: Color, p_size: float, p_clickable: bool = false) -> void:
	kind = p_kind
	color = p_color
	clickable = p_clickable
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_STOP if clickable else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var c := color if not _down else color.darkened(0.25)
	UIIcons.draw(self, kind, Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0), c)


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			queue_redraw()
		else:
			var inside := Rect2(Vector2.ZERO, size).has_point(event.position)
			_down = false
			queue_redraw()
			if inside:
				pressed.emit()
