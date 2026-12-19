extends Node
## Autoload "Game"：玩家配裝、關卡進度、存讀檔 (user://save.json)。
## Steam 版之後可在此接 Steam Cloud / 成就；手機版同一份存檔格式。

const SAVE_PATH := "user://save.json"

const STAGES := [
	{"name": "Spark Bot", "color": "#ff6b6b", "ai": 0.25, "weapons": [
		{"name": "Zapper", "parts": ["bat_9v", "res_2"]},
		{"name": "Blinker", "parts": ["bat_3v", "led"]},
	]},
	{"name": "Coil Knight", "color": "#ac92ec", "ai": 0.5, "weapons": [
		{"name": "Coil Lance", "parts": ["bat_9v", "inductor", "res_2"]},
		{"name": "Piercer", "parts": ["bat_9v", "diode", "bat_3v"]},
	]},
	{"name": "Overvolt Titan", "color": "#ff9f43", "ai": 0.8, "weapons": [
		{"name": "Titan Cannon", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
		{"name": "Surge Bank", "parts": ["bat_9v", "bat_9v", "cap", "fuse"]},
	]},
]

var weapons: Array = []
var stage := 0
var cleared := 0
var sound_on := true


func _ready() -> void:
	load_game()
	Sfx.set_enabled(sound_on)


func default_weapons() -> Array:
	return [
		{"name": "Pocket Zapper", "parts": ["bat_9v"]},
		{"name": "Flashbang", "parts": ["bat_3v", "bat_3v", "led"]},
	]


func current_enemy() -> Dictionary:
	return STAGES[clampi(stage, 0, STAGES.size() - 1)]


func on_battle_won() -> void:
	cleared = maxi(cleared, stage + 1)
	stage = mini(stage + 1, STAGES.size() - 1)
	save_game()


func all_cleared() -> bool:
	return cleared >= STAGES.size()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"version": 1, "weapons": weapons,
		"stage": stage, "cleared": cleared, "sound": sound_on}, "\t"))


func load_game() -> void:
	weapons = default_weapons()
	stage = 0
	cleared = 0
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	if data.get("weapons") is Array and data.weapons.size() == 2:
		weapons = data.weapons
	stage = int(data.get("stage", 0))
	cleared = int(data.get("cleared", 0))
	sound_on = bool(data.get("sound", true))
