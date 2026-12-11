extends Node3D
## Detayli insan modeli (v2.1): eklemli uzuvlar (omuz/dirsek/kalca/diz), sac stilleri, kiyafet ve
## aksesuar cesitliligi. Her arketip icin parcalar bir kez uretilip onbellege alinir (10 mesh/kisi).
## Model +Z'ye bakar; ayaklar y=0'dadir.

const K = preload("res://scripts/world/mesh_kit.gd")

const CUSTOMER_IDS := ["c0", "c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9", "c10", "c11", "c12", "c13", "c14", "c15", "c16", "c17", "c18", "c19"]

static var _cache: Dictionary = {}
static var _spec_cache: Dictionary = {}
static var _aux: Dictionary = {}

var moving := false
var carry_mode := ""
var spec_id := ""

var _spec: Dictionary = {}
var _blend := 0.0
var _phase := 0.0
var _yaw := 0.0
var _t := 0.0
var _rs := 0.0     # sag omuz ek aci
var _re := 0.0     # sag dirsek ek aci
var _ls := 0.0
var _le := 0.0
var _lean := 0.0
var _cur: Dictionary = {"ls": 0.0, "le": 0.0, "rs": 0.0, "re": 0.0}
var _body: Node3D
var _hips: Node3D
var _spine: Node3D
var _head: Node3D
var _th_l: Node3D
var _th_r: Node3D
var _kn_l: Node3D
var _kn_r: Node3D
var _ft_l: Node3D
var _ft_r: Node3D
var move_speed := 1.6
var _gait := 1.0
var _swing := 0.5
var _stoop := 0.0
var _sh_l: Node3D
var _sh_r: Node3D
var _el_l: Node3D
var _el_r: Node3D
var _hand_l: Node3D
var _hand_r: Node3D
var _held: Node3D = null
var _basket_items: Array = []
var _pending_item := Color.WHITE


# ---------------------------------------------------------------- Arketipler

static func _s(shirt: Color, pants: Color, skin: Color, hair: Color, hair_style: String, top: String, bottom: String, extras: Array, female: bool, w: float = 1.0, h: float = 1.0, more: Dictionary = {}) -> Dictionary:
	var d := {"shirt": shirt, "pants": pants, "skin": skin, "hair": hair, "hs": hair_style, "top": top, "bottom": bottom, "extras": extras, "female": female, "w": w, "h": h,
		"bw": 1.0, "belly": 0.0, "head": 1.0, "stoop": 0.0, "swing": 0.5, "staff": false}
	for key in more.keys():
		d[key] = more[key]
	return d


static func spec_of(id: String) -> Dictionary:
	if _spec_cache.has(id):
		return _spec_cache[id]
	var sk := [Color(0.96, 0.80, 0.66), Color(0.87, 0.69, 0.52), Color(0.70, 0.50, 0.36), Color(0.50, 0.34, 0.25)]
	var dk := Color(0.12, 0.09, 0.07)
	var br := Color(0.35, 0.22, 0.12)
	var bl := Color(0.82, 0.64, 0.30)
	var gy := Color(0.62, 0.62, 0.65)
	var jeans := Color(0.22, 0.30, 0.50)
	var d: Dictionary
	match id:
		"c0": d = _s(Color(0.90, 0.38, 0.36), jeans, sk[0], dk, "short", "tshirt", "pants", [], false)
		"c1": d = _s(Color(0.38, 0.62, 0.90), Color(0.22, 0.25, 0.40), sk[1], br, "long", "long", "skirt", [], true, 0.95, 0.97)
		"c2": d = _s(Color(0.30, 0.62, 0.42), Color(0.30, 0.31, 0.34), sk[2], dk, "short", "hoodie", "pants", ["backpack"], false, 0.95, 0.96)
		"c3": d = _s(Color(0.62, 0.46, 0.72), Color(0.66, 0.58, 0.45), sk[0], gy, "bun", "long", "pants", ["glasses"], true, 1.0, 0.94, {"stoop": 0.12, "swing": 0.3})
		"c4": d = _s(Color(0.20, 0.28, 0.42), Color(0.58, 0.50, 0.36), sk[3], dk, "bald", "jacket", "pants", ["scarf", "beard"], false, 1.08, 1.03, {"bw": 1.1, "belly": 0.4})
		"c5": d = _s(Color(0.96, 0.76, 0.34), Color(0.96, 0.96, 0.94), sk[1], br, "pony", "tshirt", "skirt", [], true, 0.94, 0.98)
		"c6": d = _s(Color(0.30, 0.55, 0.60), Color(0.64, 0.56, 0.40), sk[2], br, "beanie", "tshirt", "shorts", [], false, 1.04, 1.02)
		"c7": d = _s(Color(0.80, 0.26, 0.32), jeans, sk[3], dk, "long", "long", "pants", ["glasses"], true, 0.96, 0.98)
		"c8": d = _s(Color(0.96, 0.58, 0.22), jeans, sk[0], bl, "short", "hoodie", "pants", ["backpack"], false, 1.0, 1.0)
		"c9": d = _s(Color(0.40, 0.74, 0.46), Color(0.34, 0.44, 0.66), sk[2], dk, "bun", "tshirt", "skirt", [], true, 0.94, 0.96)
		"c10": d = _s(Color(0.56, 0.58, 0.66), Color(0.14, 0.14, 0.17), sk[1], gy, "short", "long", "pants", ["glasses"], false, 1.05, 1.02, {"bw": 1.12, "belly": 0.6, "stoop": 0.06, "swing": 0.35})
		"c11": d = _s(Color(0.96, 0.62, 0.72), Color(0.76, 0.66, 0.50), sk[0], bl, "pony", "tshirt", "shorts", [], true, 0.93, 0.97)
		"c12": d = _s(Color(0.88, 0.82, 0.70), Color(0.30, 0.34, 0.42), sk[3], dk, "curly", "tshirt", "pants", ["stripes", "beard"], false, 1.12, 1.0, {"bw": 1.18, "belly": 0.85, "swing": 0.4})
		"c13": d = _s(Color(0.95, 0.80, 0.40), Color(0.95, 0.80, 0.40), sk[1], dk, "curly", "tshirt", "skirt", [], true, 0.92, 1.0, {"bw": 0.92, "swing": 0.55})
		"c14": d = _s(Color(0.60, 0.50, 0.38), jeans, sk[2], br, "short", "jacket", "pants", [], false, 1.0, 1.08, {"swing": 0.55})
		"c15": d = _s(Color(0.50, 0.42, 0.58), Color(0.30, 0.28, 0.34), sk[0], Color(0.45, 0.55, 0.45), "headscarf", "jacket", "pants", [], true, 0.96, 0.97, {"swing": 0.35})
		"c16": d = _s(Color(0.16, 0.17, 0.20), Color(0.16, 0.17, 0.20), sk[1], dk, "beanie", "hoodie", "pants", ["stripes"], false, 1.02, 1.02, {"swing": 0.6})
		"c17": d = _s(Color(0.50, 0.78, 0.70), jeans, sk[3], dk, "long", "jacket", "pants", ["backpack"], true, 0.94, 1.0)
		"c18": d = _s(Color(0.92, 0.55, 0.30), Color(0.35, 0.40, 0.55), sk[2], dk, "short", "tshirt", "shorts", ["backpack"], false, 0.74, 0.74, {"head": 1.28, "swing": 0.7})
		"c19": d = _s(Color(0.92, 0.50, 0.65), Color(0.92, 0.50, 0.65), sk[0], br, "pony", "tshirt", "skirt", [], true, 0.72, 0.72, {"head": 1.28, "swing": 0.7})
		"owner": d = _s(Color(0.97, 0.97, 0.94), Color(0.18, 0.20, 0.28), sk[1], br, "short", "long", "pants", ["apron", "badge"], false, 1.04, 1.02, {"staff": true})
		"cashier": d = _s(Color(0.12, 0.58, 0.60), Color(0.14, 0.16, 0.24), sk[0], br, "cap", "tshirt", "pants", ["badge", "collar"], true, 0.96, 0.98, {"staff": true})
		"bagger": d = _s(Color(0.12, 0.58, 0.60), Color(0.14, 0.16, 0.24), sk[2], dk, "cap", "tshirt", "pants", ["badge", "collar"], false, 1.0, 1.0, {"staff": true})
		"stocker": d = _s(Color(0.30, 0.34, 0.42), Color(0.20, 0.22, 0.28), sk[3], dk, "cap", "tshirt", "pants", ["vest", "badge"], false, 1.06, 1.02, {"staff": true, "bw": 1.08})
		"manager": d = _s(Color(0.14, 0.17, 0.30), Color(0.12, 0.13, 0.20), sk[1], dk, "short", "jacket", "pants", ["tie", "badge"], false, 1.03, 1.04, {"staff": true})
		_: d = _s(Color(0.8, 0.8, 0.8), jeans, sk[0], dk, "short", "tshirt", "pants", [], false)
	_spec_cache[id] = d
	return d


# ---------------------------------------------------------------- Mesh uretimi

static func _tr(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))


static func _part(id: String, part: String) -> ArrayMesh:
	var key := id + "/" + part
	if _cache.has(key):
		return _cache[key]
	var s := spec_of(id)
	var k := K.new()
	match part:
		"head": _build_head(k, s)
		"torso": _build_torso(k, s)
		"thigh": _build_thigh(k, s)
		"shin": _build_shin(k, s)
		"foot": _build_foot(k, s)
		"upper": _build_upper(k, s)
		"fore": _build_fore(k, s)
	var m := k.build_mesh()
	_cache[key] = m
	return m


static func _build_head(k, s: Dictionary) -> void:
	var skin: Color = s["skin"]
	var hair: Color = s["hair"]
	var hs: String = s["hs"]
	var hsz: float = s["head"]
	k.sphere(_tr(0, 0, 0), 0.115 * hsz, skin, K.MATTE, 10, 7, Vector3(0.95, 1.12, 1.0))
	k.cyl(_tr(0, -0.145 * hsz, 0), 0.045, 0.1, skin.darkened(0.04), K.MATTE, 8)
	k.sphere(_tr(0, -0.012 * hsz, 0.115 * hsz), 0.018, skin, K.MATTE, 5, 3)
	for sx in [-1.0, 1.0]:
		k.sphere(_tr(sx * 0.04 * hsz, 0.022 * hsz, 0.104 * hsz), 0.014 * hsz, Color(0.08, 0.07, 0.07), K.GLOSS, 5, 3)
		k.box(_tr(sx * 0.04 * hsz, 0.05 * hsz, 0.108 * hsz), Vector3(0.04, 0.008, 0.008), hair.darkened(0.2) if hs != "bald" else Color(0.3, 0.22, 0.18), K.MATTE, false)
		k.sphere(_tr(sx * 0.108 * hsz, 0.0, 0.0), 0.022, skin, K.MATTE, 5, 3, Vector3(0.6, 1.0, 0.8))
	k.box(_tr(0, -0.05 * hsz, 0.108 * hsz), Vector3(0.05, 0.01, 0.008), Color(0.7, 0.35, 0.35), K.MATTE, false)
	if s["extras"].has("beard"):
		k.sphere(_tr(0, -0.06 * hsz, 0.06 * hsz), 0.085 * hsz, hair if hs != "bald" else Color(0.15, 0.1, 0.08), K.MATTE, 7, 4, Vector3(0.95, 0.7, 0.8))
	if hs != "bald" and hs != "headscarf":
		k.sphere(_tr(0, 0.035 * hsz, -0.012), 0.122 * hsz, hair, K.MATTE, 9, 5, Vector3(0.98, 0.82, 1.0))
	if hs == "curly":
		for i in 7:
			var a := TAU * float(i) / 7.0
			k.spherep(Vector3(cos(a) * 0.1 * hsz, 0.06 * hsz, sin(a) * 0.1 * hsz - 0.02), 0.05 * hsz, hair, K.MATTE, 5, 3)
		k.spherep(Vector3(0, 0.15 * hsz, -0.02), 0.06 * hsz, hair, K.MATTE, 5, 3)
	elif hs == "spiky":
		for i in 6:
			var a2 := TAU * float(i) / 6.0
			k.frustum(Transform3D(Basis(Vector3.UP, a2) * Basis(Vector3.BACK, deg_to_rad(-35)), Vector3(cos(a2) * 0.06, 0.15 * hsz, sin(a2) * 0.06)), 0.03, 0.005, 0.07, hair, K.MATTE, 4, false)
	elif hs == "beanie":
		var bc := Color(0.78, 0.30, 0.25) if s["top"] == "hoodie" else Color(0.25, 0.45, 0.55)
		k.sphere(_tr(0, 0.05 * hsz, -0.005), 0.128 * hsz, bc, K.MATTE, 9, 5, Vector3(1.0, 0.8, 1.02))
		k.cyl(_tr(0, 0.0, 0.0), 0.126 * hsz, 0.04, bc.darkened(0.15), K.MATTE, 9)
		k.spherep(Vector3(0, 0.17 * hsz, -0.01), 0.03, Color(0.95, 0.95, 0.95), K.MATTE, 5, 3)
	elif hs == "headscarf":
		var sc := Color(0.46, 0.55, 0.44)
		k.sphere(_tr(0, 0.025 * hsz, -0.01), 0.13 * hsz, sc, K.MATTE, 9, 6, Vector3(1.0, 0.98, 1.02))
		k.bbox(_tr(0, -0.1 * hsz, -0.03), Vector3(0.22, 0.2, 0.14), sc, K.MATTE, 0.03)
	if hs == "long":
		k.bbox(_tr(0, -0.07, -0.085), Vector3(0.22, 0.3, 0.07), hair, K.MATTE, 0.025)
		for sx in [-1.0, 1.0]:
			k.bbox(_tr(sx * 0.108, -0.05, -0.03), Vector3(0.03, 0.22, 0.1), hair, K.MATTE, 0.012)
	elif hs == "bun":
		k.spherep(Vector3(0, 0.13, -0.06), 0.052, hair, K.MATTE, 7, 4)
	elif hs == "pony":
		k.spherep(Vector3(0, 0.07, -0.13), 0.04, hair, K.MATTE, 6, 4)
		k.frustum(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-20)), Vector3(0, -0.04, -0.16)), 0.035, 0.02, 0.2, hair, K.MATTE, 6, false)
	elif hs == "cap":
		var cap := Color(0.10, 0.50, 0.52)
		if s["extras"].has("vest"):
			cap = Color(0.95, 0.55, 0.12)
		k.sphere(_tr(0, 0.05 * hsz, -0.005), 0.125 * hsz, cap, K.MATTE, 9, 5, Vector3(1.0, 0.72, 1.02))
		k.box(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), Vector3(0, 0.035 * hsz, 0.125 * hsz)), Vector3(0.15, 0.012, 0.09), cap.darkened(0.12), K.MATTE, false)
		k.box(_tr(0, 0.07 * hsz, 0.118 * hsz), Vector3(0.05, 0.03, 0.01), Color(1, 1, 1), K.UNLIT, false)
	if s["extras"].has("glasses"):
		for sx in [-1.0, 1.0]:
			k.bbox(_tr(sx * 0.045, 0.022, 0.116), Vector3(0.062, 0.045, 0.01), Color(0.1, 0.1, 0.12), K.GLOSS, 0.004)
		k.box(_tr(0, 0.03, 0.116), Vector3(0.03, 0.01, 0.01), Color(0.1, 0.1, 0.12), K.GLOSS, false)


static func _build_torso(k, s: Dictionary) -> void:
	var shirt: Color = s["shirt"]
	var pants: Color = s["pants"]
	var skin: Color = s["skin"]
	var fem: bool = s["female"]
	var top: String = s["top"]
	var ex: Array = s["extras"]
	var bw: float = s["bw"]
	var ww := (0.9 if fem else 1.0) * bw
	var hw := (1.12 if fem else 1.0) * bw
	var prof := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15 * hw, 0.02), Vector2(0.14, 0.14), Vector2(0.165 * ww + 0.01, 0.3), Vector2(0.185 * ww + 0.01, 0.42), Vector2(0.15, 0.5), Vector2(0.06, 0.54)])
	if top == "jacket":
		k.lathe(_tr(0, 0, 0), prof, shirt, K.PLASTIC, 10, -1, Vector2(1.0, 0.75))
		k.box(_tr(0, 0.3, 0.14), Vector3(0.035, 0.5, 0.01), shirt.lightened(0.25), K.MATTE, false)
		k.box(_tr(0, 0.3, 0.145), Vector3(0.012, 0.5, 0.008), Color(0.7, 0.7, 0.72), K.METAL, false)
	elif top == "hoodie":
		k.lathe(_tr(0, 0, 0), prof, shirt, K.MATTE, 10, -1, Vector2(1.04, 0.8))
		k.sphere(_tr(0, 0.5, -0.09), 0.1, shirt, K.MATTE, 8, 4, Vector3(1.2, 0.8, 0.8))
		k.box(_tr(0, 0.12, 0.155), Vector3(0.2, 0.09, 0.012), shirt.darkened(0.12), K.MATTE, false)
	else:
		k.lathe(_tr(0, 0, 0), prof, shirt, K.MATTE, 10, -1, Vector2(1.0, 0.75))
	# alt giysi
	if s["bottom"] == "skirt":
		k.frustum(_tr(0, -0.13, 0), 0.25 * hw, 0.15, 0.3, pants, K.MATTE, 10, false)
	else:
		k.sphere(_tr(0, 0.0, 0), 0.15, pants, K.MATTE, 8, 5, Vector3(1.12 * hw, 0.75, 0.82))
		k.box(_tr(0, 0.075, 0), Vector3(0.31, 0.03, 0.2), pants.darkened(0.15), K.MATTE, false)
	if float(s["belly"]) > 0.01:
		k.sphere(_tr(0, 0.12, 0.09), 0.13 * bw, shirt, K.MATTE, 8, 5, Vector3(1.0, 0.9, 0.85 + 0.25 * float(s["belly"])))
	if ex.has("stripes"):
		for i in 4:
			k.box(_tr(0, 0.12 + 0.1 * float(i), 0.0), Vector3(0.37 * bw, 0.03, 0.26 * bw), shirt.darkened(0.35), K.MATTE, false)
	if ex.has("collar"):
		k.box(_tr(0, 0.5, 0.06), Vector3(0.18, 0.03, 0.1), shirt.lightened(0.25), K.MATTE, false)
	if ex.has("apron"):
		k.bbox(_tr(0, 0.17, 0.135), Vector3(0.28, 0.34, 0.03), Color(0.96, 0.52, 0.18), K.MATTE, 0.01)
	if ex.has("vest"):
		k.bbox(_tr(0, 0.3, 0.0), Vector3(0.38, 0.32, 0.27), Color(0.97, 0.55, 0.10), K.MATTE, 0.03)
		for sx in [-0.09, 0.09]:
			k.box(_tr(sx, 0.3, 0.138), Vector3(0.03, 0.32, 0.01), Color(0.9, 0.92, 0.55), K.METAL, false)
	if ex.has("tie"):
		k.box(_tr(0, 0.36, 0.145), Vector3(0.045, 0.2, 0.012), Color(0.85, 0.2, 0.2), K.MATTE, false)
		k.sphere(_tr(0, 0.455, 0.14), 0.022, Color(0.85, 0.2, 0.2), K.MATTE, 5, 3)
		k.box(_tr(0, 0.47, 0.13), Vector3(0.1, 0.03, 0.03), Color(0.97, 0.97, 0.97), K.MATTE, false)
	if ex.has("badge"):
		k.box(_tr(0.08, 0.38, 0.14), Vector3(0.06, 0.035, 0.008), Color(1, 1, 1), K.UNLIT, false)
	if ex.has("backpack"):
		k.bbox(_tr(0, 0.28, -0.185), Vector3(0.26, 0.34, 0.12), Color(0.85, 0.3, 0.2) if s["top"] == "hoodie" and shirt.g > 0.5 else Color(0.2, 0.35, 0.6), K.MATTE, 0.03)
		for sx in [-0.09, 0.09]:
			k.box(_tr(sx, 0.34, 0.1), Vector3(0.035, 0.3, 0.02), Color(0.15, 0.15, 0.18), K.MATTE, false)
	if ex.has("scarf"):
		k.cyl(_tr(0, 0.52, 0), 0.095, 0.07, Color(0.85, 0.3, 0.25), K.MATTE, 8)
		k.box(_tr(0.04, 0.38, 0.12), Vector3(0.06, 0.24, 0.02), Color(0.85, 0.3, 0.25), K.MATTE, false)


static func _build_thigh(k, s: Dictionary) -> void:
	var pants: Color = s["pants"]
	var skin: Color = s["skin"]
	if s["bottom"] == "shorts":
		k.frustum(_tr(0, -0.11, 0), 0.075, 0.088, 0.22, pants, K.MATTE, 8, false)
		k.frustum(_tr(0, -0.33, 0), 0.058, 0.07, 0.24, skin, K.MATTE, 8, false)
	elif s["bottom"] == "skirt":
		k.frustum(_tr(0, -0.23, 0), 0.062, 0.085, 0.46, skin if s["female"] else pants, K.MATTE, 8, false)
	else:
		k.frustum(_tr(0, -0.23, 0), 0.062, 0.088, 0.46, pants, K.MATTE, 8, false)
	k.spherep(Vector3(0, -0.46, 0), 0.06, skin if s["bottom"] != "pants" else pants, K.MATTE, 6, 4)


static func _build_shin(k, s: Dictionary) -> void:
	var pants: Color = s["pants"]
	var skin: Color = s["skin"]
	var bare: bool = s["bottom"] != "pants"
	k.frustum(_tr(0, -0.22, 0), 0.042, 0.058, 0.44, skin if bare else pants, K.MATTE, 8, false)
	k.spherep(Vector3(0, -0.44, 0), 0.044, skin if bare else pants, K.MATTE, 6, 4)


static func _build_foot(k, s: Dictionary) -> void:
	var staff: bool = s["staff"]
	var shoe := Color(0.97, 0.97, 0.98) if staff else (Color(0.95, 0.95, 0.96) if s["female"] else Color(0.14, 0.14, 0.18))
	k.bbox(_tr(0, -0.025, 0.05), Vector3(0.1, 0.07, 0.25), shoe, K.PLASTIC, 0.02)
	k.box(_tr(0, -0.062, 0.05), Vector3(0.105, 0.016, 0.255), Color(0.35, 0.36, 0.4) if staff else Color(0.9, 0.9, 0.9), K.MATTE, false)


static func _build_upper(k, s: Dictionary) -> void:
	var shirt: Color = s["shirt"]
	var skin: Color = s["skin"]
	var long_sleeve: bool = s["top"] != "tshirt"
	k.spherep(Vector3(0, 0, 0), 0.056, shirt, K.MATTE, 7, 4)
	if long_sleeve:
		k.frustum(_tr(0, -0.15, 0), 0.044, 0.052, 0.3, shirt, K.MATTE, 8, false)
	else:
		k.frustum(_tr(0, -0.09, 0), 0.05, 0.054, 0.17, shirt, K.MATTE, 8, false)
		k.frustum(_tr(0, -0.235, 0), 0.042, 0.046, 0.13, skin, K.MATTE, 8, false)
	k.spherep(Vector3(0, -0.3, 0), 0.042, shirt if long_sleeve else skin, K.MATTE, 6, 4)


static func _build_fore(k, s: Dictionary) -> void:
	var shirt: Color = s["shirt"]
	var skin: Color = s["skin"]
	var long_sleeve: bool = s["top"] != "tshirt"
	k.frustum(_tr(0, -0.14, 0), 0.033, 0.042, 0.28, shirt if long_sleeve else skin, K.MATTE, 8, false)
	if long_sleeve:
		k.cyl(_tr(0, -0.26, 0), 0.036, 0.03, shirt.darkened(0.1), K.MATTE, 8)
	k.spherep(Vector3(0, -0.31, 0), 0.04, skin, K.MATTE, 6, 4)


# ---------------------------------------------------------------- Kurulum

func _mi(parent: Node3D, part: String, pos: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _part(spec_id, part)
	mi.position = pos
	parent.add_child(mi)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func setup(id: String) -> void:
	spec_id = id
	_spec = spec_of(id)
	var sh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.95, 0.95)
	sh.mesh = pm
	sh.material_override = K.person_shadow_material()
	sh.position = Vector3(0, 0.025, 0)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)
	_body = Node3D.new()
	_body.scale = Vector3(float(_spec["w"]), float(_spec["h"]), float(_spec["w"]))
	_gait = 0.92 + float(absi(hash(id)) % 20) / 100.0
	_swing = float(_spec["swing"])
	_stoop = float(_spec["stoop"])
	add_child(_body)
	_hips = _pivot(_body, Vector3(0, 0.92, 0))
	_spine = _pivot(_hips, Vector3.ZERO)
	_mi(_spine, "torso")
	_head = _pivot(_spine, Vector3(0, 0.70, 0))
	_mi(_head, "head")
	for side in [-1.0, 1.0]:
		var th := _pivot(_hips, Vector3(side * 0.095, 0, 0))
		_mi(th, "thigh")
		var kn := _pivot(th, Vector3(0, -0.46, 0))
		_mi(kn, "shin")
		var ft := _pivot(kn, Vector3(0, -0.4, 0))
		_mi(ft, "foot")
		var sh_p := _pivot(_spine, Vector3(side * 0.215, 0.46, 0))
		_mi(sh_p, "upper")
		var el := _pivot(sh_p, Vector3(0, -0.3, 0))
		_mi(el, "fore")
		var hand := _pivot(el, Vector3(0, -0.31, 0))
		if side < 0.0:
			_ft_l = ft
			_th_l = th
			_kn_l = kn
			_sh_l = sh_p
			_el_l = el
			_hand_l = hand
		else:
			_ft_r = ft
			_th_r = th
			_kn_r = kn
			_sh_r = sh_p
			_el_r = el
			_hand_r = hand


func setup_random(rng: RandomNumberGenerator) -> void:
	setup(CUSTOMER_IDS[rng.randi() % CUSTOMER_IDS.size()])


func face(dir: Vector3) -> void:
	if dir.x * dir.x + dir.z * dir.z > 0.0001:
		_yaw = atan2(dir.x, dir.z)


func set_yaw(a: float) -> void:
	_yaw = a
	rotation.y = a


# ---------------------------------------------------------------- Tasima

static func _aux_mesh(name: String) -> ArrayMesh:
	if _aux.has(name):
		return _aux[name]
	var k := K.new()
	match name:
		"basket":
			k.bbox(_tr(0, -0.14, 0), Vector3(0.36, 0.14, 0.25), Color(0.88, 0.20, 0.18), K.PLASTIC, 0.03)
			for sx in [-0.14, 0.14]:
				k.box(_tr(sx, -0.05, 0), Vector3(0.02, 0.1, 0.02), Color(0.7, 0.14, 0.14), K.PLASTIC, false)
			k.box(_tr(0, 0.0, 0), Vector3(0.3, 0.025, 0.025), Color(0.7, 0.14, 0.14), K.PLASTIC, false)
		"bag":
			k.bbox(_tr(0, -0.22, 0), Vector3(0.22, 0.3, 0.12), Color(0.96, 0.94, 0.88), K.PLASTIC, 0.025)
			k.box(_tr(0, -0.2, 0.062), Vector3(0.2, 0.06, 0.01), Color(0.2, 0.6, 0.55), K.MATTE, false)
			for sx in [-0.05, 0.05]:
				k.box(_tr(sx, -0.03, 0), Vector3(0.015, 0.1, 0.015), Color(0.9, 0.88, 0.8), K.PLASTIC, false)
		"box":
			k.bbox(_tr(0, 0, 0), Vector3(0.44, 0.3, 0.34), Color(0.76, 0.58, 0.36), K.MATTE, 0.02)
			k.box(_tr(0, 0.151, 0), Vector3(0.06, 0.004, 0.34), Color(0.9, 0.82, 0.6), K.MATTE, false)
	var m := k.build_mesh()
	_aux[name] = m
	return m


func set_carry(kind: String, _col: Color = Color.WHITE) -> void:
	if _held != null:
		_held.queue_free()
		_held = null
	_basket_items.clear()
	carry_mode = kind
	if kind == "":
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _aux_mesh(kind)
	_held = mi
	if kind == "basket":
		_hand_l.add_child(mi)
	elif kind == "bag":
		_hand_r.add_child(mi)
	else:
		_spine.add_child(mi)
		mi.position = Vector3(0, 0.22, 0.3)


func add_basket_item(col: Color) -> void:
	if carry_mode != "basket" or _held == null or _basket_items.size() >= 5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.07, 0.1 + 0.02 * float(_basket_items.size() % 3), 0.06)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.5
	mi.material_override = mat
	var n := _basket_items.size()
	mi.position = Vector3(-0.1 + 0.07 * float(n % 4), -0.045, -0.05 + 0.09 * float(n / 4))
	_held.add_child(mi)
	_basket_items.append(mi)


func clear_basket_items() -> void:
	for mi in _basket_items:
		mi.queue_free()
	_basket_items.clear()


# ---------------------------------------------------------------- Aksiyonlar

func pick(item_col: Color = Color(0.9, 0.5, 0.2)) -> void:
	_pending_item = item_col
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_rs", -1.35, 0.35)
	tw.tween_property(self, "_re", -0.2, 0.35)
	tw.tween_property(self, "_lean", 0.18, 0.35)
	tw.chain().tween_interval(0.25)
	tw.chain().tween_property(self, "_rs", -0.45, 0.28)
	tw.chain().tween_property(self, "_re", -1.15, 0.0)
	tw.chain().tween_callback(_drop_item)
	tw.chain().tween_interval(0.12)
	tw.chain().tween_property(self, "_rs", 0.0, 0.25)
	tw.chain().tween_property(self, "_re", 0.0, 0.0)
	tw.chain().tween_property(self, "_lean", 0.0, 0.2)


func _drop_item() -> void:
	add_basket_item(_pending_item)


func place_items() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_rs", -1.1, 0.3)
	tw.tween_property(self, "_re", -0.3, 0.3)
	tw.tween_property(self, "_lean", 0.25, 0.3)
	tw.chain().tween_callback(clear_basket_items)
	tw.chain().tween_interval(0.35)
	tw.chain().tween_property(self, "_rs", 0.0, 0.3)
	tw.chain().tween_property(self, "_re", 0.0, 0.0)
	tw.chain().tween_property(self, "_lean", 0.0, 0.25)


func pay() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "_rs", -1.0, 0.3)
	tw.tween_property(self, "_re", -0.5, 0.3)
	tw.chain().tween_interval(0.55)
	tw.chain().tween_property(self, "_rs", 0.0, 0.3)
	tw.chain().tween_property(self, "_re", 0.0, 0.0)


func scan() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(self, "_rs", -1.15, 0.16)
		tw.tween_property(self, "_re", -0.5, 0.0)
		tw.tween_property(self, "_rs", -0.7, 0.16)
	tw.tween_property(self, "_rs", 0.0, 0.2)
	tw.tween_property(self, "_re", 0.0, 0.0)


func restock() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property(self, "_lean", 0.2, 0.25)
		tw.tween_property(self, "_rs", -0.35, 0.25)
		tw.tween_property(self, "_lean", 0.05, 0.25)
		tw.tween_property(self, "_rs", 0.0, 0.2)


# ---------------------------------------------------------------- Animasyon

func speed_factor() -> float:
	return lerpf(0.25, 1.0, _blend)


func _process(delta: float) -> void:
	_t += delta
	_blend = move_toward(_blend, 1.0 if moving else 0.0, delta * 5.0)
	_phase += delta * 5.8 * _gait * (move_speed / 1.6) * _blend
	var w := _blend
	var sn := sin(_phase)
	var cs := cos(_phase)
	_th_l.rotation.x = -sn * 0.55 * w
	_th_r.rotation.x = sn * 0.55 * w
	_kn_l.rotation.x = maxf(0.0, cs) * 0.85 * w + 0.04
	_kn_r.rotation.x = maxf(0.0, -cs) * 0.85 * w + 0.04
	_ft_l.rotation.x = _th_l.rotation.x * 0.7 + _kn_l.rotation.x * 0.15
	_ft_r.rotation.x = _th_r.rotation.x * 0.7 + _kn_r.rotation.x * 0.15
	var idle_shift := sin(_t * 0.45) * 0.025 * (1.0 - w)
	_hips.position.y = 0.92 - absf(sn) * 0.03 * w + sin(_t * 1.6) * 0.003
	_hips.position.x = sn * 0.018 * w
	_hips.rotation.y = -sn * 0.06 * w
	_hips.rotation.z = sn * 0.03 * w + idle_shift
	_spine.rotation.y = sn * 0.1 * w
	_spine.rotation.z = -_hips.rotation.z * 0.6
	_spine.rotation.x = _lean + 0.03 * w + _stoop
	var look := (sin(_t * 0.7) * 0.28 + sin(_t * 1.9 + 2.0) * 0.12) * (1.0 - w)
	_head.rotation.y = look
	_head.rotation.z = -_hips.rotation.z * 0.5
	_head.rotation.x = -(_lean + _stoop) * 0.6 + absf(sn) * 0.02 * w
	# hedef kol acilari
	var sw := _swing
	var t_ls := sn * sw * w
	var t_rs := -sn * sw * w
	var t_le := -0.15 - maxf(0.0, -sn) * sw * w
	var t_re := -0.15 - maxf(0.0, sn) * sw * w
	var idle := sin(_t * 1.6) * 0.03 * (1.0 - w)
	t_ls += idle
	t_rs -= idle
	match carry_mode:
		"box":
			t_ls = -1.0
			t_rs = -1.0
			t_le = -0.55
			t_re = -0.55
		"basket":
			t_ls = -0.25
			t_le = -1.05
		"bag":
			t_rs = -0.05 + sn * 0.08 * w
			t_re = -0.25
	t_rs += _rs
	t_re += _re
	t_ls += _ls
	t_le += _le
	var k := clampf(delta * 14.0, 0.0, 1.0)
	_cur["ls"] = lerpf(_cur["ls"], t_ls, k)
	_cur["le"] = lerpf(_cur["le"], t_le, k)
	_cur["rs"] = lerpf(_cur["rs"], t_rs, k)
	_cur["re"] = lerpf(_cur["re"], t_re, k)
	_sh_l.rotation.x = _cur["ls"]
	_el_l.rotation.x = _cur["le"]
	_sh_r.rotation.x = _cur["rs"]
	_el_r.rotation.x = _cur["re"]
	if carry_mode == "basket" and _held != null:
		_held.rotation.x = -(_cur["ls"] + _cur["le"])
	elif carry_mode == "bag" and _held != null:
		_held.rotation.x = -(_cur["rs"] + _cur["re"])
	rotation.y = lerp_angle(rotation.y, _yaw, clampf(delta * 9.0, 0.0, 1.0))
