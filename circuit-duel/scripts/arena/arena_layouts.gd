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
		"bg": "#0d1a1f", "grid": "#15303a", "trace": "#1d4a52", "floor": "#102a20", "edge": "#d9a441",
		"platforms": [Rect2(200, 455, 250, 18), Rect2(830, 455, 250, 18), Rect2(515, 300, 250, 18)],
		"movers": [],
		"hazards": [],
	},
	"substation": {
		"name": "Substation",
		"bg": "#11131f", "grid": "#1b2033", "trace": "#2b3350", "floor": "#1c1f2b", "edge": "#ffce54",
		"platforms": [Rect2(130, 470, 230, 18), Rect2(920, 470, 230, 18), Rect2(330, 320, 190, 18), Rect2(760, 320, 190, 18)],
		"movers": [],
		"hazards": [
			{"rect": Rect2(605, 190, 70, 430), "idle": 4.5, "warn": 1.1, "on": 1.3, "dmg": 9, "tick": 0.35},
		],
	},
	"datacenter": {
		"name": "Data Center",
		"bg": "#0b1220", "grid": "#132036", "trace": "#1c3a5e", "floor": "#0f1a2c", "edge": "#5d9cec",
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


## 各場地的背景裝飾（畫在 Arena 的 _draw 裡，座標同世界座標）。
static func draw_backdrop(ci: CanvasItem, id: String, L: Dictionary, t: float) -> void:
	var W := 1280.0
	ci.draw_rect(Rect2(-1000, -1000, W + 2000, 2720), Color(L.bg))
	for x in range(0, int(W) + 1, 40):
		for y in range(0, int(FLOOR_Y), 40):
			ci.draw_rect(Rect2(x - 1, y - 1, 2, 2), Color(L.grid))
	var trace := Color(L.trace)
	match id:
		"substation":
			# 遠景輸電鐵塔 + 變壓器 + 高壓警告標誌
			for px in [120.0, 1160.0]:
				var top := Vector2(px, 90)
				ci.draw_polyline(PackedVector2Array([Vector2(px - 60, FLOOR_Y), top, Vector2(px + 60, FLOOR_Y)]), trace, 4.0, true)
				for k in 4:
					var y := 180.0 + k * 100.0
					var hw := 15.0 + (y - 90.0) * 0.11
					ci.draw_line(Vector2(px - hw, y), Vector2(px + hw, y), trace, 3.0)
				ci.draw_line(Vector2(px - 50, 130), Vector2(px + 50, 130), trace, 4.0)
			ci.draw_line(Vector2(170, 130), Vector2(1110, 130), Color(trace, 0.7), 2.0)
			for bx in [240.0, 960.0]:
				ci.draw_rect(Rect2(bx, 520, 80, 100), trace)
				for k in 4:
					ci.draw_rect(Rect2(bx + 6 + k * 18, 500, 10, 20), trace)
			for sx in [420.0, 860.0]:
				var c := Vector2(sx, 200)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -26), c + Vector2(26, 20), c + Vector2(-26, 20)]), Color("#3a3420"))
				ci.draw_polyline(PackedVector2Array([c + Vector2(4, -10), c + Vector2(-5, 4), c + Vector2(5, 4), c + Vector2(-4, 16)]), Color("#ffce54"), 2.5)
		"datacenter":
			# 機櫃 + 閃爍的狀態燈
			for i in 8:
				var x := 40.0 + i * 155.0
				ci.draw_rect(Rect2(x, 140, 110, 480), Color("#0f1a2e"))
				ci.draw_rect(Rect2(x, 140, 110, 480), trace, false, 2.0)
				for r in 14:
					var y := 156.0 + r * 32.0
					ci.draw_rect(Rect2(x + 10, y, 90, 20), Color("#13233d"))
					var on := int(t * 3.0 + i * 1.7 + r * 0.9) % 4 != 0
					ci.draw_circle(Vector2(x + 88, y + 10), 2.5, Color("#7dffb0") if on else Color("#24405a"))
					if (r + i) % 5 == 0:
						ci.draw_circle(Vector2(x + 78, y + 10), 2.5, Color("#ffb547") if int(t * 5.0 + r) % 2 == 0 else Color("#24405a"))
		_:
			# PCB 走線 + 示波器正弦
			var traces := [[Vector2(0, 120), Vector2(180, 120), Vector2(240, 180), Vector2(420, 180)],
				[Vector2(W, 90), Vector2(1080, 90), Vector2(1020, 150), Vector2(860, 150)],
				[Vector2(80, 560), Vector2(80, 380), Vector2(140, 320)], [Vector2(1200, 560), Vector2(1200, 360), Vector2(1140, 300)]]
			for tr in traces:
				ci.draw_polyline(PackedVector2Array(tr), trace, 4.0, true)
				ci.draw_circle(tr[-1], 7, trace)
			var wave := PackedVector2Array()
			for i in 65:
				wave.append(Vector2(340.0 + i * 9.0, 150 + sin(i * 0.35 + t * 2.5) * 18.0))
			ci.draw_polyline(wave, Color("#2a6b4f"), 2.0, true)
	# 地板
	ci.draw_rect(Rect2(-1000, FLOOR_Y, W + 2000, 400), Color(L.floor))
	ci.draw_rect(Rect2(-1000, FLOOR_Y, W + 2000, 6), Color(L.edge))
	for x in range(20, int(W), 80):
		ci.draw_rect(Rect2(x, FLOOR_Y + 20, 40, 10), Color(L.floor).lightened(0.08))


static func draw_platform(ci: CanvasItem, r: Rect2, L: Dictionary, moving: bool) -> void:
	ci.draw_rect(r, Color("#1f2b4a") if not moving else Color("#22385e"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color(L.edge))
	for x in range(int(r.position.x) + 12, int(r.end.x) - 6, 22):
		ci.draw_line(Vector2(x, r.end.y), Vector2(x, r.end.y + 10), Color("#8a8f9e"), 3.0)
	if moving:
		# 移動平台下方的導軌燈
		ci.draw_circle(r.get_center() + Vector2(0, 16), 4, Color("#7dfcff"))
