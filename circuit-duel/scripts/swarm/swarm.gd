extends Control
## 元件風暴：俯視角割草動作。只要移動，武器全自動；撿能量升級，三選一；撐過 5 分鐘就贏。
## 電子元件只是外觀（武器與怪物造型），玩家不需要任何電路計算。
## 整個模式在這一個檔案：邏輯在 _process，畫面在 _draw（單一圖集，批次繪製）。

signal quit
signal retry

const WORLD := Vector2(3200, 2000)
const BOSS_TIME := 240.0        # 這個時間點魔王登場，打倒才算過關
const MAX_MOBS := 320
const HERO_SCALE := 0.82
const OUTLINE := Color("#101421")

## 怪物種類：圖、半徑、血、速度、碰撞傷害、經驗、繪製大小
const KINDS := [
	{"spr": "led", "r": 17.0, "hp": 7.0, "speed": 124.0, "dmg": 8.0, "xp": 1, "size": 62.0, "col": "#ff5a4d"},
	{"spr": "res", "r": 20.0, "hp": 22.0, "speed": 94.0, "dmg": 11.0, "xp": 2, "size": 70.0, "col": "#e8b26e"},
	{"spr": "cap", "r": 22.0, "hp": 50.0, "speed": 66.0, "dmg": 15.0, "xp": 4, "size": 78.0, "col": "#3468d6"},
	{"spr": "brute", "r": 58.0, "hp": 480.0, "speed": 74.0, "dmg": 18.0, "xp": 30, "size": 190.0, "col": "#7e5ccc"},
	{"spr": "sht", "r": 17.0, "hp": 12.0, "speed": 100.0, "dmg": 7.0, "xp": 3, "size": 64.0, "col": "#5dff8a"},      # 4 Diode Sniper：保持距離射擊
	{"spr": "chg", "r": 22.0, "hp": 36.0, "speed": 76.0, "dmg": 13.0, "xp": 5, "size": 80.0, "col": "#ff8a3d"},      # 5 Surge Ram：蓄力後衝撞
	{"spr": "brute", "r": 92.0, "hp": 3000.0, "speed": 66.0, "dmg": 14.0, "xp": 0, "size": 300.0, "col": "#ffd23f"},  # 6 魔王（造型看關卡）
]

## 武器各等級的數值（索引 = 等級 - 1）
const BLADE := {"cd": [0.85, 0.85, 0.8, 0.55, 0.5], "dmg": [15, 17, 20, 22, 40], "r": [125, 160, 165, 170, 185], "back": [0, 0, 1, 1, 1]}
const TESLA := {"cd": [1.5, 1.4, 1.0, 0.95, 0.9], "dmg": [12, 13, 15, 16, 32], "jumps": [3, 5, 5, 8, 8]}
const BOMB := {"cd": [2.8, 2.7, 2.6, 1.8, 1.7], "dmg": [30, 34, 36, 40, 70], "r": [105, 140, 140, 145, 165], "n": [1, 1, 2, 2, 3]}
const LASER := {"len": [300, 400, 410, 420, 440], "dmg": [6, 7, 11, 11, 13], "rot": [2.2, 2.2, 3.1, 3.1, 3.3], "n": [1, 1, 1, 2, 3]}

## 升級選項：每一級用一句白話說明「會發生什麼」
const UPGRADES := {
	"blade": {"name": "Plasma Blade", "icon": "i_blade", "weapon": true, "desc": [
		"Your sword. Hold J: slash, slash, spin!", "Bigger slash.", "Slashes in front AND behind you.", "Slashes much faster.", "Slash damage doubled."]},
	"tesla": {"name": "Tesla Coil", "icon": "i_tesla", "weapon": true, "desc": [
		"NEW: lightning that jumps between enemies.", "Lightning jumps to 2 more enemies.", "Fires lightning faster.", "Lightning jumps to 3 more enemies.", "Lightning damage doubled."]},
	"bomb": {"name": "Capacitor Bomb", "icon": "i_bomb", "weapon": true, "desc": [
		"NEW: throws capacitors that explode.", "Bigger explosions.", "Throws 2 at a time.", "Throws much more often.", "Throws 3 at a time, and they hit harder."]},
	"laser": {"name": "Laser Diode", "icon": "i_laser", "weapon": true, "desc": [
		"NEW: a laser that spins around you.", "Longer laser.", "Laser spins faster and hurts more.", "Two lasers.", "Three lasers."]},
	"speed": {"name": "Roller Boots", "icon": "i_speed", "desc": ["Move 12% faster."]},
	"hp": {"name": "Battery Pack", "icon": "i_hp", "desc": ["+25 max HP and heal 25."]},
	"magnet": {"name": "Magnet", "icon": "i_magnet", "desc": ["Pick up energy from 45% farther away."]},
	"haste": {"name": "Overclock", "icon": "i_haste", "desc": ["All weapons attack 10% faster."]},
	"power": {"name": "Power Amp", "icon": "i_power", "desc": ["All weapons deal 15% more damage."]},
	"repair": {"name": "Repair Kit", "icon": "i_repair", "desc": ["Heal 40 HP right now."]},
}
const MAX_LV := 5

## 關卡：地面色調、怪變強的倍率、魔王
const STAGES := [
	{"name": "Power Board", "tint": Color(0.8, 0.85, 0.88), "hp": 1.0, "boss": "bossA", "boss_name": "TRANSFORMER KING", "hint": "Boss calls reinforcements"},
	{"name": "Signal Lab", "tint": Color(0.62, 0.7, 1.3), "hp": 1.3, "boss": "bossB", "boss_name": "OSCILLATOR", "hint": "Snipers shoot from range. Slash their shots!"},
	{"name": "Core Furnace", "tint": Color(1.35, 0.72, 0.62), "hp": 1.45, "boss": "bossC", "boss_name": "OVERLOAD CORE", "hint": "Rams charge at you. Dodge!"},
]

## 主動技（冷卻制）
const SKILLS := {
	"k": {"name": "Lightning Dash", "key": "K", "cd": 4.0, "icon": "i_speed"},
	"l": {"name": "Thunder Drop", "key": "L", "cd": 8.0, "icon": "i_tesla"},
}
## 永久強化：用每場賺到的晶片買，跨場保留
const META := {
	"hp": {"name": "Reinforced Frame", "desc": "+15 max HP", "icon": "i_hp"},
	"dmg": {"name": "Sharper Edge", "desc": "+8% damage", "icon": "i_power"},
	"spd": {"name": "Light Chassis", "desc": "+4% move speed", "icon": "i_speed"},
	"mag": {"name": "Wide Pickup", "desc": "+15% pickup range", "icon": "i_magnet"},
	"cdr": {"name": "Fast Capacitors", "desc": "Skills recharge 8% faster", "icon": "i_haste"},
}
const META_MAX := 5
const SLOT_ORDER := ["blade", "tesla", "bomb", "laser"]


class Mob:
	var pos: Vector2
	var knock := Vector2.ZERO
	var kind := 0
	var hp := 1.0
	var max_hp := 1.0
	var r := 16.0
	var speed := 100.0
	var dmg := 5.0
	var flash := 0.0
	var seed := 0.0
	var laser_cd := 0.0
	var slam_cd := 3.0          # 大型怪的重擊：冷卻、蓄力剩餘時間、落點
	var slam_w := 0.0
	var slam_pos := Vector2.ZERO
	var slam_r := 170.0
	var big := false
	var boss := false
	var shoot_cd := 1.5
	var dash_cd := 2.0
	var dash_w := 0.0
	var dash_t := 0.0
	var dash_dir := Vector2.ZERO
	var ring_cd := 3.0
	var summon_cd := 5.0


var auto := false               # 測試用：自動移動與自動選升級
var rng := RandomNumberGenerator.new()
var atlas: Texture2D
var floor_tex: Texture2D
var glow_mat: CanvasItemMaterial

var pos := WORLD / 2.0
var face := 1.0
var hp := 100.0
var max_hp := 100.0
var level := 1
var xp := 0
var kills := 0
var time := 0.0
var lv := {"blade": 1, "tesla": 0, "bomb": 0, "laser": 0, "speed": 0, "hp": 0, "magnet": 0, "haste": 0, "power": 0}
var cd := {"blade": 0.4, "tesla": 0.8, "bomb": 1.2}
var laser_ang := 0.0
var inv := 0.0                  # 受傷後的無敵時間
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var run_dist := 0.0
var moving := false
var state := "select"             # play / levelup / pause / won / lost
var pending_levels := 0

var mobs: Array[Mob] = []
var gems: Array = []            # {pos, xp, pull}
var bombs: Array = []           # {from, to, t, dur}
var slashes: Array = []         # {ang, r, age}
var bolts: Array = []           # {pts, age}
var booms: Array = []           # {pos, r, age}
var nums: Array = []            # {pos, text, age, col, big}
var parts: Array = []           # {pos, vel, age, life, col, size}
var props: Array = []           # {name, pos}
var _spawn_t := 1.0
var _brutes_done := 0
var _shake := 0.0
var _stop := 0.0               # 打擊停頓（hitstop）
var _flash := 0.0              # 全螢幕白閃
var combo := 0
var combo_t := 0.0
var combo_pop := 0.0
var atk_step := 0               # 連段第幾下（0..2）
var atk_cd := 0.0
var atk_chain_t := 0.0
var atk_anim := 0.0
var _touch_atk := -99           # 按住攻擊鈕的手指
var sk_cd := {"k": 0.0, "l": 0.0}
static var last_stage := 0
static var skip_select := false
var stage := 0
var auto_stage := 0
var boss: Mob = null
var boss_dead := false
var shots: Array = []           # 敵人的子彈 {pos, vel, age, dmg}
var last_act := ""              # 上一個動作，用來判定「接技」
var last_act_t := -9.0
var chain_n := 0
var since_dash := 9.0           # 距離上次閃避多久（閃避後馬上攻擊 = 突刺）
var slow_t := 0.0               # 完美閃避後的子彈時間
var charge := 0.0               # I 蓄力 0..1
var waves: Array = []           # 蓄力放出的劍氣 {pos, dir, w, dmg, age, hit}
var trails: Array = []          # 突進斬的殘影 {a, b, age}
var earned := 0
var burst := 0.0               # EMP 充能 0..1（靠擊殺累積）
var _hurt_flash := 0.0
var _sfx_t := 0.0
var _sort_n := 0
var _stick_id := -99            # 觸控／滑鼠搖桿
var _stick_from := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _touch_seen := false
var _overlay: Control
var _banner_t := 0.0
var _banner := ""
var frame_ms := 0.0             # 測試用：平均每幀邏輯耗時


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	atlas = load("res://assets/swarm/atlas.png")
	floor_tex = load("res://assets/swarm/floor.png")
	if not auto:
		rng.randomize()
	for i in 18:
		props.append({"name": "chip" if rng.randf() < 0.6 else "bigcap", "pos": Vector2(rng.randf_range(80, WORLD.x - 80), rng.randf_range(120, WORLD.y - 60))})
	props.sort_custom(func(a: Dictionary, b: Dictionary): return a.pos.y < b.pos.y)
	max_hp += 15.0 * Game.swarm_meta.hp
	hp = max_hp
	if auto:
		_begin(auto_stage)
	elif skip_select:
		skip_select = false
		_begin(last_stage)
	else:
		_select_stage()


func _begin(i: int) -> void:
	stage = i
	last_stage = i
	_close_overlay()
	state = "play"
	_say(I18n.t("Survive until the boss, then beat it!"))


func _select_stage() -> void:
	state = "select"
	var box := _open_overlay(I18n.t("Choose a stage"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for i in STAGES.size():
		var st: Dictionary = STAGES[i]
		var open := i <= Game.swarm_unlocked
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 230)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_stylebox_override("normal", _box(Color("#101a36", 0.96), Color("#2a8fa8"), 2))
		b.add_theme_stylebox_override("hover", _box(Color("#16284e", 0.98), Color("#7de8ff"), 3))
		b.add_theme_stylebox_override("disabled", _box(Color("#0c1226", 0.9), Color("#1f3a4f"), 2))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if open:
			b.text = "%d\n%s\n\nBOSS: %s\n%s" % [i + 1, I18n.t(st.name), st.boss_name, I18n.t(st.hint)]
			b.pressed.connect(_begin.bind(i))
		else:
			b.text = "%d\n%s\n\n%s" % [i + 1, I18n.t(st.name), I18n.t("Beat the previous stage to unlock")]
			b.disabled = true
		row.add_child(b)
	_menu_button(box, I18n.t("Menu"), func(): quit.emit())


func _say(s: String) -> void:
	_banner = s
	_banner_t = 2.6


func _mult_dmg() -> float:
	return (1.0 + 0.15 * lv.power) * (1.0 + 0.08 * Game.swarm_meta.dmg)


func _mult_cd() -> float:
	return pow(0.9, lv.haste)


func _speed() -> float:
	return 245.0 * (1.0 + 0.12 * lv.speed) * (1.0 + 0.04 * Game.swarm_meta.spd)


func _pickup() -> float:
	return 95.0 * (1.0 + 0.45 * lv.magnet) * (1.0 + 0.15 * Game.swarm_meta.mag)


func xp_need() -> int:
	return 4 + level * 4 + maxi(0, level - 12) * 16


# ---------- 輸入 ----------

func _input(ev: InputEvent) -> void:
	if state != "play":
		return
	if ev is InputEventScreenTouch:
		_touch_seen = true
		if ev.pressed:
			if _atk_rect().has_point(ev.position):
				_touch_atk = ev.index
			elif _dash_rect().has_point(ev.position):
				_dash()
			elif _emp_rect().has_point(ev.position):
				_emp()
			elif _sk_rect("k").has_point(ev.position):
				_lunge()
			elif _sk_rect("l").has_point(ev.position):
				_thunder()
			elif _stick_id == -99:
				_stick_id = ev.index
				_stick_from = ev.position
				_stick_vec = Vector2.ZERO
		elif ev.index == _touch_atk:
			_touch_atk = -99
		elif ev.index == _stick_id:
			_stick_id = -99
			_stick_vec = Vector2.ZERO
	elif ev is InputEventScreenDrag and ev.index == _stick_id:
		_stick_vec = ((ev.position - _stick_from) / 60.0).limit_length(1.0)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not _touch_seen:
		if ev.pressed:
			_stick_id = -1
			_stick_from = ev.position
			_stick_vec = Vector2.ZERO
		else:
			_stick_id = -99
			_stick_vec = Vector2.ZERO
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
		_emp()
	elif ev is InputEventMouseMotion and _stick_id == -1:
		_stick_vec = ((ev.position - _stick_from) / 60.0).limit_length(1.0)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not ev.pressed or ev.echo:
		return
	var k: int = ev.physical_keycode
	if k == KEY_ESCAPE:
		if state == "play":
			_pause()
		elif state == "pause":
			_resume()
	elif state == "play" and (k == KEY_SPACE or k == KEY_SHIFT):
		_dash()
	elif state == "play" and (k == KEY_E or k == KEY_Q):
		_emp()
	elif state == "play" and (k == KEY_K or k == KEY_X):
		_lunge()
	elif state == "play" and (k == KEY_L or k == KEY_C):
		_thunder()
	elif state == "levelup" and k >= KEY_1 and k <= KEY_3 and _overlay:
		var btns := _overlay.find_children("", "Button", true, false)
		if k - KEY_1 < btns.size():
			(btns[k - KEY_1] as Button).pressed.emit()
	else:
		return
	accept_event()


func _move_input() -> Vector2:
	if auto:
		return _bot_move()
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.3:
		v = joy
	if v == Vector2.ZERO:
		v = _stick_vec
	return v.limit_length(1.0)


## 測試用的自動玩家：遠離靠近的怪、順路撿能量。
func _bot_move() -> Vector2:
	var v := Vector2.ZERO
	for m in mobs:
		var d := pos - m.pos
		var l := d.length()
		if l < 300.0 and l > 0.1:
			v += d / l * (300.0 - l) / 300.0 * (3.0 if m.big else 1.0)
	for m2 in mobs:
		if (m2.dash_w > 0.0 or m2.dash_t > 0.0) and pos.distance_to(m2.pos) < 460.0:
			v += (pos - m2.pos).normalized().orthogonal() * 5.0
		if m2.slam_w > 0.0 and pos.distance_to(m2.slam_pos) < 230.0:
			v += (pos - m2.slam_pos).normalized() * 4.0 if pos != m2.slam_pos else Vector2.RIGHT * 4.0
	var best := 1e9
	var g_dir := Vector2.ZERO
	for g: Dictionary in gems:
		var d2: float = pos.distance_squared_to(g.pos)
		if d2 < best:
			best = d2
			g_dir = (g.pos - pos).normalized()
	v += g_dir * 0.55 + (WORLD / 2.0 - pos) / 1600.0
	return v.limit_length(1.0)


func _dash() -> void:
	if dash_cd > 0.0 or state != "play":
		return
	var v := _move_input()
	dash_dir = v.normalized() if v.length() > 0.2 else Vector2(face, 0)
	dash_t = 0.16
	dash_cd = 1.4
	since_dash = 0.0
	var close := false
	for m in mobs:
		if (m.slam_w > 0.0 and m.slam_w < 0.4 and pos.distance_to(m.slam_pos) < m.slam_r) or (not m.big and m.pos.distance_to(pos) < m.r + 58.0):
			close = true
			break
	if close and inv <= 0.0:
		# 完美閃避：敵人快打到時才閃，進入子彈時間並回充能
		slow_t = 1.3
		burst = minf(1.0, burst + 0.25)
		dash_cd = 0.5
		for id: String in sk_cd:
			sk_cd[id] = maxf(0.0, sk_cd[id] - 1.5)
		_flash = maxf(_flash, 0.2)
		_num(pos + Vector2(0, -150), I18n.t("PERFECT!"), Color("#7de8ff"), true)
		Sfx.play("go", 1.8, -2.0, 0.0)
	inv = maxf(inv, 0.3)
	Sfx.play("jump", 1.3, -8.0)


# ---------- 主迴圈 ----------

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var t0 := Time.get_ticks_usec()
	_banner_t -= delta
	if state == "play":
		if _stop > 0.0:
			_stop -= delta
		else:
			_step(delta)
	_fx_step(delta)
	frame_ms = lerpf(frame_ms, (Time.get_ticks_usec() - t0) / 1000.0, 0.05)
	queue_redraw()


func _step(delta: float) -> void:
	time += delta
	inv -= delta
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0
	if auto and burst >= 1.0 and mobs.size() > 25:
		_emp()
	for id: String in sk_cd:
		sk_cd[id] = maxf(0.0, sk_cd[id] - delta)
	if auto and mobs.size() > 12:
		_thunder()
		_lunge()
	dash_cd -= delta
	_sfx_t -= delta
	since_dash += delta
	slow_t -= delta
	# I：蓄力劍氣。按住蓄力（移動變慢），放開射出會穿透的劍氣
	var charging := (Input.is_physical_key_pressed(KEY_I) or Input.is_physical_key_pressed(KEY_V)) and not auto
	if charging:
		charge = minf(1.0, charge + delta / 0.8)
	elif charge > 0.0:
		if charge >= 0.3:
			_wave(charge)
		charge = 0.0
	_waves_step(delta)
	# 移動
	var v := _move_input() * (0.45 if charging else 1.0)
	moving = v.length() > 0.1
	if dash_t > 0.0:
		dash_t -= delta
		pos += dash_dir * 880.0 * delta
		if int(dash_t * 60.0) % 2 == 0:
			_particle(pos + Vector2(0, -40), Vector2.ZERO, Color("#7de8ff", 0.7), 14.0, 0.25)
	elif moving:
		pos += v * _speed() * delta
		run_dist += v.length() * _speed() * delta
		if absf(v.x) > 0.15:
			face = signf(v.x)
	pos = pos.clamp(Vector2(40, 90), WORLD - Vector2(40, 30))
	_spawn(delta)
	_mobs_step(delta)
	_weapons(delta)
	_bombs_step(delta)
	_shots_step(delta)
	_gems_step(delta)
	if hp <= 0.0:
		_end(false)
	elif boss_dead:
		_end(true)
	elif pending_levels > 0:
		_level_up()


func _spawn(delta: float) -> void:
	var k := clampf(time / BOSS_TIME, 0.0, 1.0)
	_spawn_t -= delta
	if _spawn_t <= 0.0:
		_spawn_t = lerpf(0.4, 0.1, k) * (2.5 if boss else 1.0)
		for i in 1 + int(time / 32.0):
			if mobs.size() >= MAX_MOBS:
				break
			var x := rng.randf()
			var kind := 0
			var y := rng.randf()
			if stage >= 2 and time > 70.0 and y < 0.06:
				kind = 5
			elif stage >= 1 and time > 35.0 and y > 0.88:
				kind = 4
			elif time > 85.0 and x < 0.12 + 0.14 * k:
				kind = 2
			elif time > 25.0 and x < 0.4 + 0.15 * k:
				kind = 1
			_add_mob(kind)
	if boss == null and time >= BOSS_TIME:
		_add_mob(6)
		boss = mobs[mobs.size() - 1]
		_say(STAGES[stage].boss_name)
		_flash = 0.4
		_shake = 16.0
		Sfx.play("ko", 0.6, 0.0)
	# 每分鐘一隻大型怪
	var want := int(minf(time, BOSS_TIME - 1.0) / 60.0)
	while _brutes_done < want:
		_brutes_done += 1
		_add_mob(3)
		_say(I18n.t("Big one incoming!"))
		Sfx.play("hum", 0.6, -4.0, 0.0)


func _add_mob(kind: int) -> void:
	var d: Dictionary = KINDS[kind]
	var m := Mob.new()
	var ring := maxf(size.x, size.y) * 0.5 + 120.0
	for tries in 5:
		m.pos = pos + Vector2.from_angle(rng.randf() * TAU) * ring * rng.randf_range(1.0, 1.25)
		if m.pos.x > 0.0 and m.pos.x < WORLD.x and m.pos.y > 40.0 and m.pos.y < WORLD.y:
			break
	m.pos = m.pos.clamp(Vector2(10, 60), WORLD - Vector2(10, 10))
	m.kind = kind
	m.r = d.r
	m.big = kind == 3 or kind == 6
	m.boss = kind == 6
	if m.boss:
		m.slam_r = 240.0
	m.max_hp = d.hp * (1.0 + time / 15.0) * float(STAGES[stage].hp)
	m.hp = m.max_hp
	m.speed = d.speed * rng.randf_range(0.9, 1.1) * (1.0 + time / 500.0)
	m.dmg = d.dmg * (1.0 + time / 200.0)
	m.seed = rng.randf() * 10.0
	mobs.append(m)


func _mobs_step(delta: float) -> void:
	var n := mobs.size()
	for i in n:
		var m := mobs[i]
		var to := pos - m.pos
		var dist := to.length()
		var sp := m.speed * (0.2 if slow_t > 0.0 else 1.0)
		if m.big:
			m.slam_cd -= delta
			if m.slam_w > 0.0:
				sp = 0.0
				m.slam_w -= delta * (0.4 if slow_t > 0.0 else 1.0)
				if m.slam_w <= 0.0:
					booms.append({"pos": m.slam_pos, "r": m.slam_r, "age": 0.0, "col": Color("#ff4d6d"), "soft": false})
					_shake = maxf(_shake, 12.0)
					Sfx.play("hit_heavy", 0.7, -1.0)
					if pos.distance_to(m.slam_pos) < m.slam_r and inv <= 0.0:
						_hurt(m.dmg * 1.6)
			elif m.slam_cd <= 0.0 and dist < 300.0:
				m.slam_cd = 4.5
				m.slam_w = 0.95
				m.slam_pos = pos
				Sfx.play("hum", 1.4, -6.0, 0.0)
		var slow := 0.25 if slow_t > 0.0 else 1.0
		if m.kind == 4:
			# 射手：保持距離，定時朝玩家開一槍
			if dist < 250.0:
				sp = -sp * 0.7
			elif dist < 380.0:
				sp = 0.0
			m.shoot_cd -= delta * slow
			if m.shoot_cd <= 0.0 and dist < 520.0:
				m.shoot_cd = 2.6
				m.flash = 0.6
				_shoot(m.pos + Vector2(0, -m.r), to / maxf(dist, 1.0) * 250.0, m.dmg)
		if m.kind == 5 or (m.boss and stage == 2):
			# 衝撞：閃紅蓄力，然後直線衝過來
			m.dash_cd -= delta * slow
			if m.dash_t > 0.0:
				m.dash_t -= delta * slow
				m.pos += m.dash_dir * (760.0 if m.boss else 620.0) * delta * slow
				sp = 0.0
			elif m.dash_w > 0.0:
				sp = 0.0
				m.dash_w -= delta * slow
				if m.dash_w <= 0.0:
					m.dash_t = 0.5
					m.dash_dir = to / maxf(dist, 1.0)
			elif m.dash_cd <= 0.0 and dist < 420.0 and m.slam_w <= 0.0:
				m.dash_cd = 5.0 if m.boss else 3.5
				m.dash_w = 0.65
		if m.boss:
			if stage >= 1:
				m.ring_cd -= delta * slow
				if m.ring_cd <= 0.0:
					m.ring_cd = 3.4
					var off := rng.randf() * TAU
					for j in 18:
						_shoot(m.pos + Vector2(0, -60), Vector2.from_angle(off + j * TAU / 18.0) * 220.0, m.dmg * 0.6)
					Sfx.play("crackle", 0.6, -4.0)
			if stage == 0:
				m.summon_cd -= delta * slow
				if m.summon_cd <= 0.0:
					m.summon_cd = 5.5
					for j in 7:
						_add_mob(0)
						mobs[mobs.size() - 1].pos = m.pos + Vector2.from_angle(j * TAU / 7.0) * 140.0
		if dist > 1.0:
			m.pos += to / dist * sp * delta
		m.pos += m.knock * delta
		m.knock *= maxf(0.0, 1.0 - 9.0 * delta)
		m.flash = maxf(0.0, m.flash - delta * 5.0)
		m.laser_cd -= delta
		# 便宜的互推：只跟陣列裡後面幾隻比，整群不會疊成一點
		for j in range(i + 1, mini(i + 5, n)):
			var o := mobs[j]
			var dd := m.pos - o.pos
			var rr := m.r + o.r
			var l2 := dd.length_squared()
			if l2 < rr * rr and l2 > 0.01:
				var push := dd / sqrt(l2) * (rr - sqrt(l2)) * 0.5
				m.pos += push
				o.pos -= push
		if dist < m.r + 15.0 and inv <= 0.0:
			_hurt(m.dmg)
	_sort_n += 1
	if _sort_n % 5 == 0:
		mobs.sort_custom(func(a: Mob, b: Mob): return a.pos.y < b.pos.y)


func _shoot(p: Vector2, vel: Vector2, dmg: float) -> void:
	if shots.size() < 220:
		shots.append({"pos": p, "vel": vel, "age": 0.0, "dmg": dmg})


func _shots_step(delta: float) -> void:
	var slow := 0.25 if slow_t > 0.0 else 1.0
	for b: Dictionary in shots.duplicate():
		b.age += delta * slow
		b.pos += b.vel * delta * slow
		if b.age > 5.0:
			shots.erase(b)
		elif (b.pos as Vector2).distance_to(pos + Vector2(0, -30)) < 26.0 and inv <= 0.0:
			shots.erase(b)
			_hurt(b.dmg)


## 把一個範圍內的敵方子彈打掉（刀、劍氣、EMP 都會）。
func _cut_shots(c: Vector2, r: float) -> void:
	for b: Dictionary in shots.duplicate():
		if (b.pos as Vector2).distance_to(c) < r:
			shots.erase(b)
			_particle(b.pos, Vector2.ZERO, Color("#ffd0d0"), 10.0, 0.2)


func _hurt(d: float) -> void:
	hp -= d
	inv = 0.4
	_shake = 9.0
	_hurt_flash = 1.0
	Sfx.play("hit_heavy", 1.0, -3.0)
	_num(pos + Vector2(0, -100), "-%d" % int(d), Color("#ff6b6b"), true)


func _nearest(from: Vector2, max_d: float, skip: Array = []) -> Mob:
	var best: Mob = null
	var bd := max_d * max_d
	for m in mobs:
		var d2 := from.distance_squared_to(m.pos)
		if d2 < bd and not skip.has(m):
			bd = d2
			best = m
	return best


## 打一隻怪。回傳是否擊殺。
func _hit(m: Mob, dmg: float, from: Vector2, knock: float = 220.0) -> void:
	if m.hp <= 0.0:
		return
	dmg *= _mult_dmg() * rng.randf_range(0.9, 1.1)
	m.hp -= dmg
	m.flash = 1.0
	var hp_at := m.pos + Vector2(0, -m.r)
	var away := (m.pos - from).normalized()
	for i in 3:
		_particle(hp_at, away.rotated(rng.randf_range(-0.9, 0.9)) * rng.randf_range(200, 520), Color("#fff6b8"), rng.randf_range(3, 6), 0.22)
	if not m.big:
		m.knock += (m.pos - from).normalized() * knock
	_num(m.pos + Vector2(rng.randf_range(-10, 10), -m.r * 2.2), str(int(dmg)), Color("#fff3a0") if dmg < 30.0 else Color("#ffb347"), dmg >= 30.0)
	if m.hp <= 0.0:
		_kill(m)
	elif _sfx_t <= 0.0:
		_sfx_t = 0.07
		Sfx.play("hit", rng.randf_range(0.9, 1.3), -7.0)


func _kill(m: Mob) -> void:
	kills += 1
	combo += 1
	combo_t = 2.5
	combo_pop = 1.0
	if burst < 1.0:
		burst = minf(1.0, burst + 1.0 / (60.0 + time * 0.5))
		if burst >= 1.0:
			_say(I18n.t("EMP ready!  Press E"))
			Sfx.play("go", 1.5, -5.0, 0.0)
	_shake = maxf(_shake, 3.0)
	var d: Dictionary = KINDS[m.kind]
	var col := Color(d.col)
	for i in (24 if m.big else 9):
		_particle(m.pos + Vector2(0, -m.r), Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(80, 320), col.lightened(rng.randf() * 0.4), rng.randf_range(4, 9), 0.45)
	booms.append({"pos": m.pos + Vector2(0, -m.r), "r": m.r * 3.0, "age": 0.0, "col": Color.WHITE, "soft": true})
	var drops := 6 if m.big else 1
	for i in drops:
		gems.append({"pos": m.pos + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * (m.r if drops > 1 else 0.0), "xp": int(d.xp) / drops if drops > 1 else int(d.xp), "pull": false})
	if m.boss:
		boss_dead = true
		_flash = 1.0
		_stop = 0.4
		for i in 60:
			_particle(m.pos + Vector2(0, -80), Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(200, 900), Color.WHITE.lerp(Color(d.col), rng.randf()), rng.randf_range(6, 16), 0.9)
	if m.big:
		_shake = 14.0
		_stop = 0.14
		_flash = 0.5
		Sfx.play("ko", 1.2, -4.0)
	elif _sfx_t <= 0.03:
		_sfx_t = 0.07
		Sfx.play("zap_heavy", rng.randf_range(1.2, 1.6), -9.0)
	mobs.erase(m)


func _weapons(delta: float) -> void:
	var cdm := _mult_cd()
	# 電漿刀：玩家自己按（按住會一直接下去），第三下是迴旋斬
	atk_cd -= delta
	atk_anim -= delta
	atk_chain_t -= delta
	if atk_chain_t <= 0.0:
		atk_step = 0
	if atk_cd <= 0.0 and _attack_held():
		_swing()
	# 特斯拉線圈：連鎖閃電
	if lv.tesla > 0:
		cd.tesla -= delta
		if cd.tesla <= 0.0:
			var L2: int = lv.tesla - 1
			var first := _nearest(pos, 330.0)
			if first:
				cd.tesla = float(TESLA.cd[L2]) * cdm
				var pts := PackedVector2Array([pos + Vector2(0, -92)])
				var done: Array = []
				var cur := first
				for j in int(TESLA.jumps[L2]):
					if cur == null:
						break
					done.append(cur)
					pts.append(cur.pos + Vector2(0, -cur.r))
					var at := cur.pos
					_hit(cur, float(TESLA.dmg[L2]), at, 60.0)
					cur = _nearest(at, 190.0, done)
				bolts.append({"pts": pts, "age": 0.0})
				Sfx.play("crackle", rng.randf_range(1.0, 1.3), -9.0)
			else:
				cd.tesla = 0.15
	# 電容炸彈：丟向附近的敵人
	if lv.bomb > 0:
		cd.bomb -= delta
		if cd.bomb <= 0.0:
			var L3: int = lv.bomb - 1
			cd.bomb = float(BOMB.cd[L3]) * cdm
			for j in int(BOMB.n[L3]):
				var to := pos + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 260)
				if not mobs.is_empty():
					var pick := mobs[rng.randi() % mobs.size()]
					if pick.pos.distance_to(pos) < 430.0:
						to = pick.pos
				bombs.append({"from": pos + Vector2(0, -60), "to": to, "t": 0.0, "dur": 0.55})
	# 雷射：繞著自己轉，掃到的敵人持續受傷
	if lv.laser > 0:
		var L4: int = lv.laser - 1
		laser_ang += float(LASER.rot[L4]) * delta
		var n: int = LASER.n[L4]
		var length: float = LASER.len[L4]
		var c := pos + Vector2(0, -45)
		for m in mobs.duplicate():
			if m.laser_cd > 0.0:
				continue
			var rel: Vector2 = m.pos + Vector2(0, -m.r) - c
			var dl := rel.length()
			if dl > length + m.r:
				continue
			for j in n:
				var dir := Vector2.from_angle(laser_ang + j * TAU / n)
				var along := rel.dot(dir)
				if along > 0.0 and absf(rel.cross(dir)) < m.r + 9.0:
					m.laser_cd = 0.16
					_hit(m, float(LASER.dmg[L4]), c, 40.0)
					break


func _attack_held() -> bool:
	return auto or _touch_atk != -99 or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_Z) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_X)


## 手動連段的一下：斬 → 斬 → 迴旋斬（範圍大、傷害高、有停頓）。
func _swing() -> void:
	var L: int = lv.blade - 1
	var r: float = BLADE.r[L]
	var dmg: float = BLADE.dmg[L]
	var speed: float = float(BLADE.cd[L]) / 0.85 * _mult_cd()
	var tgt := _nearest(pos, r + 140.0)
	var ang := 0.0 if face > 0.0 else PI
	var mv := _move_input()
	if tgt:
		ang = (tgt.pos - pos).angle()
	elif mv.length() > 0.2:
		ang = mv.angle()
	face = 1.0 if cos(ang) >= 0.0 else -1.0
	var fwd := Vector2.from_angle(ang)
	var mult := _chain("atk")
	dmg *= mult
	if since_dash < 0.4:
		# 閃避後馬上攻擊：突刺
		since_dash = 9.0
		pos += fwd * 90.0
		_slash(ang, r * 1.5, dmg * 2.4, true)
		trails.append({"a": pos - fwd * 150.0 + Vector2(0, -40), "b": pos + Vector2(0, -40), "age": 0.0})
		atk_cd = 0.3 * speed
		_stop = maxf(_stop, 0.06)
		_shake = maxf(_shake, 8.0)
		Sfx.play("zap_heavy", 1.3, -4.0)
		atk_step = 0
		atk_chain_t = 0.65
		atk_anim = 0.22
		return
	if atk_step < 2:
		pos += fwd * 16.0
		_slash(ang + (0.25 if atk_step == 0 else -0.25), r, dmg * 0.55)
		if int(BLADE.back[L]) == 1:
			_slash(ang + PI, r, dmg * 0.55)
		atk_cd = 0.24 * speed
		Sfx.play("jump", 1.5 + 0.2 * atk_step, -9.0)
		atk_step += 1
	else:
		pos += fwd * 30.0
		_slash(ang, r * 1.3, dmg * 1.6, true)
		atk_cd = 0.42 * speed
		_stop = maxf(_stop, 0.07)
		_shake = maxf(_shake, 9.0)
		Sfx.play("zap_heavy", 1.0, -4.0)
		atk_step = 0
	atk_chain_t = 0.65
	atk_anim = 0.22


func _slash(ang: float, r: float, dmg: float, full: bool = false) -> void:
	slashes.append({"ang": ang, "r": r, "age": 0.0, "full": full})
	var c := pos + Vector2(0, -40)
	var dir := Vector2.from_angle(ang)
	var n_hit := 0
	_cut_shots(c, r + 20.0)
	for m in mobs.duplicate():
		var rel: Vector2 = m.pos + Vector2(0, -m.r) - c
		if rel.length() < r + m.r and (full or rel.length() < 40.0 or rel.normalized().dot(dir) > 0.25):
			_hit(m, dmg, c, 560.0 if full else 200.0)
			n_hit += 1
	if n_hit > 0:
		_stop = maxf(_stop, 0.012 + 0.004 * mini(n_hit, 5))
		_shake = maxf(_shake, 3.0 + mini(n_hit, 6))


func _bombs_step(delta: float) -> void:
	for b: Dictionary in bombs.duplicate():
		b.t += delta
		if b.t >= b.dur:
			bombs.erase(b)
			var L: int = lv.bomb - 1
			var r: float = BOMB.r[L]
			booms.append({"pos": b.to, "r": r, "age": 0.0, "col": Color("#ff9f43"), "soft": false})
			for i in 14:
				_particle(b.to, Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(120, 420), Color("#ffd23f").lerp(Color("#ff5a2d"), rng.randf()), rng.randf_range(5, 11), 0.5)
			for m in mobs.duplicate():
				if m.pos.distance_to(b.to) < r + m.r:
					_hit(m, float(BOMB.dmg[L]), b.to, 420.0)
			_shake = maxf(_shake, 10.0)
			_stop = maxf(_stop, 0.06)
			_flash = maxf(_flash, 0.18)
			Sfx.play("zap_heavy", 0.7, -2.0)


func _gems_step(delta: float) -> void:
	var pr := _pickup()
	for g: Dictionary in gems.duplicate():
		var d: Vector2 = pos + Vector2(0, -30) - g.pos
		var l := d.length()
		if l < pr:
			g.pull = true
		if g.pull:
			g.pos += d / maxf(l, 1.0) * 620.0 * delta
			if l < 26.0:
				gems.erase(g)
				xp += int(g.xp)
				if _sfx_t <= 0.04:
					Sfx.play("beep", 1.5 + minf(0.5, xp / float(xp_need()) * 0.5), -15.0)
				while xp >= xp_need():
					xp -= xp_need()
					level += 1
					pending_levels += 1
	if gems.size() > 400:
		gems = gems.slice(gems.size() - 400)


# ---------- 特效 ----------

func _num(p: Vector2, s: String, col: Color, big: bool = false) -> void:
	if nums.size() > 70:
		nums.pop_front()
	nums.append({"pos": p, "text": s, "age": 0.0, "col": col, "big": big})


func _particle(p: Vector2, v: Vector2, col: Color, sz: float, life: float) -> void:
	if parts.size() > 520:
		parts.pop_front()
	parts.append({"pos": p, "vel": v, "age": 0.0, "life": life, "col": col, "size": sz})


func _fx_step(delta: float) -> void:
	_shake = maxf(0.0, _shake - delta * 40.0)
	_hurt_flash = maxf(0.0, _hurt_flash - delta * 2.5)
	_flash = maxf(0.0, _flash - delta * 2.2)
	combo_pop = maxf(0.0, combo_pop - delta * 6.0)
	for a: Array in [slashes, bolts, booms, nums, trails]:
		for e: Dictionary in a:
			e.age += delta
	slashes = slashes.filter(func(e: Dictionary): return e.age < 0.22)
	trails = trails.filter(func(e: Dictionary): return e.age < 0.3)
	bolts = bolts.filter(func(e: Dictionary): return e.age < 0.2)
	booms = booms.filter(func(e: Dictionary): return e.age < 0.35)
	nums = nums.filter(func(e: Dictionary): return e.age < 0.7)
	for p: Dictionary in parts:
		p.age += delta
		p.pos += p.vel * delta
		p.vel *= maxf(0.0, 1.0 - 4.0 * delta)
	parts = parts.filter(func(p: Dictionary): return p.age < p.life)


# ---------- 升級 ----------

func _options() -> Array:
	var pool: Array = []
	for id: String in UPGRADES:
		if id == "repair":
			if hp < max_hp * 0.6:
				pool.append(id)
		elif lv[id] < MAX_LV:
			pool.append(id)
			if UPGRADES[id].get("weapon", false):
				pool.append(id)      # 武器出現機率加倍
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var id: String = pool[rng.randi() % pool.size()]
		pool = pool.filter(func(x: String): return x != id)
		out.append(id)
	return out


func _desc(id: String) -> String:
	var d: Array = UPGRADES[id].desc
	return d[mini(int(lv.get(id, 0)), d.size() - 1)]


func _take(id: String) -> void:
	match id:
		"repair":
			hp = minf(max_hp, hp + 40.0)
		"hp":
			lv.hp += 1
			max_hp += 25.0
			hp = minf(max_hp, hp + 25.0)
		_:
			lv[id] += 1
	hp = minf(max_hp, hp + 3.0)      # 每次升級小補血
	Sfx.play("go", 1.2, -6.0, 0.0)
	_close_overlay()
	state = "play"
	inv = maxf(inv, 0.8)


func _level_up() -> void:
	pending_levels -= 1
	var opts := _options()
	if opts.is_empty():
		return
	if auto:
		var best: String = opts[0]
		for id: String in opts:
			if UPGRADES[id].get("weapon", false):
				best = id
				break
		_take(best)
		return
	state = "levelup"
	_stick_id = -99
	_touch_atk = -99
	_stick_vec = Vector2.ZERO
	Sfx.play("go", 1.0, -4.0, 0.0)
	var box := _open_overlay(I18n.t("LEVEL UP!  Pick one"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	for k in opts.size():
		row.add_child(_upgrade_card(opts[k], k))


func _upgrade_card(id: String, k: int) -> Control:
	var u: Dictionary = UPGRADES[id]
	var b := Button.new()
	b.custom_minimum_size = Vector2(300, 300)
	b.add_theme_stylebox_override("normal", _box(Color("#101a36", 0.96), Color("#2a8fa8"), 2))
	b.add_theme_stylebox_override("hover", _box(Color("#16284e", 0.98), Color("#7de8ff"), 3))
	b.add_theme_stylebox_override("pressed", _box(Color("#1d3b66"), Color("#ffffff"), 3))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_take.bind(id))
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 10)
	b.add_child(vb)
	var icon := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = SwarmFrames.R[u.icon]
	icon.texture = at
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon)
	var cur := int(lv.get(id, 0))
	var tag := I18n.t("NEW") if (u.get("weapon", false) and cur == 0) else (I18n.t("Lv %d → %d") % [cur, cur + 1] if id != "repair" else "")
	for line in [[I18n.t(u.name), 26, Color.WHITE], [tag, 17, Color("#7dffb0")], [I18n.t(_desc(id)), 20, Color("#cfe6ff")]]:
		var l := Label.new()
		l.text = line[0]
		l.add_theme_font_size_override("font_size", line[1])
		l.add_theme_color_override("font_color", line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(l)
	var key := Label.new()
	key.text = "[ %d ]" % (k + 1)
	key.add_theme_font_size_override("font_size", 15)
	key.add_theme_color_override("font_color", Color("#5f7fa8"))
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(key)
	return b


func _box(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(14)
	return sb


func _open_overlay(title: String, col: Color = Color("#7de8ff")) -> VBoxContainer:
	_close_overlay()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.02, 0.04, 0.1, 0.72)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 46)
	t.add_theme_color_override("font_color", col)
	t.add_theme_color_override("font_outline_color", OUTLINE)
	t.add_theme_constant_override("outline_size", 10)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	return box


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func _menu_button(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", _box(Color("#101a36", 0.96), Color("#2a8fa8"), 2))
	b.add_theme_stylebox_override("hover", _box(Color("#16284e", 0.98), Color("#7de8ff"), 3))
	b.add_theme_stylebox_override("pressed", _box(Color("#1d3b66"), Color("#ffffff"), 3))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _pause() -> void:
	state = "pause"
	var box := _open_overlay(I18n.t("Paused"))
	_menu_button(box, I18n.t("Resume"), _resume)
	_menu_button(box, I18n.t("Menu"), func(): quit.emit())


func _resume() -> void:
	_close_overlay()
	state = "play"


func _end(won: bool) -> void:
	state = "won" if won else "lost"
	Game.swarm_best = maxi(Game.swarm_best, int(time))
	Game.swarm_kills = maxi(Game.swarm_kills, kills)
	if won:
		Game.swarm_wins += 1
	earned = 0 if auto else int((kills / 25 + int(time) / 10 + (40 if won else 0)) * (1.0 + 0.5 * stage))
	if won and not auto and stage == Game.swarm_unlocked and stage < STAGES.size() - 1:
		Game.swarm_unlocked += 1
	Game.swarm_chips += earned
	Game.save_game()
	Sfx.play("go" if won else "ko", 1.0, -3.0, 0.0)
	if auto:
		return
	var box := _open_overlay(I18n.t("STAGE CLEAR!") if won else I18n.t("SHORT CIRCUIT"), Color("#7dffb0") if won else Color("#ff6b6b"))
	var l := Label.new()
	l.text = I18n.t("Time %s   ·   Kills %d   ·   Level %d") % [_clock(time), kills, level]
	l.add_theme_font_size_override("font_size", 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	_shop(box)
	_menu_button(box, I18n.t("Play again"), func():
		skip_select = true
		retry.emit())
	_menu_button(box, I18n.t("Stage select"), func(): retry.emit())
	_menu_button(box, I18n.t("Menu"), func(): quit.emit())


## 結算畫面的永久強化商店。買了之後整個重畫。
func _shop(box: VBoxContainer) -> void:
	var old := box.get_node_or_null("Shop")
	var at := -1
	if old:
		at = old.get_index()
		box.remove_child(old)
		old.queue_free()
	var shop := VBoxContainer.new()
	shop.name = "Shop"
	shop.add_theme_constant_override("separation", 10)
	box.add_child(shop)
	if at >= 0:
		box.move_child(shop, at)
	var head := Label.new()
	head.text = I18n.t("Chips +%d   ·   You have %d   ·   Upgrades stay forever") % [earned, Game.swarm_chips]
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_color", Color("#ffd23f"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	shop.add_child(row)
	for id: String in META:
		var cur: int = Game.swarm_meta[id]
		var cost := 15 * (cur + 1)
		var b := Button.new()
		b.custom_minimum_size = Vector2(196, 116)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_stylebox_override("normal", _box(Color("#101a36", 0.96), Color("#2a8fa8"), 2))
		b.add_theme_stylebox_override("hover", _box(Color("#16284e", 0.98), Color("#7de8ff"), 3))
		b.add_theme_stylebox_override("disabled", _box(Color("#0c1226", 0.9), Color("#1f3a4f"), 2))
		if cur >= META_MAX:
			b.text = "%s\n%s\nMAX" % [I18n.t(META[id].name), I18n.t(META[id].desc)]
			b.disabled = true
		else:
			b.text = "%s  %d/%d\n%s\n%s" % [I18n.t(META[id].name), cur, META_MAX, I18n.t(META[id].desc), I18n.t("%d chips") % cost]
			b.disabled = Game.swarm_chips < cost
			b.pressed.connect(func():
				Game.swarm_chips -= cost
				Game.swarm_meta[id] += 1
				Game.save_game()
				Sfx.play("go", 1.3, -6.0, 0.0)
				_shop(box))
		row.add_child(b)


static func _clock(t: float) -> String:
	return "%02d:%02d" % [int(t) / 60, int(t) % 60]


# ---------- 畫面 ----------

func _spr(name: String, feet: Vector2, h: float, mod: Color = Color.WHITE, flip: bool = false) -> void:
	var r: Rect2 = SwarmFrames.R[name]
	var w := h * r.size.x / r.size.y
	var dst := Rect2(feet.x - w / 2.0, feet.y - h * 0.94, w, h)
	if flip:
		dst = Rect2(dst.end.x, dst.position.y, -w, h)
	draw_texture_rect_region(atlas, dst, r, mod)


## 主動技：EMP 衝擊波。靠擊殺充能，放出去清掉一大圈。
func _emp() -> void:
	if burst < 1.0 or state != "play":
		return
	burst = 0.0
	var mult := _chain("e")
	_cut_shots(pos, 700.0)
	var c := pos + Vector2(0, -40)
	booms.append({"pos": c, "r": 640.0, "age": 0.0, "col": Color("#7de8ff"), "soft": false, "emp": true})
	for i in 40:
		_particle(c, Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(300, 900), Color("#7de8ff").lerp(Color.WHITE, rng.randf()), rng.randf_range(5, 12), 0.6)
	for m in mobs.duplicate():
		if m.pos.distance_to(pos) < 640.0:
			m.knock += (m.pos - pos).normalized() * 900.0
			_hit(m, 140.0 * (1.0 + time / 170.0) * mult, pos, 0.0)
	_stop = 0.16
	_shake = 20.0
	_flash = 0.7
	inv = maxf(inv, 0.8)
	Sfx.play("ko", 0.8, 0.0)
	Sfx.play("crackle", 0.7, -2.0)


## 接技：0.8 秒內換一個不同的動作就算接上，傷害逐次提高。
func _chain(act: String) -> float:
	var ok := last_act != "" and last_act != act and time - last_act_t < 0.8
	last_act = act
	last_act_t = time
	if not ok:
		if act != "atk":
			chain_n = 0
		return 1.0
	chain_n += 1
	_num(pos + Vector2(0, -170), I18n.t("CHAIN x%d") % chain_n, Color("#ffd23f"), true)
	Sfx.play("beep", 1.2 + 0.15 * mini(chain_n, 6), -6.0)
	return 1.0 + 0.2 * mini(chain_n, 4)


## 蓄力劍氣
func _wave(c: float) -> void:
	var dir := _aim()
	var mult := _chain("wave")
	waves.append({"pos": pos + Vector2(0, -40), "dir": dir, "w": 60.0 + 90.0 * c, "dmg": (18.0 + 50.0 * c) * _skill_scale() * mult, "age": 0.0, "hit": []})
	face = 1.0 if dir.x >= 0.0 else -1.0
	atk_anim = 0.22
	_shake = maxf(_shake, 4.0 + 6.0 * c)
	Sfx.play("zap_heavy", 1.5 - 0.5 * c, -4.0)


func _waves_step(delta: float) -> void:
	for w: Dictionary in waves:
		w.age += delta
		w.pos += w.dir * 950.0 * delta
		_cut_shots(w.pos, float(w.w) + 20.0)
		for m in mobs.duplicate():
			if not w.hit.has(m) and m.pos.distance_to(w.pos + Vector2(0, 40)) < w.w + m.r:
				w.hit.append(m)
				_hit(m, w.dmg, w.pos - w.dir * 60.0, 380.0)
	waves = waves.filter(func(w: Dictionary): return w.age < 0.6)


func _aim() -> Vector2:
	var tgt := _nearest(pos, 420.0)
	if tgt:
		return (tgt.pos - pos).normalized()
	var mv := _move_input()
	return mv.normalized() if mv.length() > 0.2 else Vector2(face, 0)


func _skill_scale() -> float:
	return (1.0 + time / 45.0) * (1.0 + 0.25 * (lv.blade - 1))


func _skill_cd(id: String) -> float:
	return float(SKILLS[id].cd) * pow(0.92, Game.swarm_meta.cdr) * _mult_cd()


## K：閃電突進。往瞄準方向衝一大段，路徑上的敵人全部被砍，過程無敵。
func _lunge() -> void:
	if sk_cd.k > 0.0 or state != "play":
		return
	sk_cd.k = _skill_cd("k")
	var dir := _aim()
	var mult := _chain("k")
	var a := pos
	var b := (pos + dir * 430.0).clamp(Vector2(40, 90), WORLD - Vector2(40, 30))
	face = 1.0 if dir.x >= 0.0 else -1.0
	for m in mobs.duplicate():
		var cp := Geometry2D.get_closest_point_to_segment(m.pos, a, b)
		if cp.distance_to(m.pos) < 80.0 + m.r:
			m.knock += dir.orthogonal() * (300.0 if (m.pos - a).cross(dir) < 0.0 else -300.0)
			_hit(m, 42.0 * _skill_scale() * mult, cp, 120.0)
	trails.append({"a": a + Vector2(0, -40), "b": b + Vector2(0, -40), "age": 0.0})
	pos = b
	inv = maxf(inv, 0.45)
	atk_anim = 0.22
	_stop = maxf(_stop, 0.07)
	_shake = maxf(_shake, 10.0)
	Sfx.play("jump", 0.8, -3.0)
	Sfx.play("zap_heavy", 1.4, -4.0)


## L：落雷。最近的一群敵人各被一道雷打中，雷會炸開。
func _thunder() -> void:
	if sk_cd.l > 0.0 or state != "play":
		return
	var near: Array = mobs.filter(func(m: Mob): return m.pos.distance_to(pos) < 620.0)
	if near.is_empty():
		return
	sk_cd.l = _skill_cd("l")
	var mult := _chain("l")
	near.sort_custom(func(x: Mob, y: Mob): return x.pos.distance_squared_to(pos) < y.pos.distance_squared_to(pos))
	for t: Mob in near.slice(0, 10):
		var at := t.pos
		bolts.append({"pts": PackedVector2Array([at + Vector2(rng.randf_range(-80, 80), -760), at + Vector2(rng.randf_range(-40, 40), -380), at]), "age": -rng.randf() * 0.05})
		booms.append({"pos": at, "r": 105.0, "age": 0.0, "col": Color("#ffe14d"), "soft": false})
		for m in mobs.duplicate():
			if m.pos.distance_to(at) < 105.0 + m.r:
				_hit(m, 34.0 * _skill_scale() * mult, at, 260.0)
	_stop = maxf(_stop, 0.09)
	_shake = maxf(_shake, 13.0)
	_flash = maxf(_flash, 0.3)
	Sfx.play("crackle", 0.8, 0.0)
	Sfx.play("zap_heavy", 0.6, -2.0)


func _sk_rect(id: String) -> Rect2:
	return Rect2(size.x - 330, size.y - 300, 110, 110) if id == "k" else Rect2(size.x - 470, size.y - 150, 110, 110)


func _atk_rect() -> Rect2:
	return Rect2(size.x - 190, size.y - 200, 150, 150)


func _emp_rect() -> Rect2:
	return Rect2(size.x - 330, size.y - 160, 120, 120)


func _dash_rect() -> Rect2:
	return Rect2(size.x - 170, size.y - 340, 120, 120)


func _draw() -> void:
	var shake := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * _shake if state == "play" else Vector2.ZERO
	var cam := (pos + Vector2(0, -40) - size / 2.0).clamp(Vector2(-200, -200), WORLD - size + Vector2(200, 200)) + shake
	cam = cam.round()
	var view := Rect2(cam, size)
	# 地面（無縫拼接）與邊界
	draw_texture_rect_region(floor_tex, Rect2(Vector2.ZERO, size), Rect2(cam, size), STAGES[stage].tint)
	for e: Rect2 in [Rect2(-400, -400, WORLD.x + 800, 400 + 40), Rect2(-400, WORLD.y, WORLD.x + 800, 400), Rect2(-400, 0, 400, WORLD.y), Rect2(WORLD.x, 0, 400, WORLD.y)]:
		if e.intersects(view):
			draw_rect(Rect2(e.position - cam, e.size), Color("#060d14", 0.88))
	draw_rect(Rect2(Vector2(0, 40) - cam, WORLD - Vector2(0, 40)), Color("#7de8ff", 0.5), false, 3.0)
	for p: Dictionary in props:
		if view.grow(220).has_point(p.pos):
			_spr(p.name, p.pos - cam, 150.0 if p.name == "chip" else 170.0, Color(0.5, 0.56, 0.62))
	# 大型怪重擊的預告圈
	for m in mobs:
		if m.slam_w > 0.0:
			var kk := 1.0 - m.slam_w / 0.95
			draw_circle(m.slam_pos - cam, m.slam_r, Color("#ff2d45", 0.14))
			draw_circle(m.slam_pos - cam, m.slam_r * kk, Color("#ff2d45", 0.3))
			draw_arc(m.slam_pos - cam, m.slam_r, 0, TAU, 48, Color("#ff6b7d"), 4.0, true)
	# 能量
	var bob := sin(time * 5.0) * 3.0
	for g: Dictionary in gems:
		if view.grow(30).has_point(g.pos):
			_spr("gem", g.pos - cam + Vector2(0, 12 + bob), 30.0)
	# 影子
	var sh: Rect2 = SwarmFrames.R.shadow
	for m in mobs:
		if view.grow(120).has_point(m.pos):
			var w := m.r * 3.4
			draw_texture_rect_region(atlas, Rect2(m.pos.x - cam.x - w / 2.0, m.pos.y - cam.y - w * 0.2, w, w * 0.42), sh)
	draw_texture_rect_region(atlas, Rect2(pos.x - cam.x - 44, pos.y - cam.y - 16, 88, 34), sh)
	# 雷射（在角色腳下那層先畫光暈）
	if lv.laser > 0:
		var L4: int = lv.laser - 1
		var c := pos + Vector2(0, -45) - cam
		for j in int(LASER.n[L4]):
			var tip := c + Vector2.from_angle(laser_ang + j * TAU / int(LASER.n[L4])) * float(LASER.len[L4])
			draw_line(c, tip, Color("#ff3b3b", 0.25), 16.0)
			draw_line(c, tip, Color("#ff5a5a"), 6.0)
			draw_line(c, tip, Color("#ffecec"), 2.0)
			draw_circle(tip, 7.0, Color("#ffb3b3"))
	# 怪（已依 y 排序）與主角
	var hero_drawn := false
	for m in mobs:
		if not hero_drawn and m.pos.y > pos.y:
			_draw_hero(cam)
			hero_drawn = true
		if not view.grow(120).has_point(m.pos):
			continue
		var d: Dictionary = KINDS[m.kind]
		var fr := int((time + m.seed) * (5.0 if m.big else 8.0)) % 2
		var mod := Color.WHITE.lerp(Color(6, 6, 6), m.flash)
		if m.dash_w > 0.0 and int(time * 16.0) % 2 == 0:
			mod = Color(3, 1.2, 1.2)
		var spr: String = STAGES[stage].boss if m.boss else d.spr
		_spr("%s%d" % [spr, fr], m.pos - cam + Vector2(0, 6), d.size * (1.0 + 0.28 * m.flash), mod, m.pos.x < pos.x)
		if m.kind == 3:
			var bw := 110.0
			var bp := m.pos - cam + Vector2(-bw / 2.0, -d.size - 4)
			draw_rect(Rect2(bp, Vector2(bw, 9)), OUTLINE)
			draw_rect(Rect2(bp + Vector2(2, 2), Vector2((bw - 4) * clampf(m.hp / m.max_hp, 0, 1), 5)), Color("#ff4d6d"))
	if not hero_drawn:
		_draw_hero(cam)
	# 飛行中的炸彈
	for b: Dictionary in bombs:
		var k: float = b.t / b.dur
		var p: Vector2 = (b.from as Vector2).lerp(b.to, k) + Vector2(0, -150.0 * sin(k * PI)) - cam
		draw_circle(b.to - cam, 20.0 * k, Color("#ff9f43", 0.25))
		_spr("bomb", p + Vector2(0, 20), 40.0)
	# 突進斬殘影
	for tr: Dictionary in trails:
		var kt: float = 1.0 - tr.age / 0.3
		draw_line(tr.a - cam, tr.b - cam, Color("#7de8ff", 0.35 * kt), 110.0 * kt)
		draw_line(tr.a - cam, tr.b - cam, Color("#dff9ff", 0.9 * kt), 26.0 * kt)
		draw_line(tr.a - cam, tr.b - cam, Color(1, 1, 1, kt), 6.0)
	# 敵方子彈
	for sb: Dictionary in shots:
		var sp2: Vector2 = sb.pos - cam
		draw_circle(sp2, 13.0, Color("#ff3b3b", 0.35))
		draw_circle(sp2, 8.0, Color("#ff5a5a"))
		draw_circle(sp2, 4.0, Color("#fff0f0"))
	# 劍氣
	for w: Dictionary in waves:
		var wa: float = (w.dir as Vector2).angle()
		var wk: float = 1.0 - w.age / 0.6
		var wp: Vector2 = w.pos - cam - w.dir * float(w.w)
		draw_arc(wp, float(w.w) * 1.1, wa - 1.0, wa + 1.0, 20, Color("#7de8ff", 0.5 * wk), float(w.w) * 0.5, true)
		draw_arc(wp, float(w.w) * 1.3, wa - 1.0, wa + 1.0, 20, Color(1, 1, 1, wk), 8.0, true)
	# 刀光
	for s: Dictionary in slashes:
		var k2: float = s.age / 0.22
		var c2 := pos + Vector2(0, -40) - cam
		var a0: float = s.ang - 1.15 + k2 * 0.5
		var a1: float = s.ang + 1.15 * minf(1.0, k2 * 3.0)
		if s.full:
			a0 = s.ang + k2 * 2.0
			a1 = s.ang + TAU * minf(1.0, k2 * 3.0)
		var r: float = s.r * (0.75 + 0.25 * k2)
		draw_arc(c2, r * 0.72, a0, a1, 24, Color("#7de8ff", 0.5 * (1.0 - k2)), r * 0.56, true)
		draw_arc(c2, r * 0.9, a0, a1, 24, Color("#c8f6ff", 0.8 * (1.0 - k2)), r * 0.2, true)
		draw_arc(c2, r, a0, a1, 24, Color(1, 1, 1, 1.0 - k2), 14.0 * (1.0 - k2) + 3.0, true)
	# 爆炸與擊殺閃光
	for e: Dictionary in booms:
		var k3: float = e.age / 0.35
		var col: Color = e.col
		if e.soft:
			draw_circle(e.pos - cam, e.r * (0.4 + k3 * 0.6), Color(col, 0.5 * (1.0 - k3)))
		else:
			var emp: bool = e.get("emp", false)
			draw_circle(e.pos - cam, e.r * (0.5 + 0.5 * k3), Color("#3fb8ff" if emp else "#ff5a2d", (0.3 if emp else 0.55) * (1.0 - k3)))
			if not emp:
				draw_circle(e.pos - cam, e.r * 0.6 * (1.0 - k3 * 0.6), Color("#ffe9a0", 0.9 * (1.0 - k3)))
			draw_arc(e.pos - cam, e.r * (0.3 + 0.7 * k3), 0, TAU, 48, Color(1, 1, 1, 1.0 - k3), 16.0 if e.get("emp", false) else 7.0, true)
	for p2: Dictionary in parts:
		var a: float = 1.0 - p2.age / p2.life
		draw_circle(p2.pos - cam, p2.size * a, Color(p2.col, a))
	# 閃電
	for bo: Dictionary in bolts:
		var k4: float = clampf(1.0 - bo.age / 0.2, 0.0, 1.0)
		var src: PackedVector2Array = bo.pts
		var pts := PackedVector2Array()
		for i in src.size() - 1:
			var a2 := src[i] - cam
			var b2 := src[i + 1] - cam
			pts.append(a2)
			var nrm := (b2 - a2).orthogonal().normalized()
			for sgm in 3:
				pts.append(a2.lerp(b2, (sgm + 1) / 4.0) + nrm * rng.randf_range(-16, 16))
		pts.append(src[src.size() - 1] - cam)
		draw_polyline(pts, Color("#ffe14d", 0.4 * k4), 14.0)
		draw_polyline(pts, Color("#fff6b8", k4), 5.0)
		draw_polyline(pts, Color(1, 1, 1, k4), 2.0)
	# 傷害數字
	var font := ThemeDB.fallback_font
	for nm: Dictionary in nums:
		var k5: float = nm.age / 0.7
		var sz := (30 if nm.big else 22) + int(8.0 * maxf(0.0, 1.0 - k5 * 6.0))
		var q: Vector2 = nm.pos - cam + Vector2(-40, -k5 * 34.0)
		var al := clampf(2.0 - k5 * 2.0, 0.0, 1.0)
		draw_string_outline(font, q, nm.text, HORIZONTAL_ALIGNMENT_CENTER, 80, sz, 6, Color(OUTLINE, al))
		draw_string(font, q, nm.text, HORIZONTAL_ALIGNMENT_CENTER, 80, sz, Color(nm.col, al))
	# 受傷紅框
	if _hurt_flash > 0.0 or hp < max_hp * 0.3:
		var a3 := maxf(_hurt_flash * 0.5, 0.18 + 0.1 * sin(time * 8.0) if hp < max_hp * 0.3 else 0.0)
		for k6 in 4:
			draw_rect(Rect2(Vector2.ONE * k6 * 12.0, size - Vector2.ONE * k6 * 24.0), Color("#ff2d45", a3 * (1.0 - k6 / 4.0)), false, 14.0)
	if slow_t > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#2a6cff", 0.14 * clampf(slow_t * 3.0, 0.0, 1.0)))
	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash))
	_draw_hud(font)


func _draw_hero(cam: Vector2) -> void:
	var clips: Dictionary = VoltFrames.CLIPS
	var idx: int
	if moving or dash_t > 0.0:
		idx = clips.run[int(run_dist / 15.5) % 9]
	else:
		idx = clips.idle[int(time * 9.0) % clips.idle.size()]
	if atk_anim > 0.0:
		idx = clips.slash[clampi(int((1.0 - atk_anim / 0.22) * 8.0) + 1, 0, clips.slash.size() - 1)]
	if inv > 0.35 and _hurt_flash > 0.5:
		idx = clips.hurt[0]
	var mod := Color.WHITE
	if inv > 0.0 and int(time * 20.0) % 2 == 0 and _hurt_flash > 0.0:
		mod = Color(3, 1.4, 1.4)
	if charge > 0.0:
		var cc2 := pos - cam + Vector2(0, -40)
		draw_arc(cc2, 70.0 - 22.0 * charge, 0, TAU * charge, 32, Color("#ffffff") if charge >= 1.0 else Color("#7de8ff"), 5.0 + 4.0 * charge, true)
	if lv.tesla > 0:
		var cp := pos - cam + Vector2(0, -92) + Vector2(cos(time * 3.0) * 6.0, sin(time * 4.0) * 3.0)
		_spr("coil", cp + Vector2(0, 26), 46.0)
	SpriteArt.draw(self, idx, Transform2D(0.0, Vector2(HERO_SCALE, HERO_SCALE), 0.0, pos - cam), face, mod)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _panel(r: Rect2, border: Color = Color("#2a8fa8")) -> void:
	CardArt.panel(self, r, Color("#0b1530", 0.82), border, 2, 10)


func _draw_hud(font: Font) -> void:
	# 經驗條（最上緣）
	draw_rect(Rect2(0, 0, size.x, 12), Color("#0b1530", 0.9))
	draw_rect(Rect2(0, 2, size.x * xp / float(xp_need()), 8), Color("#4dff9a"))
	var lw := 96.0
	_panel(Rect2(size.x / 2.0 - lw / 2.0, 0, lw, 30))
	CardArt.text(self, Vector2(size.x / 2.0 - lw / 2.0, 22), "LV %d" % level, 18, Color("#bfffd9"), lw, HORIZONTAL_ALIGNMENT_CENTER)
	# 頭像與血條
	_panel(Rect2(14, 22, 76, 76), Color("#7de8ff"))
	var fr: Array = VoltFrames.FRAMES[0]
	var src: Rect2 = fr[0]
	draw_texture_rect_region(SpriteArt._tex if SpriteArt._tex else load("res://assets/sprites/volt.png"), Rect2(18, 26, 68, 68),
		Rect2(src.position.x + src.size.x * 0.2, src.position.y, src.size.x * 0.46, src.size.x * 0.46))
	var hb := Rect2(100, 34, 250, 22)
	draw_rect(hb.grow(3), Color("#0b1530", 0.9))
	var hk := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(hb.position, Vector2(hb.size.x * hk, hb.size.y)), Color("#3fe0a0") if hk > 0.3 else Color("#ff4d6d"))
	draw_rect(Rect2(hb.position, Vector2(hb.size.x * hk, 6)), Color(1, 1, 1, 0.3))
	draw_rect(hb.grow(3), Color("#7de8ff"), false, 2.0)
	CardArt.text(self, Vector2(102, 82), "%d / %d" % [maxi(0, ceili(hp)), int(max_hp)], 18, Color.WHITE)
	# 衝刺冷卻
	var dk := clampf(1.0 - dash_cd / 1.4, 0.0, 1.0)
	draw_rect(Rect2(230, 68, 120, 8), Color("#0b1530", 0.9))
	draw_rect(Rect2(230, 68, 120 * dk, 8), Color("#7de8ff") if dk >= 1.0 else Color("#3d6f8c"))
	CardArt.text(self, Vector2(230, 96), I18n.t("J attack · Space dash"), 13, Color("#9fc4dc"))
	# 計時
	if boss and not boss_dead:
		var bw2 := 560.0
		var br := Rect2(size.x / 2.0 - bw2 / 2.0, 84, bw2, 20)
		CardArt.text(self, Vector2(br.position.x, 74), STAGES[stage].boss_name, 22, Color("#ffd23f"), bw2, HORIZONTAL_ALIGNMENT_CENTER)
		draw_rect(br.grow(3), Color("#0b1530", 0.9))
		draw_rect(Rect2(br.position, Vector2(bw2 * clampf(boss.hp / boss.max_hp, 0, 1), 20)), Color("#ff4d6d"))
		draw_rect(br.grow(3), Color("#ffd23f"), false, 2.0)
	else:
		CardArt.text(self, Vector2(size.x / 2.0 - 100, 72), _clock(maxf(0.0, BOSS_TIME - time)), 38, Color.WHITE if time < BOSS_TIME - 30.0 else Color("#ffd23f"), 200, HORIZONTAL_ALIGNMENT_CENTER)
	# 擊殺數
	var kr := Rect2(size.x - 176, 24, 160, 46)
	_panel(kr)
	draw_texture_rect_region(atlas, Rect2(kr.position + Vector2(8, 5), Vector2(36, 36)), SwarmFrames.R.i_skull)
	CardArt.text(self, Vector2(kr.position.x + 46, kr.position.y + 33), str(kills), 26, Color.WHITE, 104, HORIZONTAL_ALIGNMENT_RIGHT)
	# 連擊
	if combo >= 5:
		var cs := 34 + mini(combo / 10, 22) + int(10.0 * combo_pop)
		var cc := Color("#ffd23f") if combo < 50 else (Color("#ff9f43") if combo < 150 else Color("#ff5a6e"))
		CardArt.text(self, Vector2(size.x - 330, 130), "%d" % combo, cs, cc, 314, HORIZONTAL_ALIGNMENT_RIGHT)
		CardArt.text(self, Vector2(size.x - 330, 156), I18n.t("COMBO"), 18, Color(cc, 0.9), 314, HORIZONTAL_ALIGNMENT_RIGHT)
		draw_rect(Rect2(size.x - 136, 166, 120.0 * clampf(combo_t / 2.5, 0, 1), 4), cc)
	# EMP 充能（主動技）
	var ec := Vector2(size.x / 2.0 - 290.0, size.y - 55.0)
	var ready := burst >= 1.0
	draw_circle(ec, 36.0 + (3.0 * sin(time * 9.0) if ready else 0.0), Color("#0b1530", 0.85))
	draw_arc(ec, 34.0, -PI / 2, -PI / 2 + TAU * burst, 40, Color("#7de8ff") if ready else Color("#3d6f8c"), 6.0, true)
	CardArt.text(self, ec + Vector2(-36, 4), "EMP", 18, Color.WHITE if ready else Color("#6f8fa8"), 72, HORIZONTAL_ALIGNMENT_CENTER)
	CardArt.text(self, ec + Vector2(-36, 22), "[E]", 13, Color("#7de8ff") if ready else Color("#4f6f88"), 72, HORIZONTAL_ALIGNMENT_CENTER)
	# 冷卻技能 K / L
	var si := 0
	for id: String in SKILLS:
		var sc := ec - Vector2(86.0 * (2 - si), 0)
		si += 1
		var left: float = sk_cd[id]
		var ok := left <= 0.0
		draw_circle(sc, 34.0, Color("#0b1530", 0.85))
		draw_texture_rect_region(atlas, Rect2(sc - Vector2(22, 26), Vector2(44, 44)), SwarmFrames.R[SKILLS[id].icon], Color.WHITE if ok else Color(0.4, 0.45, 0.5))
		draw_arc(sc, 32.0, -PI / 2, -PI / 2 + TAU * (1.0 - left / _skill_cd(id)), 40, Color("#7de8ff") if ok else Color("#3d6f8c"), 5.0, true)
		CardArt.text(self, sc + Vector2(-34, 30), "[%s]" % SKILLS[id].key if ok else "%.0f" % ceilf(left), 13, Color("#7de8ff") if ok else Color.WHITE, 68, HORIZONTAL_ALIGNMENT_CENTER)
	# 武器欄
	var n := 6
	var sw := 66.0
	var x0 := size.x / 2.0 - (sw * n + 8.0 * (n - 1)) / 2.0
	var owned: Array = []
	for id: String in SLOT_ORDER:
		if lv[id] > 0:
			owned.append(id)
	for id2: String in ["speed", "hp", "magnet", "haste", "power"]:
		if lv[id2] > 0 and owned.size() < n:
			owned.append(id2)
	for k in n:
		var r := Rect2(x0 + k * (sw + 8.0), size.y - sw - 22.0, sw, sw)
		_panel(r, Color("#7de8ff") if k < owned.size() else Color("#1f4a63"))
		if k < owned.size():
			var id3: String = owned[k]
			draw_texture_rect_region(atlas, r.grow(-8), SwarmFrames.R[UPGRADES[id3].icon])
			for d in int(lv[id3]):
				draw_circle(Vector2(r.position.x + 13 + d * 10, r.end.y + 9), 3.5, Color("#7de8ff"))
	# 觸控：搖桿與衝刺鈕
	if _stick_id != -99:
		draw_circle(_stick_from, 62.0, Color(1, 1, 1, 0.1))
		draw_arc(_stick_from, 62.0, 0, TAU, 32, Color(1, 1, 1, 0.35), 2.0, true)
		draw_circle(_stick_from + _stick_vec * 60.0, 26.0, Color("#7de8ff", 0.6))
	if _touch_seen:
		var dr := _dash_rect()
		draw_circle(dr.get_center(), 60.0, Color("#0b1530", 0.6))
		draw_arc(dr.get_center(), 60.0, -PI / 2, -PI / 2 + TAU * dk, 32, Color("#7de8ff"), 5.0, true)
		draw_texture_rect_region(atlas, Rect2(dr.get_center() - Vector2(30, 30), Vector2(60, 60)), SwarmFrames.R.i_speed)
		var ar := _atk_rect()
		draw_circle(ar.get_center(), 72.0, Color("#0b1530", 0.65))
		draw_arc(ar.get_center(), 72.0, 0, TAU, 40, Color("#7de8ff"), 4.0, true)
		draw_texture_rect_region(atlas, Rect2(ar.get_center() - Vector2(40, 40), Vector2(80, 80)), SwarmFrames.R.i_blade)
		for id4: String in SKILLS:
			var rr := _sk_rect(id4)
			draw_circle(rr.get_center(), 52.0, Color("#0b1530", 0.6))
			draw_arc(rr.get_center(), 52.0, -PI / 2, -PI / 2 + TAU * (1.0 - sk_cd[id4] / _skill_cd(id4)), 32, Color("#7de8ff"), 5.0, true)
			draw_texture_rect_region(atlas, Rect2(rr.get_center() - Vector2(28, 28), Vector2(56, 56)), SwarmFrames.R[SKILLS[id4].icon])
		var er := _emp_rect()
		draw_circle(er.get_center(), 60.0, Color("#0b1530", 0.6))
		draw_arc(er.get_center(), 60.0, -PI / 2, -PI / 2 + TAU * burst, 32, Color("#7de8ff"), 5.0, true)
		CardArt.text(self, er.get_center() + Vector2(-60, 9), "EMP", 26, Color.WHITE if burst >= 1.0 else Color("#6f8fa8"), 120, HORIZONTAL_ALIGNMENT_CENTER)
	elif time < 16.0:
		CardArt.text(self, Vector2(0, size.y - 112), I18n.t("Hold J: combo  ·  K / L: skills  ·  Hold I: charge wave  ·  Space: dodge  ·  Chain different moves for bonus damage"), 20, Color("#e6f6ff", clampf(16.0 - time, 0.0, 1.0)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if _banner_t > 0.0:
		CardArt.text(self, Vector2(0, 170), _banner, 40, Color("#ffd23f", clampf(_banner_t, 0.0, 1.0)), size.x, HORIZONTAL_ALIGNMENT_CENTER)
