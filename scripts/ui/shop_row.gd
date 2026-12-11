extends PanelContainer
## Tek bir yukseltme satiri. provider() -> Dictionary doner:
## { badge, title, sub, button, state ("ready"|"poor"|"max"|"locked"), accent }

const UIStyle = preload("res://scripts/ui/ui_style.gd")

var provider: Callable
var action: Callable

var _badge_panel: PanelContainer
var _badge_label: Label
var _title: Label
var _sub: Label
var _button: Button
var _last_state := ""
var _last_accent := Color(0, 0, 0, 0)


func setup(p_provider: Callable, p_action: Callable) -> void:
	provider = p_provider
	action = p_action
	_build()
	refresh()


func _build() -> void:
	add_theme_stylebox_override("panel", UIStyle.box(UIStyle.PANEL_LIGHT, 20, 12))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	add_child(hbox)

	_badge_panel = PanelContainer.new()
	_badge_panel.custom_minimum_size = Vector2(84, 84)
	_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(_badge_panel)
	_badge_label = UIStyle.make_label("", 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge_panel.add_child(_badge_label)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)
	_title = UIStyle.make_label("", 26)
	_title.clip_text = true
	_title.custom_minimum_size = Vector2(120, 0)
	vbox.add_child(_title)
	_sub = UIStyle.make_label("", 19, UIStyle.TEXT_DIM)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size = Vector2(120, 0)
	vbox.add_child(_sub)

	_button = Button.new()
	_button.custom_minimum_size = Vector2(176, 84)
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_button.add_theme_font_size_override("font_size", 22)
	_button.pressed.connect(_on_pressed)
	hbox.add_child(_button)


func _on_pressed() -> void:
	if action.is_valid():
		action.call()
	refresh()


func refresh() -> void:
	if not provider.is_valid():
		return
	var d: Dictionary = provider.call()
	var state: String = d["state"]
	var accent: Color = d["accent"]
	_badge_label.text = d["badge"]
	_title.text = d["title"]
	_sub.text = d["sub"]
	_button.text = d["button"]
	_button.disabled = state != "ready"
	if state != _last_state or accent != _last_accent:
		_last_state = state
		_last_accent = accent
		_apply_style(state, accent)


func _apply_style(state: String, accent: Color) -> void:
	var badge_color := accent if state != "locked" else UIStyle.DISABLED
	_badge_panel.add_theme_stylebox_override("panel", UIStyle.box(badge_color, 20))
	match state:
		"ready":
			UIStyle.style_button(_button, UIStyle.GREEN, UIStyle.GREEN_DARK, UIStyle.DISABLED, Color.WHITE)
		"max":
			UIStyle.style_button(_button, UIStyle.GOLD_DARK, UIStyle.GOLD_DARK, UIStyle.GOLD_DARK, UIStyle.GOLD)
		_:
			UIStyle.style_button(_button, UIStyle.DISABLED, UIStyle.DISABLED, UIStyle.DISABLED, UIStyle.TEXT_DIM)
