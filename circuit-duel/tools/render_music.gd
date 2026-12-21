extends SceneTree
## 離線產生背景音樂：godot --headless --path . -s res://tools/render_music.gd
## 輸出 assets/music/<name>.wav（PCM）；匯入設定 (.import) 壓成 QOA 並設為循環。

func _init() -> void:
	for n in MusicBank.names():
		var t := Time.get_ticks_msec()
		var buf := MusicBank.render(n)
		var w := MusicBank.to_wav(buf)
		var path := "res://assets/music/%s.wav" % n
		w.save_to_wav(path)
		print("%s: %.1f s audio, rendered in %d ms -> %s" % [n, buf.size() / float(MusicBank.RATE), Time.get_ticks_msec() - t, path])
	quit()
