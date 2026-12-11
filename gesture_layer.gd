extends Control
## Kamera jestleri: tek parmak surukle (kaydir), iki parmak sikistir (zoom),
## masaustunde tekerlek, kisa dokunus = tap. Arayuzun ARKASINDA durur.

signal panned(delta: Vector2)
signal zoomed(factor: float)
signal tapped(pos: Vector2)

var _touches: Dictionary = {}
var _pinch_dist := 0.0
var _pressing := false
var _press_pos := Vector2.ZERO
var _moved := 0.0
var _press_ms := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() == 2:
			var pts := _touches.values()
			_pinch_dist = (pts[0] as Vector2).distance_to(pts[1])
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.size() == 2:
			var pts2 := _touches.values()
			var d := (pts2[0] as Vector2).distance_to(pts2[1])
			if _pinch_dist > 8.0 and d > 8.0:
				zoomed.emit(_pinch_dist / d)
			_pinch_dist = d
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoomed.emit(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoomed.emit(1.1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressing = true
				_press_pos = event.position
				_moved = 0.0
				_press_ms = Time.get_ticks_msec()
			else:
				if _pressing and _moved < 16.0 and Time.get_ticks_msec() - _press_ms < 450 and _touches.size() < 2:
					tapped.emit(event.position)
				_pressing = false
	elif event is InputEventMouseMotion:
		if _pressing and _touches.size() < 2:
			_moved += event.relative.length()
			if _moved > 16.0:
				panned.emit(event.relative)
