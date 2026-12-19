class_name ComponentDB
extends RefCounted
## 元件資料庫：所有可裝進武器電路的電子元件。
## 欄位說明：
##   v       電源電壓 (V)，串聯相加
##   r       串聯電阻 (Ω)
##   i_max   額外允許電流 (A)，加到 Circuit.I_MAX_BASE
##   gain    傷害倍率（相乘）
##   energy  額外能量消耗
##   tags    特殊效果標籤（見 Circuit / BattleEngine）
##   cost    建構點數 (每把武器上限 Circuit.BUDGET)

const ITEMS := {
	"bat_3v": {
		"name": "AA Cell", "short": "3V", "kind": "source", "color": "#7bd389",
		"v": 3.0, "cost": 1,
		"desc": "Cheap, safe 3V source.",
	},
	"bat_9v": {
		"name": "9V Battery", "short": "9V", "kind": "source", "color": "#4ecdc4",
		"v": 9.0, "cost": 2,
		"desc": "Standard 9V source. Two in series = 18V.",
	},
	"bat_24v": {
		"name": "Li-ion Pack", "short": "24V", "kind": "source", "color": "#ff6b6b",
		"v": 24.0, "cost": 4,
		"desc": "High voltage pack. Will overload without current limiting.",
	},
	"res_2": {
		"name": "Resistor 2Ω", "short": "+2Ω", "kind": "passive", "color": "#c9b79c",
		"r": 2.0, "cost": 1,
		"desc": "Limits current. Lower damage, lower energy, no overload.",
	},
	"res_5": {
		"name": "Resistor 5Ω", "short": "+5Ω", "kind": "passive", "color": "#a68a64",
		"r": 5.0, "cost": 1,
		"desc": "Heavy current limiting.",
	},
	"cap": {
		"name": "Capacitor", "short": "BURST", "kind": "passive", "color": "#5d9cec",
		"gain": 1.6, "cost": 2, "tags": ["burst"],
		"desc": "x1.6 damage, but the weapon needs 1 turn to recharge after firing.",
	},
	"inductor": {
		"name": "Inductor", "short": "BACK-EMF", "kind": "passive", "color": "#ac92ec",
		"cost": 2, "tags": ["dot"],
		"desc": "Hit leaves back-EMF: 20% of damage again for 2 turns (ignores guard).",
	},
	"diode": {
		"name": "Diode", "short": "PIERCE", "kind": "semi", "color": "#ffce54",
		"cost": 2, "tags": ["pierce"],
		"desc": "One-way conduction: ignores the enemy's Insulate guard.",
	},
	"led": {
		"name": "LED", "short": "DAZZLE", "kind": "semi", "color": "#ffffff",
		"cost": 1, "tags": ["dazzle"],
		"desc": "Flash: enemy's next attack has 35% chance to miss.",
	},
	"transistor": {
		"name": "Transistor", "short": "x1.5", "kind": "semi", "color": "#ed5565",
		"gain": 1.5, "energy": 2, "cost": 3,
		"desc": "Amplifier: x1.5 damage, +2 energy per shot.",
	},
	"heatsink": {
		"name": "Heatsink", "short": "+4A", "kind": "protect", "color": "#aab2bd",
		"i_max": 4.0, "cost": 2,
		"desc": "Raises the safe current limit by 4A.",
	},
	"fuse": {
		"name": "Fuse", "short": "CLAMP", "kind": "protect", "color": "#f6bb42",
		"cost": 1, "tags": ["fuse"],
		"desc": "Clamps current at the safe limit: no backfire, but damage is capped.",
	},
}


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func all_ids() -> Array:
	return ITEMS.keys()
