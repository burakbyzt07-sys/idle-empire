extends RefCounted
## Market objeleri v2.1: gercekci reyonlar, kasa, dukkanlar ve ic mekan.
## Yerel eksen: reyon merkezi zeminde; on yuz +Z; genislik 3.6, derinlik ~1.2.
## Urunler izgara yerlesimiyle konur (urunler birbirine girmez).

const K = preload("res://scripts/world/mesh_kit.gd")
const P = preload("res://scripts/world/products.gd")

const CREAM := Color(0.97, 0.94, 0.88)
const TEAL := Color(0.16, 0.45, 0.50)
const STEEL := Color(0.80, 0.82, 0.85)
const CHAR := Color(0.18, 0.20, 0.24)
const WHITE := Color(0.96, 0.97, 0.98)
const WARM := Color(1.0, 0.93, 0.78)


static func tf(pos: Vector3, yaw_deg: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos)


static func tfr(pos: Vector3, rx: float, ry: float, rz: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(rx), deg_to_rad(ry), deg_to_rad(rz))), pos)


static func shadow(k, w: float, d: float, alpha: float = 0.38, pos: Vector3 = Vector3(0, 0.02, 0.1)) -> void:
	k.quad_flat(pos, Vector2(w, d), Color(0, 0, 0, alpha), K.SHADOW)


static func _rng(id: String, extra: int = 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(id) + extra
	return r


# ================================================================ Yerlesim yardimcilari

## Bir raf tahtasi boyunca urun dizer. Doluluk soldan saga stok miktarini belirler.
## Ayni cesit 2-4'lu gruplar halinde, her grupta farkli tasarim; arka siralar daha sade modellenir.
static func _stock(k, rng: RandomNumberGenerator, kinds: Array, x0: float, x1: float, y: float, z: float, fill: float, rows: int = 3, group: int = 4, max_h: float = 0.44) -> void:
	var limit := x0 + (x1 - x0) * clampf(fill, 0.55, 1.0)
	var x := x0
	var kind: String = kinds[rng.randi() % kinds.size()]
	var v := rng.randi()
	var n := 0
	var gsize := 2 + rng.randi() % maxi(group - 1, 1)
	while true:
		var sz := P.size_of(kind)
		if x + sz.x > limit:
			break
		var stack := 1
		if P.STACKABLE.has(kind) and sz.y * 2.0 <= max_h and rng.randf() < 0.5:
			stack = 2
		for r in rows:
			var zr := z - float(r) * (sz.z + 0.018)
			for st in stack:
				P.place(k, kind, Vector3(x + sz.x * 0.5, y + float(st) * sz.y, zr), v, 2 - mini(r, 2))
		x += sz.x + 0.02
		n += 1
		if n >= gsize:
			n = 0
			kind = kinds[rng.randi() % kinds.size()]
			v = rng.randi()
			gsize = 2 + rng.randi() % maxi(group - 1, 1)


## Kasa/sepet icine kare izgarada meyve-sebze doldurur (ikinci kat yuvalanir).
static func _pile(k, rng: RandomNumberGenerator, kind: String, c: Vector3, w: float, d: float, fill: float, layers: int = 2) -> void:
	var sz := P.size_of(kind)
	var nx := maxi(1, int(w / (sz.x * 1.03)))
	var nz := maxi(1, int(d / (sz.z * 1.03)))
	var total := nx * nz
	var count := maxi(1, int(ceil(fill * float(total))))
	var placed := 0
	var v := rng.randi()
	for layer in layers:
		if layer == 1 and fill < 0.55:
			break
		var off := 0.0 if layer == 0 else sz.x * 0.5
		for iz in nz:
			for ix in nx:
				if layer == 0 and placed >= count:
					return
				var px := c.x - w * 0.5 + sz.x * 0.5 + float(ix) * sz.x * 1.03 + off
				if px + sz.x * 0.5 > c.x + w * 0.5 + 0.001:
					continue
				var pz := c.z - d * 0.5 + sz.z * 0.5 + float(iz) * sz.z * 1.03 + (off if layer == 1 else 0.0)
				P.place(k, kind, Vector3(px, c.y + float(layer) * sz.y * 0.72, pz), v + ix)
				placed += 1


static func _shuffled(rng: RandomNumberGenerator, arr: Array) -> Array:
	var a := arr.duplicate()
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
	return a


## Kucuk, kameraya dogru yatik baslik tabelasi (reyonlari ve arkadaki sirayi kapatmaz).
static func _sign(k, text: String, y: float, col: Color, tier: int, width: float = 2.4, font: int = 40) -> void:
	var b := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-30.0)), Vector3(0, y, 0.2))
	k.bbox(b, Vector3(width, 0.30, 0.06), col.darkened(0.3), K.GLOSS, 0.015)
	k.panel(b * Transform3D(Basis(), Vector3(0, 0, 0.034)), Vector2(width - 0.08, 0.25), col, K.UNLIT)
	k.label(text, b.origin + b.basis * Vector3(0, 0, 0.046), font, Color(1, 1, 1), 0.0, false, -30.0)
	for sx in [-1.0, 1.0]:
		k.box(tf(Vector3(sx * (width * 0.5 - 0.15), y - 0.2, 0.08)), Vector3(0.03, 0.3, 0.03), STEEL, K.METAL)
	if tier >= 2:
		k.box(b * Transform3D(Basis(), Vector3(0, 0.16, 0)), Vector3(width + 0.03, 0.025, 0.07), Color(1.0, 0.82, 0.3), K.METAL)


static func _planks(k, ys: Array, w: float, z: float, d: float, led: bool) -> void:
	for y in ys:
		var yy := float(y)
		var rz := z + d * 0.5 - 0.01
		k.bbox(tf(Vector3(0, yy, z)), Vector3(w, 0.035, d), STEEL, K.METAL, 0.008)
		k.box(tf(Vector3(0, yy + 0.015, rz)), Vector3(w, 0.05, 0.02), WHITE, K.PLASTIC)
		var tx := -w * 0.5 + 0.2
		var i := 0
		while tx < w * 0.5 - 0.1:
			k.box(tf(Vector3(tx, yy + 0.016, rz + 0.012)), Vector3(0.09, 0.034, 0.004), Color(1.0, 0.9, 0.25) if i % 3 == 0 else Color(0.97, 0.97, 0.95), K.MATTE, false)
			tx += 0.42
			i += 1
		if led:
			k.box(tf(Vector3(0, yy - 0.03, rz - 0.02)), Vector3(w - 0.1, 0.012, 0.03), WARM, K.UNLIT)


# ================================================================ REYONLAR

static func shelf(k, id: String, lvl: int, col: Color) -> void:
	var tier := mini(3, floori(float(lvl) / 10.0))
	var fill := 0.55 + 0.45 * float((lvl - 1) % 10) / 9.0
	var rng := _rng(id, tier)
	k.flat_rect(-2.3, -1.9, 2.3, 1.9, 0.012, Color.WHITE.lerp(col, 0.06), K.FLOOR)
	shadow(k, 4.5, 2.0, 0.42)
	match id:
		"fruit": _fruit(k, rng, tier, fill)
		"dairy": _dairy(k, rng, tier, fill)
		"bakery": _bakery(k, rng, tier, fill)
		"drinks": _drinks(k, rng, tier, fill)
		"snacks": _snacks(k, rng, tier, fill)
		"frozen": _frozen(k, rng, tier, fill)


# ---- Meyve & sebze: ahsap kasa tezgahi + tente --------------------------------

static func _crate(k, c: Vector3, sz: Vector3) -> void:
	var t := 0.03
	var wd := Color(0.92, 0.78, 0.60)
	k.bbox(tf(c + Vector3(0, -sz.y * 0.5 + t * 0.5, 0)), Vector3(sz.x, t, sz.z), wd, K.WOOD, 0.006)
	k.bbox(tf(c + Vector3(0, 0, sz.z * 0.5 - t * 0.5)), Vector3(sz.x, sz.y, t), wd.lightened(0.05), K.WOOD, 0.006)
	k.bbox(tf(c + Vector3(0, 0, -sz.z * 0.5 + t * 0.5)), Vector3(sz.x, sz.y, t), wd.lightened(0.05), K.WOOD, 0.006)
	k.bbox(tf(c + Vector3(sz.x * 0.5 - t * 0.5, 0, 0)), Vector3(t, sz.y, sz.z), wd, K.WOOD, 0.006)
	k.bbox(tf(c + Vector3(-sz.x * 0.5 + t * 0.5, 0, 0)), Vector3(t, sz.y, sz.z), wd, K.WOOD, 0.006)
	k.box(tf(c + Vector3(0, sz.y * 0.5 + 0.004, sz.z * 0.5 - 0.015)), Vector3(sz.x * 0.9, 0.012, 0.012), Color(0.35, 0.35, 0.38), K.METAL, false)


static func _fruit(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	k.flat_rect(-1.9, 0.5, 1.9, 1.25, 0.02, Color(0.34, 0.58, 0.30), K.PLASTER)
	for sx in [-1.75, 1.75]:
		for sz in [-0.45, 0.5]:
			k.bbox(tf(Vector3(sx, 0.3, sz)), Vector3(0.08, 0.6, 0.08), Color(0.8, 0.65, 0.5), K.WOOD, 0.01)
	k.bbox(tf(Vector3(0, 0.62, 0.45)), Vector3(3.7, 0.05, 0.75), Color(0.95, 0.8, 0.6), K.WOOD, 0.012)
	k.bbox(tf(Vector3(0, 0.98, -0.2)), Vector3(3.7, 0.05, 0.62), Color(0.95, 0.8, 0.6), K.WOOD, 0.012)
	k.bbox(tf(Vector3(0, 1.3, -0.55)), Vector3(3.7, 1.7, 0.08), Color(0.85, 0.68, 0.5), K.WOOD, 0.01)
	for i in 8:
		k.box(tf(Vector3(-1.62 + 0.46 * float(i), 1.3, -0.5)), Vector3(0.012, 1.7, 0.02), Color(0.45, 0.3, 0.18), K.WOOD)
	k.bbox(tf(Vector3(0, 0.3, 0.0)), Vector3(3.5, 0.5, 0.2), Color(0.6, 0.45, 0.3), K.WOOD, 0.01)
	k.panel(tf(Vector3(1.2, 1.5, -0.45)), Vector2(0.5, 0.38), Color.WHITE, K.PACK, 61)
	var front := _shuffled(rng, ["apple", "orange", "tomato", "lemon", "pear", "pepper"])
	var back := _shuffled(rng, ["banana", "lettuce", "carrot", "watermelon", "cucumber", "eggplant"])
	for i in 4:
		var cx := -1.32 + 0.88 * float(i)
		_crate(k, Vector3(cx, 0.72, 0.45), Vector3(0.82, 0.12, 0.62))
		_pile(k, rng, front[i], Vector3(cx, 0.66, 0.45), 0.72, 0.52, fill, 2)
		_crate(k, Vector3(cx, 1.08, -0.2), Vector3(0.82, 0.12, 0.5))
		_pile(k, rng, back[i], Vector3(cx, 1.02, -0.2), 0.72, 0.4, fill, 2)
	if tier >= 1:
		for s in 14:
			var sc := Color(0.80, 0.22, 0.20) if s % 2 == 0 else Color(0.97, 0.97, 0.95)
			k.box(tfr(Vector3(-1.82 + 0.28 * float(s), 2.2, 0.15), -14, 0, 0), Vector3(0.28, 0.04, 1.5), sc, K.PLASTIC, false)
		for px in [-1.82, 1.82]:
			k.cylp(Vector3(px, 1.1, 0.85), 0.03, 2.2, STEEL, K.METAL, 6)
	if tier >= 2:
		k.bbox(tf(Vector3(0, 1.62, -0.38)), Vector3(3.4, 0.04, 0.34), Color(0.95, 0.8, 0.6), K.WOOD, 0.008)
		P.place(k, "potato_sack", Vector3(-1.0, 1.64, -0.38), 1)
		P.place(k, "watermelon", Vector3(0.3, 1.64, -0.38), 1)
		P.place(k, "potato_sack", Vector3(1.4, 1.64, -0.38), 2)
	if tier >= 3:
		for s in 16:
			k.spherep(Vector3(-1.8 + 0.24 * float(s), 2.1 - 0.05 * absf(sin(float(s) * 0.9)), 0.9), 0.035, Color(1.0, 0.92, 0.55), K.UNLIT, 5, 3)
	_sign(k, "MEYVE SEBZE", 2.5 if tier >= 1 else 1.98, Color(0.24, 0.52, 0.30), tier, 2.2, 38)


# ---- Soguk dolap: cam kapili, ic aydinlatmali -----------------------------------

## ys: raf yukseklikleri, kinds: raf basina urun listesi, zo: derinlik ofseti.
static func _cooler(k, rng: RandomNumberGenerator, cx: float, w: float, ys: Array, kinds: Array, fill: float, doors: int, glow: Color, h_top: float = 2.3, zo: float = 0.0) -> void:
	var gl := glow.lerp(Color.WHITE, 0.6)
	k.bbox(tf(Vector3(cx, 0.25, 0.05 + zo)), Vector3(w, 0.5, 1.05), CHAR, K.GLOSS, 0.02)
	k.box(tf(Vector3(cx, 0.2, 0.585 + zo)), Vector3(w - 0.2, 0.2, 0.012), Color(0.07, 0.07, 0.09), K.MATTE)
	k.bbox(tf(Vector3(cx, 1.28, -0.5 + zo)), Vector3(w, 2.1, 0.1), CHAR, K.GLOSS, 0.01)
	k.box(tf(Vector3(cx, 1.0, -0.44 + zo)), Vector3(w - 0.12, 1.2, 0.02), glow.lerp(Color.WHITE, 0.55), K.UNLIT)
	k.box(tf(Vector3(cx, 1.8, -0.44 + zo)), Vector3(w - 0.12, 0.5, 0.02), gl, K.UNLIT)
	for sx in [-1.0, 1.0]:
		k.bbox(tf(Vector3(cx + sx * (w * 0.5 - 0.03), 1.28, 0.05 + zo)), Vector3(0.06, 2.1, 1.0), CHAR, K.GLOSS, 0.01)
		k.box(tf(Vector3(cx + sx * (w * 0.5 - 0.08), 1.2, 0.42 + zo)), Vector3(0.022, 1.9, 0.022), Color(0.88, 0.98, 1.0), K.UNLIT)
	_planks_z(k, ys, w - 0.12, 0.02 + zo, 0.85, cx)
	for j in ys.size():
		var top: float = float(ys[j + 1]) if j + 1 < ys.size() else (h_top - 0.1)
		_stock(k, rng, kinds[j], cx - w * 0.5 + 0.1, cx + w * 0.5 - 0.1, float(ys[j]) + 0.02, 0.36 + zo, fill, 2 if j == 0 else 3, 4, top - float(ys[j]) - 0.05)
	k.bbox(tf(Vector3(cx, h_top, 0.05 + zo)), Vector3(w, 0.16, 1.05), CHAR, K.GLOSS, 0.02)
	k.box(tf(Vector3(cx, h_top - 0.09, 0.52 + zo)), Vector3(w - 0.2, 0.03, 0.04), gl, K.UNLIT)
	var dw := w / float(doors)
	for d in doors:
		var x := cx - w * 0.5 + dw * (float(d) + 0.5)
		var gz := 0.58 + zo
		var gh := h_top - 0.35
		k.panel(tf(Vector3(x, 0.5 + gh * 0.5 + 0.05, gz)), Vector2(dw - 0.06, gh), Color(0.80, 0.92, 1.0, 0.12), K.GLASS)
		k.panel(Transform3D(Basis(Vector3.BACK, deg_to_rad(18)), Vector3(x - dw * 0.18, 1.35, gz + 0.004)), Vector2(0.09, 1.0), Color(1, 1, 1, 0.08), K.GLASS)
		k.panel(Transform3D(Basis(Vector3.BACK, deg_to_rad(18)), Vector3(x - dw * 0.04, 1.35, gz + 0.004)), Vector2(0.035, 1.0), Color(1, 1, 1, 0.06), K.GLASS)
		for fy in [0.55, 0.5 + gh + 0.05]:
			k.box(tf(Vector3(x, fy, gz + 0.01)), Vector3(dw - 0.04, 0.035, 0.035), STEEL, K.METAL)
		for fx in [-0.5, 0.5]:
			k.box(tf(Vector3(x + fx * (dw - 0.04), 0.5 + gh * 0.5 + 0.05, gz + 0.01)), Vector3(0.035, gh, 0.035), STEEL, K.METAL)
		k.bbox(tf(Vector3(x + dw * 0.5 - 0.12, 1.3, gz + 0.05)), Vector3(0.03, 0.7, 0.04), STEEL, K.METAL, 0.01)
	k.quad_flat(Vector3(cx, 0.03, 1.0 + zo), Vector2(w, 1.0), Color(glow.r, glow.g, glow.b, 0.13), K.GLOW)


static func _planks_z(k, ys: Array, w: float, z: float, d: float, cx: float) -> void:
	for y in ys:
		var yy := float(y)
		var rz := z + d * 0.5 - 0.01
		k.bbox(tf(Vector3(cx, yy, z)), Vector3(w, 0.035, d), STEEL, K.METAL, 0.008)
		k.box(tf(Vector3(cx, yy + 0.015, rz)), Vector3(w, 0.05, 0.02), WHITE, K.PLASTIC)
		var tx := cx - w * 0.5 + 0.2
		var i := 0
		while tx < cx + w * 0.5 - 0.1:
			k.box(tf(Vector3(tx, yy + 0.016, rz + 0.012)), Vector3(0.09, 0.034, 0.004), Color(1.0, 0.9, 0.25) if i % 3 == 0 else Color(0.97, 0.97, 0.95), K.MATTE, false)
			tx += 0.42
			i += 1


static func _dairy(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	var ys := [0.62, 1.02, 1.42, 1.82]
	var kinds := [["carton", "juice_box", "carton"], ["yogurt", "butter", "yogurt"], ["carton", "butter", "yogurt", "juice_box"], ["yogurt", "carton", "butter"]]
	_cooler(k, rng, 0.0, 3.5, ys, kinds, fill, 3, Color(0.55, 0.8, 1.0))
	_sign(k, "SÜT ÜRÜNLERİ", 2.55, Color(0.26, 0.48, 0.78), tier, 2.4, 38)


# ---- Firin: ahsap tezgah, cam vitrin, sepetlerde ekmek --------------------------

static func _bakery(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	k.bbox(tf(Vector3(0, 0.46, 0.25)), Vector3(3.6, 0.92, 0.8), Color(0.9, 0.72, 0.52), K.WOOD, 0.02)
	k.bbox(tf(Vector3(0, 0.95, 0.25)), Vector3(3.7, 0.06, 0.9), CHAR, K.GLOSS, 0.01)
	for i in 5:
		k.bbox(tf(Vector3(-1.44 + 0.72 * float(i), 0.46, 0.66)), Vector3(0.6, 0.7, 0.02), Color(1.0, 0.85, 0.65), K.WOOD, 0.008)
	k.bbox(tf(Vector3(0, 1.1, -0.55)), Vector3(3.6, 2.2, 0.12), Color(0.9, 0.72, 0.52), K.WOOD, 0.01)
	var ys := [1.1, 1.62, 2.14]
	for y in ys:
		k.bbox(tf(Vector3(0, float(y), -0.28)), Vector3(3.5, 0.05, 0.5), Color(0.95, 0.78, 0.56), K.WOOD, 0.01)
		k.box(tf(Vector3(0, float(y) - 0.04, -0.06)), Vector3(3.3, 0.015, 0.03), WARM, K.UNLIT)
	var kinds := [["loaf", "baguette", "bun"], ["baguette", "loaf"], ["loaf", "bun", "bun"]]
	for j in 3:
		_stock(k, rng, kinds[j], -1.7, 1.7, float(ys[j]) + 0.028, -0.2, fill, 1, 3, 0.4)
	k.box(tf(Vector3(0, 1.2, 0.2)), Vector3(3.5, 0.02, 0.7), Color(0.97, 0.97, 0.97), K.PLASTIC)
	var vit := ["croissant", "bun", "croissant", "bun"]
	for i in 4:
		var cx := -1.3 + 0.86 * float(i)
		k.bbox(tf(Vector3(cx, 1.01, 0.25)), Vector3(0.72, 0.04, 0.5), Color(0.96, 0.96, 0.94), K.PLASTIC, 0.008)
		var ntray := maxi(2, int(ceil(fill * 4.0)))
		for j in ntray:
			P.place(k, vit[i], Vector3(cx - 0.18 + 0.36 * float(j % 2), 1.03, 0.25 - 0.12 + 0.24 * float(j / 2)), i + j, 2)
	k.panel(tfr(Vector3(0, 1.3, 0.62), -8, 0, 0), Vector2(3.5, 0.66), Color(0.82, 0.93, 1.0, 0.14), K.GLASS)
	k.panel(tfr(Vector3(0, 1.45, 0.4), -82, 0, 0), Vector2(3.5, 0.7), Color(0.82, 0.93, 1.0, 0.1), K.GLASS)
	for sx in [-1.75, 1.75]:
		k.box(tf(Vector3(sx, 1.28, 0.25)), Vector3(0.03, 0.55, 0.7), STEEL, K.METAL)
	k.box(tf(Vector3(0, 1.57, 0.55)), Vector3(3.5, 0.03, 0.03), STEEL, K.METAL)
	if tier >= 1:
		var cake := PackedVector2Array([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.1), Vector2(0.12, 0.2)])
		k.lathe(Transform3D(Basis(), Vector3(1.45, 0.98, 0.65)), PackedVector2Array([Vector2(0, 0), Vector2(0.18, 0), Vector2(0.04, 0.06), Vector2(0.04, 0.1), Vector2(0.2, 0.12)]), Color(0.95, 0.95, 0.97), K.PLASTIC, 10)
		k.lathe(Transform3D(Basis(), Vector3(1.45, 1.1, 0.65)), cake, Color(0.95, 0.65, 0.75), K.PLASTIC, 10)
	if tier >= 2:
		k.bbox(tf(Vector3(-1.4, 1.1, 0.7)), Vector3(0.5, 0.28, 0.3), STEEL, K.METAL, 0.02)
		k.box(tf(Vector3(-1.4, 1.27, 0.7)), Vector3(0.3, 0.06, 0.2), Color(0.8, 0.22, 0.18), K.PLASTIC)
	_sign(k, "FIRIN", 2.5, Color(0.72, 0.46, 0.24), tier, 1.6, 46)


# ---- Icecekler: iki dik cam kapili dolap ----------------------------------------

static func _drinks(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	var ys := [0.5, 1.0, 1.42, 1.84]
	var k0 := [["water_pack", "bottle_big"], ["bottle", "can_tall", "bottle"], ["can", "bottle", "juice_box"], ["can", "can_tall"]]
	var k1 := [["bottle_big", "water_pack"], ["can", "bottle", "bottle"], ["juice_box", "bottle", "can"], ["can_tall", "can"]]
	_cooler(k, rng, -0.9, 1.76, ys, k0, fill, 1, Color(0.55, 0.85, 1.0))
	_cooler(k, rng, 0.9, 1.76, ys, k1, fill, 1, Color(0.55, 0.85, 1.0))
	if tier >= 1:
		k.bbox(tf(Vector3(-2.05, 0.07, 1.0)), Vector3(0.9, 0.12, 0.6), Color(0.85, 0.7, 0.5), K.WOOD, 0.01)
		P.place(k, "water_pack", Vector3(-2.05, 0.13, 1.0), 1)
	_sign(k, "İÇECEK", 2.6, Color(0.20, 0.55, 0.66), tier, 1.8, 44)


# ---- Atistirmalik: metal gondol -------------------------------------------------

static func _snacks(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	var ys := [0.30, 0.84, 1.36, 1.88]
	k.bbox(tf(Vector3(0, 0.12, 0.05)), Vector3(3.6, 0.24, 1.0), CHAR, K.GLOSS, 0.015)
	k.bbox(tf(Vector3(0, 1.15, -0.5)), Vector3(3.6, 2.1, 0.05), Color(0.32, 0.50, 0.74), K.PLASTIC, 0.01)
	for i in 8:
		k.box(tf(Vector3(0, 0.45 + 0.24 * float(i), -0.47)), Vector3(3.5, 0.012, 0.012), Color(0.85, 0.9, 1.0), K.PLASTIC)
	for sx in [-1.8, -0.6, 0.6, 1.8]:
		var edge := absf(sx) > 1.0
		k.bbox(tf(Vector3(sx, 1.15, 0.0 if edge else -0.42)), Vector3(0.06, 2.1, 1.0 if edge else 0.06), STEEL, K.METAL, 0.008)
		if edge:
			for i in 14:
				k.box(tf(Vector3(sx, 0.3 + 0.14 * float(i), 0.36)), Vector3(0.065, 0.03, 0.012), Color(0.15, 0.15, 0.18), K.MATTE, false)
	_planks(k, ys, 3.5, 0.02, 0.9, tier >= 1)
	var kinds := [["can_food", "jar", "pasta", "ketchup"], ["cereal", "pasta", "tea_box", "noodle"], ["chips", "chips", "biscuit", "noodle"], ["biscuit", "choco", "jar", "tea_box"]]
	for j in 4:
		_stock(k, rng, kinds[j], -1.68, 1.68, float(ys[j]) + 0.02, 0.36, fill, 3, 4, 0.48)
	if tier >= 2:
		for i in 3:
			k.panel(tf(Vector3(-1.0 + 1.0 * float(i), 2.12, 0.55), 0), Vector2(0.4, 0.5), Color.WHITE, K.PACK, 58 + (i % 4))
	_sign(k, "ATIŞTIRMA", 2.52, Color(0.50, 0.36, 0.70), tier, 2.0, 40)


# ---- Donmus gida: sandik dondurucular + dik dolap -------------------------------

static func _frozen(k, rng: RandomNumberGenerator, tier: int, fill: float) -> void:
	var ys := [0.45, 0.97, 1.49]
	var kinds := [["pizza", "peas"], ["peas", "pizza", "icecream"], ["icecream", "peas"]]
	_cooler(k, rng, 0.0, 3.5, ys, kinds, fill, 3, Color(0.6, 0.85, 1.0), 2.1, -0.55)
	for cx in [-0.9, 0.9]:
		k.bbox(tf(Vector3(cx, 0.2, 0.62)), Vector3(1.7, 0.4, 0.78), WHITE, K.PLASTIC, 0.02)
		for side in [-1.0, 1.0]:
			k.bbox(tf(Vector3(cx + side * 0.84, 0.56, 0.62)), Vector3(0.05, 0.34, 0.78), WHITE, K.PLASTIC, 0.01)
		k.bbox(tf(Vector3(cx, 0.56, 0.62 - 0.37)), Vector3(1.7, 0.34, 0.05), WHITE, K.PLASTIC, 0.01)
		k.bbox(tf(Vector3(cx, 0.56, 0.62 + 0.37)), Vector3(1.7, 0.34, 0.05), WHITE, K.PLASTIC, 0.01)
		k.box(tf(Vector3(cx, 0.6, 0.62 + 0.34)), Vector3(1.55, 0.02, 0.02), Color(0.85, 0.97, 1.0), K.UNLIT)
		k.box(tf(Vector3(cx, 0.6, 0.62 - 0.34)), Vector3(1.55, 0.02, 0.02), Color(0.85, 0.97, 1.0), K.UNLIT)
		_stock(k, rng, ["icecream", "yogurt", "icecream"], cx - 0.76, cx + 0.76, 0.41, 0.74, fill, 2, 3, 0.3)
		k.panel(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cx, 0.74, 0.62)), Vector2(1.66, 0.74), Color(0.85, 0.95, 1.0, 0.2), K.GLASS)
		for fz in [-0.38, 0.38]:
			k.box(tf(Vector3(cx, 0.745, 0.62 + fz)), Vector3(1.7, 0.03, 0.03), STEEL, K.METAL)
	_sign(k, "DONMUŞ", 2.32, Color(0.30, 0.50, 0.80), tier, 1.8, 44)


## Henuz acilmamis reyon alani: kordon, palet ve kartonlar (etiket yok; bilgi arayuzde).
static func empty_bay(k, title: String, sub: String, ready_to_buy: bool) -> void:
	shadow(k, 4.0, 1.8, 0.2)
	var tape := Color(1.0, 0.8, 0.1)
	for sx in [-1.9, 1.9]:
		for sz in [-0.9, 0.9]:
			k.bbox(tf(Vector3(sx, 0.4, sz)), Vector3(0.07, 0.8, 0.07), CHAR, K.GLOSS, 0.01)
	k.box(tf(Vector3(0, 0.7, 0.9)), Vector3(3.8, 0.07, 0.02), tape, K.PLASTIC)
	k.box(tf(Vector3(0, 0.55, 0.9)), Vector3(3.8, 0.07, 0.02), Color(0.12, 0.12, 0.12), K.PLASTIC)
	k.bbox(tf(Vector3(-0.8, 0.08, -0.2)), Vector3(1.1, 0.12, 0.9), Color(0.85, 0.7, 0.5), K.WOOD, 0.01)
	k.bbox(tf(Vector3(-1.0, 0.33, -0.2), 8), Vector3(0.6, 0.38, 0.5), Color(0.78, 0.62, 0.42), K.MATTE, 0.012)
	k.bbox(tf(Vector3(-0.5, 0.3, -0.25), -6), Vector3(0.5, 0.32, 0.45), Color(0.74, 0.58, 0.38), K.MATTE, 0.012)
	k.bbox(tf(Vector3(1.0, 0.25, -0.1), 14), Vector3(0.7, 0.5, 0.6), Color(0.8, 0.64, 0.44), K.MATTE, 0.012)
	k.frustum(tf(Vector3(1.6, 0.25, 0.5)), 0.17, 0.04, 0.5, Color(0.98, 0.45, 0.1), K.PLASTIC, 8, true)
	k.cylp(Vector3(1.6, 0.02, 0.5), 0.2, 0.04, Color(0.12, 0.12, 0.12), K.PLASTIC, 8)


# ================================================================ KASA

## Yerel: musteri tarafi +Z, kasiyer -Z. Bant z=+0.28, x -0.85..0.35.
static func counter(k, tier: int, manned: bool) -> void:
	var body: Color = [Color(0.92, 0.88, 0.80), Color(0.25, 0.55, 0.75), Color(0.20, 0.22, 0.28)][tier]
	var dark := Color(0.13, 0.14, 0.17)
	shadow(k, 3.0, 2.4, 0.35, Vector3(0, 0.02, 0.1))
	# govde + plint + tezgah ustu
	k.bbox(tf(Vector3(0, 0.5, 0)), Vector3(2.1, 1.0, 1.1), body, K.PLASTIC, 0.03)
	k.box(tf(Vector3(0, 0.07, 0.56)), Vector3(2.0, 0.12, 0.02), CHAR, K.MATTE)
	k.bbox(tf(Vector3(0, 1.03, 0)), Vector3(2.2, 0.07, 1.2), dark, K.GLOSS, 0.02)
	# bant: metal sase + kaucuk bant + dikis/tirtik cizgileri + silindirler + yan raylar
	k.bbox(tf(Vector3(-0.25, 1.058, 0.28)), Vector3(1.3, 0.022, 0.54), STEEL, K.METAL, 0.004)
	k.bbox(tf(Vector3(-0.25, 1.077, 0.28)), Vector3(1.2, 0.03, 0.46), Color(0.05, 0.05, 0.07), K.MATTE, 0.008)
	for i in 10:
		k.box(tf(Vector3(-0.78 + 0.13 * float(i), 1.094, 0.28)), Vector3(0.018, 0.004, 0.44), Color(0.16, 0.16, 0.2), K.MATTE, false)
	for ex in [-0.86, 0.36]:
		k.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(ex, 1.085, 0.28)), 0.03, 0.5, STEEL, K.METAL, 8)
	for sz in [0.02, 0.54]:
		k.bbox(tf(Vector3(-0.25, 1.105, sz)), Vector3(1.3, 0.05, 0.022), STEEL, K.METAL, 0.005)
	k.bbox(tf(Vector3(-0.9, 1.1, 0.28)), Vector3(0.03, 0.06, 0.5), Color(0.9, 0.5, 0.1), K.PLASTIC, 0.006)
	k.bbox(tf(Vector3(0.4, 1.115, 0.28)), Vector3(0.025, 0.07, 0.42), Color(0.2, 0.55, 0.85), K.PLASTIC, 0.006)
	k.box(tf(Vector3(0.32, 1.11, 0.56)), Vector3(0.03, 0.03, 0.02), Color(1, 0.2, 0.2), K.UNLIT)
	k.cylp(Vector3(-0.85, 1.085, 0.62), 0.04, 0.02, Color(0.95, 0.8, 0.15), K.PLASTIC, 8)
	k.cylp(Vector3(-0.85, 1.1, 0.62), 0.03, 0.03, Color(0.85, 0.12, 0.1), K.PLASTIC, 8)
	# tarayici cam + tarama izi
	k.bbox(tf(Vector3(0.62, 1.075, 0.0)), Vector3(0.3, 0.025, 0.18), Color(0.05, 0.05, 0.06), K.GLOSS, 0.006)
	k.box(tf(Vector3(0.62, 1.09, 0.0)), Vector3(0.22, 0.004, 0.1), Color(1.0, 0.25, 0.25), K.UNLIT)
	k.bbox(tf(Vector3(0.38, 1.12, -0.12)), Vector3(0.08, 0.1, 0.06), CHAR, K.GLOSS, 0.01)
	# kasiyer POS: govde + kol + ekran + klavye + fis yazicisi + para cekmecesi
	k.bbox(tf(Vector3(0.85, 1.11, -0.28)), Vector3(0.32, 0.09, 0.24), CHAR, K.GLOSS, 0.012)
	k.cylp(Vector3(0.85, 1.22, -0.3), 0.018, 0.2, STEEL, K.METAL, 6)
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-20))
	k.bbox(Transform3D(tilt, Vector3(0.85, 1.38, -0.3)), Vector3(0.4, 0.28, 0.035), CHAR, K.GLOSS, 0.01)
	k.panel(Transform3D(tilt, Vector3(0.85, 1.38, -0.28)), Vector2(0.35, 0.22), Color(0.22, 0.72, 1.0) if manned else Color(0.3, 0.32, 0.38), K.UNLIT)
	k.bbox(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), Vector3(0.5, 1.085, -0.32)), Vector3(0.3, 0.02, 0.1), Color(0.1, 0.1, 0.12), K.GLOSS, 0.005)
	for i in 3:
		k.box(tf(Vector3(0.4 + 0.1 * float(i), 1.1, -0.32)), Vector3(0.08, 0.008, 0.07), Color(0.4, 0.42, 0.46), K.MATTE, false)
	k.bbox(tf(Vector3(0.18, 1.115, -0.38)), Vector3(0.18, 0.08, 0.2), Color(0.9, 0.9, 0.92), K.PLASTIC, 0.01)
	k.box(tf(Vector3(0.18, 1.17, -0.38)), Vector3(0.1, 0.12, 0.012), Color(1, 1, 1), K.MATTE, false)
	k.bbox(tf(Vector3(0.7, 0.78, -0.56)), Vector3(0.6, 0.18, 0.02), STEEL, K.METAL, 0.005)
	# musteri yuzu: kart terminali + musteri ekrani + el tarayici tutucu
	k.bbox(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-25)), Vector3(0.45, 1.115, 0.5)), Vector3(0.14, 0.05, 0.2), CHAR, K.GLOSS, 0.01)
	k.panel(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-25 - 90)), Vector3(0.45, 1.145, 0.5)), Vector2(0.1, 0.08), Color(0.3, 0.9, 0.5) if manned else Color(0.35, 0.37, 0.42), K.UNLIT)
	k.bbox(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), Vector3(0.9, 1.24, 0.35)), Vector3(0.2, 0.14, 0.02), CHAR, K.GLOSS, 0.008)
	k.panel(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-12)), Vector3(0.9, 1.24, 0.362)), Vector2(0.17, 0.11), Color(0.35, 0.8, 1.0), K.UNLIT)
	# poset standi + poset destesi
	k.cylp(Vector3(-0.95, 1.3, -0.3), 0.015, 0.5, STEEL, K.METAL, 5)
	for i in 3:
		k.box(tf(Vector3(-0.95 + 0.02 * float(i), 1.46 - 0.04 * float(i), -0.3)), Vector3(0.12, 0.2, 0.01), Color(0.97, 0.97, 0.95), K.PLASTIC)
	# sakis rafi (musteri tarafi)
	k.bbox(tf(Vector3(-0.95, 1.08, 0.5)), Vector3(0.22, 0.05, 0.14), CHAR, K.GLOSS, 0.01)
	for i in 3:
		k.bbox(tf(Vector3(-0.95, 1.12 + 0.032 * float(i), 0.5)), Vector3(0.2, 0.026, 0.1), Color.WHITE, K.PACK, 0.006, 10 + (i * 3) % 12)
	# kasa isik diregi (yesil = acik, kirmizi = kapali)
	k.cylp(Vector3(-1.0, 1.7, -0.45), 0.02, 1.2, STEEL, K.METAL, 5)
	k.sphere(tf(Vector3(-1.0, 2.35, -0.45)), 0.1, Color(0.25, 0.9, 0.4) if manned else Color(0.95, 0.2, 0.2), K.UNLIT, 8, 5)
	if tier >= 1:
		k.box(tf(Vector3(0, 0.38, 0.565)), Vector3(2.0, 0.04, 0.02), Color(0.4, 0.9, 1.0), K.UNLIT)
	if tier >= 2:
		k.box(tf(Vector3(0, 1.07, 0.62)), Vector3(2.2, 0.025, 0.025), Color(1.0, 0.82, 0.3), K.METAL)
		k.box(tf(Vector3(0, 0.6, 0.565)), Vector3(1.8, 0.02, 0.02), Color(1.0, 0.82, 0.3), K.METAL)


# ================================================================ ISLETMELER (arka duvar)

## Yerel: duvar z=0, on +Z. Genislik 3.2 (kadraj kenarinda kesilmesin diye daraltildi).
static func business(k, id: String, lvl: int, col: Color, title: String, sub: String) -> void:
	var rng := _rng(id)
	var tier := mini(3, floori(float(lvl) / 10.0))
	var fill := 0.5 + 0.5 * float(maxi(lvl - 1, 0) % 10) / 9.0
	k.flat_rect(-1.6, 0.0, 1.6, 1.75, 0.012, Color.WHITE.lerp(col, 0.15) if lvl > 0 else Color(0.5, 0.5, 0.52), K.FLOOR)
	shadow(k, 3.8, 2.4, 0.25, Vector3(0, 0.02, 0.8))
	for sx in [-1.7, 1.7]:
		k.bbox(tf(Vector3(sx, 1.7, 0.8)), Vector3(0.14, 3.4, 0.3), CREAM.darkened(0.06), K.PLASTER, 0.02)
	k.bbox(tf(Vector3(0, 3.2, 0.8)), Vector3(3.5, 0.5, 0.28), col.darkened(0.25), K.GLOSS, 0.03)
	k.panel(tf(Vector3(0, 3.2, 0.95)), Vector2(3.2, 0.4), col, K.UNLIT)
	k.label(title, Vector3(0, 3.2, 0.96), 42, Color.WHITE)
	for s in 8:
		var sc := col if s % 2 == 0 else Color(1, 1, 1)
		k.box(tfr(Vector3(-1.4 + 0.4 * float(s), 2.85, 1.3), -24, 0, 0), Vector3(0.4, 0.05, 0.95), sc, K.PLASTIC, false)
	if lvl == 0:
		k.bbox(tf(Vector3(0, 1.3, 1.0)), Vector3(3.2, 2.5, 0.1), Color(0.55, 0.57, 0.62), K.METAL, 0.02)
		for i in 9:
			k.box(tf(Vector3(0, 0.2 + 0.28 * float(i), 1.07)), Vector3(3.2, 0.03, 0.03), Color(0.42, 0.44, 0.5), K.METAL)
		return
	k.bbox(tf(Vector3(0, 0.55, 1.3)), Vector3(2.9, 1.1, 0.55), col.darkened(0.3), K.PLASTIC, 0.03)
	k.bbox(tf(Vector3(0, 1.12, 1.3)), Vector3(3.0, 0.06, 0.65), Color(0.95, 0.85, 0.7), K.WOOD, 0.015)
	k.bbox(tf(Vector3(0, 1.6, 0.1)), Vector3(3.2, 3.0, 0.1), Color(0.97, 0.94, 0.88), K.PLASTER, 0.01)
	var pl := [1.0, 1.55, 2.1]
	for y in pl:
		k.bbox(tf(Vector3(0, float(y), 0.35)), Vector3(3.0, 0.045, 0.45), Color(0.95, 0.8, 0.6), K.WOOD, 0.01)
		k.box(tf(Vector3(0, float(y) - 0.03, 0.55)), Vector3(2.8, 0.012, 0.03), WARM, K.UNLIT)
	match id:
		"cafe":
			k.bbox(tf(Vector3(-0.8, 1.4, 1.3)), Vector3(0.7, 0.55, 0.42), CHAR, K.GLOSS, 0.03)
			k.box(tf(Vector3(-0.8, 1.52, 1.52)), Vector3(0.5, 0.05, 0.02), Color(1, 0.6, 0.2), K.UNLIT)
			for i in 4:
				k.cylp(Vector3(-0.15 + 0.13 * float(i), 1.19, 1.3), 0.055, 0.1, Color(0.96, 0.96, 0.96), K.PLASTIC, 8)
			k.panel(tf(Vector3(0.85, 1.38, 1.5)), Vector2(0.9, 0.42), Color(0.82, 0.93, 1.0, 0.14), K.GLASS)
			for i in 3:
				P.place(k, "croissant", Vector3(0.65 + 0.23 * float(i), 1.16, 1.3), i, 2)
			_stock(k, rng, ["jar", "can_food", "tea_box"], -1.4, 1.4, 1.025, 0.34, fill, 1, 3, 0.4)
			_stock(k, rng, ["yogurt", "carton", "juice_box"], -1.4, 1.4, 1.575, 0.34, fill, 1, 3, 0.4)
		"pharmacy":
			k.box(tf(Vector3(1.2, 3.75, 0.95)), Vector3(0.2, 0.62, 0.1), Color(0.2, 0.8, 0.45), K.UNLIT)
			k.box(tf(Vector3(1.2, 3.75, 0.95)), Vector3(0.62, 0.2, 0.1), Color(0.2, 0.8, 0.45), K.UNLIT)
			for j in 3:
				_stock(k, rng, ["tea_box", "biscuit", "jar"] if j != 1 else ["tea_box", "noodle"], -1.4, 1.4, float(pl[j]) + 0.025, 0.34, fill, 1, 4, 0.4)
			k.bbox(tf(Vector3(0.85, 1.2, 1.3)), Vector3(0.5, 0.1, 0.35), Color(0.9, 0.9, 0.92), K.PLASTIC, 0.01)
		"electronics":
			for i in 3:
				k.bbox(tf(Vector3(-1.0 + 1.0 * float(i), 2.35, 0.2)), Vector3(0.9, 0.58, 0.05), Color(0.08, 0.08, 0.1), K.GLOSS, 0.01)
				k.panel(tf(Vector3(-1.0 + 1.0 * float(i), 2.35, 0.23)), Vector2(0.82, 0.5), [Color(0.2, 0.6, 1.0), Color(0.95, 0.4, 0.5), Color(0.4, 0.9, 0.6)][i], K.UNLIT)
			for i in 3:
				k.bbox(tf(Vector3(-0.85 + 0.85 * float(i), 1.17, 1.3)), Vector3(0.45, 0.025, 0.3), Color(0.72, 0.74, 0.8), K.METAL, 0.01)
				k.bbox(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20)), Vector3(-0.85 + 0.85 * float(i), 1.35, 1.17)), Vector3(0.45, 0.3, 0.02), CHAR, K.GLOSS, 0.008)
				k.panel(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20)), Vector3(-0.85 + 0.85 * float(i), 1.35, 1.185)), Vector2(0.4, 0.25), Color(0.3, 0.75, 1.0), K.UNLIT)
			_stock(k, rng, ["tea_box", "biscuit"], -1.4, 1.4, 1.025, 0.34, fill, 1, 4, 0.4)
	if tier >= 1:
		for i in 3:
			k.spherep(Vector3(-1.1 + 1.1 * float(i), 2.6, 1.0), 0.1, Color(1.0, 0.9, 0.6), K.UNLIT, 6, 4)
		k.quad_flat(Vector3(0, 0.03, 1.1), Vector2(3.4, 2.2), Color(1.0, 0.85, 0.5, 0.22), K.GLOW)


# ================================================================ ORTAM (statik)

static func cart(k, pos: Vector3, yaw: float) -> void:
	var x := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)
	var ml := Color(0.82, 0.85, 0.9)
	k.bbox(x * Transform3D(Basis(), Vector3(0, 0.26, 0)), Vector3(0.5, 0.03, 0.8), ml, K.METAL, 0.008)
	for w in [Vector3(-0.2, 0.05, -0.32), Vector3(0.2, 0.05, -0.32), Vector3(-0.2, 0.05, 0.32), Vector3(0.2, 0.05, 0.32)]:
		k.sphere(x * Transform3D(Basis(), w), 0.05, Color(0.1, 0.1, 0.12), K.PLASTIC, 6, 4)
	for i in 4:
		var yy := 0.34 + 0.09 * float(i)
		k.box(x * Transform3D(Basis(), Vector3(0, yy, -0.4)), Vector3(0.5, 0.012, 0.012), ml, K.METAL)
		k.box(x * Transform3D(Basis(), Vector3(0, yy, 0.4)), Vector3(0.5, 0.012, 0.012), ml, K.METAL)
		k.box(x * Transform3D(Basis(), Vector3(-0.25, yy, 0)), Vector3(0.012, 0.012, 0.8), ml, K.METAL)
		k.box(x * Transform3D(Basis(), Vector3(0.25, yy, 0)), Vector3(0.012, 0.012, 0.8), ml, K.METAL)
	for cxn in [-0.25, 0.25]:
		for czn in [-0.4, 0.4]:
			k.box(x * Transform3D(Basis(), Vector3(cxn, 0.45, czn)), Vector3(0.015, 0.4, 0.015), ml, K.METAL)
	k.bbox(x * Transform3D(Basis(), Vector3(0, 0.98, -0.43)), Vector3(0.52, 0.035, 0.035), Color(0.9, 0.2, 0.2), K.PLASTIC, 0.01)
	for cxn in [-0.25, 0.25]:
		k.box(x * Transform3D(Basis(), Vector3(cxn, 0.7, -0.43)), Vector3(0.02, 0.6, 0.02), ml, K.METAL)


static func basket_stack(k, pos: Vector3, n: int) -> void:
	for i in n:
		k.bbox(tf(pos + Vector3(0, 0.07 + 0.09 * float(i), 0)), Vector3(0.5, 0.16, 0.36), Color(0.88, 0.2, 0.2), K.PLASTIC, 0.03)
		k.box(tf(pos + Vector3(0, 0.15 + 0.09 * float(i), 0.2)), Vector3(0.42, 0.02, 0.02), Color(0.7, 0.14, 0.14), K.PLASTIC)


static func plant(k, pos: Vector3) -> void:
	var pot := PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.28, 0.45), Vector2(0.3, 0.5)])
	k.lathe(Transform3D(Basis(), pos), pot, Color(0.85, 0.82, 0.78), K.PLASTIC, 10)
	k.cyl(Transform3D(Basis(), pos + Vector3(0, 0.62, 0)), 0.025, 0.3, Color(0.4, 0.28, 0.16), K.WOOD, 5)
	for o in [Vector3(0, 1.0, 0), Vector3(0.22, 0.85, 0.1), Vector3(-0.22, 0.9, -0.1), Vector3(0.05, 1.3, -0.05), Vector3(-0.15, 1.15, 0.2), Vector3(0.18, 1.15, -0.18)]:
		k.sphere(Transform3D(Basis(), pos + o), 0.28, Color(0.22, 0.55, 0.28), K.MATTE, 7, 4, Vector3(1.0, 0.85, 1.0))


static func tree(k, pos: Vector3) -> void:
	k.lathe(Transform3D(Basis(), pos), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.17, 0.5), Vector2(0.14, 2.0)]), Color(0.38, 0.26, 0.17), K.WOOD, 7)
	for o in [Vector3(0, 2.7, 0), Vector3(0.7, 2.3, 0.2), Vector3(-0.6, 2.4, -0.2), Vector3(0.1, 3.3, 0.1)]:
		k.sphere(Transform3D(Basis(), pos + o), 1.0, Color(0.28, 0.58, 0.30), K.MATTE, 8, 5)
	shadow(k, 3.4, 3.4, 0.3, pos + Vector3(0, 0.02, 0))


static func _poster(k, pos: Vector3, yaw: float, tile: int) -> void:
	var x := tf(pos, yaw)
	k.bbox(x, Vector3(0.9, 1.15, 0.05), Color(0.9, 0.76, 0.56), K.WOOD, 0.012)
	k.panel(x * Transform3D(Basis(), Vector3(0, 0, 0.03)), Vector2(0.78, 1.03), Color.WHITE, K.PACK, tile)


static func environment(k) -> void:
	# --- dis zemin: cimen, kaldirim (seramik), yol
	k.flat_rect(-70, -50, 70, 80, -0.06, Color(0.42, 0.58, 0.38), K.PLASTER)
	k.flat_rect(-11, -8.5, 11, 13, -0.03, Color(0.78, 0.76, 0.72), K.FLOOR)
	k.flat_rect(-70, 13, 70, 40, -0.02, Color(0.20, 0.21, 0.24), K.PLASTER, 4.0)
	for i in range(-12, 13):
		k.flat_rect(float(i) * 4.0, 25.8, float(i) * 4.0 + 2.0, 26.1, -0.01, Color(0.95, 0.85, 0.3), K.MATTE)
	k.bbox(tf(Vector3(0, 0.07, 13.0)), Vector3(40, 0.14, 0.3), Color(0.72, 0.72, 0.7), K.PLASTER, 0.02)
	# --- bina zemini: beton + parlak seramik (giris, kasa, koridor seritleri)
	k.flat_rect(-7, -6.5, 7, 7.5, 0.0, Color(0.55, 0.55, 0.57), K.PLASTER, 2.0)
	k.flat_rect(-7, 2.9, 7, 7.5, 0.012, Color(1, 1, 1), K.FLOOR)
	for zz in [3.05, 4.15]:
		k.flat_rect(-6.9, zz, 6.9, zz + 0.1, 0.016, Color(0.18, 0.60, 0.64), K.PLASTER)
	k.flat_rect(-6.9, 5.0, 6.9, 5.1, 0.016, Color(0.9, 0.65, 0.2), K.PLASTER)
	# --- duvarlar (siva + lambri + cita + kurdele)
	k.bbox(tf(Vector3(0, 2.3, -6.65)), Vector3(14.6, 4.6, 0.3), CREAM, K.PLASTER, 0.02)
	k.bbox(tf(Vector3(0, 0.55, -6.47)), Vector3(14.2, 1.1, 0.06), TEAL, K.PLASTIC, 0.01)
	k.bbox(tf(Vector3(0, 1.12, -6.44)), Vector3(14.2, 0.07, 0.1), Color(0.95, 0.8, 0.6), K.WOOD, 0.01)
	k.box(tf(Vector3(0, 0.1, -6.46)), Vector3(14.2, 0.2, 0.04), CHAR, K.MATTE)
	k.bbox(tf(Vector3(0, 4.64, -6.6)), Vector3(14.8, 0.1, 0.5), WHITE, K.PLASTER, 0.02)
	k.box(tf(Vector3(0, 4.52, -6.38)), Vector3(14.0, 0.05, 0.05), WARM, K.UNLIT)
	k.bbox(tf(Vector3(-7.15, 2.0, 0.5)), Vector3(0.3, 4.0, 14.3), CREAM, K.PLASTER, 0.02)
	k.bbox(tf(Vector3(-6.98, 0.55, 0.5)), Vector3(0.06, 1.1, 14.0), TEAL, K.PLASTIC, 0.01)
	k.bbox(tf(Vector3(-6.95, 1.12, 0.5)), Vector3(0.1, 0.07, 14.0), Color(0.95, 0.8, 0.6), K.WOOD, 0.01)
	k.bbox(tf(Vector3(-7.15, 4.04, 0.5)), Vector3(0.5, 0.1, 14.8), WHITE, K.PLASTER, 0.02)
	k.box(tf(Vector3(-6.92, 3.92, 0.5)), Vector3(0.05, 0.05, 14.0), WARM, K.UNLIT)
	# --- tavan: havalandirma borulari + sprinkler (duvar ustu, gorusu kapatmaz)
	k.cyl(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 4.2, -6.2)), 0.18, 13.6, Color(0.82, 0.84, 0.88), K.METAL, 10)
	k.cyl(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-6.7, 4.2, 0.5)), 0.18, 13.6, Color(0.82, 0.84, 0.88), K.METAL, 10)
	for i in 5:
		k.box(tf(Vector3(-6.0 + 3.0 * float(i), 4.2, -6.2)), Vector3(0.12, 0.4, 0.4), STEEL, K.METAL)
	# --- on alcak duvar + cam korkuluk
	k.bbox(tf(Vector3(-7.05, 0.48, 7.6)), Vector3(0.5, 0.96, 0.22), CREAM, K.PLASTER, 0.02)
	k.bbox(tf(Vector3(1.25, 0.48, 7.6)), Vector3(12.1, 0.96, 0.22), CREAM, K.PLASTER, 0.02)
	k.bbox(tf(Vector3(7.1, 0.48, 0.55)), Vector3(0.22, 0.96, 14.3), CREAM, K.PLASTER, 0.02)
	k.bbox(tf(Vector3(1.25, 0.98, 7.6)), Vector3(12.1, 0.05, 0.26), TEAL, K.PLASTIC, 0.01)
	k.bbox(tf(Vector3(7.1, 0.98, 0.55)), Vector3(0.26, 0.05, 14.3), TEAL, K.PLASTIC, 0.01)
	k.panel(tf(Vector3(1.25, 1.5, 7.6)), Vector2(12.1, 1.0), Color(0.8, 0.92, 1.0, 0.12), K.GLASS)
	k.panel(tf(Vector3(7.1, 1.5, 0.55), 90), Vector2(14.3, 1.0), Color(0.8, 0.92, 1.0, 0.12), K.GLASS)
	# --- kapi: metal kasa + otomatik cam
	for px in [-6.8, -4.8]:
		k.bbox(tf(Vector3(px, 1.35, 7.6)), Vector3(0.14, 2.7, 0.3), CHAR, K.METAL, 0.02)
	k.bbox(tf(Vector3(-5.8, 2.75, 7.6)), Vector3(2.14, 0.3, 0.3), Color(0.15, 0.55, 0.30), K.GLOSS, 0.03)
	k.label("AÇIK", Vector3(-5.8, 2.75, 7.78), 40, Color.WHITE)
	k.bbox(tf(Vector3(-5.8, 0.03, 8.4)), Vector3(1.8, 0.04, 1.0), Color(0.16, 0.18, 0.24), K.MATTE, 0.01)
	# --- ana tabela: arka duvarin ustunde (kameraya donuk, buyuk ve okunakli)
	k.bbox(tf(Vector3(0, 4.1, -6.4)), Vector3(4.6, 0.55, 0.12), Color(0.10, 0.36, 0.42), K.GLOSS, 0.03)
	k.panel(tf(Vector3(0, 4.1, -6.335)), Vector2(4.4, 0.45), Color(0.13, 0.45, 0.52), K.UNLIT)
	k.label("IDLE MARKET", Vector3(0, 4.1, -6.33), 56, Color(1.0, 0.95, 0.8))
	# --- sol duvar: pencereler, saat, afisler, TV, yangin tupu, kamera
	for wz in [-4.3, 5.2]:
		k.bbox(tf(Vector3(-6.97, 2.3, wz)), Vector3(0.12, 1.5, 2.0), WHITE, K.PLASTIC, 0.02)
		k.box(tf(Vector3(-6.9, 2.3, wz)), Vector3(0.04, 1.25, 1.75), Color(0.76, 0.89, 1.0), K.UNLIT)
		k.box(tf(Vector3(-6.88, 2.3, wz)), Vector3(0.04, 1.25, 0.05), WHITE, K.PLASTIC)
		k.box(tf(Vector3(-6.88, 2.3, wz)), Vector3(0.04, 0.05, 1.75), WHITE, K.PLASTIC)
		k.bbox(tf(Vector3(-6.85, 1.52, wz)), Vector3(0.2, 0.05, 2.1), Color(0.95, 0.8, 0.6), K.WOOD, 0.01)
	k.cyl(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-6.93, 3.3, -2.2)), 0.42, 0.06, WHITE, K.GLOSS, 16)
	k.box(tf(Vector3(-6.9, 3.3, -2.2)), Vector3(0.02, 0.3, 0.03), Color(0.1, 0.1, 0.1), K.UNLIT)
	k.box(tf(Vector3(-6.9, 3.3, -2.12)), Vector3(0.02, 0.03, 0.22), Color(0.1, 0.1, 0.1), K.UNLIT)
	_poster(k, Vector3(-6.9, 2.3, -0.6), 90, 58)
	_poster(k, Vector3(-6.9, 2.3, 1.0), 90, 59)
	_poster(k, Vector3(-6.9, 2.3, 2.6), 90, 60)
	k.bbox(tf(Vector3(-6.9, 2.6, 3.9)), Vector3(0.08, 0.8, 1.4), CHAR, K.GLOSS, 0.02)
	k.panel(tf(Vector3(-6.85, 2.6, 3.9), 90), Vector2(1.3, 0.7), Color(0.95, 0.6, 0.2), K.UNLIT)
	k.cylp(Vector3(-6.75, 0.6, 1.9), 0.09, 0.5, Color(0.85, 0.15, 0.15), K.PLASTIC, 8)
	k.sphere(tf(Vector3(-6.8, 3.7, 6.5)), 0.14, Color(0.15, 0.15, 0.18), K.GLOSS, 8, 5)
	# --- aydinlatma havuzlari (ucuz sahte isik; gercek isik eklenmez)
	for lz in [-1.8, 3.6, 5.8]:
		for lx in [-4.6, 0.0, 4.6]:
			k.quad_flat(Vector3(lx, 0.03, lz + 0.3), Vector2(5.2, 3.8), Color(1.0, 0.9, 0.68, 0.13), K.GLOW)
	for wz in [-4.3, 5.2]:
		k.quad_flat(Vector3(-5.2, 0.03, wz), Vector2(3.4, 3.8), Color(0.85, 0.93, 1.0, 0.10), K.GLOW)
	# --- temas golgeleri (AO): duvar diplerinde koyu gecis seritleri
	k.quad_flat(Vector3(0, 0.02, -6.1), Vector2(15.0, 1.4), Color(0, 0, 0, 0.30), K.SHADOW)
	k.quad_flat(Vector3(-6.6, 0.02, 0.5), Vector2(1.4, 15.0), Color(0, 0, 0, 0.30), K.SHADOW)
	# --- aksesuarlar
	for i in 3:
		cart(k, Vector3(-6.4, 0.0, 4.5 + 0.6 * float(i)), 90)
	basket_stack(k, Vector3(-6.45, 0.0, 3.6), 4)
	plant(k, Vector3(-6.5, 0.0, 7.0))
	plant(k, Vector3(6.6, 0.0, 7.0))
	plant(k, Vector3(6.55, 0.0, -0.9))
	_decor(k)
	# --- disarisi
	tree(k, Vector3(-9.2, 0.0, 9.5))
	tree(k, Vector3(9.5, 0.0, 10.0))
	k.bbox(tf(Vector3(3.5, 0.45, 10.0)), Vector3(1.6, 0.1, 0.5), Color(0.95, 0.8, 0.6), K.WOOD, 0.015)
	k.bbox(tf(Vector3(3.5, 0.22, 10.0)), Vector3(1.4, 0.44, 0.4), CHAR, K.METAL, 0.02)
	k.bbox(tf(Vector3(-8.4, 1.7, 9.0)), Vector3(0.7, 3.4, 0.4), Color(0.12, 0.40, 0.46), K.GLOSS, 0.04)
	k.panel(tf(Vector3(-8.4, 2.5, 9.22)), Vector2(0.6, 1.2), Color(0.95, 0.85, 0.5), K.UNLIT)
	k.cylp(Vector3(8.0, 2.0, 8.8), 0.07, 4.0, CHAR, K.METAL, 6)
	k.spherep(Vector3(8.0, 4.1, 8.8), 0.2, Color(1.0, 0.95, 0.75), K.UNLIT, 6, 4)



## Bos gorunen alanlari dolduran dekor ve stok detaylari (dusuk poligon).
static func _decor(k) -> void:
	# arka duvar: reyon arasi afisler
	for sx in [-2.3, 2.3]:
		_poster(k, Vector3(sx, 2.3, -6.4), 0, 61 if sx < 0.0 else 59)
	# dergilik / gazete rafi (sag serit)
	k.bbox(tf(Vector3(6.65, 0.6, 2.4), -90), Vector3(0.5, 1.2, 0.3), STEEL, K.METAL, 0.02)
	for i in 4:
		k.bbox(tf(Vector3(6.55, 0.3 + 0.26 * float(i), 2.4), -90), Vector3(0.44, 0.2, 0.03), Color.WHITE, K.PACK, 0.005, 10 + i * 2)
	# cop kutulari
	k.cylp(Vector3(6.7, 0.35, -2.7), 0.2, 0.7, Color(0.35, 0.37, 0.42), K.PLASTIC, 8)
	k.cylp(Vector3(6.7, 0.72, -2.7), 0.21, 0.05, Color(0.2, 0.2, 0.24), K.PLASTIC, 8)
	k.cylp(Vector3(6.7, 0.35, -3.2), 0.2, 0.7, Color(0.2, 0.55, 0.3), K.PLASTIC, 8)
	k.cylp(Vector3(6.7, 0.72, -3.2), 0.21, 0.05, Color(0.12, 0.35, 0.2), K.PLASTIC, 8)
	# karton standi (sol serit)
	k.bbox(tf(Vector3(-6.75, 0.75, -0.2)), Vector3(0.62, 1.5, 0.04), Color.WHITE, K.PACK, 0.006, 60)
	k.box(tfr(Vector3(-6.75, 0.5, -0.38), -18, 0, 0), Vector3(0.04, 1.0, 0.04), Color(0.7, 0.55, 0.35), K.MATTE, false)
	# kaygan zemin uyari levhasi (A tipi)
	k.box(tfr(Vector3(2.3, 0.3, 2.62), -14, 0, 0), Vector3(0.34, 0.6, 0.02), Color(0.98, 0.82, 0.12), K.PLASTIC, false)
	k.box(tfr(Vector3(2.3, 0.3, 2.78), 14, 0, 0), Vector3(0.34, 0.6, 0.02), Color(0.98, 0.82, 0.12), K.PLASTIC, false)
	k.box(tfr(Vector3(2.3, 0.35, 2.62), -14, 0, 0), Vector3(0.2, 0.2, 0.025), Color(0.15, 0.15, 0.15), K.MATTE, false)
	# arka depo: paletler + koliler
	k.bbox(tf(Vector3(-6.5, 0.07, -4.5)), Vector3(1.0, 0.12, 0.8), Color(0.85, 0.7, 0.5), K.WOOD, 0.01)
	k.bbox(tf(Vector3(-6.6, 0.38, -4.5), 8), Vector3(0.6, 0.4, 0.5), Color(0.78, 0.62, 0.42), K.MATTE, 0.012)
	k.bbox(tf(Vector3(-6.3, 0.34, -4.4), -10), Vector3(0.5, 0.32, 0.45), Color(0.74, 0.58, 0.38), K.MATTE, 0.012)
	k.bbox(tf(Vector3(6.4, 0.07, -4.5)), Vector3(1.0, 0.12, 0.8), Color(0.85, 0.7, 0.5), K.WOOD, 0.01)
	P.place(k, "water_pack", Vector3(6.4, 0.13, -4.5), 3, 1)
	P.place(k, "water_pack", Vector3(6.4, 0.51, -4.5), 4, 1)
	# giriste el dezenfektani
	k.bbox(tf(Vector3(-4.45, 0.55, 6.9)), Vector3(0.14, 1.1, 0.14), STEEL, K.METAL, 0.01)
	k.bbox(tf(Vector3(-4.45, 1.0, 6.9)), Vector3(0.2, 0.28, 0.16), Color(0.92, 0.94, 0.96), K.PLASTIC, 0.02)
	k.box(tf(Vector3(-4.45, 1.04, 7.0)), Vector3(0.1, 0.06, 0.01), Color(0.3, 0.7, 0.9), K.UNLIT, false)
	# ek bitkiler
	plant(k, Vector3(6.65, 0.0, -5.6))
	plant(k, Vector3(-6.65, 0.0, -5.6))
	# koridor yer isaretleri (yon oklari)
	for ax in [-2.3, 2.3]:
		k.box(tf(Vector3(ax, 0.016, 0.6)), Vector3(0.12, 0.004, 0.5), Color(0.18, 0.60, 0.64), K.PLASTIC, false)
		k.box(tf(Vector3(ax - 0.1, 0.016, 0.45), 40), Vector3(0.08, 0.004, 0.22), Color(0.18, 0.60, 0.64), K.PLASTIC, false)
		k.box(tf(Vector3(ax + 0.1, 0.016, 0.45), -40), Vector3(0.08, 0.004, 0.22), Color(0.18, 0.60, 0.64), K.PLASTIC, false)
