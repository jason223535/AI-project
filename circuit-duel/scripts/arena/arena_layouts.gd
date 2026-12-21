class_name ArenaLayouts
extends RefCounted
## 場地資料：平台、移動平台、危險區（高壓電弧柱）與背景主題。
## 世界座標 1280×720，地板 y = 620。
##
## movers:  {rect, axis, dist, period}       → AnimatableBody2D，角色站上去會被載著走
## hazards: {rect, idle, warn, on, dmg, tick} → 週期：待機 → 預警閃爍 → 放電（在範圍內每 tick 受傷）

const FLOOR_Y := 620.0

const LAYOUTS := {
	"lab": {
		"name": "PCB Lab",
		"bg": "#0d1a1f", "grid": "#15303a", "trace": "#1d6b62", "floor": "#06120f", "edge": "#ffc94a",
		"sky_top": "#03080b", "sky_bottom": "#0b2b2a", "neon": "#2de2c4",
		"platforms": [Rect2(200, 455, 250, 18), Rect2(830, 455, 250, 18), Rect2(515, 300, 250, 18)],
		"movers": [],
		"hazards": [],
	},
	"substation": {
		"name": "Substation",
		"bg": "#11131f", "grid": "#1b2033", "trace": "#6a2d63", "floor": "#0d0710", "edge": "#ffce54",
		"sky_top": "#05040c", "sky_bottom": "#2c0d26", "neon": "#ff4f9a",
		"platforms": [Rect2(130, 470, 230, 18), Rect2(920, 470, 230, 18), Rect2(330, 320, 190, 18), Rect2(760, 320, 190, 18)],
		"movers": [],
		"hazards": [
			{"rect": Rect2(605, 190, 70, 430), "idle": 4.5, "warn": 1.1, "on": 1.3, "dmg": 9, "tick": 0.35},
		],
	},
	"datacenter": {
		"name": "Data Center",
		"bg": "#0b1220", "grid": "#132036", "trace": "#24508a", "floor": "#050a16", "edge": "#5db4ff",
		"sky_top": "#02040b", "sky_bottom": "#0b1d40", "neon": "#4aa8ff",
		"platforms": [Rect2(110, 430, 210, 18), Rect2(960, 430, 210, 18)],
		"movers": [
			{"rect": Rect2(540, 290, 200, 18), "axis": Vector2(1, 0), "dist": 240.0, "period": 6.0},
			{"rect": Rect2(570, 500, 140, 18), "axis": Vector2(0, 1), "dist": 70.0, "period": 3.6},
		],
		"hazards": [],
	},
}


static func get_layout(id: String) -> Dictionary:
	return LAYOUTS.get(id, LAYOUTS["lab"])


## 遠景（Backdrop 節點畫，有視差）：天空漸層、場地主題的霓虹線條、沿線流動的光點、漂浮微粒。
## 背景分兩層：
## - draw_backdrop_static：不隨時間變的部分（天空、點陣、鐵塔、機櫃外框…），只畫一次並烘焙成貼圖。
## - draw_backdrop_dynamic：每幀重畫的少量動畫（流動光點、閃爍燈、示波器、微粒）。
const BAKE_RECT := Rect2(-400, -300, 2080, 980)   # 烘焙範圍（背景本地座標）


## x0..x1：只畫這段水平範圍（預設整片）；烘焙貼圖已蓋住中間時只補左右邊緣，避免重複填色。
static func draw_sky(ci: CanvasItem, L: Dictionary, x0: float = -1400.0, x1: float = 2680.0) -> void:
	var neon := Color(L.neon)
	var w := x1 - x0
	Neon.vgradient(ci, Rect2(x0, -1200, w, 1200 + 200), Color(L.sky_top), Color(L.sky_top))
	Neon.vgradient(ci, Rect2(x0, 0, w, FLOOR_Y + 60), Color(L.sky_top), Color(L.sky_bottom))
	# 地平線光帶
	Neon.vgradient(ci, Rect2(x0, FLOOR_Y - 160, w, 160), Color(neon, 0.0), Color(neon, 0.13))


static func _wire() -> PackedVector2Array:
	var wire := PackedVector2Array()
	for i in 41:
		var x := lerpf(175.0, 1105.0, i / 40.0)
		wire.append(Vector2(x, 130.0 + sin(i / 40.0 * PI) * 46.0))
	return wire


const LAB_TRACES := [[Vector2(-200, 120), Vector2(180, 120), Vector2(240, 180), Vector2(420, 180)],
	[Vector2(1480, 90), Vector2(1080, 90), Vector2(1020, 150), Vector2(860, 150)],
	[Vector2(80, 600), Vector2(80, 380), Vector2(140, 320)], [Vector2(1200, 600), Vector2(1200, 360), Vector2(1140, 300)],
	[Vector2(-200, 260), Vector2(40, 260), Vector2(80, 220)], [Vector2(1480, 250), Vector2(1240, 250), Vector2(1200, 210)]]
const DC_BUS := [Vector2(-200, 110), Vector2(1480, 110)]


static func draw_backdrop_static(ci: CanvasItem, id: String, L: Dictionary) -> void:
	var W := 1280.0
	var neon := Color(L.neon)
	var trace := Color(L.trace)
	draw_sky(ci, L)
	# 背景點陣
	for x in range(-200, int(W) + 201, 48):
		for y in range(24, int(FLOOR_Y) - 40, 48):
			ci.draw_rect(Rect2(x - 1, y - 1, 2, 2), Color(neon, 0.07))
	match id:
		"substation":
			# 輸電鐵塔 + 高壓線 + 變壓器 + 警告標誌
			for px in [120.0, 1160.0]:
				var top := Vector2(px, 90)
				Neon.polyline(ci, PackedVector2Array([Vector2(px - 70, FLOOR_Y), top, Vector2(px + 70, FLOOR_Y)]), Color(trace, 0.9), 3.0, 0.8)
				for k in 4:
					var y := 180.0 + k * 100.0
					var hw := 15.0 + (y - 90.0) * 0.12
					Neon.line(ci, Vector2(px - hw, y), Vector2(px + hw, y), Color(trace, 0.8), 2.0, 0.6)
				Neon.line(ci, Vector2(px - 55, 130), Vector2(px + 55, 130), trace, 3.0, 0.8)
			Neon.polyline(ci, _wire(), Color(neon, 0.55), 2.0, 0.8)
			for bx in [240.0, 960.0]:
				ci.draw_rect(Rect2(bx, 520, 80, 100), Color(L.sky_top))
				Neon.rect(ci, Rect2(bx, 520, 80, 100), Color(trace, 0.9), 2.0, 0.7)
				for k in 4:
					Neon.rect(ci, Rect2(bx + 6 + k * 18, 500, 10, 20), Color(trace, 0.8), 1.5, 0.5)
			for sx in [420.0, 860.0]:
				var c := Vector2(sx, 210)
				var tri := PackedVector2Array([c + Vector2(0, -28), c + Vector2(28, 22), c + Vector2(-28, 22), c + Vector2(0, -28)])
				Neon.polyline(ci, tri, Color("#ffce54", 0.75), 2.5, 0.8)
				Neon.polyline(ci, PackedVector2Array([c + Vector2(4, -10), c + Vector2(-5, 4), c + Vector2(5, 4), c + Vector2(-4, 16)]), Color("#ffce54"), 2.0)
		"datacenter":
			# 機櫃：深色本體 + 霓虹外框 + 抽屜格
			for i in 8:
				var x := 40.0 + i * 155.0
				ci.draw_rect(Rect2(x, 140, 110, 480), Color(L.sky_top, 0.9))
				Neon.rect(ci, Rect2(x, 140, 110, 480), Color(trace, 0.45), 1.5, 0.25)
				for r in 14:
					ci.draw_rect(Rect2(x + 10, 156.0 + r * 32.0, 90, 20), Color(trace, 0.1))
			Neon.polyline(ci, PackedVector2Array(DC_BUS), Color(neon, 0.5), 2.0)
		_:
			# PCB 走線
			for tr in LAB_TRACES:
				Neon.polyline(ci, PackedVector2Array(tr), Color(trace, 0.95), 3.0, 0.8)
				Neon.orb(ci, tr[-1], 5.0, Color(trace).lightened(0.3), 0.6)


static func draw_backdrop_dynamic(ci: CanvasItem, id: String, L: Dictionary, t: float) -> void:
	var W := 1280.0
	var neon := Color(L.neon)
	match id:
		"substation":
			var wire := _wire()
			_pulse(ci, wire, t * 0.35, neon)
			_pulse(ci, wire, t * 0.35 + 0.5, neon)
		"datacenter":
			# 閃爍狀態燈
			for i in 8:
				var x := 40.0 + i * 155.0
				for r in 14:
					var y := 156.0 + r * 32.0
					if int(t * 3.0 + i * 1.7 + r * 0.9) % 4 != 0:
						Neon.orb(ci, Vector2(x + 88, y + 10), 2.2, Color("#7dffb0"), 0.6)
					if (r + i) % 5 == 0 and int(t * 5.0 + r) % 2 == 0:
						Neon.orb(ci, Vector2(x + 78, y + 10), 2.2, Color("#ffb547"), 0.6)
			var bus := PackedVector2Array(DC_BUS)
			for k in 3:
				_pulse(ci, bus, t * 0.25 + k / 3.0, neon)
		_:
			var k := 0
			for tr in LAB_TRACES:
				_pulse(ci, PackedVector2Array(tr), t * 0.3 + k * 0.37, neon)
				k += 1
			# 示波器正弦
			var wave := PackedVector2Array()
			for i in 65:
				wave.append(Vector2(340.0 + i * 9.0, 150 + sin(i * 0.35 + t * 2.5) * 18.0))
			Neon.polyline(ci, wave, Color(neon, 0.6), 2.0, 0.9)
	# 漂浮微粒（緩慢上升）：貼圖光點
	var tex := Neon.glow_tex()
	for i in 36:
		var sx := fmod(i * 137.0 + t * (6.0 + i % 5 * 3.0), W + 400.0) - 200.0
		var sy := FLOOR_Y - fmod(i * 91.0 + t * (10.0 + i % 3 * 6.0), FLOOR_Y)
		var a := 0.15 + 0.15 * sin(t * 2.0 + i)
		var r := 3.0 + i % 3 * 1.2
		ci.draw_texture_rect(tex, Rect2(sx - r, sy - r, r * 2.0, r * 2.0), false, Color(neon, a * 1.6))


## 沿折線移動的光點（u = 0..1 循環）。
static func _pulse(ci: CanvasItem, pts: PackedVector2Array, u: float, col: Color) -> void:
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var d := fposmod(u, 1.0) * total
	for i in pts.size() - 1:
		var seg := pts[i].distance_to(pts[i + 1])
		if d <= seg:
			var p := pts[i].lerp(pts[i + 1], d / maxf(seg, 0.001))
			Neon.orb(ci, p, 3.0, col, 1.0)
			return
		d -= seg


## 地板（不做視差，畫在 Arena 上）：深色底 + 霓虹邊線 + 合成波風透視格線。
static func draw_floor(ci: CanvasItem, L: Dictionary, t: float) -> void:
	var W := 1280.0
	var neon := Color(L.neon)
	ci.draw_rect(Rect2(-1400, FLOOR_Y, W + 2800, 600), Color(L.floor))
	var vp := Vector2(W / 2.0, FLOOR_Y - 260.0)    # 消失點
	for x in range(-1400, int(W) + 1401, 90):
		var a := Vector2(x, FLOOR_Y)
		var b := a + (a - vp) * 1.6
		ci.draw_line(a, b, Color(neon, 0.13), 1.5)
	for k in 9:
		var y := FLOOR_Y + 6.0 + pow(k + fmod(t * 0.6, 1.0), 2.0) * 4.5
		ci.draw_line(Vector2(-1400, y), Vector2(W + 1400, y), Color(neon, 0.16 * (1.0 - k / 9.0)), 1.5)
	Neon.vgradient(ci, Rect2(-1400, FLOOR_Y, W + 2800, 40), Color(neon, 0.18), Color(neon, 0.0))
	Neon.line(ci, Vector2(-1400, FLOOR_Y), Vector2(W + 1400, FLOOR_Y), Color(L.edge), 3.0, 1.2)


static func draw_platform(ci: CanvasItem, r: Rect2, L: Dictionary, moving: bool) -> void:
	var edge := Color(L.edge) if not moving else Color(L.neon)
	# 下方光暈 + 半透明本體 + 發光上緣 + 端點燈
	Neon.vgradient(ci, Rect2(r.position.x + 6, r.end.y, r.size.x - 12, 46), Color(edge, 0.16), Color(edge, 0.0))
	ci.draw_rect(r, Color(Color(L.sky_top).lightened(0.06), 0.92))
	ci.draw_rect(Rect2(r.position.x, r.position.y + 4, r.size.x, r.size.y - 4), Color(edge, 0.08))
	Neon.line(ci, r.position, Vector2(r.end.x, r.position.y), edge, 3.0, 1.0)
	ci.draw_line(Vector2(r.position.x, r.end.y), r.end, Color(edge, 0.35), 1.0)
	for x in range(int(r.position.x) + 16, int(r.end.x) - 8, 26):
		ci.draw_rect(Rect2(x, r.position.y + 8, 10, 3), Color(edge, 0.3))
	Neon.orb(ci, Vector2(r.position.x + 4, r.position.y + 2), 2.5, edge, 0.7)
	Neon.orb(ci, Vector2(r.end.x - 4, r.position.y + 2), 2.5, edge, 0.7)
	if moving:
		Neon.orb(ci, r.get_center() + Vector2(0, 18), 3.5, Color("#7dfcff"), 1.0)
