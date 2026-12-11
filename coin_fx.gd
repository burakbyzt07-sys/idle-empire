extends Control
## Para kazanma animasyonlari: ucan coinler, yuzen yazilar, kivilcim patlamalari.

signal coin_arrived

class Coin:
	var p0 := Vector2.ZERO
	var p1 := Vector2.ZERO
	var ctrl := Vector2.ZERO
	var t := 0.0
	var delay := 0.0
	var dur := 0.7

class Spark:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var life := 0.0
	var color := Color.WHITE

class FloatT:
	var pos := Vector2.ZERO
	var text := ""
	var age := 0.0
	var color := Color.WHITE
	var size := 30

var _coins: Array = []
var _sparks: Array = []
var _floats: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func spawn_coins(from: Vector2, to: Vector2, n: int) -> void:
	for i in n:
		var c := Coin.new()
		c.p0 = from + Vector2(randf_range(-14, 14), randf_range(-8, 8))
		c.p1 = to
		c.ctrl = (c.p0 + to) * 0.5 + Vector2(randf_range(-120, 120), -140.0)
		c.delay = 0.07 * float(i)
		c.dur = randf_range(0.55, 0.8)
		_coins.append(c)


func burst(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var s := Spark.new()
		s.pos = pos
		var a := randf() * TAU
		s.vel = Vector2(cos(a), sin(a)) * randf_range(120.0, 340.0)
		s.life = randf_range(0.45, 0.85)
		s.color = col.lerp(Color.WHITE, randf() * 0.5)
		_sparks.append(s)


func float_text(pos: Vector2, text: String, col: Color, font_size: int = 30) -> void:
	var f := FloatT.new()
	f.pos = pos
	f.text = text
	f.color = col
	f.size = font_size
	_floats.append(f)


func _process(delta: float) -> void:
	if _coins.is_empty() and _sparks.is_empty() and _floats.is_empty():
		return
	for c in _coins:
		c.delay -= delta
		if c.delay <= 0.0:
			c.t += delta / c.dur
	var arrived := _coins.filter(func(c): return c.t >= 1.0)
	_coins = _coins.filter(func(c): return c.t < 1.0)
	if arrived.size() > 0:
		coin_arrived.emit()
	for s in _sparks:
		s.life -= delta
		s.vel *= 1.0 - 3.0 * delta
		s.vel.y += 380.0 * delta
		s.pos += s.vel * delta
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	for f in _floats:
		f.age += delta
		f.pos.y -= 80.0 * delta
	_floats = _floats.filter(func(f): return f.age < 1.0)
	queue_redraw()


func _draw() -> void:
	for c in _coins:
		if c.delay > 0.0:
			continue
		var t: float = c.t * c.t * (3.0 - 2.0 * c.t)
		var a: Vector2 = c.p0.lerp(c.ctrl, t)
		var b: Vector2 = c.ctrl.lerp(c.p1, t)
		var p: Vector2 = a.lerp(b, t)
		var r := lerpf(16.0, 10.0, t)
		draw_circle(p, r + 2.0, Color(0.55, 0.38, 0.05))
		draw_circle(p, r, Color(1.0, 0.8, 0.25))
		draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.3, Color(1, 1, 0.8, 0.8))
	for s in _sparks:
		var al := clampf(s.life * 2.0, 0.0, 1.0)
		draw_circle(s.pos, 5.0 * al + 1.0, Color(s.color.r, s.color.g, s.color.b, al))
	var font := ThemeDB.fallback_font
	for f in _floats:
		var al2 := clampf(1.0 - f.age, 0.0, 1.0)
		var p2: Vector2 = f.pos + Vector2(-120, 0)
		draw_string_outline(font, p2, f.text, HORIZONTAL_ALIGNMENT_CENTER, 240, f.size, 7, Color(0.08, 0.1, 0.16, al2))
		draw_string(font, p2, f.text, HORIZONTAL_ALIGNMENT_CENTER, 240, f.size, Color(f.color.r, f.color.g, f.color.b, al2))
