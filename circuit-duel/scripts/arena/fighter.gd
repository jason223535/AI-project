class_name Fighter
extends CharacterBody2D
## 即時對戰角色。原點在腳底中央。
## 武器數值來自工坊電路 (Circuit.analyze)：
##   damage        → 每發傷害；I_eff → 電弧飛行速度；energy → 能量消耗與冷卻
##   backfire > 0  → 過載：每次開火自傷 + 火花
##   tags: burst(長冷卻大砲) / dot(反電動勢持續傷害) / pierce(穿透防禦) / dazzle(炫目：對手射擊失準)

const MAX_HP := 150.0
const MAX_ENERGY := 12.0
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
const LAYER_FLOOR := 1           # 地板/牆 (physics layer 1)
const LAYER_PLATFORM := 3        # 單向平台 (physics layer 3)

signal knocked_out(f: Fighter)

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
var drop_t := 0.0
var squash := 0.0               # >0 壓扁（落地/受擊）、<0 拉長（起跳）
var joy_device := -1            # 真人玩家的手把編號（震動用），AI = -1
var _was_air := false
var _jump_buf := 0.0             # 跳躍輸入緩衝：hit-stop 中或落地前按的跳也算
var _fall_speed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(fname: String, ftag: String, col: Color, weapon_defs: Array, ctrl: FighterController, face: int, hp_mult: float = 1.0) -> void:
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
			"stats": Circuit.analyze(w.get("parts", []))})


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


func hurtbox() -> Rect2:
	return Rect2(position + Vector2(-BODY.x / 2.0, -BODY.y), BODY)


func muzzle() -> Vector2:
	return position + Vector2(facing * 44.0, -58.0)


func can_fire(k: int) -> bool:
	if k >= weapons.size() or ko or hitstun > 0.0 or guarding:
		return false
	var s: Dictionary = weapons[k].stats
	return s.valid and cooldowns[k] <= 0.0 and energy >= s.energy


func _physics_process(delta: float) -> void:
	if ko:
		ko_t = minf(1.0, ko_t + delta * 4.0)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		velocity.y += GRAVITY * delta
		move_and_slide()
		queue_redraw()
		return

	# 打擊停頓 (hit-stop)：凍結動作，只重畫
	if arena and arena.frozen > 0.0:
		controller.update(self, delta)
		if controller.jump:
			_jump_buf = 0.15
		queue_redraw()
		return
	controller.update(self, delta)
	if controller.jump:
		_jump_buf = 0.15
	_jump_buf = maxf(0.0, _jump_buf - delta)
	if arena and arena.locked:   # 開場倒數
		controller.move_x = 0.0
		controller.jump = false
		_jump_buf = 0.0
		controller.drop = false
		controller.fire = [false, false]
		controller.guard = false
	squash = move_toward(squash, 0.0, delta * 3.0)
	flash = maxf(0.0, flash - delta)
	hitstun = maxf(0.0, hitstun - delta)
	dazzle = maxf(0.0, dazzle - delta)
	recoil = maxf(0.0, recoil - delta * 6.0)
	for k in cooldowns.size():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	_tick_burns(delta)
	if ko:
		return

	# 防禦：按住消耗能量、減速、不能開火
	guarding = controller.guard and energy > 0.2 and hitstun <= 0.0
	if guarding:
		energy = maxf(0.0, energy - GUARD_DRAIN * delta)
	else:
		energy = minf(MAX_ENERGY, energy + REGEN * delta)

	# 水平移動
	var on_floor := is_on_floor()
	if hitstun <= 0.0:
		var target := controller.move_x * SPEED * (GUARD_SPEED if guarding else 1.0)
		velocity.x = move_toward(velocity.x, target, ACCEL * delta)
		if absf(controller.move_x) > 0.1 and not guarding:
			facing = 1 if controller.move_x > 0.0 else -1
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)

	# 跳躍（含一次二段跳）與穿越平台
	if on_floor:
		air_jumps = 1
	if _jump_buf > 0.0 and hitstun <= 0.0 and not guarding:
		if on_floor:
			_jump_buf = 0.0
			velocity.y = JUMP_V
			squash = -0.3
			Sfx.play("jump", 1.0, -10.0)
		elif air_jumps > 0 and controller.jump:
			_jump_buf = 0.0
			air_jumps -= 1
			velocity.y = JUMP_V * 0.85
			squash = -0.25
			Sfx.play("jump", 1.25, -10.0)
			if arena:
				arena.effects.burst(position, Color(color, 0.8), 6, 120.0)
				arena.effects.ring(position, Color(color, 0.6), 26.0)
	if controller.drop and on_floor:
		drop_t = 0.25
	drop_t = maxf(0.0, drop_t - delta)
	set_collision_mask_value(LAYER_PLATFORM, drop_t <= 0.0 and velocity.y >= -1.0)

	velocity.y += GRAVITY * delta

	for k in 2:
		if controller.fire[k] and can_fire(k):
			_fire(k)

	_fall_speed = velocity.y
	move_and_slide()
	var grounded := is_on_floor()
	if grounded and _was_air and _fall_speed > 350.0:
		# 落地：壓扁 + 塵土
		squash = clampf(_fall_speed / 2400.0, 0.12, 0.35)
		Sfx.play("land", 1.0, -12.0)
		if arena:
			arena.effects.dust(position, absf(_fall_speed) / 900.0)
	_was_air = not grounded
	if absf(velocity.x) > 20.0 and grounded:
		run_phase += delta * absf(velocity.x) / 22.0
	queue_redraw()


func _fire(k: int) -> void:
	var s: Dictionary = weapons[k].stats
	energy -= s.energy
	cooldowns[k] = 0.3 + 0.06 * s.energy + (1.6 if s.tags.has("burst") else 0.0)
	recoil = 1.0
	var heavy: bool = s.tags.has("burst") or s.damage >= 35
	# 音高：傷害越高越低沉
	Sfx.play("zap_heavy" if heavy else "zap", clampf(1.3 - s.damage / 110.0, 0.7, 1.35), -4.0 if heavy else -8.0)
	if heavy:
		velocity.x -= facing * 160.0   # 後座力
		if arena:
			arena.shake(4.0)
	var spread := 0.0
	if dazzle > 0.0:
		spread = _rng.randf_range(-260.0, 260.0)
	if arena:
		arena.spawn_bolt(self, s, muzzle(), Vector2(facing * clampf(520.0 + s.i_eff * 45.0, 520.0, 1150.0), spread))
	if s.backfire > 0:
		_self_damage(s.backfire, I18n.t("ARC FLASH -%d"))
		Sfx.play("crackle", 1.0, -3.0)
		_rumble(0.6, 0.6, 0.2)
		if arena:
			arena.flash_screen(Color("#fff3a0"), 0.25)
			arena.effects.burst(muzzle(), Color("#fff3a0"), 18, 320.0)
			arena.shake(6.0)


## 被電弧擊中。
func take_hit(stats: Dictionary, dir: float) -> void:
	if ko:
		return
	var dmg := float(stats.damage)
	var guarded: bool = guarding and not stats.tags.has("pierce")
	if guarded:
		dmg *= 1.0 - GUARD_REDUCTION
	hp -= dmg
	flash = 0.12
	var heavy := dmg >= 25.0
	var hit_pos := position + Vector2(0, -48)
	if guarded:
		Sfx.play("block", 1.0, -6.0)
		velocity.x += dir * 90.0
		if arena:
			arena.effects.ring(hit_pos, Color("#9ad7ff"), 70.0)
			arena.hitstop(0.03)
	else:
		hitstun = 0.1 + dmg * 0.004
		velocity = Vector2(dir * (140.0 + dmg * 7.0), -150.0 - dmg * 3.0)
		squash = 0.3
		Sfx.play("hit_heavy" if heavy else "hit", clampf(1.15 - dmg / 120.0, 0.75, 1.2), -2.0 if heavy else -5.0)
		_rumble(0.3, clampf(dmg / 40.0, 0.2, 1.0), 0.12 + dmg * 0.004)
		if arena:
			# 打擊停頓長度隨傷害（最多 0.12 秒）；重擊加白閃
			arena.hitstop(minf(0.12, 0.035 + dmg * 0.0018))
			arena.effects.burst_dir(hit_pos, Color.WHITE, 10 + roundi(dmg / 3.0), 300.0 + dmg * 6.0, dir)
			arena.effects.ring(hit_pos, Color(1, 1, 1, 0.8), 30.0 + dmg)
			if heavy:
				arena.flash_screen(Color.WHITE, 0.18)
	if arena:
		var col := Color("#9ad7ff") if guarded else Color("#ffffff")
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
	if hp <= 0.0 and not ko:
		hp = 0.0
		ko = true
		guarding = false
		Sfx.play("ko", 1.0, 0.0, 0.0)
		_rumble(1.0, 1.0, 0.6)
		velocity = Vector2(-facing * 220.0, -420.0)
		knocked_out.emit(self)


## 手把震動 / 手機震動（只對真人玩家）。
func _rumble(weak: float, strong: float, dur: float) -> void:
	if joy_device < 0:
		return
	Input.start_joy_vibration(joy_device, weak, strong, dur)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(dur * 1000.0), clampf(strong, 0.1, 1.0))


# ================= 繪圖：程序化的「工程師機器人」 =================

func _draw() -> void:
	var col := Color.WHITE if flash > 0.0 else color
	var dark := color.darkened(0.6)
	# 擠壓伸展：以腳底為原點縮放
	var sc := Vector2(1.0 + squash * 0.6, 1.0 - squash * 0.6)
	draw_set_transform(Vector2.ZERO, -facing * PI * 0.5 * ko_t if ko else 0.0, sc)

	var moving := absf(velocity.x) > 20.0 and is_on_floor()
	var bob := sin(run_phase * 2.0) * 2.0 if moving else 0.0
	var air := not is_on_floor() and not ko

	# 腳
	var hip := Vector2(0, -34 + bob)
	var swing := sin(run_phase) * 14.0 if moving else 0.0
	var foot_l := Vector2(-6 + swing, 0)
	var foot_r := Vector2(6 - swing, 0)
	if air:
		foot_l = Vector2(-10, -12)
		foot_r = Vector2(8, -6)
	for foot in [foot_l, foot_r]:
		var knee: Vector2 = (hip + foot) * 0.5 + Vector2(facing * 4, 0)
		draw_polyline(PackedVector2Array([hip, knee, foot]), dark, 7.0, true)
		draw_rect(Rect2(foot.x - 7 + facing * 2, foot.y - 4, 14, 5), dark)

	# 防禦護盾（絕緣層）
	if guarding:
		draw_circle(Vector2(0, -46), 60, Color(0.55, 0.85, 1.0, 0.14))
		draw_arc(Vector2(0, -46), 60, 0, TAU, 40, Color(0.6, 0.9, 1.0, 0.85), 3.0, true)

	# 軀幹 + 胸口電池（= 能量計）
	var torso := Rect2(-17, -76 + bob, 34, 44)
	draw_rect(torso, col)
	draw_rect(torso, dark, false, 2.0)
	var cell := Rect2(-8, -68 + bob, 16, 26)
	draw_rect(cell, Color("#0b1020"))
	var ratio := energy / MAX_ENERGY
	draw_rect(Rect2(cell.position.x + 2, cell.end.y - 2 - (cell.size.y - 4) * ratio, cell.size.x - 4, (cell.size.y - 4) * ratio), Color("#7dffb0"))
	draw_rect(Rect2(-3, -71 + bob, 6, 3), Color("#0b1020"))

	# 頭 + 護目鏡 + 天線
	var head := Vector2(0, -90 + bob)
	draw_circle(head, 15, col)
	draw_arc(head, 15, 0, TAU, 24, dark, 2.0, true)
	var visor_col := Color("#7dfcff")
	if dazzle > 0.0:
		visor_col = Color.WHITE if int(dazzle * 12.0) % 2 == 0 else Color("#ffe066")
	draw_rect(Rect2(head.x + (2 if facing > 0 else -14), head.y - 5, 12, 8), visor_col)
	var tip := head + Vector2(-facing * 7, -24)
	draw_line(head + Vector2(-facing * 3, -14), tip, dark, 2.0, true)
	draw_circle(tip, 4, Color("#7dffb0").lerp(Color("#ff5a5a"), 1.0 - ratio))

	# 手臂 + 電路槍（槍身長度/線圈依武器 1 的電壓）
	var shoulder := Vector2(facing * 4, -66 + bob)
	var hand := Vector2(facing * (28.0 - recoil * 12.0), -58 + bob)
	draw_line(shoulder, hand, dark, 7.0, true)
	var barrel_end := hand + Vector2(facing * 22, 0)
	draw_line(hand, barrel_end, Color("#3d4676"), 10.0)
	for i in 3:
		var x := hand.x + facing * (5 + i * 6)
		draw_line(Vector2(x, hand.y - 6), Vector2(x, hand.y + 6), Color("#d9a441"), 2.0)
	draw_circle(barrel_end, 4, Color("#7dfcff") if recoil > 0.5 else Color("#26305a"))

	# 狀態特效
	if not burns.is_empty():
		for i in 3:
			var p := Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-80, -20))
			draw_line(p, p + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)), Color("#ac92ec"), 2.0)
	if dazzle > 0.0:
		for i in 3:
			var a := Time.get_ticks_msec() / 200.0 + i * TAU / 3.0
			draw_circle(head + Vector2(cos(a) * 20, -22 + sin(a) * 5), 3, Color("#ffe066"))

	draw_set_transform(Vector2.ZERO, 0.0)
	if not ko:
		var font := ThemeDB.fallback_font
		var w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(font, Vector2(-w / 2.0, -118), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
