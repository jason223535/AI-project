class_name Overdrive
extends Node2D
## 過載必殺（OVERDRIVE）：必殺量表滿 → 按必殺鍵。
## 流程：發動演出（全場停頓 + 鏡頭推近 + 大字）→ 預警（瞄準線，可跳躍閃避）→ 全螢幕寬的巨大電弧光束。
## 被防禦只減 25%（破防），所以對策是「跳過去」而不是蹲著擋。

const DMG := 34.0
const FREEZE := 0.42        # 發動演出：全場停頓
const WARN := 0.32          # 預警：瞄準線（AI/玩家可跳躍閃避）
const ACTIVE := 0.26
const BEAM_H := 100.0
const COLOR := Color("#ffd23f")

var f: Fighter
var arena: Node
var state := "idle"         # idle → warn → active → idle
var t := 0.0
var uses := 0
var _dir := 1.0
var _y := 0.0
var _hit := false
var _hit_list: Array = []   # 這一發已經打到的人
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
static var stats := {}      # 平衡模擬用：{side: {use, hit}}，side = "P1" / "CPU"


func setup(owner_f: Fighter, arena_node: Node) -> void:
	f = owner_f
	arena = arena_node
	z_index = 6
	material = Neon.additive()


func can_start() -> bool:
	return state == "idle" and not f.ko and f.hitstun <= 0.0 and f.windup <= 0.0 \
		and f.charge >= Fighter.CHARGE_MAX and not arena.locked and not arena.over


func activate() -> void:
	f.charge = 0.0
	uses += 1
	_stat("use")
	var o := f.opponent
	_dir = signf(o.position.x - f.position.x) if o and o.position.x != f.position.x else float(f.facing)
	f.facing = int(_dir)
	state = "warn"
	t = WARN
	_hit = false
	_hit_list.clear()
	# 發動演出
	arena.hitstop(FREEZE)
	arena.punch(0.14, f.position + Vector2(0, -50))
	arena.flash_screen(Color(0.02, 0.02, 0.06), 0.55)
	arena.effects.popup(f.position + Vector2(0, -150), "OVERDRIVE!", COLOR, 46)
	arena.effects.ring(f.position + Vector2(0, -48), COLOR, 150.0)
	arena.effects.burst(f.position + Vector2(0, -48), COLOR, 24, 380.0)
	Sfx.play("zap_heavy", 0.55, 0.0, 0.0)
	Sfx.play("crackle", 1.3, -2.0, 0.0)


func _stat(k: String) -> void:
	var side := "P1" if f.tag == "P1" else "CPU"
	if not stats.has(side):
		stats[side] = {"use": 0, "hit": 0}
	stats[side][k] += 1


## 出招中接管輸入：站定不動。
func override(c: FighterController) -> void:
	if state == "idle":
		return
	c.move_x = 0.0
	c.jump = false
	c.drop = false
	c.fire = [false, false]
	c.guard = false
	c.special = false


func beam_rect() -> Rect2:
	var x0 := f.position.x + _dir * 24.0
	var len := 2400.0
	return Rect2(x0 if _dir > 0.0 else x0 - len, _y - BEAM_H * 0.5, len, BEAM_H)


## AI 閃避用：預警中且光束會打到我 → 在最後一刻跳。
func danger(me: Fighter) -> bool:
	return state == "warn" and t < 0.22 and me.hurtbox().grow(8.0).intersects(beam_rect())


func _physics_process(delta: float) -> void:
	_clock += delta
	queue_redraw()
	if state == "idle" or arena.frozen > 0.0:
		return
	if f.ko:
		state = "idle"
		return
	_y = f.position.y - 46.0
	t -= delta
	match state:
		"warn":
			if t <= 0.0:
				state = "active"
				t = ACTIVE
				arena.shake(18.0)
				arena.flash_screen(Color.WHITE, 0.35)
				arena.punch(0.06, f.position + Vector2(_dir * 300.0, -50))
				Sfx.play("zap_heavy", 0.7, 2.0, 0.0)
				Sfx.play("hit_heavy", 0.6, 0.0, 0.0)
		"active":
			for o: Fighter in f.foes():      # 光束貫穿：路徑上的敵人全中，每人一次
				if o in _hit_list or not o.hurtbox().intersects(beam_rect()):
					continue
				_hit_list.append(o)
				if not _hit:
					_hit = true
					_stat("hit")
				o.take_hit({"damage": DMG, "emitter": "super", "tags": {"crush": true}}, _dir, f)
			if t <= 0.0:
				state = "idle"


func _draw() -> void:
	if state == "idle":
		return
	var r := beam_rect()
	var blink := 0.5 + 0.5 * sin(_clock * 40.0)
	var src := Vector2(f.position.x + _dir * 24.0, _y)
	if state == "warn":
		# 蓄能球 + 瞄準線（越接近發射越亮）
		var k := 1.0 - t / WARN
		Neon.orb(self, src, 8.0 + 10.0 * k, COLOR, 1.4)
		Neon.line(self, src, src + Vector2(_dir * 2400.0, 0), Color(COLOR, 0.25 + 0.5 * k * blink), 2.0 + 4.0 * k, 0.8)
		draw_rect(r, Color(COLOR, 0.05 + 0.08 * k))
		return
	# 光束：外暈 → 本體 → 白芯 + 鋸齒電弧
	var k := t / ACTIVE
	var h := BEAM_H * (0.6 + 0.4 * k)
	draw_rect(Rect2(r.position.x, _y - h * 0.9, r.size.x, h * 1.8), Color(COLOR, 0.12 * k))
	draw_rect(Rect2(r.position.x, _y - h * 0.5, r.size.x, h), Color(COLOR, 0.55 * k))
	draw_rect(Rect2(r.position.x, _y - h * 0.18, r.size.x, h * 0.36), Color(1, 1, 1, 0.9 * k))
	for i in 3:
		var pts := Neon.bolt_points(src, src + Vector2(_dir * 1500.0, 0), 22, h * 0.45, _rng)
		Neon.polyline(self, pts, Color(1, 0.95, 0.7, k), 2.5, 1.0)
	Neon.orb(self, src, 22.0 * k + 6.0, Color.WHITE, 1.5)
