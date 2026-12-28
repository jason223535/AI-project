extends Node
## 元件風暴截圖：自動玩家快轉到指定秒數後存圖。
## xvfb-run ... godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tests/swarm_shots.tscn -- <輸出資料夾>

func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	I18n.lang = "zh_TW"
	var Swarm: GDScript = load("res://scripts/swarm/swarm.gd")
	var s: Control = Swarm.new()
	s.auto = true
	s.auto_stage = 1
	s.rng.seed = 11
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(s)
	Engine.time_scale = 6.0
	for mark in [8, 60, 246]:
		while s.time < mark and s.state == "play":
			s.hp = maxf(s.hp, 60.0)          # 截圖用：不讓自動玩家死掉
			await get_tree().process_frame
		Engine.time_scale = 1.0
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/swarm_%03d.png" % [out, mark])
		Engine.time_scale = 6.0
	Engine.time_scale = 1.0
	s.auto = false
	s.pending_levels = 1
	s.xp = 0
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/swarm_levelup.png" % out)
	s.hp = 0.0
	s.state = "play"
	s._close_overlay()
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/swarm_lost.png" % out)
	print("SHOTS done state=", s.state)
	get_tree().quit()
