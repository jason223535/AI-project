extends Node
## 電路牌組截圖（開發用）：xvfb-run godot --path . res://tests/deck_shots.tscn -- <output_dir>

var out_dir := "user://deck_shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	I18n.lang = "zh_TW"
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.deck_best = 0
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("0_menu")
	main.start_deck()
	await _seconds(0.2)
	await _shot("1_intro")
	Game.deck_run = DeckRun.new(5)
	main.show_deck_node()
	var s = main.current
	await _seconds(0.2)
	await _shot("2_turn_start")
	# 真的用滑鼠點一張手牌、再點回來，確認輸入有接上
	var n0: int = s.b.hand.size()
	await _click(s._hand_rect(0).get_center() + s._origin())
	print("CLICK place ", "ok" if s.b.hand.size() == n0 - 1 and s.b.slots[0] != "" else "FAIL")
	await _click(s._slot_rect(0).get_center() + s._origin())
	print("CLICK unplace ", "ok" if s.b.hand.size() == n0 else "FAIL")
	s.b.hand = ["nine", "aa", "laser", "coil", "fuse"]
	s.b.place(0)
	s.b.place(1)
	s.b.place(0)
	await _seconds(0.1)
	await _shot("3_placed")
	s.b.place(0)
	s._hover = {"kind": "hand", "i": 0}
	await _seconds(0.1)
	await _shot("4_overload")
	s._hover = {}
	s._act({"kind": "power"})
	await _seconds(0.75)
	await _shot("5_power")
	await _seconds(2.6)
	await _shot("6_enemy_turn")
	await _seconds(1.5)
	Game.deck_run.node = 4
	Game.deck_run.relics = ["slot", "fan"]
	Game.deck_run.deck += ["tesla", "welder", "transistor", "cap", "heater"]
	main.show_deck_node()
	s = main.current
	s.b.hand = ["pack", "transistor", "welder", "tesla", "heater", "cap", "rust"]
	for k in 5:
		s.b.place(0)
	await _seconds(0.2)
	await _shot("7_duo")
	Game.deck_run.node = 5
	main.show_deck_node()
	main.current.b.auto_place()
	await _seconds(0.2)
	await _shot("8_boss")
	main._deck_choice("card", main.show_menu)
	await _seconds(0.2)
	await _shot("9_card_reward")
	main._deck_choice("relic", main.show_menu)
	await _seconds(0.2)
	await _shot("10_relic")
	main._deck_choice("bench", main.show_menu)
	await _seconds(0.2)
	await _shot("11_bench")
	main._deck_choice("lost", main.show_menu)
	await _seconds(0.2)
	await _shot("12_lost")
	get_tree().quit()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, n])
	print("saved ", n)


func _click(p: Vector2) -> void:
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = p
		ev.global_position = p
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
