extends Node
## 自動導覽 + 截圖（開發用）：
## xvfb-run godot --path . res://tests/tour.tscn -- <output_dir> [en|zh_TW]
## 依序開啟 Menu → Workshop → AI vs AI 對戰 → 手機觸控版面，各存一張 PNG。

var out_dir := "user://tour"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	I18n.lang = args[1] if args.size() > 1 else "en"   # 第 2 個參數：語言 (en / zh_TW)
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.weapons = Game.default_weapons()
	Game.stage = 0
	Game.howto_seen = false   # 主選單顯示高亮的教學按鈕
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _shot("1_menu")

	# 新手教學各頁 + 訓練場
	main.show_howto()
	await _frames(3)
	var ht = main.current
	for pg in [0, 1, 2, 3, 4, 6]:
		ht._go(pg)
		await _seconds(0.3)
		await _shot("1h_howto_%d" % (pg + 1))
	main.show_battle("training")
	await _seconds(3.6)
	await _shot("1t_training")
	var tr = main.current
	for i in 6:
		tr._tutorial_advance()
	await _seconds(2.4)
	await _shot("1u_training_guard")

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
		{"name": "Coil Baton", "parts": ["bat_9v", "inductor", "cap", "fuse"], "emitter": "baton"},
	]
	main.show_battle("demo")
	await _seconds(0.9)
	await _shot("4_countdown")
	# 等到第一次命中（hit-stop 生效的瞬間）再截圖
	var arena = main.current
	var t := 0.0
	while arena.frozen <= 0.0 and t < 12.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _shot("5_fight_hit")
	await _seconds(2.5)
	await _shot("5b_fight")

	main.show_battle("cpu", true)   # 強制顯示手機觸控按鈕
	await _seconds(1.0)
	await _shot("6_mobile_touch")

	# 關卡選擇（假設已清到第 5 關）
	var saved_cleared: int = Game.cleared
	var saved_unlock: bool = Game.unlock_all
	Game.cleared = 5
	Game.unlock_all = false
	main.show_stage_select()
	await _shot("7_stage_select")
	main.current._toggle_test()
	await _shot("7b_stage_select_test")

	# 工坊：輸出裝置（測試開關開著 → 全部可選）
	main.show_workshop()
	await _frames(3)
	main.current._on_emitter("tesla")
	await _shot("7c_workshop_tesla")
	main.current._on_emitter("mine")
	await _shot("7d_workshop_mine")

	# 變電所：等電弧柱放電時截圖
	Game.stage = 4
	main.show_battle("demo")
	arena = main.current
	t = 0.0
	while t < 15.0 and not (arena.hazards.size() > 0 and arena.hazards[0].state == "on"):
		await get_tree().process_frame
		t += get_process_delta_time()
	await _seconds(0.3)
	await _shot("8_substation_arc")

	# 資料中心：移動平台 + 線圈蓄電（Choke Mk.II）
	Game.stage = 7
	main.show_battle("demo")
	arena = main.current
	t = 0.0
	while t < 20.0 and not (t > 4.0 and _charging(arena)):
		await get_tree().process_frame
		t += get_process_delta_time()
	await _shot("9_datacenter_tesla")

	# 地雷（Ripple Drone）
	Game.stage = 6
	main.show_battle("demo")
	t = 0.0
	while t < 20.0 and get_tree().get_nodes_in_group("mines").filter(func(m): return m.landed).is_empty():
		await get_tree().process_frame
		t += get_process_delta_time()
	await _seconds(0.4)
	await _shot("10_mine")

	# Boss 專屬招式：預警與發動各拍一張
	for bs in [[2, "slam"], [5, "beam"], [8, "grid"]]:
		Game.stage = bs[0]
		main.show_battle("demo")
		var ba = main.current
		var bm: BossMove = ba.fighters[1].boss_move
		bm.cd = 0.5
		var tt := 0.0
		while bm.state != "warn" and tt < 20.0:
			await get_tree().process_frame
			tt += get_process_delta_time()
		await _seconds(bm.info().warn * 0.6)
		await _shot("11_boss_%s_warn" % bs[1])
		tt = 0.0
		while not (bm.state == "active" or (bs[1] == "slam" and not bm._waves.is_empty())) and tt < 5.0:
			await get_tree().process_frame
			tt += get_process_delta_time()
		await _frames(3 if bs[1] != "slam" else 10)
		await _shot("11_boss_%s_hit" % bs[1])
	# 必殺 + 連段 HUD
	Game.stage = 0
	main.show_battle("demo")
	await _seconds(4.0)
	var sa = main.current
	var me: Fighter = sa.fighters[0]
	me.charge = Fighter.CHARGE_MAX
	me.combo_show = 5
	me.combo_show_t = 1.3
	await _shot("12_super_ready")
	me.overdrive.activate()
	await _seconds(0.15)
	await _shot("12_super_cast")
	var tt2 := 0.0
	while me.overdrive.state != "active" and tt2 < 3.0:
		await get_tree().process_frame
		tt2 += get_process_delta_time()
	await _frames(2)
	await _shot("12_super_beam")
	Game.unlock_all = saved_unlock
	Game.cleared = saved_cleared
	Game.stage = 0
	print("TOUR OK")
	get_tree().quit()


func _charging(arena: Node) -> bool:
	for f in arena.fighters:
		if f.windup > 0.08 and f.windup_stats.get("emitter", "") == "tesla":
			return true
	return false


func _seconds(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("saved ", name)
