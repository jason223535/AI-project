class_name Run
extends RefCounted
## 電路遠征（Roguelite 原型）：一輪 5 個房間，血量帶著走，倒下就結束。
## 出發前與每清完一個房間，三選一：元件（裝進其中一把武器）、輸出裝置、強化模組或維修。
## 武器從只有一顆 9V 電池開始，邊打邊組；遠征中沒有預算上限，但過載照樣會反噬。
## 純資料與規則，不碰場景（tests/run_tests.gd 直接測）。

const ROOMS := 5
const MAX_PARTS := Circuit.MAX_SLOTS
const FREE_BUDGET := 99
const ROOM_HEAL := 0.3            # 每清一間自動維修（最大血量比例）
const REPAIR := 0.4

## 小怪：血少、招式單純。hp = 相對玩家基本血量的倍率。
const MOBS := {
	"spark": {"name": "Spark Bot", "color": "#ff6b6b", "ai": 0.2, "hp": 0.2, "dmg": 0.4, "mob": true,
		"style": {"range": [170, 340], "guard": 0.0, "jump": 0.3},
		"weapons": [{"name": "Zapper", "parts": ["bat_3v", "bat_3v"]}]},
	"grunt": {"name": "Solder Grunt", "color": "#ff9f43", "ai": 0.25, "hp": 0.27, "dmg": 0.4, "mob": true,
		"style": {"range": [60, 130], "guard": 0.0, "jump": 0.3},
		"weapons": [{"name": "Hot Iron", "parts": ["bat_9v", "res_2"], "emitter": "baton"}]},
	"drone": {"name": "Scrap Drone", "color": "#5d9cec", "ai": 0.3, "hp": 0.16, "dmg": 0.4, "mob": true,
		"style": {"range": [330, 560], "guard": 0.0, "jump": 0.8},
		"weapons": [{"name": "Pulse", "parts": ["bat_9v", "res_2"]}]},
}
## 房間配置：waves = 一波一波出現的小怪；elite / boss = 從 Game.STAGES 抽一個單挑。
const PLAN := [
	{"kind": "mob", "title": "Scrap Patrol", "waves": [["spark", "spark"], ["spark", "grunt"]]},
	{"kind": "mob", "title": "Assembly Line", "waves": [["grunt", "drone"], ["spark", "grunt", "drone"]]},
	{"kind": "elite", "title": "Elite", "pool": [1, 3, 7], "hp": 0.6, "ai": 0.8},
	{"kind": "mob", "title": "Overrun", "waves": [["grunt", "grunt", "drone"], ["spark", "drone", "drone"], ["grunt", "spark"]]},
	{"kind": "boss", "title": "BOSS", "pool": [2, 5, 8], "hp": 0.75, "ai": 0.85},
]
## 強化模組
const MODS := {
	"pack": {"name": "Bigger Battery Pack", "desc": "+40 max HP and repair 40.", "color": "#7bd389"},
	"charger": {"name": "Fast Charger", "desc": "Energy recharges 35% faster.", "color": "#4ef0ff"},
	"gauntlet": {"name": "Overclocked Gauntlets", "desc": "Combo hits deal 30% more damage.", "color": "#fff3c4"},
	"bank": {"name": "Capacitor Bank", "desc": "Super gauge fills 40% faster.", "color": "#ffd23f"},
}

var room := 0
var max_hp := Fighter.MAX_HP
var hp := Fighter.MAX_HP
var weapons: Array = []
var mods := {"regen": 1.0, "melee": 1.0, "charge": 1.0}
var taken: Array = []            # 拿過的獎勵名稱（結算顯示）
var started := false          # 出發前先選一個起始獎勵
var over := false
var won := false
var rng := RandomNumberGenerator.new()
var _picks: Array = []           # 這一輪的菁英 / Boss


func _init(rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	weapons = [
		{"name": "Weapon 1", "parts": ["bat_9v"], "emitter": "gun", "budget": FREE_BUDGET},
		{"name": "Weapon 2", "parts": ["bat_9v"], "emitter": "baton", "budget": FREE_BUDGET},
	]
	for r in PLAN:
		_picks.append(r.pool[rng.randi() % r.pool.size()] if r.has("pool") else -1)


func is_last() -> bool:
	return room >= ROOMS - 1


## 目前房間：{kind, title, waves: [[敵人定義, ...], ...], boss: bool}
func current_room() -> Dictionary:
	var r: Dictionary = PLAN[clampi(room, 0, ROOMS - 1)]
	var out := {"kind": r.kind, "title": r.title, "waves": [], "boss": r.kind == "boss"}
	if r.has("waves"):
		for w in r.waves:
			var wave: Array = []
			for id in w:
				wave.append(MOBS[id])
			out.waves.append(wave)
	else:
		var st: Dictionary = Game.STAGES[_picks[room]].duplicate()
		st.hp = float(st.get("hp", 1.0)) * float(r.hp)
		st.ai = float(st.ai) * float(r.ai)
		if r.kind != "boss":
			st.erase("special")
		out.title = st.name
		out.waves.append([st])
	return out


func stats(k: int, parts: Array = [], emitter: String = "") -> Dictionary:
	var w: Dictionary = weapons[k]
	return Circuit.analyze(parts if not parts.is_empty() else w.parts, emitter if emitter != "" else w.get("emitter", "gun"), FREE_BUDGET)


## 清完一個房間：記下血量、自動維修一點。回傳 true = 整輪通關。
func room_cleared(hp_left: float) -> bool:
	hp = minf(max_hp, maxf(1.0, hp_left) + max_hp * ROOM_HEAL)
	if is_last():
		over = true
		won = true
		return true
	room += 1
	return false


func failed() -> void:
	over = true
	won = false


## 三選一：[元件, 元件或輸出裝置, 強化或維修]。每項 {type, id}。
func offers() -> Array:
	var out: Array = []
	var hot := false           # 有武器正在過載 → 多給限流/保護元件
	for k in weapons.size():
		hot = hot or stats(k).overload
	var pool: Array = []
	for id in ComponentDB.ITEMS:
		var c: Dictionary = ComponentDB.ITEMS[id]
		var w := 3
		if c.kind == "protect" or c.has("r"):
			w = 5 if hot else 1
		for i in w:
			pool.append(id)
	var first: String = pool[rng.randi() % pool.size()]
	out.append({"type": "part", "id": first})
	if rng.randf() < 0.3:
		var ems: Array = EmitterDB.all_ids()
		out.append({"type": "emitter", "id": ems[rng.randi() % ems.size()]})
	else:
		var second := first
		while second == first or ComponentDB.ITEMS[second].kind == ComponentDB.ITEMS[first].kind and ComponentDB.ITEMS[first].kind == "source":
			second = pool[rng.randi() % pool.size()]
		out.append({"type": "part", "id": second})
	if hp < max_hp * 0.55 and rng.randf() < 0.7:
		out.append({"type": "repair", "id": "repair"})
	else:
		var ids: Array = MODS.keys()
		out.append({"type": "mod", "id": ids[rng.randi() % ids.size()]})
	return out


## 這個獎勵能不能裝到武器 k（元件：還有空位；輸出裝置：不是同一種）。
func can_apply(o: Dictionary, k: int) -> bool:
	match o.type:
		"part":
			return weapons[k].parts.size() < MAX_PARTS
		"emitter":
			return weapons[k].get("emitter", "gun") != o.id
	return true


## 裝上之後的數值（預覽用）；不適用於強化與維修。
func preview(o: Dictionary, k: int) -> Dictionary:
	var w: Dictionary = weapons[k]
	if o.type == "part":
		return stats(k, w.parts + [o.id])
	if o.type == "emitter":
		return stats(k, w.parts, o.id)
	return stats(k)


func apply(o: Dictionary, k: int = 0) -> void:
	started = true
	match o.type:
		"part":
			weapons[k].parts = weapons[k].parts + [o.id]
			taken.append(ComponentDB.ITEMS[o.id].name)
		"emitter":
			weapons[k].emitter = o.id
			taken.append(EmitterDB.ITEMS[o.id].name)
		"repair":
			hp = minf(max_hp, hp + max_hp * REPAIR)
			taken.append("Repair")
		"mod":
			taken.append(MODS[o.id].name)
			match o.id:
				"pack":
					max_hp += 40.0
					hp = minf(max_hp, hp + 40.0)
				"charger":
					mods.regen *= 1.35
				"gauntlet":
					mods.melee *= 1.3
				"bank":
					mods.charge *= 1.4


## AI / 測試用：選一個看起來最划算的獎勵並套用。
func auto_pick() -> void:
	var best := {}
	var best_k := 0
	var best_score := -INF
	for o in offers():
		for k in (weapons.size() if o.type in ["part", "emitter"] else 1):
			if not can_apply(o, k):
				continue
			var score := 6.0
			if o.type == "repair":
				score = 30.0 * (1.0 - hp / max_hp)
			elif o.type in ["part", "emitter"]:
				var a := stats(k)
				var b := preview(o, k)
				score = (b.damage - a.damage) - (b.backfire - a.backfire) * 1.2 - (b.energy - a.energy) \
					+ (b.tags.size() - a.tags.size()) * 5.0
				if b.energy > Fighter.MAX_ENERGY:
					score = -99.0
			if score > best_score:
				best_score = score
				best = o
				best_k = k
	if not best.is_empty():
		apply(best, best_k)
