extends Node
## 手繪角色各動作截圖（左右兩個 Volt，檢查翻轉與落地位置）。
## xvfb-run ... godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/sprite_shots.tscn -- <outdir>

const SHOTS := ["idle", "run", "run2", "jump", "fall", "dash", "guard", "gun", "tesla", "baton", "hurt", "fly", "down", "super", "ko"]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var w := [{"name": "g", "parts": ["bat_9v", "bat_9v", "res_2"], "emitter": "gun"}]
	var a := Arena.new()
	a.setup({"mode": "demo", "arena": "lab", "time_limit": 99.0,
		"p1": {"name": "Volt", "tag": "P1", "color": Color("#4ecdc4"), "weapons": w, "controller": FighterController.new()},
		"p2": {"name": "Volt", "tag": "P2", "color": Color("#ff6b6b"), "weapons": w, "controller": FighterController.new()}})
	add_child(a)
	while a.locked:
		await get_tree().physics_frame
	get_tree().paused = true       # 只看畫面：直接設定狀態再重畫
	for s in SHOTS:
		for f: Fighter in a.fighters:
			var left: bool = f == a.fighters[0]
			f.position = Vector2(560 if left else 720, Arena.FLOOR_Y)
			f.facing = 1 if left else -1
			f.velocity = Vector2.ZERO
			f.recoil = 0.0; f.windup = 0.0; f.windup_stats = {}; f.swing_t = 0.0; f.tesla_t = 0.0
			f.hitstun = 0.0; f.flash = 0.0; f.down_pending = false; f.down_t = 0.0; f.dash_t = 0.0
			f.guarding = false; f.held = "gun"; f.overdrive.state = "idle"; f._trail.clear()
			match s:
				"run", "run2":
					f.velocity.x = 330.0 * f.facing
					f.run_phase = 0.0 if s == "run" else 5.0
				"jump", "fall":
					f.position.y -= 110.0
					f.velocity.y = 60.0
					f.move_and_slide()       # 更新 is_on_floor()
					f.velocity.y = -500.0 if s == "jump" else 500.0
				"dash":
					f.dash_t = 0.1
					for i in 4:
						f._trail.append({"p": f.position - Vector2(f.facing * 24.0 * (i + 1), 0), "age": 0.03 * i, "fr": SpriteArt.frame(f), "face": f.facing})
				"guard": f.guarding = true
				"gun": f.recoil = 0.9
				"tesla": f.held = "tesla"; f.tesla_t = 0.2
				"baton":
					f.held = "baton"
					if left: f.windup = 0.1
					else: f.swing_t = 0.1
				"hurt":
					f.hitstun = 0.3
					f.flash = 0.0 if left else 0.1
				"fly": f.down_pending = true
				"down": f.down_t = 0.4
				"super": f.overdrive.state = "warn"
				"ko": f.ko = true; f.ko_t = 1.0
			f.queue_redraw()
			f.overdrive.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("s_%s.png" % s))
	get_tree().quit()
