extends Node
## 遠征模式截圖（開發用）：
## xvfb-run godot --path . res://tests/run_shots.tscn -- <output_dir>

var out_dir := "user://run_shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	I18n.lang = "zh_TW"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("0_menu")
	Game.run = Run.new(7)
	main.show_run_reward()
	await _seconds(0.3)
	await _shot("1_start_pick")
	Game.run.apply({"type": "part", "id": "bat_9v"}, 0)
	Game.run.apply({"type": "part", "id": "cap"}, 1)
	main.show_run_room()
	await _seconds(0.8)
	await _shot("2_room_title")
	var a = main.current
	a.fighters[0].controller = AIController.new(0.8, 3)
	await _seconds(4.0)
	await _shot("3_mob_fight")
	await _seconds(5.0)
	await _shot("4_mob_fight2")
	Game.run.room = 1
	Game.run.hp = 90.0
	main.show_run_reward()
	await _seconds(0.3)
	await _shot("5_reward")
	Game.run.room = 3
	main.show_run_room()
	a = main.current
	a.fighters[0].controller = AIController.new(0.8, 3)
	await _seconds(6.0)
	await _shot("6_overrun")
	Game.run.room = 4
	main.show_run_room()
	a = main.current
	a.fighters[0].controller = AIController.new(0.8, 3)
	await _seconds(5.0)
	await _shot("7_boss")
	a.fighters[0].take_hit({"damage": 999, "tags": {}}, 1.0)
	await _seconds(3.5)
	await _shot("8_run_over")
	get_tree().quit()


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, n])
	print("saved ", n)
