extends Node
## 近戰招式截圖：每招在命中後拍一張（肉眼檢查光刃與受擊姿勢）。
## xvfb-run ... godot --rendering-driver opengl3 --path . res://tests/melee_shots.tscn -- <outdir>

const SHOTS := ["g1", "g2", "g3", "g4", "down", "up", "a1", "a3"]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var gun := [{"name": "g", "parts": ["bat_9v", "bat_9v", "res_2"], "emitter": "gun"}]
	var c := FighterController.new()
	var a := Arena.new()
	a.setup({"mode": "demo", "arena": "lab", "time_limit": 99.0,
		"p1": {"name": "Volt", "tag": "P1", "color": Color("#4ecdc4"), "weapons": gun, "controller": c},
		"p2": {"name": Game.STAGES[1].name, "tag": "CPU", "color": Color("#ff6b6b"), "weapons": gun, "controller": FighterController.new()}})
	add_child(a)
	while a.locked:
		await get_tree().physics_frame
	var p: Fighter = a.fighters[0]
	var o: Fighter = a.fighters[1]
	p.position = Vector2(560, Arena.FLOOR_Y - 2)
	o.position = Vector2(625, Arena.FLOOR_Y - 2)
	for i in 40:
		await get_tree().physics_frame
	for s in SHOTS:
		var n := 0
		if s in ["g1", "up"]:
			p.position = Vector2(560, Arena.FLOOR_Y - 2)
			o.position = Vector2(625, Arena.FLOOR_Y - 2)
			for i in 60:
				await get_tree().physics_frame
		while n < 200:
			c.attack = s != "down" and not (p.melee.id == s)
			c.down = s == "up"
			c.jump = s == "a1" and p.is_on_floor() and p.melee.hit
			await get_tree().physics_frame
			n += 1
			if s == "down" and o.down_t > 0.0 and o.down_t < 0.35:
				break
			if p.melee.id == s and p.melee.hit and a.frozen <= 0.0:
				break
		c.attack = false
		c.down = false
		c.jump = false
		get_tree().paused = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("m_%s.png" % s))
		print(s, " frames ", n)
		get_tree().paused = false
	get_tree().quit()
