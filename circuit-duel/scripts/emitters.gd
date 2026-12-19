class_name EmitterDB
extends RefCounted
## 輸出裝置：決定武器「怎麼打」。電路算出基礎傷害/能量，輸出裝置再乘上倍率。
##   dmg     傷害倍率
##   energy  額外能量（可為負，最低 1）
##   cd      冷卻倍率
##   reach   作用距離 (px)：baton 前方揮擊、tesla 半徑、mine 觸發半徑；gun 不用
##   unlock  清除第 N 關後可用

const ITEMS := {
	"gun": {"name": "Arc Gun", "short": "RANGED", "dmg": 1.0, "energy": 0, "cd": 1.0, "reach": 0.0,
		"unlock": 0, "color": "#7dfcff",
		"desc": "Fires an arc bolt across the arena. More current = faster bolt."},
	"baton": {"name": "Shock Baton", "short": "MELEE", "dmg": 1.5, "energy": -1, "cd": 0.7, "reach": 105.0,
		"unlock": 0, "color": "#ffce54",
		"desc": "Melee swing: x1.5 damage, cheaper and faster, but short reach."},
	"tesla": {"name": "Tesla Coil", "short": "AREA", "dmg": 0.75, "energy": 1, "cd": 1.4, "reach": 175.0,
		"unlock": 2, "color": "#ac92ec",
		"desc": "Discharges in every direction around you, even through platforms."},
	"mine": {"name": "Cap Mine", "short": "TRAP", "dmg": 1.25, "energy": 1, "cd": 1.2, "reach": 60.0,
		"unlock": 4, "color": "#ff9f43",
		"desc": "Lobs a ground mine that blasts when the enemy steps near it. Jump over to dodge. Max 2."},
}

const MAX_MINES := 2
const MINE_ARM := 1.0
const MINE_LIFE := 9.0


static func get_item(id: String) -> Dictionary:
	return ITEMS.get(id, ITEMS.gun)


static func all_ids() -> Array:
	return ITEMS.keys()
