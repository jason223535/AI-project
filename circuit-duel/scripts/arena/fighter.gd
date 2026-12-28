class_name Fighter
extends CharacterBody2D
## 即時對戰角色。原點在腳底中央。
## 武器數值來自工坊電路 (Circuit.analyze)：
##   damage        → 每發傷害；I_eff → 電弧飛行速度；energy → 能量消耗與冷卻
##   backfire > 0  → 過載：每次開火自傷 + 火花
##   tags: burst(長冷卻大砲) / dot(反電動勢持續傷害) / pierce(穿透防禦) / dazzle(炫目：對手射擊失準)
## 輸出裝置 (EmitterDB) 決定攻擊方式：gun 電弧彈 / baton 近戰揮擊 / tesla 周圍放電 / mine 放置地雷

const MAX_HP := 210.0          # 加入近身連段後調高，維持每場 20-35 秒
const MAX_ENERGY := 12.0
const CHARGE_MAX := 100.0       # 必殺量表（打人/被打都會累積）
const COMBO_WINDOW := 0.9        # 連段：上一擊後這段時間內再命中就算連段
const DASH_V := 900.0            # 衝刺速度
const DASH_TIME := 0.16
const DASH_IFRAME := 0.2        # 衝刺無敵時間：這段時間內的攻擊都會穿過去（完美閃避）
const DASH_CD := 0.55
const DASH_COST := 2.5           # 能量
const DOWN_TIME := 0.5           # 倒地時間
const WAKE_PROTECT := 0.35       # 起身後的無敵（防壓起身無限連）
const JUGGLE_G := 0.72           # 被挑飛時的重力倍率（比較好追擊）
const LOW_HP := 0.3              # 殘血門檻（比例）
const START_ENERGY := 8.0
const REGEN := 2.6              # 能量/秒
const SPEED := 330.0
const ACCEL := 2600.0
const GRAVITY := 1900.0
const JUMP_V := -760.0
const GUARD_DRAIN := 3.0         # 能量/秒
const GUARD_REDUCTION := 0.6
const GUARD_SPEED := 0.35
const BODY := Vector2(36, 84)
const DOT_RATIO := 0.2
const DOT_TICKS := 2
const DOT_INTERVAL := 0.8
const DAZZLE_TIME := 2.0
const DAZZLE_FIZZLE := 0.4      # 被炫目時，近戰/放電落空機率
const WINDUP := {"baton": 0.14, "tesla": 0.32}   # 前搖（秒）：給對手反應的空間
const LAYER_FLOOR := 1           # 地板/牆 (physics layer 1)
const LAYER_PLATFORM := 3        # 單向平台 (physics layer 3)

signal knocked_out(f: Fighter)

## 統計（平衡模擬用）：各輸出裝置的發動/命中次數
static var usage := {}

var display_name := "Fighter"
var tag := "P1"
var color := Color("#4ecdc4")
var weapons: Array = []          # [{name, parts, stats}]
var controller: FighterController
var opponent: Fighter
var arena: Node                  # Arena：spawn_bolt / effects / shake

var max_hp := MAX_HP
var hp := MAX_HP
var energy := START_ENERGY
var facing := 1
var cooldowns: Array[float] = [0.0, 0.0]
var cd_max: Array[float] = [1.0, 1.0]   # 這次冷卻的總長（HUD 掃描用）
var guarding := false
var hitstun := 0.0
var flash := 0.0
var dazzle := 0.0
var burns: Array = []
var ko := false
var ko_t := 0.0
var air_jumps := 1
var run_phase := 0.0
var recoil := 0.0
var held := "gun"              # 手上顯示的輸出裝置（最後使用的武器）
var swing_t := 0.0             # 電擊棒揮擊動畫
var tesla_t := 0.0             # 線圈放電動畫
var windup := 0.0              # 前搖剩餘時間；> 0 時 pending 的攻擊尚未發動
var windup_stats: Dictionary = {}
var drop_t := 0.0
var squash := 0.0               # >0 壓扁（落地/受擊）、<0 拉長（起跳）
var joy_device := -1            # 真人玩家的手把編號（震動用），AI = -1
var min_hp := 0.0               # 訓練場：血量不會低於此值（> 0 = 打不倒）
var fire_count: Array[int] = [0, 0]   # 訓練場步驟判定用
var guard_blocks := 0
var boss_move: BossMove         # Boss 專屬招式（出招中接管輸入）
var overdrive: Overdrive        # 過載必殺
var charge := 0.0               # 必殺量表 0..CHARGE_MAX
var combo := 0                  # 目前連段數（我打對手）
var combo_t := 0.0              # 連段剩餘判定時間
var combo_show := 0             # HUD 顯示用：連段結束後保留一下
var combo_show_t := 0.0
var dash_t := 0.0               # 衝刺剩餘時間
var dash_cd := 0.0
var invuln := 0.0               # 無敵剩餘時間（衝刺）
var air_dash := 1
var dodge_count := 0            # 完美閃避次數（測試/統計）
var _dash_dir := 1.0
var _dodged := false            # 這次衝刺是否已觸發完美閃避
var melee := Melee.new(self)    # 近身連段
var down_pending := false       # 被打飛中：落地時倒地
var down_t := 0.0               # 倒地剩餘時間
var protect := 0.0              # 倒地/起身無敵（不算完美閃避）
var _atk_buf := 0.0             # 攻擊輸入緩衝：停頓中或上一段揮完前按的也算
var _dash_buf := 0.0
var _spark_t := 0.0             # 殘血冒火花計時
var model: Dictionary = FighterArt.MODELS.volt   # 外型（依名字）
var team := 0                   # 陣營：0 = 玩家方，1 = 敵方（遠征模式可有多個敵人）
var mob := false                # 小怪：頭上顯示小血條、不放整套連段
var passive := false            # 小怪沒輪到進攻：保持距離不出手（由 Arena 分配）
var out_mult := 1.0              # 打出去的傷害倍率（小怪打人比較不痛）
var regen_mult := 1.0           # 遠征強化：能量回復倍率
var melee_mult := 1.0           # 遠征強化：連段傷害倍率
var charge_mult := 1.0          # 遠征強化：必殺累積倍率
var sprite := false              # true = 用手繪動畫圖（SpriteArt）
const VIS := 1.12               # 視覺放大倍率（只影響繪圖）
const TRAIL_LIFE := 0.18
var _trail: Array = []          # 殘影 {p, age}
var _trail_t := 0.0
var _was_air := false
var _jump_buf := 0.0             # 跳躍輸入緩衝：hit-stop 中或落地前按的跳也算
var _fall_speed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(fname: String, ftag: String, col: Color, weapon_defs: Array, ctrl: FighterController, face: int, hp_mult: float = 1.0) -> void:
	model = FighterArt.model_for(fname)
	sprite = SpriteArt.has(fname)
	max_hp = MAX_HP * hp_mult
	hp = max_hp
	display_name = fname
	tag = ftag
	color = col
	controller = ctrl
	facing = face
	weapons.clear()
	for w in weapon_defs:
		weapons.append({"name": w.get("name", "Weapon"), "parts": w.get("parts", []),
			"stats": Circuit.analyze(w.get("parts", []), w.get("emitter", "gun"), int(w.get("budget", Circuit.BUDGET)))})
	if not weapons.is_empty():
		held = weapons[0].stats.emitter


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(LAYER_FLOOR, true)
	set_collision_mask_value(LAYER_PLATFORM, true)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = BODY
	shape.shape = rect
	shape.position = Vector2(0, -BODY.y / 2.0)
	add_child(shape)
	floor_snap_length = 6.0
	if sprite:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## 目前打得到的敵人（還沒倒的敵對陣營）。一般對戰就是那一個對手。
func foes() -> Array:
	if arena and arena.has_method("foes_team"):
		return arena.foes_team(team)
	return [opponent] if opponent and not opponent.ko else []


func hurtbox() -> Rect2:
	return Rect2(position + Vector2(-BODY.x / 2.0, -BODY.y), BODY)


func muzzle() -> Vector2:
	return position + Vector2(facing * 44.0, -58.0)


func can_fire(k: int) -> bool:
	if k >= weapons.size() or ko or hitstun > 0.0 or guarding or windup > 0.0 or not melee.can_cancel():
		return false
	var s: Dictionary = weapons[k].stats
	return s.valid and cooldowns[k] <= 0.0 and energy >= s.energy


func _physics_process(delta: float) -> void:
	# 打擊停頓 (hit-stop)：凍結動作，只重畫
	if arena and arena.frozen > 0.0:
		controller.update(self, delta)
		_buffer_input()
		queue_redraw()
		return
	if ko:
		# KO：機體飛出去、落地滑行
		ko_t = minf(1.0, ko_t + delta * 4.0)
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		velocity.y += GRAVITY * delta
		flash = maxf(0.0, flash - delta)
		combo_show_t = maxf(0.0, combo_show_t - delta)
		move_and_slide()
		queue_redraw()
		return
	controller.update(self, delta)
	_buffer_input()
	_jump_buf = maxf(0.0, _jump_buf - delta)
	_atk_buf = maxf(0.0, _atk_buf - delta)
	_dash_buf = maxf(0.0, _dash_buf - delta)
	if arena and arena.locked:   # 開場倒數
		controller.move_x = 0.0
		controller.jump = false
		_jump_buf = 0.0
		controller.drop = false
		controller.fire = [false, false]
		controller.guard = false
		_atk_buf = 0.0
		_dash_buf = 0.0
	if boss_move:
		boss_move.override(controller)
	if overdrive:
		overdrive.override(controller)
	if armored():
		_atk_buf = 0.0
		_dash_buf = 0.0
	invuln = maxf(0.0, invuln - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	protect = maxf(0.0, protect - delta)
	if dash_t > 0.0:
		dash_t -= delta
		if _atk_buf > 0.0 and melee.press(false, true, is_on_floor()):
			_atk_buf = 0.0
			dash_t = 0.0        # 衝刺攻擊：剩下的衝刺轉成突進斬
		else:
			velocity = Vector2(_dash_dir * DASH_V, 0.0)   # 衝刺中不受重力
			move_and_slide()
			_sample_trail(delta)
			queue_redraw()
			return
	squash = move_toward(squash, 0.0, delta * 3.0)
	flash = maxf(0.0, flash - delta)
	hitstun = maxf(0.0, hitstun - delta)
	dazzle = maxf(0.0, dazzle - delta)
	recoil = maxf(0.0, recoil - delta * 6.0)
	swing_t = maxf(0.0, swing_t - delta)
	tesla_t = maxf(0.0, tesla_t - delta)
	for k in cooldowns.size():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	combo_t = maxf(0.0, combo_t - delta)
	if low_hp() and arena:
		_spark_t -= delta
		if _spark_t <= 0.0:
			# 殘血：機體冒火花
			_spark_t = _rng.randf_range(0.18, 0.45)
			var p := position + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-90, -40))
			arena.effects.burst(p, Color("#ffb347"), 4, 140.0)
	if combo_t <= 0.0:
		combo = 0
	combo_show_t = maxf(0.0, combo_show_t - delta)
	_tick_burns(delta)
	if ko:
		return
	# 倒地：不能動、打不到，時間到自己站起來
	down_t = maxf(0.0, down_t - delta)
	if down_t > 0.0 or down_pending:
		hitstun = maxf(hitstun, 0.05)
	if hitstun > 0.0:
		melee.cancel()
		_atk_buf = 0.0
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0 and hitstun <= 0.0:
			_release(windup_stats)
		elif hitstun > 0.0:
			windup = 0.0   # 被打斷

	# 防禦：按住消耗能量、減速、不能開火
	guarding = controller.guard and energy > 0.2 and hitstun <= 0.0 and dash_t <= 0.0 and not melee.busy()
	if guarding:
		energy = maxf(0.0, energy - GUARD_DRAIN * delta)
	else:
		energy = minf(MAX_ENERGY, energy + REGEN * regen_mult * delta)

	# 水平移動
	var on_floor := is_on_floor()
	if hitstun <= 0.0 and melee.busy():
		# 出招中：地面靠招式的前衝慣性滑行，空中可微調
		if on_floor:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, controller.move_x * SPEED * 0.6, 900.0 * delta)
	elif hitstun <= 0.0:
		var target := controller.move_x * SPEED * (GUARD_SPEED if guarding else 1.0)
		velocity.x = move_toward(velocity.x, target, ACCEL * delta)
		if absf(controller.move_x) > 0.1 and not guarding:
			facing = 1 if controller.move_x > 0.0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)

	# 跳躍（含一次二段跳）與穿越平台
	if on_floor:
		air_jumps = 1
		air_dash = 1
	# 近身連段
	if _atk_buf > 0.0 and hitstun <= 0.0 and windup <= 0.0 and not guarding:
		if melee.press(controller.down, false, on_floor):
			_atk_buf = 0.0
	melee.tick(delta)
	# 衝刺：往按住的方向（沒按就往面向）高速滑行，前段無敵
	if _dash_buf > 0.0 and can_dash():
		_dash_buf = 0.0
		_start_dash()
	if _jump_buf > 0.0 and hitstun <= 0.0 and not guarding and melee.can_cancel():
		if on_floor:
			_jump_buf = 0.0
			melee.cancel()
			velocity.y = JUMP_V
			squash = -0.3
			Sfx.play("jump", 1.0, -10.0)
		elif air_jumps > 0 and controller.jump:
			_jump_buf = 0.0
			melee.cancel()
			air_jumps -= 1
			velocity.y = JUMP_V * 0.85
			squash = -0.25
			Sfx.play("jump", 1.25, -10.0)
			if arena:
				arena.effects.burst(position, Color(color, 0.8), 6, 120.0)
				arena.effects.ring(position, Color(color, 0.6), 26.0)
	if controller.drop and on_floor and not melee.busy() and melee.grace <= 0.0:   # 連段中按下 = 挑飛，不穿平台
		drop_t = 0.25
	drop_t = maxf(0.0, drop_t - delta)
	set_collision_mask_value(LAYER_PLATFORM, drop_t <= 0.0 and velocity.y >= -1.0)

	velocity.y += GRAVITY * delta * (JUGGLE_G if down_pending and velocity.y > -500.0 else 1.0)

	for k in 2:
		if controller.fire[k] and can_fire(k):
			melee.cancel()
			_fire(k)
	if controller.special and overdrive and overdrive.can_start():
		overdrive.activate()

	_fall_speed = velocity.y
	move_and_slide()
	var grounded := is_on_floor()
	if grounded and _was_air and _fall_speed > 350.0:
		# 落地：壓扁 + 塵土
		squash = clampf(_fall_speed / 2400.0, 0.12, 0.35)
		Sfx.play("land", 1.0, -12.0)
		if arena:
			arena.effects.dust(position, absf(_fall_speed) / 900.0)
	if grounded and _was_air:
		melee.on_land()
	if grounded and down_pending and velocity.y >= 0.0:
		_knock_down()
	_was_air = not grounded
	_sample_trail(delta)
	if absf(velocity.x) > 20.0 and grounded:
		run_phase += delta * absf(velocity.x) / 22.0
	queue_redraw()


## 停頓（hit-stop）中按的鍵先記著，解凍後立刻執行。
func _buffer_input() -> void:
	if controller.jump:
		_jump_buf = 0.15
	if controller.attack:
		_atk_buf = 0.22
	if controller.dash:
		_dash_buf = 0.12


## 霸體：Boss 出招或施放必殺中，近戰只有傷害，打不斷。
func armored() -> bool:
	return (boss_move != null and boss_move.casting()) or (overdrive != null and overdrive.state != "idle")


## 被打飛後落地：倒地 + 無敵，連段到此結束。
func _knock_down() -> void:
	down_pending = false
	down_t = DOWN_TIME
	hitstun = DOWN_TIME
	protect = DOWN_TIME + WAKE_PROTECT
	velocity.x *= 0.35
	squash = 0.3
	Sfx.play("land", 0.7, -4.0)
	if arena:
		arena.effects.dust(position, 1.5)
		arena.shake(4.0)


## 殘影：高速移動、衝刺或被擊飛時取樣
func _sample_trail(delta: float) -> void:
	for tr in _trail:
		tr.age += delta
	_trail = _trail.filter(func(tr): return tr.age < TRAIL_LIFE)
	_trail_t -= delta
	if _trail_t <= 0.0 and not Neon.low and (velocity.length() > 420.0 or (hitstun > 0.0 and down_t <= 0.0) or dash_t > 0.0):
		_trail_t = 0.035
		_trail.append({"p": position, "age": 0.0, "fr": SpriteArt.frame(self) if sprite else 0, "face": facing})


func low_hp() -> bool:
	return not ko and hp < max_hp * LOW_HP


func can_dash() -> bool:
	return dash_cd <= 0.0 and dash_t <= 0.0 and energy >= DASH_COST and hitstun <= 0.0 \
		and windup <= 0.0 and melee.can_cancel() and (is_on_floor() or air_dash > 0)


func _start_dash() -> void:
	melee.cancel()
	_dash_dir = signf(controller.move_x) if absf(controller.move_x) > 0.2 else float(facing)
	facing = int(_dash_dir)
	if not is_on_floor():
		air_dash -= 1
	dash_t = DASH_TIME
	invuln = DASH_IFRAME
	dash_cd = DASH_CD
	energy -= DASH_COST
	guarding = false
	_dodged = false
	squash = -0.15
	Sfx.play("jump", 1.7, -8.0)
	if arena:
		arena.effects.burst_dir(position + Vector2(0, -30), Color(color, 0.8), 8, 260.0, -_dash_dir)
		arena.effects.ring(position + Vector2(-_dash_dir * 10.0, -40), Color(color, 0.5), 34.0)


## 攻擊命中前呼叫：無敵中 → 攻擊穿過，並在第一次時給「完美閃避」獎勵（必殺量 +12、短暫停頓）。
func dodges() -> bool:
	if protect > 0.0 and not ko:
		return true   # 倒地/起身無敵：沒有閃避獎勵
	if invuln <= 0.0 or ko:
		return false
	if not _dodged:
		_dodged = true
		dodge_count += 1
		charge = minf(CHARGE_MAX, charge + 12.0)
		Sfx.play("dazzle", 1.5, -6.0, 0.0)
		if arena:
			arena.effects.popup(position + Vector2(0, -120), I18n.t("DODGE!"), Color("#7dfcff"), 30)
			arena.effects.ring(position + Vector2(0, -48), Color("#7dfcff"), 70.0)
			arena.hitstop(0.05)
	return true


func _fire(k: int) -> void:
	var s: Dictionary = weapons[k].stats
	fire_count[k] += 1
	energy -= s.energy
	cooldowns[k] = (0.3 + 0.06 * s.energy + (1.6 if s.tags.has("burst") else 0.0)) * float(s.cd_mult)
	cd_max[k] = cooldowns[k]
	recoil = 1.0
	held = s.emitter
	_count(s.emitter, "fire")
	var heavy: bool = s.tags.has("burst") or s.damage >= 35
	# 音高：傷害越高越低沉
	Sfx.play("zap_heavy" if heavy else "zap", clampf(1.3 - s.damage / 110.0, 0.7, 1.35), -4.0 if heavy else -8.0)
	if heavy:
		velocity.x -= facing * 160.0   # 後座力
		if arena:
			arena.shake(4.0)
	if arena:
		match s.emitter:
			"baton", "tesla":
				windup = WINDUP[s.emitter]
				windup_stats = s
				if s.emitter == "tesla":
					Sfx.play("hum", 1.6, -8.0)
			"mine":
				arena.spawn_mine(self, s, position + Vector2(facing * 26.0, -50.0))
			_:
				var spread := 0.0
				if dazzle > 0.0:
					spread = _rng.randf_range(-260.0, 260.0)
				arena.spawn_bolt(self, s, muzzle(), Vector2(facing * clampf(520.0 + s.i_eff * 45.0, 520.0, 1150.0), spread))
	if s.backfire > 0:
		_self_damage(s.backfire, I18n.t("ARC FLASH -%d"))
		Sfx.play("crackle", 1.0, -3.0)
		_rumble(0.6, 0.6, 0.2)
		if arena:
			arena.flash_screen(Color("#fff3a0"), 0.25)
			arena.effects.burst(muzzle(), Color("#fff3a0"), 18, 320.0)
			arena.shake(6.0)


func _release(s: Dictionary) -> void:
	if s.emitter == "baton":
		_melee(s)
	else:
		_tesla(s)


## 對手用：是否正在蓄力一個打得到我的近戰/線圈。
func threatens(target: Fighter) -> bool:
	if melee.winding():
		return melee.hit_rect().grow(20.0).intersects(target.hurtbox())
	if windup <= 0.0 or windup_stats.is_empty():
		return false
	var d := target.position - position
	if windup_stats.emitter == "baton":
		return signf(d.x) == float(facing) and absf(d.x) < windup_stats.reach + 40.0 and absf(d.y) < 80.0
	return d.length() < windup_stats.reach + 30.0


## 電擊棒：前方一個矩形判定。
func _melee(s: Dictionary) -> void:
	swing_t = 0.2
	var reach: float = s.reach
	var box := Rect2(position.x + (0.0 if facing > 0 else -reach), position.y - 104.0, reach, 104.0)
	arena.effects.swing(position + Vector2(0, -60), facing, reach, Color(EmitterDB.get_item("baton").color))
	if dazzle > 0.0 and _rng.randf() < DAZZLE_FIZZLE:
		return
	for o: Fighter in foes():
		if box.intersects(o.hurtbox()):
			o.take_hit(s, float(facing), self)
			arena.effects.burst_dir(o.position + Vector2(-facing * 14, -55), Color("#fff3a0"), 12, 320.0, float(facing))


## 特斯拉線圈：以自己為中心的圓形範圍，穿過平台。
func _tesla(s: Dictionary) -> void:
	tesla_t = 0.3
	var col := Color(EmitterDB.get_item("tesla").color)
	var center := position + Vector2(0, -50)
	arena.effects.ring(center, col, s.reach)
	for i in 5:
		var a := _rng.randf() * TAU
		arena.effects.zap(center, center + Vector2.from_angle(a) * s.reach * _rng.randf_range(0.5, 0.9), col)
	if dazzle > 0.0 and _rng.randf() < DAZZLE_FIZZLE:
		return
	for o: Fighter in foes():
		var oc := o.position + Vector2(0, -48)
		if center.distance_to(oc) <= s.reach:
			arena.effects.zap(center, oc, Color.WHITE)
			var d := signf(oc.x - center.x)
			o.take_hit(s, d if d != 0.0 else float(facing), self)


## 被電弧擊中。
## from = 攻擊者（連段與必殺量表算在他身上）；不給就當作是目前的對手。
func take_hit(stats: Dictionary, dir: float, from: Fighter = null) -> void:
	if ko or dodges():
		return
	_count(stats.get("emitter", "gun"), "hit")
	var dmg := float(stats.damage)
	var guarded: bool = guarding and not stats.tags.has("pierce")
	if guarded:
		dmg *= 1.0 - (0.25 if stats.tags.has("crush") else GUARD_REDUCTION)
	# 連段：對手還在硬直中、或上一擊後 COMBO_WINDOW 內再命中 → 連段 +1，每段 +5% 傷害（最多 +25%）
	var atk: Fighter = from if from else opponent
	if atk and not is_instance_valid(atk):
		atk = null
	if from and atk:
		dmg *= atk.out_mult
	if atk:
		if guarded:
			atk.combo = 0
			atk.combo_t = 0.0
		else:
			atk.combo = atk.combo + 1 if (hitstun > 0.0 or atk.combo_t > 0.0) else 1
			atk.combo_t = COMBO_WINDOW
			dmg *= 1.0 + minf(0.25, 0.05 * (atk.combo - 1))
			if atk.combo >= 2:
				atk.combo_show = atk.combo
				atk.combo_show_t = 1.4
		# 必殺量表：打人多一點、被打少一點（落後方也有翻盤機會）；必殺本身不回量
		if stats.get("emitter", "") != "super":
			atk.charge = minf(CHARGE_MAX, atk.charge + dmg * (0.4 if guarded else 0.85) * atk.charge_mult)
			charge = minf(CHARGE_MAX, charge + dmg * (0.3 if guarded else 0.6) * MAX_HP / max_hp * charge_mult)
	hp -= dmg
	flash = 0.12
	var heavy: bool = dmg >= 22.0 or stats.get("big", false)
	var hit_pos := position + Vector2(0, -48)
	if guarded:
		guard_blocks += 1
		Sfx.play("block", 1.0, -6.0)
		velocity.x += dir * 90.0
		if arena:
			arena.effects.ring(hit_pos, Color("#9ad7ff"), 80.0)
			arena.effects.burst_dir(hit_pos, Color("#9ad7ff"), 8, 260.0, -dir)
			arena.hitstop(0.03)
	else:
		if armored():
			pass            # 霸體：不硬直、不擊退
		elif stats.has("kb"):
			# 近身連段：每招自訂硬直與擊退；打空中的對手時順勢托住
			var kb: Vector2 = stats.kb
			hitstun = stats.stun
			velocity = Vector2(dir * kb.x, kb.y if kb.y != 0.0 or is_on_floor() else -260.0)
			if stats.down or not is_on_floor():
				down_pending = true
		else:
			hitstun = 0.12 + dmg * 0.005
			# 擊退隨傷害放大：重擊會把人打飛
			velocity = Vector2(dir * (160.0 + dmg * 9.0), -170.0 - dmg * 4.5)
		if atk and atk.combo >= Melee.COMBO_CAP and not armored():
			down_pending = true
			velocity = Vector2(dir * 420.0, -380.0)
		squash = 0.3
		Sfx.play("hit_heavy" if heavy else "hit", clampf(1.15 - dmg / 120.0, 0.75, 1.2), -2.0 if heavy else -5.0)
		_rumble(0.3, clampf(dmg / 40.0, 0.2, 1.0), 0.12 + dmg * 0.004)
		if arena:
			# 打擊停頓長度隨傷害（最多 0.12 秒）；重擊加白閃
			# 打擊停頓隨傷害（最多 0.16 秒）；重擊加白閃 + 鏡頭往命中點推近
			arena.hitstop(minf(0.16, 0.05 + dmg * 0.0028))
			arena.effects.impact(hit_pos, Bolt.color_for(stats) if stats.get("emitter", "") != "boss" else Color("#ff8a5c"), dmg, dir)
			if heavy:
				arena.flash_screen(Color.WHITE, 0.22)
				arena.punch(clampf(dmg / 400.0, 0.05, 0.1), hit_pos)
	if arena:
		var col := Color("#9ad7ff") if guarded else (Color("#ffb347") if heavy else Color("#ffffff"))
		arena.effects.popup(position + Vector2(0, -110), "%d%s" % [roundi(dmg), I18n.t(" (guard)") if guarded else ""], col, 22 + mini(18, roundi(dmg / 3.0)))
		arena.shake(minf(12.0, 2.0 + dmg * 0.2))
	if stats.tags.has("dot"):
		burns.append({"dmg": maxf(1.0, roundf(stats.damage * DOT_RATIO)), "ticks": DOT_TICKS, "t": DOT_INTERVAL})
	if stats.tags.has("dazzle"):
		dazzle = DAZZLE_TIME
		Sfx.play("dazzle", 1.0, -8.0)
		if arena and joy_device >= 0:
			arena.flash_screen(Color("#fff8c0"), 0.35)   # 真人被閃：畫面白一下
	_check_ko()


func _tick_burns(delta: float) -> void:
	var keep: Array = []
	for b in burns:
		b.t -= delta
		if b.t <= 0.0:
			b.t = DOT_INTERVAL
			b.ticks -= 1
			_self_damage(b.dmg, I18n.t("back-EMF -%d"))
			Sfx.play("hum", 1.0, -8.0)
			if arena:
				arena.effects.burst(position + Vector2(0, -50), Color("#ac92ec"), 8, 160.0)
		if b.ticks > 0:
			keep.append(b)
	burns = keep


func _self_damage(amount: float, fmt: String) -> void:
	hp -= amount
	flash = 0.1
	if arena:
		arena.effects.popup(position + Vector2(0, -110), fmt % roundi(amount), Color("#ff8a8a"), 20)
	_check_ko()


func _check_ko() -> void:
	if min_hp > 0.0 and hp < min_hp:
		hp = min_hp
		return
	if hp <= 0.0 and not ko:
		hp = 0.0
		ko = true
		guarding = false
		Sfx.play("ko", 1.0, 0.0, 0.0)
		_rumble(1.0, 1.0, 0.6)
		velocity = Vector2(-facing * 220.0, -420.0)
		knocked_out.emit(self)


static func _count(emitter: String, kind: String) -> void:
	if not usage.has(emitter):
		usage[emitter] = {"fire": 0, "hit": 0}
	usage[emitter][kind] += 1


## 手把震動 / 手機震動（只對真人玩家）。
func _rumble(weak: float, strong: float, dur: float) -> void:
	if joy_device < 0:
		return
	Input.start_joy_vibration(joy_device, weak, strong, dur)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(dur * 1000.0), clampf(strong, 0.1, 1.0))


# ================= 繪圖：程序化的「工程師機器人」 =================

func _draw() -> void:
	z_index = 1 if melee.busy() else 0     # 出招的人畫在前面，刀才不會被對手擋住
	var col := Color.WHITE if flash > 0.0 else color
	var body := Color(color.darkened(0.6), 0.97) if flash <= 0.0 else Color(1, 1, 1, 0.9)
	var limb := Color(color.lerp(Color.WHITE, 0.15), 0.95)
	# 地面影子 + 霓虹倒影
	if is_on_floor() and not ko:
		draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 30, Color(0, 0, 0, 0.45))
		draw_circle(Vector2.ZERO, 22, Color(color, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0)
	# 殘影：快速移動時留下的半透明身影
	for i in _trail.size():
		var tr: Dictionary = _trail[i]
		var a: float = 0.22 * (1.0 - tr.age / TRAIL_LIFE)
		var off: Vector2 = tr.p - position
		if sprite:
			SpriteArt.draw(self, tr.fr, Transform2D(0.0, Vector2(VIS, VIS), 0.0, off), tr.face, Color(color.lightened(0.3), a * 1.6))
			draw_set_transform(Vector2.ZERO, 0.0)
			continue
		draw_rect(Rect2(off + Vector2(-17, -78), Vector2(34, 46)) , Color(color, a * 0.6))
		draw_circle(off + Vector2(0, -92), 15, Color(color, a * 0.5))

	# 擠壓伸展：以腳底為原點縮放（視覺放大 VIS 倍，判定不變）
	var sc := Vector2(1.0 + squash * 0.6, 1.0 - squash * 0.6) * VIS * float(model.scale)
	var rot := -facing * PI * 0.5 * ko_t if ko else 0.0
	if not ko and down_t > 0.0:
		rot = -facing * PI * 0.5 * clampf(down_t / 0.14, 0.0, 1.0)    # 躺平 → 最後 0.14 秒站起
	elif not ko and down_pending:
		rot = -facing * 0.8       # 被打飛：身體後仰
	elif melee.busy():
		rot = facing * lerpf(-0.12, 0.2, melee.swing_k()) * (0.4 if sprite else 1.0)
	modulate.a = 0.55 if protect > 0.0 and down_t <= 0.0 and fmod(protect, 0.12) < 0.06 else 1.0
	if dash_t > 0.0:
		rot = facing * (0.12 if sprite else 0.22)   # 衝刺：身體前傾
	# 躺平時以身體厚度抬高，才不會陷進地板
	var lift := Vector2(0, -(30.0 if sprite else 20.0) * absf(sin(rot))) if down_t > 0.0 or ko else Vector2.ZERO
	draw_set_transform(lift, rot, sc)

	var moving := absf(velocity.x) > 20.0 and is_on_floor()
	var bob := sin(run_phase * 2.0) * 2.0 if moving else 0.0
	var air := not is_on_floor() and not ko

	var ctx := {"model": model, "facing": float(facing), "bob": bob, "moving": moving, "air": air,
		"run_phase": run_phase, "col": col, "body": body, "limb": limb, "ratio": energy / MAX_ENERGY,
		"dazzle": dazzle, "time": Time.get_ticks_msec() / 1000.0, "rot": rot, "sc": sc,
		"base": Transform2D(rot, sc, 0.0, lift)}
	if sprite:
		# 受擊閃白：調亮到過曝
		SpriteArt.draw(self, SpriteArt.frame(self), ctx.base, facing, Color(4, 4, 4) if flash > 0.0 else Color.WHITE)
	else:
		FighterArt.back(self, ctx)
		FighterArt.legs(self, ctx)

	# 防禦護盾：六角形絕緣場
	if guarding:
		var hexp := PackedVector2Array()
		var rr := 62.0 + sin(Time.get_ticks_msec() / 60.0) * 2.0
		for k in 6:
			hexp.append(Vector2(0, -46) + Vector2.from_angle(k * TAU / 6.0 + PI / 6.0) * rr)
		draw_colored_polygon(hexp, Color(0.55, 0.85, 1.0, 0.12))
		var ring := hexp.duplicate()
		ring.append(hexp[0])
		Neon.polyline(self, ring, Color(0.6, 0.9, 1.0, 0.9), 2.5, 1.2)

	if sprite:
		_sprite_weapon()
	else:
		FighterArt.torso_head(self, ctx)
		_draw_arms(bob, body, limb)
		FighterArt.front(self, ctx)

	# 線圈蓄電：範圍預告圈逐漸擴大 + 線圈上的小電弧
	if windup > 0.0 and windup_stats.get("emitter", "") == "tesla":
		var k := 1.0 - windup / WINDUP.tesla
		var rr: float = windup_stats.reach * k
		Neon.arc(self, Vector2(0, -50), rr, 0, TAU, Color(0.67, 0.57, 0.93, 0.3 + 0.5 * k), 1.5 + 2.0 * k, 1.0)
		for i in 3:
			var a := _rng.randf() * TAU
			var p0 := Vector2(0, -50) + Vector2.from_angle(a) * 20.0
			Neon.line(self, p0, p0 + Vector2.from_angle(a + _rng.randf_range(-0.5, 0.5)) * _rng.randf_range(10, 26), Color("#e0d4ff"), 1.5)

	# 狀態特效
	if not burns.is_empty():
		for i in 3:
			var p := Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-80, -20))
			Neon.line(self, p, p + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-7, 7)), Color("#ac92ec"), 1.5)
	if dazzle > 0.0:
		for i in 3:
			var a := Time.get_ticks_msec() / 200.0 + i * TAU / 3.0
			Neon.orb(self, Vector2(0, -92 + bob) + Vector2(cos(a) * 20, -22 + sin(a) * 5), 2.5, Color("#ffe066"), 0.8)

	draw_set_transform(Vector2.ZERO, 0.0)
	if mob and not ko:
		# 小怪：頭上的小血條
		var by := -112.0 * float(model.scale)
		draw_rect(Rect2(-23, by - 1, 46, 7), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(-22, by, 44.0 * clampf(hp / max_hp, 0.0, 1.0), 5), color.lerp(Color.WHITE, 0.2))
	elif not ko:
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string_outline(font, Vector2(-w / 2.0, (-142.0 if sprite else -128.0) * float(model.scale) - (14.0 if float(model.scale) > 1.1 else 0.0)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(-w / 2.0, (-142.0 if sprite else -128.0) * float(model.scale) - (14.0 if float(model.scale) > 1.1 else 0.0)), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


## 手繪角色的武器特效：光刃已畫在圖上，這裡只補揮動殘光與發射裝置。
func _sprite_weapon() -> void:
	if ko or down_t > 0.0 or hitstun > 0.0:
		return
	var fx := float(facing)
	if melee.busy():
		var q: Dictionary = SpriteArt.SEQ[melee.id]
		melee.draw(Vector2(SpriteArt.ARC_C.x * fx, SpriteArt.ARC_C.y), {"a0": q.a0, "a1": q.a1, "length": SpriteArt.ARC_R})
		return
	var hand := Vector2(fx * (24.0 - recoil * 8.0), -60)
	match held:
		"baton":
			if windup > 0.0:       # 舉刀蓄電
				Neon.line(self, Vector2(-46 * fx, -100), Vector2(-25 * fx, -126), Color("#ffce54"), 4.0, 1.3)
				Neon.orb(self, Vector2(-25 * fx, -126), 8.0, Color("#fff3a0"), 1.2)
			elif swing_t > 0.0:
				Neon.line(self, Vector2(61 * fx, -78), Vector2(98 * fx, -78), Color("#ffce54"), 5.0, 1.4)
				Neon.orb(self, Vector2(98 * fx, -78), 6.0, Color("#fff3a0"), 1.2)
		"tesla":
			if windup > 0.0 or tesla_t > 0.0:
				Neon.orb(self, hand + Vector2(fx * 8, 0), 9.0, Color("#ac92ec"), 1.4)
		"mine":
			if recoil > 0.0:
				Neon.orb(self, hand + Vector2(fx * 6, 0), 6.0, Color("#ff9f43"), 0.8)
		_:
			if recoil > 0.0:
				draw_line(hand, hand + Vector2(fx * 24, 0), Color("#1a2040"), 9.0)
				Neon.line(self, hand + Vector2(0, -4), hand + Vector2(fx * 24, -4), Color("#7dfcff", 0.8), 1.5, 0.5)
				Neon.orb(self, hand + Vector2(fx * 26, 0), 4.0 + recoil * 6.0, Color("#7dfcff"), 0.6 + recoil)


func _draw_arms(bob: float, body: Color, limb: Color) -> void:
	# 手臂 + 手上的輸出裝置（最後使用的武器）
	var shoulder := Vector2(facing * 4, -66 + bob)
	var hand := Vector2(facing * (28.0 - recoil * 12.0), -58 + bob)
	match "melee" if melee.busy() else held:
		"melee":
			hand = Vector2(facing * lerpf(12.0, 30.0, melee.swing_k()), -60 + bob)
			_arm(shoulder, hand, body, limb)
			melee.draw(hand)
		"baton":
			var k := 1.0 - swing_t / 0.2 if swing_t > 0.0 else 1.0
			var ang := lerpf(-1.9, 0.35, k) if swing_t > 0.0 else -0.5
			if windup > 0.0:
				ang = -2.1
			hand = Vector2(facing * 24.0, -60 + bob)
			_arm(shoulder, hand, body, limb)
			var tipv := Vector2(cos(ang) * facing, sin(ang)) * 48.0
			draw_line(hand, hand + tipv * 0.45, Color("#3d4676"), 7.0, true)
			Neon.line(self, hand + tipv * 0.45, hand + tipv, Color("#ffce54"), 5.0, 1.3 if swing_t > 0.0 or windup > 0.0 else 0.8)
			if swing_t > 0.0 or windup > 0.0:
				Neon.orb(self, hand + tipv, 5.0 if swing_t > 0.0 else 8.0, Color("#fff3a0"), 1.2)
		"tesla":
			hand = Vector2(facing * 20.0, -62 + bob)
			_arm(shoulder, hand, body, limb)
			for i in 3:
				Neon.arc(self, hand + Vector2(facing * 6, -4 - i * 6), 7, 0, TAU, Color("#d9a441"), 1.5, 0.6)
			Neon.orb(self, hand + Vector2(facing * 6, -24), 5.0, Color("#ac92ec") if tesla_t > 0.0 or windup > 0.0 else Color("#4a3f7a"), 1.0)
		"mine":
			hand = Vector2(facing * 22.0, -52 + bob)
			_arm(shoulder, hand, body, limb)
			Neon.orb(self, hand + Vector2(facing * 6, 0), 6.0, Color("#ff9f43"), 0.8)
		_:
			_arm(shoulder, hand, body, limb)
			var barrel_end := hand + Vector2(facing * 24, 0)
			draw_line(hand, barrel_end, Color("#1a2040"), 10.0)
			Neon.line(self, hand + Vector2(0, -5), barrel_end + Vector2(0, -5), Color("#7dfcff", 0.8), 1.5, 0.5)
			Neon.line(self, hand + Vector2(0, 5), barrel_end + Vector2(0, 5), Color("#7dfcff", 0.8), 1.5, 0.5)
			Neon.orb(self, barrel_end, 4.0 + recoil * 4.0, Color("#7dfcff") if recoil > 0.3 else Color("#2b6b80"), 0.5 + recoil)


func _arm(shoulder: Vector2, hand: Vector2, body: Color, limb: Color) -> void:
	draw_line(shoulder, hand, body, 8.0, true)
	Neon.line(self, shoulder, hand, limb, 2.5, 0.6)
