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

	_test_emitters()
	_test_i18n()
	_test_music()
	print("\n%s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	quit(1 if failures > 0 else 0)




## 每個 I18n.t("...") 字串常值、元件名稱/說明/標籤、場地名稱都要有繁中翻譯。
func _test_i18n() -> void:
	print("== i18n ==")
	var keys: Array = []
	var re := RegEx.new()
	re.compile('I18n\\.t\\("((?:[^"\\\\]|\\\\.)*)"\\)')
	for path in _gd_files("res://scripts"):
		if path.ends_with("i18n.gd"):   # 註解裡的用法範例
			continue
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			keys.append(m.get_string(1).c_unescape())
	for id in ComponentDB.all_ids():
		var c := ComponentDB.get_item(id)
		keys.append_array([c.name, c.desc])
		if not c.short.begins_with("+") and not c.short.ends_with("V") and not c.short.begins_with("x"):
			keys.append(c.short)
	for id in EmitterDB.ITEMS:
		var e: Dictionary = EmitterDB.ITEMS[id]
		keys.append_array([e.name, e.short, e.desc])
	for a in ArenaLayouts.LAYOUTS:
		keys.append(ArenaLayouts.LAYOUTS[a].name)
	# 教學：訓練步驟、教學頁、工坊建議（以變數傳進 I18n.t，正規式抓不到）
	for st in Arena.TUT_STEPS:
		keys.append_array([st.key, st.touch])
	var howto: GDScript = load("res://scripts/ui/howto.gd")
	for pg in howto.get_script_constant_map()["PAGES"]:
		keys.append(pg.title)
		keys.append_array(pg.body)
	for k in BossMove.MOVES:
		keys.append(BossMove.MOVES[k].hint)
	var ws := FileAccess.get_file_as_string("res://scripts/ui/workshop.gd")
	var tip_re := RegEx.new()
	tip_re.compile('tip = "((?:[^"\\\\]|\\\\.)*)"')
	for m in tip_re.search_all(ws):
		keys.append(m.get_string(1))
	var missing: Array = []
	for k in keys:
		if not I18n.ZH_TW.has(k) and not missing.has(k):
			missing.append(k)
	check(missing.is_empty(), "zh_TW covers %d strings (missing: %s)" % [keys.size(), missing])
	I18n.lang = "zh_TW"
	check(I18n.t("Workshop") == "工坊", "zh_TW lookup")
	I18n.lang = "en"
	check(I18n.t("Workshop") == "Workshop", "en passthrough")


func _gd_files(dir: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_gd_files(dir.path_join(d)))
	return out


## 輸出裝置倍率：同一個電路，不同打法。
func _test_emitters() -> void:
	print("== emitters ==")
	var parts := ["bat_9v", "bat_9v", "res_2"]   # 18V / 4Ω = 4.5A, P = 81W, 基礎傷害 20
	var gun := Circuit.analyze(parts)
	var baton := Circuit.analyze(parts, "baton")
	var tesla := Circuit.analyze(parts, "tesla")
	var mine := Circuit.analyze(parts, "mine")
	check(gun.damage == 20 and gun.emitter == "gun", "gun default x1.0 (got %d)" % gun.damage)
	check(baton.damage == 30 and baton.energy == gun.energy - 1, "baton x1.5 dmg, -1 energy")
	check(tesla.damage == 15 and tesla.energy == gun.energy + 1, "tesla x0.75 dmg, +1 energy")
	check(mine.damage == 25 and mine.reach > 0.0, "mine x1.25 dmg with trigger radius")
	check(Circuit.analyze(["bat_3v"], "baton").energy >= 1, "energy never below 1")
	check(Circuit.analyze(parts, "nope").emitter == "gun", "unknown emitter falls back to gun")


## 背景音樂：每首都已離線算好、匯入成循環串流，長度合理。
func _test_music() -> void:
	print("== music ==")
	for n in MusicBank.names():
		var path := "res://assets/music/%s.wav" % n
		var w: AudioStreamWAV = load(path) if ResourceLoader.exists(path) else null
		check(w != null, "%s exists (run tools/render_music.gd)" % n)
		if w:
			check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops" % n)
			check(w.get_length() > 10.0, "%s length %.1f s" % [n, w.get_length()])
