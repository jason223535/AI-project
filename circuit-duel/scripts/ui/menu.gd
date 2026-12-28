extends Control
## 主選單。

signal start_battle
signal start_versus
signal open_workshop
signal open_stages
signal open_howto
signal start_deck


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.custom_minimum_size = Vector2(420, 0)
	center.add_child(vb)

	var title := Label.new()
	title.text = "CIRCUIT DUEL"
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := Label.new()
	sub.text = I18n.t("Wire your own weapons. Mind the current.")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#9aa3d6"))
	vb.add_child(sub)

	var enemy: Dictionary = Game.current_enemy()
	var progress := I18n.t("ALL CLEARED - replay any time") if Game.all_cleared() else Game.stage_title(Game.stage)
	var info := Label.new()
	info.text = progress
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(info)

	# 新玩家：教學按鈕放最上面並高亮
	var howto_text := I18n.t("How to Play") if Game.howto_seen else I18n.t("New here? How to Play")
	var howto: Button
	if not Game.howto_seen:
		howto = _button(vb, howto_text, func(): open_howto.emit())
		howto.add_theme_color_override("font_color", Color("#14182b"))
		howto.add_theme_color_override("font_hover_color", Color("#14182b"))
		var hl := StyleBoxFlat.new()
		hl.bg_color = Color("#ffd23f")
		hl.set_corner_radius_all(10)
		hl.set_content_margin_all(12)
		howto.add_theme_stylebox_override("normal", hl)
		var hh := hl.duplicate()
		hh.bg_color = Color("#ffe27a")
		howto.add_theme_stylebox_override("hover", hh)
	# 電路牌組（新玩法原型）：放最上面
	var deck_text := I18n.t("Circuit Deck (new)")
	if Game.deck_run and not Game.deck_run.over:
		deck_text = I18n.t("Continue deck run - stop %d/%d") % [Game.deck_run.node + 1, DeckRun.NODES.size()]
	elif Game.deck_wins > 0:
		deck_text += "   " + I18n.t("cleared x%d") % Game.deck_wins
	var rb := _button(vb, deck_text, func(): start_deck.emit())
	rb.add_theme_color_override("font_color", Color("#7dffb0"))
	_button(vb, I18n.t("Fight: %s") % enemy.name, func(): start_battle.emit())
	_button(vb, I18n.t("Local 2P Versus"), func(): start_versus.emit())
	_button(vb, I18n.t("Workshop"), func(): open_workshop.emit())
	_button(vb, I18n.t("Stage Select"), func(): open_stages.emit())
	if Game.howto_seen:
		_button(vb, howto_text, func(): open_howto.emit())
	var snd := I18n.t("Sound: Off")
	if Game.sound_on:
		snd = I18n.t("Sound: Music + SFX") if Game.music_on else I18n.t("Sound: SFX only")
	# 設定列：聲音與畫質並排，節省垂直空間
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	_button(row, snd, _toggle_sound).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row, I18n.t("Graphics: Low (smoother)") if Game.low_fx else I18n.t("Graphics: High"), _toggle_fx).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	vb.add_child(row2)
	_button(row2, I18n.t("View: 2.5D (beta)") if Game.view_25d else I18n.t("View: 2D"), _toggle_view).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row2, I18n.t("Language: %s") % I18n.LANG_NAMES[I18n.lang], _toggle_lang).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_button(vb, I18n.t("Quit"), func(): get_tree().quit())


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## 三段循環：音樂+音效 → 只有音效 → 全關 → 音樂+音效
func _toggle_sound() -> void:
	if Game.sound_on and Game.music_on:
		Game.music_on = false
	elif Game.sound_on:
		Game.sound_on = false
	else:
		Game.sound_on = true
		Game.music_on = true
	Sfx.set_enabled(Game.sound_on)
	Sfx.set_music_enabled(Game.music_on)
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()


func _toggle_fx() -> void:
	Game.low_fx = not Game.low_fx
	Neon.low = Game.low_fx
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()


func _toggle_view() -> void:
	Game.view_25d = not Game.view_25d
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()


func _toggle_lang() -> void:
	I18n.lang = I18n.next_lang()
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()
