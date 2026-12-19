extends Control
## 主選單。

signal start_battle
signal start_versus
signal open_workshop


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(420, 0)
	center.add_child(vb)

	var title := Label.new()
	title.text = "CIRCUIT DUEL"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Wire your own weapons. Mind the current."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#9aa3d6"))
	vb.add_child(sub)

	var enemy: Dictionary = Game.current_enemy()
	var progress := "ALL CLEARED - replay any time" if Game.all_cleared() else "Stage %d / %d" % [Game.stage + 1, Game.STAGES.size()]
	var info := Label.new()
	info.text = progress
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(info)

	_button(vb, "Fight: %s" % enemy.name, func(): start_battle.emit())
	_button(vb, "Local 2P Versus", func(): start_versus.emit())
	_button(vb, "Workshop", func(): open_workshop.emit())
	if Game.cleared > 0:
		_button(vb, "Stage select: %d" % (Game.stage + 1), _cycle_stage)
	_button(vb, "Sound: %s" % ("On" if Game.sound_on else "Off"), _toggle_sound)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_button(vb, "Quit", func(): get_tree().quit())


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 64)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## 已解鎖的關卡之間循環切換，然後重建選單。
func _cycle_stage() -> void:
	var unlocked := mini(Game.cleared + 1, Game.STAGES.size())
	Game.stage = (Game.stage + 1) % unlocked
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()


func _toggle_sound() -> void:
	Game.sound_on = not Game.sound_on
	Sfx.set_enabled(Game.sound_on)
	Game.save_game()
	for c in get_children():
		c.queue_free()
	_ready()
