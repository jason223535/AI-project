extends Control
## 畫面切換器：Menu / Workshop / Battle。UI 全部以程式建立，免美術資源即可跑。

const MenuScreen := preload("res://scripts/ui/menu.gd")
const WorkshopScreen := preload("res://scripts/ui/workshop.gd")
const BattleScreen := preload("res://scripts/ui/battle.gd")

var current: Control


func _ready() -> void:
	theme = _make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#14182b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	show_menu()


func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_menu() -> void:
	var m := MenuScreen.new()
	m.start_battle.connect(show_battle)
	m.open_workshop.connect(show_workshop)
	_swap(m)


func show_workshop() -> void:
	var w := WorkshopScreen.new()
	w.back.connect(show_menu)
	_swap(w)


func show_battle() -> void:
	var b := BattleScreen.new()
	b.leave.connect(show_menu)
	b.retry.connect(show_battle)
	b.to_workshop.connect(show_workshop)
	_swap(b)


## 大字體、大按鈕：同一套 UI 可在 Steam (滑鼠) 與手機 (觸控) 使用。
func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 22
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#262c4a")
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(12)
	normal.border_color = Color("#3d4676")
	normal.set_border_width_all(2)
	var hover := normal.duplicate()
	hover.bg_color = Color("#323a63")
	hover.border_color = Color("#ffd23f")
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#ffd23f")
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#1b1f36")
	disabled.border_color = Color("#262c4a")
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_pressed_color", "Button", Color("#14182b"))
	t.set_color("font_disabled_color", "Button", Color("#5a6190"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#1c2140")
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(14)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t
