extends Control
## 工坊：點左側元件加入武器電路，點插槽移除；右側即時顯示 V / R / I / P 與戰鬥數值。

signal back

var weapons: Array = []      # 編輯中的副本，按 Save 才寫回 Game
var sel := 0                 # 正在編輯第幾把武器
var tab_buttons: Array[Button] = []
var emitter_buttons := {}    # 輸出裝置 id → Button
var name_edit: LineEdit
var circuit_view: CircuitView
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
	title.text = I18n.t("WORKSHOP")
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_btn(I18n.t("Reset"), _on_reset))
	header.add_child(_btn(I18n.t("Save"), _on_save))
	header.add_child(_btn(I18n.t("Back"), func(): back.emit()))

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
		var b := _btn("%s\n%s  ·  %s" % [I18n.t(c.name), I18n.t(c.short), I18n.t("%dpt") % c.cost], _on_add.bind(id))
		b.custom_minimum_size = Vector2(180, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = I18n.t(c.desc)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_color_override("font_color", Color(c.color))
		if not Game.is_unlocked(id):
			b.disabled = true
			b.text = "%s\n%s" % [I18n.t(c.name), I18n.t("Clear stage %d") % Game.UNLOCKS[id]]
			b.tooltip_text = I18n.t("Locked. ") + I18n.t(c.desc)
		grid.add_child(b)

	# --- bench (center) ---
	var bench := VBoxContainer.new()
	bench.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bench.add_theme_constant_override("separation", 12)
	body.add_child(bench)
	var tabs := HBoxContainer.new()
	bench.add_child(tabs)
	for k in 2:
		var tb := _btn(I18n.t("Weapon %d") % (k + 1), _on_tab.bind(k))
		tb.toggle_mode = true
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tb)
		tab_buttons.append(tb)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = I18n.t("Weapon name")
	name_edit.max_length = 20
	name_edit.text_changed.connect(func(t): weapons[sel].name = t)
	bench.add_child(name_edit)
	# 輸出裝置：決定這把武器怎麼打（槍 / 近戰 / 範圍 / 地雷）
	var em_row := HBoxContainer.new()
	em_row.add_theme_constant_override("separation", 6)
	bench.add_child(em_row)
	for id in EmitterDB.all_ids():
		var e := EmitterDB.get_item(id)
		var eb := Button.new()
		eb.toggle_mode = true
		eb.custom_minimum_size = Vector2(0, 50)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.add_theme_font_size_override("font_size", 16)
		eb.add_theme_color_override("font_color", Color(e.color))
		eb.add_theme_color_override("font_pressed_color", Color("#14182b"))
		eb.text = I18n.t(e.name)
		eb.tooltip_text = I18n.t(e.desc)
		if not Game.emitter_unlocked(id):
			eb.disabled = true
			eb.text = "%s\n%s" % [I18n.t(e.name), I18n.t("Clear stage %d") % e.unlock]
			eb.add_theme_font_size_override("font_size", 13)
		eb.pressed.connect(_on_emitter.bind(id))
		em_row.add_child(eb)
		emitter_buttons[id] = eb
	var hint := Label.new()
	hint.text = I18n.t("Series circuit  ·  tap a component to remove it")
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("#9aa3d6"))
	bench.add_child(hint)
	circuit_view = CircuitView.new()
	circuit_view.custom_minimum_size = Vector2(0, 250)
	circuit_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	circuit_view.part_clicked.connect(_on_remove)
	bench.add_child(circuit_view)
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


func _emitter() -> String:
	return str(weapons[sel].get("emitter", "gun"))


func _on_emitter(id: String) -> void:
	weapons[sel].emitter = id
	_refresh()


func _on_tab(k: int) -> void:
	sel = k
	msg_label.text = ""
	_refresh()


func _on_add(id: String) -> void:
	var parts := _parts()
	if parts.size() >= Circuit.MAX_SLOTS:
		msg_label.text = I18n.t("All %d slots are full. Tap a slot to remove a part.") % Circuit.MAX_SLOTS
		return
	var cost: int = Circuit.analyze(parts, _emitter()).cost + int(ComponentDB.get_item(id).cost)
	if cost > Circuit.BUDGET:
		msg_label.text = I18n.t("Not enough build points (%d / %d).") % [cost, Circuit.BUDGET]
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
		if not Circuit.analyze(w.parts, w.get("emitter", "gun")).valid:
			msg_label.text = I18n.t("'%s' has no power source – add a battery before saving.") % w.name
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

	var parts := _parts()
	circuit_view.set_circuit(parts, _emitter())
	for id in emitter_buttons:
		emitter_buttons[id].button_pressed = id == _emitter()

	var s := Circuit.analyze(parts, _emitter())
	budget_label.text = I18n.t("Build points: %d / %d     Slots: %d / %d") % [s.cost, Circuit.BUDGET, parts.size(), Circuit.MAX_SLOTS]
	stats_label.text = _stats_text(s)


func _stats_text(s: Dictionary) -> String:
	var t := "[b][color=#ffd23f]%s[/color][/b]\n" % I18n.t("CIRCUIT")
	t += "V  = %.0f V\n" % s.v
	t += "R  = %.0f Ω  %s\n" % [s.r, I18n.t("(incl. %.0f Ω internal)") % Circuit.R_INTERNAL]
	var i_col := "#ff6b6b" if s.overload else ("#f6bb42" if s.clamped else "#7bd389")
	t += "I  = [color=%s]%.2f A[/color]  /  %s\n" % [i_col, s.i, I18n.t("limit %.0f A") % s.i_max]
	t += "P  = I²R = %.1f W\n\n" % s.p
	t += "[b][color=#ffd23f]%s[/color][/b]\n" % I18n.t("COMBAT")
	if not s.valid:
		t += "[color=#ff6b6b]%s[/color]\n" % "\n".join(s.errors)
		t += _advice(s)
		return t
	t += "%s : [b]%d[/b]\n" % [I18n.t("Damage"), s.damage]
	t += "%s : %d\n" % [I18n.t("Energy"), s.energy]
	var e := EmitterDB.get_item(s.emitter)
	t += "[color=%s]%s[/color]\n[font_size=15]%s[/font_size]\n" % [e.color, I18n.t(e.name), I18n.t(e.desc)]
	if s.overload:
		t += "[color=#ff6b6b]%s[/color]\n" % (I18n.t("OVERLOAD! Backfire %d HP per shot") % s.backfire)
	if s.clamped:
		t += "[color=#f6bb42]%s[/color]\n" % (I18n.t("Fuse clamps I at %.0f A") % s.i_max)
	var fx := {
		"burst": "Capacitor: x1.6, +1.6 s cooldown",
		"dot": "Inductor: back-EMF 20% x2 (ignores guard)",
		"pierce": "Diode: pierces guard",
		"dazzle": "LED: enemy shots scatter for 2 s",
	}
	for tag in s.tags:
		if fx.has(tag):
			t += "• %s\n" % I18n.t(fx[tag])
	t += _advice(s)
	return t


## 白話建議：不懂歐姆定律也知道下一步該怎麼改。
static func _advice(s: Dictionary) -> String:
	var tip := ""
	if s.v <= 0.0:
		tip = "No battery = no push = no current. Add a battery first."
	elif not s.valid:
		tip = "Too many parts or points. Remove something (tap a part in the circuit)."
	elif s.overload:
		tip = "Too much current: every shot burns you. Add a resistor (less current), a heatsink (higher limit) or a fuse (caps it)."
	elif s.clamped:
		tip = "The fuse keeps you safe, but voltage above the limit is wasted. Fewer batteries may cost less."
	elif s.i < s.i_max * 0.5:
		tip = "Lots of headroom. Add a battery or remove a resistor for more current = much more damage."
	elif s.i >= s.i_max * 0.8:
		tip = "Close to the limit without overloading. Strong and safe!"
	else:
		tip = "Safe. A little more current would still fit under the limit."
	return "\n[color=#9ad7ff][b]%s[/b] %s[/color]\n" % [I18n.t("Tip:"), I18n.t(tip)]
