class_name Arena
extends Node2D
## 對戰場地：1280×720 世界座標，置中於任意比例螢幕（Steam 16:9、手機 19.5:9 都可）。
## setup(cfg) 後再 add_child。cfg：
##   p1 / p2: {name, tag, color, weapons, controller: FighterController}
##   p1 / p2 另可帶 hp_mult（Boss 血量倍率）
##   arena: 場地 id（見 ArenaLayouts）   title: 開場顯示的關卡名稱
##   time_limit: 秒   touch: 是否顯示觸控按鈕   sim: 測試模式（無結算 UI）

signal finished(winner: int)        # 0 = P1, 1 = P2, -1 = 平手
signal menu_pressed
signal retry_pressed
signal workshop_pressed
signal run_next                     # 遠征：房間清完，進獎勵畫面

const W := 1280.0
const H := 720.0
const FLOOR_Y := 620.0

var cfg := {}
var layout_id := "lab"
var layout: Dictionary = {}
var movers: Array = []      # {body, size, base, axis, dist, period}
var hazards: Array = []     # {rect, idle, warn, on, dmg, tick, t, tick_t, state}
var result_note := ""       # 結算時額外顯示（例如解鎖的元件）
var _clock := 0.0
var fighters: Array[Fighter] = []
var effects: Effects
var time_left := 90.0
var over := false
var winner := -1
var frozen := 0.0           # hit-stop 剩餘秒數（真實時間）
var locked := false         # 開場倒數中：鎖住操作
var _flash_rect: ColorRect
var _shake := 0.0
var _rng := RandomNumberGenerator.new()
# ---- 攝影機：跟著兩位角色縮放（像平台格鬥遊戲），只改畫面，不影響判定 ----
const ZOOM_MAX := 1.4
var cam_zoom := 1.0
var cam_center := Vector2(W / 2.0, H / 2.0)
var _danger_rect: TextureRect   # 殘血：畫面邊緣紅色心跳脈衝
var _clutch_label: Label
var _clutch := false        # 決勝時刻（雙方殘血或剩 15 秒）已觸發
var _clutch_t := 0.0
var _punch := 0.0           # 鏡頭衝擊：額外推近比例（重擊、必殺），快速回彈
var _punch_focus := Vector2(W / 2.0, H / 2.0)
var _backdrop: Node2D
# ---- 遠征模式（cfg.waves）：一對多、一波一波出怪 ----
const KILL_HEAL := 5.0     # 擊倒小怪回血
const MAX_AGGRO := 2        # 同時能進攻的小怪數
var waves: Array = []       # [[敵人定義, ...], ...]
var wave_i := 0
var kills := 0
var _aggro_t := 0.0
var _run_label: Label
var stage3d: Stage3D        # 2.5D 原型：3D 背景/地板/平台（null = 純 2D）

# HUD
var hud: CanvasLayer
var _timer: HudBar.HudTimer
var _timer_label: Label
var _banner: Label
var _result_box: VBoxContainer

# ---- 訓練場（cfg.tutorial）----
## 每一步：id、鍵盤說明、觸控說明。判定在 _tutorial_update()。
const TUT_STEPS := [
	{"id": "move", "key": "Move left and right: A / D or Arrow keys", "touch": "Move left and right: < >"},
	{"id": "jump", "key": "Jump: W / Up / Space", "touch": "Jump: JUMP"},
	{"id": "double", "key": "Double jump: press jump again in mid-air", "touch": "Double jump: press JUMP again in mid-air"},
	{"id": "drop", "key": "Stand on a platform, then press S / Down to drop through", "touch": "Stand on a platform, then press v to drop through"},
	{"id": "combo", "key": "Get close and tap U to land 4 hits", "touch": "Get close and tap HIT to land 4 hits"},
	{"id": "launch", "key": "Launch: hold S and press U, then W to chase and U to hit in the air", "touch": "Launch: hold v and tap HIT, then JUMP and HIT in the air"},
	{"id": "fire1", "key": "Fire weapon 1: J", "touch": "Fire weapon 1: W1"},
	{"id": "fire2", "key": "Fire weapon 2: K", "touch": "Fire weapon 2: W2"},
	{"id": "guard", "key": "Stand on the floor and hold L to guard the bot's shot", "touch": "Stand on the floor and hold GUARD to block the bot's shot"},
	{"id": "defeat", "key": "Now knock out the Training Bot!", "touch": "Now knock out the Training Bot!"},
]
var tut_step := 0
var _tut_move := 0.0
var _tut_labels: Array[Label] = []
var _tut_now: Label


func setup(c: Dictionary) -> void:
	cfg = c


func _ready() -> void:
	InputSetup.ensure()
	time_left = float(cfg.get("time_limit", 90.0))
	layout_id = cfg.get("arena", "lab")
	layout = ArenaLayouts.get_layout(layout_id)
	if Game.view_25d and Stage3D.supports(layout_id) and not cfg.get("sim", false):
		stage3d = Stage3D.new()
		stage3d.build(self)
		add_child(stage3d)
	_backdrop = Backdrop.new()
	_backdrop.arena = self
	_backdrop.show_behind_parent = true
	add_child(_backdrop)
	_build_world()
	effects = Effects.new()
	add_child(effects)
	waves = cfg.get("waves", [])
	if cfg.has("seed"):
		_rng.seed = int(cfg.seed)
	var p1 := _add_fighter(cfg.p1, Vector2(260, FLOOR_Y), 1, 0)
	if cfg.p1.controller is HumanController:
		p1.joy_device = 0
	if waves.is_empty():
		var p2 := _add_fighter(cfg.p2, Vector2(1020, FLOOR_Y), -1, 1)
		if cfg.p2.controller is HumanController:
			p2.joy_device = 1 if cfg.get("mode") == "2p" else 0
		p1.opponent = p2
	else:
		_spawn_wave(true)
	if cfg.get("tutorial", false):
		fighters[0].min_hp = 1.0                    # 玩家不會被打倒
		fighters[1].min_hp = fighters[1].max_hp     # 假人在最後一步前打不倒（也不掉血）
	_build_hud()
	_relayout()
	get_viewport().size_changed.connect(_relayout)
	if not cfg.get("sim", false):
		_countdown()


## 建立一個角色。p：{name, tag, color, weapons, controller, hp_mult, special, mob, hp, max_hp, mods}
func _add_fighter(p: Dictionary, pos: Vector2, face: int, team: int) -> Fighter:
	var f := Fighter.new()
	f.setup(p.name, p.tag, p.color, p.weapons, p.controller, face, float(p.get("hp_mult", 1.0)))
	f.team = team
	f.mob = p.get("mob", false)
	f.out_mult = float(p.get("dmg", 1.0))
	if p.has("max_hp"):
		f.max_hp = float(p.max_hp)
	f.hp = minf(f.max_hp, float(p.get("hp", f.max_hp)))
	var mods: Dictionary = p.get("mods", {})
	f.regen_mult = float(mods.get("regen", 1.0))
	f.melee_mult = float(mods.get("melee", 1.0))
	f.charge_mult = float(mods.get("charge", 1.0))
	f.position = pos
	f.arena = self
	f.knocked_out.connect(_on_ko)
	add_child(f)
	fighters.append(f)
	if team == 1 and not fighters.is_empty():
		f.opponent = fighters[0]
	if not f.mob:           # 過載必殺：小怪沒有
		var od := Overdrive.new()
		od.setup(f, self)
		add_child(od)
		f.overdrive = od
	var special: String = p.get("special", "")
	if BossMove.MOVES.has(special):
		var bm := BossMove.new()
		bm.setup(f, special, self, int(cfg.get("seed", -1)))
		bm.z_index = 5
		add_child(bm)
		f.boss_move = bm
	return f


## 還沒倒的敵對陣營。
func foes_team(team: int) -> Array:
	var out: Array = []
	for f in fighters:
		if f.team != team and not f.ko:
			out.append(f)
	return out


## 遠征：放出目前這一波。小怪從上方落下，離玩家遠一點。
func _spawn_wave(first: bool = false) -> void:
	var defs: Array = waves[wave_i]
	var px := fighters[0].position.x
	for i in defs.size():
		var d: Dictionary = defs[i]
		var x := 1020.0 - i * 150.0
		if not first:
			x = px + (1.0 if (i % 2 == 0) == (px < W / 2.0) else -1.0) * _rng.randf_range(300.0, 520.0)
			x = clampf(x, 90.0, W - 90.0)
			if absf(x - px) < 220.0:
				x = clampf(px + (420.0 if px < W / 2.0 else -420.0), 90.0, W - 90.0)
		var ctrl := AIController.new(d.ai, int(cfg.seed) * 31 + wave_i * 7 + i if cfg.has("seed") else -1, d.get("style", {}))
		var f := _add_fighter({"name": d.name, "tag": "CPU", "color": Color(d.color), "weapons": d.weapons, "controller": ctrl,
			"hp_mult": float(d.get("hp", 1.0)), "special": d.get("special", ""), "mob": d.get("mob", false), "dmg": d.get("dmg", 1.0)},
			Vector2(x, FLOOR_Y if first else -40.0 - i * 60.0), -1 if x > px else 1, 1)
		if not first:
			f.protect = 0.5
			effects.ring(Vector2(x, FLOOR_Y - 40), Color(d.color), 70.0)
	_update_targets(0.0)


## 遠征：玩家的目標 = 最近的敵人；小怪輪流進攻（最近的 MAX_AGGRO 隻出手，其餘遊走）。
func _update_targets(delta: float) -> void:
	var p := fighters[0]
	var live := foes_team(0)
	live.sort_custom(func(a: Fighter, b: Fighter): return absf(a.position.x - p.position.x) < absf(b.position.x - p.position.x))
	p.opponent = live[0] if not live.is_empty() else null
	_aggro_t -= delta
	if _aggro_t <= 0.0:
		_aggro_t = 0.5
		var n := 0
		for f: Fighter in live:
			f.passive = f.mob and n >= MAX_AGGRO
			if f.mob:
				n += 1


func enemies_left() -> int:
	var n := foes_team(0).size()
	for i in range(wave_i + 1, waves.size()):
		n += (waves[i] as Array).size()
	return n


func _countdown() -> void:
	locked = true
	_banner.visible = true
	var title: String = cfg.get("title", "")
	for word in (["TITLE"] if cfg.has("run") else ["TITLE", "READY", "3", "2", "1"]):     # 遠征：節奏快，只顯示房間名
		if word == "TITLE":
			if title != "":
				_banner.text = title
				await get_tree().create_timer(1.1).timeout
			continue
		if word == "READY":
			_banner.text = I18n.t("READY")
			await get_tree().create_timer(0.6).timeout
			continue
		_banner.text = word
		Sfx.play("beep", 1.0, -6.0, 0.0)
		await get_tree().create_timer(0.45).timeout
		if not is_inside_tree():
			return
	_banner.text = I18n.t("FIGHT!")
	Sfx.play("go", 1.0, -3.0, 0.0)
	locked = false
	await get_tree().create_timer(0.6).timeout
	if is_inside_tree() and not over:
		_banner.visible = false


## 打擊停頓：短暫凍結角色與電弧（特效、震動照跑），讓命中有「重量」。
func hitstop(t: float) -> void:
	frozen = maxf(frozen, t)


## 鏡頭衝擊：瞬間往 focus 推近 amount（例如 0.08 = 8%），之後自動回彈。
func punch(amount: float, focus: Vector2) -> void:
	if amount >= _punch:
		_punch_focus = focus
	_punch = maxf(_punch, amount)


func flash_screen(col: Color, alpha: float) -> void:
	if _flash_rect == null:
		return
	_flash_rect.color = Color(col, maxf(_flash_rect.color.a, alpha))


func _physics_process(delta: float) -> void:
	if frozen > 0.0:
		frozen = maxf(0.0, frozen - delta)
		return
	_clock += delta
	if not waves.is_empty():
		_update_targets(delta)
	for m in movers:
		var off: Vector2 = m.axis * sin(_clock * TAU / m.period) * m.dist
		(m.body as AnimatableBody2D).position = m.base + off
	if not locked and not over:
		for h in hazards:
			_update_hazard(h, delta)


## 高壓電弧柱：idle → warn（閃爍預警）→ on（放電，範圍內每 tick 受傷並被彈開）。
func _update_hazard(h: Dictionary, delta: float) -> void:
	h.t += delta
	var cycle: float = h.idle + h.warn + h.on
	var t: float = fmod(h.t, cycle)
	var state := "idle"
	if t >= h.idle + h.warn:
		state = "on"
	elif t >= h.idle:
		state = "warn"
	if state != h.state:
		h.state = state
		if state == "warn":
			Sfx.play("beep", 0.7, -10.0, 0.0)
		elif state == "on":
			Sfx.play("crackle", 0.8, 0.0, 0.0)
			shake(5.0)
			h.tick_t = 0.0
	if state != "on":
		return
	h.tick_t -= delta
	if h.tick_t > 0.0:
		return
	h.tick_t = h.tick
	var r: Rect2 = h.rect
	for f in fighters:
		if not f.ko and f.hurtbox().intersects(r):
			var dir := signf(f.position.x - r.get_center().x)
			f.take_hit({"damage": h.dmg, "tags": {}}, dir if dir != 0.0 else 1.0)
			effects.burst(f.position + Vector2(0, -50), Color("#bfe9ff"), 12, 260.0)


## AI 用：若站在（或靠近）即將/正在放電的電弧柱裡，回傳該往哪邊逃（-1 / 1），否則 0。
func hazard_escape(f: Fighter) -> float:
	for h in hazards:
		if h.state == "idle":
			continue
		var r: Rect2 = (h.rect as Rect2).grow_individual(50, 0, 50, 0)
		if f.hurtbox().intersects(r):
			var dir := signf(f.position.x - r.get_center().x)
			return dir if dir != 0.0 else 1.0
	return 0.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Sfx.music_intensity(false)


# ---------- 世界 ----------

func _build_world() -> void:
	var solids := [Rect2(-200, FLOOR_Y, W + 400, 200), Rect2(-60, -400, 60, 1100), Rect2(W, -400, 60, 1100)]
	for r in solids:
		_static_rect(r, Fighter.LAYER_FLOOR, false)
	for r in layout.platforms:
		_static_rect(r, Fighter.LAYER_PLATFORM, true)
	for m in layout.movers:
		var rect: Rect2 = m.rect
		var body := AnimatableBody2D.new()
		body.sync_to_physics = true
		body.collision_layer = 0
		body.set_collision_layer_value(Fighter.LAYER_PLATFORM, true)
		body.collision_mask = 0
		body.position = rect.get_center()
		var cs := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		cs.shape = shape
		cs.one_way_collision = true
		body.add_child(cs)
		add_child(body)
		movers.append({"body": body, "size": rect.size, "base": rect.get_center(),
			"axis": m.axis, "dist": m.dist, "period": m.period})
	for h in layout.hazards:
		var d: Dictionary = h.duplicate()
		d.t = 0.0
		d.tick_t = 0.0
		d.state = "idle"
		hazards.append(d)


func _static_rect(r: Rect2, layer: int, one_way: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.set_collision_layer_value(layer, true)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	cs.one_way_collision = one_way
	body.add_child(cs)
	add_child(body)


## 攝影機：可視範圍包住兩位角色（加邊界），平滑縮放；不超出場地。
func _update_camera(delta: float) -> void:
	var vp := get_viewport_rect().size
	var base_z := minf(vp.x / W, vp.y / H)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for f in fighters:
		if f.ko and f.team == 1 and not over:
			continue          # 遠征：倒下的小怪不拉鏡頭
		lo = lo.min(f.position + Vector2(0, -120))
		hi = hi.max(f.position)
	var want := Vector2(hi.x - lo.x + 620.0, hi.y - lo.y + 420.0)
	var target_z := clampf(minf(vp.x / want.x, vp.y / want.y), base_z, base_z * ZOOM_MAX)
	if over:
		target_z = minf(target_z * 1.08, base_z * ZOOM_MAX)   # K.O. 時再推近一點
	var k := 1.0 - exp(-3.0 * delta)
	cam_zoom = lerpf(cam_zoom, target_z, k)
	var want_c := (lo + hi) / 2.0 + Vector2(0, -10)
	var half := vp / (2.0 * cam_zoom)
	want_c.x = clampf(want_c.x, minf(half.x, W / 2.0), maxf(W - half.x, W / 2.0))
	want_c.y = clampf(want_c.y, minf(half.y, H / 2.0), maxf(H - half.y, H / 2.0))
	cam_center = cam_center.lerp(want_c, k)
	# 鏡頭衝擊不經過平滑：瞬間推近、快速回彈（停頓中也會回彈，用真實時間）
	_punch = move_toward(_punch, 0.0, delta * 0.45)
	var z := cam_zoom * (1.0 + _punch)
	var c := cam_center.lerp(_punch_focus, clampf(_punch * 4.0, 0.0, 0.6))
	scale = Vector2(z, z)
	position = vp / 2.0 - c * z + Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
	_backdrop.position = (c - Vector2(W / 2.0, H / 2.0)) * 0.35   # 視差：遠景移動較慢
	if stage3d:
		# 3D 攝影機對齊目前 2D 畫面（含震動與衝擊）
		stage3d.sync_camera(vp, (vp / 2.0 - position) / z, z)


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if stage3d:
		# 2.5D：地板與平台本體由 3D 畫，2D 只補清楚的上緣亮線（角色站立的位置）
		for r in layout.platforms:
			Neon.line(self, r.position, Vector2(r.end.x, r.position.y), Color(layout.edge), 3.0, 1.0)
	else:
		ArenaLayouts.draw_floor(self, layout, t)
		for r in layout.platforms:
			ArenaLayouts.draw_platform(self, r, layout, false)
	for m in movers:
		var c: Vector2 = (m.body as Node2D).position
		ArenaLayouts.draw_platform(self, Rect2(c - m.size / 2.0, m.size), layout, true)
	for h in hazards:
		_draw_hazard(h, t)


## 電弧柱外觀：上下兩個絕緣礙子；預警時細線閃爍，放電時粗大鋸齒閃電。
func _draw_hazard(h: Dictionary, t: float) -> void:
	var r: Rect2 = h.rect
	var cx := r.get_center().x
	# 絕緣礙子（一串碟片）
	for k in 5:
		var y := r.position.y - 70.0 + k * 13.0
		Neon.rect(self, Rect2(cx - 18 + k % 2 * 3, y, 36 - k % 2 * 6, 8), Color("#c9d3e6", 0.8), 1.5, 0.6)
	Neon.rect(self, Rect2(cx - 6, r.position.y - 6, 12, 10), Color("#8a8f9e"), 1.5, 0.5)
	Neon.rect(self, Rect2(cx - 30, r.end.y - 10, 60, 10), Color("#ffce54", 0.8), 2.0, 0.8)
	var state: String = h.state
	if state == "idle":
		return
	var top := Vector2(cx, r.position.y)
	var bottom := Vector2(cx, r.end.y)
	if state == "warn":
		if int(t * 12.0) % 2 == 0:
			Neon.line(self, top, bottom, Color(1, 0.9, 0.4, 0.6), 2.0)
		draw_rect(r, Color(1, 0.85, 0.3, 0.07 + 0.05 * sin(t * 20.0)))
		return
	Neon.halo(self, r.get_center(), r.size.y * 0.5, Color(0.6, 0.85, 1.0), 0.5)
	draw_rect(r, Color(0.7, 0.9, 1.0, 0.10))
	for strand in 3:
		var pts := PackedVector2Array()
		var n := 14
		for k in n + 1:
			var y := lerpf(top.y, bottom.y, float(k) / n)
			var jitter := 0.0 if k == 0 or k == n else _rng.randf_range(-r.size.x * 0.45, r.size.x * 0.45)
			pts.append(Vector2(cx + jitter, y))
		Neon.polyline(self, pts, Color(0.7, 0.88, 1.0), 2.5, 1.3)


# ---------- 遊戲流程 ----------

func spawn_bolt(from: Fighter, stats: Dictionary, pos: Vector2, v: Vector2) -> void:
	var b := Bolt.new()
	b.setup(from, stats, pos, v)
	add_child(b)
	effects.burst(pos, b.col, 6, 160.0)


## 拋出地雷（拋物線落到前方約 150–260 px）；同一人超過上限就移除最舊的。
func spawn_mine(from: Fighter, stats: Dictionary, pos: Vector2) -> void:
	var mine_list: Array = []
	for m in get_tree().get_nodes_in_group("mines"):
		if is_instance_valid(m.placer) and m.placer == from and not m.is_queued_for_deletion():
			mine_list.append(m)
	while mine_list.size() >= EmitterDB.MAX_MINES:
		mine_list.pop_front().queue_free()
	var m := Mine.new()
	m.setup(from, stats, pos, Vector2(from.facing * 430.0, -520.0))
	add_child(m)
	Sfx.play("beep", 1.4, -10.0)


## AI 用：前進方向上是否有對手已啟動的地雷（要跳過）。
func mine_ahead(f: Fighter, dir: float) -> bool:
	for m in get_tree().get_nodes_in_group("mines"):
		var mine := m as Mine
		if mine == null or mine.team == f.team or not mine.armed():
			continue
		var dx := mine.position.x - f.position.x
		if signf(dx) == signf(dir) and absf(dx) < float(mine.stats.reach) + 90.0 and absf(mine.position.y - f.position.y) < 60.0:
			return true
	return false


## AI 用：站在對手已落地的地雷附近 → 回傳逃離方向（-1 / 1），否則 0。
func mine_escape(f: Fighter) -> float:
	for m in get_tree().get_nodes_in_group("mines"):
		var mine := m as Mine
		if mine == null or mine.team == f.team or not mine.landed:
			continue
		var dx := f.position.x - mine.position.x
		if absf(dx) < float(mine.stats.reach) + 60.0 and absf(mine.position.y - f.position.y) < 60.0:
			return 1.0 if dx >= 0.0 else -1.0
	return 0.0


## AI 閃避用：是否有對手的電弧正飛向 f。
func incoming_threat(f: Fighter) -> bool:
	for b in get_tree().get_nodes_in_group("bolts"):
		var bolt := b as Bolt
		if bolt == null or bolt.team == f.team or bolt.is_queued_for_deletion():
			continue
		var dx := f.position.x - bolt.position.x
		if signf(dx) == signf(bolt.vel.x) and absf(dx) < 300.0 and absf(bolt.position.y - (f.position.y - 45.0)) < 60.0:
			return true
	return false


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _process(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 30.0)
	if not cfg.get("sim", false):
		_update_camera(delta)
	queue_redraw()
	if _flash_rect:
		_flash_rect.color.a = maxf(0.0, _flash_rect.color.a - delta * 2.5)
	if cfg.get("tutorial", false):
		if not over and not locked:
			_tutorial_update(delta)
	elif not over and not locked and waves.is_empty():
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			var a := fighters[0].hp
			var b := fighters[1].hp
			_end(0 if a > b else (1 if b > a else -1), I18n.t("TIME!"))
	_update_tension(delta)
	_update_hud()
	if Input.is_action_just_pressed("ui_cancel") and not cfg.get("sim", false):
		menu_pressed.emit()


## 緊張感：真人玩家殘血 → 畫面邊緣紅色心跳；雙方殘血或剩 15 秒 → 「決勝時刻！」+ 音樂加快。
func _update_tension(delta: float) -> void:
	if _danger_rect == null or cfg.get("sim", false):
		return
	var human_low := false
	for f in fighters:
		if f.controller is HumanController and f.low_hp():
			human_low = true
	var target := 0.0
	if human_low and not over:
		# 心跳：咚-咚……（每 0.85 秒兩下）
		var ph := fmod(Time.get_ticks_msec() / 1000.0, 0.85)
		var beat := maxf(exp(-ph * 14.0), exp(-absf(ph - 0.2) * 14.0) * 0.7)
		target = 0.25 + 0.55 * beat
	_danger_rect.modulate.a = move_toward(_danger_rect.modulate.a, target, delta * 6.0)
	if not _clutch and not over and not locked and not cfg.get("tutorial", false) and waves.is_empty():
		var both_low := fighters[0].hp < fighters[0].max_hp * 0.35 and fighters[1].hp < fighters[1].max_hp * 0.35
		if both_low or time_left < 15.0:
			_clutch = true
			_clutch_t = 1.6
			_clutch_label.visible = true
			Sfx.music_intensity(true)
			Sfx.play("go", 0.8, -2.0, 0.0)
			flash_screen(Color("#ff6b3d"), 0.25)
			shake(8.0)
	if _clutch_t > 0.0:
		_clutch_t -= delta
		var k := clampf(_clutch_t / 1.6, 0.0, 1.0)
		_clutch_label.modulate.a = clampf(_clutch_t / 0.4, 0.0, 1.0)
		_clutch_label.scale = Vector2.ONE * (1.0 + 0.25 * clampf((k - 0.85) / 0.15, 0.0, 1.0))
		if _clutch_t <= 0.0:
			_clutch_label.visible = false


func _on_ko(f: Fighter) -> void:
	if over:
		return
	if not waves.is_empty() and f.team == 1:
		kills += 1
		if f.mob and not fighters[0].ko:
			# 擊倒小怪：回收零件 → 回一點血與能量
			var p := fighters[0]
			p.hp = minf(p.max_hp, p.hp + KILL_HEAL)
			p.energy = minf(Fighter.MAX_ENERGY, p.energy + 1.5)
			effects.popup(p.position + Vector2(0, -130), "+%d" % int(KILL_HEAL), Color("#7dffb0"), 20)
		if not foes_team(0).is_empty() or wave_i + 1 < waves.size():
			# 還有敵人：這隻淡出移除；清空了就叫下一波
			effects.burst(f.position + Vector2(0, -50), Color(f.color), 18, 300.0)
			_remove_later(f)
			if foes_team(0).is_empty():
				wave_i += 1
				_next_wave()
			return
		effects.burst(f.position + Vector2(0, -50), Color("#fff3a0"), 40, 420.0)
		effects.ring(f.position + Vector2(0, -50), Color("#fff3a0"), 160.0)
		flash_screen(Color.WHITE, 0.5)
		shake(16.0)
		var last: bool = cfg.get("run", {}).get("last", false)
		_end(0, I18n.t("RUN CLEAR!") if last else I18n.t("ROOM CLEAR!"))
		return
	effects.burst(f.position + Vector2(0, -50), Color("#fff3a0"), 40, 420.0)
	effects.ring(f.position + Vector2(0, -50), Color("#fff3a0"), 160.0)
	flash_screen(Color.WHITE, 0.5)
	shake(16.0)
	_end(1 - fighters.find(f), "K.O.!")


func _remove_later(f: Fighter) -> void:
	await get_tree().create_timer(0.9, false, true).timeout
	if not is_instance_valid(f) or over:
		return
	fighters.erase(f)
	f.queue_free()


func _next_wave() -> void:
	await get_tree().create_timer(0.7, false, true).timeout
	if is_inside_tree() and not over:
		Sfx.play("beep", 0.8, -6.0, 0.0)
		_spawn_wave()


func _end(w: int, text: String) -> void:
	over = true
	if _tut_now:
		_tut_now.visible = false
	winner = w
	if cfg.get("sim", false):
		finished.emit(w)
		return
	Sfx.duck_music()
	_banner.text = text
	_banner.visible = true
	Engine.time_scale = 0.3
	await get_tree().create_timer(1.2, true, false, true).timeout
	Engine.time_scale = 1.0
	if not is_inside_tree():
		return
	finished.emit(w)
	_show_result(w)


func _show_result(w: int) -> void:
	if cfg.has("run"):
		_show_run_result(w)
		return
	_banner.text = I18n.t("DRAW") if w < 0 else I18n.t("%s WINS") % fighters[w].display_name
	if cfg.get("tutorial", false):
		_banner.text = I18n.t("Training complete!")
	if result_note != "" and w == 0:
		_banner.text += "\n" + result_note
	for c in _result_box.get_children():
		c.queue_free()
	var p1_won := w == 0
	var first := I18n.t("Next battle") if p1_won and cfg.get("mode") == "cpu" else I18n.t("Rematch")
	if cfg.get("tutorial", false):
		first = I18n.t("Start Stage 1")
	var opts := [[first, func(): retry_pressed.emit()],
		[I18n.t("Workshop"), func(): workshop_pressed.emit()], [I18n.t("Menu"), func(): menu_pressed.emit()]]
	for o in opts:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(320, 64)
		b.pressed.connect(o[1])
		_result_box.add_child(b)
	_result_box.visible = true
	(_result_box.get_child(0) as Button).grab_focus()


## 遠征結算：過關直接進獎勵畫面；倒下或整輪通關才顯示按鈕。
func _show_run_result(w: int) -> void:
	var run: Dictionary = cfg.run
	if w == 0 and not run.get("last", false):
		run_next.emit()
		return
	if w == 0:
		_banner.text = I18n.t("RUN CLEAR!")
	else:
		_banner.text = I18n.t("RUN OVER") + "\n" + I18n.t("Reached room %d/%d") % [int(run.room) + 1, int(run.rooms)]
	if result_note != "":
		_banner.text += "\n" + result_note
	_banner.add_theme_font_size_override("font_size", 46)
	_banner.offset_top -= 60.0        # 多行文字：往上移，不要蓋到按鈕
	_banner.offset_bottom -= 60.0
	for c in _result_box.get_children():
		c.queue_free()
	for o in [[I18n.t("New run"), func(): retry_pressed.emit()], [I18n.t("Menu"), func(): menu_pressed.emit()]]:
		var b := Button.new()
		b.text = o[0]
		b.custom_minimum_size = Vector2(320, 64)
		b.pressed.connect(o[1])
		_result_box.add_child(b)
	_result_box.visible = true
	(_result_box.get_child(0) as Button).grab_focus()


# ---------- HUD ----------

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	root.add_child(_gradient_rect(true))    # 暗角
	_danger_rect = _gradient_rect(true)
	(_danger_rect.texture as GradientTexture2D).gradient.set_color(1, Color(1, 1, 1, 0.75))
	_danger_rect.modulate = Color(1.0, 0.12, 0.18, 0.0)
	root.add_child(_danger_rect)
	_clutch_label = Label.new()
	_clutch_label.text = I18n.t("FINAL SHOWDOWN!")
	_clutch_label.add_theme_font_size_override("font_size", 52)
	_clutch_label.add_theme_color_override("font_color", Color("#ff6b3d"))
	_clutch_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_clutch_label.add_theme_constant_override("outline_size", 12)
	_clutch_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clutch_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_clutch_label.offset_top = 190
	_clutch_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_clutch_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clutch_label.visible = false
	root.add_child(_clutch_label)
	var shade := _gradient_rect(false)      # HUD 後面的頂部暗帶
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 150
	root.add_child(shade)

	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	for i in 2:
		if i == 1:
			_timer = HudBar.HudTimer.new()
			_timer_label = _timer.label
			top.add_child(_timer)
		if i == 1 and (fighters.size() < 2 or fighters[1].mob):
			# 遠征的小怪房：右邊改顯示房間與剩餘敵人
			_run_label = Label.new()
			_run_label.custom_minimum_size = Vector2(0, 122)
			_run_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_run_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_run_label.add_theme_font_size_override("font_size", 26)
			_run_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			_run_label.add_theme_constant_override("outline_size", 6)
			_run_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			top.add_child(_run_label)
			continue
		var hb := HudBar.new()
		hb.setup(fighters[i], i == 1)
		top.add_child(hb)

	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_flash_rect)

	_banner = Label.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	_banner.offset_top = -170
	_banner.add_theme_font_size_override("font_size", 72)
	_banner.add_theme_color_override("font_color", Color("#ffd23f"))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.visible = false
	root.add_child(_banner)

	_result_box = VBoxContainer.new()
	_result_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_result_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_result_box.offset_top = 10
	_result_box.add_theme_constant_override("separation", 12)
	_result_box.visible = false
	root.add_child(_result_box)

	var touch: bool = cfg.get("touch", false)
	if not touch and not cfg.get("sim", false):
		var hint := Label.new()
		hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		hint.offset_top = -34
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 16)
		hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
		hint.text = cfg.get("hint", "")
		root.add_child(hint)
	if touch:
		_build_touch()
	if cfg.get("tutorial", false):
		_build_tutorial(root)


## 暗角（radial = true）或頂部由暗到透明的漸層。
func _gradient_rect(radial: bool) -> TextureRect:
	var g := Gradient.new()
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	if radial:
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0, 0, 0, 0.55))
		g.set_offset(0, 0.55)
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 1.0)
	else:
		g.set_color(0, Color(0, 0, 0, 0.6))
		g.set_color(1, Color(0, 0, 0, 0))
		tex.fill_from = Vector2(0.5, 0.0)
		tex.fill_to = Vector2(0.5, 1.0)
	tex.gradient = g
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _update_hud() -> void:
	if _timer_label == null:
		return
	_timer_label.text = "--" if cfg.get("tutorial", false) else str(ceili(time_left))
	_timer.urgent = not cfg.get("tutorial", false) and time_left < 10.0 and not over
	if cfg.has("run"):
		_timer_label.text = "%d/%d" % [int(cfg.run.room) + 1, int(cfg.run.rooms)]
		_timer.urgent = false
	if _run_label:
		_run_label.text = "%s\n%s" % [cfg.get("title", ""), I18n.t("Enemies left: %d") % enemies_left()]

func _build_touch() -> void:
	var layer := Node2D.new()
	layer.name = "Touch"
	hud.add_child(layer)
	var defs := [["p1_left", "<", 62, Color("#9aa3d6")], ["p1_right", ">", 62, Color("#9aa3d6")],
		["p1_down", "v", 40, Color("#9aa3d6")],
		["p1_jump", I18n.t("JUMP"), 62, Color("#7dffb0")], ["p1_attack", I18n.t("HIT"), 60, Color("#fff3c4")], ["p1_fire1", "W1", 46, Color("#7dfcff")],
		["p1_fire2", "W2", 58, Color("#ffce54")], ["p1_guard", I18n.t("GUARD"), 48, Color("#9ad7ff")],
		["p1_super", I18n.t("SUPER"), 46, Color("#ffd23f")], ["p1_dash", I18n.t("DASH"), 44, Color("#ff9ff3")]]
	for d in defs:
		var b := TouchButton.new().make(d[0], d[1], d[2], d[3])
		b.name = d[0]
		layer.add_child(b)


func _relayout() -> void:
	if hud == null or not hud.has_node("Touch"):
		return
	var vs := get_viewport_rect().size
	var t := hud.get_node("Touch")
	var pos := {
		"p1_left": Vector2(90, vs.y - 100), "p1_right": Vector2(230, vs.y - 100), "p1_down": Vector2(160, vs.y - 205),
		"p1_jump": Vector2(vs.x - 100, vs.y - 100), "p1_attack": Vector2(vs.x - 240, vs.y - 120), "p1_fire1": Vector2(vs.x - 370, vs.y - 100),
		"p1_fire2": Vector2(vs.x - 130, vs.y - 245), "p1_guard": Vector2(vs.x - 270, vs.y - 250),
		"p1_super": Vector2(vs.x - 480, vs.y - 100),
		"p1_dash": Vector2(vs.x - 385, vs.y - 215),
	}
	for k in pos:
		(t.get_node(k) as Node2D).position = pos[k]


# ---------- 訓練場 ----------

func tutorial_step_id() -> String:
	if not cfg.get("tutorial", false) or tut_step >= TUT_STEPS.size():
		return ""
	return TUT_STEPS[tut_step].id


func _tutorial_update(delta: float) -> void:
	var f := fighters[0]
	var done := false
	match tutorial_step_id():
		"move":
			if absf(f.velocity.x) > 150.0:
				_tut_move += delta
			done = _tut_move > 0.6
		"jump":
			done = not f.is_on_floor() and f.velocity.y < -500.0
		"double":
			done = f.air_jumps == 0 and not f.is_on_floor()
		"drop":
			done = f.drop_t > 0.0 and f.position.y < FLOOR_Y - 40.0
		"combo":
			done = f.melee.landed >= 4
		"launch":
			done = Melee.MOVES.has(f.melee.id) and f.melee.id.begins_with("a") and f.melee.hit
		"fire1":
			done = f.fire_count[0] > 0
		"fire2":
			done = f.fire_count[1] > 0
		"guard":
			done = f.guard_blocks > 0
	if done:
		_tutorial_advance()


func _tutorial_advance() -> void:
	var f := fighters[0]
	effects.popup(f.position + Vector2(0, -130), I18n.t("Nice!"), Color("#7dffb0"), 30)
	Sfx.play("beep", 1.5, -6.0, 0.0)
	tut_step += 1
	# 進入新步驟：歸零計數，避免前面步驟的動作直接過關
	f.fire_count = [0, 0]
	f.guard_blocks = 0
	f.melee.landed = 0
	if tutorial_step_id() == "defeat":
		fighters[1].min_hp = 0.0   # 最後一步才打得倒
	_refresh_tutorial()


func _build_tutorial(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 176)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.16, 0.78)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	root.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	var title := Label.new()
	title.text = I18n.t("TRAINING")
	title.add_theme_color_override("font_color", Color("#ffd23f"))
	title.add_theme_font_size_override("font_size", 18)
	vb.add_child(title)
	var touch: bool = cfg.get("touch", false)
	for st in TUT_STEPS:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 16)
		l.text = I18n.t(st.touch if touch else st.key)
		vb.add_child(l)
		_tut_labels.append(l)
	_tut_now = Label.new()
	_tut_now.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_tut_now.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tut_now.offset_top = 172
	_tut_now.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tut_now.add_theme_font_size_override("font_size", 30)
	_tut_now.add_theme_color_override("font_color", Color.WHITE)
	_tut_now.add_theme_color_override("font_outline_color", Color.BLACK)
	_tut_now.add_theme_constant_override("outline_size", 8)
	_tut_now.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_tut_now)
	_refresh_tutorial()


func _refresh_tutorial() -> void:
	var touch: bool = cfg.get("touch", false)
	for i in _tut_labels.size():
		var l := _tut_labels[i]
		var mark := "● " if i < tut_step else ("▶ " if i == tut_step else "○ ")
		l.text = mark + I18n.t(TUT_STEPS[i].touch if touch else TUT_STEPS[i].key)
		var col := Color("#7dffb0") if i < tut_step else (Color("#ffd23f") if i == tut_step else Color(1, 1, 1, 0.5))
		l.add_theme_color_override("font_color", col)
	if _tut_now and tut_step < TUT_STEPS.size():
		var st: Dictionary = TUT_STEPS[tut_step]
		_tut_now.text = "%d / %d   %s" % [tut_step + 1, TUT_STEPS.size(), I18n.t(st.touch if touch else st.key)]



## 遠景節點：畫在 Arena 後面，位置由攝影機帶動做視差。
class Backdrop extends Node2D:
	## 靜態背景烘焙成一張貼圖（SubViewport 只渲染一次），每幀只重畫少量動畫。
	var arena: Node
	var _vp: SubViewport

	func _ready() -> void:
		if arena.stage3d:
			return
		var R := ArenaLayouts.BAKE_RECT
		_vp = SubViewport.new()
		_vp.size = Vector2i(R.size)
		_vp.transparent_bg = false
		_vp.disable_3d = true
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		var painter := _Painter.new()
		painter.arena = arena
		painter.position = -R.position
		_vp.add_child(painter)
		add_child(_vp)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if arena.stage3d:
			# 3D 畫面以螢幕座標鋪滿（抵消 Arena 的縮放/位移與視差）
			draw_set_transform_matrix(get_global_transform().affine_inverse())
			draw_texture_rect(arena.stage3d.get_texture(), Rect2(Vector2.ZERO, get_viewport_rect().size), false)
			return
		var L: Dictionary = arena.layout
		var R := ArenaLayouts.BAKE_RECT
		# 烘焙範圍外（超寬螢幕、畫面上緣）補天空
		ArenaLayouts.draw_sky(self, L, -1400.0, R.position.x)
		ArenaLayouts.draw_sky(self, L, R.end.x, 2680.0)
		draw_rect(Rect2(R.position.x, -1200, R.size.x, 1200 + R.position.y), Color(L.sky_top))
		draw_texture(_vp.get_texture(), ArenaLayouts.BAKE_RECT.position)
		ArenaLayouts.draw_backdrop_dynamic(self, arena.layout_id, L, Time.get_ticks_msec() / 1000.0)


class _Painter extends Node2D:
	var arena: Node

	func _draw() -> void:
		ArenaLayouts.draw_backdrop_static(self, arena.layout_id, arena.layout)
