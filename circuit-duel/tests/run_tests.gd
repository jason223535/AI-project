extends SceneTree
## Headless 測試：godot --headless --path . -s tests/run_tests.gd
## 驗證電路公式、對戰規則，並用 AI vs AI 模擬檢查平衡。

var failures := 0


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		failures += 1
		print("  FAIL ", label)


func _init() -> void:
	print("== Circuit ==")
	var s := Circuit.analyze(["bat_9v", "res_2"])
	check(is_equal_approx(s.i, 9.0 / 4.0), "I = V/R (9V / 4Ω)")
	check(s.damage == roundi(2.25 * 2.25 * 4.0 * Circuit.DAMAGE_PER_W), "damage from P = I²R")
	check(not s.overload and s.backfire == 0, "9V+2Ω is safe")

	var hot := Circuit.analyze(["bat_9v", "bat_9v"])
	check(hot.overload and hot.backfire > 0, "18V / 2Ω overloads (9A > 6A)")
	var fused := Circuit.analyze(["bat_9v", "bat_9v", "fuse"])
	check(fused.clamped and fused.backfire == 0, "fuse clamps, no backfire")
	check(fused.damage < hot.damage, "fuse caps damage")
	var sunk := Circuit.analyze(["bat_9v", "bat_9v", "heatsink"])
	check(not sunk.overload, "heatsink raises I_max to 10A")
	check(not Circuit.analyze(["res_2", "led"]).valid, "no source → invalid")
	check(not Circuit.analyze(["bat_24v", "bat_24v", "bat_24v"]).valid, "over budget → invalid")

	print("== Battle ==")
	var e := BattleEngine.new()
	e.setup("P", [{"name": "A", "parts": ["bat_9v", "diode"]}, {"name": "B", "parts": ["bat_3v"]}],
		"E", [{"name": "C", "parts": ["bat_3v"]}, {"name": "D", "parts": ["bat_3v"]}], 1)
	e.fighters[1].guard = true
	var before: int = e.fighters[1].hp
	e.do_action(0, BattleEngine.Act.WEAPON_0)
	var dmg_pierce: int = Circuit.analyze(["bat_9v", "diode"]).damage
	check(before - e.fighters[1].hp == dmg_pierce, "diode pierces guard")

	e.setup("P", [{"name": "Cap", "parts": ["bat_9v", "res_2", "cap"]}, {"name": "B", "parts": ["bat_3v"]}],
		"E", [{"name": "C", "parts": ["bat_3v"]}, {"name": "D", "parts": ["bat_3v"]}], 1)
	e.do_action(0, BattleEngine.Act.WEAPON_0)
	e.start_turn(0)
	check(e.why_not(0, BattleEngine.Act.WEAPON_0) == "Recharging", "capacitor weapon skips a turn")
	e.start_turn(0)
	check(e.why_not(0, BattleEngine.Act.WEAPON_0) == "", "capacitor ready again")

	e.setup("P", [{"name": "Coil", "parts": ["bat_9v", "inductor"]}, {"name": "B", "parts": ["bat_3v"]}],
		"E", [{"name": "C", "parts": ["bat_3v"]}, {"name": "D", "parts": ["bat_3v"]}], 1)
	e.do_action(0, BattleEngine.Act.WEAPON_0)
	var hp_after_hit: int = e.fighters[1].hp
	e.start_turn(1)
	check(e.fighters[1].hp < hp_after_hit, "inductor back-EMF ticks")

	print("== Balance sim (AI on both sides) ==")
	var player := [
		{"name": "Pocket Zapper", "parts": ["bat_9v"]},
		{"name": "Flashbang", "parts": ["bat_3v", "bat_3v", "led"]},
	]
	var tuned := [
		{"name": "Rail", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
		{"name": "Needle", "parts": ["bat_9v", "bat_9v", "res_2", "diode", "led"]},
	]
	var stages := [
		[{"name": "Zapper", "parts": ["bat_9v", "res_2"]}, {"name": "Blinker", "parts": ["bat_3v", "led"]}],
		[{"name": "Coil Lance", "parts": ["bat_9v", "inductor", "res_2"]}, {"name": "Piercer", "parts": ["bat_9v", "diode", "bat_3v"]}],
		[{"name": "Titan Cannon", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]}, {"name": "Surge Bank", "parts": ["bat_9v", "bat_9v", "cap", "fuse"]}],
	]
	for build in [["default", player], ["tuned", tuned]]:
		_sim(build[0], build[1], stages)

	print("== Weapon table ==")
	for parts in [["bat_9v", "res_2"], ["bat_9v", "bat_9v", "res_2"], ["bat_24v", "res_2", "heatsink", "transistor"],
			["bat_9v", "bat_9v", "cap", "fuse"], ["bat_24v", "res_5", "cap"]]:
		var t := Circuit.analyze(parts)
		print("  %-45s V=%4.0f R=%3.0f I=%5.2f P=%6.1f dmg=%3d en=%2d backfire=%d" % [
			str(parts), t.v, t.r, t.i, t.p, t.damage, t.energy, t.backfire])

	print("\n%s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)



func _sim(label: String, player: Array, stages: Array) -> void:
	for i in stages.size():
		var wins := 0
		var total_turns := 0
		var n := 400
		for g in n:
			var b := BattleEngine.new()
			b.setup("P", player, "E", stages[i], g)
			while b.winner == BattleEngine.Result.NONE and b.turn < 200:
				b.player_round(b.ai_choose(0))
			if b.winner == BattleEngine.Result.PLAYER:
				wins += 1
			total_turns += b.turn
		print("  %s build vs stage %d: win rate %.0f%%, avg %.1f turns" % [label, i + 1, 100.0 * wins / n, float(total_turns) / n])
		check(float(total_turns) / n < 60.0, "stage %d battles end in reasonable time" % (i + 1))

