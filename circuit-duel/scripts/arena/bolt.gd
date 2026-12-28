class_name Bolt
extends Node2D
## 電弧投射物。逐步移動（每步 ≤ 8px）避免高速穿透。
## 外觀：顏色依武器特性，大小依傷害，鋸齒閃電尾巴每幀重抖。

var shooter: Fighter
var team := 0            # 發射者的陣營：打得到另一個陣營的所有人
var stats: Dictionary = {}
var vel := Vector2.ZERO
var col := Color("#7dfcff")
var radius := 6.0
var life := 2.2
var _rng := RandomNumberGenerator.new()


func setup(from: Fighter, s: Dictionary, pos: Vector2, v: Vector2) -> void:
	shooter = from
	team = from.team
	stats = s
	position = pos
	vel = v
	radius = clampf(4.0 + sqrt(float(s.damage)) * 1.3, 5.0, 16.0)
	col = color_for(s)
	add_to_group("bolts")


static func color_for(s: Dictionary) -> Color:
	if s.get("emitter", "") == "super":
		return Color("#ffd23f")
	if s.get("emitter", "") == "melee":
		return Color("#fff3c4")
	if s.get("overload", false):
		return Color("#ff6b6b")
	var tags = s.get("tags", {})   # Dictionary（電路）或 Array 皆可：只用 has()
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
		for target: Fighter in (arena_node.foes_team(team) if arena_node and arena_node.has_method("foes_team") else []):
			if not target.hurtbox().grow(radius * 0.6).has_point(position):
				continue
			if target.dodges():
				continue   # 衝刺無敵：電弧穿過去
			target.take_hit(stats, signf(vel.x), shooter if is_instance_valid(shooter) else null)
			arena_node.effects.burst(position, col, 14, 280.0)
			queue_free()
			return
	life -= delta
	if life <= 0.0 or position.x < -60.0 or position.x > 1340.0 or position.y < -200.0 or position.y > 800.0:
		queue_free()
	queue_redraw()


func _ready() -> void:
	material = Neon.additive()   # 加法混色：電弧疊在一起更亮


func _draw() -> void:
	var back := -vel.normalized()
	var length := clampf(vel.length() * 0.07, 40.0, 90.0)
	# 主閃電尾巴（每幀重抖）+ 1–2 條分岔
	var tail := Neon.bolt_points(Vector2.ZERO, back * length, 7, radius * 0.9, _rng)
	Neon.polyline(self, tail, col, maxf(2.0, radius * 0.4), 1.4)
	for b in 2:
		var j := _rng.randi_range(2, 5)
		var p0 := tail[j]
		var dir := (back + back.orthogonal() * _rng.randf_range(-1.2, 1.2)).normalized()
		Neon.polyline(self, Neon.bolt_points(p0, p0 + dir * _rng.randf_range(10, 24), 3, 4.0, _rng), Color(col, 0.7), 1.2, 0.8)
	Neon.halo(self, Vector2.ZERO, radius * 4.0, col, 0.55)
	Neon.orb(self, Vector2.ZERO, radius, col, 1.2)
