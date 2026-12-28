extends Control
## 電路牌組：戰鬥畫面。規則全在 DeckBattle，這裡只負責畫與操作。
## 操作：點手牌 → 放進最左邊的空插槽；點插槽上的卡 → 收回；「通電」結算；點敵人切換目標。
## 鍵盤：1–8 出牌、Backspace 收回最後一張、Space / Enter 通電、Tab 換目標、H 建議排法、Esc 選單。

signal finished(won: bool)
signal quit

const VW := 1280.0
const VH := 720.0
const BOARD := Rect2(290, 62, 620, 334)
const WIRE_Y := 262.0

var run: DeckRun
var b: DeckBattle
var busy := false
var _t := 0.0
var _hover := {}                # {kind: "hand"/"slot"/"enemy"/"power"/"hint"/"menu", i}
var _pops: Array = []           # {pos, text, col, age}
var _lit := -1                  # 通電中亮起的插槽
var _spark := -1.0              # 電火花沿導線的 x（<0 不畫）
var _flash: Array = []          # 每個敵人的受擊閃白
var _acting := -1               # 正在行動的敵人
var _p_flash := 0.0
var _p_pose := ""               # "" / "shoot" / "hurt"
var _banner := ""
var _plan := {}                 # 通電中鎖定的結算結果


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if b == null:
		b = run.make_battle()
	for e in b.enemies:
		_flash.append(0.0)
	Sfx.play("beep", 0.9, -8.0, 0.0)


func _origin() -> Vector2:
	return ((size - Vector2(VW, VH)) / 2.0).floor()


# ---------- 版面 ----------

func _slot_rect(i: int) -> Rect2:
	var n := b.slots.size()
	var gap := 12.0
	var w := minf(104.0, (BOARD.size.x - 40.0 - gap * (n - 1)) / n)
	var h := w * 1.4
	var total := w * n + gap * (n - 1)
	return Rect2(BOARD.position.x + (BOARD.size.x - total) / 2.0 + i * (w + gap), WIRE_Y - h / 2.0, w, h)


func _hand_rect(i: int) -> Rect2:
	var n := b.hand.size()
	var step := minf(140.0, 900.0 / maxf(1.0, n))
	var x0 := 570.0 - step * (n - 1) / 2.0 - 64.0
	var lift := -16.0 if (_hover.get("kind", "") == "hand" and _hover.get("i", -1) == i and not busy) else 0.0
	return Rect2(x0 + i * step, 462.0 + lift, 128, 180)


func _enemy_pos(i: int) -> Vector2:
	if b.enemies.size() == 1:
		return Vector2(1095, 330)
	return Vector2(1012 + i * 176, 330)


func _power_rect() -> Rect2:
	return Rect2(1040, 506, 204, 82)


func _hint_rect() -> Rect2:
	return Rect2(1040, 598, 204, 42)


func _menu_rect() -> Rect2:
	return Rect2(1176, 10, 88, 34)


func _pick(p: Vector2) -> Dictionary:
	if _menu_rect().has_point(p):
		return {"kind": "menu"}
	if _power_rect().has_point(p):
		return {"kind": "power"}
	if _hint_rect().has_point(p):
		return {"kind": "hint"}
	for i in range(b.hand.size() - 1, -1, -1):
		if _hand_rect(i).has_point(p):
			return {"kind": "hand", "i": i}
	for i in b.slots.size():
		if _slot_rect(i).has_point(p):
			return {"kind": "slot", "i": i}
	for i in b.enemies.size():
		var q := _enemy_pos(i)
		if Rect2(q.x - 85, q.y - 230, 170, 300).has_point(p):
			return {"kind": "enemy", "i": i}
	return {}


# ---------- 操作 ----------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_hover = _pick(ev.position - _origin())
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_hover = _pick(ev.position - _origin())
		_act(_hover)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed or ev.echo:
		return
	var k: int = ev.keycode
	if k == KEY_ESCAPE:
		_act({"kind": "menu"})
	elif k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
		_act({"kind": "power"})
	elif k == KEY_H:
		_act({"kind": "hint"})
	elif k == KEY_TAB:
		var a := b.alive()
		if a.size() > 1:
			b.target = a[(a.find(b.target) + 1) % a.size()]
	elif k == KEY_BACKSPACE:
		for i in range(b.slots.size() - 1, -1, -1):
			if b.slots[i] != "":
				_act({"kind": "slot", "i": i})
				break
	elif k >= KEY_1 and k <= KEY_8:
		_act({"kind": "hand", "i": k - KEY_1})
	else:
		return
	accept_event()


func _act(h: Dictionary) -> void:
	match h.get("kind", ""):
		"menu":
			quit.emit()
		"hand":
			if not busy and b.place(h.i):
				Sfx.play("beep", 1.3, -10.0)
		"slot":
			if not busy and b.slots[h.i] != "":
				b.unplace(h.i)
				Sfx.play("beep", 0.8, -12.0)
		"enemy":
			if not busy and b.enemies[h.i].hp > 0:
				b.target = h.i
		"hint":
			if not busy:
				b.auto_place()
				Sfx.play("beep", 1.1, -10.0)
		"power":
			if not busy:
				_power()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## 通電：電火花由左跑到右，經過的元件依序發動；然後敵人行動。
func _power() -> void:
	busy = true
	_plan = b.begin_power()
	var plan := _plan
	Sfx.play("hum", 1.0 + plan.i * 0.06, -6.0, 0.0)
	_p_pose = "shoot"
	_spark = BOARD.position.x + 14.0
	for fx: Dictionary in plan.fx:
		var tx: float = _slot_rect(fx.slot).get_center().x
		if not fx.relay:
			var tw := create_tween()
			tw.tween_property(self, "_spark", tx, 0.16)
			await tw.finished
		_lit = fx.slot
		_show(b.apply_fx(fx))
		if fx.fx in ["dmg", "taser", "dmg_all"]:
			Sfx.play("zap_heavy" if fx.amount >= 12 else "hit", 1.0 + fx.amount * 0.01, -5.0)
		elif fx.fx != "none":
			Sfx.play("block" if fx.fx == "shield" else "dazzle", 1.1, -8.0)
		await _wait(0.3)
		if not is_inside_tree():
			return
	var tw2 := create_tween()
	tw2.tween_property(self, "_spark", BOARD.end.x - 14.0, 0.14)
	await tw2.finished
	_lit = -1
	_spark = -1.0
	_p_pose = ""
	var end := b.end_power(plan)
	_plan = {}
	if not end.is_empty():
		Sfx.play("crackle", 0.9, -3.0)
		_show(end)
		await _wait(0.5)
	if await _ended():
		return
	await _wait(0.25)
	for i in b.enemies.size():
		if b.enemies[i].hp <= 0:
			continue
		_acting = i
		await _wait(0.22)
		var pops := b.enemy_act(i)
		_show(pops)
		for p: Dictionary in pops:
			if p.who == "p" and p.kind == "dmg":
				Sfx.play("hit_heavy" if p.n > 0 else "block", 1.0, -4.0)
		await _wait(0.42)
		_acting = -1
		if not is_inside_tree():
			return
		if await _ended():
			return
	b.start_turn()
	Sfx.play("beep", 1.0, -12.0)
	busy = false


func _ended() -> bool:
	if b.over == 0:
		return false
	_banner = I18n.t("VICTORY") if b.over == 1 else I18n.t("BURNED OUT")
	Sfx.play("go" if b.over == 1 else "ko", 1.0, -4.0, 0.0)
	await _wait(1.1)
	if is_inside_tree():
		finished.emit(b.over == 1)
	return true


## 邏輯回報的事件 → 畫面上的跳字與受擊效果。
func _show(pops: Array) -> void:
	for p: Dictionary in pops:
		var pos := Vector2(150, 190)
		var s := ""
		var col := Color.WHITE
		if p.who == "e":
			pos = _enemy_pos(p.i) + Vector2(0, -150)
		elif p.who == "s":
			pos = _slot_rect(p.i).get_center() + Vector2(0, -60)
		match p.kind:
			"dmg":
				if p.n > 0:
					s = "-%d" % p.n
					col = Color("#ffd23f") if p.who == "e" else Color("#ff6b6b")
					if p.who == "e":
						_flash[p.i] = 1.0
					else:
						_p_flash = 1.0
				else:
					s = I18n.t("Blocked")
					col = Color("#7ec8ff")
			"shield":
				s = I18n.t("Shield +%d") % p.n
				col = Color("#7ec8ff")
			"burn":
				s = I18n.t("Burn +%d") % p.n
				col = Color("#ff9f43")
			"burn_tick":
				s = "-%d" % p.n
				col = Color("#ff9f43")
				_flash[p.i] = 0.7
			"stun":
				s = I18n.t("Stunned!")
				col = Color("#fff3a0")
			"skip":
				s = I18n.t("Can't act")
				col = Color("#fff3a0")
			"charge":
				s = I18n.t("Charging!")
				col = Color("#ffd23f")
			"heal":
				s = I18n.t("Repair +%d") % p.n
				col = Color("#7bd389")
			"store":
				s = I18n.t("Next turn +%dV") % p.n
				col = Color("#ffd23f")
			"draw":
				s = I18n.t("Next turn +%d cards") % p.n
				col = Color("#4ecdc4")
			"backfire":
				s = I18n.t("Overload -%d") % p.n
				col = Color("#ff6b6b")
				_p_flash = 1.0
			"burnout":
				s = I18n.t("Burned out!")
				col = Color("#ff6b6b")
			"junk":
				s = I18n.t("Junk x%d added") % p.n
				col = Color("#c98b5a")
			"emi":
				s = I18n.t("Jammed: safe current -%d") % p.n
				col = Color("#c792ea")
			"jam":
				s = I18n.t("A slot is stuck")
				col = Color("#c792ea")
		if s != "":
			for q: Dictionary in _pops:        # 同一位置的跳字往上疊
				if q.pos.distance_to(pos) < 26.0 and q.age < 0.5:
					pos.y -= 28.0
			_pops.append({"pos": pos, "text": s, "col": col, "age": 0.0})


func _process(delta: float) -> void:
	_t += delta
	for p: Dictionary in _pops:
		p.age += delta
	_pops = _pops.filter(func(p: Dictionary): return p.age < 1.2)
	for i in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - delta * 3.0)
	_p_flash = maxf(0.0, _p_flash - delta * 3.0)
	queue_redraw()


# ---------- 畫面 ----------

func _draw() -> void:
	draw_set_transform(_origin(), 0.0, Vector2.ONE)
	var plan: Dictionary = _plan if not _plan.is_empty() else b.preview()
	# 背景：工作台桌面與淡淡的格線
	for k in 17:
		draw_line(Vector2(k * 80.0, 50), Vector2(k * 80.0, 440), Color("#1d2444", 0.6), 1.0)
	for k in 6:
		draw_line(Vector2(0, 60 + k * 76.0), Vector2(VW, 60 + k * 76.0), Color("#1d2444", 0.6), 1.0)
	draw_rect(Rect2(0, 376, VW, 70), Color("#0d1020", 0.7))
	draw_line(Vector2(0, 376), Vector2(VW, 376), Color("#3d4676"), 2.0)
	_draw_top()
	_draw_player()
	_draw_board(plan)
	for i in b.enemies.size():
		_draw_enemy(i)
	_draw_hand()
	_draw_buttons(plan)
	_draw_tip()
	for p: Dictionary in _pops:
		var a := clampf(1.0 - (p.age - 0.7) / 0.5, 0.0, 1.0)
		CardArt.text(self, p.pos + Vector2(-150, -p.age * 46.0), p.text, 30, Color(p.col, a), 300, HORIZONTAL_ALIGNMENT_CENTER)
	if _banner != "":
		draw_rect(Rect2(0, 250, VW, 130), Color(0, 0, 0, 0.6))
		CardArt.text(self, Vector2(0, 338), _banner, 64, Color("#ffd23f") if b.over == 1 else Color("#ff6b6b"), VW, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_top() -> void:
	var kinds := {"fight": "Battle", "elite": "Elite", "bench": "Workbench", "boss": "Boss"}
	var x := 24.0
	for k in DeckRun.NODES.size():
		var cur: bool = run != null and k == run.node
		var s := I18n.t(kinds[DeckRun.NODES[k].kind])
		var col := Color("#ffd23f") if cur else (Color("#5a6190") if run != null and k > run.node else Color("#7bd389"))
		CardArt.text(self, Vector2(x, 34), s, 20 if cur else 16, col)
		x += ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 20 if cur else 16).x + 10.0
		if k < DeckRun.NODES.size() - 1:
			CardArt.text(self, Vector2(x, 33), "→", 14, Color("#5a6190"))
			x += 24.0
	var names: Array = []
	for id: String in b.relics:
		names.append(I18n.t(CardDB.RELICS[id].name))
	if not names.is_empty():
		CardArt.text(self, Vector2(560, 34), I18n.t("Modules: ") + " · ".join(names), 16, Color("#c8d0f0"))
	var mr := _menu_rect()
	CardArt.panel(self, mr, Color("#262c4a"), Color("#ffd23f") if _hover.get("kind", "") == "menu" else Color("#3d4676"))
	CardArt.text(self, Vector2(mr.position.x, mr.position.y + 24), I18n.t("Menu"), 16, Color.WHITE, mr.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_player() -> void:
	var feet := Vector2(150, 372)
	draw_set_transform(_origin() + feet + Vector2(0, 4), 0.0, Vector2(1.0, 0.25))
	draw_circle(Vector2.ZERO, 70.0, Color(0, 0, 0, 0.35))
	var clips: Dictionary = VoltFrames.CLIPS
	var idx: int = clips.idle[int(_t * 9.0) % clips.idle.size()]
	if _p_flash > 0.3:
		idx = clips.hurt[0]
	elif _p_pose == "shoot":
		idx = clips.shoot[0]
	var shake := Vector2(sin(_t * 70.0) * 6.0 * _p_flash, 0)
	var base := Transform2D(0.0, Vector2(2.0, 2.0), 0.0, _origin() + feet + shake)
	SpriteArt.draw(self, idx, base, 1.0, Color(1, 1, 1).lerp(Color(3, 1.2, 1.2), _p_flash))
	draw_set_transform(_origin(), 0.0, Vector2.ONE)
	if b.shield > 0:
		draw_arc(feet + Vector2(0, -105), 118, -PI * 0.42, PI * 0.42, 24, Color("#7ec8ff", 0.75), 5.0, true)
	# 血條
	var r := Rect2(34, 392, 232, 20)
	draw_rect(r, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * b.hp / float(b.max_hp), r.size.y)), Color("#7bd389") if b.hp > b.max_hp * 0.35 else Color("#ff6b6b"))
	draw_rect(r, Color("#c8d0f0"), false, 2.0)
	CardArt.text(self, Vector2(r.position.x, r.position.y + 16), "%d / %d" % [b.hp, b.max_hp], 16, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var notes: Array = []
	if b.shield > 0:
		notes.append(I18n.t("Shield %d") % b.shield)
	if b.next_v > 0:
		notes.append(I18n.t("Next turn +%dV") % b.next_v)
	if b.next_draw > 0:
		notes.append(I18n.t("Next turn +%d cards") % b.next_draw)
	CardArt.text(self, Vector2(34, 438), "  ".join(notes), 17, Color("#7ec8ff"))


func _draw_board(plan: Dictionary) -> void:
	CardArt.panel(self, BOARD, Color("#10231f"), Color("#2e6b63"), 2, 14)
	var powered := _spark >= 0.0
	var over: bool = plan.overload
	# 上方：電壓 ÷ 電阻 = 電流，以及電流表
	var i: float = plan.i
	var icol := Color("#ff6b6b") if over else (Color("#7dffb0") if i > 0.0 else Color("#8a93b8"))
	var head := I18n.t("Voltage %dV  ÷  Resistance %dΩ  =") % [roundi(plan.v), roundi(plan.r)]
	CardArt.text(self, Vector2(BOARD.position.x + 22, 96), head, 18, Color("#c8d0f0"))
	var hw := ThemeDB.fallback_font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	CardArt.text(self, Vector2(BOARD.position.x + 32 + hw, 99), "%.1fA" % i, 28, icol)
	var bar := Rect2(BOARD.position.x + 22, 112, BOARD.size.x - 44, 14)
	var imax: float = plan.imax
	var full := maxf(imax * 1.7, i * 1.1)
	draw_rect(bar, Color(0, 0, 0, 0.55))
	var sx := bar.position.x + bar.size.x * imax / full
	draw_rect(Rect2(sx, bar.position.y, bar.end.x - sx, bar.size.y), Color("#ff4d5e", 0.28))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(i, full) / full, bar.size.y)), icol)
	draw_line(Vector2(sx, bar.position.y - 4), Vector2(sx, bar.end.y + 4), Color.WHITE, 2.0)
	var safe_s := I18n.t("Safe %dA") % roundi(imax)
	if b.imax_pen > 0:
		safe_s += I18n.t(" (jammed -%d)") % b.imax_pen
	if plan.fused:
		safe_s += I18n.t(" · fused")
	CardArt.text(self, Vector2(sx - 150, 146), safe_s, 14, Color("#c8d0f0"), 300, HORIZONTAL_ALIGNMENT_CENTER)
	if b.bonus_v > 0:
		CardArt.text(self, Vector2(BOARD.end.x - 222, 96), I18n.t("Stored +%dV") % b.bonus_v, 16, Color("#ffd23f"), 200, HORIZONTAL_ALIGNMENT_RIGHT)
	# 導線迴路
	var wc := Color("#7dffb0") if powered else (Color("#3f8f84") if i > 0.0 else Color("#2e6b63"))
	var x0 := BOARD.position.x + 14.0
	var x1 := BOARD.end.x - 14.0
	var yb := BOARD.end.y - 46.0
	draw_polyline(PackedVector2Array([Vector2(x0, WIRE_Y), Vector2(x1, WIRE_Y), Vector2(x1, yb), Vector2(x0, yb), Vector2(x0, WIRE_Y)]), wc, 4.0, true)
	# 內建 3V 電池（左下角）
	var bc := Vector2(x0, (WIRE_Y + yb) / 2.0 + 8.0)
	draw_rect(Rect2(bc + Vector2(-9, -16), Vector2(18, 32)), Color("#10231f"))
	draw_line(bc + Vector2(-11, -6), bc + Vector2(11, -6), Color("#ffd23f"), 3.0)
	draw_line(bc + Vector2(-6, 4), bc + Vector2(6, 4), Color("#ffd23f"), 5.0)
	CardArt.text(self, Vector2(x0 + 8, yb + 20), I18n.t("Board 3V"), 13, Color("#ffd23f"))
	if i > 0.0 and not powered:      # 電流方向的小點
		for k in 6:
			var u := fmod(_t * (0.15 + i * 0.05) + k / 6.0, 1.0)
			draw_circle(Vector2(lerpf(x0, x1, u), yb), 3.0, Color(wc, 0.9))
	# 插槽
	var notes := {}
	for fx: Dictionary in plan.fx:
		if not fx.relay:
			notes[fx.slot] = _fx_note(fx)
	for s in b.slots.size():
		var r := _slot_rect(s)
		var id: String = b.slots[s]
		if id == "":
			draw_rect(r, Color("#10231f"))
			if b.jammed[s]:
				CardArt.panel(self, r, Color("#2a1420"), Color("#ff4d5e"), 2, 8)
				draw_line(r.position + Vector2(14, 14), r.end - Vector2(14, 14), Color("#ff4d5e"), 3.0)
				draw_line(Vector2(r.end.x - 14, r.position.y + 14), Vector2(r.position.x + 14, r.end.y - 14), Color("#ff4d5e"), 3.0)
				CardArt.text(self, Vector2(r.position.x, r.end.y - 10), I18n.t("Stuck"), 14, Color("#ff8a8a"), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			else:
				CardArt.panel(self, r, Color("#14302b"), Color("#2e6b63"), 2, 8)
				CardArt.text(self, Vector2(r.position.x, r.get_center().y + 8), str(s + 1), 22, Color("#2e6b63"), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var hov: bool = _hover.get("kind", "") == "slot" and _hover.get("i", -1) == s and not busy
		var burn: bool = over and plan.burn_slot == s
		CardArt.draw_card(self, r, id, {"hover": hov, "lit": _lit == s, "note": notes.get(s, "")})
		if burn:
			draw_rect(r.grow(3), Color("#ff4d5e", 0.5 + 0.4 * sin(_t * 10.0)), false, 3.0)
	if powered:
		draw_circle(Vector2(_spark, WIRE_Y), 16.0, Color("#7dffb0", 0.35))
		draw_circle(Vector2(_spark, WIRE_Y), 7.0, Color.WHITE)
	# 下方：這回合的結果
	var y := BOARD.end.y - 16.0
	if b.slots.all(func(c: String): return c == ""):
		CardArt.text(self, Vector2(BOARD.position.x, y), I18n.t("Put a battery and a load on the board"), 18, Color("#6f9c94"), BOARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif over:
		var s := I18n.t("⚠ OVERLOAD: you take %d") % plan.backfire if not "ground" in b.relics else I18n.t("⚠ OVERLOAD")
		if plan.burn_slot >= 0:
			s += I18n.t(", and %s burns out") % I18n.t(CardDB.CARDS[b.slots[plan.burn_slot]].name) if b.slots[plan.burn_slot] != "" else ""
		CardArt.text(self, Vector2(BOARD.position.x, y), s, 18, Color("#ff8a6b"), BOARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif i <= 0.0:
		CardArt.text(self, Vector2(BOARD.position.x, y), I18n.t("No battery: nothing will happen"), 18, Color("#ff8a6b"), BOARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		CardArt.text(self, Vector2(BOARD.position.x, y), _summary(plan), 18, Color("#fff3a0"), BOARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _fx_note(fx: Dictionary) -> String:
	match fx.fx:
		"dmg", "dmg_all":
			return I18n.t("Damage %d") % fx.amount
		"taser":
			return (I18n.t("Stun + %d") if fx.stun else I18n.t("Damage %d")) % fx.amount
		"shield":
			return I18n.t("Shield %d") % fx.amount
		"burn":
			return I18n.t("Burn %d") % fx.amount
		"heal":
			return I18n.t("Repair %d") % fx.amount
		"store":
			return I18n.t("Next +%dV") % fx.amount
		"draw":
			return I18n.t("Draw +%d") % fx.amount
	return ""


func _summary(plan: Dictionary) -> String:
	var s: Dictionary = plan.sum
	var parts: Array = []
	if s.dmg > 0:
		parts.append(I18n.t("Damage %d") % s.dmg)
	if s.dmg_all > 0:
		parts.append(I18n.t("All enemies %d") % s.dmg_all)
	if s.shield > 0:
		parts.append(I18n.t("Shield %d") % s.shield)
	if s.burn > 0:
		parts.append(I18n.t("Burn %d") % s.burn)
	if s.heal > 0:
		parts.append(I18n.t("Repair %d") % s.heal)
	if s.next_v > 0:
		parts.append(I18n.t("Next +%dV") % s.next_v)
	if s.draw > 0:
		parts.append(I18n.t("Draw +%d") % s.draw)
	return "→  " + "  ·  ".join(parts) if not parts.is_empty() else I18n.t("Add a load to use the current")


func _intent_text(a: Dictionary) -> Array:
	if a.get("stunned", false):
		return [I18n.t("Stunned"), Color("#fff3a0")]
	var parts: Array = []
	var col := Color("#c8d0f0")
	if a.has("atk"):
		parts.append((I18n.t("Attack %d") % a.atk) + ("×%d" % a.hits if int(a.get("hits", 1)) > 1 else ""))
		col = Color("#ff8a8a")
	if a.has("def"):
		parts.append(I18n.t("Shield %d") % a.def)
	if a.get("charge", false):
		parts.append(I18n.t("Charge"))
		col = Color("#ffd23f")
	if a.has("junk"):
		parts.append(I18n.t("Junk x%d") % a.junk)
	if a.has("emi"):
		parts.append(I18n.t("Jam -%dA") % a.emi)
	if a.has("jam"):
		parts.append(I18n.t("Stick a slot"))
	return [" + ".join(parts), col]


func _draw_enemy(i: int) -> void:
	var e: Dictionary = b.enemies[i]
	var p := _enemy_pos(i)
	if e.hp <= 0:
		CardArt.text(self, p + Vector2(-80, -60), I18n.t("Destroyed"), 18, Color("#5a6190"), 160, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var lunge := Vector2(-26.0, 0) if _acting == i else Vector2.ZERO
	var shake := Vector2(sin(_t * 80.0) * 7.0 * _flash[i], 0)
	CardArt.enemy(self, e.def.shape, p + lunge + shake, Color(e.def.color), _t, _flash[i])
	draw_set_transform(_origin(), 0.0, Vector2.ONE)
	if b.target == i and b.alive().size() > 1:
		var ty := p.y + 14.0 + sin(_t * 5.0) * 2.0
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 9, ty + 12), Vector2(p.x + 9, ty + 12), Vector2(p.x, ty)]), Color("#ffd23f"))
		CardArt.text(self, Vector2(p.x - 60, ty + 30), I18n.t("Target"), 13, Color("#ffd23f"), 120, HORIZONTAL_ALIGNMENT_CENTER)
	# 意圖
	var it := _intent_text(b.intent(e))
	var top: float = p.y - (238.0 if e.def.shape in ["core", "sentinel"] else 190.0)
	var iw := maxf(120.0, ThemeDB.fallback_font.get_string_size(it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 24.0)
	var ir := Rect2(p.x - iw / 2.0, top - 30.0, iw, 32.0)
	CardArt.panel(self, ir, Color("#1c2140"), it[1], 2, 8)
	CardArt.text(self, Vector2(ir.position.x, ir.position.y + 23), it[0], 17, it[1], iw, HORIZONTAL_ALIGNMENT_CENTER)
	# 名字、血條、狀態
	CardArt.text(self, Vector2(p.x - 90, p.y + 70 if b.alive().size() > 1 and b.target == i else p.y + 34), e.name, 17, Color.WHITE, 180, HORIZONTAL_ALIGNMENT_CENTER)
	var hy := p.y + (78.0 if b.alive().size() > 1 and b.target == i else 42.0)
	var r := Rect2(p.x - 74, hy, 148, 16)
	draw_rect(r, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position, Vector2(r.size.x * e.hp / float(e.max_hp), r.size.y)), Color(e.def.color))
	draw_rect(r, Color("#c8d0f0"), false, 2.0)
	CardArt.text(self, Vector2(r.position.x, r.position.y + 14), "%d / %d" % [e.hp, e.max_hp], 14, Color.WHITE, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var st: Array = []
	if e.shield > 0:
		st.append(I18n.t("Shield %d") % e.shield)
	if e.burn > 0:
		st.append(I18n.t("Burn %d") % e.burn)
	if e.charged:
		st.append(I18n.t("Charged x2"))
	CardArt.text(self, Vector2(p.x - 100, hy + 36), "  ".join(st), 15, Color("#ffb347"), 200, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_hand() -> void:
	var free := false
	for s in b.slots.size():
		if b.slots[s] == "" and not b.jammed[s]:
			free = true
	for i in b.hand.size():
		var hov: bool = _hover.get("kind", "") == "hand" and _hover.get("i", -1) == i and not busy
		CardArt.draw_card(self, _hand_rect(i), b.hand[i], {"hover": hov, "dim": busy or not free})
		if not busy:
			var r := _hand_rect(i)
			CardArt.text(self, Vector2(r.end.x - 22, r.position.y + 26), str(i + 1), 13, Color("#5a6190"))
	CardArt.text(self, Vector2(30, 600), I18n.t("Turn %d") % b.turn, 18, Color("#c8d0f0"))
	CardArt.text(self, Vector2(30, 626), I18n.t("Deck %d  ·  Discard %d") % [b.draw_pile.size(), b.discard.size()], 15, Color("#8a93b8"))
	if not b.burned.is_empty():
		CardArt.text(self, Vector2(30, 648), I18n.t("Burned %d") % b.burned.size(), 15, Color("#ff8a6b"))


func _draw_buttons(plan: Dictionary) -> void:
	var pr := _power_rect()
	var hov: bool = _hover.get("kind", "") == "power" and not busy
	var col := Color("#ff6b6b") if plan.overload else Color("#7dffb0")
	CardArt.panel(self, pr, col.darkened(0.25 if hov else 0.55) if not busy else Color("#1b1f36"), col if not busy else Color("#262c4a"), 3, 14)
	var label := I18n.t("POWER ON") if not (b.slots.all(func(c: String): return c == "")) else I18n.t("Skip turn")
	CardArt.text(self, Vector2(pr.position.x, pr.position.y + 52), label, 30, Color.WHITE if not busy else Color("#5a6190"), pr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var inc := b.incoming()
	if inc > 0 and not busy:
		var net := maxi(0, inc - b.shield - int(plan.sum.shield))
		CardArt.text(self, Vector2(pr.position.x - 40, pr.position.y - 12), I18n.t("Incoming %d → you take %d") % [inc, net], 16,
			Color("#ff8a8a") if net > 0 else Color("#7ec8ff"), pr.size.x + 80, HORIZONTAL_ALIGNMENT_CENTER)
	var hr := _hint_rect()
	CardArt.panel(self, hr, Color("#262c4a"), Color("#ffd23f") if _hover.get("kind", "") == "hint" and not busy else Color("#3d4676"))
	CardArt.text(self, Vector2(hr.position.x, hr.position.y + 28), I18n.t("Suggest a layout (H)"), 16, Color("#c8d0f0"), hr.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_tip() -> void:
	var s := I18n.t("Click cards to wire them in, left to right. Click a placed card to take it back. Then power on.")
	var id := ""
	match _hover.get("kind", ""):
		"hand":
			if _hover.i < b.hand.size():
				id = b.hand[_hover.i]
		"slot":
			id = b.slots[_hover.i]
	if id != "":
		var c: Dictionary = CardDB.CARDS[id]
		s = "%s：%s" % [I18n.t(c.name), I18n.t(c.desc)]
	draw_rect(Rect2(0, 674, VW, 46), Color(0, 0, 0, 0.45))
	CardArt.text(self, Vector2(20, 704), s, 18, Color("#e6e9f5"), VW - 40, HORIZONTAL_ALIGNMENT_CENTER)
