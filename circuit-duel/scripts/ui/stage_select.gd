extends Control
## 關卡選擇：3×3 卡片，依場地分欄；未解鎖顯示鎖定、已清除標示 CLEARED。

signal back
signal picked(index: int)


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = I18n.t("STAGE SELECT")
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var bk := Button.new()
	bk.text = I18n.t("Back")
	bk.custom_minimum_size = Vector2(120, 56)
	bk.pressed.connect(func(): back.emit())
	header.add_child(bk)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root.add_child(cols)
	var arenas := ["lab", "substation", "datacenter"]
	for a in arenas:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		cols.add_child(col)
		var L := ArenaLayouts.get_layout(a)
		var head := Label.new()
		head.text = I18n.t(L.name)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.add_theme_color_override("font_color", Color(L.edge))
		head.add_theme_font_size_override("font_size", 24)
		col.add_child(head)
		for i in Game.STAGES.size():
			var st: Dictionary = Game.STAGES[i]
			if st.arena != a:
				continue
			col.add_child(_card(i, st))

	var tip := Label.new()
	var locked: Array = []
	for id in Game.UNLOCKS:
		if not Game.is_unlocked(id):
			locked.append(I18n.t("%s (stage %d)") % [I18n.t(ComponentDB.get_item(id).name), Game.UNLOCKS[id]])
	tip.text = I18n.t("All components unlocked.") if locked.is_empty() else I18n.t("Clear stages to unlock: ") + ", ".join(locked)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", Color("#9aa3d6"))
	root.add_child(tip)


func _card(i: int, st: Dictionary) -> Button:
	var b := Button.new()
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 120)
	var boss: bool = st.get("boss", false)
	var status := ""
	if i < Game.cleared:
		status = I18n.t("CLEARED")
	elif not Game.stage_unlocked(i):
		status = I18n.t("LOCKED")
	b.text = "%d%s\n%s\n%s" % [i + 1, "  " + I18n.t("BOSS") if boss else "", st.name if Game.stage_unlocked(i) else "???", status]
	b.disabled = not Game.stage_unlocked(i)
	if not b.disabled:
		b.add_theme_color_override("font_color", Color(st.color))
		b.add_theme_color_override("font_hover_color", Color(st.color).lightened(0.3))
	if boss:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#2b2240")
		sb.border_color = Color(st.color) if not b.disabled else Color("#3d4676")
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(10)
		b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(func(): picked.emit(i))
	return b
