class_name DeckRun
extends RefCounted
## 電路牌組：一輪的進度（牌組、血量、模組、走到第幾站）。純資料與規則。
## 路線：戰鬥 → 戰鬥 → 菁英 → 工作台 → 雙敵戰鬥 → Boss。
## 戰鬥後三選一拿新卡；菁英後多選一個模組；工作台可維修或拆掉一張卡。

const NODES := [
	{"kind": "fight", "pool": [["mite"], ["wire"]]},
	{"kind": "fight", "pool": [["crawler"], ["beetle"]]},
	{"kind": "elite", "pool": [["sentinel"], ["golem"]]},
	{"kind": "bench"},
	{"kind": "fight", "pool": [["mite", "wire"], ["crawler", "mite"], ["wire", "beetle"]]},
	{"kind": "boss", "pool": [["core"]]},
]
const WIN_HEAL := 10
const BENCH_HEAL := 0.4

var rng := RandomNumberGenerator.new()
var node := 0
var hp := 60
var max_hp := 60
var deck: Array = []
var relics: Array = []
var pending: Array = []      # 這一站打完後還要顯示的畫面："relic" / "card"
var over := false
var won := false
var _enemy_pick: Array = []


func _init(rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	deck = CardDB.STARTER.duplicate()
	for n: Dictionary in NODES:
		_enemy_pick.append(n.pool[rng.randi() % n.pool.size()] if n.has("pool") else [])


func kind() -> String:
	return NODES[node].kind


func enemy_ids() -> Array:
	return _enemy_pick[node]


func make_battle() -> DeckBattle:
	var b := DeckBattle.new()
	b.setup(deck, enemy_ids(), hp, max_hp, relics, rng.randi() & 0x7fffffff)
	return b


## 打贏：記血量、補一點血、排好獎勵畫面。回傳 true = 整輪通關。
func battle_won(hp_left: int) -> bool:
	hp = mini(max_hp, hp_left + WIN_HEAL)
	if node >= NODES.size() - 1:
		over = true
		won = true
		return true
	pending = ["relic", "card"] if kind() == "elite" else ["card"]
	return false


func battle_lost() -> void:
	over = true
	won = false


## 這一站的事都做完了 → 往下一站。
func advance() -> void:
	node += 1


func card_offers() -> Array:
	var by_rar := {1: [], 2: [], 3: []}
	for id: String in CardDB.CARDS:
		var r: int = CardDB.CARDS[id].rar
		if by_rar.has(r):
			by_rar[r].append(id)
	var out: Array = []
	while out.size() < 3:
		var x := rng.randf()
		var pool: Array = by_rar[3] if x < 0.12 else (by_rar[2] if x < 0.5 else by_rar[1])
		var id: String = pool[rng.randi() % pool.size()]
		if not id in out:
			out.append(id)
	return out


func relic_offers() -> Array:
	var pool: Array = []
	for id: String in CardDB.RELICS:
		if not id in relics:
			pool.append(id)
	var out: Array = []
	while out.size() < 3 and not pool.is_empty():
		var k := rng.randi() % pool.size()
		out.append(pool[k])
		pool.remove_at(k)
	return out


func add_card(id: String) -> void:
	deck.append(id)


func add_relic(id: String) -> void:
	relics.append(id)


func bench_heal() -> void:
	hp = mini(max_hp, hp + ceili(max_hp * BENCH_HEAL))


func remove_card(id: String) -> void:
	deck.erase(id)


# ---------- 模擬用的自動選擇 ----------

const CARD_VALUE := {"welder": 9, "pack": 9, "relay": 8, "transistor": 8, "nine": 7, "tesla": 6, "heater": 6, "cap": 5, "laser": 5,
	"taser": 5, "solder": 5, "heatsink": 4, "coil": 4, "motor": 4, "fuse": 3, "resistor": 1}
const RELIC_ORDER := ["slot", "bigcap", "fan", "spare", "ground", "plating"]

func auto_card() -> void:
	var offers := card_offers()
	offers.sort_custom(func(a: String, b: String): return CARD_VALUE.get(a, 0) > CARD_VALUE.get(b, 0))
	var srcs := 0
	for id: String in deck:
		if CardDB.CARDS[id].kind == "source":
			srcs += 1
	var pick: String = offers[0]
	if srcs * 3 < deck.size():        # 電源太少：優先拿電池
		for id: String in offers:
			if CardDB.CARDS[id].kind == "source":
				pick = id
				break
	if CARD_VALUE.get(pick, 0) >= 4:
		add_card(pick)


func auto_relic() -> void:
	var offers := relic_offers()
	offers.sort_custom(func(a: String, b: String): return RELIC_ORDER.find(a) < RELIC_ORDER.find(b))
	if not offers.is_empty():
		add_relic(offers[0])


func auto_bench() -> void:
	if hp < max_hp * 0.65:
		bench_heal()
	elif "aa" in deck:
		remove_card("aa")
	else:
		bench_heal()
