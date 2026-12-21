class_name Neon
extends RefCounted
## 霓虹發光繪圖：同一筆畫疊多層（外暈 → 內暈 → 本色 → 白芯）。
## GL Compatibility 渲染器的 2D 沒有可用的 Bloom（實測幾乎看不出來），所以自己畫光暈；
## 桌機與網頁版外觀一致。

static var _add_mat: CanvasItemMaterial
static var _glow_tex: Texture2D
static var low := false   # 低畫質：只畫本色與白芯，不畫外暈層


## 放射漸層貼圖（白心 → 透明）：一個光暈只要一個四邊形，取代多層同心圓。
static func glow_tex() -> Texture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_glow_tex = t
	return _glow_tex


## 加法混色材質：在深色背景上疊越多越亮，適合電弧/火花/光暈。
static func additive() -> CanvasItemMaterial:
	if _add_mat == null:
		_add_mat = CanvasItemMaterial.new()
		_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _add_mat


static func line(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	if not low:
		ci.draw_line(a, b, Color(col, col.a * 0.07 * glow), w * 6.0)
		ci.draw_line(a, b, Color(col, col.a * 0.2 * glow), w * 2.8)
	ci.draw_line(a, b, col, w, true)
	ci.draw_line(a, b, Color(1, 1, 1, col.a * 0.65), maxf(1.0, w * 0.35))


static func polyline(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	if pts.size() < 2:
		return
	if not low:
		ci.draw_polyline(pts, Color(col, col.a * 0.07 * glow), w * 6.0)
		ci.draw_polyline(pts, Color(col, col.a * 0.2 * glow), w * 2.8)
	ci.draw_polyline(pts, col, w, true)
	ci.draw_polyline(pts, Color(1, 1, 1, col.a * 0.65), maxf(1.0, w * 0.35))


static func rect(ci: CanvasItem, r: Rect2, col: Color, w: float = 2.0, glow: float = 1.0) -> void:
	polyline(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]), col, w, glow)


static func arc(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, col: Color, w: float = 3.0, glow: float = 1.0) -> void:
	var n := maxi(12, int(absf(a1 - a0) * r / 8.0))
	if not low:
		ci.draw_arc(c, r, a0, a1, n, Color(col, col.a * 0.08 * glow), w * 5.0)
		ci.draw_arc(c, r, a0, a1, n, Color(col, col.a * 0.22 * glow), w * 2.5)
	ci.draw_arc(c, r, a0, a1, n, col, w, true)
	ci.draw_arc(c, r, a0, a1, n, Color(1, 1, 1, col.a * 0.6), maxf(1.0, w * 0.35))


## 發光圓球（電弧頭、能量核心）。
static func orb(ci: CanvasItem, c: Vector2, r: float, col: Color, glow: float = 1.0) -> void:
	halo(ci, c, r * 3.0, col, 0.35 * glow)
	if r < 4.0:
		# 小光點：用貼圖畫核心（圓形在小尺寸下頂點數不划算）
		var tex := glow_tex()
		ci.draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 1.6, Vector2(r, r) * 3.2), false, col)
		ci.draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 0.9, Vector2(r, r) * 1.8), false, Color(1, 1, 1, col.a * 0.9))
		return
	ci.draw_circle(c, r, col)
	ci.draw_circle(c, r * 0.55, Color(1, 1, 1, col.a * 0.9))


## 柔和光暈：一張放射漸層貼圖（舊版為 5 層同心圓）。
static func halo(ci: CanvasItem, c: Vector2, r: float, col: Color, alpha: float = 0.3) -> void:
	ci.draw_texture_rect(glow_tex(), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(col, alpha * 0.55))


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
