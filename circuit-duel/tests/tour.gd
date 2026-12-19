extends Node
## 自動導覽 + 截圖（開發用）：
## xvfb-run godot --path . res://tests/tour.tscn -- <output_dir>
## 依序開啟 Menu → Workshop（加元件）→ Battle（打幾回合），各存一張 PNG。

var out_dir := "user://tour"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.weapons = Game.default_weapons()
	Game.stage = 0
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("1_menu")

	main.show_workshop()
	await _frames(3)
	var ws = main.current
	ws._on_tab(0)
	ws._on_add("bat_9v")
	ws._on_add("res_2")
	ws._on_add("diode")
	await _shot("2_workshop")
	ws._on_add("bat_24v")  # 超過預算 → 顯示提示
	await _shot("3_workshop_budget")
	ws._on_tab(1)
	while not ws._parts().is_empty():
		ws._on_remove(0)
	ws._on_add("bat_24v")
	ws._on_add("bat_9v")   # 33V / 2Ω = 16.5A → 過載
	await _shot("3b_workshop_overload")
	ws._on_save()

	Game.weapons = [
		{"name": "Needle", "parts": ["bat_9v", "bat_9v", "res_2", "diode", "led"]},
		{"name": "Coil Gun", "parts": ["bat_9v", "inductor", "cap", "fuse"]},
	]
	main.show_battle()
	await _frames(3)
	var bt = main.current
	bt.engine.rng.seed = 7
	for k in [0, 1, 0, 3, 0]:
		if bt.engine.winner != BattleEngine.Result.NONE:
			break
		var act: int = k
		if bt.engine.why_not(0, act) != "":
			act = BattleEngine.Act.RECHARGE
		await bt._on_action(act)
	await _shot("4_battle")
	print("TOUR OK")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
