extends PanelContainer
## Yukseltme sayfasi. mode = "upgrades" (Raflar/Kasa/Calisan sekmeleri) veya "business" (isletmeler).
## Mevcut ekonomi fonksiyonlari aynen kullanilir.

const UIStyle = preload("res://scripts/ui/ui_style.gd")
const ShopRowScript = preload("res://scripts/ui/shop_row.gd")

var mode := "upgrades"

var _tab_names: Array = []
var _tab_buttons: Array = []
var _pages: Array = []
var _rows: Array = []
var _current: int = 0
var _timer: float = 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_names = ["Raflar", "Kasa", "Çalışan"] if mode == "upgrades" else ["İşletmeler"]
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	if _tab_names.size() > 1:
		var tabs := HBoxContainer.new()
		tabs.add_theme_constant_override("separation", 8)
		root.add_child(tabs)
		for i in _tab_names.size():
			var b := Button.new()
			b.text = _tab_names[i]
			b.custom_minimum_size = Vector2(0, 60)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 22)
			b.pressed.connect(_select_tab.bind(i))
			tabs.add_child(b)
			_tab_buttons.append(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 16
	root.add_child(scroll)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(holder)

	for i in _tab_names.size():
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.add_child(page)
		_pages.append(page)
		_rows.append([])

	_build_rows()
	GameState.stats_changed.connect(refresh_all)
	_select_tab(0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_timer += delta
	if _timer >= 0.2:
		_timer = 0.0
		_refresh_page(_current)


func _add_row(tab: int, provider: Callable, action: Callable) -> void:
	var row = ShopRowScript.new()
	_pages[tab].add_child(row)
	row.setup(provider, action)
	_rows[tab].append(row)


func _build_rows() -> void:
	if mode == "business":
		for g in GameConfig.GENERATORS:
			if g["group"] == "business":
				_add_row(0, _gen_view.bind(g["id"]), _gen_action.bind(g["id"]))
		return
	for g in GameConfig.GENERATORS:
		if g["group"] == "shelf":
			_add_row(0, _gen_view.bind(g["id"]), _gen_action.bind(g["id"]))
	_add_row(1, _register_view, _register_action)
	for w in GameConfig.WORKERS:
		_add_row(2, _worker_view.bind(w["id"]), _worker_action.bind(w["id"]))


func _select_tab(index: int) -> void:
	_current = index
	for i in _pages.size():
		_pages[i].visible = (i == index)
	for i in _tab_buttons.size():
		var b: Button = _tab_buttons[i]
		if i == index:
			UIStyle.style_button(b, UIStyle.ACCENT, UIStyle.ACCENT, UIStyle.ACCENT, Color.WHITE, 14)
		else:
			UIStyle.style_button(b, UIStyle.PANEL_LIGHT, UIStyle.ACCENT, UIStyle.PANEL_LIGHT, UIStyle.TEXT_DIM, 14)
	_refresh_page(index)


func _refresh_page(index: int) -> void:
	for row in _rows[index]:
		row.refresh()


func refresh_all() -> void:
	for i in _rows.size():
		_refresh_page(i)


# ------------------------------------------------------------ Raf / Isletme

func _gen_view(id: String) -> Dictionary:
	var d := GameConfig.get_generator(id)
	var lvl := GameState.generator_level(id)
	var cost := GameState.generator_cost(id)
	var mult := GameState.total_multiplier()
	var state := "ready"
	var button := ""
	var sub := ""
	if not GameState.is_generator_unlocked(id):
		state = "locked"
		button = "Kilitli\nSv.%d" % int(d["req_level"])
		sub = "Oyuncu seviyesi %d gerekli" % int(d["req_level"])
	else:
		if not GameState.can_afford(cost):
			state = "poor"
		var verb := "Satın Al" if lvl == 0 else "Yükselt"
		button = "%s\n$%s" % [verb, GameConfig.format_number(cost)]
		var next_income := GameState.generator_base_income(id, lvl + 1) * mult
		if lvl == 0:
			sub = "Gelir: +%s/sn" % GameConfig.format_rate(next_income)
		else:
			var cur_income := GameState.generator_base_income(id, lvl) * mult
			sub = "%s/sn > %s/sn | x2 Sv.%d" % [GameConfig.format_rate(cur_income), GameConfig.format_rate(next_income), GameState.next_milestone_level(lvl)]
	return {
		"badge": ("Sv.%d" % lvl) if lvl > 0 else "Yeni",
		"title": d["name"],
		"sub": sub,
		"button": button,
		"state": state,
		"accent": d["color"],
	}


func _gen_action(id: String) -> void:
	if GameState.buy_generator(id):
		GameState.vibrate(20)


# ------------------------------------------------------------ Kasa

func _register_view() -> Dictionary:
	var lvl := GameState.register_level
	var cost := GameState.register_cost()
	var state := "ready" if GameState.can_afford(cost) else "poor"
	var cur := int(round(GameConfig.REGISTER_BONUS * 100.0 * float(lvl - 1)))
	var nxt := int(round(GameConfig.REGISTER_BONUS * 100.0 * float(lvl)))
	var unlock := ""
	if lvl < 4:
		unlock = " | Sv.4: 2. kasa"
	elif lvl < 8:
		unlock = " | Sv.8: 3. kasa"
	return {
		"badge": "Sv.%d" % lvl,
		"title": "Hızlı Kasa",
		"sub": "Tüm gelir +%d%% > +%d%%%s" % [cur, nxt, unlock],
		"button": "Yükselt\n$%s" % GameConfig.format_number(cost),
		"state": state,
		"accent": UIStyle.ACCENT,
	}


func _register_action() -> void:
	if GameState.upgrade_register():
		GameState.vibrate(20)


# ------------------------------------------------------------ Calisanlar

func _worker_view(id: String) -> Dictionary:
	var w := GameConfig.get_worker(id)
	var count := GameState.worker_count(id)
	var max_count := int(w["max"])
	var per := int(round(float(w["bonus"]) * 100.0))
	var state := "ready"
	var button := ""
	if GameState.worker_maxed(id):
		state = "max"
		button = "MAKS"
	else:
		var cost := GameState.worker_cost(id)
		if not GameState.can_afford(cost):
			state = "poor"
		button = "İşe Al\n$%s" % GameConfig.format_number(cost)
	return {
		"badge": "%d/%d" % [count, max_count],
		"title": w["name"],
		"sub": "Gelir +%d%% / kişi | Toplam +%d%%" % [per, per * count],
		"button": button,
		"state": state,
		"accent": UIStyle.GREEN_DARK,
	}


func _worker_action(id: String) -> void:
	if GameState.hire_worker(id):
		GameState.vibrate(20)
