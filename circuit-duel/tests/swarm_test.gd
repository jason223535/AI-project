extends Node
## 元件風暴：自動玩家跑幾場，檢查不會出錯、統計存活時間與每幀耗時。
## godot --headless --path . --fixed-fps 60 res://tests/swarm_test.tscn -- <場數> [起始種子]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 2
	var seed0 := int(args[1]) if args.size() > 1 else 1
	var Swarm: GDScript = load("res://scripts/swarm/swarm.gd")
	var fails := 0
	for g in n:
		var s: Control = Swarm.new()
		s.auto = true
		s.auto_stage = int(args[2]) if args.size() > 2 else 0
		s.rng.seed = seed0 * 100 + g
		s.size = Vector2(1280, 720)
		add_child(s)
		s.size = Vector2(1280, 720)
		var frames := 0
		var worst := 0.0
		var peak := 0
		while s.state == "play" and frames < 60 * 560:
			await get_tree().process_frame
			frames += 1
			# 自動玩家不會的動作也要跑到：閃避、閃避後突刺、蓄力劍氣
			if frames % 97 == 0 and s.state == "play":
				s._dash()
				s._swing()
			if frames % 211 == 0 and s.state == "play":
				s._wave(0.8)
			worst = maxf(worst, s.frame_ms)
			peak = maxi(peak, s.mobs.size())
		var ok: bool = s.state in ["won", "lost"]
		if not ok:
			fails += 1
		print("  run %d: %s at %s  level %d  kills %d  hp %d  peak mobs %d  logic %.2f ms/frame (worst avg %.2f)  weapons %s" % [
			g, s.state, s._clock(s.time), s.level, s.kills, int(s.hp), peak, s.frame_ms, worst, str(s.lv)])
		s.queue_free()
		await get_tree().process_frame
	print("SWARM TEST %s" % ("PASS" if fails == 0 else "FAIL"))
	get_tree().quit(fails)
