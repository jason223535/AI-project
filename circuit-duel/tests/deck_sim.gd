extends SceneTree
## 電路牌組：規則檢查 + 整輪模擬（自動出牌、自動選獎勵），統計每一站的通過率。
## godot --headless --path . -s tests/deck_sim.gd -- <輪數>

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("  FAIL ", label)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 200
	_rules()
	var reach: Array = []
	var clear: Array = []
	var hp_sum: Array = []
	var turns: Array = []
	for k in DeckRun.NODES.size():
		reach.append(0)
		clear.append(0)
		hp_sum.append(0)
		turns.append(0)
	var wins := 0
	var deck_size := 0
	for g in n:
		var r := DeckRun.new(g)
		while not r.over:
			var k := r.node
			reach[k] += 1
			if r.kind() == "bench":
				r.auto_bench()
				clear[k] += 1
				r.advance()
				continue
			var b := r.make_battle()
			var guard := 0
			while b.over == 0 and guard < 60:
				b.auto_place()
				b.auto_round()
				guard += 1
			check(b.over != 0, "battle ends within 60 turns (run %d node %d)" % [g, k])
			check(b.draw_pile.size() + b.hand.size() + b.discard.size() + b.burned.size() >= r.deck.size(), "no card lost")
			if b.over == 1:
				clear[k] += 1
				turns[k] += b.turn
				hp_sum[k] += b.hp
				if not r.battle_won(b.hp):
					for p: String in r.pending:
						if p == "relic":
							r.auto_relic()
						else:
							r.auto_card()
					r.advance()
			else:
				r.battle_lost()
		if r.won:
			wins += 1
		deck_size += r.deck.size()
	print("== Deck sim: %d runs ==" % n)
	for k in DeckRun.NODES.size():
		print("  node %d %-6s cleared %4d/%-4d  avg turns %4.1f  hp left %4.1f" % [k + 1, DeckRun.NODES[k].kind, clear[k], reach[k],
			float(turns[k]) / maxf(1.0, clear[k]), float(hp_sum[k]) / maxf(1.0, clear[k])])
	print("  RUN CLEAR %d/%d (%.0f%%)   avg deck %.1f" % [wins, n, 100.0 * wins / n, float(deck_size) / n])
	print("DECKSIM %s" % ("PASS" if failures == 0 else "FAIL"))
	quit(1 if failures > 0 else 0)


func _rules() -> void:
	print("== Deck rules ==")
	var p := CardDB.evaluate(["nine", "laser", "laser", ""])
	check(is_equal_approx(p.i, 4.0), "(3V board + 9V) / (1+1+1)Ω = 4A")
	check(p.sum.dmg == 16 and not p.overload, "two lasers at 4A = 16 damage")
	p = CardDB.evaluate(["nine", "aa", "laser", ""])
	check(p.overload and p.backfire == 5 and p.burn_slot == 2, "15V / 2Ω = 7.5A overloads: backfire 5, laser burns")
	p = CardDB.evaluate(["nine", "aa", "laser", "fuse"])
	check(not p.overload and p.sum.dmg == 10, "fuse caps at 5A")
	p = CardDB.evaluate(["nine", "aa", "laser", "heatsink"])
	check(not p.overload and p.sum.dmg == 15, "heatsink allows 7.5A")
	p = CardDB.evaluate(["nine", "transistor", "laser", "coil"])
	check(p.sum.dmg == 16 and p.sum.shield == 8, "transistor doubles only the next load")
	p = CardDB.evaluate(["nine", "relay", "laser", "coil"])
	check(p.sum.dmg == 16 and p.sum.shield == 8, "relay repeats the leftmost load")
	p = CardDB.evaluate(["laser", "coil", "", ""])
	check(p.sum.dmg == 2 and is_equal_approx(p.i, 1.0), "board cell alone: 3V / 3Ω = 1A")
	p = CardDB.evaluate(["laser", "", "", ""], 6.0)
	check(p.sum.dmg == 9, "stored voltage adds to the board cell")
	p = CardDB.evaluate(["nine", "taser", "", ""])
	check(p.sum.stun and p.sum.dmg == 6, "taser stuns at 6A")
	for id: String in CardDB.STARTER:
		check(CardDB.CARDS.has(id), "starter card exists")
	for id: String in DeckBattle.ENEMIES:
		check(not (DeckBattle.ENEMIES[id].pattern as Array).is_empty(), "enemy has a pattern")
	var b := DeckBattle.new()
	b.setup(CardDB.STARTER, ["mite"], 50, 50, [], 1)
	check(b.hand.size() == 5 and b.slots.size() == 5, "5 cards, 5 slots")
	b.hand = ["nine", "aa", "laser", "coil", "fuse"]
	check(b.place(0) and b.place(1) and b.slots[0] == "nine" and b.slots[1] == "laser", "cards fill slots left to right")
	b.unplace(0)
	check(b.slots[0] == "" and "nine" in b.hand, "unplace returns the card")
	b.hand = ["nine", "aa"]
	b.slots = ["", "", "laser", "", ""]
	b.place(0)
	b.place(0)
	var plan := b.begin_power()
	for fx: Dictionary in plan.fx:
		b.apply_fx(fx)
	b.end_power(plan)
	check(b.enemies[0].hp == b.enemies[0].max_hp - 15 and b.hp == 45 and "laser" in b.burned, "overload: 15 damage, 5 backfire, laser burned")
	print("  %s" % ("ok" if failures == 0 else "errors above"))
