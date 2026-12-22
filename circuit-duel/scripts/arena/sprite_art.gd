class_name SpriteArt
extends RefCounted
## 手繪角色（逐格動畫圖）。目前只有 Volt；其他角色仍由 FighterArt 用程式畫。
## 只影響外觀：判定框、招式時間、武器發射點都不變。
## 揮刀格數刻意讓「命中停頓」時刀已伸到前方。
## 圖集與格位由 tools/build_sprites.py 產生（VoltFrames）。

const K := 0.295                # 原圖像素 → 遊戲單位（之後再乘 Fighter.VIS）
const RUN_STEP := 15.5          # 每前進幾 px 換一格跑步（避免腳底打滑）
const IDLE_FPS := 9.0
const ARC_C := Vector2(4, -78)  # 揮刀殘光圓心（肩膀）
const ARC_R := 88.0
# 招式 → [前搖格, 判定格, 收招格]（VoltFrames.CLIPS.slash 的索引）+ 殘光起訖角
#   0-2 往後舉刀、3 下揮、4-5 前伸、6-9 收刀
const FWD := {"w": [1, 2, 3], "a": [4, 5], "r": [5, 5, 6, 7, 8], "a0": -2.6, "a1": 0.05}
const RISE := {"w": [9, 8, 7], "a": [6, 5], "r": [5, 5, 6, 7], "a0": 1.0, "a1": -0.15}
const STAB := {"w": [8], "a": [4, 5], "r": [5, 5, 6, 7, 8], "a0": 0.0, "a1": 0.0}
const SEQ := {
	"g1": FWD, "g2": RISE, "g3": STAB, "dash": STAB, "a1": FWD, "a2": RISE,
	"g4": {"w": [0, 1, 2, 3], "a": [4, 5], "r": [5, 5, 6, 7, 8], "a0": -2.9, "a1": 0.1},
	"a3": {"w": [0, 1, 2, 3], "a": [4, 5], "r": [5, 5, 6, 7], "a0": -2.9, "a1": 0.3},
	"up": {"w": [9, 8, 6], "a": [2], "r": [2, 2, 1, 0], "a0": 1.1, "a1": -2.0},
}

static var _tex: Texture2D


static func has(name: String) -> bool:
	return name == "Volt"


static func _pick(a: Array, k: float) -> int:
	return a[clampi(int(k * a.size()), 0, a.size() - 1)]


## 目前該畫哪一格（VoltFrames.FRAMES 的索引）。
static func frame(f: Fighter) -> int:
	var c := VoltFrames.CLIPS
	if f.ko or f.down_t > 0.0:
		return c.shoot[0]
	if f.down_pending or f.hitstun > 0.0:
		return c.hurt[0]
	if f.melee.busy():
		var m: Dictionary = Melee.MOVES[f.melee.id]
		var q: Dictionary = SEQ[f.melee.id]
		var t := f.melee.t
		if t < m.start:
			return c.slash[_pick(q.w, t / m.start)]
		if t < m.start + m.act:
			return c.slash[_pick(q.a, (t - m.start) / m.act)]
		return c.slash[_pick(q.r, (t - m.start - m.act) / m.rec)]
	if f.overdrive and f.overdrive.state != "idle":
		return c.slash[1 if f.overdrive.state == "warn" else 5]
	if f.held == "baton" and (f.windup > 0.0 or f.swing_t > 0.0):
		return c.slash[1 if f.windup > 0.0 else 5]
	if f.recoil > 0.0 or f.windup > 0.0 or f.tesla_t > 0.0:
		return c.shoot[0]
	if f.dash_t > 0.0:
		return c.run[3]
	if not f.is_on_floor():
		return c.run[9 if f.velocity.y < -120.0 else (10 if f.velocity.y < 220.0 else 11)]
	if absf(f.velocity.x) > 20.0 and not f.guarding:
		return c.run[int(f.run_phase * 22.0 / RUN_STEP) % c.run.size()]
	return c.idle[int(Time.get_ticks_msec() / 1000.0 * IDLE_FPS) % c.idle.size()]


## 畫一格。base = 角色變換（擠壓/旋轉/抬高），面向左時水平翻轉。
static func draw(ci: CanvasItem, idx: int, base: Transform2D, face: float, mod: Color) -> void:
	if _tex == null:
		_tex = load("res://assets/sprites/volt.png")
	var fr: Array = VoltFrames.FRAMES[idx]
	var r: Rect2 = fr[0]
	ci.draw_set_transform_matrix(base * Transform2D(Vector2(face, 0), Vector2(0, 1), Vector2.ZERO))
	ci.draw_texture_rect_region(_tex, Rect2(Vector2(fr[1]) * K, r.size * VoltFrames.PX * K), r, mod)
	ci.draw_set_transform_matrix(base)
