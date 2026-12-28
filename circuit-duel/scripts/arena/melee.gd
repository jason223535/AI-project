class_name Melee
extends RefCounted
## 近身連段：不需要電路、不耗能量，命中反而回能量 → 近戰攢能量，再接武器技能。
##   地面：攻擊 x4（最後一段破防 + 擊倒）
##   下 + 攻擊：挑飛（命中後可跳躍追擊）
##   空中：攻擊 x3（最後一段把對手砸到地上）
##   衝刺中攻擊：突進斬，命中可接地面第 2 段
## 命中後可用 跳躍 / 衝刺 / 武器 取消收招；揮空則要承受完整收招硬直。
##
## start/act/rec = 前搖/判定/收招（秒）；box = 判定框（寬,高）；kb = 擊退（x 朝攻擊方向）
## a0→a1 = 光刃揮動角度（面向右、y 向下）；float = 命中時攻擊者的滯空速度

const MOVES := {
	"g1": {"dmg": 4.0, "start": 0.06, "act": 0.07, "rec": 0.15, "box": Vector2(88, 80), "kb": Vector2(70, 0), "stun": 0.36, "lunge": 230.0, "a0": -2.1, "a1": 0.6, "next": "g2"},
	"g2": {"dmg": 4.0, "start": 0.06, "act": 0.07, "rec": 0.16, "box": Vector2(90, 80), "kb": Vector2(80, 0), "stun": 0.38, "lunge": 260.0, "a0": 0.9, "a1": -1.4, "next": "g3"},
	"g3": {"dmg": 5.0, "start": 0.08, "act": 0.07, "rec": 0.20, "box": Vector2(98, 80), "kb": Vector2(90, 0), "stun": 0.44, "lunge": 330.0, "a0": -0.35, "a1": 0.1, "next": "g4"},
	"g4": {"dmg": 8.0, "start": 0.13, "act": 0.08, "rec": 0.32, "box": Vector2(112, 100), "kb": Vector2(520, -400), "stun": 0.5, "lunge": 420.0, "a0": -2.7, "a1": 1.0, "next": "", "down": true, "crush": true, "big": true},
	"up": {"dmg": 6.0, "start": 0.09, "act": 0.09, "rec": 0.34, "box": Vector2(86, 130), "kb": Vector2(60, -820), "stun": 0.7, "lunge": 180.0, "a0": 1.3, "a1": -2.0, "next": "", "down": true, "big": true},
	"a1": {"dmg": 4.0, "start": 0.05, "act": 0.08, "rec": 0.13, "box": Vector2(92, 120), "kb": Vector2(60, -300), "stun": 0.45, "float": -270.0, "a0": -1.9, "a1": 0.7, "next": "a2", "down": true},
	"a2": {"dmg": 4.0, "start": 0.05, "act": 0.08, "rec": 0.14, "box": Vector2(92, 120), "kb": Vector2(60, -300), "stun": 0.45, "float": -270.0, "a0": 0.9, "a1": -1.5, "next": "a3", "down": true},
	"a3": {"dmg": 8.0, "start": 0.09, "act": 0.10, "rec": 0.22, "box": Vector2(100, 140), "kb": Vector2(260, 950), "stun": 0.5, "float": -180.0, "a0": -2.6, "a1": 1.3, "next": "", "down": true, "big": true},
	"dash": {"dmg": 6.0, "start": 0.04, "act": 0.14, "rec": 0.20, "box": Vector2(100, 80), "kb": Vector2(120, 0), "stun": 0.45, "lunge": 720.0, "a0": -0.2, "a1": 0.0, "next": "g2"},
}
const GRACE := 0.28         # 收招後這段時間內再按仍接下一段
const EN_GAIN := 0.5        # 每次命中回能量
const COMBO_CAP := 12       # 連段到這個數字強制擊倒（防無限連）
const HELP := 150.0         # 起手時對手在這個距離內 → 自動轉向他

static var stats := {}      # 平衡模擬用：{id: {use, hit}}

var f: Fighter
var id := ""                # 目前招式；空字串 = 沒在出招
var last := ""              # 上一招（接段用）
var t := 0.0
var hit := false            # 這一招已命中
var grace := 0.0
var landed := 0             # 累計命中數（訓練場判定用）
var _tried := false         # 炫目判定只擲一次
var _air_used := false      # 這次滯空已打完空中三連


func _init(owner_f: Fighter) -> void:
	f = owner_f


func busy() -> bool:
	return id != ""


## 命中後、或收招快結束：可以用其他動作取消。
func can_cancel() -> bool:
	return id == "" or (hit and t >= MOVES[id].start)


func cancel() -> void:
	if id != "":
		last = ""
	id = ""
	grace = 0.0


func on_land() -> void:
	_air_used = false
	if id.begins_with("a"):
		id = ""


## 對手 AI 用：前搖中。
func winding() -> bool:
	return id != "" and t < MOVES[id].start


## 揮動進度 0..1（繪圖用）。
func swing_k() -> float:
	var m: Dictionary = MOVES[id]
	return clampf((t - m.start * 0.6) / (m.act + m.start * 0.4), 0.0, 1.0)


## 嘗試出招（或接下一段）。回傳 true = 輸入已用掉。
func press(down: bool, dashing: bool, on_floor: bool) -> bool:
	var nid := ""
	var chain: String = MOVES[last].next if last != "" and grace > 0.0 else ""
	if id != "":
		var m: Dictionary = MOVES[id]
		if t < m.start + m.act:
			return false          # 還在揮：留在緩衝，揮完自動接
		chain = m.next
		if chain == "" and not (id == "up" and hit and not on_floor):
			return false          # 終結技不能再接，等收招
	if dashing:
		nid = "dash"
	elif not on_floor:
		if _air_used:
			return false
		nid = chain if chain.begins_with("a") else "a1"
	elif down and id != "up" and last != "up":
		nid = "up"
	else:
		nid = chain if chain.begins_with("g") else "g1"
	_start(nid)
	return true


func _start(nid: String) -> void:
	id = nid
	last = nid
	t = 0.0
	hit = false
	_tried = false
	grace = 0.0
	if nid == "a3":
		_air_used = true
	var o := f.opponent
	if nid != "dash" and o and not o.ko:
		var dx := o.position.x - f.position.x
		if absf(dx) < HELP and absf(dx) > 4.0:
			f.facing = 1 if dx > 0.0 else -1
	var m: Dictionary = MOVES[nid]
	if m.has("lunge"):
		f.velocity.x = f.facing * float(m.lunge)
	_stat(nid, "use")
	Sfx.play("jump", 0.75 if m.get("big", false) else 1.9, -9.0)


func tick(delta: float) -> void:
	if id == "":
		grace = maxf(0.0, grace - delta)
		if grace <= 0.0:
			last = ""
		return
	var m: Dictionary = MOVES[id]
	t += delta
	if t >= m.start and t <= m.start + m.act + delta and not hit:
		_try_hit(m)
	if t >= m.start + m.act + m.rec:
		id = ""
		grace = GRACE


func hit_rect() -> Rect2:
	var b: Vector2 = MOVES[id].box
	var back := 22.0     # 往身後延伸一點：貼身重疊時也打得到
	var y0 := f.position.y - b.y - (18.0 if id == "up" else 0.0) + (24.0 if id.begins_with("a") else 0.0)
	return Rect2(f.position.x - (back if f.facing > 0 else b.x), y0, b.x + back, b.y)


func _try_hit(m: Dictionary) -> void:
	var targets: Array = []
	for o: Fighter in f.foes():
		if hit_rect().intersects(o.hurtbox()):
			targets.append(o)
	if targets.is_empty():
		return
	if f.dazzle > 0.0:
		if _tried:
			return
		_tried = true
		if f._rng.randf() < Fighter.DAZZLE_FIZZLE:
			return
	var tags := {"crush": true} if m.get("crush", false) else {}
	for o: Fighter in targets:      # 範圍內的敵人全部打到
		if o.dodges():
			continue
		if not hit:
			hit = true
			landed += 1
			_stat(id, "hit")
		var was_guard := o.guarding
		o.take_hit({"damage": m.dmg * f.melee_mult, "emitter": "melee", "tags": tags, "kb": m.kb, "stun": m.stun,
			"down": m.get("down", false), "big": m.get("big", false)}, float(f.facing), f)
		if was_guard:
			f.velocity.x = -f.facing * 240.0     # 被擋住：自己被彈開
		else:
			f.energy = minf(Fighter.MAX_ENERGY, f.energy + EN_GAIN)
	if hit and m.has("float"):
		f.velocity.y = float(m.float)


static func _stat(k: String, what: String) -> void:
	if not stats.has(k):
		stats[k] = {"use": 0, "hit": 0}
	stats[k][what] += 1


## 光刃 + 揮動殘光（座標 = Fighter 本地、已套用擠壓縮放）。
## art = 手繪角色的殘光設定 {a0, a1, length}：光刃已畫在圖上，只畫殘光。
func draw(hand: Vector2, art: Dictionary = {}) -> void:
	var m: Dictionary = MOVES[id].merged(art, true)
	var face := float(f.facing)
	var k := swing_k()
	var big: bool = m.get("big", false)
	var length: float = m.get("length", 66.0 if big else 54.0) * (1.08 if big and not art.is_empty() else 1.0)
	var ease_k := 1.0 - pow(1.0 - k, 3.0)
	var a := lerpf(m.a0, m.a1, ease_k)
	var over := clampf((t - m.start - m.act) / m.rec, 0.0, 1.0)
	var col := f.color.lerp(Color.WHITE, 0.25)
	var tip := hand + Vector2(cos(a) * face, sin(a)) * length
	# 扇形殘光：由起始角掃到目前角度
	if k > 0.0 and over < 0.7 and absf(m.a1 - m.a0) > 0.6:
		var fade := 1.0 - over / 0.7
		# 月牙形：外緣亮、內緣與尾端漸淡（逐頂點上色，平滑無接縫）
		var outer := PackedVector2Array()
		for i in 17:
			var aa := lerpf(lerpf(m.a0, a, 0.15), a, i / 16.0)
			outer.append(hand + Vector2(cos(aa) * face, sin(aa)) * length * 1.12)
		for i in 16:
			var k0 := i / 16.0
			var k1 := (i + 1) / 16.0
			var in0 := hand.lerp(outer[i], 1.0 - 0.5 * k0)
			var in1 := hand.lerp(outer[i + 1], 1.0 - 0.5 * k1)
			f.draw_polygon(PackedVector2Array([outer[i], outer[i + 1], in1]), PackedColorArray([Color(col, 0.75 * fade * k0), Color(col, 0.75 * fade * k1), Color(col, 0.0)]))
			if i > 0:
				f.draw_polygon(PackedVector2Array([outer[i], in1, in0]), PackedColorArray([Color(col, 0.75 * fade * k0), Color(col, 0.0), Color(col, 0.0)]))
		Neon.polyline(f, outer, Color(col, fade), 3.5 if big else 2.5, 1.2)
	elif k > 0.0 and over < 0.5:
		for i in 3:      # 突刺：平行速度線
			var y := (i - 1) * 11.0
			Neon.line(f, hand + Vector2(-face * 30.0, y), hand + Vector2(face * (length + 16.0 - absf(y)), y * 0.4), Color(col, 0.7 * (1.0 - over * 2.0)), 2.0, 1.0)
	if art.is_empty():
		Neon.line(f, hand, tip, Color.WHITE.lerp(col, 0.4), 6.0 if big else 4.5, 1.4)
