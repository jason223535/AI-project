class_name Neon
extends RefCounted
## 霓虹發光繪圖：同一筆畫疊多層（外暈 → 內暈 → 本色 → 白芯）。
## GL Compatibility 渲染器的 2D 沒有可用的 Bloom（實測幾乎看不出來），所以自己畫光暈；
## 桌機與網頁版外觀一致。

static var _add_mat: CanvasItemMaterial


## 加法混色材質：在深色背景上疊越多越亮，適合電弧/火花/光暈。
static func additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	ci.draw_line(a, b, Color(col, col.a * 0.07 * glow), w * 6.0, true)
	ci.draw_line(a, b, Color(col, col.a * 0.2 * glow), w * 2.8, true)
	ci.draw_line(a, b, col, w, true)
	ci.draw_line(a, b, Color(1, 1, 1, col.a * 0.65), maxf(1.0, w * 0.35), true)


static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	if pts.size() < 2:
		return
	ci.draw_polyline(pts, Color(col, col.a * 0.07 * glow), w * 6.0, true)
	ci.draw_polyline(pts, Color(col, col.a * 0.2 * glow), w * 2.8, true)
	ci.draw_polyline(pts, col, w, true)
	ci.draw_polyline(pts, Color(1, 1, 1, col.a * 0.65), maxf(1.0, w * 0.35), true)


static func rect(ci: CanvasItem, r: Rect2, col: Color, w: float = 2.0, glow: float = 1.0) -> void:
	polyline(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), col, w, glow)


static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	var n := maxi(12, int(absf(a1 - a0) * r / 8.0))
	ci.draw_arc(c, r, a0, a1, n, Color(col, col.a * 0.08 * glow), w * 5.0, true)
	ci.draw_arc(c, r, a0, a1, n, Color(col, col.a * 0.22 * glow), w * 2.5, true)
	ci.draw_arc(c, r, a0, a1, n, col, w, true)
	ci.draw_arc(c, r, a0, a1, n, Color(1, 1, 1, col.a * 0.6), maxf(1.0, w * 0.35), true)


## 發光圓球（電弧頭、能量核心）。
static func orb(ci: CanvasItem, c: Vector2, r: float, col: Color, glow: float = 1.0) -> void:
	halo(ci, c, r * 3.0, col, 0.35 * glow)
	ci.draw_circle(c, r, col)
	ci.draw_circle(c, r * 0.55, Color(1, 1, 1, col.a * 0.9))


## 柔和光暈：同心圓透明度遞減（近似放射漸層）。
static func halo(ci: CanvasItem, c: Vector2, r: float, col: Color, alpha: float = 0.3) -> void:
	for i in 5:
		var k := 1.0 - i / 5.0
		ci.draw_circle(c, r * k, Color(col, alpha * 0.22 * (1.0 - k * 0.6)))


## 鋸齒閃電的點列（每次呼叫重新抖動）。
static func bolt_points(a: Vector2, b: Vector2, segments: int, jitter: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var d := b - a
	var nrm := d.orthogonal().normalized()
	for i in segments + 1:
		var j := 0.0 if i == 0 or i == segments else rng.randf_range(-jitter, jitter)
		pts.append(a + d * (float(i) / segments) + nrm * j)
	return pts


## 垂直漸層矩形（天空、平台下方光暈）。
static func vgradient(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
