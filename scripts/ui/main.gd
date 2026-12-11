extends Control
## Ana sahne: 3D market + profesyonel mobil arayuz.
## Katmanlar (alttan uste): 3D dunya, jest katmani, HUD, alt panel, gezinme cubugu, efektler, modallar.

const UIStyle = preload("res://scripts/ui/ui_style.gd")
const WorldScript = preload("res://scripts/world/market_world.gd")
const GestureScript = preload("res://scripts/ui/gesture_layer.gd")
const IconViewScript = preload("res://scripts/ui/icon_view.gd")
const LevelBadgeScript = preload("res://scripts/ui/level_badge.gd")
const NavBarScript = preload("res://scripts/ui/nav_bar.gd")
const CoinFxScript = preload("res://scripts/ui/coin_fx.gd")
const UpgradePanelScript = preload("res://scripts/ui/upgrade_panel.gd")
const QuestPanelScript = preload("res://scripts/ui/quest_panel.gd")
const MarkersScript = preload("res://scripts/ui/markers.gd")

const NAV_H := 108.0
const GOLD := Color(1.0, 0.79, 0.27)

var world
var gesture
var ui: Control
var coin_fx
var markers
var _insets := Vector2.ZERO
var _prev_ips := 0.0

var _badge
var _money_panel: PanelContainer
var _money_label: Label
var _ips_label: Label
var _nav
var _sheet: PanelContainer
var _sheet_title: Label
var _sheet_h := 520.0
var _sheet_t := 1.0          # 0 = acik, 1 = gizli
var _sheet_tween: Tween
var _pages: Array = []
var _nav_total := 0.0
var _badge_timer := 0.0
var _bump_tween: Tween

var _toast: PanelContainer
var _toast_title: Label
var _toast_sub: Label
var _toast_gain: Label
var _toast_icon_panel: PanelContainer
var _toast_icon
var _toast_queue: Array = []
var _toast_busy := false
var _modal: Control = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	RenderingServer.set_default_clear_color(UIStyle.BG)
	_insets = _get_safe_insets()

	world = WorldScript.new()
	add_child(world)

	gesture = GestureScript.new()
	gesture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(gesture)
	gesture.panned.connect(func(d: Vector2): world.rig.pan(d, get_viewport_rect().size.x))
	gesture.zoomed.connect(func(f: float): world.rig.zoom_by(f))
	gesture.tapped.connect(_on_world_tap)

	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ui)

	markers = MarkersScript.new()
	markers.world = world
	markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(markers)
	_build_hud()
	_build_sheet()
	_build_nav()
	coin_fx = CoinFxScript.new()
	coin_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(coin_fx)
	coin_fx.coin_arrived.connect(_bump_money)
	_build_toast()

	world.payment.connect(_on_payment)
	GameState.leveled_up.connect(_on_leveled_up)
	GameState.offline_ready.connect(_on_offline_ready)
	GameState.purchased.connect(_on_purchased)
	GameState.notify.connect(_show_toast)

	_apply_sheet(1.0)
	_update_hud()
	if GameState.has_pending_offline():
		_show_offline_popup()


func _process(delta: float) -> void:
	_update_hud()
	_prev_ips = GameState.income_per_second()
	_badge_timer += delta
	if _badge_timer >= 0.3:
		_badge_timer = 0.0
		_update_badges()


# ------------------------------------------------------------ Guvenli alan

func _get_safe_insets() -> Vector2:
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return Vector2.ZERO
	var win := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if win.y <= 0:
		return Vector2.ZERO
	var k := get_viewport_rect().size.y / float(win.y)
	var top := maxf(0.0, float(safe.position.y)) * k
	var bottom := maxf(0.0, float(win.y) - float(safe.end.y)) * k
	return Vector2(top, bottom)


# ------------------------------------------------------------ HUD

func _build_hud() -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10 + int(_insets.x))
	ui.add_child(margin)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)

	_badge = LevelBadgeScript.new()
	row.add_child(_badge)

	_money_panel = PanelContainer.new()
	_money_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_money_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_money_panel.add_theme_stylebox_override("panel", UIStyle.box_glass(36, 14))
	row.add_child(_money_panel)
	var mh := HBoxContainer.new()
	mh.alignment = BoxContainer.ALIGNMENT_CENTER
	mh.add_theme_constant_override("separation", 10)
	_money_panel.add_child(mh)
	var coin := IconViewScript.new()
	coin.setup("coin", GOLD, 52)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(coin)
	_money_label = UIStyle.make_label("$0", 54, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_money_label.clip_text = true
	_money_label.custom_minimum_size = Vector2(200, 0)
	mh.add_child(_money_label)

	var gear_panel := PanelContainer.new()
	gear_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear_panel.add_theme_stylebox_override("panel", UIStyle.box_glass(36, 8))
	row.add_child(gear_panel)
	var gear := IconViewScript.new()
	gear.setup("gear", UIStyle.TEXT_DIM, 56, true)
	gear.inset = 8.0
	gear.pressed.connect(_show_settings)
	gear_panel.add_child(gear)

	var ips_row := HBoxContainer.new()
	ips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ips_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(ips_row)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UIStyle.box_glass(22, 8))
	ips_row.add_child(chip)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	chip.add_child(ch)
	var arrow := IconViewScript.new()
	arrow.setup("arrow_up", UIStyle.GREEN, 28)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ch.add_child(arrow)
	_ips_label = UIStyle.make_label("+$0 / sn", 26, UIStyle.GREEN)
	ch.add_child(_ips_label)


func _update_hud() -> void:
	_money_label.text = GameConfig.format_number(GameState.money)
	_ips_label.text = "+$%s / sn" % GameConfig.format_rate(GameState.income_per_second())
	_badge.set_values(GameState.level, float(GameState.xp) / float(GameState.xp_needed()))


func _bump_money() -> void:
	_money_panel.pivot_offset = _money_panel.size * 0.5
	if _bump_tween and _bump_tween.is_valid():
		_bump_tween.kill()
	_money_panel.scale = Vector2(1.06, 1.06)
	_bump_tween = create_tween()
	_bump_tween.tween_property(_money_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_badges() -> void:
	var up := false
	var biz := false
	if GameState.can_afford(GameState.register_cost()):
		up = true
	for g in GameConfig.GENERATORS:
		if GameState.is_generator_unlocked(g["id"]) and GameState.can_afford(GameState.generator_cost(g["id"])):
			if g["group"] == "shelf":
				up = true
			else:
				biz = true
	for w in GameConfig.WORKERS:
		if not GameState.worker_maxed(w["id"]) and GameState.can_afford(GameState.worker_cost(w["id"])):
			up = true
	var nb := {1: 1 if up else 0, 2: 1 if biz else 0, 3: QuestSystem.claimable_count()}
	if nb != _nav.badges:
		_nav.badges = nb
		_nav.queue_redraw()


# ------------------------------------------------------------ Alt panel + gezinme

func _build_sheet() -> void:
	_nav_total = NAV_H + 14.0 + _insets.y
	_sheet_h = clampf(get_viewport_rect().size.y * 0.47, 430.0, 640.0)
	_sheet = PanelContainer.new()
	_sheet.anchor_left = 0.0
	_sheet.anchor_right = 1.0
	_sheet.anchor_top = 1.0
	_sheet.anchor_bottom = 1.0
	_sheet.offset_left = 10.0
	_sheet.offset_right = -10.0
	_sheet.add_theme_stylebox_override("panel", UIStyle.box_top(Color(0.07, 0.14, 0.18, 0.97), 30, 16))
	ui.add_child(_sheet)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_sheet.add_child(v)
	var top := HBoxContainer.new()
	v.add_child(top)
	_sheet_title = UIStyle.make_label("Yükseltmeler", 28, Color.WHITE)
	_sheet_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_sheet_title)
	var close := IconViewScript.new()
	close.setup("close", UIStyle.TEXT_DIM, 44, true)
	close.inset = 8.0
	close.pressed.connect(func(): _on_nav_selected(0))
	top.add_child(close)

	var up = UpgradePanelScript.new()
	up.mode = "upgrades"
	var biz = UpgradePanelScript.new()
	biz.mode = "business"
	var qp = QuestPanelScript.new()
	for p in [up, biz, qp]:
		p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.visible = false
		v.add_child(p)
		_pages.append(p)


func _build_nav() -> void:
	_nav = NavBarScript.new()
	_nav.anchor_left = 0.0
	_nav.anchor_right = 1.0
	_nav.anchor_top = 1.0
	_nav.anchor_bottom = 1.0
	_nav.offset_left = 12.0
	_nav.offset_right = -12.0
	_nav.offset_top = -_nav_total
	_nav.offset_bottom = -(14.0 + _insets.y)
	_nav.selected.connect(_on_nav_selected)
	ui.add_child(_nav)


func _on_nav_selected(index: int) -> void:
	var same: bool = index == _nav.current and index != 0 and _sheet_t < 0.5
	if index == 0 or same:
		_nav.set_current(0)
		_slide_sheet(1.0)
		return
	_open_page(index)


func _open_page(index: int) -> void:
	_nav.set_current(index)
	for i in _pages.size():
		_pages[i].visible = (i == index - 1)
	_sheet_title.text = ["Yükseltmeler", "İşletmeler", "Görevler"][index - 1]
	_slide_sheet(0.0)


func _slide_sheet(to: float) -> void:
	if _sheet_tween and _sheet_tween.is_valid():
		_sheet_tween.kill()
	_sheet.visible = true
	_sheet_tween = create_tween()
	_sheet_tween.tween_method(_apply_sheet, _sheet_t, to, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _apply_sheet(t: float) -> void:
	_sheet_t = t
	var shift := (_sheet_h + _nav_total + 40.0) * t
	var bottom := -(_nav_total + 8.0)
	_sheet.offset_bottom = bottom + shift
	_sheet.offset_top = bottom - _sheet_h + shift
	_sheet.visible = t < 0.999
	world.rig.sheet_factor = 1.0 - t
	markers.clip_bottom = (get_viewport_rect().size.y + _sheet.offset_top) if t < 0.999 else 100000.0


# ------------------------------------------------------------ Dunya etkilesimi

func _on_world_tap(pos: Vector2) -> void:
	var hit: Dictionary = markers.hit_test(pos)
	if not hit.is_empty():
		GameState.vibrate(15)
		_open_page(2 if hit["group"] == "business" else 1)
		return
	var amount := GameState.tap()
	coin_fx.float_text(pos, "+$%s" % GameConfig.format_number(amount), GOLD)
	coin_fx.burst(pos, GOLD, 6)
	GameState.vibrate(8)


func _on_payment(world_pos: Vector3, amount: float) -> void:
	var sp: Vector2 = world.world_to_screen(world_pos)
	if sp.x < -500.0:
		return
	coin_fx.float_text(sp, "+$%s" % GameConfig.format_number(amount), GOLD, 28)
	coin_fx.spawn_coins(sp, _money_panel.get_global_rect().get_center(), 3)


func _on_purchased(kind: String, id: String) -> void:
	var title := ""
	var sub := ""
	var gv := GameState.income_per_second() - _prev_ips
	var gain := ("+$%s/sn" % GameConfig.format_rate(gv)) if gv > 0.01 else ""
	if kind == "generator":
		var d := GameConfig.get_generator(id)
		var lvl := GameState.generator_level(id)
		var shelf: bool = d["group"] == "shelf"
		if lvl == 1:
			title = "Yeni Reyon Açıldı" if shelf else "Yeni İşletme Açıldı"
			sub = d["name"]
		else:
			title = "Reyon Yükseltildi" if shelf else "İşletme Yükseltildi"
			sub = "%s  ·  Seviye %d" % [d["name"], lvl]
	elif kind == "register":
		title = "Kasa Yükseltildi"
		sub = "Seviye %d" % GameState.register_level
		if GameState.register_level == 4 or GameState.register_level == 8:
			sub += "  ·  Yeni kasa açıldı"
	elif kind == "worker":
		title = "Yeni Çalışan"
		sub = "%s işe alındı" % GameConfig.get_worker(id)["name"]
	_notify(title, sub, "upgrade", gain)
	var sp: Vector2 = world.world_to_screen(world.get_focus_world(kind, id))
	if sp.x > -500.0:
		coin_fx.burst(sp, GOLD, 16)


func _on_leveled_up(new_level: int, reward: float) -> void:
	_notify("Seviye %d!" % new_level, "Bonus: $%s  ·  Kalıcı gelir artışı" % GameConfig.format_number(reward), "star", "")
	coin_fx.burst(get_viewport_rect().size * Vector2(0.5, 0.3), Color(0.5, 0.9, 0.85), 26)
	GameState.vibrate(60)


# ------------------------------------------------------------ Bildirim (kuyruklu kart)

func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast.add_theme_stylebox_override("panel", UIStyle.box_glass(28, 14))
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 14)
	_toast.add_child(h)
	_toast_icon_panel = PanelContainer.new()
	_toast_icon_panel.custom_minimum_size = Vector2(58, 58)
	_toast_icon_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_toast_icon_panel)
	_toast_icon = IconViewScript.new()
	_toast_icon.setup("star", Color.WHITE, 32)
	_toast_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_toast_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_icon_panel.add_child(_toast_icon)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	_toast_title = UIStyle.make_label("", 26, Color.WHITE)
	_toast_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_toast_title)
	_toast_sub = UIStyle.make_label("", 19, UIStyle.TEXT_DIM)
	_toast_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_toast_sub)
	_toast_gain = UIStyle.make_label("", 26, UIStyle.GREEN)
	_toast_gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_toast_gain)
	ui.add_child(_toast)


func _show_toast(text: String, kind: String = "star") -> void:
	_notify(text, "", kind, "")


func _notify(title: String, sub: String, kind: String, gain: String) -> void:
	_toast_queue.append({"title": title, "sub": sub, "kind": kind, "gain": gain})
	while _toast_queue.size() > 3:
		_toast_queue.pop_front()
	_pump_toast()


func _pump_toast() -> void:
	if _toast_busy or _toast_queue.is_empty():
		return
	_toast_busy = true
	var n: Dictionary = _toast_queue.pop_front()
	_toast_title.text = n["title"]
	_toast_sub.text = n["sub"]
	_toast_sub.visible = n["sub"] != ""
	_toast_gain.text = n["gain"]
	_toast_gain.visible = n["gain"] != ""
	var star: bool = n["kind"] == "star"
	_toast_icon.kind = "star" if star else "upgrade"
	_toast_icon.queue_redraw()
	_toast_icon_panel.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.GOLD_DARK if star else UIStyle.GREEN_DARK, 29))
	_toast_icon.color = UIStyle.GOLD if star else Color.WHITE
	_toast.reset_size()
	var y0 := 196.0 + _insets.x
	_toast.position = Vector2((size.x - _toast.size.x) * 0.5, y0 - 36.0)
	_toast.modulate.a = 0.0
	_toast.visible = true
	var hold := 1.0 if _toast_queue.size() > 0 else 2.2
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_toast, "position:y", y0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast, "modulate:a", 1.0, 0.2)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(_toast, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(_toast_done)


func _toast_done() -> void:
	_toast.visible = false
	_toast_busy = false
	_pump_toast()


# ------------------------------------------------------------ Modallar

func _open_modal(min_w: float) -> VBoxContainer:
	_close_modal()
	var layer := ColorRect.new()
	layer.color = Color(0, 0, 0, 0.62)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(layer)
	_modal = layer
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_w, 0)
	panel.add_theme_stylebox_override("panel", UIStyle.box_shadow(UIStyle.PANEL, 32, 28))
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	layer.modulate.a = 0.0
	create_tween().tween_property(layer, "modulate:a", 1.0, 0.2)
	return v


func _close_modal() -> void:
	if _modal != null:
		_modal.queue_free()
		_modal = null


func _big_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 88)
	btn.add_theme_font_size_override("font_size", 32)
	UIStyle.style_button(btn, UIStyle.GREEN, UIStyle.GREEN_DARK, UIStyle.DISABLED, Color.WHITE, 22)
	return btn


func _on_offline_ready(_amount: float, _seconds: float) -> void:
	_show_offline_popup()


func _show_offline_popup() -> void:
	if _modal != null or not GameState.has_pending_offline():
		return
	var amount: float = GameState.pending_offline["amount"]
	var secs: float = GameState.pending_offline["seconds"]
	var v := _open_modal(540.0)
	v.add_child(UIStyle.make_label("Tekrar Hoş Geldin!", 38, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var info := UIStyle.make_label("Sen yokken marketin çalışmaya devam etti.", 22, UIStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(480, 0)
	v.add_child(info)
	v.add_child(UIStyle.make_label("+$" + GameConfig.format_number(amount), 64, UIStyle.GREEN, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UIStyle.make_label("Süre: %s (%%%d verim)" % [GameConfig.format_duration(secs), int(GameConfig.OFFLINE_EFFICIENCY * 100.0)], 20, UIStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	var btn := _big_button("Topla")
	btn.pressed.connect(_on_claim_pressed)
	v.add_child(btn)


func _on_claim_pressed() -> void:
	var amount := GameState.claim_offline()
	var from := get_viewport_rect().size * 0.5
	_close_modal()
	coin_fx.spawn_coins(from, _money_panel.get_global_rect().get_center(), 10)
	_show_toast("+$%s eklendi" % GameConfig.format_number(amount), "star")


func _show_settings() -> void:
	var v := _open_modal(540.0)
	v.add_child(UIStyle.make_label("Ayarlar", 38, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	_toggle_row(v, "Gölgeler", "shadows")
	_toggle_row(v, "Kenar yumuşatma", "msaa")
	_toggle_row(v, "Titreşim", "haptics")
	var reset := Button.new()
	reset.text = "Kamerayı Sıfırla"
	reset.custom_minimum_size = Vector2(0, 70)
	reset.add_theme_font_size_override("font_size", 24)
	UIStyle.style_button(reset, UIStyle.PANEL_LIGHT, UIStyle.ACCENT, UIStyle.DISABLED, Color.WHITE, 18)
	reset.pressed.connect(func(): world.rig.reset_view())
	v.add_child(reset)
	var close := _big_button("Kapat")
	close.pressed.connect(_close_modal)
	v.add_child(close)


func _toggle_row(parent: Control, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := UIStyle.make_label(text, 28)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(150, 64)
	b.add_theme_font_size_override("font_size", 24)
	h.add_child(b)
	_style_toggle(b, bool(GameState.settings.get(key, false)))
	b.pressed.connect(_on_toggle.bind(b, key))


func _style_toggle(b: Button, on: bool) -> void:
	b.text = "AÇIK" if on else "KAPALI"
	if on:
		UIStyle.style_button(b, UIStyle.GREEN, UIStyle.GREEN_DARK, UIStyle.DISABLED, Color.WHITE, 18)
	else:
		UIStyle.style_button(b, UIStyle.DISABLED, UIStyle.PANEL_LIGHT, UIStyle.DISABLED, UIStyle.TEXT_DIM, 18)


func _on_toggle(b: Button, key: String) -> void:
	var nv := not bool(GameState.settings.get(key, false))
	GameState.set_setting(key, nv)
	_style_toggle(b, nv)
