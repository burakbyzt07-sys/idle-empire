extends RefCounted
## Urun kutuphanesi v2.2: ayni urunun cok sayida tasarimi (atlas gruplari), detay seviyeleri,
## kucuk yon sapmalari. place(): pos = tabanin ortasi. size_of(): yerlesim kutusu (en, boy, derinlik).
## detail: 2 = on sira (tam detay), 1 = orta, 0 = arka siralar (sade, dusuk poligon).

const K = preload("res://scripts/world/mesh_kit.gd")
const T = preload("res://scripts/world/tex_lib.gd")

static var _yaw := 0.0
static var _detail := 2

const STACKABLE := ["biscuit", "choco", "yogurt", "tea_box", "noodle"]


static func size_of(kind: String) -> Vector3:
	match kind:
		"can": return Vector3(0.12, 0.17, 0.12)
		"can_tall": return Vector3(0.105, 0.23, 0.105)
		"can_food": return Vector3(0.13, 0.14, 0.13)
		"bottle": return Vector3(0.115, 0.34, 0.115)
		"bottle_big": return Vector3(0.16, 0.46, 0.16)
		"oil": return Vector3(0.14, 0.38, 0.10)
		"ketchup": return Vector3(0.11, 0.22, 0.11)
		"carton": return Vector3(0.14, 0.32, 0.14)
		"juice_box": return Vector3(0.12, 0.24, 0.08)
		"yogurt": return Vector3(0.12, 0.10, 0.12)
		"butter": return Vector3(0.16, 0.06, 0.10)
		"cereal": return Vector3(0.30, 0.42, 0.10)
		"tea_box": return Vector3(0.15, 0.20, 0.08)
		"chips": return Vector3(0.30, 0.40, 0.09)
		"pasta": return Vector3(0.22, 0.34, 0.07)
		"noodle": return Vector3(0.17, 0.22, 0.05)
		"biscuit": return Vector3(0.26, 0.14, 0.08)
		"choco": return Vector3(0.30, 0.04, 0.14)
		"jar": return Vector3(0.14, 0.16, 0.14)
		"pizza": return Vector3(0.42, 0.42, 0.05)
		"icecream": return Vector3(0.21, 0.15, 0.21)
		"peas": return Vector3(0.26, 0.36, 0.06)
		"water_pack": return Vector3(0.46, 0.38, 0.30)
		"loaf": return Vector3(0.44, 0.17, 0.24)
		"baguette": return Vector3(0.64, 0.11, 0.11)
		"croissant": return Vector3(0.24, 0.13, 0.16)
		"bun": return Vector3(0.18, 0.11, 0.18)
		"apple": return Vector3(0.16, 0.15, 0.16)
		"pear": return Vector3(0.15, 0.18, 0.15)
		"orange": return Vector3(0.17, 0.17, 0.17)
		"lemon": return Vector3(0.18, 0.13, 0.14)
		"tomato": return Vector3(0.15, 0.12, 0.15)
		"pepper": return Vector3(0.11, 0.16, 0.11)
		"eggplant": return Vector3(0.13, 0.21, 0.13)
		"cucumber": return Vector3(0.32, 0.07, 0.08)
		"banana": return Vector3(0.34, 0.14, 0.20)
		"lettuce": return Vector3(0.26, 0.20, 0.26)
		"carrot": return Vector3(0.32, 0.12, 0.16)
		"watermelon": return Vector3(0.56, 0.46, 0.46)
		"potato_sack": return Vector3(0.42, 0.40, 0.42)
	return Vector3(0.12, 0.12, 0.12)


static func _x(p: Vector3) -> Transform3D:
	return Transform3D(Basis(), p)


static func _xy(p: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw), p)


static func _pick(arr: Array, v: int) -> Variant:
	return arr[absi(v) % arr.size()]


static func place(k, kind: String, p: Vector3, v: int, detail: int = 2) -> void:
	_detail = detail
	_yaw = deg_to_rad(float((absi(v) / 5) % 9 - 4) * 0.7) if detail > 0 else 0.0
	match kind:
		"can": _can(k, p, T.tile(T.G_CAN, v), 0.058, 0.17)
		"can_tall": _can(k, p, T.tile(T.G_CAN, v + 3), 0.05, 0.23)
		"can_food": _can(k, p, T.tile(T.G_CANFOOD, v), 0.062, 0.14)
		"bottle": _bottle(k, p, v, 0.34, 0.052)
		"bottle_big": _bottle(k, p, v, 0.46, 0.075)
		"oil": _oil(k, p, v)
		"ketchup": _ketchup(k, p, v)
		"carton": _carton(k, p, T.tile(T.G_CARTON, v))
		"juice_box": _juice_box(k, p, T.tile(T.G_CARTON, v + 2))
		"yogurt": _yogurt(k, p, v)
		"butter": _pbox(k, p + Vector3(0, 0.03, 0), size_of("butter"), T.tile(T.G_BUTTER, v), 0.008)
		"cereal": _pbox(k, p + Vector3(0, 0.21, 0), size_of("cereal"), T.tile(T.G_BOX, v), 0.01)
		"tea_box": _pbox(k, p + Vector3(0, 0.10, 0), size_of("tea_box"), T.tile(T.G_BOX, v + 5), 0.008)
		"chips": _bag(k, p, size_of("chips"), T.tile(T.G_BAG, v))
		"pasta": _bag(k, p, size_of("pasta"), T.tile(T.G_BAG, v + 3))
		"noodle": _bag(k, p, size_of("noodle"), T.tile(T.G_BAG, v + 6))
		"peas": _bag(k, p, size_of("peas"), T.tile(T.G_BAG, v + 1))
		"biscuit": _pbox(k, p + Vector3(0, 0.07, 0), size_of("biscuit"), T.tile(T.G_BOX, v + 2), 0.012)
		"choco":
			var rot := Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -PI * 0.5), p + Vector3(0, 0.02, 0))
			k.bbox(rot, Vector3(0.30, 0.14, 0.04), Color.WHITE, K.PACK, 0.008, T.tile(T.G_BOX, v + 7))
		"jar": _jar(k, p, v)
		"pizza": _pbox(k, p + Vector3(0, 0.21, 0), size_of("pizza"), T.tile(T.G_PIZZA, v), 0.008)
		"icecream": _icecream(k, p, v)
		"water_pack": _pbox(k, p + Vector3(0, 0.19, 0), size_of("water_pack"), T.tile(T.G_LABEL, v), 0.02)
		"loaf": _loaf(k, p, v)
		"baguette": _baguette(k, p, v)
		"croissant": _croissant(k, p)
		"bun": _bun(k, p, v)
		"apple": _apple(k, p, v)
		"pear": _pear(k, p, v)
		"orange": k.sphere(_x(p + Vector3(0, 0.083, 0)), 0.083, _pick([Color(0.98, 0.58, 0.12), Color(0.96, 0.50, 0.10), Color(0.95, 0.42, 0.28)], v), K.MATTE, 8 if detail > 0 else 6, 5 if detail > 0 else 4)
		"lemon": k.sphere(_x(p + Vector3(0, 0.065, 0)), 0.07, Color(0.98, 0.88, 0.22), K.MATTE, 8, 5, Vector3(1.25, 0.92, 0.92))
		"tomato": _tomato(k, p, v)
		"pepper": _pepper(k, p, v)
		"eggplant": _eggplant(k, p)
		"cucumber": k.frustum(Transform3D(Basis(Vector3.BACK, PI * 0.5), p + Vector3(0.0, 0.035, 0)), 0.035, 0.03, 0.30, Color(0.2, 0.50, 0.20), K.MATTE, 6, false)
		"banana": _banana(k, p)
		"lettuce": _lettuce(k, p, v)
		"carrot": _carrot(k, p)
		"watermelon": k.sphere(_x(p + Vector3(0, 0.22, 0)), 0.23, Color.WHITE, K.PACK, 10, 6, Vector3(1.2, 0.96, 0.96), T.T_MELON)
		"potato_sack": _sack(k, p)


# ---------------------------------------------------------------- Ambalaj

static func _pbox(k, center: Vector3, size: Vector3, tile: int, bevel: float) -> void:
	if _detail >= 1:
		k.bbox(_xy(center), size, Color.WHITE, K.PACK, bevel, tile)
	else:
		k.box(_xy(center), size, Color.WHITE, K.PACK, false, true, tile)


static func _bag(k, p: Vector3, sz: Vector3, tile: int) -> void:
	_pbox(k, p + Vector3(0, sz.y * 0.5, 0), sz, tile, minf(0.03, sz.z * 0.4))
	if _detail >= 2:
		var seal := T.tile_color(tile).darkened(0.25)
		k.box(_xy(p + Vector3(0, sz.y - 0.008, 0)), Vector3(sz.x * 0.97, 0.02, sz.z * 0.8), seal, K.PLASTIC, false)
		k.box(_xy(p + Vector3(0, 0.008, 0)), Vector3(sz.x * 0.97, 0.02, sz.z * 0.8), seal, K.PLASTIC, false)


static func _can(k, p: Vector3, tile: int, r: float, h: float) -> void:
	var segs := 8 if _detail > 0 else 6
	var prof := PackedVector2Array([Vector2(r * 0.84, 0.0), Vector2(r, 0.012), Vector2(r, h - 0.012), Vector2(r * 0.84, h)])
	k.lathe(_x(p), prof, Color.WHITE, K.PACK, segs, tile)
	if _detail >= 1:
		k.cylp(p + Vector3(0, h + 0.003, 0), r * 0.74, 0.006, Color(0.86, 0.88, 0.9), K.METAL, segs)
	if _detail >= 2:
		k.box(Transform3D(Basis(Vector3.UP, _yaw), p + Vector3(0, h + 0.008, 0)), Vector3(r * 0.5, 0.004, r * 0.22), Color(0.95, 0.95, 0.97), K.METAL, false)


static func _bottle(k, p: Vector3, v: int, h: float, r: float) -> void:
	var tile := T.tile(T.G_LABEL, v)
	var base := T.tile_color(tile)
	var clear := absi(v) % 3 == 0
	var body := base.lerp(Color.WHITE, 0.6) if clear else base.darkened(0.25)
	var cap := Color.from_hsv(fposmod(base.h + 0.5, 1.0), 0.7, 0.9)
	var s := h / 0.34
	var segs := 8 if _detail > 0 else 6
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(r * 0.78, 0.0), Vector2(r, 0.02 * s), Vector2(r, 0.2 * s), Vector2(r * 0.76, 0.26 * s), Vector2(r * 0.5, 0.3 * s), Vector2(r * 0.5, h - 0.02)])
	k.lathe(_x(p), prof, body, K.PLASTIC, segs)
	k.lathe(_x(p), PackedVector2Array([Vector2(r * 1.03, 0.07 * s), Vector2(r * 1.03, 0.19 * s)]), Color.WHITE, K.PACK, segs, tile)
	k.cylp(p + Vector3(0, h - 0.012, 0), r * 0.56, 0.03, cap, K.PLASTIC, segs)
	if _detail >= 2:
		k.cylp(p + Vector3(0, h - 0.034, 0), r * 0.62, 0.006, Color(0.95, 0.95, 0.95), K.PLASTIC, segs)


static func _oil(k, p: Vector3, v: int) -> void:
	var tile := T.tile(T.G_LABEL, v + 4)
	k.bbox(_xy(p + Vector3(0, 0.15, 0)), Vector3(0.14, 0.30, 0.10), Color(0.93, 0.76, 0.2), K.PLASTIC, 0.03)
	k.panel(Transform3D(Basis(Vector3.UP, _yaw), p + Vector3(0, 0.15, 0.052)), Vector2(0.125, 0.2), Color.WHITE, K.PACK, tile)
	k.cylp(p + Vector3(0, 0.33, 0), 0.03, 0.08, Color(0.93, 0.76, 0.2), K.PLASTIC, 6)
	k.cylp(p + Vector3(0, 0.375, 0), 0.034, 0.03, Color(0.2, 0.6, 0.25), K.PLASTIC, 6)


static func _ketchup(k, p: Vector3, v: int) -> void:
	var col := Color(0.85, 0.15, 0.12) if absi(v) % 2 == 0 else Color(0.95, 0.75, 0.2)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.055, 0.02), Vector2(0.055, 0.14), Vector2(0.03, 0.19)])
	k.lathe(_x(p), prof, col, K.PLASTIC, 8)
	k.lathe(_x(p), PackedVector2Array([Vector2(0.0565, 0.05), Vector2(0.0565, 0.12)]), Color.WHITE, K.PACK, 8, T.tile(T.G_LABEL, v))
	k.cylp(p + Vector3(0, 0.205, 0), 0.032, 0.03, Color(0.96, 0.96, 0.94), K.PLASTIC, 6)


static func _carton(k, p: Vector3, tile: int) -> void:
	k.box(_x(p + Vector3(0, 0.12, 0)), Vector3(0.14, 0.24, 0.14), Color.WHITE, K.PACK, true, true, tile)
	for sgn in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, deg_to_rad(45.0 * sgn))
		k.box(Transform3D(b, p + Vector3(0.035 * sgn * -1.0, 0.275, 0)), Vector3(0.1, 0.01, 0.14), Color.WHITE, K.PACK, false, true, tile)
	k.box(_x(p + Vector3(0, 0.312, 0)), Vector3(0.012, 0.022, 0.14), T.tile_color(tile).lightened(0.3), K.PLASTIC)
	if _detail >= 2:
		k.cylp(p + Vector3(0.03, 0.3, 0.0), 0.017, 0.02, T.tile_color(tile).darkened(0.1), K.PLASTIC, 6)


static func _juice_box(k, p: Vector3, tile: int) -> void:
	_pbox(k, p + Vector3(0, 0.12, 0), size_of("juice_box"), tile, 0.012)
	if _detail >= 2:
		k.box(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18)), p + Vector3(0.025, 0.28, 0.0)), Vector3(0.008, 0.1, 0.008), Color(0.95, 0.2, 0.25), K.PLASTIC, false)


static func _yogurt(k, p: Vector3, v: int) -> void:
	var tile := T.tile(T.G_CARTON, v + 1)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.056, 0.1)])
	k.lathe(_x(p), prof, Color.WHITE, K.PACK, 8 if _detail > 0 else 6, tile)
	k.cylp(p + Vector3(0, 0.103, 0), 0.057, 0.008, Color(0.92, 0.93, 0.96), K.METAL, 8 if _detail > 0 else 6)


static func _jar(k, p: Vector3, v: int) -> void:
	var tile := T.tile(T.G_LABEL, v + 2)
	var jam := T.tile_color(tile).darkened(0.35)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.058, 0.0), Vector2(0.065, 0.012), Vector2(0.065, 0.12), Vector2(0.055, 0.135)])
	k.lathe(_x(p), prof, jam, K.PLASTIC, 8)
	k.lathe(_x(p), PackedVector2Array([Vector2(0.0665, 0.04), Vector2(0.0665, 0.1)]), Color.WHITE, K.PACK, 8, tile)
	k.cylp(p + Vector3(0, 0.15, 0), 0.058, 0.03, _pick([Color(0.82, 0.74, 0.3), Color(0.8, 0.2, 0.2), Color(0.9, 0.9, 0.9)], v), K.METAL, 8)


static func _icecream(k, p: Vector3, v: int) -> void:
	var tile := T.tile(T.G_ICE, v)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.0), Vector2(0.1, 0.14)])
	k.lathe(_x(p), prof, Color.WHITE, K.PACK, 10 if _detail > 0 else 7, tile)
	k.cylp(p + Vector3(0, 0.147, 0), 0.103, 0.014, Color(0.95, 0.75, 0.8), K.PLASTIC, 10 if _detail > 0 else 7)


# ---------------------------------------------------------------- Firin

static func _loaf(k, p: Vector3, v: int) -> void:
	var col: Color = _pick([Color(0.80, 0.52, 0.24), Color(0.72, 0.45, 0.20), Color(0.86, 0.60, 0.30)], v)
	k.sphere(_xy(p + Vector3(0, 0.07, 0)), 1.0, col, K.MATTE, 10, 5, Vector3(0.22, 0.095, 0.12))
	if _detail >= 1:
		for i in 3:
			k.box(Transform3D(Basis(Vector3.UP, deg_to_rad(28.0)), p + Vector3(-0.09 + 0.09 * float(i), 0.16, 0)), Vector3(0.035, 0.008, 0.085), col.lightened(0.28), K.MATTE, false)


static func _baguette(k, p: Vector3, v: int) -> void:
	var col: Color = _pick([Color(0.78, 0.5, 0.22), Color(0.70, 0.44, 0.18)], v)
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.04), Vector2(0.052, 0.12), Vector2(0.052, 0.5), Vector2(0.035, 0.58), Vector2(0.0, 0.62)])
	k.lathe(Transform3D(Basis(Vector3.BACK, PI * 0.5), p + Vector3(0.31, 0.055, 0)), prof, col, K.MATTE, 8 if _detail > 0 else 6)
	if _detail >= 1:
		for i in 3:
			k.box(Transform3D(Basis(Vector3.UP, deg_to_rad(35.0)), p + Vector3(-0.15 + 0.15 * float(i), 0.108, 0)), Vector3(0.05, 0.008, 0.045), col.lightened(0.28), K.MATTE, false)


static func _croissant(k, p: Vector3) -> void:
	var rs := [0.035, 0.055, 0.065, 0.055, 0.035]
	for i in 5:
		var a := deg_to_rad(-50.0 + 25.0 * float(i))
		var c := p + Vector3(0.095 * sin(a), float(rs[i]) * 0.9, 0.05 * (1.0 - cos(a)) * 2.0 - 0.02)
		k.sphere(_x(c), float(rs[i]), Color(0.88, 0.60, 0.26), K.MATTE, 7, 4, Vector3(1.0, 0.9, 1.0))


static func _bun(k, p: Vector3, v: int) -> void:
	var col: Color = _pick([Color(0.85, 0.58, 0.26), Color(0.78, 0.5, 0.22)], v)
	k.sphere(_x(p + Vector3(0, 0.05, 0)), 1.0, col, K.MATTE, 9, 5, Vector3(0.085, 0.06, 0.085))
	if _detail >= 1:
		for i in 4:
			k.spherep(p + Vector3(-0.03 + 0.02 * float(i % 2) * 2.0, 0.105, -0.025 + 0.05 * float(i / 2)), 0.008, Color(0.98, 0.92, 0.7), K.MATTE, 4, 3)


# ---------------------------------------------------------------- Meyve / sebze

static func _apple(k, p: Vector3, v: int) -> void:
	var c: Color = _pick([Color(0.82, 0.12, 0.10), Color(0.55, 0.75, 0.2), Color(0.95, 0.78, 0.2), Color(0.66, 0.10, 0.14)], v)
	k.sphere(_x(p + Vector3(0, 0.07, 0)), 0.075, c, K.MATTE, 8 if _detail > 0 else 6, 5 if _detail > 0 else 4, Vector3(1.0, 0.93, 1.0))
	k.cylp(p + Vector3(0, 0.15, 0), 0.006, 0.03, Color(0.4, 0.26, 0.12), K.MATTE, 4)


static func _pear(k, p: Vector3, v: int) -> void:
	var c: Color = _pick([Color(0.72, 0.80, 0.30), Color(0.85, 0.75, 0.28)], v)
	k.sphere(_x(p + Vector3(0, 0.06, 0)), 0.068, c, K.MATTE, 7, 4)
	k.sphere(_x(p + Vector3(0, 0.135, 0)), 0.045, c, K.MATTE, 7, 4)
	k.cylp(p + Vector3(0, 0.18, 0), 0.005, 0.025, Color(0.4, 0.28, 0.14), K.MATTE, 4)


static func _tomato(k, p: Vector3, v: int) -> void:
	var c: Color = _pick([Color(0.88, 0.16, 0.12), Color(0.92, 0.28, 0.14)], v)
	k.sphere(_x(p + Vector3(0, 0.055, 0)), 0.07, c, K.MATTE, 8 if _detail > 0 else 6, 5 if _detail > 0 else 4, Vector3(1.0, 0.82, 1.0))
	k.sphere(_x(p + Vector3(0, 0.113, 0)), 0.03, Color(0.25, 0.55, 0.2), K.MATTE, 5, 3, Vector3(1.0, 0.4, 1.0))


static func _pepper(k, p: Vector3, v: int) -> void:
	var c: Color = _pick([Color(0.25, 0.62, 0.2), Color(0.85, 0.2, 0.15), Color(0.95, 0.75, 0.15)], v)
	k.sphere(_x(p + Vector3(0, 0.075, 0)), 0.05, c, K.PLASTIC, 7, 4, Vector3(1.0, 1.55, 1.0))
	k.cylp(p + Vector3(0, 0.16, 0), 0.01, 0.025, Color(0.2, 0.5, 0.2), K.MATTE, 4)


static func _eggplant(k, p: Vector3) -> void:
	k.sphere(_x(p + Vector3(0, 0.095, 0)), 0.06, Color(0.32, 0.14, 0.42), K.PLASTIC, 7, 5, Vector3(1.0, 1.65, 1.0))
	k.sphere(_x(p + Vector3(0, 0.2, 0)), 0.035, Color(0.25, 0.5, 0.2), K.MATTE, 5, 3, Vector3(1.0, 0.5, 1.0))


static func _banana(k, p: Vector3) -> void:
	for b in 3:
		var z := -0.06 + 0.06 * float(b)
		for i in 5:
			var t := float(i) / 4.0
			var c := p + Vector3(-0.14 + 0.28 * t, 0.034 + 0.06 * sin(PI * t) + 0.012 * float(b), z)
			var col := Color(0.96, 0.82, 0.18) if i > 0 and i < 4 else Color(0.45, 0.35, 0.15)
			k.sphere(_x(c), 0.03, col, K.MATTE, 6, 4, Vector3(1.5, 1.0, 1.0))


static func _lettuce(k, p: Vector3, v: int) -> void:
	var c: Color = _pick([Color(0.40, 0.72, 0.28), Color(0.55, 0.78, 0.30), Color(0.35, 0.58, 0.22), Color(0.62, 0.22, 0.3)], v)
	k.sphere(_x(p + Vector3(0, 0.09, 0)), 0.12, c, K.MATTE, 8, 5, Vector3(1.0, 0.8, 1.0))
	k.sphere(_x(p + Vector3(0.03, 0.15, 0.02)), 0.075, c.lightened(0.15), K.MATTE, 7, 4)


static func _carrot(k, p: Vector3) -> void:
	for i in 4:
		var row := i % 2
		var col := i / 2
		var c := p + Vector3(0.0, 0.035 + 0.07 * float(row), -0.04 + 0.08 * float(col))
		k.frustum(Transform3D(Basis(Vector3.BACK, PI * 0.5), c), 0.034, 0.008, 0.28, Color(0.95, 0.5, 0.1), K.MATTE, 6, false)
		k.spherep(c + Vector3(-0.15, 0, 0), 0.03, Color(0.3, 0.62, 0.25), K.MATTE, 5, 3)


static func _sack(k, p: Vector3) -> void:
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.2, 0.1), Vector2(0.19, 0.28), Vector2(0.15, 0.36), Vector2(0.17, 0.4)])
	k.lathe(_x(p), prof, Color.WHITE, K.PACK, 9, T.T_SACK)
	for i in 3:
		k.sphere(_x(p + Vector3(-0.07 + 0.07 * float(i), 0.4, 0.02 * float(i % 2))), 0.05, Color(0.72, 0.55, 0.32), K.MATTE, 5, 3, Vector3(1.2, 0.8, 1.0))
