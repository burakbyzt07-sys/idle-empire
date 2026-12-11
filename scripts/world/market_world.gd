extends Node3D
## 3D market dunyasi: isik, kamera, reyonlar, kasalar, isletmeler, musteriler, calisanlar.
## Yukseltmeler GameState.stats_changed ile fiziksel olarak markete yansir.

const K = preload("res://scripts/world/mesh_kit.gd")
const Fx = preload("res://scripts/world/fixtures.gd")
const P = preload("res://scripts/world/products.gd")
const PersonScript = preload("res://scripts/world/person.gd")
const RigScript = preload("res://scripts/world/camera_rig.gd")

signal payment(world_pos: Vector3, amount: float)

const BAY_X := [-4.6, 0.0, 4.6]
const ROW_Z := [-3.3, 0.5]
const BIZ_X := [-4.6, 0.0, 4.6]
const BIZ_Z := -6.5
const COUNTER_X := [0.5, 3.0, 5.5]
const COUNTER_Z := 5.5
const CASHIER_Z := 4.4
const DOOR_X := -5.8
const DOOR_OUT_Z := 11.5
const PAY_Z := 6.8
const FRONT_Z := 3.6

const ST_SHELF := 0
const ST_BROWSE := 1
const ST_TO_COUNTER := 2
const ST_QUEUE := 3
const ST_PAY := 4
const ST_LEAVE := 5


class Customer:
	var person = null
	var state := 0
	var path: Array = []
	var items: Array = []
	var timer := 0.0
	var counter := -1
	var speed := 1.7
	var scanned := false
	var stage := 0
	var shelf_color := Color(0.9, 0.5, 0.2)


class Worker:
	var kind := ""
	var person = null
	var state := 0
	var timer := 1.0
	var path: Array = []
	var speed := 1.5
	var flip := false


var rig
var sun: DirectionalLight3D

var _shelf_defs: Array = []
var _biz_defs: Array = []
var _bay_nodes: Array = []
var _bay_sig: Array = []
var _biz_nodes: Array = []
var _biz_sig: Array = []
var _counter_nodes: Array = [null, null, null]
var _counter_sig: Array = ["", "", ""]
var _extras_node: Node3D = null
var _extras_sig := ""

var _astar := AStar2D.new()
var _node_ids: Dictionary = {}
var _named: Dictionary = {}

var _customers: Array = []
var _workers: Array = []
var _queues: Array = [[], [], []]
var _cashiers: Dictionary = {}
var _baggers: Array = []
var _stockers: Array = []
var _managers: Array = []

var _belt_items: Array = []
var _belt_cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _spawn_timer := 0.5
var _income_acc := 0.0


func _ready() -> void:
	_rng.randomize()
	for g in GameConfig.GENERATORS:
		if g["group"] == "shelf":
			_shelf_defs.append(g)
		else:
			_biz_defs.append(g)
	_build_lighting()
	var env_kit := K.new()
	Fx.environment(env_kit)
	add_child(env_kit.build())
	_build_graph()
	for i in _shelf_defs.size():
		_bay_nodes.append(null)
		_bay_sig.append("")
	for i in _biz_defs.size():
		_biz_nodes.append(null)
		_biz_sig.append("")
	rig = RigScript.new()
	add_child(rig)
	GameState.stats_changed.connect(_on_stats_changed)
	GameState.settings_changed.connect(apply_quality)
	_refresh_visuals(false)
	_sync_workers(false)
	apply_quality()


func _build_lighting() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.38, 0.60, 0.90)
	sky_mat.sky_horizon_color = Color(0.80, 0.87, 0.95)
	sky_mat.ground_horizon_color = Color(0.80, 0.82, 0.82)
	sky_mat.ground_bottom_color = Color(0.50, 0.54, 0.54)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.95
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54.0, 30.0, 0.0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 38.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 2.6
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-38.0, -150.0, 0.0)
	fill.light_energy = 0.3
	fill.light_color = Color(0.80, 0.88, 1.0)
	fill.shadow_enabled = false
	add_child(fill)


func apply_quality() -> void:
	sun.shadow_enabled = bool(GameState.settings.get("shadows", false))
	var aa := bool(GameState.settings.get("msaa", true))
	get_viewport().msaa_3d = Viewport.MSAA_2X if aa else Viewport.MSAA_DISABLED


# ---------------------------------------------------------------- Yol agi

func _node_at(x: float, z: float) -> int:
	var key := "%.2f_%.2f" % [x, z]
	if _node_ids.has(key):
		return _node_ids[key]
	var id := _astar.get_available_point_id()
	_astar.add_point(id, Vector2(x, z))
	_node_ids[key] = id
	return id


func _chain(pts: Array) -> void:
	for i in range(pts.size() - 1):
		var a := _node_at(pts[i].x, pts[i].y)
		var b := _node_at(pts[i + 1].x, pts[i + 1].y)
		if not _astar.are_points_connected(a, b):
			_astar.connect_points(a, b)


func _build_graph() -> void:
	var xs := [-4.6, -2.3, 0.0, 2.3, 4.6]
	var z0: float = ROW_Z[0] + 1.5
	var z1: float = ROW_Z[1] + 1.5
	var r0: Array = []
	var r1: Array = []
	var rf: Array = [Vector2(DOOR_X, FRONT_Z)]
	for x in xs:
		r0.append(Vector2(x, z0))
		r1.append(Vector2(x, z1))
		rf.append(Vector2(x, FRONT_Z))
	_chain(r0)
	_chain(r1)
	_chain(rf)
	for x in [-2.3, 2.3]:
		_chain([Vector2(x, z0), Vector2(x, z1), Vector2(x, FRONT_Z)])
	for x in [-4.6, 0.0, 4.6]:
		_chain([Vector2(x, z1), Vector2(x, FRONT_Z)])
	_chain([Vector2(DOOR_X, FRONT_Z), Vector2(DOOR_X, PAY_Z)])
	_chain([Vector2(DOOR_X, PAY_Z), Vector2(DOOR_X, DOOR_OUT_Z)])
	for i in 6:
		_named["stand%d" % i] = _node_at(BAY_X[i % 3], ROW_Z[floori(i / 3.0)] + 1.5)
	_named["door_in"] = _node_at(DOOR_X, PAY_Z)
	_named["door_out"] = _node_at(DOOR_X, DOOR_OUT_Z)


func _route(from: Vector3, name: String) -> Array:
	var a := _astar.get_closest_point(Vector2(from.x, from.z))
	var b: int = _named[name]
	var out: Array = []
	for p in _astar.get_point_path(a, b):
		out.append(Vector3(p.x, 0.0, p.y))
	return out


func _route_stand(from: Vector3, shelf: int) -> Array:
	var path := _route(from, "stand%d" % shelf)
	if path.size() > 0:
		var last: Vector3 = path[path.size() - 1]
		path[path.size() - 1] = last + Vector3(_rng.randf_range(-0.6, 0.6), 0.0, 0.0)
	return path


# ---------------------------------------------------------------- Gorsel yenileme

func _on_stats_changed() -> void:
	_refresh_visuals(true)
	_sync_workers(true)


func _bay_pos(i: int) -> Vector3:
	return Vector3(BAY_X[i % 3], 0.0, ROW_Z[floori(i / 3.0)])


func _pop(node: Node3D, strong: bool) -> void:
	node.scale = Vector3(0.7, 0.05, 0.7) if strong else Vector3(0.93, 0.86, 0.93)
	var tw := create_tween()
	tw.tween_property(node, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_visuals(animate: bool) -> void:
	for i in _shelf_defs.size():
		var g: Dictionary = _shelf_defs[i]
		var lvl := GameState.generator_level(g["id"])
		var unlocked := GameState.is_generator_unlocked(g["id"])
		var sig := "%d|%d" % [lvl, 1 if unlocked else 0]
		if sig == _bay_sig[i]:
			continue
		var was_empty: bool = str(_bay_sig[i]).begins_with("0|") or str(_bay_sig[i]) == ""
		_bay_sig[i] = sig
		_rebuild_bay(i, animate, was_empty)
	for i in _biz_defs.size():
		var g2: Dictionary = _biz_defs[i]
		var lvl2 := GameState.generator_level(g2["id"])
		var unlocked2 := GameState.is_generator_unlocked(g2["id"])
		var sig2 := "%d|%d" % [lvl2, 1 if unlocked2 else 0]
		if sig2 == _biz_sig[i]:
			continue
		var was_empty2: bool = str(_biz_sig[i]).begins_with("0|") or str(_biz_sig[i]) == ""
		_biz_sig[i] = sig2
		_rebuild_biz(i, animate, was_empty2)
	_refresh_counters(animate)
	_refresh_extras()


func _rebuild_bay(i: int, animate: bool, was_empty: bool) -> void:
	if _bay_nodes[i] != null:
		_bay_nodes[i].queue_free()
	var g: Dictionary = _shelf_defs[i]
	var k := K.new()
	var lvl := GameState.generator_level(g["id"])
	if lvl > 0:
		Fx.shelf(k, g["id"], lvl, g["color"])
	else:
		var unlocked := GameState.is_generator_unlocked(g["id"])
		var sub := ("$%s ile aç" % GameConfig.format_number(GameState.generator_cost(g["id"]))) if unlocked else ("Seviye %d gerekli" % int(g["req_level"]))
		Fx.empty_bay(k, g["name"], sub, unlocked)
	var node := k.build()
	node.position = _bay_pos(i)
	add_child(node)
	_bay_nodes[i] = node
	if animate and lvl > 0:
		_pop(node, was_empty)


func _rebuild_biz(i: int, animate: bool, was_empty: bool) -> void:
	if _biz_nodes[i] != null:
		_biz_nodes[i].queue_free()
	var g: Dictionary = _biz_defs[i]
	var k := K.new()
	var lvl := GameState.generator_level(g["id"])
	var unlocked := GameState.is_generator_unlocked(g["id"])
	var sub := ("$%s ile aç" % GameConfig.format_number(GameState.generator_cost(g["id"]))) if unlocked else ("Seviye %d" % int(g["req_level"]))
	Fx.business(k, g["id"], lvl, g["color"], g["name"], sub)
	var node := k.build()
	node.position = Vector3(BIZ_X[i], 0.0, BIZ_Z)
	add_child(node)
	_biz_nodes[i] = node
	if animate and lvl > 0:
		_pop(node, was_empty)


func _counter_count() -> int:
	var lvl := GameState.register_level
	return 1 + (1 if lvl >= 4 else 0) + (1 if lvl >= 8 else 0)


func _counter_tier() -> int:
	var lvl := GameState.register_level
	return 0 if lvl < 5 else (1 if lvl < 10 else 2)


func _manned(i: int) -> bool:
	return i == 0 or GameState.worker_count("cashier") >= i


func _refresh_counters(animate: bool) -> void:
	var n := _counter_count()
	for i in 3:
		if i >= n:
			continue
		var sig := "%d|%d" % [_counter_tier(), 1 if _manned(i) else 0]
		if sig == _counter_sig[i]:
			continue
		var is_new: bool = _counter_sig[i] == ""
		_counter_sig[i] = sig
		if _counter_nodes[i] != null:
			_counter_nodes[i].queue_free()
		var k := K.new()
		Fx.counter(k, _counter_tier(), _manned(i))
		var node := k.build()
		node.position = Vector3(COUNTER_X[i], 0.0, COUNTER_Z)
		add_child(node)
		_counter_nodes[i] = node
		if animate:
			_pop(node, is_new)


func _refresh_extras() -> void:
	var sig := "1" if GameState.worker_count("manager") > 0 else "0"
	if sig == _extras_sig:
		return
	_extras_sig = sig
	if _extras_node != null:
		_extras_node.queue_free()
		_extras_node = null
	if sig == "1":
		var k := K.new()
		Fx.shadow(k, 2.2, 1.6, 0.3, Vector3(0, 0.02, 0))
		k.box(Fx.tf(Vector3(0, 0.38, 0)), Vector3(0.7, 0.76, 1.5), Color(0.35, 0.25, 0.2), K.GLOSS)
		k.box(Fx.tf(Vector3(0, 0.78, 0)), Vector3(0.8, 0.05, 1.6), Color(0.15, 0.15, 0.18), K.GLOSS)
		k.box(Fx.tfr(Vector3(0, 0.95, 0.1), 0, 0, -18), Vector3(0.03, 0.3, 0.4), Color(0.3, 0.8, 1.0), K.UNLIT)
		k.label("MÜDÜR", Vector3(0, 1.9, 0), 30, Color(1, 0.9, 0.5), 0.0, true)
		_extras_node = k.build()
		_extras_node.position = Vector3(6.75, 0.0, 3.1)
		add_child(_extras_node)
		_pop(_extras_node, true)


# ---------------------------------------------------------------- Calisanlar

func _add_worker(kind: String, pos: Vector3, yaw: float, animate: bool) -> Worker:
	var w := Worker.new()
	w.kind = kind
	var p = PersonScript.new()
	p.setup(kind)
	add_child(p)
	p.position = pos
	p.set_yaw(yaw)
	if kind == "stocker":
		p.set_carry("box")
		w.speed = _rng.randf_range(1.3, 1.6)
	if animate:
		p.scale = Vector3.ONE * 0.01
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	w.person = p
	w.timer = _rng.randf_range(0.5, 2.0)
	_workers.append(w)
	return w


func _remove_worker(w: Worker) -> void:
	_workers.erase(w)
	if w.person != null:
		w.person.queue_free()


func _sync_workers(animate: bool) -> void:
	var n := _counter_count()
	var cc := GameState.worker_count("cashier")
	for i in 3:
		var want := i < n and _manned(i)
		var has := _cashiers.has(i)
		if want and not has:
			var kind := "owner" if i == 0 else "cashier"
			_cashiers[i] = _add_worker(kind, Vector3(COUNTER_X[i] + 0.35, 0.0, CASHIER_Z), 0.0, animate)
		elif not want and has:
			_remove_worker(_cashiers[i])
			_cashiers.erase(i)
	var extra := mini(cc, n - 1)
	var bag_want := clampi(cc - extra, 0, mini(n, 2))
	while _baggers.size() < bag_want:
		var j := _baggers.size() % n
		_baggers.append(_add_worker("bagger", Vector3(COUNTER_X[j] - 0.6, 0.0, CASHIER_Z), 0.0, animate))
	while _baggers.size() > bag_want:
		_remove_worker(_baggers.pop_back())
	var st_want := mini(GameState.worker_count("stocker"), 3)
	while _stockers.size() < st_want:
		var owned := _owned_shelves()
		var start := Vector3(-2.3, 0.0, FRONT_Z)
		if owned.size() > 0:
			start = Vector3(BAY_X[int(owned[0]) % 3], 0.0, ROW_Z[floori(int(owned[0]) / 3.0)] + 1.5)
		var w := _add_worker("stocker", start, PI, animate)
		w.state = 1
		_stockers.append(w)
	while _stockers.size() > st_want:
		_remove_worker(_stockers.pop_back())
	var mg_want := mini(GameState.worker_count("manager"), 1) + (1 if GameState.worker_count("manager") >= 6 else 0)
	var mg_pos := [Vector3(5.9, 0.0, 3.3), Vector3(5.9, 0.0, 2.4)]
	while _managers.size() < mg_want:
		_managers.append(_add_worker("manager", mg_pos[_managers.size()], -PI * 0.6, animate))
	while _managers.size() > mg_want:
		_remove_worker(_managers.pop_back())


func _owned_shelves() -> Array:
	var owned: Array = []
	for i in _shelf_defs.size():
		if GameState.generator_level(_shelf_defs[i]["id"]) > 0:
			owned.append(i)
	return owned


# ---------------------------------------------------------------- Simulasyon

func _process(delta: float) -> void:
	_income_acc += GameState.income_per_second() * delta
	var owned := _owned_shelves()
	var cap := mini(6, 3 + GameState.register_level + GameState.total_workers() / 2)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 and _customers.size() < cap and owned.size() > 0:
		_spawn_customer(owned)
		_spawn_timer = maxf(0.6, 2.4 - 0.12 * float(GameState.register_level) - 0.05 * float(GameState.total_workers()))
	_update_customers(delta)
	_update_workers(delta, owned)
	_update_belt(delta)


func _walk(o, delta: float) -> bool:
	var p = o.person
	if o.path.is_empty():
		p.moving = false
		return true
	var tgt: Vector3 = o.path[0]
	var cur: Vector3 = p.position
	var to: Vector3 = tgt - cur
	to.y = 0.0
	var d := to.length()
	var fac := minf(float(p.speed_factor()), clampf(d / 0.6 + 0.35, 0.35, 1.0))
	var step: float = o.speed * delta * fac
	p.move_speed = o.speed * fac
	p.moving = true
	if d <= step:
		p.position = Vector3(tgt.x, 0.0, tgt.z)
		o.path.pop_front()
		if o.path.is_empty():
			p.moving = false
			return true
	else:
		p.position = cur + to / d * step
		p.face(to)
	return false


func _move_direct(p, target: Vector3, speed: float, delta: float) -> bool:
	var cur: Vector3 = p.position
	var to: Vector3 = target - cur
	to.y = 0.0
	var d := to.length()
	var fac := minf(float(p.speed_factor()), clampf(d / 0.6 + 0.35, 0.35, 1.0))
	var step := speed * delta * fac
	p.move_speed = speed * fac
	if d <= step:
		p.position = Vector3(target.x, 0.0, target.z)
		p.moving = false
		return true
	p.moving = true
	p.position = cur + to / d * step
	p.face(to)
	return false


func _spawn_customer(owned: Array) -> void:
	var p = PersonScript.new()
	p.setup_random(_rng)
	add_child(p)
	p.position = Vector3(DOOR_X, 0.0, DOOR_OUT_Z)
	p.set_yaw(PI)
	p.set_carry("basket")
	var c := Customer.new()
	c.person = p
	c.speed = _rng.randf_range(1.5, 1.9)
	var picks := owned.duplicate()
	picks.shuffle()
	var n := mini(picks.size(), 1 + (_rng.randi() % 2))
	for i in n:
		c.items.append(picks[i])
	c.path = _route_stand(p.position, int(c.items[0]))
	_customers.append(c)


func _pick_counter() -> int:
	var best := -1
	var best_load := 999
	for i in _counter_count():
		if not _manned(i):
			continue
		var qload: int = (_queues[i] as Array).size()
		if qload < best_load:
			best = i
			best_load = qload
	return best


func _update_customers(delta: float) -> void:
	for entry in _customers.duplicate():
		var c: Customer = entry
		var p = c.person
		match c.state:
			ST_SHELF:
				if _walk(c, delta):
					c.state = ST_BROWSE
					c.timer = 1.5
					p.face(Vector3(0, 0, -1))
					c.shelf_color = _shelf_defs[int(c.items[0])]["color"]
					p.pick(c.shelf_color)
			ST_BROWSE:
				c.timer -= delta
				if c.timer <= 0.0:
					c.items.pop_front()
					if c.items.is_empty():
						c.counter = _pick_counter()
						if c.counter < 0:
							c.state = ST_LEAVE
							c.path = _route(p.position, "door_out")
						else:
							(_queues[c.counter] as Array).append(c)
							c.state = ST_TO_COUNTER
							c.path = _route(p.position, "door_in")
					else:
						c.state = ST_SHELF
						c.path = _route_stand(p.position, int(c.items[0]))
			ST_TO_COUNTER:
				if _walk(c, delta):
					c.state = ST_QUEUE
			ST_QUEUE:
				var q: Array = _queues[c.counter]
				var idx := q.find(c)
				var cx: float = COUNTER_X[c.counter]
				var target := Vector3(cx - 1.05 * float(idx), 0.0, PAY_Z)
				if _move_direct(p, target, c.speed, delta):
					if idx == 0:
						c.state = ST_PAY
						c.timer = 3.0
						p.face(Vector3(0, 0, -1))
					else:
						p.face(Vector3(1, 0, 0))
			ST_PAY:
				c.timer -= delta
				if c.stage == 0:
					c.stage = 1
					p.place_items()
					_spawn_belt(c.counter, 3)
				elif c.stage == 1 and c.timer < 2.2:
					c.stage = 2
					if _cashiers.has(c.counter):
						_cashiers[c.counter].person.scan()
				elif c.stage == 2 and c.timer < 1.2:
					c.stage = 3
					p.pay()
				if c.timer <= 0.0:
					_finish_payment(c)
			ST_LEAVE:
				if _walk(c, delta):
					_customers.erase(c)
					p.queue_free()


func _finish_payment(c: Customer) -> void:
	var cx: float = COUNTER_X[c.counter]
	var amount := _income_acc
	_income_acc = 0.0
	if amount > 0.01:
		payment.emit(Vector3(cx, 1.5, COUNTER_Z), amount)
	GameState.record_customer()
	(_queues[c.counter] as Array).erase(c)
	c.person.set_carry("bag")
	c.state = ST_LEAVE
	c.path = [Vector3(cx, 0.0, 7.2), Vector3(DOOR_X, 0.0, 7.2), Vector3(DOOR_X, 0.0, DOOR_OUT_Z)]


func _update_workers(delta: float, owned: Array) -> void:
	for entry in _workers:
		var w: Worker = entry
		if w.kind == "stocker":
			if w.state == 0:
				if _walk(w, delta):
					w.state = 1
					w.timer = 2.4
					w.person.face(Vector3(0, 0, -1))
					w.person.restock()
			else:
				w.timer -= delta
				if w.timer <= 0.0 and owned.size() > 0:
					var shelf: int = owned[_rng.randi() % owned.size()]
					w.path = _route_stand(w.person.position, shelf)
					w.state = 0
		elif w.kind == "manager":
			w.timer -= delta
			if w.timer <= 0.0:
				w.timer = _rng.randf_range(4.0, 8.0)
				w.flip = not w.flip
				w.person.face(Vector3(-1, 0, -0.6) if w.flip else Vector3(-0.4, 0, 1))


# ---------------------------------------------------------------- Disaridan kullanim

## Satin alma efekti icin 3D odak noktasi.
func get_focus_world(kind: String, id: String) -> Vector3:
	if kind == "generator":
		for i in _shelf_defs.size():
			if _shelf_defs[i]["id"] == id:
				return _bay_pos(i) + Vector3(0, 1.3, 0.5)
		for i in _biz_defs.size():
			if _biz_defs[i]["id"] == id:
				return Vector3(BIZ_X[i], 1.8, BIZ_Z + 1.5)
	elif kind == "register":
		return Vector3(COUNTER_X[0], 1.4, COUNTER_Z)
	elif kind == "worker":
		return Vector3(-3.0, 1.4, PAY_Z)
	return Vector3(0, 1.5, 0)


func world_to_screen(p: Vector3) -> Vector2:
	if rig.camera.is_position_behind(p):
		return Vector2(-1000, -1000)
	return rig.camera.unproject_position(p)


# ---------------------------------------------------------------- Kasa bandi

func _belt_mesh(kind: String, v: int) -> ArrayMesh:
	var key := kind + str(v % 3)
	if _belt_cache.has(key):
		return _belt_cache[key]
	var kit := K.new()
	P.place(kit, kind, Vector3.ZERO, v)
	var m := kit.build_mesh()
	_belt_cache[key] = m
	return m


func _spawn_belt(ci: int, count: int) -> void:
	var kinds := ["cereal", "can", "carton", "chips", "bottle", "jar", "biscuit"]
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = _belt_mesh(kinds[_rng.randi() % kinds.size()], _rng.randi())
		mi.visible = false
		add_child(mi)
		_belt_items.append({"node": mi, "ci": ci, "t": -0.45 * float(i)})


func _update_belt(delta: float) -> void:
	for it in _belt_items.duplicate():
		it["t"] = float(it["t"]) + delta / 2.0
		var t: float = it["t"]
		var mi: MeshInstance3D = it["node"]
		if t >= 1.0:
			mi.queue_free()
			_belt_items.erase(it)
			continue
		mi.visible = t >= 0.0
		var cx: float = COUNTER_X[int(it["ci"])]
		mi.position = Vector3(lerpf(cx - 0.75, cx + 0.3, clampf(t, 0.0, 1.0)), 1.1, COUNTER_Z + 0.28)


# ---------------------------------------------------------------- Arayuz icin isaretciler

## Henuz acilmamis reyon/isletmeler icin ekran-uzayi etiketleri (3D yazi yerine).
func get_markers() -> Array:
	var out: Array = []
	for i in _shelf_defs.size():
		var g: Dictionary = _shelf_defs[i]
		if GameState.generator_level(g["id"]) == 0:
			out.append({"pos": _bay_pos(i) + Vector3(0, 1.1, 0.5), "id": g["id"], "name": g["name"], "group": "shelf",
				"locked": not GameState.is_generator_unlocked(g["id"]), "req": int(g["req_level"]), "cost": GameState.generator_cost(g["id"])})
	for i in _biz_defs.size():
		var g2: Dictionary = _biz_defs[i]
		if GameState.generator_level(g2["id"]) == 0:
			out.append({"pos": Vector3(BIZ_X[i], 1.3, BIZ_Z + 1.4), "id": g2["id"], "name": g2["name"], "group": "business",
				"locked": not GameState.is_generator_unlocked(g2["id"]), "req": int(g2["req_level"]), "cost": GameState.generator_cost(g2["id"])})
	return out
