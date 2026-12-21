extends Node2D
## 角色外型一覽（開發用）：xvfb-run godot --path . res://tests/roster.tscn -- <out.png>

func _ready() -> void:
	var names := ["Volt", "Ampere", "Training Bot", "Spark Bot", "Coil Knight", "Relay Warden",
		"Arc Welder", "Line Sniper", "Overvolt Titan", "Ripple Drone", "Choke Mk.II", "Mainframe"]
	var cols := ["#4ecdc4", "#ff9f43", "#8a93b8"]
	for e in Game.STAGES:
		cols.append(e.color)
	var bg := ColorRect.new()
	bg.color = Color("#070b14")
	bg.size = Vector2(1280, 720)
	add_child(bg)
	for i in names.size():
		var f := Fighter.new()
		f.setup(names[i], "", Color(cols[i]), [], FighterController.new(), 1)
		f.position = Vector2(100 + (i % 6) * 216, 290 + (i / 6) * 330)
		add_child(f)
		f.set_physics_process(false)
		var l := Label.new()
		l.text = names[i]
		l.position = f.position + Vector2(-60, 12)
		l.size = Vector2(120, 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "user://roster.png")
	get_tree().quit()
