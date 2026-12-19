extends Control
## 對戰畫面：上方雙方狀態、中間戰鬥紀錄、下方行動按鈕。

signal leave
signal retry
signal to_workshop

var engine := BattleEngine.new()
var panels: Array[Dictionary] = []   # 每方 {hp_bar, hp_label, en_bar, en_label, status, views}
var log_label: RichTextLabel
var action_buttons: Array[Button] = []
var result_box: HBoxContainer
var busy := false


func _ready() -> void:
	var enemy: Dictionary = Game.current_enemy()
	engine.setup("Player", Game.weapons, enemy.name, enemy.weapons)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	for i in 2:
		top.add_child(_fighter_panel(i))

	var log_panel := PanelContainer.new()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(log_panel)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.add_theme_font_size_override("normal_font_size", 20)
	log_panel.add_child(log_label)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	var labels := []
	for w in engine.fighters[0].weapons:
		labels.append(w.name)
	labels.append("Insulate")
	labels.append("Recharge")
	for k in labels.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_action.bind(k))
		actions.add_child(b)
		action_buttons.append(b)

	result_box = HBoxContainer.new()
	result_box.add_theme_constant_override("separation", 10)
	result_box.visible = false
	root.add_child(result_box)

	_say("[color=#ffd23f]%s[/color] enters the arena. Your move!" % enemy.name)
	_refresh()


func _fighter_panel(i: int) -> PanelContainer:
	var f: Dictionary = engine.fighters[i]
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	p.add_child(vb)
	var name_l := Label.new()
	name_l.text = f.name
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color("#7bd389") if i == 0 else Color("#ff6b6b"))
	vb.add_child(name_l)
	var d := {}
	d.hp_bar = _bar(vb, BattleEngine.MAX_HP, Color("#ff6b6b"))
	d.hp_label = _small(vb)
	d.en_bar = _bar(vb, BattleEngine.MAX_ENERGY, Color("#4ecdc4"))
	d.en_label = _small(vb)
	d.status = _small(vb)
	d.status.add_theme_color_override("font_color", Color("#f6bb42"))
	var gear := _small(vb)
	var lines := []
	for w in f.weapons:
		lines.append("%s: %d dmg / %d en%s" % [w.name, w.stats.damage, w.stats.energy,
			"  (backfire %d)" % w.stats.backfire if w.stats.backfire > 0 else ""])
	gear.text = "\n".join(lines)
	gear.add_theme_color_override("font_color", Color("#9aa3d6"))
	# 兩把武器的迷你電路圖
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	d.views = []
	for w in f.weapons:
		var cv := CircuitView.new()
		cv.compact = true
		cv.interactive = false
		cv.custom_minimum_size = Vector2(0, 70)
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.set_circuit(w.parts)
		row.add_child(cv)
		d.views.append(cv)
	panels.append(d)
	return p


func _bar(parent: Control, max_v: int, col: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = max_v
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(6)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#0f1226")
	bg.set_corner_radius_all(6)
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", bg)
	parent.add_child(b)
	return b


func _small(parent: Control) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 18)
	parent.add_child(l)
	return l


func _say(text: String) -> void:
	log_label.append_text(text + "\n")


func _on_action(k: int) -> void:
	if busy or engine.winner != BattleEngine.Result.NONE:
		return
	busy = true
	_refresh()
	var start := engine.messages.size()
	_flash(0, k)
	engine.do_action(0, k)
	_flush(start)
	_refresh()
	if engine.winner == BattleEngine.Result.NONE:
		await get_tree().create_timer(0.6).timeout   # 讓玩家看得到敵人「思考」
		start = engine.messages.size()
		engine.start_turn(1)
		if engine.winner == BattleEngine.Result.NONE:
			var ai_act := engine.ai_choose(1)
			if engine.why_not(1, ai_act) == "":
				_flash(1, ai_act)
			engine.do_action(1, ai_act)
		if engine.winner == BattleEngine.Result.NONE:
			engine.turn += 1
			engine.start_turn(0)
		_flush(start)
	busy = false
	_refresh()
	if engine.winner != BattleEngine.Result.NONE:
		_show_result()


## 開火時讓該武器的電路圖閃一下。
func _flash(idx: int, act: int) -> void:
	var views: Array = panels[idx].views
	if act >= views.size() or engine.why_not(idx, act) != "":
		return
	var cv: CircuitView = views[act]
	cv.modulate = Color(2.2, 2.2, 1.6)
	create_tween().tween_property(cv, "modulate", Color.WHITE, 0.45)


func _flush(from: int) -> void:
	for i in range(from, engine.messages.size()):
		var m: String = engine.messages[i]
		if m.begins_with(engine.fighters[1].name):
			m = "[color=#ff8a8a]%s[/color]" % m
		elif m.begins_with("OVERLOAD"):
			m = "[color=#ff6b6b][b]%s[/b][/color]" % m
		elif m.begins_with("==="):
			m = "[color=#ffd23f][b]%s[/b][/color]" % m
		_say(m)


func _refresh() -> void:
	for i in 2:
		var f: Dictionary = engine.fighters[i]
		var d: Dictionary = panels[i]
		d.hp_bar.value = maxi(0, f.hp)
		d.hp_label.text = "HP %d / %d" % [maxi(0, f.hp), BattleEngine.MAX_HP]
		d.en_bar.value = f.energy
		d.en_label.text = "Energy %d / %d" % [f.energy, BattleEngine.MAX_ENERGY]
		var st := []
		if f.guard: st.append("INSULATED")
		if f.dazzled: st.append("DAZZLED")
		if not f.burns.is_empty(): st.append("BACK-EMF")
		d.status.text = " ".join(st)
	var me: Dictionary = engine.fighters[0]
	for k in action_buttons.size():
		var b := action_buttons[k]
		var reason := engine.why_not(0, k)
		if k < me.weapons.size():
			var w: Dictionary = me.weapons[k]
			b.text = "%s\n%d dmg · %d en" % [w.name, w.stats.damage, w.stats.energy]
			if reason != "":
				b.text = "%s\n%s" % [w.name, reason]
		elif k == BattleEngine.Act.GUARD:
			b.text = "Insulate\n-%d%% dmg" % int(BattleEngine.GUARD_REDUCTION * 100)
		else:
			b.text = "Recharge\n+%d en" % BattleEngine.RECHARGE_BONUS
		b.disabled = busy or reason != "" or engine.winner != BattleEngine.Result.NONE


func _show_result() -> void:
	var won := engine.winner == BattleEngine.Result.PLAYER
	if won:
		Game.on_battle_won()
	_say("\n[b]%s[/b]" % ("VICTORY! Next stage unlocked." if won else "Defeated. Rewire your weapons and try again."))
	for c in result_box.get_children():
		c.queue_free()
	var opts := [["Retry", func(): retry.emit()], ["Workshop", func(): to_workshop.emit()], ["Menu", func(): leave.emit()]]
	if won:
		opts[0] = ["Next battle", func(): retry.emit()]
	for o in opts:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(0, 72)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(o[1])
		result_box.add_child(b)
	result_box.visible = true
