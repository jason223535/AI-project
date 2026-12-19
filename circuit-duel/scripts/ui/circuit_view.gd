class_name CircuitView
extends Control
## 把武器電路畫成電路圖（IEC 60617 風格符號），PCB 綠底 + 銅色走線。
## - 元件沿上方走線串聯，下方為輸出端 (OUTPUT, lamp 符號)
## - 電流以移動光點表示：速度 ∝ I；綠 = 正常、橘 = Fuse 箝位、紅 = 過載（加火花）
## - 點擊/觸控元件 → 發出 part_clicked(index)（工坊用來移除）

signal part_clicked(index: int)

const BG := Color("#0b2a1f")
const GRID := Color("#12392b")
const TRACE := Color("#d9a441")
const TRACE_OFF := Color("#4d5a52")
const SYMBOL := Color("#e8f0ea")
const FLOW_OK := Color("#7dffb0")
const FLOW_CLAMP := Color("#ffb547")
const FLOW_OVER := Color("#ff5a5a")

var parts: Array = []
var stats: Dictionary = {}
var interactive := true
var emitter := "gun"         # 輸出裝置 (EmitterDB)
var compact := false          # 對戰畫面用的小尺寸版（不顯示文字標籤）

var _phase := 0.0
var _hover := -1
var _rng := RandomNumberGenerator.new()


func set_circuit(p: Array, em: String = "gun") -> void:
	parts = p
	emitter = em
	stats = Circuit.analyze(p, em)
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if stats.is_empty():
		stats = Circuit.analyze(parts, emitter)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _flowing():
		# 光點速度 ∝ 電流；給一個最低速度讓小電流也看得出在流動
		_phase += delta * clampf(20.0 + stats.i_eff * 45.0, 20.0, 520.0)
	queue_redraw()


func _flowing() -> bool:
	return stats.get("valid", false) and stats.get("i_eff", 0.0) > 0.0


func _flow_color() -> Color:
	if stats.get("overload", false):
		return FLOW_OVER
	if stats.get("clamped", false):
		return FLOW_CLAMP
	return FLOW_OK


# ---------- 版面 ----------

func _loop_rect() -> Rect2:
	var mx := 28.0 if compact else 40.0
	var top := 26.0 if compact else 58.0
	var bottom := 22.0 if compact else 56.0
	return Rect2(mx, top, size.x - mx * 2.0, size.y - top - bottom)


func _cell_w() -> float:
	return _loop_rect().size.x / Circuit.MAX_SLOTS


func _slot_center(i: int) -> Vector2:
	var r := _loop_rect()
	return Vector2(r.position.x + _cell_w() * (i + 0.5), r.position.y)


func _sym_size() -> float:
	return minf(_cell_w() * 0.3, 15.0 if compact else 30.0)


# ---------- 輸入 ----------

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseMotion:
		var h := _index_at(event.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h >= 0 else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _index_at(event.position)
		if i >= 0:
			_hover = -1
			part_clicked.emit(i)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1


func _index_at(p: Vector2) -> int:
	var r := _loop_rect()
	var s := _sym_size()
	if absf(p.y - r.position.y) > s + 30.0 or p.x < r.position.x or p.x > r.end.x:
		return -1
	var i := int((p.x - r.position.x) / _cell_w())
	return i if i < parts.size() else -1


# ---------- 繪圖 ----------

func _draw() -> void:
	var r := _loop_rect()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var step := 16.0 if compact else 24.0
	var gx := step
	while gx < size.x:
		var gy := step
		while gy < size.y:
			draw_rect(Rect2(gx - 1, gy - 1, 2, 2), GRID)
			gy += step
		gx += step

	var live := _flowing()
	var trace := TRACE if live else TRACE_OFF
	var w := 2.0 if compact else 3.0
	# 迴路走線
	var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x, r.end.y), r.position])
	draw_polyline(pts, trace, w, true)
	for corner in pts:
		draw_circle(corner, w * 1.6, trace)

	# 電流光點（沿周長順時針；先畫，元件符號會蓋在上面）
	if live:
		_draw_flow(r)

	# 輸出端 (lamp)
	_draw_output(Vector2(r.get_center().x, r.end.y), live)

	# 元件
	var s := _sym_size()
	for i in Circuit.MAX_SLOTS:
		var c := _slot_center(i)
		if i < parts.size():
			var item := ComponentDB.get_item(parts[i])
			var col := Color(item.color)
			if i == _hover:
				var hw := _cell_w() * 0.46
				var box := Rect2(c.x - hw, c.y - s - 30, hw * 2, s * 2 + 58)
				draw_rect(box, Color(1, 0.82, 0.25, 0.12))
				draw_rect(box, Color("#ffd23f"), false, 2.0)
			_draw_symbol(parts[i], c, s, SYMBOL if not compact else col)
			if not compact:
				_text(I18n.t(item.name), c + Vector2(0, -s - 12), 14, col)
				_text(I18n.t(item.short) if i != _hover else I18n.t("remove x"), c + Vector2(0, s + 24), 15,
					col if i != _hover else Color("#ffd23f"))
		elif not compact:
			var e := Rect2(c.x - s * 0.7, c.y - s * 0.7, s * 1.4, s * 1.4)
			_dashed_rect(e, Color(1, 1, 1, 0.18))

	# 讀數
	if not compact:
		if stats.get("valid", false):
			_text("I = %.2f A" % stats.i, Vector2(r.position.x + 70, r.end.y + 34), 16, _flow_color())
			_text(I18n.t("limit %.0f A") % stats.i_max, Vector2(r.end.x - 60, r.end.y + 34), 15, Color("#8fb3a0"))
		else:
			_text(I18n.t("NO POWER SOURCE"), Vector2(r.get_center().x, r.get_center().y + 4), 18, Color("#ff8a8a"))
		if stats.get("overload", false):
			_text(I18n.t("OVERLOAD"), Vector2(r.get_center().x, r.get_center().y + 4), 22, FLOW_OVER)


func _draw_flow(r: Rect2) -> void:
	var col := _flow_color()
	var perim := 2.0 * (r.size.x + r.size.y)
	var spacing := 18.0 if compact else 26.0
	var d := fmod(_phase, spacing)
	var over: bool = stats.get("overload", false)
	var rad := 2.2 if compact else 3.2
	while d < perim:
		var p := _point_on_loop(r, d)
		if over:
			p += Vector2(_rng.randf_range(-1.5, 1.5), _rng.randf_range(-1.5, 1.5))
		draw_circle(p, rad * 2.0, Color(col, 0.18))
		draw_circle(p, rad, col)
		d += spacing


func _point_on_loop(r: Rect2, d: float) -> Vector2:
	if d < r.size.x:
		return Vector2(r.position.x + d, r.position.y)
	d -= r.size.x
	if d < r.size.y:
		return Vector2(r.end.x, r.position.y + d)
	d -= r.size.y
	if d < r.size.x:
		return Vector2(r.end.x - d, r.end.y)
	d -= r.size.x
	return Vector2(r.position.x, r.end.y - d)


func _draw_output(c: Vector2, live: bool) -> void:
	var rad := 10.0 if compact else 18.0
	var col := _flow_color() if live else TRACE_OFF
	if live:
		# 亮度隨傷害增加
		var glow := clampf(float(stats.damage) / 60.0, 0.15, 1.0)
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 120.0)
		draw_circle(c, rad * 2.2, Color(col, 0.16 * glow * pulse))
		draw_circle(c, rad * 1.5, Color(col, 0.22 * glow * pulse))
	draw_circle(c, rad, BG)
	draw_arc(c, rad, 0, TAU, 32, col, 2.0 if compact else 3.0, true)
	_draw_emitter_icon(c, rad, col)
	if stats.get("overload", false) and live:
		for n in 7:
			var a := _rng.randf() * TAU
			var p0 := c + Vector2.from_angle(a) * rad * 1.1
			var p1 := p0 + Vector2.from_angle(a + _rng.randf_range(-0.6, 0.6)) * _rng.randf_range(6, 22)
			draw_line(p0, p1, Color("#fff3a0"), 2.0, true)
	if not compact:
		var em_name := I18n.t(EmitterDB.get_item(emitter).name)
		var label := "%s  %s" % [em_name, I18n.t("%d dmg") % stats.damage] if stats.get("valid", false) else em_name
		_text(label, c + Vector2(0, rad + 22), 16, col)


## IEC 60617 風格符號。先用底色「挖掉」走線，再畫符號。
func _draw_symbol(id: String, c: Vector2, s: float, col: Color) -> void:
	var w := 2.0 if compact else 3.0
	match id:
		"bat_3v", "bat_9v", "bat_24v":
			var n: int = {"bat_3v": 1, "bat_9v": 2, "bat_24v": 3}[id]
			var pw := s * 0.55
			var half: float = n * pw * 0.5
			_cut(c, half + 2)
			for k in n:
				var xk: float = c.x - half + pw * (k + 0.5)
				draw_line(Vector2(xk - pw * 0.18, c.y - s * 0.75), Vector2(xk - pw * 0.18, c.y + s * 0.75), col, w)
				draw_line(Vector2(xk + pw * 0.18, c.y - s * 0.38), Vector2(xk + pw * 0.18, c.y + s * 0.38), col, w * 2.0)
				if k < n - 1:
					draw_line(Vector2(xk + pw * 0.18, c.y), Vector2(xk + pw * 0.82, c.y), col, 1.5)
			if not compact:
				_text("+", Vector2(c.x - half - 6, c.y - s * 0.45), 16, col)
		"res_2", "res_5":
			var hw := s * 0.85
			var hh := s * (0.32 if id == "res_2" else 0.42)
			_cut(c, hw)
			draw_rect(Rect2(c.x - hw, c.y - hh, hw * 2, hh * 2), col, false, w)
		"fuse":
			var hw := s * 0.8
			_cut(c, hw)
			draw_rect(Rect2(c.x - hw, c.y - s * 0.28, hw * 2, s * 0.56), col, false, w)
			draw_line(Vector2(c.x - hw, c.y), Vector2(c.x + hw, c.y), col, w * 0.7)
		"cap":
			var g := s * 0.16
			_cut(c, g + 1)
			draw_line(Vector2(c.x - g, c.y - s * 0.7), Vector2(c.x - g, c.y + s * 0.7), col, w * 1.3)
			draw_line(Vector2(c.x + g, c.y - s * 0.7), Vector2(c.x + g, c.y + s * 0.7), col, w * 1.3)
		"inductor":
			var rr := s * 0.24
			_cut(c, rr * 4)
			for k in 4:
				var ck := Vector2(c.x - rr * 3 + rr * 2 * k, c.y)
				draw_arc(ck, rr, PI, TAU, 12, col, w, true)
		"diode", "led":
			var a := s * 0.45
			_cut(c, a)
			var tri := PackedVector2Array([Vector2(c.x - a, c.y - a), Vector2(c.x - a, c.y + a), Vector2(c.x + a * 0.8, c.y)])
			draw_colored_polygon(tri, col)
			draw_line(Vector2(c.x + a * 0.8, c.y - a), Vector2(c.x + a * 0.8, c.y + a), col, w)
			if id == "led":
				for k in 2:
					var p0 := Vector2(c.x - a * 0.1 + k * a * 0.55, c.y - a * 1.05)
					var p1 := p0 + Vector2(a * 0.55, -a * 0.55)
					draw_line(p0, p1, col, 2.0, true)
					draw_line(p1, p1 + Vector2(-a * 0.3, 0), col, 2.0, true)
					draw_line(p1, p1 + Vector2(0, a * 0.3), col, 2.0, true)
		"transistor":
			var rr := s * 0.75
			_cut(c, rr)
			draw_arc(c, rr, 0, TAU, 28, col, w * 0.8, true)
			var bx := c.x - rr * 0.3
			draw_line(Vector2(c.x - rr, c.y), Vector2(bx, c.y), col, w * 0.8)
			draw_line(Vector2(bx, c.y - rr * 0.5), Vector2(bx, c.y + rr * 0.5), col, w * 1.2)
			draw_line(Vector2(bx, c.y - rr * 0.2), Vector2(c.x + rr * 0.45, c.y - rr * 0.6), col, w * 0.8)
			var e0 := Vector2(bx, c.y + rr * 0.2)
			var e1 := Vector2(c.x + rr * 0.45, c.y + rr * 0.6)
			draw_line(e0, e1, col, w * 0.8)
			var dir := (e1 - e0).normalized()
			draw_colored_polygon(PackedVector2Array([e1, e1 - dir * 8 + dir.orthogonal() * 4, e1 - dir * 8 - dir.orthogonal() * 4]), col)
			draw_line(Vector2(c.x + rr * 0.45, c.y - rr * 0.6), Vector2(c.x + rr * 0.45, c.y - rr * 0.95), col, w * 0.6)
			draw_line(e1, Vector2(c.x + rr, c.y), col, w * 0.8)
		"heatsink":
			# 機構件：貼在走線上的散熱鰭片
			var hw := s * 0.75
			draw_rect(Rect2(c.x - hw, c.y - s * 0.12, hw * 2, s * 0.24), col)
			for k in 5:
				var fx := c.x - hw + hw * 2 * (k + 0.5) / 5.0
				draw_line(Vector2(fx, c.y - s * 0.1), Vector2(fx, c.y - s * 0.75), col, w * 0.7)
		_:
			_cut(c, s * 0.5)
			draw_rect(Rect2(c.x - s * 0.5, c.y - s * 0.5, s, s), col, false, w)


func _cut(c: Vector2, half_w: float) -> void:
	draw_rect(Rect2(c.x - half_w, c.y - 5, half_w * 2, 10), BG)


func _dashed_rect(r: Rect2, col: Color) -> void:
	var p := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for k in 4:
		draw_dashed_line(p[k], p[(k + 1) % 4], col, 1.5, 5.0)


func _text(t: String, center: Vector2, fsize: int, col: Color) -> void:
	var font := get_theme_default_font()
	var wdt := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	draw_string(font, Vector2(center.x - wdt * 0.5, center.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)


## 輸出端圖示：gun = lamp (⊗)、baton = 電擊棒、tesla = 線圈、mine = 地雷。
func _draw_emitter_icon(c: Vector2, rad: float, col: Color) -> void:
	var k := rad * 0.7
	match emitter:
		"baton":
			draw_line(c + Vector2(-k, k), c + Vector2(k * 0.4, -k * 0.4), col, 3.0, true)
			draw_polyline(PackedVector2Array([c + Vector2(k * 0.2, -k), c + Vector2(k * 0.6, -k * 0.3),
				c + Vector2(k * 0.3, -k * 0.2), c + Vector2(k * 0.8, k * 0.3)]), col, 2.0, true)
		"tesla":
			for i in 3:
				var y := c.y - k + i * k * 0.8
				draw_arc(Vector2(c.x, y), k * 0.6, PI, TAU, 10, col, 2.0, true)
			draw_line(c + Vector2(0, k * 0.6), c + Vector2(0, k), col, 2.0, true)
		"mine":
			draw_circle(c, k * 0.6, col)
			for i in 4:
				var a := i * TAU / 4.0 + PI / 4.0
				draw_line(c + Vector2.from_angle(a) * k * 0.6, c + Vector2.from_angle(a) * k, col, 2.0, true)
		_:
			draw_line(c + Vector2(-k, -k), c + Vector2(k, k), col, 2.0, true)
			draw_line(c + Vector2(-k, k), c + Vector2(k, -k), col, 2.0, true)
