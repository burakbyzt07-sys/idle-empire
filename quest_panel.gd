extends PanelContainer
## Gorevler sayfasi: her gorev icin ilerleme cubugu ve odul butonu.

const UIStyle = preload("res://scripts/ui/ui_style.gd")

var _items: Dictionary = {}
var _timer := 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 16
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for d in QuestSystem.DEFS:
		_build_row(list, d["id"])
	GameState.stats_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_timer += delta
	if _timer >= 0.25:
		_timer = 0.0
		_refresh()


func _build_row(parent: Control, id: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL_LIGHT, 20, 14))
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var title := UIStyle.make_label("", 26)
	v.add_child(title)
	var desc := UIStyle.make_label("", 19, UIStyle.TEXT_DIM)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(120, 0)
	v.add_child(desc)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.custom_minimum_size = Vector2(0, 16)
	bar.add_theme_stylebox_override("background", UIStyle.box(UIStyle.DISABLED, 8))
	bar.add_theme_stylebox_override("fill", UIStyle.box(UIStyle.GREEN, 8))
	v.add_child(bar)
	var prog := UIStyle.make_label("", 18, UIStyle.TEXT_DIM)
	v.add_child(prog)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(176, 84)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 22)
	btn.pressed.connect(_on_claim.bind(id))
	h.add_child(btn)
	_items[id] = {"title": title, "desc": desc, "bar": bar, "prog": prog, "btn": btn, "state": ""}


func _refresh() -> void:
	for id in _items:
		var it: Dictionary = _items[id]
		var v := QuestSystem.get_view(id)
		(it["title"] as Label).text = v["title"]
		(it["desc"] as Label).text = v["desc"]
		(it["bar"] as ProgressBar).value = v["ratio"]
		var val: float = v["value"]
		var tgt: float = v["target"]
		(it["prog"] as Label).text = "%s / %s" % [GameConfig.format_number(val), GameConfig.format_number(tgt)]
		var btn: Button = it["btn"]
		var is_ready: bool = v["claimable"]
		btn.text = ("Ödülü Al\n$%s" % GameConfig.format_number(v["reward"])) if is_ready else ("Ödül\n$%s" % GameConfig.format_number(v["reward"]))
		btn.disabled = not is_ready
		var st := "ready" if is_ready else "wait"
		if st != it["state"]:
			it["state"] = st
			if is_ready:
				UIStyle.style_button(btn, UIStyle.GREEN, UIStyle.GREEN_DARK, UIStyle.DISABLED, Color.WHITE)
			else:
				UIStyle.style_button(btn, UIStyle.DISABLED, UIStyle.DISABLED, UIStyle.DISABLED, UIStyle.TEXT_DIM)


func _on_claim(id: String) -> void:
	if QuestSystem.claim(id):
		GameState.vibrate(30)
