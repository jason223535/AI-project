class_name BattleEngine
extends RefCounted
## 回合制對戰規則（純邏輯）。index 0 = 玩家，1 = 敵人。
## 流程：start_turn(a) → do_action(a, act) → start_turn(b) → do_action(b, act) …
## UI 只需呼叫 player_round()，或自行逐步驅動（測試用）。

const MAX_HP := 150
const MAX_ENERGY := 12
const START_ENERGY := 6
const REGEN := 3
const RECHARGE_BONUS := 5
const GUARD_REDUCTION := 0.6
const DAZZLE_MISS := 0.35
const DOT_RATIO := 0.2
const DOT_TURNS := 2

enum Act { WEAPON_0, WEAPON_1, GUARD, RECHARGE }
enum Result { NONE = -1, PLAYER = 0, ENEMY = 1, DRAW = 2 }

var fighters: Array[Dictionary] = []
var messages: Array[String] = []
var rng := RandomNumberGenerator.new()
var turn := 1
var winner: int = Result.NONE


func setup(player_name: String, player_weapons: Array, enemy_name: String,
		enemy_weapons: Array, rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	fighters = [_make_fighter(player_name, player_weapons),
		_make_fighter(enemy_name, enemy_weapons)]
	messages.clear()
	turn = 1
	winner = Result.NONE


## weapons: Array of {"name": String, "parts": Array[String]}
func _make_fighter(fname: String, weapons: Array) -> Dictionary:
	var ws: Array = []
	for w in weapons:
		ws.append({"name": w.get("name", "Weapon"), "parts": w.get("parts", []),
			"stats": Circuit.analyze(w.get("parts", []))})
	return {
		"name": fname, "hp": MAX_HP, "energy": START_ENERGY, "weapons": ws,
		"guard": false, "dazzled": false, "burns": [], "cooldowns": [0, 0],
	}


func _log(text: String) -> void:
	messages.append(text)


## 回合開始：回能量、清除上回合的防禦、結算持續傷害、冷卻倒數。
func start_turn(idx: int) -> void:
	var f := fighters[idx]
	f.guard = false
	f.energy = mini(MAX_ENERGY, f.energy + REGEN)
	for k in f.cooldowns.size():
		f.cooldowns[k] = maxi(0, f.cooldowns[k] - 1)
	var remaining: Array = []
	for b in f.burns:
		f.hp -= b.dmg
		_log("%s takes %d back-EMF damage." % [f.name, b.dmg])
		b.turns -= 1
		if b.turns > 0:
			remaining.append(b)
	f.burns = remaining
	_check_winner(idx)


## 回傳空字串表示可用，否則為不可用原因。
func why_not(idx: int, act: int) -> String:
	var f := fighters[idx]
	if act == Act.WEAPON_0 or act == Act.WEAPON_1:
		var k := act - Act.WEAPON_0
		if k >= f.weapons.size():
			return "No weapon"
		var s: Dictionary = f.weapons[k].stats
		if not s.valid:
			return "Invalid circuit"
		if f.cooldowns[k] > 0:
			return "Recharging"
		if f.energy < s.energy:
			return "Need %d energy" % s.energy
	return ""


func do_action(idx: int, act: int) -> void:
	if winner != Result.NONE:
		return
	var f := fighters[idx]
	var foe := fighters[1 - idx]
	var reason := why_not(idx, act)
	if reason != "":
		_log("%s can't act (%s) and waits." % [f.name, reason])
		return
	match act:
		Act.GUARD:
			f.guard = true
			_log("%s wraps up in insulation (-%d%% damage)." % [f.name, int(GUARD_REDUCTION * 100)])
		Act.RECHARGE:
			f.energy = mini(MAX_ENERGY, f.energy + RECHARGE_BONUS)
			_log("%s recharges +%d energy." % [f.name, RECHARGE_BONUS])
		_:
			_attack(f, foe, act - Act.WEAPON_0)
	_check_winner(idx)


func _attack(f: Dictionary, foe: Dictionary, k: int) -> void:
	var w: Dictionary = f.weapons[k]
	var s: Dictionary = w.stats
	f.energy -= s.energy
	if s.tags.has("burst"):
		f.cooldowns[k] = 2  # 下一個自己的回合開始時減為 1 → 跳過一回合
	if f.dazzled:
		f.dazzled = false
		if rng.randf() < DAZZLE_MISS:
			_log("%s is dazzled and %s misses!" % [f.name, w.name])
			return
	var dmg: int = s.damage
	var note := ""
	if foe.guard:
		if s.tags.has("pierce"):
			note = " (pierces guard)"
		else:
			dmg = roundi(dmg * (1.0 - GUARD_REDUCTION))
			note = " (guarded)"
	foe.hp -= dmg
	_log("%s fires %s for %d damage%s." % [f.name, w.name, dmg, note])
	if s.tags.has("dot") and dmg > 0:
		var tick := maxi(1, roundi(s.damage * DOT_RATIO))
		foe.burns.append({"dmg": tick, "turns": DOT_TURNS})
	if s.tags.has("dazzle"):
		foe.dazzled = true
		_log("%s is dazzled by the LED flash." % foe.name)
	if s.backfire > 0:
		f.hp -= s.backfire
		_log("OVERLOAD! %s takes %d arc-flash backfire." % [f.name, s.backfire])


func _check_winner(actor: int) -> void:
	if winner != Result.NONE:
		return
	var a_dead: bool = fighters[actor].hp <= 0
	var b_dead: bool = fighters[1 - actor].hp <= 0
	if a_dead and b_dead:
		winner = Result.DRAW
	elif a_dead:
		winner = 1 - actor
	elif b_dead:
		winner = actor
	if winner != Result.NONE:
		_log("=== %s ===" % ("DRAW" if winner == Result.DRAW else fighters[winner].name + " WINS"))


## 簡單啟發式 AI：挑期望傷害最高、可負擔的武器；低血量時有機率防禦。
func ai_choose(idx: int) -> int:
	var f := fighters[idx]
	var foe := fighters[1 - idx]
	var best := -1
	var best_score := -INF
	for k in f.weapons.size():
		var act: int = Act.WEAPON_0 + k
		if why_not(idx, act) != "":
			continue
		var s: Dictionary = f.weapons[k].stats
		var dmg := float(s.damage)
		if foe.guard and not s.tags.has("pierce"):
			dmg *= 1.0 - GUARD_REDUCTION
		if f.dazzled:
			dmg *= 1.0 - DAZZLE_MISS
		if s.tags.has("dot"):
			dmg += s.damage * DOT_RATIO * DOT_TURNS
		var score: float = dmg - s.backfire * (2.0 if f.hp < MAX_HP * 0.3 else 1.0)
		if s.backfire >= f.hp:
			score = -INF  # 不自殺
		if score > best_score:
			best_score = score
			best = act
	if f.hp < MAX_HP * 0.35 and rng.randf() < 0.3:
		return Act.GUARD
	if best >= 0 and best_score > 0:
		return best
	return Act.RECHARGE


## 一整輪：玩家行動 → 敵人回合開始 → 敵人行動 → 玩家回合開始。
## 回傳本輪新增訊息。
func player_round(act: int) -> Array[String]:
	var start := messages.size()
	do_action(0, act)
	if winner == Result.NONE:
		start_turn(1)
	if winner == Result.NONE:
		do_action(1, ai_choose(1))
	if winner == Result.NONE:
		turn += 1
		start_turn(0)
	return messages.slice(start)
