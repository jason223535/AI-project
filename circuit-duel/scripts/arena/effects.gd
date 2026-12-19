class_name Effects
extends Node2D
## 輕量特效：火花粒子 + 浮動傷害數字（自行繪製，不需貼圖）。

var _sparks: Array = []   # {p, v, life, max, col}
var _texts: Array = []    # {t, p, life, col, size}
var _rings: Array = []    # {p, r, life, max, col}
var _dust: Array = []     # {p, v, life, max, r}
var _zaps: Array = []     # {a, b, life, max, col}  閃電線
var _swings: Array = []   # {p, dir, r, life, max, col}  揮擊弧
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 50


func burst(pos: Vector2, col: Color, n: int = 12, speed: float = 240.0) -> void:
	for i in n:
		var life := _rng.randf_range(0.2, 0.5)
		_sparks.append({"p": pos, "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(speed * 0.3, speed),
			"life": life, "max": life, "col": col})


## 方向性火花：集中往 dir 方向噴（擊中時往擊退方向）。
func burst_dir(pos: Vector2, col: Color, n: int, speed: float, dir: float) -> void:
	var base := 0.0 if dir >= 0.0 else PI
	for i in n:
		var life := _rng.randf_range(0.15, 0.45)
		var a := base + _rng.randf_range(-0.9, 0.9)
		_sparks.append({"p": pos, "v": Vector2.from_angle(a) * _rng.randf_range(speed * 0.4, speed),
			"life": life, "max": life, "col": col})


## 衝擊環：快速擴張後淡出。
func ring(pos: Vector2, col: Color, radius: float) -> void:
	_rings.append({"p": pos, "r": radius, "life": 0.25, "max": 0.25, "col": col})


## 落地塵土。
func dust(pos: Vector2, strength: float) -> void:
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var life := _rng.randf_range(0.25, 0.45)
		_dust.append({"p": pos + Vector2(side * 8, -2), "v": Vector2(side * _rng.randf_range(60, 180) * strength, _rng.randf_range(-60, -10)),
			"life": life, "max": life, "r": _rng.randf_range(3, 7)})


## 兩點之間的鋸齒閃電（特斯拉線圈）。
func zap(a: Vector2, b: Vector2, col: Color) -> void:
	_zaps.append({"a": a, "b": b, "life": 0.16, "max": 0.16, "col": col})


## 電擊棒的揮擊弧。
func swing(pos: Vector2, dir: int, reach: float, col: Color) -> void:
	_swings.append({"p": pos, "dir": dir, "r": reach, "life": 0.16, "max": 0.16, "col": col})


func popup(pos: Vector2, text: String, col: Color, size: int = 22) -> void:
	_texts.append({"t": text, "p": pos + Vector2(_rng.randf_range(-10, 10), 0), "life": 0.9, "col": col, "size": size})


func _process(delta: float) -> void:
	for s in _sparks:
		s.life -= delta
		s.p += s.v * delta
		s.v *= 0.9
		s.v.y += 500.0 * delta
	_sparks = _sparks.filter(func(s): return s.life > 0.0)
	for t in _texts:
		t.life -= delta
		t.p.y -= 50.0 * delta
	_texts = _texts.filter(func(t): return t.life > 0.0)
	for r in _rings:
		r.life -= delta
	_rings = _rings.filter(func(r): return r.life > 0.0)
	for d in _dust:
		d.life -= delta
		d.p += d.v * delta
		d.v *= 0.92
	_dust = _dust.filter(func(d): return d.life > 0.0)
	for z in _zaps:
		z.life -= delta
	_zaps = _zaps.filter(func(z): return z.life > 0.0)
	for w in _swings:
		w.life -= delta
	_swings = _swings.filter(func(w): return w.life > 0.0)
	queue_redraw()


func _draw() -> void:
	for d in _dust:
		var a: float = d.life / d.max
		draw_circle(d.p, d.r * (1.5 - a * 0.5), Color(0.75, 0.8, 0.85, a * 0.35))
	for r in _rings:
		var k: float = 1.0 - r.life / r.max          # 0 → 1
		var rad: float = r.r * (0.3 + 0.7 * sqrt(k))
		draw_arc(r.p, rad, 0, TAU, 32, Color(r.col, r.col.a * (1.0 - k)), 3.0 + 4.0 * (1.0 - k), true)
	for w in _swings:
		var k: float = w.life / w.max
		var a0 := -1.6 if w.dir > 0 else PI + 1.6
		var a1 := 0.5 if w.dir > 0 else PI - 0.5
		draw_arc(w.p, w.r * 0.85, a0, a1, 16, Color(w.col, 0.35 * k), 16.0, true)
		draw_arc(w.p, w.r * 0.85, a0, a1, 16, Color(1, 1, 1, 0.8 * k), 3.0, true)
	for z in _zaps:
		var k: float = z.life / z.max
		var pts := PackedVector2Array()
		var n := 8
		var d: Vector2 = z.b - z.a
		var nrm := d.orthogonal().normalized()
		for i in n + 1:
			var j := 0.0 if i == 0 or i == n else _rng.randf_range(-14.0, 14.0)
			pts.append(z.a + d * (float(i) / n) + nrm * j)
		draw_polyline(pts, Color(z.col, 0.35 * k), 7.0, true)
		draw_polyline(pts, Color(1, 1, 1, k), 2.0, true)
	for s in _sparks:
		var a: float = s.life / s.max
		draw_line(s.p, s.p - s.v * 0.035, Color(s.col, a), 2.0, true)
	var font := ThemeDB.fallback_font
	for t in _texts:
		var a := clampf(t.life * 2.0, 0.0, 1.0)
		var w := font.get_string_size(t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size).x
		var p: Vector2 = t.p - Vector2(w / 2.0, 0)
		draw_string_outline(font, p, t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size, 4, Color(0, 0, 0, a * 0.8))
		draw_string(font, p, t.t, HORIZONTAL_ALIGNMENT_LEFT, -1, t.size, Color(t.col, a))
