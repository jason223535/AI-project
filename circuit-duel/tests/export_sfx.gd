extends SceneTree
## 把程序化音效輸出成 WAV 試聽：godot --headless --path . -s tests/export_sfx.gd -- <output_dir>

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://sfx"
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var bank := SfxBank.build()
	print("synth time: %d ms" % (Time.get_ticks_msec() - t0))
	for k in bank:
		var w: AudioStreamWAV = bank[k]
		w.save_to_wav(out.path_join(k + ".wav"))
		print("  %-10s %.2fs" % [k, w.get_length()])
	quit()
