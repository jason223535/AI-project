extends SceneTree
## Headless 測試：godot --headless --path . -s tests/run_tests.gd
## 驗證電路公式。即時對戰的平衡模擬見 tests/sim.tscn。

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

	print("== Weapon table ==")
	for parts in [["bat_9v", "res_2"], ["bat_9v", "bat_9v", "res_2"], ["bat_24v", "res_2", "heatsink", "transistor"],
			["bat_9v", "bat_9v", "cap", "fuse"], ["bat_24v", "res_5", "cap"]]:
		var t := Circuit.analyze(parts)
		print("  %-45s V=%4.0f R=%3.0f I=%5.2f P=%6.1f dmg=%3d en=%2d backfire=%d" % [
			str(parts), t.v, t.r, t.i, t.p, t.damage, t.energy, t.backfire])

	print("\n%s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)


