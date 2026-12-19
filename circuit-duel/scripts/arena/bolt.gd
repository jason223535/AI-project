class_name Bolt
extends Node2D
## 電弧投射物。逐步移動（每步 ≤ 8px）避免高速穿透。
## 外觀：顏色依武器特性，大小依傷害，鋸齒閃電尾巴每幀重抖。

var shooter: Fighter
var target: Fighter
var stats: Dictionary = {}
var vel := Vector2.ZERO
var col := Color("#7dfcff")
var radius := 6.0
var life := 2.2
var _rng := RandomNumberGenerator.new()


func setup(from: Fighter, s: Dictionary, pos: Vector2, v: Vector2) -> void:
	shooter = from
	target = from.opponent
	stats = s
	position = pos
	vel = v
	radius = clampf(4.0 + sqrt(float(s.damage)) * 1.3, 5.0, 16.0)
	col = color_for(s)
	add_to_group("bolts")


static func color_for(s: Dictionary) -> Color:
	if s.get("overload", false):
		return Color("#ff6b6b")
	var tags: Dictionary = s.get("tags", {})
	if tags.has("burst"):
		return Color("#5d9cec")
	if tags.has("pierce"):
		return Color("#ffce54")
	if tags.has("dot"):
		return Color("#ac92ec")
	if tags.has("dazzle"):
		return Color("#ffffff")
	return Color("#7dfcff")


func _physics_process(delta: float) -> void:
	var arena_node := get_parent()
	if arena_node and arena_node.get("frozen") != null and arena_node.frozen > 0.0:
		queue_redraw()
		return
	var step := vel * delta
	var n := maxi(1, ceili(step.length() / 8.0))
	for i in n:
		position += step / n
		if target and not target.ko and target.hurtbox().grow(radius * 0.6).has_point(position):
			target.take_hit(stats, signf(vel.x))
			var arena := get_parent()
			if arena and arena.has_method("spawn_bolt"):
				arena.effects.burst(position, col, 14, 280.0)
			queue_free()
			return
	life -= delta
	if life <= 0.0 or position.x < -60.0 or position.x > 1340.0 or position.y < -200.0 or position.y > 800.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var back := -vel.normalized()
	var length := clampf(vel.length() * 0.06, 30.0, 70.0)
	var normal := back.orthogonal()
	var pts := PackedVector2Array()
	for i in 7:
		var t := i / 6.0
		var jitter := 0.0 if i == 0 else _rng.randf_range(-radius, radius) * 0.8
		pts.append(back * length * t + normal * jitter)
	draw_polyline(pts, Color(col, 0.35), radius * 1.4, true)
	draw_polyline(pts, col, 2.5, true)
	draw_circle(Vector2.ZERO, radius * 1.8, Color(col, 0.18))
	draw_circle(Vector2.ZERO, radius, col)
	draw_circle(Vector2.ZERO, radius * 0.45, Color.WHITE)
