extends Node

var dodges := 0
## 即時對戰平衡模擬：AI vs AI，實際跑物理（含移動平台、電弧柱）。
## godot --headless --path . --fixed-fps 60 res://tests/sim.tscn
## 玩家方使用「到該關為止已解鎖元件」組出的合理配裝，模擬正常的遊戲進度。

var N := 16    # 每關場數（第二個參數可改）

## 第 i 關時玩家可能的配裝（只用 cleared = i 時已解鎖的元件）
## 每項：[[parts, emitter], [parts, emitter]]
const PROGRESSION := [
	[[["bat_9v", "bat_9v", "res_2"], "gun"], [["bat_9v", "bat_9v", "fuse", "led"], "baton"]],
	[[["bat_9v", "bat_9v", "res_2", "diode"], "gun"], [["bat_9v", "bat_9v", "fuse", "led"], "baton"]],
	[[["bat_9v", "bat_9v", "res_2", "diode", "led"], "gun"], [["bat_9v", "bat_9v", "res_2", "cap"], "tesla"]],
	[[["bat_9v", "bat_9v", "heatsink", "diode"], "gun"], [["bat_9v", "bat_9v", "res_2", "cap"], "baton"]],
	[[["bat_9v", "bat_9v", "heatsink", "diode"], "gun"], [["bat_9v", "bat_9v", "res_2", "inductor"], "mine"]],
	[[["bat_24v", "res_2", "heatsink", "diode"], "gun"], [["bat_9v", "bat_9v", "heatsink", "diode"], "baton"]],
	[[["bat_24v", "res_2", "heatsink", "transistor"], "gun"], [["bat_9v", "bat_9v", "res_2", "diode", "led"], "tesla"]],
	[[["bat_24v", "res_2", "heatsink", "transistor"], "gun"], [["bat_9v", "bat_9v", "res_2", "diode", "led"], "tesla"]],
	[[["bat_24v", "res_2", "heatsink", "transistor"], "gun"], [["bat_9v", "bat_9v", "res_2", "diode", "led"], "tesla"]],
]

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("  FAIL ", label)


func _ready() -> void:
	print("== Stage data ==")
	check(Game.STAGES.size() == PROGRESSION.size(), "progression table covers all stages")
	for i in Game.STAGES.size():
		var st: Dictionary = Game.STAGES[i]
		check(ArenaLayouts.LAYOUTS.has(st.arena), "stage %d arena exists" % (i + 1))
		for w in st.weapons:
			var s := Circuit.analyze(w.parts, w.get("emitter", "gun"))
			check(s.valid, "stage %d weapon %s valid (%s)" % [i + 1, w.name, ", ".join(s.errors)])
		for b in PROGRESSION[i]:
			check(Circuit.analyze(b[0], b[1]).valid, "progression build %d valid" % i)
			check(int(EmitterDB.get_item(b[1]).unlock) <= i, "build for stage %d uses unlocked emitter %s" % [i + 1, b[1]])
			for id in b[0]:
				check(int(Game.UNLOCKS[id]) <= i, "build for stage %d uses unlocked %s" % [i + 1, id])
	for w in Game.default_weapons():
		for id in w.parts:
			check(int(Game.UNLOCKS[id]) == 0, "default weapon uses starter part %s" % id)
	print("  %s" % ("ok" if failures == 0 else "errors above"))

	print("== Balance sim (P1 AI 0.7 with progression build) ==")
	var only := -1   # 只跑某一關：godot ... res://tests/sim.tscn -- 7
	if OS.get_cmdline_user_args().size() > 0:
		only = int(OS.get_cmdline_user_args()[0]) - 1
	if OS.get_cmdline_user_args().size() > 1:
		N = int(OS.get_cmdline_user_args()[1])
	for i in Game.STAGES.size():
		if only >= 0 and i != only:
			continue
		var enemy: Dictionary = Game.STAGES[i]
		var weapons := [{"name": "A", "parts": PROGRESSION[i][0][0], "emitter": PROGRESSION[i][0][1]},
			{"name": "B", "parts": PROGRESSION[i][1][0], "emitter": PROGRESSION[i][1][1]}]
		var wins := 0
		var total_t := 0.0
		var timeouts := 0
		var hazard_hits := 0
		for g in N:
			var a := Arena.new()
			a.setup({"sim": true, "seed": g * 7 + i, "time_limit": 99.0, "arena": enemy.arena,
				"p1": {"name": "P1", "tag": "P1", "color": Color.CYAN, "weapons": weapons,
					"controller": AIController.new(0.7, g * 2)},
				"p2": {"name": enemy.name, "tag": "CPU", "color": Color.RED, "weapons": enemy.weapons,
					"hp_mult": float(enemy.get("hp", 1.0)), "special": enemy.get("special", ""),
					"controller": AIController.new(enemy.ai, g * 2 + 1, enemy.style)}})
			add_child(a)
			var w: int = await a.finished
			total_t += 99.0 - a.time_left
			if a.time_left <= 0.0:
				timeouts += 1
			if w == 0:
				wins += 1
			for f in a.fighters:
				dodges += f.dodge_count
			a.queue_free()
			await get_tree().process_frame
		print("  stage %d %-15s %-11s P1 win %3.0f%%  avg %4.1fs  timeouts %d/%d" % [
			i + 1, enemy.name, enemy.arena, 100.0 * wins / N, total_t / N, timeouts, N])
		check(timeouts <= N / 2.0, "stage %d: fighters engage (timeouts %d)" % [i + 1, timeouts])
	print("== Dash: perfect dodges %d ==" % dodges)
	check(dodges > 0, "AI dashes through attacks")
	print("== Emitter usage (all fighters) ==")
	for e in Fighter.usage:
		var u: Dictionary = Fighter.usage[e]
		print("  %-6s fired %5d  hit %5d  (%3.0f%%)" % [e, u.fire, u.hit, 100.0 * u.hit / maxf(1.0, u.fire)])
	print("== Boss moves (P1 AI dodges like a decent player) ==")
	for k in BossMove.stats:
		var b: Dictionary = BossMove.stats[k]
		print("  %-5s used %4d  hit %4d  (%3.0f%%)" % [k, b.use, b.hit, 100.0 * b.hit / maxf(1.0, b.use)])
		check(b.use > 0 and b.hit > 0 and b.hit < b.use, "boss move %s fires and can be dodged" % k)
	print("== Melee ==")
	for k in Melee.stats:
		var b: Dictionary = Melee.stats[k]
		print("  %-4s used %5d  hit %5d  (%3.0f%%)" % [k, b.use, b.hit, 100.0 * b.hit / maxf(1.0, b.use)])
	for k in Melee.MOVES if only < 0 else []:
		check(Melee.stats.has(k) and Melee.stats[k].hit > 0, "melee move %s lands" % k)
	print("== Overdrive ==")
	for k in Overdrive.stats:
		var b: Dictionary = Overdrive.stats[k]
		print("  %-4s used %4d  hit %4d  (%3.0f%%)" % [k, b.use, b.hit, 100.0 * b.hit / maxf(1.0, b.use)])
	check(Overdrive.stats.has("P1") and Overdrive.stats["P1"].use > 0, "overdrive is used")
	for e in EmitterDB.ITEMS if only < 0 else []:
		check(Fighter.usage.has(e) and Fighter.usage[e].hit > 0, "emitter %s used and lands hits" % e)
	print("SIM %s" % ("PASS" if failures == 0 else "FAIL"))
	get_tree().quit(1 if failures > 0 else 0)
