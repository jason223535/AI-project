class_name CardDB
extends RefCounted
## 電路牌組模式的卡片（元件）資料與電路結算。
## 規則（串聯電路）：電流 I = 總電壓 V ÷ 總電阻 R（電路板內建 3V、導線本身 1Ω），每個負載的效果 = I × 倍率。
## 多放負載 → 電阻變大 → 每個負載拿到的電流變小；電流超過安全值就過載（反噬＋燒掉最右邊的負載）。
## kind: source 電源 / load 負載 / mod 輔助 / junk 廢料。rar: 0 起始、1 常見、2 少見、3 稀有、-1 不會出現在獎勵。

const BASE_R := 1.0
const BASE_V := 3.0          # 電路板內建的 3V 電池：沒抽到電池也不會整回合空轉
const BASE_IMAX := 5.0
const HEATSINK_A := 3.0
const STUN_A := 4.0

const CARDS := {
	"aa": {"name": "AA Cell", "kind": "source", "v": 3, "rar": 0, "short": "+3V", "desc": "Power source: +3V."},
	"nine": {"name": "9V Battery", "kind": "source", "v": 9, "rar": 1, "short": "+9V", "desc": "Power source: +9V."},
	"pack": {"name": "Li-ion Pack", "kind": "source", "v": 18, "rar": 3, "short": "+18V", "desc": "Power source: +18V. Watch the safe current."},
	"laser": {"name": "Laser Diode", "kind": "load", "r": 1, "fx": "dmg", "k": 2.0, "rar": 1, "short": "Damage x2",
		"desc": "Damage = current x2."},
	"coil": {"name": "Field Coil", "kind": "load", "r": 1, "fx": "shield", "k": 2.0, "rar": 1, "short": "Shield x2",
		"desc": "Shield = current x2. Shield lasts until your next turn."},
	"heater": {"name": "Heating Wire", "kind": "load", "r": 1, "fx": "burn", "k": 1.0, "rar": 1, "short": "Burn x1",
		"desc": "Burn = current. Burn hurts every turn, then drops by 1."},
	"tesla": {"name": "Tesla Coil", "kind": "load", "r": 2, "fx": "dmg_all", "k": 2.0, "rar": 2, "short": "All x2",
		"desc": "Damage to ALL enemies = current x2."},
	"taser": {"name": "Taser", "kind": "load", "r": 1, "fx": "taser", "k": 1.0, "rar": 2, "short": "Stun 4A",
		"desc": "Damage = current. At 4A or more, the target skips its next action."},
	"motor": {"name": "Dynamo", "kind": "load", "r": 1, "fx": "draw", "k": 0.5, "rar": 2, "short": "Draw",
		"desc": "Next turn, draw 1 extra card per 2A."},
	"welder": {"name": "Arc Welder", "kind": "load", "r": 2, "fx": "dmg", "k": 4.0, "rar": 2, "short": "Damage x4",
		"desc": "Damage = current x4."},
	"solder": {"name": "Solder Kit", "kind": "load", "r": 1, "fx": "heal", "k": 1.0, "rar": 3, "exhaust": true, "short": "Repair",
		"desc": "Repair HP = current. Used up for this battle."},
	"fuse": {"name": "Fuse", "kind": "mod", "fx": "fuse", "rar": 1, "short": "No overload",
		"desc": "Caps current at the safe limit: no overload this turn."},
	"transistor": {"name": "Transistor", "kind": "mod", "fx": "amp", "rar": 2, "short": "Next x2",
		"desc": "Doubles the effect of the next load to its right."},
	"relay": {"name": "Relay", "kind": "mod", "fx": "relay", "rar": 3, "short": "Repeat",
		"desc": "The leftmost load fires a second time."},
	"resistor": {"name": "Resistor", "kind": "mod", "r": 2, "fx": "flat_shield", "k": 4.0, "rar": 1, "short": "+2Ω",
		"desc": "+2Ω, so less current. Gain 4 shield."},
	"heatsink": {"name": "Heatsink", "kind": "mod", "fx": "heatsink", "rar": 1, "short": "Safe +3A",
		"desc": "Safe current +3A this turn."},
	"cap": {"name": "Capacitor", "kind": "mod", "fx": "store", "k": 2.0, "rar": 2, "short": "Store",
		"desc": "Next turn: voltage + current x2."},
	"rust": {"name": "Corroded Part", "kind": "junk", "r": 3, "fx": "none", "rar": -1, "exhaust": true, "short": "+3Ω",
		"desc": "Clogs your hand. Wire it in (+3Ω) to scrap it."},
}
const KIND_COLOR := {"source": "#ffd23f", "load": "#ff6b6b", "mod": "#4ecdc4", "junk": "#8a93b8"}
const STARTER := ["aa", "aa", "aa", "nine", "laser", "laser", "laser", "coil", "coil", "fuse"]

## 強化模組（菁英戰後三選一）
const RELICS := {
	"slot": {"name": "Expansion Board", "desc": "+1 circuit slot."},
	"fan": {"name": "Cooling Fan", "desc": "Safe current +2A."},
	"spare": {"name": "Spare Battery", "desc": "First turn of every battle: +6V."},
	"bigcap": {"name": "Card Feeder", "desc": "Draw 1 extra card every turn."},
	"ground": {"name": "Ground Wire", "desc": "Overload no longer hurts you (the part still burns out)."},
	"plating": {"name": "Gold Plating", "desc": "Your shield no longer expires each turn."},
}


static func color(id: String) -> Color:
	return Color(KIND_COLOR[CARDS[id].kind])


## 結算一條電路。slots：由左到右的卡片 id（空位 = ""）。
## 回傳 {v, r, i, imax, overload, fused, backfire, burn_slot, fx:[{slot,id,fx,amount,stun,relay}], sum:{dmg,dmg_all,shield,burn,heal,next_v,draw,stun}}
static func evaluate(slots: Array, bonus_v: float = 0.0, imax_base: float = BASE_IMAX) -> Dictionary:
	var v := bonus_v + BASE_V
	var r := BASE_R
	var imax := imax_base
	var fused := false
	var relay := false
	var placed := 0
	for id: String in slots:
		if id == "":
			continue
		placed += 1
		var c: Dictionary = CARDS[id]
		v += float(c.get("v", 0))
		r += float(c.get("r", 0))
		match c.get("fx", ""):
			"fuse":
				fused = true
			"heatsink":
				imax += HEATSINK_A
			"relay":
				relay = true
	var i := v / r if placed > 0 else 0.0
	if fused:
		i = minf(i, imax)
	var overload := i > imax + 0.001
	var out := {"v": v, "r": r, "i": i, "imax": imax, "fused": fused, "overload": overload, "backfire": 0, "burn_slot": -1, "fx": [],
		"sum": {"dmg": 0, "dmg_all": 0, "shield": 0, "burn": 0, "heal": 0, "next_v": 0, "draw": 0, "stun": false}}
	var amp := 1.0
	var first_load := {}
	for s in slots.size():
		var id: String = slots[s]
		if id == "":
			continue
		var c: Dictionary = CARDS[id]
		var fx: String = c.get("fx", "")
		if fx == "amp":
			amp = 2.0
			continue
		var e := {"slot": s, "id": id, "fx": fx, "amount": 0, "stun": false, "relay": false}
		match fx:
			"flat_shield":
				e.fx = "shield"
				e.amount = int(c.k)
			"store":
				e.amount = roundi(i * float(c.k))
			"none":
				pass
			_:
				if c.kind != "load":
					continue
				e.amount = floori(i * float(c.k) * amp + 0.001) if fx == "draw" else roundi(i * float(c.k) * amp)
				e.stun = fx == "taser" and i >= STUN_A - 0.001
				amp = 1.0
				out.burn_slot = s
				if first_load.is_empty():
					first_load = e
		out.fx.append(e)
	if relay and not first_load.is_empty():
		var again := first_load.duplicate()
		again.relay = true
		out.fx.append(again)
	if overload:
		out.backfire = ceili((i - imax) * 2.0 - 0.001)
	else:
		out.burn_slot = -1
	for e: Dictionary in out.fx:
		match e.fx:
			"dmg", "taser":
				out.sum.dmg += e.amount
			"dmg_all":
				out.sum.dmg_all += e.amount
			"shield":
				out.sum.shield += e.amount
			"burn":
				out.sum.burn += e.amount
			"heal":
				out.sum.heal += e.amount
			"store":
				out.sum.next_v += e.amount
			"draw":
				out.sum.draw += e.amount
		if e.stun:
			out.sum.stun = true
	return out
