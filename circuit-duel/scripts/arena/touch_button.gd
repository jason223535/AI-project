class_name TouchButton
extends TouchScreenButton
## 手機虛擬按鈕：TouchScreenButton 原生支援多點觸控，直接觸發 InputMap action。
## 無貼圖，自行畫圓與文字。

var label := ""
var radius := 56.0
var tint := Color("#7dfcff")


func make(act: String, text: String, r: float, col: Color) -> TouchButton:
	action = act
	label = text
	radius = r
	tint = col
	var c := CircleShape2D.new()
	c.radius = r
	shape = c
	passby_press = true
	pressed.connect(queue_redraw)
	released.connect(queue_redraw)
	return self


func _draw() -> void:
	var on := is_pressed()
	draw_circle(Vector2.ZERO, radius, Color(tint, 0.35 if on else 0.14))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 40, Color(tint, 0.9 if on else 0.5), 3.0, true)
	# 方向鍵畫成三角形（網頁版沒有系統字型可補 ◀▶ 這類符號）
	var tri := {"<": Vector2.LEFT, ">": Vector2.RIGHT, "v": Vector2.DOWN}
	if tri.has(label):
		var d: Vector2 = tri[label]
		var s := radius * 0.38
		draw_colored_polygon(PackedVector2Array([d * s, -d * s * 0.6 + d.orthogonal() * s * 0.9,
			-d * s * 0.6 - d.orthogonal() * s * 0.9]), Color.WHITE)
		return
	var font := ThemeDB.fallback_font
	var fs := 20 if label.length() > 2 else 30
	var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(-w / 2.0, fs * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
