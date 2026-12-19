class_name Effects
extends Node2D
## 輕量特效：火花粒子 + 浮動傷害數字（自行繪製，不需貼圖）。

var _sparks: Array = []   # {p, v, life, max, col}
var _texts: Array = []    # {t, p, life, col, size}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	z_index = 50


func burst(pos: Vector2, col: Color, n: int = 12, speed: float = 240.0) -> void:
	for i in n:
		var life := _rng.randf_range(0.2, 0.5)
		_sparks.append({"p": pos, "v": Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(speed * 0.3, speed),
			"life": life, "max": life, "col": col})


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
	queue_redraw()


func _draw() -> void:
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
