class_name DeckBattle
extends RefCounted
## 電路牌組：一場戰鬥的規則（純邏輯，不碰畫面；UI 與 tests/deck_sim.gd 共用）。
## 一回合：抽牌 → 把卡片放進電路板的插槽 → 通電（由左到右結算）→ 敵人行動。
## UI 用 begin_power / apply_fx / end_power / enemy_act 一步一步播；模擬用 auto_round。

const HAND := 5
const SLOTS := 5
const MAX_HAND := 8

## 敵人。pattern 循環執行：atk 攻擊（hits 連擊）、def 護盾、charge 蓄力（下次攻擊 x2）、
## junk 塞廢料卡、emi 干擾（你下回合安全電流 -n）、jam 卡住你一個插槽。
const ENEMIES := {
	"mite": {"name": "Static Mite", "hp": 32, "color": "#ff6b6b", "shape": "mite",
		"pattern": [{"atk": 6}, {"atk": 5, "def": 6}, {"atk": 8}]},
	"wire": {"name": "Loose Wire", "hp": 36, "color": "#ffb347", "shape": "wire",
		"pattern": [{"atk": 4, "hits": 2}, {"emi": 2, "def": 8}, {"atk": 9}]},
	"crawler": {"name": "Rust Crawler", "hp": 42, "color": "#c98b5a", "shape": "crawler",
		"pattern": [{"junk": 1, "atk": 5}, {"atk": 7}, {"atk": 10}]},
	"beetle": {"name": "Flux Beetle", "hp": 44, "color": "#5d9cec", "shape": "beetle",
		"pattern": [{"def": 10}, {"atk": 11}, {"atk": 7, "def": 6}]},
	"sentinel": {"name": "Surge Sentinel", "hp": 72, "color": "#c792ea", "shape": "sentinel", "elite": true,
		"pattern": [{"charge": true, "def": 8}, {"atk": 8}, {"atk": 6, "def": 8}, {"jam": 1, "atk": 7}, {"atk": 11}]},
	"golem": {"name": "Ferrite Golem", "hp": 80, "color": "#8fd694", "shape": "golem", "elite": true,
		"pattern": [{"def": 12}, {"atk": 13}, {"junk": 2, "atk": 4}, {"atk": 6, "hits": 2}]},
	"core": {"name": "Blackout Core", "hp": 120, "color": "#ff4d6d", "shape": "core", "boss": true,
		"pattern": [{"atk": 9}, {"emi": 2, "def": 12}, {"charge": true}, {"atk": 10}, {"junk": 2, "atk": 5}, {"atk": 5, "hits": 3}, {"jam": 1, "atk": 9}]},
}
const DUO_HP := 0.7             # 兩隻一起上時每隻的血量倍率

var rng := RandomNumberGenerator.new()
var relics: Array = []
var hp := 60
var max_hp := 60
var shield := 0
var draw_pile: Array = []
var hand: Array = []
var discard: Array = []
var burned: Array = []          # 這場戰鬥用掉 / 燒掉的卡
var slots: Array = []           # 插槽：卡片 id 或 ""
var jammed: Array = []          # 被卡住的插槽
var enemies: Array = []         # {id, name, hp, max_hp, shield, burn, stun, immune, charged, step, def}
var target := 0
var turn := 0
var bonus_v := 0                # 這回合額外電壓（電容、備用電池）
var next_v := 0
var next_draw := 0
var imax_pen := 0               # 這回合安全電流被干擾
var next_emi := 0
var next_jam := 0
var over := 0                   # 1 勝利 / -1 失敗


func setup(deck: Array, enemy_ids: Array, p_hp: int, p_max: int, p_relics: Array, rng_seed: int = -1) -> void:
	if rng_seed >= 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	relics = p_relics
	hp = p_hp
	max_hp = p_max
	draw_pile = deck.duplicate()
	_shuffle(draw_pile)
	for id: String in enemy_ids:
		var d: Dictionary = ENEMIES[id]
		var ehp: int = roundi(d.hp * (DUO_HP if enemy_ids.size() > 1 else 1.0))
		enemies.append({"id": id, "name": d.name, "hp": ehp, "max_hp": ehp, "shield": 0, "burn": 0, "stun": 0, "immune": 0,
			"charged": false, "step": 0, "def": d})
	var n := SLOTS + (1 if "slot" in relics else 0)
	for i in n:
		slots.append("")
		jammed.append(false)
	if "spare" in relics:
		next_v = 6
	start_turn()


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: String = a[i]
		a[i] = a[j]
		a[j] = t


func imax() -> float:
	return maxf(1.0, CardDB.BASE_IMAX + (2.0 if "fan" in relics else 0.0) - imax_pen)


func alive() -> Array:
	var out: Array = []
	for i in enemies.size():
		if enemies[i].hp > 0:
			out.append(i)
	return out


func _draw_cards(n: int) -> void:
	for k in n:
		if hand.size() >= MAX_HAND:
			return
		if draw_pile.is_empty():
			if discard.is_empty():
				return
			draw_pile = discard
			discard = []
			_shuffle(draw_pile)
		hand.append(draw_pile.pop_back())


func start_turn() -> void:
	turn += 1
	if not "plating" in relics:
		shield = 0
	bonus_v = next_v
	next_v = 0
	imax_pen = next_emi
	next_emi = 0
	for i in slots.size():
		slots[i] = ""
		jammed[i] = false
	for k in mini(next_jam, slots.size() - 2):
		var free: Array = []
		for i in slots.size():
			if not jammed[i]:
				free.append(i)
		jammed[free[rng.randi() % free.size()]] = true
	next_jam = 0
	_draw_cards(HAND + (1 if "bigcap" in relics else 0) + next_draw)
	next_draw = 0
	if target >= enemies.size() or enemies[target].hp <= 0:
		var a := alive()
		target = a[0] if not a.is_empty() else 0


## 手牌第 h 張放進最左邊的空插槽。
func place(h: int) -> bool:
	if h < 0 or h >= hand.size():
		return false
	for i in slots.size():
		if slots[i] == "" and not jammed[i]:
			slots[i] = hand[h]
			hand.remove_at(h)
			return true
	return false


func unplace(s: int) -> void:
	if s >= 0 and s < slots.size() and slots[s] != "":
		hand.append(slots[s])
		slots[s] = ""


func preview() -> Dictionary:
	return CardDB.evaluate(slots, float(bonus_v), imax())


## 敵人這回合打算做什麼（顯示用）：{atk, hits, def, charge, junk, emi, jam, stunned}
func intent(e: Dictionary) -> Dictionary:
	if e.stun > 0:
		return {"stunned": true}
	var a: Dictionary = (e.def.pattern[e.step % e.def.pattern.size()] as Dictionary).duplicate()
	if a.has("atk"):
		a.atk = int(a.atk) * (2 if e.charged else 1)
	return a


func incoming() -> int:
	var n := 0
	for i in alive():
		var a := intent(enemies[i])
		n += int(a.get("atk", 0)) * int(a.get("hits", 1))
	return n


func _hit_enemy(i: int, amount: int, pops: Array) -> void:
	var e: Dictionary = enemies[i]
	if e.hp <= 0:
		return
	var blocked := mini(e.shield, amount)
	e.shield -= blocked
	e.hp = maxi(0, e.hp - (amount - blocked))
	pops.append({"who": "e", "i": i, "kind": "dmg", "n": amount - blocked, "blocked": blocked})


func begin_power() -> Dictionary:
	return preview()


## 套用一個負載的效果，回傳要顯示的跳字 [{who: "p"/"e", i, kind, n}]。
func apply_fx(fx: Dictionary) -> Array:
	var pops: Array = []
	var n: int = fx.amount
	match fx.fx:
		"dmg", "taser":
			if enemies[target].hp <= 0 and not alive().is_empty():
				target = alive()[0]
			_hit_enemy(target, n, pops)
			var e: Dictionary = enemies[target]
			if fx.stun and e.hp > 0 and e.immune <= 0:
				e.stun = 1
				e.immune = 3
				pops.append({"who": "e", "i": target, "kind": "stun", "n": 0})
		"dmg_all":
			for i in alive():
				_hit_enemy(i, n, pops)
		"shield":
			shield += n
			pops.append({"who": "p", "kind": "shield", "n": n})
		"burn":
			if enemies[target].hp <= 0 and not alive().is_empty():
				target = alive()[0]
			enemies[target].burn += n
			pops.append({"who": "e", "i": target, "kind": "burn", "n": n})
		"heal":
			var h := mini(n, max_hp - hp)
			hp += h
			pops.append({"who": "p", "kind": "heal", "n": h})
		"store":
			next_v += n
			pops.append({"who": "p", "kind": "store", "n": n})
		"draw":
			next_draw += n
			pops.append({"who": "p", "kind": "draw", "n": n})
	return pops


## 通電結束：過載反噬、燒掉元件、棄牌。
func end_power(plan: Dictionary) -> Array:
	var pops: Array = []
	if plan.overload:
		if not "ground" in relics and plan.backfire > 0:
			hp = maxi(0, hp - int(plan.backfire))
			pops.append({"who": "p", "kind": "backfire", "n": plan.backfire})
		if plan.burn_slot >= 0:
			pops.append({"who": "s", "i": plan.burn_slot, "kind": "burnout", "n": 0})
	for s in slots.size():
		var id: String = slots[s]
		if id == "":
			continue
		if CardDB.CARDS[id].get("exhaust", false) or (plan.overload and s == plan.burn_slot):
			burned.append(id)
		else:
			discard.append(id)
		slots[s] = ""
	discard.append_array(hand)
	hand.clear()
	_check_over()
	return pops


## 第 i 個敵人行動。
func enemy_act(i: int) -> Array:
	var pops: Array = []
	var e: Dictionary = enemies[i]
	if e.hp <= 0 or over != 0:
		return pops
	e.shield = 0
	if e.burn > 0:
		e.hp = maxi(0, e.hp - int(e.burn))
		pops.append({"who": "e", "i": i, "kind": "burn_tick", "n": e.burn})
		e.burn -= 1
		if e.hp <= 0:
			_check_over()
			return pops
	e.immune = maxi(0, int(e.immune) - 1)
	if e.stun > 0:
		e.stun = 0
		pops.append({"who": "e", "i": i, "kind": "skip", "n": 0})
		return pops
	var a := intent(e)
	e.step += 1
	if a.has("def"):
		e.shield += int(a.def)
		pops.append({"who": "e", "i": i, "kind": "shield", "n": a.def})
	if a.get("charge", false):
		e.charged = true
		pops.append({"who": "e", "i": i, "kind": "charge", "n": 0})
	if a.has("atk"):
		e.charged = false
		for k in int(a.get("hits", 1)):
			var blocked := mini(shield, int(a.atk))
			shield -= blocked
			hp = maxi(0, hp - (int(a.atk) - blocked))
			pops.append({"who": "p", "kind": "dmg", "n": int(a.atk) - blocked, "blocked": blocked, "from": i})
	if a.has("junk"):
		for k in int(a.junk):
			discard.append("rust")
		pops.append({"who": "p", "kind": "junk", "n": a.junk})
	if a.has("emi"):
		next_emi += int(a.emi)
		pops.append({"who": "p", "kind": "emi", "n": a.emi})
	if a.has("jam"):
		next_jam += int(a.jam)
		pops.append({"who": "p", "kind": "jam", "n": a.jam})
	_check_over()
	return pops


func _check_over() -> void:
	if hp <= 0:
		over = -1
	elif alive().is_empty():
		over = 1


## 模擬用：整回合一次跑完（通電 → 敵人行動 → 下一回合）。
func auto_round() -> void:
	var plan := begin_power()
	for fx: Dictionary in plan.fx:
		apply_fx(fx)
	end_power(plan)
	if over != 0:
		return
	for i in enemies.size():
		enemy_act(i)
	if over == 0:
		start_turn()


# ---------- 自動出牌（模擬與「建議」用） ----------

const LOAD_RANK := ["welder", "tesla", "laser", "taser", "heater", "coil", "solder", "motor"]

## 把目前手牌排出一個不錯的電路（直接放進插槽）。
func auto_place() -> void:
	for s in slots.size():
		unplace(s)
	var free := 0
	for s in slots.size():
		if not jammed[s]:
			free += 1
	var a := alive()
	if a.is_empty():
		return
	var best_t: int = a[0]
	for i: int in a:      # 目標：血最少的
		if enemies[i].hp + enemies[i].shield < enemies[best_t].hp + enemies[best_t].shield:
			best_t = i
	target = best_t
	var n := hand.size()
	var best: Array = []
	var best_score := -INF
	for mask in range(1, 1 << n):
		var pick: Array = []
		for k in n:
			if mask & (1 << k):
				pick.append(hand[k])
		if pick.size() > free:
			continue
		var order := _order(pick)
		var sc := _score(CardDB.evaluate(order, float(bonus_v), imax()), order)
		if sc > best_score:
			best_score = sc
			best = order
	for id: String in best:
		place(hand.find(id))


## 排列：電源 → 輔助 → 負載（強的在左，電晶體放在最強負載前；過載燒的是最右邊 = 最弱的）。
static func _order(pick: Array) -> Array:
	var src: Array = []
	var mods: Array = []
	var loads: Array = []
	var amps := 0
	for id: String in pick:
		var c: Dictionary = CardDB.CARDS[id]
		if c.get("fx", "") == "amp":
			amps += 1
		elif c.kind == "load":
			loads.append(id)
		elif c.kind == "source":
			src.append(id)
		else:
			mods.append(id)
	loads.sort_custom(func(x: String, y: String): return LOAD_RANK.find(x) < LOAD_RANK.find(y))
	var out: Array = src + mods
	for id: String in loads:
		if amps > 0:
			amps -= 1
			out.append("transistor")
		out.append(id)
	for k in amps:
		out.append("transistor")
	return out


func _score(p: Dictionary, order: Array) -> float:
	var s: Dictionary = p.sum
	var t: Dictionary = enemies[target]
	var need: int = t.hp + t.shield
	var sc := 0.0
	var dealt: int = mini(s.dmg + s.dmg_all, need)
	sc += dealt
	var kills := 1 if s.dmg + s.dmg_all >= need else 0
	for i in alive():
		if i != target:
			var o: Dictionary = enemies[i]
			sc += mini(s.dmg_all, o.hp + o.shield)
			if s.dmg_all >= o.hp + o.shield:
				kills += 1
	sc += kills * 12.0
	if kills >= alive().size():
		sc += 200.0
	var inc := incoming()
	if s.stun and t.immune <= 0 and kills == 0:
		var ia := intent(t)
		var saved := int(ia.get("atk", 0)) * int(ia.get("hits", 1))
		inc -= saved
		sc += saved * 1.1
	sc += mini(s.shield + shield, inc) * 1.15
	sc += s.burn * 1.3 + s.next_v * 0.45 + s.draw * 1.5
	sc += mini(s.heal, max_hp - hp) * 0.9
	if p.overload:
		if not "ground" in relics:
			sc -= p.backfire * 1.4
			if p.backfire >= hp:
				sc -= 1000.0
		if p.burn_slot >= 0:
			sc -= 5.0
	if "rust" in order:
		sc += 2.5
	return sc
