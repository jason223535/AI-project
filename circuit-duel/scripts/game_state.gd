extends Node
## Autoload "Game"：玩家配裝、關卡進度、存讀檔 (user://save.json)。
## Steam 版之後可在此接 Steam Cloud / 成就；手機版同一份存檔格式。

const SAVE_PATH := "user://save.json"
const FONT_PATH := "res://assets/fonts/NotoSansTC-Game.ttf"

## 9 關，3 個場地各 3 關，每場地最後一關是 Boss（hp 倍率）。
## ai = 難度 0~1；style = AI 個性（見 AIController）
const STAGES := [
	{"name": "Spark Bot", "arena": "lab", "color": "#ff6b6b", "ai": 0.25, "hp": 1.0,
		"style": {"range": [230, 470], "guard": 0.2, "jump": 0.4},
		"weapons": [
			{"name": "Zapper", "parts": ["bat_9v", "res_2"]},
			{"name": "Blinker", "parts": ["bat_3v", "led"]},
		]},
	{"name": "Coil Knight", "arena": "lab", "color": "#ac92ec", "ai": 0.4, "hp": 1.0,
		"style": {"range": [140, 300], "guard": 0.3, "jump": 0.5},
		"weapons": [
			{"name": "Coil Lance", "parts": ["bat_9v", "inductor", "res_2"]},
			{"name": "Piercer", "parts": ["bat_9v", "diode", "bat_3v"]},
		]},
	{"name": "Relay Warden", "arena": "lab", "color": "#f6bb42", "ai": 0.5, "hp": 1.3, "boss": true,
		"style": {"range": [260, 480], "guard": 0.8, "jump": 0.3},
		"weapons": [
			{"name": "Breaker", "parts": ["bat_9v", "bat_9v", "res_2", "diode"]},
			{"name": "Strobe Bank", "parts": ["bat_9v", "cap", "fuse", "led"]},
		]},
	{"name": "Arc Welder", "arena": "substation", "color": "#ff9f43", "ai": 0.5, "hp": 1.0,
		"style": {"range": [120, 260], "guard": 0.2, "jump": 0.8},
		"weapons": [
			{"name": "Welding Arc", "parts": ["bat_24v", "res_5", "fuse"]},
			{"name": "Choke Coil", "parts": ["bat_9v", "inductor", "inductor"]},
		]},
	{"name": "Line Sniper", "arena": "substation", "color": "#a0d468", "ai": 0.68, "hp": 1.0,
		"style": {"range": [400, 680], "guard": 0.5, "jump": 0.5},
		"weapons": [
			{"name": "HV Rail", "parts": ["bat_24v", "res_2", "heatsink", "diode"]},
			{"name": "Line Tap", "parts": ["bat_9v", "bat_9v", "res_2", "inductor"]},
		]},
	{"name": "Overvolt Titan", "arena": "substation", "color": "#e9573f", "ai": 0.7, "hp": 1.4, "boss": true,
		"style": {"range": [260, 500], "guard": 0.5, "jump": 0.4},
		"weapons": [
			{"name": "Titan Cannon", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
			{"name": "Surge Bank", "parts": ["bat_9v", "bat_9v", "cap", "fuse"]},
		]},
	{"name": "Ripple Drone", "arena": "datacenter", "color": "#5d9cec", "ai": 0.65, "hp": 1.0,
		"style": {"range": [380, 640], "guard": 0.2, "jump": 0.9},
		"weapons": [
			{"name": "Ripple Gun", "parts": ["bat_9v", "bat_9v", "cap", "heatsink"]},
			{"name": "Glint", "parts": ["bat_9v", "led", "diode"]},
		]},
	{"name": "Choke Mk.II", "arena": "datacenter", "color": "#967adc", "ai": 0.75, "hp": 1.0,
		"style": {"range": [120, 280], "guard": 0.4, "jump": 0.6},
		"weapons": [
			{"name": "Flux Hammer", "parts": ["bat_24v", "inductor", "res_2", "heatsink"]},
			{"name": "Flicker", "parts": ["bat_9v", "bat_9v", "fuse", "led"]},
		]},
	{"name": "Mainframe", "arena": "datacenter", "color": "#ec87c0", "ai": 0.8, "hp": 1.4, "boss": true,
		"style": {"range": [260, 520], "guard": 0.6, "jump": 0.5},
		"weapons": [
			{"name": "Core Laser", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
			{"name": "Daemon", "parts": ["bat_9v", "bat_9v", "res_2", "diode", "led"]},
		]},
]

## 元件解鎖：清除第 N 關後可用（0 = 一開始就有）。
const UNLOCKS := {
	"bat_3v": 0, "bat_9v": 0, "res_2": 0, "res_5": 0, "led": 0, "fuse": 0,
	"diode": 1, "cap": 2, "heatsink": 3, "inductor": 4, "bat_24v": 5, "transistor": 6,
}

var weapons: Array = []
var stage := 0
var cleared := 0
var sound_on := true


func _ready() -> void:
	_setup_font()
	load_game()
	Sfx.set_enabled(sound_on)


## 全域字型：裁剪過的 Noto Sans TC（中英文共用）。project.godot 的 gui/theme/custom_font 也指向它。
## 桌機/手機另外以系統 CJK 字型補字（玩家自己輸入的罕見字）；網頁版沒有系統字型可用。
func _setup_font() -> void:
	var f: Font = load(FONT_PATH)
	if f == null:
		return
	if not OS.has_feature("web"):
		var sys := SystemFont.new()
		sys.font_names = PackedStringArray(["Noto Sans CJK TC", "Microsoft JhengHei", "PingFang TC",
			"Heiti TC", "Noto Sans TC", "Droid Sans Fallback", "sans-serif"])
		f.fallbacks = [sys]
	ThemeDB.fallback_font = f


func default_weapons() -> Array:
	return [
		{"name": "Pocket Zapper", "parts": ["bat_9v"]},
		{"name": "Flashbang", "parts": ["bat_3v", "bat_3v", "led"]},
	]


func current_enemy() -> Dictionary:
	return STAGES[clampi(stage, 0, STAGES.size() - 1)]


## 回傳這場勝利新解鎖的元件 id。
func on_battle_won() -> Array:
	var before := cleared
	cleared = maxi(cleared, stage + 1)
	stage = mini(stage + 1, STAGES.size() - 1)
	save_game()
	var newly: Array = []
	for id in UNLOCKS:
		if UNLOCKS[id] > before and UNLOCKS[id] <= cleared:
			newly.append(id)
	return newly


func is_unlocked(id: String) -> bool:
	return int(UNLOCKS.get(id, 0)) <= cleared


func stage_unlocked(i: int) -> bool:
	return i <= cleared


func stage_title(i: int) -> String:
	var st: Dictionary = STAGES[i]
	return "%s%s - %s" % [I18n.t("Stage %d") % (i + 1), "  " + I18n.t("BOSS") if st.get("boss", false) else "",
		I18n.t(ArenaLayouts.get_layout(st.arena).name)]


func all_cleared() -> bool:
	return cleared >= STAGES.size()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify({"version": 1, "weapons": weapons,
		"stage": stage, "cleared": cleared, "sound": sound_on, "lang": I18n.lang}, "\t"))


func load_game() -> void:
	weapons = default_weapons()
	stage = 0
	cleared = 0
	I18n.lang = I18n.detect()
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
	var lang := str(data.get("lang", I18n.lang))
	if lang in I18n.LANGS:
		I18n.lang = lang
