extends Node
## 即時對戰平衡模擬：AI vs AI，實際跑物理。
## godot --headless --path . --fixed-fps 60 res://tests/sim.tscn
## --fixed-fps 讓每幀固定 1/60 秒且不等真實時間，headless 下跑得比即時快很多。

const N := 12    # 每組對戰場數

var builds := {
	"default": [
		{"name": "Pocket Zapper", "parts": ["bat_9v"]},
		{"name": "Flashbang", "parts": ["bat_3v", "bat_3v", "led"]},
	],
	"tuned": [
		{"name": "Rail", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
		{"name": "Needle", "parts": ["bat_9v", "bat_9v", "res_2", "diode", "led"]},
	],
}
var failures := 0


func _ready() -> void:
	for build_name in builds:
		for stage in Game.STAGES.size():
			var enemy: Dictionary = Game.STAGES[stage]
			var wins := 0
			var total_t := 0.0
			var timeouts := 0
			for g in N:
				var a := Arena.new()
				a.setup({"sim": true, "time_limit": 99.0,
					"p1": {"name": "P1", "tag": "P1", "color": Color.CYAN, "weapons": builds[build_name],
						"controller": AIController.new(0.7, g * 2)},
					"p2": {"name": enemy.name, "tag": "CPU", "color": Color.RED, "weapons": enemy.weapons,
						"controller": AIController.new(enemy.ai, g * 2 + 1)}})
				add_child(a)
				var w: int = await a.finished
				total_t += 99.0 - a.time_left
				if a.time_left <= 0.0:
					timeouts += 1
				if w == 0:
					wins += 1
				a.queue_free()
				await get_tree().process_frame
			print("  %-8s vs stage %d (%s): P1 win %3.0f%%  avg %4.1fs  timeouts %d/%d" % [
				build_name, stage + 1, enemy.name, 100.0 * wins / N, total_t / N, timeouts, N])
			if timeouts > N / 2:
				failures += 1
				print("  FAIL too many timeouts (fighters not engaging)")
	print("SIM %s" % ("PASS" if failures == 0 else "FAIL"))
	get_tree().quit(1 if failures > 0 else 0)
