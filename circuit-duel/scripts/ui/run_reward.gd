extends Control
## 遠征獎勵畫面：三選一。元件與輸出裝置要選裝到哪一把武器，按鈕上直接顯示裝上後的數值變化
##（玩家不用懂歐姆定律，看「傷害 10 → 40、⚠ 過載自傷 14」就能決定）。

signal picked
signal quit_run

var run: Run


func _ready() -> void:
	var offers := run.offers()
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var title := Label.new()
	title.text = I18n.t("Room %d/%d cleared - pick one upgrade") % [run.room, Run.ROOMS] if run.started else I18n.t("Pick a starting upgrade")
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var status := Label.new()
	status.text = I18n.t("HP %d / %d") % [roundi(run.hp), roundi(run.max_hp)]
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", Color("#7bd389") if run.hp > run.max_hp * 0.5 else Color("#ff8a8a"))
	vb.add_child(status)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(row)
	var first: Button
	for o in offers:
		var b := _card(row, o)
		if first == null:
			first = b
	if first:
		first.grab_focus.call_deferred()

	# 目前的配裝
	var load := PanelContainer.new()
	vb.add_child(load)
	var lv := VBoxContainer.new()
	load.add_child(lv)
	for k in run.weapons.size():
		var l := Label.new()
		l.text = _weapon_line(k)
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Color("#c8d0f0"))
		lv.add_child(l)
	var quit := Button.new()
	quit.text = I18n.t("Abandon run")
	quit.custom_minimum_size = Vector2(220, 44)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_END
	quit.add_theme_font_size_override("font_size", 16)
	quit.pressed.connect(func(): quit_run.emit())
	vb.add_child(quit)


func _info(o: Dictionary) -> Dictionary:
	match o.type:
		"part":
			var c: Dictionary = ComponentDB.ITEMS[o.id]
			return {"kind": I18n.t("COMPONENT"), "name": I18n.t(c.name), "desc": I18n.t(c.desc), "color": Color(c.color), "short": c.short}
		"emitter":
			var e: Dictionary = EmitterDB.ITEMS[o.id]
			return {"kind": I18n.t("OUTPUT DEVICE"), "name": I18n.t(e.name), "desc": I18n.t(e.desc), "color": Color(e.color), "short": I18n.t(e.short)}
		"repair":
			return {"kind": I18n.t("REPAIR"), "name": I18n.t("Field Repair"), "desc": I18n.t("Restore 40% of max HP."), "color": Color("#7bd389"), "short": "+HP"}
	var m: Dictionary = Run.MODS[o.id]
	return {"kind": I18n.t("MODULE"), "name": I18n.t(m.name), "desc": I18n.t(m.desc), "color": Color(m.color), "short": "MOD"}


func _card(parent: Control, o: Dictionary) -> Button:
	var info := _info(o)
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1c2140")
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(18)
	sb.border_color = info.color
	sb.set_border_width_all(2)
	sb.border_width_top = 8
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var kind := Label.new()
	kind.text = "%s  ·  %s" % [info.kind, info.short]
	kind.add_theme_font_size_override("font_size", 16)
	kind.add_theme_color_override("font_color", info.color)
	vb.add_child(kind)
	var name_l := Label.new()
	name_l.text = info.name
	name_l.add_theme_font_size_override("font_size", 30)
	vb.add_child(name_l)
	var desc := Label.new()
	desc.text = info.desc
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color("#c8d0f0"))
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(desc)
	var first: Button
	if o.type in ["part", "emitter"]:
		for k in run.weapons.size():
			var b := Button.new()
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_font_size_override("font_size", 18)
			b.custom_minimum_size = Vector2(0, 84)
			if run.can_apply(o, k):
				b.text = _change_text(o, k)
				if run.preview(o, k).backfire > 0:
					b.add_theme_color_override("font_color", Color("#ff9f6b"))
				b.pressed.connect(_take.bind(o, k))
			else:
				b.text = "%s\n%s" % [I18n.t("Weapon %d") % (k + 1), I18n.t("Already fitted") if o.type == "emitter" else I18n.t("No free slot")]
				b.disabled = true
			vb.add_child(b)
			if first == null and not b.disabled:
				first = b
	else:
		var b := Button.new()
		b.text = I18n.t("Take")
		b.custom_minimum_size = Vector2(0, 84)
		b.pressed.connect(_take.bind(o, 0))
		vb.add_child(b)
		first = b
	return first


## 「武器 1 · Arc Gun：傷害 10 → 40 · 能量 3 → 6 / ⚠ 過載：每次開火自傷 14」
func _change_text(o: Dictionary, k: int) -> String:
	var a := run.stats(k)
	var b := run.preview(o, k)
	var s := "%s · %s\n" % [I18n.t("Weapon %d") % (k + 1), I18n.t(EmitterDB.get_item(b.emitter).name)]
	s += I18n.t("Damage %d → %d   Energy %d → %d") % [a.damage, b.damage, a.energy, b.energy]
	if b.backfire > 0:
		s += "\n" + I18n.t("⚠ Overload: %d self-damage per shot") % b.backfire
	elif a.backfire > 0:
		s += "\n" + I18n.t("Overload fixed")
	elif b.energy > Fighter.MAX_ENERGY:
		s += "\n" + I18n.t("⚠ Needs more energy than you can hold")
	return s


func _weapon_line(k: int) -> String:
	var w: Dictionary = run.weapons[k]
	var st := run.stats(k)
	var parts: Array = []
	for id in w.parts:
		parts.append(ComponentDB.ITEMS[id].short)
	var s := "%s · %s  [%s]   %s" % [I18n.t("Weapon %d") % (k + 1), I18n.t(EmitterDB.get_item(st.emitter).name), "  ".join(parts),
		I18n.t("Damage %d · Energy %d") % [st.damage, st.energy]]
	if st.backfire > 0:
		s += "   " + I18n.t("⚠ Overload: %d self-damage per shot") % st.backfire
	return s


func _take(o: Dictionary, k: int) -> void:
	run.apply(o, k)
	Sfx.play("go", 1.2, -6.0, 0.0)
	picked.emit()
