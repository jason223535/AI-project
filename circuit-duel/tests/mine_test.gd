extends Node
## 地雷落點回歸測試：在每個場地、各位置往左右丟，3 秒後必須都停在地圖內的地板/平台上。
## 也測 Arena 被平移/縮放（瀏覽器視窗非 16:9 時）的情況——曾因本地/全域座標混用掉出地圖。
## godot --headless --path . --fixed-fps 60 res://tests/mine_test.tscn

var failures := 0


func _ready() -> void:
	for variant in [[Vector2.ZERO, 1.0], [Vector2(37, 115), 0.85]]:
		await _run(variant[0], variant[1])
	print("MINE TEST %s (%d bad)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _run(offset: Vector2, sc: float) -> void:
	for arena_id in ["lab", "substation", "datacenter"]:
		var a := Arena.new()
		a.setup({"sim": true, "time_limit": 99.0, "arena": arena_id,
			"p1": {"name": "A", "tag": "P1", "color": Color.CYAN, "weapons": [{"name": "m", "parts": ["bat_9v"], "emitter": "mine"}], "controller": FighterController.new()},
			"p2": {"name": "B", "tag": "P2", "color": Color.RED, "weapons": [{"name": "m", "parts": ["bat_9v"]}], "controller": FighterController.new()}})
		add_child(a)
		a.position = offset
		a.scale = Vector2(sc, sc)
		await get_tree().physics_frame
		var f: Fighter = a.fighters[0]
		a.fighters[1].position = Vector2(-5000, 0)   # 對手移開，不觸發
		var s: Dictionary = f.weapons[0].stats
		var starts := [Vector2(40, 620), Vector2(1240, 620), Vector2(640, 620), Vector2(325, 455), Vector2(640, 300), Vector2(640, 200), Vector2(100, 100)]
		var mines: Array = []
		for p in starts:
			for face in [-1, 1]:
				f.position = p
				f.facing = face
				var m := Mine.new()
				m.setup(f, s, p + Vector2(face * 26.0, -50.0), Vector2(face * 430.0, -520.0))
				a.add_child(m)
				mines.append([p, face, m])
		for i in 180:
			await get_tree().physics_frame
		for e in mines:
			if not is_instance_valid(e[2]):
				failures += 1
				print("  BAD %s offset %s: from %s face %d -> fell out" % [arena_id, offset, e[0], e[1]])
				continue
			var m: Mine = e[2]
			var ok: bool = m.landed and m.position.x >= 0 and m.position.x <= 1280 and m.position.y <= 621
			if not ok:
				failures += 1
				print("  BAD %s offset %s: from %s face %d -> %s landed=%s" % [arena_id, offset, e[0], e[1], m.position.round(), m.landed])
		a.queue_free()
		await get_tree().process_frame
	print("  offset %s scale %.2f checked" % [offset, sc])
