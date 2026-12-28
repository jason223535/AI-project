class_name AIController
extends FighterController
## 即時 AI：保持射程、對齊高度開火、看到來襲電弧就跳/防禦、追上平台。
## 依輸出裝置選武器：近戰/線圈會貼近、地雷在對手接近時放、會跳過對手的地雷。
## difficulty 0~1：影響反應時間與閃避機率。
## profile（個性）：
##   range  [近, 遠]  偏好的交戰距離（rusher 近、sniper 遠）
##   guard  0~1       閃避時選擇防禦而非跳躍的傾向
##   jump   0~1       平時亂跳/上平台的傾向

var difficulty := 0.5
var near := 230.0
var far := 470.0
var guard_bias := 0.3
var jump_bias := 0.6
var rng := RandomNumberGenerator.new()
var _think := 0.0
var _plan_move := 0.0
var _want := -1
var _guard_t := 0.0
var _dodge_cd := 0.0
var _retreat_t := 0.0          # 躲對手近戰/線圈前搖：往後退
var _think_mine := false
var _hop_t := 0.0              # 跳過地雷中：空中保持全速
var _hop_dir := 0.0
var _mine_run := false
var _boss_seen := -1           # 對手 Boss 招式：每次出招只決定一次要不要閃
var _boss_react := false
var _od_seen := -1             # 對手必殺：每次只決定一次要不要閃
var _od_react := false
var _rush_t := 0.0             # 主動貼身搶攻
var _atk_cd := 0.0             # 近身起手間隔
var _string := false           # 這套連段要不要打完
var _launch := false           # 這套要不要接挑飛


func _init(diff: float = 0.5, rng_seed: int = -1, profile: Dictionary = {}) -> void:
	difficulty = diff
	var rg: Array = profile.get("range", [230.0, 470.0])
	near = float(rg[0])
	far = float(rg[1])
	guard_bias = float(profile.get("guard", 0.3))
	jump_bias = float(profile.get("jump", 0.6))
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()


func update(f: Node, delta: float) -> void:
	var me: Fighter = f
	var o: Fighter = me.opponent
	jump = false
	drop = false
	fire = [false, false]
	special = false
	dash = false
	attack = false
	down = false
	_think -= delta
	_rush_t -= delta
	_atk_cd -= delta
	_dodge_cd -= delta
	_guard_t -= delta
	_retreat_t -= delta
	_hop_t -= delta
	if o == null or o.ko:
		move_x = 0.0
		guard = false
		return
	var dx := o.position.x - me.position.x
	var dy := o.position.y - me.position.y
	var dir := signf(dx) if dx != 0.0 else 1.0

	# 閃避：只對每顆來襲電弧判斷一次（_dodge_cd 限頻）
	if _dodge_cd <= 0.0 and me.arena.incoming_threat(me):
		_dodge_cd = 0.45
		if rng.randf() < 0.25 + difficulty * 0.6:
			if me.can_dash() and rng.randf() < 0.3 + difficulty * 0.2:
				dash = true   # 衝刺穿過電弧
			elif (me.is_on_floor() or me.air_jumps > 0) and rng.randf() > guard_bias:
				jump = true
			elif me.energy > 3.0:
				_guard_t = 0.35

	# 對手近戰/線圈前搖中、打得到我 → 防禦或後退（+跳）
	if _dodge_cd <= 0.0 and o.threatens(me):
		_dodge_cd = 0.45
		if rng.randf() < 0.2 + difficulty * 0.55:
			if rng.randf() < guard_bias and me.energy > 3.0:
				_guard_t = 0.4
			else:
				_retreat_t = 0.35
				jump = me.is_on_floor() and rng.randf() < 0.5

	# 對手 Boss 招式：依難度決定這一招閃不閃
	var boss_dz := {"jump": false, "move": 0.0}
	var bm: BossMove = o.boss_move
	if bm:
		if bm.uses != _boss_seen:
			_boss_seen = bm.uses
			_boss_react = rng.randf() < 0.3 + difficulty * 0.6
		if _boss_react:
			boss_dz = bm.danger(me)
			if boss_dz.jump and me.is_on_floor():
				jump = true
				_guard_t = 0.0

	# 對手必殺：預警最後一刻跳過光束
	var od: Overdrive = o.overdrive
	if od and od.state != "idle":
		if od.uses != _od_seen:
			_od_seen = od.uses
			_od_react = rng.randf() < 0.25 + difficulty * 0.6
		if _od_react and od.danger(me):
			if od.t < 0.1 and me.can_dash() and rng.randf() < 0.4:
				dash = true   # 貼著發射瞬間衝刺穿過
			elif me.is_on_floor() or me.air_jumps > 0:
				jump = true
			_guard_t = 0.0

	_think_mine = _think <= 0.0
	# 必殺量表滿、對手在同一高度 → 找機會放
	if _think_mine and me.overdrive and me.charge >= Fighter.CHARGE_MAX and absf(dy) < 50.0 \
			and o.protect <= 0.0 and not o.ko and rng.randf() < 0.3 + difficulty * 0.5:
		special = true
	if _think <= 0.0:
		_think = lerpf(0.4, 0.12, difficulty) * rng.randf_range(0.8, 1.2)
		var dist := absf(dx)
		if dist > far:
			_plan_move = dir
		elif dist < near:
			_plan_move = -dir
			# 被逼到牆邊 → 跳過對手
			if (me.position.x < 120.0 and dir > 0.0) or (me.position.x > 1160.0 and dir < 0.0):
				_plan_move = dir
				jump = me.is_on_floor()
		else:
			_plan_move = rng.randf_range(-0.6, 0.6)
		if dy < -110.0 and o.is_on_floor() and me.is_on_floor() and rng.randf() < jump_bias:
			jump = true
		elif me.is_on_floor() and rng.randf() < jump_bias * 0.15:
			jump = true   # 偶爾亂跳，難以瞄準
		elif dy > 110.0 and me.is_on_floor() and rng.randf() < 0.6:
			drop = true
		# 能量低 → 貼身用近戰回能量；貼身型個性更常搶攻
		var rush_p := 0.06 + (0.06 if near < 180.0 else 0.0) + (0.22 if me.energy < 4.0 else 0.0)
		if _rush_t <= 0.0 and o.protect <= 0.0 and absf(dy) < 120.0 and rng.randf() < rush_p * (0.5 + difficulty):
			_rush_t = 1.1
			if dist > 220.0 and me.can_dash() and rng.randf() < 0.5:
				dash = true
		_want = _pick_weapon(me, dist, dy)
		# 選到近戰或線圈 → 改成貼近到作用距離內
		if _want >= 0:
			var ws: Dictionary = me.weapons[_want].stats
			if ws.emitter in ["baton", "tesla"]:
				var want_d: float = ws.reach * 0.7
				_plan_move = dir if dist > want_d else rng.randf_range(-0.3, 0.3)

	move_x = _plan_move
	if _rush_t > 0.0:
		move_x = dir if absf(dx) > 55.0 else 0.0
	if _retreat_t > 0.0:
		move_x = -dir
	# 場地危險：電弧柱預警/放電中 → 優先逃離
	var esc: float = me.arena.hazard_escape(me) if me.arena.has_method("hazard_escape") else 0.0
	if esc != 0.0:
		move_x = esc
	# 身旁有對手落地的地雷 → 走開（反應機率依難度，每次思考判斷一次）
	if _think_mine:
		_mine_run = rng.randf() < 0.3 + difficulty * 0.6
	var mesc: float = me.arena.mine_escape(me) if me.arena.has_method("mine_escape") else 0.0
	if mesc != 0.0 and _mine_run and esc == 0.0:
		move_x = mesc
	# 前方有對手的地雷 → 跳過去
	if _hop_t > 0.0:
		move_x = _hop_dir
	elif absf(move_x) > 0.2 and me.is_on_floor() and me.arena.has_method("mine_ahead") \
			and me.arena.mine_ahead(me, move_x) and rng.randf() < 0.3 + difficulty * 0.6:
		jump = true
		_hop_dir = signf(move_x)
		_hop_t = 0.75
		move_x = _hop_dir
	if boss_dz.move != 0.0:
		move_x = boss_dz.move
	guard = _guard_t > 0.0
	if me.passive:
		# 小怪沒輪到進攻：在中距離遊走，不出手（避免玩家被圍毆到不能動）
		guard = false
		dash = false
		special = false
		if absf(dx) < 210.0 and me.position.x > 90.0 and me.position.x < 1190.0:
			move_x = -dir
		elif absf(dx) > 400.0:
			move_x = dir
		else:
			move_x = _plan_move * 0.4
		return
	if _melee(me, o, dx, dy, dir):
		return
	if _want >= 0 and not guard and _in_range(me, _want, dx, dy) and me.can_fire(_want):
		if signf(dx) != float(me.facing):
			move_x = dir * 0.3   # 先轉身
		fire[_want] = true
		_want = -1


## 近身連段。回傳 true = 正在連段，這一幀不開火。
func _melee(me: Fighter, o: Fighter, dx: float, dy: float, dir: float) -> bool:
	var m: Melee = me.melee
	var close := absf(dx) < 88.0 and absf(dy) < 75.0
	if m.busy():
		if not m.hit:
			_atk_cd = lerpf(1.0, 0.4, difficulty)     # 揮空/起手：下次別太快
			return true
		if not _string or m.t < Melee.MOVES[m.id].start + Melee.MOVES[m.id].act:
			return true
		if m.id == "up":
			jump = true              # 挑飛命中 → 跳起追擊
			_string = rng.randf() < 0.3 + difficulty * 0.6
		else:
			attack = true
			down = _launch and m.id in ["g2", "g3"]
		return true
	# 追擊浮空的對手
	if o.down_pending and not me.is_on_floor() and _string and absf(dx) < 100.0 and absf(dy) < 110.0:
		attack = true
		move_x = dir
		return true
	if guard or not close or o.protect > 0.0 or _atk_cd > 0.0 or me.hitstun > 0.0 or me.windup > 0.0:
		return false
	_atk_cd = lerpf(0.55, 0.2, difficulty)
	if rng.randf() < 0.3 + difficulty * 0.45:
		attack = true
		_string = not me.mob and rng.randf() < 0.3 + difficulty * 0.55     # 小怪只會單下
		_launch = rng.randf() < 0.45
	return attack


## 這把武器現在打不打得到。
func _in_range(me: Fighter, k: int, dx: float, dy: float) -> bool:
	var s: Dictionary = me.weapons[k].stats
	match s.emitter:
		"baton":
			return absf(dx) <= s.reach + 12.0 and absf(dy) < 70.0
		"tesla":
			return Vector2(dx, dy).length() <= s.reach - 8.0
		"mine":
			return me.is_on_floor() and absf(dx) > 150.0 and absf(dx) < 340.0 and absf(dy) < 60.0
		_:
			return absf(dy) < 50.0


func _pick_weapon(me: Fighter, dist: float, dy: float) -> int:
	var best := -1
	var best_score := 0.0
	for k in me.weapons.size():
		if not me.can_fire(k):
			continue
		var s: Dictionary = me.weapons[k].stats
		if s.backfire >= me.hp:
			continue
		var score: float = s.damage - s.backfire * (2.0 if me.hp < 45.0 else 1.0)
		if s.tags.has("dot"):
			score += s.damage * 0.4
		# 距離適性：太遠的近戰/線圈打折（但不是零，AI 會走過去）
		match s.emitter:
			"baton", "tesla":
				score *= 1.0 if dist <= s.reach else (0.6 if dist < s.reach * 2.5 else 0.2)
			"mine":
				score *= 0.75 if dist > 150.0 and dist < 340.0 else 0.1
			_:
				score *= 1.0 if absf(dy) < 50.0 else 0.7
		if score > best_score:
			best_score = score
			best = k
	return best
