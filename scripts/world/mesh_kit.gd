extends RefCounted
## Vertex-renkli + PBR dokulu, cok yuzeyli prosedurel mesh olusturucu (v2.1).
## Statik geometri birkac draw call'a birlestirilir. On yuz sargisi _tri() ile otomatik duzeltilir.

const TexLib = preload("res://scripts/world/tex_lib.gd")

enum { MATTE, GLOSS, UNLIT, FLOOR, WOOD, METAL, PLASTER, PACK, PLASTIC, GLASS, GLOW, SHADOW }
const LAYER_COUNT := 12
const SOLID_LAYERS := [0, 1, 2, 3, 4, 5, 6, 7, 8]
const FX_LAYERS := [9, 10, 11]
const UV_SCALE := {WOOD: 0.9, METAL: 1.2, PLASTER: 0.45, FLOOR: 0.5}

const FACES := [
	[Vector3(1, 0, 0), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1)],
	[Vector3(-1, 0, 0), Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)],
	[Vector3(0, 1, 0), Vector3(-1, 1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
	[Vector3(0, -1, 0), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)],
	[Vector3(0, 0, 1), Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)],
	[Vector3(0, 0, -1), Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1)],
]

static var _materials: Dictionary = {}
static var _radial_tex: Texture2D = null

var _st: Array = []
var labels: Array = []


func _init() -> void:
	_st.resize(LAYER_COUNT)


# ---------------------------------------------------------------- Materyaller (PBR)

static func get_material(layer: int) -> Material:
	if _materials.has(layer):
		return _materials[layer]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match layer:
		MATTE:
			m.roughness = 0.85
		GLOSS:
			m.roughness = 0.28
			m.metallic = 0.15
			m.metallic_specular = 0.7
		PLASTIC:
			m.roughness = 0.32
			m.metallic_specular = 0.65
		UNLIT:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		FLOOR:
			m.albedo_texture = TexLib.get_tex("floor_a")
			m.roughness_texture = TexLib.get_tex("floor_r")
			m.roughness = 1.0
			m.normal_enabled = true
			m.normal_texture = TexLib.get_tex("floor_n")
			m.normal_scale = 1.0
			m.metallic_specular = 0.8
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		WOOD:
			m.albedo_texture = TexLib.get_tex("wood_a")
			m.normal_enabled = true
			m.normal_texture = TexLib.get_tex("wood_n")
			m.roughness = 0.62
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		METAL:
			m.roughness_texture = TexLib.get_tex("metal_r")
			m.roughness = 1.0
			m.metallic = 0.85
			m.normal_enabled = true
			m.normal_texture = TexLib.get_tex("metal_n")
			m.normal_scale = 0.6
		PLASTER:
			m.albedo_texture = TexLib.get_tex("plaster_a")
			m.normal_enabled = true
			m.normal_texture = TexLib.get_tex("plaster_n")
			m.normal_scale = 0.6
			m.roughness = 0.92
		PACK:
			m.albedo_texture = TexLib.get_tex("atlas")
			m.roughness = 0.5
			m.metallic_specular = 0.6
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		GLASS:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic_specular = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.render_priority = 1
		GLOW:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.albedo_texture = _get_radial_tex()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.render_priority = 2
		SHADOW:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_texture = _get_radial_tex()
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.render_priority = 0
	_materials[layer] = m
	return m


static func person_shadow_material() -> Material:
	if _materials.has(100):
		return _materials[100]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _get_radial_tex()
	m.albedo_color = Color(0, 0, 0, 0.5)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[100] = m
	return m


static func _get_radial_tex() -> Texture2D:
	if _radial_tex != null:
		return _radial_tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_radial_tex = t
	return t


# ---------------------------------------------------------------- Dusuk seviye

func _get_st(layer: int) -> SurfaceTool:
	if _st[layer] == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[layer] = st
	return _st[layer]


func _tri(layer: int, p: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> void:
	var cr := (p[1] - p[0]).cross(p[2] - p[0])
	var order := [0, 1, 2]
	if cr.dot(n[0] + n[1] + n[2]) > 0.0:
		order = [0, 2, 1]
	var st := _get_st(layer)
	for i in order:
		st.set_color(c[i])
		st.set_normal(n[i])
		st.set_uv(uv[i])
		st.add_vertex(p[i])


func _quad(layer: int, pa: PackedVector3Array, n: Vector3, ca: PackedColorArray, uvs: PackedVector2Array = PackedVector2Array()) -> void:
	var u := uvs
	if u.size() < 4:
		u = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var na := PackedVector3Array([n, n, n])
	_tri(layer, PackedVector3Array([pa[0], pa[1], pa[2]]), na, PackedColorArray([ca[0], ca[1], ca[2]]), PackedVector2Array([u[0], u[1], u[2]]))
	_tri(layer, PackedVector3Array([pa[0], pa[2], pa[3]]), na, PackedColorArray([ca[0], ca[2], ca[3]]), PackedVector2Array([u[0], u[2], u[3]]))


## Ambalaj atlasi: on yuz icin tam kutu UV'si, diger yuzler icin duz renk ornegi.
func _pack_uv(tile: int, front: bool, corner: Vector2) -> Vector2:
	var r := TexLib.tile_rect(tile)
	if front:
		return Vector2(r.position.x + r.size.x * corner.x, r.position.y + r.size.y * corner.y)
	return Vector2(r.position.x + r.size.x * 0.06, r.position.y + r.size.y * 0.5)


# ---------------------------------------------------------------- Primitifler

func box(xf: Transform3D, size: Vector3, col: Color, layer: int = MATTE, ao: bool = true, skip_bottom: bool = true, tile: int = -1) -> void:
	var h := size * 0.5
	var uvs_scale: float = UV_SCALE.get(layer, 1.0)
	var textured := UV_SCALE.has(layer)
	var o := xf.origin
	var corner_uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for f in FACES:
		var nl: Vector3 = f[0]
		if skip_bottom and nl.y < 0.0:
			continue
		var pa := PackedVector3Array()
		var ca := PackedColorArray()
		var uvs := PackedVector2Array()
		for i in 4:
			var s: Vector3 = f[i + 1]
			var lp := Vector3(s.x * h.x, s.y * h.y, s.z * h.z)
			pa.append(xf * lp)
			var shade := 1.0
			if ao and s.y < 0.0 and nl.y == 0.0:
				shade = 0.78
			ca.append(Color(col.r * shade, col.g * shade, col.b * shade, col.a))
			if layer == PACK and tile >= 0:
				uvs.append(_pack_uv(tile, nl.z > 0.5, corner_uv[i]))
			elif textured:
				var uv := Vector2.ZERO
				if absf(nl.x) > 0.5:
					uv = Vector2(lp.z + o.z, lp.y + o.y)
				elif absf(nl.y) > 0.5:
					uv = Vector2(lp.x + o.x, lp.z + o.z)
				else:
					uv = Vector2(lp.x + o.x, lp.y + o.y)
				uvs.append(uv * uvs_scale)
		_quad(layer, pa, (xf.basis * nl).normalized(), ca, uvs)


func boxp(pos: Vector3, size: Vector3, col: Color, layer: int = MATTE) -> void:
	box(Transform3D(Basis(), pos), size, col, layer)


## Pahli (bevelli) kutu: kenarlari isik yakalar, mobilya ve urun kutulari icin.
func bbox(xf: Transform3D, size: Vector3, col: Color, layer: int = MATTE, bevel: float = 0.02, tile: int = -1) -> void:
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.9)
	var hi := h - Vector3(b, b, b)
	var uvs_scale: float = UV_SCALE.get(layer, 1.0)
	var o := xf.origin
	var flat_uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	if layer == PACK and tile >= 0:
		var p0 := _pack_uv(tile, false, Vector2.ZERO)
		flat_uv = PackedVector2Array([p0, p0, p0, p0])
	# 6 yuz
	for a in 3:
		for sgn in [-1.0, 1.0]:
			var t1 := (a + 1) % 3
			var t2 := (a + 2) % 3
			var c: Array = []
			for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := Vector3.ZERO
				v[a] = sgn * h[a]
				v[t1] = q.x * hi[t1]
				v[t2] = q.y * hi[t2]
				c.append(v)
			var n := Vector3.ZERO
			n[a] = sgn
			var uv := flat_uv
			if layer == PACK and tile >= 0 and a == 2 and sgn > 0.0:
				uv = PackedVector2Array([_pack_uv(tile, true, Vector2(0, 1)), _pack_uv(tile, true, Vector2(1, 1)), _pack_uv(tile, true, Vector2(1, 0)), _pack_uv(tile, true, Vector2(0, 0))])
			elif UV_SCALE.has(layer):
				var arr := PackedVector2Array()
				for v2 in c:
					var vv: Vector3 = v2
					var p2 := Vector2(vv[t1], vv[t2]) + Vector2(o[t1], o[t2])
					arr.append(p2 * uvs_scale)
				uv = arr
			var pa := PackedVector3Array([xf * c[0], xf * c[1], xf * c[2], xf * c[3]])
			_quad(layer, pa, (xf.basis * n).normalized(), _cols(col, 4), uv)
	# 12 kenar pahi
	for pair in [[0, 1], [0, 2], [1, 2]]:
		var a1: int = pair[0]
		var a2: int = pair[1]
		var f: int = 3 - a1 - a2
		for s1 in [-1.0, 1.0]:
			for s2 in [-1.0, 1.0]:
				var v0 := Vector3.ZERO
				v0[a1] = s1 * h[a1]
				v0[a2] = s2 * hi[a2]
				v0[f] = -hi[f]
				var v1 := Vector3.ZERO
				v1[a1] = s1 * hi[a1]
				v1[a2] = s2 * h[a2]
				v1[f] = -hi[f]
				var v2 := v1
				v2[f] = hi[f]
				var v3 := v0
				v3[f] = hi[f]
				var n2 := Vector3.ZERO
				n2[a1] = s1
				n2[a2] = s2
				var pa2 := PackedVector3Array([xf * v0, xf * v1, xf * v2, xf * v3])
				_quad(layer, pa2, (xf.basis * n2).normalized(), _cols(col, 4), flat_uv if not UV_SCALE.has(layer) else PackedVector2Array())
	# 8 kose ucgeni
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var pa3 := PackedVector3Array([
					xf * Vector3(sx * h.x, sy * hi.y, sz * hi.z),
					xf * Vector3(sx * hi.x, sy * h.y, sz * hi.z),
					xf * Vector3(sx * hi.x, sy * hi.y, sz * h.z)])
				var nn := (xf.basis * Vector3(sx, sy, sz)).normalized()
				_tri(layer, pa3, PackedVector3Array([nn, nn, nn]), PackedColorArray([col, col, col]), PackedVector2Array([flat_uv[0], flat_uv[1], flat_uv[2]]))


func _cols(col: Color, n: int) -> PackedColorArray:
	var a := PackedColorArray()
	for i in n:
		a.append(col)
	return a


func frustum(xf: Transform3D, r_bottom: float, r_top: float, height: float, col: Color, layer: int = MATTE, segs: int = 10, cap_top: bool = true) -> void:
	var hh := height * 0.5
	var slope := (r_bottom - r_top) / maxf(height, 0.0001)
	var dark := Color(col.r * 0.82, col.g * 0.82, col.b * 0.82, col.a)
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0 := xf * Vector3(d0.x * r_bottom, -hh, d0.z * r_bottom)
		var b1 := xf * Vector3(d1.x * r_bottom, -hh, d1.z * r_bottom)
		var t1 := xf * Vector3(d1.x * r_top, hh, d1.z * r_top)
		var t0 := xf * Vector3(d0.x * r_top, hh, d0.z * r_top)
		var n0 := (xf.basis * Vector3(d0.x, slope, d0.z)).normalized()
		var n1 := (xf.basis * Vector3(d1.x, slope, d1.z)).normalized()
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		_tri(layer, PackedVector3Array([b0, b1, t1]), PackedVector3Array([n0, n1, n1]), PackedColorArray([dark, dark, col]), PackedVector2Array([Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0)]))
		_tri(layer, PackedVector3Array([b0, t1, t0]), PackedVector3Array([n0, n1, n0]), PackedColorArray([dark, col, col]), PackedVector2Array([Vector2(u0, 1), Vector2(u1, 0), Vector2(u0, 0)]))
		if cap_top and r_top > 0.001:
			var up := (xf.basis * Vector3.UP).normalized()
			_tri(layer, PackedVector3Array([xf * Vector3(0, hh, 0), t0, t1]), PackedVector3Array([up, up, up]), PackedColorArray([col, col, col]), PackedVector2Array([Vector2(0.5, 0.5), Vector2(0, 0), Vector2(1, 0)]))


func cyl(xf: Transform3D, radius: float, height: float, col: Color, layer: int = MATTE, segs: int = 10) -> void:
	frustum(xf, radius, radius, height, col, layer, segs, true)


func cylp(pos: Vector3, radius: float, height: float, col: Color, layer: int = MATTE, segs: int = 10) -> void:
	frustum(Transform3D(Basis(), pos), radius, radius, height, col, layer, segs, true)


## Donel govde: profile = (yaricap, y) noktalari alttan uste. tile>=0 ise ambalaj dokusu sarar.
func lathe(xf: Transform3D, profile: PackedVector2Array, col: Color, layer: int = MATTE, segs: int = 8, tile: int = -1, scl: Vector2 = Vector2.ONE) -> void:
	var n := profile.size()
	var ymin := profile[0].y
	var yr := maxf(profile[n - 1].y - ymin, 0.0001)
	var rect := TexLib.tile_rect(tile) if tile >= 0 else Rect2(0, 0, 1, 1)
	for i in n - 1:
		var p0 := profile[i]
		var p1 := profile[i + 1]
		var nl := Vector2(p1.y - p0.y, -(p1.x - p0.x))
		if nl.length() < 0.00001:
			continue
		nl = nl.normalized()
		var f0 := (p0.y - ymin) / yr
		var f1 := (p1.y - ymin) / yr
		for s in segs:
			var a0 := TAU * float(s) / float(segs)
			var a1 := TAU * float(s + 1) / float(segs)
			var ca := PackedVector3Array()
			var na := PackedVector3Array()
			var col_a := PackedColorArray()
			var uv := PackedVector2Array()
			var combos := [[p0, a0, f0, 0.0], [p0, a1, f0, 1.0], [p1, a1, f1, 1.0], [p1, a0, f1, 0.0]]
			for cb in combos:
				var pp: Vector2 = cb[0]
				var aa: float = cb[1]
				var ff: float = cb[2]
				var uu: float = (float(s) + float(cb[3])) / float(segs)
				ca.append(xf * Vector3(pp.x * cos(aa) * scl.x, pp.y, pp.x * sin(aa) * scl.y))
				na.append((xf.basis * Vector3(nl.x * cos(aa) / scl.x, nl.y, nl.x * sin(aa) / scl.y)).normalized())
				var sh := 0.86 + 0.14 * ff
				col_a.append(Color(col.r * sh, col.g * sh, col.b * sh, col.a))
				uv.append(Vector2(rect.position.x + rect.size.x * uu, rect.position.y + rect.size.y * (1.0 - ff)))
			_tri(layer, PackedVector3Array([ca[0], ca[1], ca[2]]), PackedVector3Array([na[0], na[1], na[2]]), PackedColorArray([col_a[0], col_a[1], col_a[2]]), PackedVector2Array([uv[0], uv[1], uv[2]]))
			_tri(layer, PackedVector3Array([ca[0], ca[2], ca[3]]), PackedVector3Array([na[0], na[2], na[3]]), PackedColorArray([col_a[0], col_a[2], col_a[3]]), PackedVector2Array([uv[0], uv[2], uv[3]]))


func sphere(xf: Transform3D, radius: float, col: Color, layer: int = MATTE, segs: int = 8, rings: int = 5, scl: Vector3 = Vector3.ONE, tile: int = -1) -> void:
	var rect := TexLib.tile_rect(tile) if tile >= 0 else Rect2(0, 0, 1, 1)
	for r in rings:
		var th0 := PI * float(r) / float(rings)
		var th1 := PI * float(r + 1) / float(rings)
		for s in segs:
			var a0 := TAU * float(s) / float(segs)
			var a1 := TAU * float(s + 1) / float(segs)
			var us := [Vector3(sin(th0) * cos(a0), cos(th0), sin(th0) * sin(a0)), Vector3(sin(th0) * cos(a1), cos(th0), sin(th0) * sin(a1)), Vector3(sin(th1) * cos(a1), cos(th1), sin(th1) * sin(a1)), Vector3(sin(th1) * cos(a0), cos(th1), sin(th1) * sin(a0))]
			var uvq := [Vector2(float(s) / float(segs), float(r) / float(rings)), Vector2(float(s + 1) / float(segs), float(r) / float(rings)), Vector2(float(s + 1) / float(segs), float(r + 1) / float(rings)), Vector2(float(s) / float(segs), float(r + 1) / float(rings))]
			var pa := PackedVector3Array()
			var na := PackedVector3Array()
			var ca := PackedColorArray()
			var uv := PackedVector2Array()
			for j in 4:
				var uu: Vector3 = us[j]
				pa.append(xf * (uu * radius * scl))
				na.append((xf.basis * (uu / scl)).normalized())
				var sh := 0.82 + 0.18 * (uu.y * 0.5 + 0.5)
				ca.append(Color(col.r * sh, col.g * sh, col.b * sh, col.a))
				var q: Vector2 = uvq[j]
				uv.append(Vector2(rect.position.x + rect.size.x * q.x, rect.position.y + rect.size.y * q.y))
			_tri(layer, PackedVector3Array([pa[0], pa[1], pa[2]]), PackedVector3Array([na[0], na[1], na[2]]), PackedColorArray([ca[0], ca[1], ca[2]]), PackedVector2Array([uv[0], uv[1], uv[2]]))
			_tri(layer, PackedVector3Array([pa[0], pa[2], pa[3]]), PackedVector3Array([na[0], na[2], na[3]]), PackedColorArray([ca[0], ca[2], ca[3]]), PackedVector2Array([uv[0], uv[2], uv[3]]))


func spherep(pos: Vector3, radius: float, col: Color, layer: int = MATTE, segs: int = 8, rings: int = 5) -> void:
	sphere(Transform3D(Basis(), pos), radius, col, layer, segs, rings)


func quad_flat(center: Vector3, size: Vector2, col: Color, layer: int = SHADOW) -> void:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var pa := PackedVector3Array([center + Vector3(-hx, 0, -hz), center + Vector3(hx, 0, -hz), center + Vector3(hx, 0, hz), center + Vector3(-hx, 0, hz)])
	_quad(layer, pa, Vector3.UP, _cols(col, 4))


func flat_rect(x0: float, z0: float, x1: float, z1: float, y: float, col: Color, layer: int = FLOOR, tile: float = 2.0) -> void:
	var pa := PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)])
	var uvs := PackedVector2Array([Vector2(x0, z0) / tile, Vector2(x1, z0) / tile, Vector2(x1, z1) / tile, Vector2(x0, z1) / tile])
	_quad(layer, pa, Vector3.UP, _cols(col, 4), uvs)


## Dikey panel (cam, ekran, afis). Yerel +Z'ye bakar. tile>=0: atlas kutusu (afis).
func panel(xf: Transform3D, size: Vector2, col: Color, layer: int = UNLIT, tile: int = -1) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var pa := PackedVector3Array([xf * Vector3(-hx, -hy, 0), xf * Vector3(hx, -hy, 0), xf * Vector3(hx, hy, 0), xf * Vector3(-hx, hy, 0)])
	var uvs := PackedVector2Array()
	if tile >= 0:
		for c in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
			uvs.append(_pack_uv(tile, true, c))
	_quad(layer, pa, (xf.basis * Vector3.BACK).normalized(), _cols(col, 4), uvs)


func label(text: String, pos: Vector3, font_px: int, col: Color = Color.WHITE, yaw_deg: float = 0.0, billboard: bool = false, pitch_deg: float = 0.0) -> void:
	labels.append({"text": text, "pos": pos, "size": font_px, "color": col, "yaw": yaw_deg, "bb": billboard, "pitch": pitch_deg})


# ---------------------------------------------------------------- Uretim

func _commit_layers(layers: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	for layer in layers:
		if _st[layer] == null:
			continue
		var st: SurfaceTool = _st[layer]
		st.set_material(get_material(layer))
		st.commit(mesh)
	if mesh.get_surface_count() == 0:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	return mi


func build() -> Node3D:
	var root := Node3D.new()
	var solid := _commit_layers(SOLID_LAYERS)
	if solid != null:
		solid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(solid)
	var fx := _commit_layers(FX_LAYERS)
	if fx != null:
		fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fx)
	for l in labels:
		var lb := Label3D.new()
		lb.text = l["text"]
		lb.font_size = int(l["size"])
		lb.pixel_size = 0.006
		lb.modulate = l["color"]
		lb.outline_size = 12
		lb.outline_modulate = Color(0, 0, 0, 0.5)
		lb.shaded = false
		lb.alpha_cut = Label3D.ALPHA_CUT_DISCARD
		lb.position = l["pos"]
		lb.rotation_degrees = Vector3(float(l["pitch"]), float(l["yaw"]), 0.0)
		if l["bb"]:
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lb)
	return root


## Tek MeshInstance3D (yalnizca katı katmanlar) - dinamik kucuk nesneler / insan parcalari icin.
func build_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for layer in range(LAYER_COUNT):
		if _st[layer] == null:
			continue
		var st: SurfaceTool = _st[layer]
		st.set_material(get_material(layer))
		st.commit(mesh)
	return mesh
