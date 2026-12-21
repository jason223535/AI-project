extends Node
## Autoload "Sfx"：音效播放器池。
## Sfx.play("hit", pitch, volume_db)；所有 Button 按下自動播放 click。
## 背景音樂：Sfx.play_music("menu" / "battle" / "boss")，換曲交叉淡入淡出；duck_music() 結算時壓低。

const POOL := 14

var enabled := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()

const MUSIC_DB := -10.0          # 音樂比音效小聲，避免蓋掉打擊感
const MUSIC_DUCK_DB := -20.0
const FADE := 0.8
var music_name := ""
var _music: Array[AudioStreamPlayer] = []   # 兩台輪流，做交叉淡化
var _music_i := 0
var music_enabled := true
var _tweens := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_streams = SfxBank.build()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		add_child(m)
		_music.append(m)


func set_enabled(on: bool) -> void:
	enabled = on
	AudioServer.set_bus_mute(0, not on)


## jitter：隨機微調音高，避免連發時聽起來像機關槍錄音。
func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0, jitter: float = 0.06) -> void:
	if not enabled or not _streams.has(sound):
		return
	var p := _pick()
	p.stream = _streams[sound]
	p.pitch_scale = clampf(pitch * _rng.randf_range(1.0 - jitter, 1.0 + jitter), 0.3, 3.0)
	p.volume_db = volume_db
	p.play()


func _pick() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	_next = (_next + 1) % POOL   # 全滿：覆蓋最舊的
	return _players[_next]


func _on_node_added(n: Node) -> void:
	if n is BaseButton:
		(n as BaseButton).pressed.connect(func(): play("click", 1.0, -6.0, 0.02))


## 切換背景音樂；同一首則只恢復音量（例如從結算畫面按「再戰」）。
func play_music(song: String) -> void:
	var cur := _music[_music_i]
	if song == music_name and cur.playing:
		_fade(cur, MUSIC_DB, 0.3)
		return
	var path := "res://assets/music/%s.wav" % song
	if not ResourceLoader.exists(path):
		return
	music_name = song
	_fade(cur, -80.0, FADE, true)
	_music_i = 1 - _music_i
	var nxt := _music[_music_i]
	nxt.stream = load(path)
	nxt.pitch_scale = 1.0
	nxt.volume_db = -40.0
	nxt.play()
	nxt.stream_paused = not music_enabled
	_fade(nxt, MUSIC_DB, FADE * 0.6)


func set_music_enabled(on: bool) -> void:
	music_enabled = on
	for m in _music:
		m.stream_paused = not on


func duck_music(on: bool = true) -> void:
	_fade(_music[_music_i], MUSIC_DUCK_DB if on else MUSIC_DB, 0.5)


## 緊張時刻：音樂加快（pitch 一起變高，聽起來更急）；false 還原。
func music_intensity(on: bool) -> void:
	for m in _music:
		var tw := create_tween()
		tw.tween_property(m, "pitch_scale", 1.08 if on else 1.0, 0.6)


func stop_music() -> void:
	music_name = ""
	_fade(_music[_music_i], -80.0, FADE, true)


func _fade(p: AudioStreamPlayer, db: float, t: float, stop_after: bool = false) -> void:
	# 同一台播放器只留一個淡化：快速連續換曲時，舊的「淡出後停止」不能停掉新曲
	var old: Tween = _tweens.get(p)
	if old and old.is_valid():
		old.kill()
	var tw := create_tween()
	_tweens[p] = tw
	tw.set_ignore_time_scale(true)   # K.O. 慢動作時淡化速度不變
	tw.tween_property(p, "volume_db", db, t)
	if stop_after:
		tw.tween_callback(p.stop)
