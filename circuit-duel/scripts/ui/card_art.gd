class_name CardArt
extends RefCounted
## 電路牌組的畫法：卡片（含電路圖符號）與敵人。全部用程式畫，UI 與截圖共用。

static var _boxes := {}


static func _box(bg: Color, border: Color, bw: int, radius: int) -> StyleBoxFlat:
	var key := "%s%s%d%d" % [bg.to_html(), border.to_html(), bw, radius]
	if not _boxes.has(key):
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(bw)
		sb.set_corner_radius_all(radius)
		sb.anti_aliasing = true
		_boxes[key] = sb
	return _boxes[key]


static func panel(ci: CanvasItem, r: Rect2, bg: Color, border: Color, bw: int = 2, radius: int = 10) -> void:
	ci.draw_style_box(_box(bg, border, bw, radius), r)


static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, col: Color, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font := ThemeDB.fallback_font
	ci.draw_string_outline(font, pos, s, align, width, size, maxi(2, size / 5), Color(0, 0, 0, 0.75))
	ci.draw_string(font, pos, s, align, width, size, col)


## 一張卡。opts：hover、dim（不能用）、lit（通電中）、note（底部改顯示這行，例如「傷害 8」）。
static func draw_card(ci: CanvasItem, r: Rect2, id: String, opts: Dictionary = {}) -> void:
	var c: Dictionary = CardDB.CARDS[id]
	var col := CardDB.color(id)
	var k := r.size.x / 128.0
	var lit: bool = opts.get("lit", false)
	var bg := Color("#1d2444") if not lit else Color("#3a4170")
	var border := col if (opts.get("hover", false) or lit) else col.darkened(0.45)
	panel(ci, r, bg, border, 3 if (opts.get("hover", false) or lit) else 2, roundi(10 * k))
	ci.draw_rect(Rect2(r.position + Vector2(8 * k, 5 * k), Vector2(r.size.x - 16 * k, 4 * k)), col)
	var mid := r.position + Vector2(r.size.x / 2.0, r.size.y * 0.37)
	symbol(ci, id, mid, 26.0 * k, col.lightened(0.25) if lit else col)
	var font := ThemeDB.fallback_font
	if float(c.get("r", 0)) > 0.0:
		ci.draw_string(font, r.position + Vector2(8 * k, 28 * k), "%dΩ" % int(c.r), HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(14 * k), Color("#aab3d8"))
	var name_s := I18n.t(c.name)
	var ns := roundi(17 * k) if name_s.length() <= 6 else roundi(14 * k)
	ci.draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.7), name_s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, ns, Color.WHITE)
	var note: String = opts.get("note", "")
	var bottom := note if note != "" else I18n.t(c.short)
	ci.draw_string(font, Vector2(r.position.x, r.position.y + r.size.y * 0.88), bottom, HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		roundi((17 if note != "" else 15) * k), Color("#fff3a0") if note != "" else col.lightened(0.2))
	if opts.get("dim", false):
		panel(ci, r, Color(0.05, 0.06, 0.12, 0.6), Color(0, 0, 0, 0), 0, roundi(10 * k))


## 電路圖符號。c = 中心，s = 半寬。
static func symbol(ci: CanvasItem, id: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(2.0, s * 0.11)
	var lead := Color(col, 0.55)
	ci.draw_line(c + Vector2(-s * 1.5, 0), c + Vector2(-s, 0), lead, w)
	ci.draw_line(c + Vector2(s, 0), c + Vector2(s * 1.5, 0), lead, w)
	match id:
		"aa", "nine", "pack":
			var cells: int = {"aa": 1, "nine": 2, "pack": 3}[id]
			var step := s * 2.0 / (cells * 2)
			for k in cells:
				var x := c.x - s + step * (k * 2 + 0.5)
				ci.draw_line(Vector2(x, c.y - s * 0.9), Vector2(x, c.y + s * 0.9), col, w)
				ci.draw_line(Vector2(x + step, c.y - s * 0.45), Vector2(x + step, c.y + s * 0.45), col, w * 2.0)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(-s + step * 0.5, 0), col, w)
			ci.draw_line(c + Vector2(s - step * 0.5, 0), c + Vector2(s, 0), col, w)
		"resistor", "rust":
			var pts := PackedVector2Array([c + Vector2(-s, 0)])
			for k in 6:
				pts.append(c + Vector2(-s + s * 2.0 * (k + 0.5) / 6.0, (-1.0 if k % 2 == 0 else 1.0) * s * 0.5))
			pts.append(c + Vector2(s, 0))
			ci.draw_polyline(pts, col, w, true)
			if id == "rust":
				ci.draw_line(c + Vector2(-s * 0.6, -s * 0.8), c + Vector2(s * 0.6, s * 0.8), Color("#ff6b6b"), w)
				ci.draw_line(c + Vector2(s * 0.6, -s * 0.8), c + Vector2(-s * 0.6, s * 0.8), Color("#ff6b6b"), w)
		"laser":
			var tri := PackedVector2Array([c + Vector2(-s * 0.5, -s * 0.6), c + Vector2(-s * 0.5, s * 0.6), c + Vector2(s * 0.4, 0)])
			ci.draw_colored_polygon(tri, Color(col, 0.35))
			tri.append(tri[0])
			ci.draw_polyline(tri, col, w, true)
			ci.draw_line(c + Vector2(s * 0.4, -s * 0.6), c + Vector2(s * 0.4, s * 0.6), col, w)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(-s * 0.5, 0), col, w)
			ci.draw_line(c + Vector2(s * 0.4, 0), c + Vector2(s, 0), col, w)
			for k in 2:
				var a := c + Vector2(s * (0.1 + k * 0.35), -s * 0.75)
				ci.draw_line(a, a + Vector2(s * 0.35, -s * 0.4), col, w * 0.8)
		"coil", "tesla":
			for k in 4:
				ci.draw_arc(c + Vector2(-s * 0.75 + k * s * 0.5, 0), s * 0.25, PI, TAU, 10, col, w, true)
			if id == "tesla":
				ci.draw_line(c + Vector2(0, -s * 0.25), c + Vector2(0, -s * 0.7), col, w)
				ci.draw_arc(c + Vector2(0, -s * 0.95), s * 0.28, 0, TAU, 16, col, w, true)
			else:
				ci.draw_line(c + Vector2(-s, -s * 0.55), c + Vector2(s, -s * 0.55), col, w * 0.7)
		"heater":
			ci.draw_rect(Rect2(c + Vector2(-s, -s * 0.35), Vector2(s * 2.0, s * 0.7)), col, false, w)
			for k in 3:
				var x := c.x - s * 0.6 + k * s * 0.6
				ci.draw_polyline(PackedVector2Array([Vector2(x, c.y - s * 0.5), Vector2(x + s * 0.15, c.y - s * 0.75), Vector2(x - s * 0.1, c.y - s), Vector2(x + s * 0.1, c.y - s * 1.2)]), col, w * 0.8, true)
		"taser":
			ci.draw_line(c + Vector2(-s, -s * 0.5), c + Vector2(-s * 0.1, -s * 0.5), col, w * 1.4)
			ci.draw_line(c + Vector2(-s, s * 0.5), c + Vector2(-s * 0.1, s * 0.5), col, w * 1.4)
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * 0.1, -s * 0.5), c + Vector2(s * 0.5, -s * 0.1), c + Vector2(s * 0.2, s * 0.1), c + Vector2(s * 0.7, s * 0.5)]), Color("#fff3a0"), w, true)
		"motor":
			ci.draw_arc(c, s * 0.7, 0, TAU, 24, col, w, true)
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-s * 0.7, s * 0.32), "G", HORIZONTAL_ALIGNMENT_CENTER, s * 1.4, roundi(s * 0.9), col)
		"welder":
			ci.draw_polyline(PackedVector2Array([c + Vector2(s * 0.2, -s), c + Vector2(-s * 0.4, s * 0.05), c + Vector2(s * 0.1, s * 0.05), c + Vector2(-s * 0.2, s)]), Color("#fff3a0"), w * 1.5, true)
			ci.draw_arc(c, s * 0.9, -0.6, 0.6, 8, col, w, true)
			ci.draw_arc(c, s * 0.9, PI - 0.6, PI + 0.6, 8, col, w, true)
		"solder":
			ci.draw_line(c + Vector2(-s * 0.6, 0), c + Vector2(s * 0.6, 0), Color("#7bd389"), w * 2.2)
			ci.draw_line(c + Vector2(0, -s * 0.6), c + Vector2(0, s * 0.6), Color("#7bd389"), w * 2.2)
			ci.draw_arc(c, s * 0.9, 0, TAU, 24, col, w, true)
		"fuse":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.3), Vector2(s * 1.6, s * 0.6)), col, false, w)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), col, w * 0.8)
		"transistor":
			ci.draw_arc(c, s * 0.85, 0, TAU, 24, col, w, true)
			ci.draw_line(c + Vector2(-s * 0.25, -s * 0.5), c + Vector2(-s * 0.25, s * 0.5), col, w * 1.5)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(-s * 0.25, 0), col, w)
			ci.draw_line(c + Vector2(-s * 0.25, -s * 0.2), c + Vector2(s * 0.4, -s * 0.7), col, w)
			ci.draw_line(c + Vector2(-s * 0.25, s * 0.2), c + Vector2(s * 0.4, s * 0.7), col, w)
		"relay":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.9, -s * 0.1), Vector2(s * 0.8, s * 0.8)), col, false, w)
			ci.draw_line(c + Vector2(s * 0.1, s * 0.3), c + Vector2(s * 0.9, -s * 0.3), col, w)
			ci.draw_circle(c + Vector2(s * 0.1, s * 0.3), w * 1.2, col)
			ci.draw_circle(c + Vector2(s * 0.9, s * 0.3), w * 1.2, col)
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.3), c + Vector2(s * 0.4, s * 0.05), Color(col, 0.5), w * 0.6)
		"heatsink":
			ci.draw_line(c + Vector2(-s * 0.9, s * 0.5), c + Vector2(s * 0.9, s * 0.5), col, w * 1.6)
			for k in 5:
				var x := c.x - s * 0.8 + k * s * 0.4
				ci.draw_line(Vector2(x, c.y + s * 0.5), Vector2(x, c.y - s * 0.6), col, w)
		"cap":
			ci.draw_line(c + Vector2(-s * 0.2, -s * 0.8), c + Vector2(-s * 0.2, s * 0.8), col, w * 1.6)
			ci.draw_line(c + Vector2(s * 0.2, -s * 0.8), c + Vector2(s * 0.2, s * 0.8), col, w * 1.6)
			ci.draw_line(c + Vector2(-s, 0), c + Vector2(-s * 0.2, 0), col, w)
			ci.draw_line(c + Vector2(s * 0.2, 0), c + Vector2(s, 0), col, w)


static func _eye(ci: CanvasItem, p: Vector2, r: float, look: Vector2 = Vector2(-0.3, 0.1)) -> void:
	ci.draw_circle(p, r, Color.WHITE)
	ci.draw_circle(p + look * r, r * 0.5, Color("#14182b"))


static func _legs(ci: CanvasItem, c: Vector2, half_w: float, n: int, col: Color, t: float, len: float = 16.0) -> void:
	for k in n:
		var x := c.x - half_w + half_w * 2.0 * (k + 0.5) / n
		var sw := sin(t * 5.0 + k * 1.7) * 3.0
		ci.draw_polyline(PackedVector2Array([Vector2(x, c.y - len), Vector2(x + sw, c.y - len * 0.45), Vector2(x + sw * 0.4, c.y)]), col, 3.0, true)


## 敵人：電子零件長出腳的「故障體」。p = 腳底中心。
static func enemy(ci: CanvasItem, shape: String, p: Vector2, col: Color, t: float, flash: float = 0.0) -> void:
	var line := col.lerp(Color.WHITE, flash)
	var fill := col.darkened(0.6).lerp(Color.WHITE, flash * 0.8)
	var bob := sin(t * 2.2 + p.x) * 3.0
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	ci.draw_circle(p + Vector2(0, 4), 1.0, Color(0, 0, 0, 0))
	# 影子
	ci.draw_set_transform(p + Vector2(0, 4), 0.0, Vector2(1.0, 0.25))
	ci.draw_circle(Vector2.ZERO, 62.0, Color(0, 0, 0, 0.35))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	match shape:
		"mite":
			var c := p + Vector2(0, -52 + bob)
			_legs(ci, p, 34, 4, line, t, 26)
			ci.draw_circle(c, 36, fill)
			ci.draw_arc(c, 36, 0, TAU, 32, line, 3.0, true)
			ci.draw_line(c + Vector2(8, -34), c + Vector2(20, -62), line, 3.0)
			ci.draw_circle(c + Vector2(20, -62), 5 + sin(t * 9.0) * 2.0, Color("#fff3a0"))
			_eye(ci, c + Vector2(-8, -4), 13)
		"wire":
			var pts := PackedVector2Array()
			for k in 9:
				pts.append(p + Vector2(46 - k * 11 + sin(t * 3.0 + k) * 4.0, -8 - k * 15 + (10.0 if k % 2 == 0 else -10.0)))
			ci.draw_polyline(pts, fill.lightened(0.15), 20.0, true)
			ci.draw_polyline(pts, line, 5.0, true)
			var h := pts[8]
			ci.draw_circle(h, 20, fill)
			ci.draw_arc(h, 20, 0, TAU, 24, line, 3.0, true)
			_eye(ci, h + Vector2(-5, -2), 9)
			for k in 3:
				ci.draw_line(pts[0], pts[0] + Vector2(14, -6 + k * 9).rotated(sin(t * 12.0 + k) * 0.3), Color("#fff3a0"), 2.0)
		"crawler":
			var c := p + Vector2(0, -44 + bob)
			_legs(ci, p, 58, 6, line, t, 24)
			var r := Rect2(c + Vector2(-60, -30), Vector2(120, 56))
			panel(ci, r, fill, line, 3, 8)
			for k in 3:
				ci.draw_circle(c + Vector2(22 + k * 12, 8 - k * 9), 5, Color("#7a4a2a"))
			ci.draw_arc(c + Vector2(-60, -2), 8, -PI / 2, PI / 2, 8, line, 2.0, true)
			_eye(ci, c + Vector2(-30, -6), 11)
			_eye(ci, c + Vector2(-4, -6), 11)
		"beetle":
			var c := p + Vector2(0, -64 + bob)
			_legs(ci, p, 36, 4, line, t, 22)
			panel(ci, Rect2(c + Vector2(-38, -56), Vector2(76, 104)), fill, line, 3, 22)
			ci.draw_rect(Rect2(c + Vector2(18, -50), Vector2(12, 92)), Color(line, 0.5))
			ci.draw_line(c + Vector2(-16, -56), c + Vector2(-22, -78), line, 3.0)
			ci.draw_line(c + Vector2(12, -56), c + Vector2(18, -78), line, 3.0)
			_eye(ci, c + Vector2(-12, -18), 12)
		"sentinel":
			var c := p + Vector2(0, -80 + bob * 0.5)
			panel(ci, Rect2(p + Vector2(-46, -30), Vector2(92, 30)), fill, line, 3, 4)
			panel(ci, Rect2(c + Vector2(-34, -70), Vector2(68, 124)), fill, line, 3, 8)
			for k in 4:
				ci.draw_line(c + Vector2(-44, -50 + k * 30), c + Vector2(44, -50 + k * 30), Color(line, 0.6), 4.0)
			ci.draw_line(c + Vector2(0, -70), c + Vector2(0, -104), line, 4.0)
			ci.draw_circle(c + Vector2(0, -108), 9 + sin(t * 6.0) * 2.0, Color("#fff3a0"))
			_eye(ci, c + Vector2(0, -22), 18, Vector2(-0.25, 0.0))
		"golem":
			var c := p + Vector2(0, -70 + bob * 0.5)
			panel(ci, Rect2(p + Vector2(-50, -34), Vector2(40, 34)), fill, line, 3, 6)
			panel(ci, Rect2(p + Vector2(10, -34), Vector2(40, 34)), fill, line, 3, 6)
			panel(ci, Rect2(c + Vector2(-62, -50), Vector2(124, 92)), fill, line, 3, 12)
			panel(ci, Rect2(c + Vector2(-96, -34), Vector2(32, 70)), fill, line, 3, 8)
			panel(ci, Rect2(c + Vector2(64, -34), Vector2(32, 70)), fill, line, 3, 8)
			panel(ci, Rect2(c + Vector2(-32, -92), Vector2(64, 44)), fill, line, 3, 8)
			_eye(ci, c + Vector2(-12, -70), 9)
			_eye(ci, c + Vector2(12, -70), 9)
			ci.draw_arc(c + Vector2(0, -4), 22, 0, TAU, 24, Color(line, 0.6), 4.0, true)
		_:
			var c := p + Vector2(0, -100 + bob)
			var hexp := PackedVector2Array()
			for k in 6:
				hexp.append(c + Vector2.from_angle(k * TAU / 6.0 + PI / 6.0) * 84.0)
			ci.draw_colored_polygon(hexp, fill)
			hexp.append(hexp[0])
			ci.draw_polyline(hexp, line, 4.0, true)
			for k in 3:
				var a := t * 0.9 + k * TAU / 3.0
				ci.draw_arc(c, 58, a, a + 1.3, 12, Color(line, 0.8), 5.0, true)
			_eye(ci, c, 30, Vector2(-0.2, 0.05))
			for k in 4:
				var q := c + Vector2(-66 + k * 44, 80)
				ci.draw_line(q, Vector2(q.x + sin(t * 4.0 + k) * 5.0, p.y), line, 4.0)
