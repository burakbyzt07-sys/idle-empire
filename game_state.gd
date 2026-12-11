extends Node
## Oyun durumu: ekonomi, satin alma, seviye, kayit/yukleme, cevrimdisi kazanc.

signal stats_changed
signal leveled_up(new_level: int, reward: float)
signal offline_ready(amount: float, seconds: float)
signal purchased(kind: String, id: String)
signal settings_changed
signal notify(text: String, kind: String)

var money: float = 0.0
var total_earned: float = 0.0
var level: int = 1
var xp: int = 0
var generators: Dictionary = {}   # id -> seviye (0 = satin alinmadi)
var register_level: int = 1
var workers: Dictionary = {}      # id -> adet
var pending_offline: Dictionary = {}
var last_active_time: float = 0.0
var stats: Dictionary = {"customers": 0, "taps": 0, "purchases": 0}
var quest_state: Dictionary = {}
var settings: Dictionary = {"shadows": OS.get_processor_count() >= 6, "msaa": true, "haptics": true}

var _autosave_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_progress(false)
	load_game()


func _process(delta: float) -> void:
	var gain := income_per_second() * delta
	money += gain
	total_earned += gain
	_autosave_timer += delta
	if _autosave_timer >= GameConfig.AUTOSAVE_INTERVAL:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST:
			save_game()
		NOTIFICATION_APPLICATION_RESUMED:
			check_offline()


# ---------------------------------------------------------------- Ilerleme

func reset_progress(save_after: bool = true) -> void:
	money = GameConfig.START_MONEY
	total_earned = 0.0
	level = 1
	xp = 0
	generators = {}
	for g in GameConfig.GENERATORS:
		generators[g["id"]] = 0
	generators["fruit"] = 1
	register_level = 1
	workers = {}
	for w in GameConfig.WORKERS:
		workers[w["id"]] = 0
	pending_offline = {}
	stats = {"customers": 0, "taps": 0, "purchases": 0}
	quest_state = {}
	last_active_time = Time.get_unix_time_from_system()
	if save_after:
		save_game()
		stats_changed.emit()


# ---------------------------------------------------------------- Gelir

func generator_level(id: String) -> int:
	return int(generators.get(id, 0))


func worker_count(id: String) -> int:
	return int(workers.get(id, 0))


func total_workers() -> int:
	var n := 0
	for w in GameConfig.WORKERS:
		n += worker_count(w["id"])
	return n


func milestone_multiplier(lvl: int) -> float:
	return pow(2.0, float(floori(float(lvl) / float(GameConfig.MILESTONE_EVERY))))


func next_milestone_level(lvl: int) -> int:
	return (floori(float(lvl) / float(GameConfig.MILESTONE_EVERY)) + 1) * GameConfig.MILESTONE_EVERY


## Carpansiz (ham) saniyelik gelir.
func generator_base_income(id: String, lvl: int) -> float:
	if lvl <= 0:
		return 0.0
	var d := GameConfig.get_generator(id)
	return float(d["income"]) * float(lvl) * milestone_multiplier(lvl)


func register_multiplier() -> float:
	return 1.0 + GameConfig.REGISTER_BONUS * float(register_level - 1)


func worker_multiplier() -> float:
	var bonus := 0.0
	for w in GameConfig.WORKERS:
		bonus += float(w["bonus"]) * float(worker_count(w["id"]))
	return 1.0 + bonus


func level_multiplier() -> float:
	return 1.0 + GameConfig.LEVEL_BONUS * float(level - 1)


func total_multiplier() -> float:
	return register_multiplier() * worker_multiplier() * level_multiplier()


func income_per_second() -> float:
	var base := 0.0
	for g in GameConfig.GENERATORS:
		base += generator_base_income(g["id"], generator_level(g["id"]))
	return base * total_multiplier()


func tap() -> float:
	var v := maxf(1.0, income_per_second() * 0.25)
	money += v
	total_earned += v
	stats["taps"] = int(stats.get("taps", 0)) + 1
	return v


# ---------------------------------------------------------------- Satin alma

func can_afford(cost: float) -> bool:
	return money >= cost


func is_generator_unlocked(id: String) -> bool:
	var d := GameConfig.get_generator(id)
	return level >= int(d["req_level"])


func generator_cost(id: String) -> float:
	var d := GameConfig.get_generator(id)
	var lvl := generator_level(id)
	if lvl == 0:
		return float(d["unlock_cost"])
	return float(d["upgrade_cost"]) * pow(GameConfig.COST_GROWTH, float(lvl - 1))


func buy_generator(id: String) -> bool:
	if not is_generator_unlocked(id):
		return false
	var cost := generator_cost(id)
	if money < cost:
		return false
	money -= cost
	generators[id] = generator_level(id) + 1
	_after_purchase("generator", id)
	return true


func register_cost() -> float:
	return GameConfig.REGISTER_BASE_COST * pow(GameConfig.REGISTER_COST_GROWTH, float(register_level - 1))


func upgrade_register() -> bool:
	var cost := register_cost()
	if money < cost:
		return false
	money -= cost
	register_level += 1
	_after_purchase("register", "register")
	return true


func worker_cost(id: String) -> float:
	var w := GameConfig.get_worker(id)
	return float(w["base_cost"]) * pow(float(w["growth"]), float(worker_count(id)))


func worker_maxed(id: String) -> bool:
	var w := GameConfig.get_worker(id)
	return worker_count(id) >= int(w["max"])


func hire_worker(id: String) -> bool:
	if worker_maxed(id):
		return false
	var cost := worker_cost(id)
	if money < cost:
		return false
	money -= cost
	workers[id] = worker_count(id) + 1
	_after_purchase("worker", id)
	return true


func _after_purchase(kind: String, id: String) -> void:
	stats["purchases"] = int(stats.get("purchases", 0)) + 1
	add_xp(1)
	stats_changed.emit()
	purchased.emit(kind, id)
	save_game()


# ---------------------------------------------------------------- Seviye

func xp_needed() -> int:
	return 3 + level * 2


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		var reward := income_per_second() * 90.0 + 25.0 * float(level)
		money += reward
		total_earned += reward
		leveled_up.emit(level, reward)


# ---------------------------------------------------------------- Cevrimdisi

func has_pending_offline() -> bool:
	return not pending_offline.is_empty()


func check_offline() -> void:
	var now := Time.get_unix_time_from_system()
	if last_active_time <= 0.0 or has_pending_offline():
		return
	var elapsed := now - last_active_time
	if elapsed < GameConfig.OFFLINE_MIN_SECONDS:
		return
	elapsed = minf(elapsed, GameConfig.OFFLINE_MAX_SECONDS)
	var amount := income_per_second() * elapsed * GameConfig.OFFLINE_EFFICIENCY
	last_active_time = now
	if amount >= 1.0:
		pending_offline = {"amount": amount, "seconds": elapsed}
		offline_ready.emit(amount, elapsed)


func claim_offline() -> float:
	if not has_pending_offline():
		return 0.0
	var amount := float(pending_offline["amount"])
	money += amount
	total_earned += amount
	pending_offline = {}
	save_game()
	return amount


# ---------------------------------------------------------------- Kayit

func save_game() -> void:
	last_active_time = Time.get_unix_time_from_system()
	var data := {
		"version": GameConfig.SAVE_VERSION,
		"money": money,
		"total_earned": total_earned,
		"level": level,
		"xp": xp,
		"generators": generators,
		"register_level": register_level,
		"workers": workers,
		"pending_offline": pending_offline,
		"last_active": last_active_time,
		"stats": stats,
		"quest_state": quest_state,
		"settings": settings,
	}
	var file := FileAccess.open(GameConfig.SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Kayit dosyasi yazilamadi: %s" % FileAccess.get_open_error())
		return
	file.store_string(JSON.stringify(data))
	file.close()


func load_game() -> void:
	if not FileAccess.file_exists(GameConfig.SAVE_PATH):
		return
	var file := FileAccess.open(GameConfig.SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Kayit dosyasi bozuk, yeni oyun baslatiliyor.")
		return
	var d: Dictionary = parsed
	money = maxf(0.0, float(d.get("money", money)))
	total_earned = maxf(0.0, float(d.get("total_earned", 0.0)))
	level = maxi(1, int(d.get("level", 1)))
	xp = maxi(0, int(d.get("xp", 0)))
	register_level = maxi(1, int(d.get("register_level", 1)))
	_load_int_map(d.get("generators", {}), generators)
	_load_int_map(d.get("workers", {}), workers)
	var p: Variant = d.get("pending_offline", {})
	if typeof(p) == TYPE_DICTIONARY and p.has("amount") and p.has("seconds"):
		pending_offline = {"amount": float(p["amount"]), "seconds": float(p["seconds"])}
	last_active_time = float(d.get("last_active", Time.get_unix_time_from_system()))
	_load_int_map(d.get("stats", {}), stats)
	var qs: Variant = d.get("quest_state", {})
	if typeof(qs) == TYPE_DICTIONARY:
		for key in qs.keys():
			quest_state[str(key)] = maxi(0, int(qs[key]))
	var st: Variant = d.get("settings", {})
	if typeof(st) == TYPE_DICTIONARY:
		for key in settings.keys():
			if st.has(key):
				settings[key] = bool(st[key])
	check_offline()


func _load_int_map(src: Variant, target: Dictionary) -> void:
	if typeof(src) != TYPE_DICTIONARY:
		return
	for key in target.keys():
		if src.has(key):
			target[key] = maxi(0, int(src[key]))


# ---------------------------------------------------------------- Yardimcilar (2.0)

func record_customer() -> void:
	stats["customers"] = int(stats.get("customers", 0)) + 1


func vibrate(ms: int) -> void:
	if bool(settings.get("haptics", true)):
		Input.vibrate_handheld(ms)


func set_setting(key: String, value: bool) -> void:
	settings[key] = value
	settings_changed.emit()
	save_game()
