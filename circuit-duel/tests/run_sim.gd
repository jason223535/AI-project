extends Node
## 遠征模式模擬：AI 當玩家跑完整輪（自動選獎勵），檢查規則並統計通關率。
## godot --headless --path . --fixed-fps 60 res://tests/run_sim.tscn -- <起始種子> <輪數> [玩家 AI 強度]

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("  FAIL ", label)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var seed0 := int(args[0]) if args.size() > 0 else 0
	var n := int(args[1]) if args.size() > 1 else 4
	var skill := float(args[2]) if args.size() > 2 else 0.7
	if seed0 == 0:
		_rules()
	var reached := [0, 0, 0, 0, 0, 0]      # 清過 k 個房間的輪數
	var hp_sum := [0.0, 0.0, 0.0, 0.0, 0.0]
	var t_sum := [0.0, 0.0, 0.0, 0.0, 0.0]
	var cnt := [0, 0, 0, 0, 0]
	var builds: Array = []
	for g in n:
		var r := Run.new(seed0 * 1000 + g)
		r.auto_pick()
		while not r.over:
			var room := r.current_room()
			var a := Arena.new()
			a.setup({"sim": true, "mode": "run", "seed": seed0 * 100 + g * 10 + r.room, "arena": "lab", "waves": room.waves,
				"run": {"room": r.room, "rooms": Run.ROOMS, "last": r.is_last()},
				"p1": {"name": "Volt", "tag": "P1", "color": Color.CYAN, "weapons": r.weapons,
					"controller": AIController.new(skill, seed0 * 7 + g), "hp": r.hp, "max_hp": r.max_hp, "mods": r.mods}})
			add_child(a)
			var frames := [0]
			var res := [-2]          # lambda 以值捕捉區域變數，所以用陣列帶回結果
			a.finished.connect(func(x: int): res[0] = x)
			while res[0] == -2 and frames[0] < 60 * 240:
				await get_tree().physics_frame
				frames[0] += 1
			var w: int = res[0]
			check(w != -2, "room %d ends within 4 minutes (seed %d)" % [r.room + 1, g])
			var i := r.room
			if w == 0:
				cnt[i] += 1
				t_sum[i] += frames[0] / 60.0
				hp_sum[i] += a.fighters[0].hp / r.max_hp
				check(a.enemies_left() == 0, "room clear means no enemies left")
				if not r.room_cleared(a.fighters[0].hp):
					r.auto_pick()
			else:
				r.failed()
			a.queue_free()
			await get_tree().process_frame
		var cleared := Run.ROOMS if r.won else r.room
		for k in cleared + 1:
			reached[k] += 1
		builds.append("%s | %s" % [str(r.weapons[0].parts) + r.weapons[0].emitter, str(r.weapons[1].parts) + r.weapons[1].emitter])
	print("== Run sim: %d runs, player AI %.2f ==" % [n, skill])
	for k in Run.ROOMS:
		print("  room %d cleared %3d/%-3d  avg %5.1fs  hp left %3.0f%%  %s" % [k + 1, reached[k + 1], reached[k],
			t_sum[k] / maxf(1.0, cnt[k]), 100.0 * hp_sum[k] / maxf(1.0, cnt[k]), Run.PLAN[k].title])
	print("  RUN CLEAR %d/%d" % [reached[Run.ROOMS], n])
	print("  sample build: ", builds[0])
	print("RUNSIM %s" % ("PASS" if failures == 0 else "FAIL"))
	get_tree().quit(1 if failures > 0 else 0)


## 規則檢查（不跑戰鬥）
func _rules() -> void:
	print("== Run rules ==")
	for s in 40:
		var r := Run.new(s)
		check(r.stats(0).valid and r.stats(1).valid, "starting weapons valid")
		for i in Run.ROOMS:
			r.room = i
			var room := r.current_room()
			check(not room.waves.is_empty(), "room %d has enemies" % (i + 1))
			for wave in room.waves:
				check(wave.size() <= 3, "at most 3 enemies at once")
				for d in wave:
					for w in d.weapons:
						check(Circuit.analyze(w.parts, w.get("emitter", "gun")).valid, "enemy weapon valid: %s" % w.name)
		r.room = 0
		for i in 12:
			var offers := r.offers()
			check(offers.size() == 3, "three offers")
			check(offers[0].type == "part", "first offer is a component")
			var before: int = r.weapons[0].parts.size() + r.weapons[1].parts.size()
			r.auto_pick()
			check(r.weapons[0].parts.size() <= Run.MAX_PARTS and r.weapons[1].parts.size() <= Run.MAX_PARTS, "weapons never exceed slots")
			check(r.stats(0).valid and r.stats(1).valid, "weapons stay valid after picks")
			check(r.weapons[0].parts.size() + r.weapons[1].parts.size() >= before, "parts never vanish")
		var r2 := Run.new(s)
		r2.hp = 50.0
		r2.apply({"type": "repair", "id": "repair"})
		check(is_equal_approx(r2.hp, 50.0 + r2.max_hp * Run.REPAIR), "repair heals 40%")
		r2.apply({"type": "mod", "id": "pack"})
		check(r2.max_hp == Fighter.MAX_HP + 40.0, "battery pack raises max HP")
		check(not r2.room_cleared(10.0) and r2.room == 1, "clearing a room advances")
	print("  %s" % ("ok" if failures == 0 else "errors above"))
