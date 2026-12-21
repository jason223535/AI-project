extends Node
## 效能量測（開發用）：每個場地跑 AI 對戰，量平均/最差幀時間與繪圖量。
## godot --path . res://tests/bench.tscn

func _ready() -> void:
	Game.weapons = Game.default_weapons()
	Neon.low = "low" in OS.get_cmdline_user_args()
	var main: Control = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for st in [0, 4, 8]:
		Game.stage = st
		main.show_battle("demo")
		for i in 240:   # 跳過倒數
			await get_tree().process_frame
		var total := 0
		var worst := 0
		var last := Time.get_ticks_usec()
		var prims := 0.0
		var n := 240
		for i in n:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			total += now - last
			worst = maxi(worst, now - last)
			last = now
			prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		print("BENCH%s stage %d  avg %.2f ms  worst %.2f ms  prims %d" % [" low" if Neon.low else "", st + 1, total / 1000.0 / n, worst / 1000.0, int(prims / n)])
	get_tree().quit()
