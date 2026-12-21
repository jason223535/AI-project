class_name BossMove
extends Node2D
## Boss 專屬招式：有預警、可閃避；出招時 Boss 站樁（不能移動/開火/防禦）＝玩家的反擊窗口。
##   slam：跳起砸地（穿過平台），落地後衝擊波沿地面往兩側推進 → 跳過
##   beam：預告線 → 橫掃全場的雷射 → 跳起或換平台
##   grid：4 道落雷柱（其中一道瞄準玩家）→ 走到柱子之間
## 由 Arena 掛在場上（座標＝Arena 本地座標），Fighter 每幀呼叫 override() 接管輸入。

const MOVES := {
	"slam": {"name": "RELAY SLAM", "cd": 7.0, "dmg": 18.0, "warn": 0.55, "color": "#f6bb42", "hint": "JUMP!"},
	"beam": {"name": "OVERVOLT BEAM", "cd": 7.5, "dmg": 24.0, "warn": 0.95, "color": "#ff5e3a", "hint": "JUMP or change level!"},
	"grid": {"name": "FIREWALL GRID", "cd": 8.0, "dmg": 20.0, "warn": 1.0, "color": "#ec87c0", "hint": "MOVE between the pillars!"},
}
const FIRST_DELAY := 4.0
const WAVE_SPEED := 620.0
const WAVE_H := 46.0
const BEAM_H := 34.0
const BEAM_TIME := 0.35
const COL_W := 70.0
const GRID_TIME := 0.4
const HINT_TIMES := 2          # 前幾次出招在玩家頭上提示怎麼閃

static var stats := {}         # 模擬/平衡用：{kind: {use, hit}}

var kind := "slam"
var boss: Fighter
var arena: Node
var state := "idle"            # idle → warn → active（slam: air）→ idle
var cd := FIRST_DELAY
var t := 0.0
var uses := 0
var _rng := RandomNumberGenerator.new()
var _waves: Array = []         # slam 衝擊波：{x, y, dir}
var _hit := false              # 本次出招已命中（每招只打一次）
var _slam_x := 0.0
var _left_floor := false
var _beam_y := 0.0
var _beam_dir := 1.0
var _beam_x0 := 0.0
var _cols: Array = []          # grid 柱子中心 x
var _clock := 0.0
var _afterglow := 0.0       # 招式結束後的殘光（秒）
const AFTERGLOW := 0.35


func setup(f: Fighter, k: String, a: Node, rng_seed: int = -1) -> void:
	boss = f
	kind = k
	arena = a
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()


func info() -> Dictionary:
	return MOVES[kind]


## Boss 正在出招：輸入被接管。
func casting() -> bool:
	return state != "idle"


## Fighter 讀完控制器後呼叫：出招中覆寫輸入。
func override(c: FighterController) -> void:
	if state == "idle":
		return
	c.jump = false
	c.drop = false
	c.guard = false
	c.fire = [false, false]
	c.move_x = 0.0
	if state == "air":
		boss.drop_t = 0.3   # 穿過平台，一定砸在地板上
		if absf(_slam_x - boss.position.x) > 20.0:
			c.move_x = signf(_slam_x - boss.position.x)


func _physics_process(delta: float) -> void:
	_clock += delta
	_afterglow = maxf(0.0, _afterglow - delta)
	queue_redraw()
	if arena.frozen > 0.0 or arena.locked or arena.over:
		return
	_update_waves(delta)
	var o := boss.opponent
	if boss.ko or o == null or o.ko:
		state = "idle"
		return
	match state:
		"idle":
			cd -= delta
			if cd <= 0.0 and _can_start(o) and _rng.randf() < delta * 1.5:
				_start(o)
		"warn":
			t -= delta
			if kind == "beam":
				boss.facing = int(_beam_dir)
			if t <= 0.0:
				_activate(o)
		"air":
			t += delta
			if not boss.is_on_floor():
				_left_floor = true
				if boss.velocity.y > 0.0:
					boss.velocity.y += 2200.0 * delta   # 砸地：加速下墜
			elif _left_floor or t > 1.5:
				_slam_land()
		"active":
			t -= delta
			if not _hit:
				for r in _hit_rects():
					if o.hurtbox().intersects(r):
						_hit = true
						_count("hit")
						o.take_hit(_stats(), signf(o.position.x - boss.position.x) if kind != "beam" else _beam_dir)
						break
			if t <= 0.0:
				_finish()


func _can_start(o: Fighter) -> bool:
	if not boss.is_on_floor() or boss.hitstun > 0.0 or boss.windup > 0.0:
		return false
	var dx := absf(o.position.x - boss.position.x)
	match kind:
		"slam":
			return dx > 140.0
		"beam":
			return dx > 120.0
	return true


func _start(o: Fighter) -> void:
	state = "warn"
	var m: Dictionary = info()
	t = float(m.warn)
	uses += 1
	_hit = false
	_count("use")
	var col := Color(m.color)
	arena.effects.popup(boss.position + Vector2(0, -150), m.name, col, 30)
	Sfx.play("hum", 0.7, -2.0, 0.0)
	if uses <= HINT_TIMES:
		arena.effects.popup(o.position + Vector2(0, -150), I18n.t(m.hint), Color.WHITE, 26)
	match kind:
		"beam":
			_beam_dir = signf(o.position.x - boss.position.x)
			if _beam_dir == 0.0:
				_beam_dir = float(boss.facing)
			boss.facing = int(_beam_dir)
			_beam_y = boss.position.y - 55.0
			_beam_x0 = boss.position.x + _beam_dir * 30.0
		"grid":
			_cols = [clampf(o.position.x, 60.0, 1220.0)]
			var tries := 0
			while _cols.size() < 4 and tries < 60:
				tries += 1
				var x := _rng.randf_range(60.0, 1220.0)
				var ok := true
				for c in _cols:
					if absf(x - c) < 190.0:
						ok = false
				if ok:
					_cols.append(x)


func _activate(o: Fighter) -> void:
	match kind:
		"slam":
			state = "air"
			t = 0.0
			_left_floor = false
			_slam_x = clampf(o.position.x, 60.0, 1220.0)
			boss.velocity.y = Fighter.JUMP_V * 1.05
			Sfx.play("jump", 0.6, -4.0, 0.0)
		"beam":
			state = "active"
			t = BEAM_TIME
			Sfx.play("zap_heavy", 0.6, 0.0, 0.0)
			arena.shake(8.0)
			arena.flash_screen(Color(info().color), 0.2)
		"grid":
			state = "active"
			t = GRID_TIME
			Sfx.play("crackle", 0.7, 0.0, 0.0)
			Sfx.play("zap_heavy", 0.8, -3.0, 0.0)
			arena.shake(9.0)
			for x in _cols:
				arena.effects.burst(Vector2(x, Arena.FLOOR_Y), Color(info().color), 12, 300.0)


func _slam_land() -> void:
	var y := boss.position.y
	_waves = [{"x": boss.position.x, "y": y, "dir": -1.0}, {"x": boss.position.x, "y": y, "dir": 1.0}]
	Sfx.play("hit_heavy", 0.6, 0.0, 0.0)
	arena.shake(14.0)
	arena.effects.dust(boss.position, 1.6)
	arena.effects.ring(boss.position, Color(info().color), 120.0)
	_finish()


func _finish() -> void:
	if state == "active":
		_afterglow = AFTERGLOW
	state = "idle"
	cd = float(info().cd) * _rng.randf_range(0.85, 1.15)


func _update_waves(delta: float) -> void:
	if _waves.is_empty():
		return
	var o := boss.opponent
	var keep: Array = []
	for w in _waves:
		w.x += w.dir * WAVE_SPEED * delta
		if w.x < -60.0 or w.x > Arena.W + 60.0:
			continue
		keep.append(w)
		if not _hit and o and not o.ko and o.hurtbox().intersects(_wave_rect(w)):
			_hit = true
			_count("hit")
			o.take_hit(_stats(), w.dir)
	_waves = keep


func _count(what: String) -> void:
	if not stats.has(kind):
		stats[kind] = {"use": 0, "hit": 0}
	stats[kind][what] += 1


func _wave_rect(w: Dictionary) -> Rect2:
	return Rect2(w.x - 18.0, w.y - WAVE_H, 36.0, WAVE_H)


func _beam_rect() -> Rect2:
	var x1 := Arena.W + 40.0 if _beam_dir > 0.0 else -40.0
	return Rect2(minf(_beam_x0, x1), _beam_y - BEAM_H * 0.5, absf(x1 - _beam_x0), BEAM_H)


func _col_rect(x: float) -> Rect2:
	return Rect2(x - COL_W * 0.5, -200.0, COL_W, Arena.FLOOR_Y + 200.0)


func _hit_rects() -> Array:
	match kind:
		"beam":
			return [_beam_rect()]
		"grid":
			return _cols.map(func(x): return _col_rect(x))
	return []


func _stats() -> Dictionary:
	return {"damage": int(info().dmg), "tags": {}, "emitter": "boss"}


## AI 用：這招現在要我怎麼閃。{"jump": bool, "move": -1/0/1}
func danger(f: Fighter) -> Dictionary:
	var out := {"jump": false, "move": 0.0}
	var hb := f.hurtbox()
	match kind:
		"slam":
			for w in _waves:
				var ahead: float = (f.position.x - w.x) * w.dir
				if ahead > 0.0 and ahead < 150.0 and absf(f.position.y - w.y) < 30.0:
					out.jump = true
			if state == "air":
				out.move = signf(f.position.x - _slam_x) if absf(f.position.x - _slam_x) < 90.0 else 0.0
		"beam":
			if state == "warn" and hb.grow(10.0).intersects(_beam_rect()):
				out.jump = t < 0.28
		"grid":
			if state == "warn" or state == "active":
				# 放電期間也要待在外面（不然會走回柱子裡）
				var margin := 24.0 if state == "warn" else 40.0
				for x in _cols:
					var r: Rect2 = _col_rect(x).grow_individual(margin, 0.0, margin, 0.0)
					if hb.intersects(r):
						var d := signf(f.position.x - x)
						if f.position.x < 90.0:
							d = 1.0
						elif f.position.x > Arena.W - 90.0:
							d = -1.0
						out.move = d if d != 0.0 else 1.0
	return out


# ---------- 繪圖 ----------

func _draw() -> void:
	var col := Color(info().color)
	var blink := 0.5 + 0.5 * sin(_clock * 30.0)
	# 出招預警：Boss 頭上的「!」與光暈
	if state == "warn":
		var top := boss.position + Vector2(0, -128)
		draw_circle(boss.position + Vector2(0, -48), 70.0, Color(col, 0.12 + 0.12 * blink))
		var font := ThemeDB.fallback_font
		draw_string(font, top + Vector2(-12, 0), "!", HORIZONTAL_ALIGNMENT_CENTER, 24, 44, Color(col, 0.6 + 0.4 * blink))
	match kind:
		"slam":
			if state == "air":
				_dashed(Vector2(_slam_x - 50, Arena.FLOOR_Y - 3), Vector2(_slam_x + 50, Arena.FLOOR_Y - 3), Color(col, 0.8))
			for w in _waves:
				_draw_wave(w, col)
		"beam":
			if state == "warn":
				var r := _beam_rect()
				var k := 1.0 - t / float(info().warn)   # 0 → 1：越接近發射越粗越亮
				var h := 2.0 + 10.0 * k
				draw_rect(Rect2(r.position.x, _beam_y - h * 0.5, r.size.x, h), Color(col, 0.25 + 0.45 * blink * k))
			elif state == "active":
				var r := _beam_rect()
				draw_rect(r.grow(10.0), Color(col, 0.25))
				draw_rect(r, Color(col, 0.9))
				draw_rect(Rect2(r.position.x, _beam_y - 5, r.size.x, 10), Color.WHITE)
			elif _afterglow > 0.0:
				var r := _beam_rect()
				var a := _afterglow / AFTERGLOW
				draw_rect(Rect2(r.position.x, _beam_y - r.size.y * 0.5 * a, r.size.x, r.size.y * a), Color(col, 0.5 * a))
		"grid":
			for x in _cols:
				var r := _col_rect(x)
				if state == "warn":
					var k := 1.0 - t / float(info().warn)
					draw_rect(Rect2(r.position.x, 0, r.size.x, Arena.FLOOR_Y), Color(col, 0.16 + 0.3 * blink * (0.4 + 0.6 * k)))
					draw_line(Vector2(r.position.x, 0), Vector2(r.position.x, Arena.FLOOR_Y), Color(col, 0.9), 3.0)
					draw_line(Vector2(r.end.x, 0), Vector2(r.end.x, Arena.FLOOR_Y), Color(col, 0.9), 3.0)
					# 地面落點標記
					draw_rect(Rect2(r.position.x, Arena.FLOOR_Y - 6, r.size.x, 6), Color(col, 0.5 + 0.5 * blink))
				elif state == "active":
					draw_rect(Rect2(r.position.x, 0, r.size.x, Arena.FLOOR_Y), Color(col, 0.55))
					_bolt(Vector2(x, 0), Vector2(x, Arena.FLOOR_Y), Color.WHITE, 4.0)
					_bolt(Vector2(x, 0), Vector2(x, Arena.FLOOR_Y), col, 2.0)
				elif _afterglow > 0.0:
					# 殘光：柱子收窄淡出，讓打擊瞬間看得清楚
					var a := _afterglow / AFTERGLOW
					var w := r.size.x * a
					draw_rect(Rect2(x - w * 0.5, 0, w, Arena.FLOOR_Y), Color(col, 0.45 * a))
					draw_line(Vector2(x, 0), Vector2(x, Arena.FLOOR_Y), Color(1, 1, 1, a), 2.0)


func _draw_wave(w: Dictionary, col: Color) -> void:
	var x: float = w.x
	var y: float = w.y
	var d: float = w.dir
	var pts := PackedVector2Array([Vector2(x - d * 30, y), Vector2(x - d * 10, y - WAVE_H * 0.6),
		Vector2(x, y - WAVE_H), Vector2(x + d * 8, y - WAVE_H * 0.5), Vector2(x + d * 22, y)])
	draw_colored_polygon(pts, Color(col, 0.85))
	draw_polyline(pts, Color.WHITE, 2.0)


func _bolt(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var n := 14
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if i > 0 and i < n:
			p.x += _rng.randf_range(-14.0, 14.0)
		pts.append(p)
	draw_polyline(pts, col, width)


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var n := 8
	for i in n:
		if i % 2 == 0:
			draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), col, 4.0)
