extends Node
## Autoload "Sfx"：音效播放器池。
## Sfx.play("hit", pitch, volume_db)；所有 Button 按下自動播放 click。

const POOL := 14

var enabled := true
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_streams = SfxBank.build()
	for i in POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)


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
