class_name Mine
extends Node2D
## 電容地雷：往前拋出，落到地面/平台上，啟動後對手踩進範圍就爆炸（跳過去可躲）。
## 每人最多 EmitterDB.MAX_MINES 顆，超過時最舊的消失；存在 MINE_LIFE 秒。

var placer: Fighter
var team := 0
var led := Color.WHITE
var stats: Dictionary = {}
var t := 0.0
var vel := Vector2.ZERO
var landed := false


func setup(from: Fighter, s: Dictionary, pos: Vector2, v: Vector2) -> void:
	placer = from
	team = from.team
	led = from.color
	stats = s
	position = pos
	vel = v
	add_to_group("mines")


func armed() -> bool:
	return landed and t >= EmitterDB.MINE_ARM


func _physics_process(delta: float) -> void:
	var arena := get_parent()
	if arena and arena.get("frozen") != null and arena.frozen > 0.0:
		return
	t += delta
	_fly(delta)
	if t > EmitterDB.MINE_LIFE:
		queue_free()
		return
	# 地面陷阱：對手的「腳」在水平 reach 內、且離地不到 20 px 才觸發 → 跳過去可以躲
	if armed() and arena and arena.has_method("foes_team"):
		for target: Fighter in arena.foes_team(team):
			var d := target.position - position
			if absf(d.x) <= float(stats.reach) and d.y > -20.0 and d.y < 12.0:
				detonate(target)
				break
	queue_redraw()


## 拋物線飛行；往下掉時用射線找地板/平台（站著的平台移走了就繼續掉）。
## 注意：position 是 Arena 的本地座標，物理射線要用全域座標（Arena 會被置中/縮放）。
func _fly(delta: float) -> void:
	var space := get_world_2d().direct_space_state
	var par := get_parent() as Node2D
	if landed:
		var under: Variant = _ray(space, par, position + Vector2(0, -2), position + Vector2(0, 6))
		if under is Vector2:
			position.y = (under as Vector2).y
			return
		landed = false
		vel = Vector2.ZERO
	vel.y += 1900.0 * delta
	var nxt := position + vel * delta
	if nxt.x < 20.0 or nxt.x > 1260.0:   # 牆：反彈
		vel.x = -vel.x * 0.5
		nxt.x = clampf(nxt.x, 20.0, 1260.0)
	if vel.y > 0.0:
		var hit: Variant = _ray(space, par, position, nxt + Vector2(0, 2))
		if hit is Vector2:
			position = hit
			landed = true
			t = 0.0                   # 落地後才開始啟動計時
			vel = Vector2.ZERO
			return
	position = nxt
	if position.y > 760.0:
		queue_free()


## 本地座標 a → b 的射線（地板 layer 1 + 平台 layer 3）；回傳本地座標的命中點，沒中回傳空陣列。
func _ray(space: PhysicsDirectSpaceState2D, par: Node2D, a: Vector2, b: Vector2) -> Variant:
	var q := PhysicsRayQueryParameters2D.create(par.to_global(a), par.to_global(b))
	q.collision_mask = 1 | 4
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return []
	return par.to_local(hit.position)


func detonate(target: Fighter) -> void:
	var dir := signf(target.position.x - position.x)
	target.take_hit(stats, dir if dir != 0.0 else 1.0, placer if is_instance_valid(placer) else null)
	var arena := get_parent()
	if arena and arena.has_method("shake"):
		arena.effects.burst(position, Color("#ff9f43"), 22, 360.0)
		arena.effects.ring(position, Color("#ffce54"), float(stats.reach) * 1.4)
		arena.shake(6.0)
	Sfx.play("zap_heavy", 0.8, -4.0)
	queue_free()


func _draw() -> void:
	var col := Color("#ff9f43")
	var fade := clampf((EmitterDB.MINE_LIFE - t) / 1.0, 0.2, 1.0)
	if armed():
		draw_arc(Vector2.ZERO, float(stats.reach), PI, TAU, 24, Color(col, 0.18 * fade), 2.0, true)
	draw_rect(Rect2(-14, -8, 28, 8), Color("#3d4676", fade))
	draw_circle(Vector2(0, -8), 9, Color(col, fade))
	var blink := armed() and int(t * (8.0 if t > EmitterDB.MINE_LIFE - 2.0 else 3.0)) % 2 == 0
	draw_circle(Vector2(0, -10), 3.5, led if blink else Color("#26305a"))
