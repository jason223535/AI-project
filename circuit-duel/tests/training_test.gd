extends Node
## 訓練場流程測試：用模擬按鍵逐步完成 8 個步驟，最後一步前假人打不倒。
## godot --headless --path . --fixed-fps 60 res://tests/training_test.tscn

const MainScript := preload("res://scripts/main.gd")
var failures := 0


func check(cond: bool, label: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + label)
	if not cond:
		failures += 1


func _ready() -> void:
	var m: Control = MainScript.new()
	add_child(m)
	m.show_battle("training")
	await _frames(2)
	var a: Arena = m.current
	var p: Fighter = a.fighters[0]
	var bot: Fighter = a.fighters[1]
	while a.locked:
		await _frames(1)
	check(a.tutorial_step_id() == "move", "starts at move")
	await _hold("p1_right", 50)
	check(a.tutorial_step_id() == "jump", "move -> jump")
	await _tap("p1_jump")
	await _frames(10)
	check(a.tutorial_step_id() == "double", "jump -> double")
	await _tap("p1_jump")
	await _frames(5)
	check(a.tutorial_step_id() == "drop", "double -> drop")
	await _frames(60)
	p.position = Vector2(325, 440)   # 放上左邊平台
	p.velocity = Vector2.ZERO
	await _frames(30)
	await _tap("p1_down")
	await _frames(5)
	check(a.tutorial_step_id() == "combo", "drop -> combo")
	await _frames(60)
	# 近身四連段：連按攻擊
	p.position = Vector2(700, Arena.FLOOR_Y - 2)
	bot.position = Vector2(760, Arena.FLOOR_Y - 2)
	p.velocity = Vector2.ZERO
	await _frames(5)
	var guard_n := 0
	while a.tutorial_step_id() == "combo" and guard_n < 60:
		await _tap("p1_attack")
		guard_n += 1
	check(a.tutorial_step_id() == "launch", "combo -> launch (%d presses, combo %d)" % [guard_n, p.combo])
	var saw_down := false
	for i in 120:
		await _frames(1)
		saw_down = saw_down or bot.down_t > 0.0
	check(saw_down, "4th hit knocks down")
	check(bot.down_t <= 0.0 and bot.protect <= 0.0 and not bot.down_pending, "bot gets back up")
	# 挑飛 → 跳 → 空中追打
	p.position = Vector2(700, Arena.FLOOR_Y - 2)
	bot.position = Vector2(760, Arena.FLOOR_Y - 2)
	await _frames(5)
	Input.action_press("p1_down")
	await _tap("p1_attack")
	Input.action_release("p1_down")
	await _frames(14)
	check(bot.down_pending and bot.position.y < Arena.FLOOR_Y - 20.0, "launcher lifts the bot")
	await _tap("p1_jump")
	var n2 := 0
	while a.tutorial_step_id() == "launch" and n2 < 25:
		await _tap("p1_attack")
		n2 += 1
	check(a.tutorial_step_id() == "fire1", "launch -> fire1 (%d presses)" % n2)
	await _frames(150)
	# 開火前把假人變成可被打的狀態以外：確認它在打不倒的步驟中不會死
	bot.hp = 1.0
	bot.take_hit({"damage": 500, "tags": [], "emitter": "gun"}, 1.0)
	check(not bot.ko and bot.hp >= bot.max_hp - 0.1, "bot invulnerable before last step")
	await _frames(20)   # 等 hit-stop 結束
	await _tap("p1_fire1")
	await _frames(5)
	check(a.tutorial_step_id() == "fire2", "fire1 -> fire2")
	await _frames(30)
	await _tap("p1_fire2")
	await _frames(5)
	check(a.tutorial_step_id() == "guard", "fire2 -> guard")
	# 站在地上、面對假人，按住防禦等它開槍
	await _frames(60)
	p.position = Vector2(700, Arena.FLOOR_Y - 2)
	Input.action_press("p1_guard")
	var t := 0
	while a.tutorial_step_id() == "guard" and t < 600:
		await _frames(1)
		t += 1
	Input.action_release("p1_guard")
	check(a.tutorial_step_id() == "defeat", "guard -> defeat (%d frames)" % t)
	check(bot.min_hp == 0.0, "bot can be KO'd now")
	bot.take_hit({"damage": 500, "tags": [], "emitter": "gun"}, 1.0)
	await _frames(120)
	check(a.over and a.winner == 0, "bot KO ends training")
	check(p.hp >= 1.0, "player never dies")
	# 背景音樂切換：訓練場 = menu；一般關 = battle；Boss 關 = boss；結算時壓低
	check(Sfx.music_name == "menu", "training plays menu music (%s)" % Sfx.music_name)
	Game.stage = 0
	m.show_battle("cpu")
	await _frames(2)
	check(Sfx.music_name == "battle", "stage 1 plays battle music")
	for i in Game.STAGES.size():
		if Game.STAGES[i].get("boss", false):
			Game.stage = i
			break
	m.show_battle("cpu")
	await _frames(2)
	check(Sfx.music_name == "boss", "boss stage plays boss music")
	m.show_menu()
	await _frames(70)
	check(Sfx.music_name == "menu" and Sfx._music[Sfx._music_i].playing, "menu music playing after fade")
	Game.stage = 0
	print("TRAINING TEST %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(1)


func _hold(action: String, n: int) -> void:
	Input.action_press(action)
	await _frames(n)
	Input.action_release(action)
