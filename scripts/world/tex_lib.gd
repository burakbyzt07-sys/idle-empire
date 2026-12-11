extends RefCounted
## Prosedurel PBR dokulari (v2.2): seramik zemin, ahsap, fircalanmis metal, siva ve
## 64 tasarimli ambalaj/afis atlasi (8x8 kutu, 512x512). Harici dosya yok; ilk istekte uretilir.

const ATLAS_N := 8
const TILE_PX := 64

# Atlas gruplari (baslangic, adet): ayni urunun farkli tasarimlari
const G_CAN := Vector2i(0, 10)
const G_BOX := Vector2i(10, 12)
const G_BAG := Vector2i(22, 10)
const G_CARTON := Vector2i(32, 6)
const G_LABEL := Vector2i(38, 6)
const T_MELON := 44
const G_PIZZA := Vector2i(45, 3)
const G_ICE := Vector2i(48, 4)
const G_BUTTER := Vector2i(52, 2)
const G_CANFOOD := Vector2i(54, 4)
const G_POSTER := Vector2i(58, 4)
const T_SACK := 62

static var _tex: Dictionary = {}
static var _tile_cols: Array = []
static var _ready_flag := false


static func get_tex(key: String) -> Texture2D:
	if not _ready_flag:
		_generate()
	return _tex[key]


static func tile(group: Vector2i, v: int) -> int:
	return group.x + absi(v) % group.y


static func tile_color(t: int) -> Color:
	if not _ready_flag:
		_generate()
	return _tile_cols[t]


static func tile_rect(t: int) -> Rect2:
	var n := ATLAS_N
	var e := 0.6 / float(n * TILE_PX)
	return Rect2(float(t % n) / float(n) + e, float(t / n) / float(n) + e, 1.0 / float(n) - 2.0 * e, 1.0 / float(n) - 2.0 * e)


static func _generate() -> void:
	_ready_flag = true
	_gen_floor()
	_gen_wood()
	_gen_metal()
	_gen_plaster()
	_gen_atlas()


static func _tex_of(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _noise_img(freq: float, seed: int, w: int, h: int) -> Image:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.seed = seed
	return n.get_seamless_image(w, h)


static func _normal_from_height(hm: PackedFloat32Array, n: int, strength: float) -> Image:
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var dx := hm[y * n + (x + 1) % n] - hm[y * n + (x - 1 + n) % n]
			var dy := hm[((y + 1) % n) * n + x] - hm[((y - 1 + n) % n) * n + x]
			var v := Vector3(-dx * strength, -dy * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, 1.0))
	return img


## 4x4 seramik (her kare ~50 cm), karoya ozgu ton farki, damarlar, parlak yuzey, derz normal haritasi.
static func _gen_floor() -> void:
	var n := 128
	var tp := 32
	var alb := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rgh := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var hm := PackedFloat32Array()
	hm.resize(n * n)
	var nz := _noise_img(0.03, 7, n, n)
	var vn := _noise_img(0.08, 11, n, n)
	for y in n:
		for x in n:
			var tx := x / tp
			var ty := y / tp
			var lx := x % tp
			var ly := y % tp
			var edge := mini(mini(lx, tp - 1 - lx), mini(ly, tp - 1 - ly))
			var tint := (fposmod(sin(float(tx) * 12.9898 + float(ty) * 78.233) * 43758.5453, 1.0) - 0.5) * 0.07
			var base := Color(0.91 + tint, 0.90 + tint, 0.86 + tint)
			var v := (nz.get_pixel(x, y).r - 0.5) * 0.06
			var vein := smoothstep(0.0, 0.09, absf(vn.get_pixel(x, y).r - 0.5))
			var c := Color(base.r + v - (1.0 - vein) * 0.05, base.g + v - (1.0 - vein) * 0.05, base.b + v - (1.0 - vein) * 0.04)
			var r := 0.15 + (1.0 - vein) * 0.05
			if edge < 1:
				c = Color(0.55, 0.56, 0.58)
				r = 0.92
			hm[y * n + x] = clampf(float(edge) / 2.0, 0.0, 1.0)
			alb.set_pixel(x, y, c)
			rgh.set_pixel(x, y, Color(r, r, r, 1.0))
	_tex["floor_a"] = _tex_of(alb)
	_tex["floor_r"] = _tex_of(rgh)
	_tex["floor_n"] = _tex_of(_normal_from_height(hm, n, 2.4))


static func _gen_wood() -> void:
	var n := 128
	var g := _noise_img(0.035, 21, n, n)
	var alb := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var hm := PackedFloat32Array()
	hm.resize(n * n)
	var dark := Color(0.50, 0.32, 0.19)
	var light := Color(0.78, 0.56, 0.34)
	for y in n:
		for x in n:
			var gv := g.get_pixel(x, (y * 4) % n).r
			var ring := sin(float(y) * 0.30 + gv * 8.0) * 0.5 + 0.5
			var t := clampf(gv * 0.9 + ring * 0.25, 0.0, 1.0)
			alb.set_pixel(x, y, dark.lerp(light, t))
			hm[y * n + x] = ring * 0.6 + gv * 0.4
	_tex["wood_a"] = _tex_of(alb)
	_tex["wood_n"] = _tex_of(_normal_from_height(hm, n, 0.8))


static func _gen_metal() -> void:
	var n := 64
	var g := _noise_img(0.2, 31, n, n)
	var rgh := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var hm := PackedFloat32Array()
	hm.resize(n * n)
	for y in n:
		var line := g.get_pixel(0, y).r
		for x in n:
			var v := line * 0.8 + g.get_pixel(x, y).r * 0.2
			var r := 0.26 + v * 0.26
			rgh.set_pixel(x, y, Color(r, r, r, 1.0))
			hm[y * n + x] = v
	_tex["metal_r"] = _tex_of(rgh)
	_tex["metal_n"] = _tex_of(_normal_from_height(hm, n, 0.6))


static func _gen_plaster() -> void:
	var n := 128
	var g := _noise_img(0.12, 41, n, n)
	var alb := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var hm := PackedFloat32Array()
	hm.resize(n * n)
	for y in n:
		for x in n:
			var v := g.get_pixel(x, y).r
			var c := 0.97 + (v - 0.5) * 0.06
			alb.set_pixel(x, y, Color(c, c, c, 1.0))
			hm[y * n + x] = v
	_tex["plaster_a"] = _tex_of(alb)
	_tex["plaster_n"] = _tex_of(_normal_from_height(hm, n, 0.7))


# ---------------------------------------------------------------- Ambalaj atlasi

static func _R(ox: int, oy: int, x: int, y: int, w: int, h: int) -> Rect2i:
	return Rect2i(ox + x, oy + y, w, h)


static func _grad(img: Image, ox: int, oy: int, x0: int, y0: int, w: int, h: int, c0: Color, c1: Color, hl: float = 0.0) -> void:
	for y in h:
		var c := c0.lerp(c1, float(y) / float(maxi(h - 1, 1)))
		img.fill_rect(_R(ox, oy, x0, y0 + y, w, 1), c)
		if hl > 0.0:
			img.fill_rect(_R(ox, oy, x0 + int(float(w) * 0.16), y0 + y, maxi(2, int(float(w) * 0.1)), 1), c.lerp(Color.WHITE, hl))


static func _disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
					img.set_pixel(x, y, col)


static func _diamond(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var half := r - absi(dy)
		img.fill_rect(Rect2i(cx - half, cy + dy, half * 2 + 1, 1), col)


static func _bars(img: Image, ox: int, oy: int, x: int, y: int, w: int, n: int, col: Color, rng: RandomNumberGenerator) -> void:
	for i in n:
		var ln := int(float(w) * rng.randf_range(0.5, 1.0))
		img.fill_rect(_R(ox, oy, x + (w - ln) / 2, y + i * 5, ln, 2), col)


static func _gen_atlas() -> void:
	var size := ATLAS_N * TILE_PX
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.8, 0.8))
	_tile_cols.resize(ATLAS_N * ATLAS_N)
	for idx in ATLAS_N * ATLAS_N:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (idx + 3)
		var ox := (idx % ATLAS_N) * TILE_PX
		var oy := (idx / ATLAS_N) * TILE_PX
		var h := fposmod(float(idx) * 0.381966 + rng.randf() * 0.04, 1.0)
		var base := Color.from_hsv(h, rng.randf_range(0.62, 0.88), rng.randf_range(0.74, 0.92))
		_tile_cols[idx] = base
		if idx < 10:
			_t_can(img, ox, oy, rng, base)
		elif idx < 22:
			_t_box(img, ox, oy, rng, base)
		elif idx < 32:
			_t_bag(img, ox, oy, rng, base)
		elif idx < 38:
			base = Color.from_hsv(h, rng.randf_range(0.5, 0.75), rng.randf_range(0.8, 0.95))
			_tile_cols[idx] = base
			_t_carton(img, ox, oy, rng, base)
		elif idx < 44:
			base = Color.from_hsv(h, rng.randf_range(0.5, 0.8), rng.randf_range(0.75, 0.95))
			_tile_cols[idx] = base
			_t_label(img, ox, oy, rng, base)
		elif idx == 44:
			_tile_cols[idx] = Color(0.18, 0.55, 0.25)
			img.fill_rect(_R(ox, oy, 0, 0, 64, 64), Color(0.12, 0.42, 0.18))
			for k in 8:
				var wob := int(sin(float(k) * 1.7) * 3.0)
				img.fill_rect(_R(ox, oy, k * 8 + wob, 0, 4, 64), Color(0.45, 0.72, 0.38))
		elif idx < 48:
			_tile_cols[idx] = Color(0.8, 0.15, 0.1)
			img.fill_rect(_R(ox, oy, 0, 0, 64, 64), Color(0.78, 0.14, 0.10))
			_disc(img, ox + 32, oy + 32, 23, Color(0.96, 0.80, 0.30))
			for k in 7:
				_disc(img, ox + 20 + rng.randi() % 25, oy + 20 + rng.randi() % 25, 3, Color(0.75, 0.15, 0.1))
			img.fill_rect(_R(ox, oy, 0, 0, 64, 7), Color(1.0, 0.85, 0.25))
		elif idx < 52:
			var ic := Color.from_hsv(fposmod(h + 0.9, 1.0), 0.35, 0.97)
			_tile_cols[idx] = Color(0.98, 0.93, 0.84)
			img.fill_rect(_R(ox, oy, 0, 0, 64, 64), Color(0.98, 0.93, 0.84))
			img.fill_rect(_R(ox, oy, 0, 0, 64, 18), ic.darkened(0.15))
			_disc(img, ox + 32, oy + 40, 14, ic)
			_disc(img, ox + 32, oy + 28, 9, ic.lightened(0.2))
		elif idx < 54:
			_tile_cols[idx] = Color(0.98, 0.88, 0.40)
			_grad(img, ox, oy, 0, 0, 64, 64, Color(0.99, 0.92, 0.5), Color(0.96, 0.82, 0.3))
			img.fill_rect(_R(ox, oy, 0, 22, 64, 20), Color(0.95, 0.95, 0.97) if idx == 52 else Color(0.3, 0.55, 0.85))
			_bars(img, ox, oy, 10, 46, 44, 2, Color(0.5, 0.35, 0.1), rng)
		elif idx < 58:
			_tile_cols[idx] = Color(0.78, 0.80, 0.84)
			_grad(img, ox, oy, 0, 0, 64, 64, Color(0.88, 0.89, 0.92), Color(0.62, 0.64, 0.68), 0.3)
			img.fill_rect(_R(ox, oy, 0, 14, 64, 36), base.darkened(0.05))
			_disc(img, ox + 32, oy + 32, 11, Color(0.97, 0.9, 0.7))
			_disc(img, ox + 32, oy + 32, 6, base.lightened(0.15))
		elif idx < 62:
			_tile_cols[idx] = Color(0.97, 0.93, 0.82)
			img.fill_rect(_R(ox, oy, 0, 0, 64, 64), Color(0.97, 0.93, 0.82))
			_t_poster(img, ox, oy, idx - 58)
		elif idx == 62:
			_tile_cols[idx] = Color(0.72, 0.60, 0.42)
			img.fill_rect(_R(ox, oy, 0, 0, 64, 64), Color(0.72, 0.60, 0.42))
			for k in 6:
				img.fill_rect(_R(ox, oy, 0, k * 11, 64, 2), Color(0.58, 0.47, 0.32))
		else:
			_tile_cols[idx] = Color(0.75, 0.77, 0.8)
			_grad(img, ox, oy, 0, 0, 64, 64, Color(0.86, 0.87, 0.9), Color(0.6, 0.62, 0.66), 0.2)
	_tex["atlas"] = _tex_of(img)


static func _t_can(img: Image, ox: int, oy: int, rng: RandomNumberGenerator, base: Color) -> void:
	var acc := Color.from_hsv(fposmod(base.h + 0.5, 1.0), 0.55, 0.97)
	_grad(img, ox, oy, 0, 0, 64, 64, base.lightened(0.1), base.darkened(0.2), 0.22)
	_grad(img, ox, oy, 0, 0, 64, 9, Color(0.9, 0.91, 0.94), Color(0.62, 0.64, 0.68))
	_grad(img, ox, oy, 0, 55, 64, 9, Color(0.62, 0.64, 0.68), Color(0.88, 0.89, 0.92))
	var style := rng.randi() % 3
	if style == 0:
		_disc(img, ox + 32, oy + 30, 15, Color(1, 1, 1))
		_disc(img, ox + 32, oy + 30, 10, base)
		img.fill_rect(_R(ox, oy, 12, 28, 40, 5), Color(1, 1, 1))
	elif style == 1:
		for y in range(16, 44):
			img.fill_rect(_R(ox, oy, (y - 16) * 2, y, 24, 1), acc)
	else:
		_diamond(img, ox + 32, oy + 28, 16, acc)
		_disc(img, ox + 32, oy + 28, 7, base)
	_bars(img, ox, oy, 12, 44, 40, 2, Color(1, 1, 1, 1), rng)


static func _t_box(img: Image, ox: int, oy: int, rng: RandomNumberGenerator, base: Color) -> void:
	var acc := Color.from_hsv(fposmod(base.h + 0.5, 1.0), 0.7, 0.92)
	var plate := Color(1.0, 0.95, 0.85)
	_grad(img, ox, oy, 0, 0, 64, 64, base.lightened(0.12), base.darkened(0.14))
	img.fill_rect(_R(ox, oy, 0, 0, 64, 14), acc)
	_bars(img, ox, oy, 8, 3, 48, 2, Color(1, 1, 1), rng)
	if rng.randi() % 2 == 0:
		_disc(img, ox + 32, oy + 38, 16, plate)
		for k in 6:
			_disc(img, ox + 24 + rng.randi() % 17, oy + 30 + rng.randi() % 17, 3, base.darkened(0.2))
	else:
		_diamond(img, ox + 32, oy + 38, 17, plate)
		_diamond(img, ox + 32, oy + 38, 9, acc)
	img.fill_rect(_R(ox, oy, 0, 56, 64, 8), acc.darkened(0.1))


static func _t_bag(img: Image, ox: int, oy: int, rng: RandomNumberGenerator, base: Color) -> void:
	var acc := Color.from_hsv(fposmod(base.h + 0.45, 1.0), 0.75, 0.95)
	var acc2 := Color(1.0, 0.94, 0.7)
	_grad(img, ox, oy, 0, 0, 64, 64, base.lightened(0.1), base.darkened(0.15), 0.18)
	img.fill_rect(_R(ox, oy, 0, 0, 64, 5), base.darkened(0.3))
	for x in range(0, 64, 8):
		img.fill_rect(_R(ox, oy, x, 46 + ((x / 8) % 2) * 3, 8, 18), acc)
	_disc(img, ox + 32, oy + 26, 17, acc2)
	_disc(img, ox + 32, oy + 26, 11, base)
	for k in 8:
		_disc(img, ox + 6 + rng.randi() % 52, oy + 8 + rng.randi() % 36, 2, acc2)


static func _t_carton(img: Image, ox: int, oy: int, rng: RandomNumberGenerator, base: Color) -> void:
	var white := Color(0.97, 0.97, 0.98)
	img.fill_rect(_R(ox, oy, 0, 0, 64, 64), white)
	img.fill_rect(_R(ox, oy, 0, 0, 64, 26), base)
	for x in range(0, 64, 8):
		img.fill_rect(_R(ox, oy, x, 26, 8, 3 + ((x / 8) % 2) * 3), base)
	_disc(img, ox + 32, oy + 46, 12, base.lightened(0.25))
	_disc(img, ox + 32, oy + 46, 7, base)
	_bars(img, ox, oy, 12, 7, 40, 2, Color(1, 1, 1), rng)
	img.fill_rect(_R(ox, oy, 0, 60, 64, 4), base.darkened(0.1))


static func _t_label(img: Image, ox: int, oy: int, rng: RandomNumberGenerator, base: Color) -> void:
	var acc := Color.from_hsv(fposmod(base.h + 0.5, 1.0), 0.6, 0.95)
	img.fill_rect(_R(ox, oy, 0, 0, 64, 64), base.lightened(0.35))
	img.fill_rect(_R(ox, oy, 0, 14, 64, 36), base)
	_disc(img, ox + 32, oy + 32, 12, Color(1, 1, 1))
	_disc(img, ox + 32, oy + 32, 7, acc)
	img.fill_rect(_R(ox, oy, 0, 12, 64, 2), Color(1, 1, 1))
	img.fill_rect(_R(ox, oy, 0, 50, 64, 2), Color(1, 1, 1))


static func _t_poster(img: Image, ox: int, oy: int, v: int) -> void:
	if v == 0:
		_disc(img, ox + 32, oy + 36, 20, Color(0.85, 0.16, 0.14))
		_disc(img, ox + 40, oy + 12, 6, Color(0.3, 0.65, 0.25))
		img.fill_rect(_R(ox, oy, 30, 10, 3, 10), Color(0.4, 0.25, 0.1))
	elif v == 1:
		_disc(img, ox + 32, oy + 32, 24, Color(0.85, 0.15, 0.18))
		img.fill_rect(_R(ox, oy, 14, 28, 36, 8), Color(1, 1, 1))
		_disc(img, ox + 20, oy + 18, 4, Color(1.0, 0.85, 0.2))
		_disc(img, ox + 44, oy + 46, 4, Color(1.0, 0.85, 0.2))
	elif v == 2:
		_disc(img, ox + 32, oy + 32, 22, Color(0.20, 0.55, 0.40))
		_disc(img, ox + 32, oy + 32, 14, Color(0.45, 0.82, 0.45))
		img.fill_rect(_R(ox, oy, 31, 14, 3, 36), Color(0.2, 0.55, 0.4))
	else:
		img.fill_rect(_R(ox, oy, 10, 14, 44, 36), Color(0.20, 0.45, 0.75))
		_disc(img, ox + 20, oy + 24, 4, Color(1, 1, 1))
		img.fill_rect(_R(ox, oy, 26, 30, 22, 8), Color(1.0, 0.85, 0.2))
