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
	{"name": "Coil Knight", "arena": "lab", "color": "#ac92ec", "ai": 0.3, "hp": 1.0,
		"style": {"range": [140, 300], "guard": 0.3, "jump": 0.5},
		"weapons": [
			{"name": "Coil Lance", "parts": ["bat_9v", "inductor", "res_2"], "emitter": "baton"},
			{"name": "Piercer", "parts": ["bat_9v", "diode"]},
		]},
	{"name": "Relay Warden", "arena": "lab", "color": "#f6bb42", "ai": 0.5, "hp": 1.2, "boss": true, "special": "slam",
		"style": {"range": [260, 480], "guard": 0.8, "jump": 0.3},
		"weapons": [
			{"name": "Breaker", "parts": ["bat_9v", "bat_9v", "res_2", "diode"], "emitter": "baton"},
			{"name": "Strobe Bank", "parts": ["bat_9v", "cap", "fuse", "led"]},
		]},
	{"name": "Arc Welder", "arena": "substation", "color": "#ff9f43", "ai": 0.36, "hp": 1.0,
		"style": {"range": [120, 260], "guard": 0.2, "jump": 0.8},
		"weapons": [
			{"name": "Welding Arc", "parts": ["bat_24v", "res_5", "fuse"], "emitter": "baton"},
			{"name": "Choke Coil", "parts": ["bat_9v", "inductor", "inductor"], "emitter": "tesla"},
		]},
	{"name": "Line Sniper", "arena": "substation", "color": "#a0d468", "ai": 0.68, "hp": 1.0,
		"style": {"range": [400, 680], "guard": 0.5, "jump": 0.5},
		"weapons": [
			{"name": "HV Rail", "parts": ["bat_24v", "res_2", "heatsink", "diode"]},
			{"name": "Line Tap", "parts": ["bat_9v", "bat_9v", "res_2", "inductor"], "emitter": "mine"},
		]},
	{"name": "Overvolt Titan", "arena": "substation", "color": "#e9573f", "ai": 0.75, "hp": 1.5, "boss": true, "special": "beam",
		"style": {"range": [260, 500], "guard": 0.5, "jump": 0.4},
		"weapons": [
			{"name": "Titan Cannon", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
			{"name": "Surge Bank", "parts": ["bat_9v", "bat_9v", "heatsink", "diode"], "emitter": "tesla"},
		]},
	{"name": "Ripple Drone", "arena": "datacenter", "color": "#5d9cec", "ai": 0.55, "hp": 1.0,
		"style": {"range": [380, 640], "guard": 0.2, "jump": 0.9},
		"weapons": [
			{"name": "Ripple Gun", "parts": ["bat_9v", "bat_9v", "cap", "res_2"]},
			{"name": "Glint", "parts": ["bat_9v", "diode", "res_2"], "emitter": "mine"},
		]},
	{"name": "Choke Mk.II", "arena": "datacenter", "color": "#967adc", "ai": 0.6, "hp": 0.9,
		"style": {"range": [120, 280], "guard": 0.4, "jump": 0.6},
		"weapons": [
			{"name": "Flux Hammer", "parts": ["bat_9v", "bat_9v", "inductor", "res_2"], "emitter": "baton"},
			{"name": "Flicker", "parts": ["bat_9v", "bat_9v", "fuse", "led"], "emitter": "tesla"},
		]},
	{"name": "Mainframe", "arena": "datacenter", "color": "#ec87c0", "ai": 0.76, "hp": 1.2, "boss": true, "special": "grid",
		"style": {"range": [260, 520], "guard": 0.6, "jump": 0.5},
		"weapons": [
			{"name": "Core Laser", "parts": ["bat_24v", "res_2", "heatsink", "transistor"]},
			{"name": "Daemon", "parts": ["bat_9v", "bat_9v", "res_2", "diode", "led"], "emitter": "tesla"},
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
var music_on := true
var view_25d := true        # 場景：2.5D（原型，目前只有 PCB 實驗室）
var low_fx := false          # 畫質：低（關掉外層光暈與殘影，給效能較弱的裝置）
var howto_seen := false     # 看過新手教學（主選單不再高亮）
var tutorial_done := false  # 完成過訓練場
var swarm_best := 0        # 元件風暴：最久撐了幾秒
var swarm_kills := 0       # 元件風暴：單場最多擊殺
var swarm_wins := 0
var swarm_unlocked := 0     # 元件風暴：已解鎖到第幾關（0 起算）
var swarm_chips := 0       # 元件風暴：可花在永久強化的晶片
var swarm_meta := {"hp": 0, "dmg": 0, "spd": 0, "mag": 0, "cdr": 0}
var deck_run: DeckRun       # 進行中的電路牌組（只存在記憶體）
var deck_best := 0         # 電路牌組最佳紀錄：走過幾站
var deck_wins := 0
var run: Run                # 進行中的遠征（只存在記憶體；關掉遊戲就結束）
var run_best := 0          # 遠征最佳紀錄：清過幾個房間
var run_clears := 0        # 遠征通關次數
var unlock_all := false   # 測試開關：暫時解鎖全部關卡/元件，不改 cleared


func _ready() -> void:
	_setup_font()
	load_game()
	Sfx.set_enabled(sound_on)
	Sfx.set_music_enabled(music_on)
	Neon.low = low_fx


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
		{"name": "Stun Baton", "parts": ["bat_9v"], "emitter": "baton"},
	]


func current_enemy() -> Dictionary:
	return STAGES[clampi(stage, 0, STAGES.size() - 1)]


## 回傳這場勝利新解鎖的元件與輸出裝置名稱（英文原文，顯示時再翻譯）。
func on_battle_won() -> Array:
	var before := cleared
	cleared = maxi(cleared, stage + 1)
	stage = mini(stage + 1, STAGES.size() - 1)
	save_game()
	var newly: Array = []
	for id in UNLOCKS:
		if UNLOCKS[id] > before and UNLOCKS[id] <= cleared:
			newly.append(ComponentDB.get_item(id).name)
	for id in EmitterDB.ITEMS:
		var u: int = EmitterDB.ITEMS[id].unlock
		if u > before and u <= cleared:
			newly.append(EmitterDB.ITEMS[id].name)
	return newly


func is_unlocked(id: String) -> bool:
	return unlock_all or int(UNLOCKS.get(id, 0)) <= cleared


func emitter_unlocked(id: String) -> bool:
	return unlock_all or int(EmitterDB.get_item(id).unlock) <= cleared


func stage_unlocked(i: int) -> bool:
	return unlock_all or i <= cleared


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
		"stage": stage, "cleared": cleared, "sound": sound_on, "music": music_on, "low_fx": low_fx, "view_25d": view_25d, "lang": I18n.lang, "test_unlock_all": unlock_all,
		"howto_seen": howto_seen, "tutorial_done": tutorial_done, "run_best": run_best, "swarm_best": swarm_best, "swarm_kills": swarm_kills, "swarm_wins": swarm_wins, "swarm_chips": swarm_chips, "swarm_unlocked": swarm_unlocked, "swarm_meta": swarm_meta, "deck_best": deck_best, "deck_wins": deck_wins, "run_clears": run_clears}, "\t"))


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
	music_on = bool(data.get("music", true))
	low_fx = bool(data.get("low_fx", false))
	view_25d = bool(data.get("view_25d", true))
	unlock_all = bool(data.get("test_unlock_all", false))
	run_best = int(data.get("run_best", 0))
	swarm_best = int(data.get("swarm_best", 0))
	swarm_kills = int(data.get("swarm_kills", 0))
	swarm_wins = int(data.get("swarm_wins", 0))
	swarm_chips = int(data.get("swarm_chips", 0))
	swarm_unlocked = int(data.get("swarm_unlocked", 0))
	var sm: Dictionary = data.get("swarm_meta", {})
	for k: String in swarm_meta:
		swarm_meta[k] = int(sm.get(k, 0))
	deck_best = int(data.get("deck_best", 0))
	deck_wins = int(data.get("deck_wins", 0))
	run_clears = int(data.get("run_clears", 0))
	howto_seen = bool(data.get("howto_seen", false))
	tutorial_done = bool(data.get("tutorial_done", false))
	var lang := str(data.get("lang", I18n.lang))
	if lang in I18n.LANGS:
		I18n.lang = lang
