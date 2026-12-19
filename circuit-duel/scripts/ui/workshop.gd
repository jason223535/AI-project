extends Control
## 工坊：點左側元件加入武器電路，點插槽移除；右側即時顯示 V / R / I / P 與戰鬥數值。

signal back

var weapons: Array = []      # 編輯中的副本，按 Save 才寫回 Game
var sel := 0                 # 正在編輯第幾把武器
var tab_buttons: Array[Button] = []
var name_edit: LineEdit
var slots_box: HBoxContainer
var budget_label: Label
var stats_label: RichTextLabel
var msg_label: Label


func _ready() -> void:
	weapons = Game.weapons.duplicate(true)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# --- header ---
	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "WORKSHOP"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_btn("Reset", _on_reset))
	header.add_child(_btn("Save", _on_save))
	header.add_child(_btn("Back", func(): back.emit()))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)

	# --- palette ---
	var pal_panel := PanelContainer.new()
	pal_panel.custom_minimum_size = Vector2(400, 0)
	body.add_child(pal_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pal_panel.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for id in ComponentDB.all_ids():
		var c := ComponentDB.get_item(id)
		var b := _btn("%s\n%s  ·  %dpt" % [c.name, c.short, c.cost], _on_add.bind(id))
		b.custom_minimum_size = Vector2(180, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = c.desc
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(c.color))
		grid.add_child(b)

	# --- bench (center) ---
	var bench := VBoxContainer.new()
	bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench.add_theme_constant_override("separation", 12)
	body.add_child(bench)
	var tabs := HBoxContainer.new()
	bench.add_child(tabs)
	for k in 2:
		var tb := _btn("Weapon %d" % (k + 1), _on_tab.bind(k))
		tb.toggle_mode = true
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tb)
		tab_buttons.append(tb)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Weapon name"
	name_edit.max_length = 20
	name_edit.text_changed.connect(func(t): weapons[sel].name = t)
	bench.add_child(name_edit)
	var hint := Label.new()
	hint.text = "Series circuit:  (+) -> slots -> (-)   ·   tap a slot to remove"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("#9aa3d6"))
	bench.add_child(hint)
	slots_box = HBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 6)
	bench.add_child(slots_box)
	budget_label = Label.new()
	bench.add_child(budget_label)
	msg_label = Label.new()
	msg_label.add_theme_color_override("font_color", Color("#ff8a8a"))
	msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bench.add_child(msg_label)

	# --- stats ---
	var st_panel := PanelContainer.new()
	st_panel.custom_minimum_size = Vector2(340, 0)
	body.add_child(st_panel)
	stats_label = RichTextLabel.new()
	stats_label.bbcode_enabled = true
	stats_label.fit_content = false
	stats_label.add_theme_font_size_override("normal_font_size", 19)
	stats_label.add_theme_font_size_override("bold_font_size", 19)
	st_panel.add_child(stats_label)

	_refresh()


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 56)
	b.pressed.connect(cb)
	return b


func _parts() -> Array:
	return weapons[sel].parts


func _on_tab(k: int) -> void:
	sel = k
	msg_label.text = ""
	_refresh()


func _on_add(id: String) -> void:
	var parts := _parts()
	if parts.size() >= Circuit.MAX_SLOTS:
		msg_label.text = "All %d slots are full. Tap a slot to remove a part." % Circuit.MAX_SLOTS
		return
	var cost: int = Circuit.analyze(parts).cost + int(ComponentDB.get_item(id).cost)
	if cost > Circuit.BUDGET:
		msg_label.text = "Not enough build points (%d / %d)." % [cost, Circuit.BUDGET]
		return
	parts.append(id)
	msg_label.text = ""
	_refresh()


func _on_remove(i: int) -> void:
	_parts().remove_at(i)
	_refresh()


func _on_reset() -> void:
	weapons = Game.default_weapons()
	_refresh()


func _on_save() -> void:
	for w in weapons:
		if not Circuit.analyze(w.parts).valid:
			msg_label.text = "'%s' has no power source – add a battery before saving." % w.name
			return
	Game.weapons = weapons.duplicate(true)
	Game.save_game()
	msg_label.text = ""
	back.emit()


func _refresh() -> void:
	for k in tab_buttons.size():
		tab_buttons[k].button_pressed = k == sel
		tab_buttons[k].text = weapons[k].name
	name_edit.text = weapons[sel].name

	for c in slots_box.get_children():
		c.queue_free()
	var parts := _parts()
	for i in Circuit.MAX_SLOTS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		if i < parts.size():
			var c := ComponentDB.get_item(parts[i])
			b.text = "%s\n%s" % [c.name, c.short]
			b.add_theme_color_override("font_color", Color(c.color))
			b.pressed.connect(_on_remove.bind(i))
		else:
			b.text = "—"
			b.disabled = true
		slots_box.add_child(b)

	var s := Circuit.analyze(parts)
	budget_label.text = "Build points: %d / %d     Slots: %d / %d" % [s.cost, Circuit.BUDGET, parts.size(), Circuit.MAX_SLOTS]
	stats_label.text = _stats_text(s)


func _stats_text(s: Dictionary) -> String:
	var t := "[b][color=#ffd23f]CIRCUIT[/color][/b]\n"
	t += "V  = %.0f V\n" % s.v
	t += "R  = %.0f Ω  (incl. %.0f Ω internal)\n" % [s.r, Circuit.R_INTERNAL]
	var i_col := "#ff6b6b" if s.overload else ("#f6bb42" if s.clamped else "#7bd389")
	t += "I  = [color=%s]%.2f A[/color]  /  limit %.0f A\n" % [i_col, s.i, s.i_max]
	t += "P  = I²R = %.1f W\n\n" % s.p
	t += "[b][color=#ffd23f]COMBAT[/color][/b]\n"
	if not s.valid:
		t += "[color=#ff6b6b]%s[/color]\n" % "\n".join(s.errors)
		return t
	t += "Damage : [b]%d[/b]\n" % s.damage
	t += "Energy : %d\n" % s.energy
	if s.overload:
		t += "[color=#ff6b6b]OVERLOAD! Backfire %d HP per shot[/color]\n" % s.backfire
	if s.clamped:
		t += "[color=#f6bb42]Fuse clamps I at %.0f A[/color]\n" % s.i_max
	var fx := {
		"burst": "Capacitor: x1.6, skips a turn after firing",
		"dot": "Inductor: back-EMF over 2 turns",
		"pierce": "Diode: ignores guard",
		"dazzle": "LED: enemy 35% miss next attack",
	}
	for tag in s.tags:
		if fx.has(tag):
			t += "• %s\n" % fx[tag]
	return t
