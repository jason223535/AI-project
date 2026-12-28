class_name FighterArt
extends RefCounted
## 角色外型（霓虹機甲）：每個角色有自己的輪廓——頭、軀幹、背包、肩甲、腿/懸浮。
## 只影響繪圖；判定框（Fighter.BODY）、手臂與武器位置對所有角色都一樣，所以玩法不變。
## 座標：腳底 (0,0)，髖 y≈-34，軀幹 -80..-32，頭中心 y≈-92；ctx.facing 決定左右。

const MODELS := {
	"volt":      {"scale": 1.0,  "legs": "armored", "torso": "hero",   "head": "helm",    "back": "battery",  "shoulder": "pads",   "core": "bar"},
	"ampere":    {"scale": 1.0,  "legs": "armored", "torso": "hero",   "head": "twin",    "back": "capacitor","shoulder": "pads",   "core": "bar"},
	"dummy":     {"scale": 1.0,  "legs": "plain",   "torso": "box",    "head": "target",  "back": "",         "shoulder": "",       "core": "bar"},
	"spark":     {"scale": 0.92, "legs": "thin",    "torso": "round",  "head": "cyclops", "back": "",         "shoulder": "",       "core": "bar"},
	"knight":    {"scale": 1.04, "legs": "armored", "torso": "knight", "head": "knight",  "back": "",         "shoulder": "coil",   "core": "bar"},
	"warden":    {"scale": 1.15, "legs": "heavy",   "torso": "bulk",   "head": "block",   "back": "",         "shoulder": "block",  "core": "relay"},
	"welder":    {"scale": 1.02, "legs": "armored", "torso": "apron",  "head": "mask",    "back": "tank",     "shoulder": "",       "core": "bar"},
	"sniper":    {"scale": 1.06, "legs": "digi",    "torso": "slim",   "head": "scope",   "back": "cloak",    "shoulder": "",       "core": "bar"},
	"titan":     {"scale": 1.2,  "legs": "heavy",   "torso": "transformer", "head": "horned", "back": "",     "shoulder": "insulator", "core": "bar"},
	"drone":     {"scale": 1.0,  "legs": "hover",   "torso": "capsule","head": "ring",    "back": "fins",     "shoulder": "",       "core": "bar"},
	"choke":     {"scale": 1.04, "legs": "stubby",  "torso": "toroid", "head": "wide",    "back": "",         "shoulder": "pads",   "core": "toroid"},
	"grunt":     {"scale": 0.9,  "legs": "stubby",  "torso": "apron",  "head": "mask",    "back": "",         "shoulder": "",       "core": "bar"},
	"scrap":     {"scale": 0.8,  "legs": "hover",   "torso": "capsule","head": "cyclops", "back": "",         "shoulder": "",       "core": "bar"},
	"mainframe": {"scale": 1.2,  "legs": "heavy",   "torso": "rack",   "head": "monitor", "back": "cables",   "shoulder": "block",  "core": "leds"},
}

const BY_NAME := {
	"Volt": "volt", "Ampere": "ampere", "Training Bot": "dummy", "Spark Bot": "spark", "Coil Knight": "knight",
	"Relay Warden": "warden", "Arc Welder": "welder", "Line Sniper": "sniper", "Overvolt Titan": "titan",
	"Ripple Drone": "drone", "Choke Mk.II": "choke", "Mainframe": "mainframe",
	"Solder Grunt": "grunt", "Scrap Drone": "scrap",
}

const COPPER := Color("#d9893f")
const CERAMIC := Color("#e8e2d0")


static func model_for(name: String) -> Dictionary:
	return MODELS[BY_NAME.get(name, "volt")]


# ---------- 小工具 ----------

static func _mx(c: Dictionary, v: Vector2) -> Vector2:
	return Vector2(v.x * c.facing, v.y + c.bob)


## 在 p 點畫扁平的東西（橢圓環等）：base（角色變換）× 平移 × 垂直壓扁。用完呼叫 _flat_end。
static func _flat(ci: CanvasItem, c: Dictionary, p: Vector2, sy: float) -> void:
	ci.draw_set_transform_matrix((c.base as Transform2D) * Transform2D(0.0, Vector2(1.0, sy), 0.0, p))


static func _flat_end(ci: CanvasItem, c: Dictionary) -> void:
	ci.draw_set_transform_matrix(c.base)


static func _shape(ci: CanvasItem, c: Dictionary, pts: Array, fill: Color, line: Color, w: float = 2.2, glow: float = 1.0) -> void:
	var p := PackedVector2Array()
	for v in pts:
		p.append(_mx(c, v))
	ci.draw_colored_polygon(p, fill)
	var o := p.duplicate()
	o.append(p[0])
	Neon.polyline(ci, o, line, w, glow)


static func _rect(ci: CanvasItem, c: Dictionary, r: Rect2, fill: Color, line: Color, w: float = 2.0, glow: float = 0.8) -> void:
	_shape(ci, c, [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], fill, line, w, glow)


static func _circle(ci: CanvasItem, c: Dictionary, p: Vector2, r: float, fill: Color, line: Color, w: float = 2.0) -> void:
	var q := _mx(c, p)
	ci.draw_circle(q, r, fill)
	Neon.arc(ci, q, r, 0, TAU, line, w, 0.8)


# ---------- 背後配件（畫在身體後面） ----------

static func back(ci: CanvasItem, c: Dictionary) -> void:
	var m: Dictionary = c.model
	match m.back:
		"battery":
			# 背包電池組：三格隨能量亮起
			_rect(ci, c, Rect2(-30, -84, 14, 40), c.body, Color(c.col, 0.8), 1.8, 0.6)
			for i in 3:
				var on: bool = c.ratio > (2 - i) / 3.0
				var cy := -78.0 + i * 12.0
				ci.draw_rect(Rect2(_mx(c, Vector2(-27, cy)) - Vector2(4 if c.facing > 0 else 4, 0), Vector2(8, 8)),
					Color("#7dffb0") if on else Color(0.1, 0.2, 0.15))
		"capacitor":
			_rect(ci, c, Rect2(-31, -86, 13, 44), Color("#20306a"), Color("#9ab8ff"), 1.8, 0.6)
			Neon.line(ci, _mx(c, Vector2(-24, -84)), _mx(c, Vector2(-24, -46)), Color("#dfe6ff", 0.8), 1.5, 0.4)
		"tank":
			# 焊接氣瓶 + 軟管
			_rect(ci, c, Rect2(-32, -88, 14, 48), Color("#3a2416"), Color("#ff9f43"), 1.8, 0.6)
			_circle(ci, c, Vector2(-25, -90), 5.0, c.body, Color("#ff9f43"), 1.5)
			var hose := PackedVector2Array([_mx(c, Vector2(-25, -44)), _mx(c, Vector2(-12, -30)), _mx(c, Vector2(8, -40)), _mx(c, Vector2(20, -54))])
			Neon.polyline(ci, hose, Color("#ff9f43", 0.6), 2.0, 0.4)
		"cloak":
			# 狙擊手披風（隨移動飄動）
			var sway: float = sin(c.time * 3.0) * 4.0 - (8.0 if c.moving else 0.0)
			_shape(ci, c, [Vector2(-10, -84), Vector2(-24 + sway, -30), Vector2(-14 + sway, -26), Vector2(2, -78)],
				Color(c.col.darkened(0.7), 0.85), Color(c.col, 0.5), 1.5, 0.4)
		"fins":
			for k in 2:
				var y := -80.0 + k * 22.0
				_shape(ci, c, [Vector2(-14, y), Vector2(-34, y - 8), Vector2(-30, y + 6), Vector2(-14, y + 10)], c.body, Color(c.col, 0.8), 1.5, 0.6)
		"cables":
			for k in 3:
				var x := -14.0 - k * 6.0
				var sag: float = 10.0 + k * 4.0 + sin(c.time * 2.0 + k) * 2.0
				var p := PackedVector2Array([_mx(c, Vector2(x, -84)), _mx(c, Vector2(x - 10, -60 + sag)), _mx(c, Vector2(x - 4, -34))])
				Neon.polyline(ci, p, [Color("#ff6b6b"), Color("#ffd23f"), Color("#4ef0ff")][k], 2.0, 0.5)


# ---------- 腿 / 懸浮 ----------

static func legs(ci: CanvasItem, c: Dictionary) -> void:
	var m: Dictionary = c.model
	var hip := Vector2(0, -34 + c.bob)
	var swing: float = sin(c.run_phase) * 14.0 if c.moving else 0.0
	var fl := Vector2(-6 + swing, 0)
	var fr := Vector2(6 - swing, 0)
	if c.air:
		fl = Vector2(-10, -12)
		fr = Vector2(8, -6)
	match m.legs:
		"hover":
			# 懸浮：推進環 + 下方噴流
			var y: float = -22.0 + c.bob + sin(c.time * 4.0) * 2.0
			for k in 2:
				var rr := 16.0 - k * 5.0
				_flat(ci, c, Vector2(0, y + k * 8.0), 0.35)
				Neon.arc(ci, Vector2.ZERO, rr, 0, TAU, Color(c.col, 0.9 - k * 0.3), 2.0, 1.0)
				_flat_end(ci, c)
			for k in 3:
				var x := -8.0 + k * 8.0
				var len := 10.0 + 6.0 * absf(sin(c.time * 20.0 + k))
				Neon.line(ci, Vector2(x, y + 10), Vector2(x, y + 10 + len), Color(c.col, 0.5), 2.0, 0.6)
			return
		"digi":
			# 反關節長腿（狙擊手）
			for foot in [fl, fr]:
				var knee: Vector2 = (hip + foot) * 0.5 + Vector2(-c.facing * 10, -4)
				var ankle: Vector2 = foot + Vector2(-c.facing * 4, -10)
				var p := PackedVector2Array([hip, knee, ankle, foot])
				ci.draw_polyline(p, c.body, 7.0, true)
				Neon.polyline(ci, p, c.limb, 2.2, 0.6)
				Neon.line(ci, foot + Vector2(-6, -1), foot + Vector2(8 * c.facing, -1), c.col, 2.5, 0.7)
			return
	if m.legs == "heavy":
		# 重裝腿：方柱 + 寬腳板（Boss 用，撐得住大身體）
		for foot in [fl, fr]:
			var top := Vector2(foot.x * 0.6, hip.y)
			var pts := PackedVector2Array([top + Vector2(-8, 0), top + Vector2(8, 0), foot + Vector2(7, -6), foot + Vector2(-7, -6)])
			ci.draw_colored_polygon(pts, c.body)
			var o := pts.duplicate()
			o.append(pts[0])
			Neon.polyline(ci, o, c.limb, 2.0, 0.6)
			var knee: Vector2 = (top + foot) * 0.5
			Neon.line(ci, knee + Vector2(-7, 0), knee + Vector2(7, 0), c.col, 2.0, 0.6)
			Neon.line(ci, foot + Vector2(-11 + c.facing * 2, -2), foot + Vector2(11 + c.facing * 2, -2), c.col, 4.0, 0.8)
		return
	var thick: float = {"heavy": 13.0, "stubby": 11.0, "thin": 5.0, "plain": 7.0}.get(m.legs, 9.0)
	var short: float = 6.0 if m.legs == "stubby" else 0.0
	for foot in [fl, fr]:
		var h2 := hip + Vector2(0, short)
		var knee: Vector2 = (h2 + foot) * 0.5 + Vector2(c.facing * 4, 0)
		var p := PackedVector2Array([h2, knee, foot])
		ci.draw_polyline(p, c.body, thick, true)
		Neon.polyline(ci, p, c.limb, 2.5 if thick > 6.0 else 1.8, 0.6)
		if m.legs in ["armored", "heavy"]:
			ci.draw_circle(knee, thick * 0.45, c.body)
			Neon.arc(ci, knee, thick * 0.45, 0, TAU, c.col, 1.5, 0.6)
		var fw: float = 9.0 if m.legs == "heavy" else 7.0
		Neon.line(ci, Vector2(foot.x - fw + c.facing * 2, foot.y - 1), Vector2(foot.x + fw + c.facing * 2, foot.y - 1), c.col, 3.5 if m.legs == "heavy" else 3.0, 0.7)


# ---------- 軀幹 + 胸口 + 頭 ----------

static func torso_head(ci: CanvasItem, c: Dictionary) -> void:
	var m: Dictionary = c.model
	var body: Color = c.body
	var col: Color = c.col
	match m.torso:
		"hero":
			_shape(ci, c, [Vector2(-20, -80), Vector2(20, -80), Vector2(15, -34), Vector2(-15, -34)], body, col, 2.5)
			Neon.line(ci, _mx(c, Vector2(-11, -40)), _mx(c, Vector2(11, -40)), Color(col, 0.5), 1.5, 0.3)
		"box":
			_rect(ci, c, Rect2(-17, -78, 34, 44), body, col, 2.2)
		"round":
			var p := []
			for k in 8:
				p.append(Vector2(0, -56) + Vector2.from_angle(k * TAU / 8.0 + PI / 8.0) * Vector2(17, 21))
			_shape(ci, c, p, body, col, 2.2)
		"knight":
			_shape(ci, c, [Vector2(-20, -80), Vector2(20, -80), Vector2(16, -50), Vector2(10, -30), Vector2(-10, -30), Vector2(-16, -50)], body, col, 2.5)
			# 胸前紋章（線圈符號）
			Neon.arc(ci, _mx(c, Vector2(0, -64)), 5.0, 0, TAU, Color(COPPER, 0.9), 1.5, 0.6)
		"bulk":
			_shape(ci, c, [Vector2(-27, -82), Vector2(27, -82), Vector2(22, -32), Vector2(-22, -32)], body, col, 2.8)
		"apron":
			_shape(ci, c, [Vector2(-18, -80), Vector2(18, -80), Vector2(16, -26), Vector2(-16, -26)], body, col, 2.4)
			Neon.line(ci, _mx(c, Vector2(-16, -48)), _mx(c, Vector2(16, -48)), Color("#ff9f43", 0.6), 1.5, 0.4)
		"slim":
			_shape(ci, c, [Vector2(-13, -84), Vector2(13, -84), Vector2(10, -34), Vector2(-10, -34)], body, col, 2.2)
		"transformer":
			_rect(ci, c, Rect2(-28, -84, 56, 52), body, col, 2.8)
			for k in 4:
				var y := -76.0 + k * 11.0
				Neon.line(ci, _mx(c, Vector2(-28, y)), _mx(c, Vector2(-34, y)), Color(col, 0.7), 2.0, 0.4)
				Neon.line(ci, _mx(c, Vector2(28, y)), _mx(c, Vector2(34, y)), Color(col, 0.7), 2.0, 0.4)
		"capsule":
			var p := []
			for k in 12:
				p.append(Vector2(0, -58) + Vector2.from_angle(k * TAU / 12.0) * Vector2(18, 26))
			_shape(ci, c, p, body, col, 2.2)
			Neon.line(ci, _mx(c, Vector2(-18, -58)), _mx(c, Vector2(18, -58)), Color(col, 0.4), 1.2, 0.3)
		"toroid":
			_shape(ci, c, [Vector2(-22, -80), Vector2(22, -80), Vector2(20, -34), Vector2(-20, -34)], body, col, 2.4)
		"rack":
			_rect(ci, c, Rect2(-26, -86, 52, 56), body, col, 2.6)
			for k in 4:
				Neon.line(ci, _mx(c, Vector2(-22, -76 + k * 12)), _mx(c, Vector2(22, -76 + k * 12)), Color(col, 0.25), 1.0, 0.2)
	_core(ci, c)
	_head(ci, c)


static func _core(ci: CanvasItem, c: Dictionary) -> void:
	var ratio: float = c.ratio
	var core_col := Color("#7dffb0").lerp(Color("#ff5a5a"), clampf(1.0 - ratio * 1.4, 0.0, 1.0))
	match c.model.core:
		"relay":
			# 繼電器：兩個接點 + 擺動的開關臂（能量足夠時閉合）
			var a := _mx(c, Vector2(-10, -58))
			var b := _mx(c, Vector2(10, -58))
			Neon.orb(ci, a, 3.0, core_col, 0.6)
			Neon.orb(ci, b, 3.0, core_col, 0.6)
			var ang := 0.0 if ratio > 0.3 else -0.6
			Neon.line(ci, a, a + Vector2.from_angle(ang * c.facing) * Vector2(20 * c.facing, 20), core_col, 3.0, 1.0)
		"toroid":
			var q := _mx(c, Vector2(0, -57))
			Neon.arc(ci, q, 12.0, 0, TAU, COPPER, 5.0, 0.6)
			for k in 10:
				var a: float = k * TAU / 10.0 + c.time * 0.5
				Neon.line(ci, q + Vector2.from_angle(a) * 9.0, q + Vector2.from_angle(a) * 15.0, Color(COPPER.lightened(0.3), 0.9), 1.2, 0.2)
			Neon.halo(ci, q, 14.0 + 8.0 * ratio, core_col, 0.35 * ratio)
		"leds":
			for r in 3:
				for k in 5:
					var on := int(c.time * 6.0 + r * 3 + k * 7) % 3 != 0
					var p := _mx(c, Vector2(-16 + k * 8, -70 + r * 12))
					ci.draw_rect(Rect2(p - Vector2(2.5, 2), Vector2(5, 4)), core_col if on else Color(core_col, 0.15))
		_:
			var core := _mx(c, Vector2(0, -56))
			ci.draw_rect(Rect2(core.x - 6, core.y - 12, 12, 24), Color("#05070f"))
			ci.draw_rect(Rect2(core.x - 4, core.y + 10 - 20 * ratio, 8, 20 * ratio), core_col)
			Neon.halo(ci, core, 16.0 + 8.0 * ratio, core_col, 0.35 * ratio)


static func _visor(c: Dictionary) -> Color:
	if c.dazzle > 0.0:
		return Color.WHITE if int(c.dazzle * 12.0) % 2 == 0 else Color("#ffe066")
	return Color("#7dfcff")


static func _head(ci: CanvasItem, c: Dictionary) -> void:
	var body: Color = c.body
	var col: Color = c.col
	var vis := _visor(c)
	var f: float = c.facing
	var energy_col := Color("#7dffb0").lerp(Color("#ff5a5a"), 1.0 - c.ratio)
	match c.model.head:
		"helm":
			# 主角：頭盔 + V 型角飾 + 寬護目鏡
			_circle(ci, c, Vector2(0, -93), 15.0, body, col, 2.2)
			Neon.line(ci, _mx(c, Vector2(-2, -106)), _mx(c, Vector2(-12, -120)), col, 2.0, 0.8)
			Neon.line(ci, _mx(c, Vector2(2, -106)), _mx(c, Vector2(12, -120)), col, 2.0, 0.8)
			Neon.line(ci, _mx(c, Vector2(-4, -94)), _mx(c, Vector2(13, -94)), vis, 4.5, 1.3)
			Neon.orb(ci, _mx(c, Vector2(0, -107)), 2.5, energy_col, 0.8)
		"twin":
			_circle(ci, c, Vector2(0, -93), 15.0, body, col, 2.2)
			for s in [-1.0, 1.0]:
				Neon.line(ci, _mx(c, Vector2(s * 7, -106)), _mx(c, Vector2(s * 9, -122)), Color(c.limb, 0.8), 1.5, 0.4)
				Neon.orb(ci, _mx(c, Vector2(s * 9, -122)), 2.8, energy_col, 0.8)
			Neon.line(ci, _mx(c, Vector2(2, -96)), _mx(c, Vector2(13, -90)), vis, 4.0, 1.3)
		"target":
			_circle(ci, c, Vector2(0, -92), 15.0, Color("#1b1f2e"), col, 2.0)
			Neon.arc(ci, _mx(c, Vector2(0, -92)), 9.0, 0, TAU, Color("#ff6b6b"), 2.0, 0.6)
			Neon.orb(ci, _mx(c, Vector2(0, -92)), 3.0, Color("#ff6b6b"), 0.6)
		"cyclops":
			# 小兵：大圓頭 + 單眼
			_circle(ci, c, Vector2(0, -92), 17.0, body, col, 2.2)
			var eye := _mx(c, Vector2(5, -93))
			ci.draw_circle(eye, 7.0, Color("#05070f"))
			Neon.orb(ci, eye, 4.5, vis, 1.2)
			Neon.line(ci, _mx(c, Vector2(0, -109)), _mx(c, Vector2(-4, -122)), Color(c.limb, 0.8), 1.5, 0.4)
			Neon.orb(ci, _mx(c, Vector2(-4, -122)), 3.0 + absf(sin(c.time * 8.0)) * 1.5, Color("#fff3a0"), 1.0)
		"knight":
			# 騎士盔：T 字縫 + 頂冠羽飾
			_shape(ci, c, [Vector2(-14, -106), Vector2(14, -106), Vector2(15, -84), Vector2(-15, -84)], body, col, 2.2)
			Neon.line(ci, _mx(c, Vector2(-2, -97)), _mx(c, Vector2(14, -97)), vis, 3.0, 1.2)
			Neon.line(ci, _mx(c, Vector2(6, -97)), _mx(c, Vector2(6, -88)), vis, 2.5, 1.0)
			for k in 4:
				var a := -PI / 2.0 - f * (0.3 + k * 0.25)
				Neon.line(ci, _mx(c, Vector2(0, -106)), _mx(c, Vector2(0, -106)) + Vector2.from_angle(a) * (14.0 - k * 1.5), Color(col, 0.9), 2.0, 0.7)
		"block":
			_rect(ci, c, Rect2(-13, -104, 26, 20), body, col, 2.4)
			Neon.line(ci, _mx(c, Vector2(-9, -95)), _mx(c, Vector2(11, -95)), Color("#ffce54"), 3.5, 1.3)
		"mask":
			# 焊接面罩：方形 + 橘色窄縫
			_shape(ci, c, [Vector2(-14, -108), Vector2(14, -108), Vector2(16, -82), Vector2(-12, -80)], Color("#1a1410"), col, 2.2)
			Neon.line(ci, _mx(c, Vector2(-6, -96)), _mx(c, Vector2(14, -96)), Color("#ff9f43"), 3.0, 1.4)
		"scope":
			# 狙擊頭：長形頭 + 大鏡頭
			_shape(ci, c, [Vector2(-12, -104), Vector2(14, -102), Vector2(18, -88), Vector2(-10, -84)], body, col, 2.0)
			var lens := _mx(c, Vector2(16, -95))
			ci.draw_circle(lens, 6.0, Color("#05070f"))
			Neon.arc(ci, lens, 6.0, 0, TAU, col, 1.8, 0.8)
			Neon.orb(ci, lens, 2.5, Color("#ff4d5e"), 1.2)
			Neon.line(ci, _mx(c, Vector2(-8, -104)), _mx(c, Vector2(-14, -128)), Color(c.limb, 0.7), 1.2, 0.3)
		"horned":
			# 泰坦：小頭 + 礙子角
			_rect(ci, c, Rect2(-12, -102, 24, 18), body, col, 2.4)
			Neon.line(ci, _mx(c, Vector2(-6, -94)), _mx(c, Vector2(-1, -94)), Color("#ff6b3d"), 3.0, 1.3)
			Neon.line(ci, _mx(c, Vector2(4, -94)), _mx(c, Vector2(9, -94)), Color("#ff6b3d"), 3.0, 1.3)
		"ring":
			_circle(ci, c, Vector2(0, -92), 12.0, body, col, 2.0)
			Neon.arc(ci, _mx(c, Vector2(3, -92)), 6.0, 0, TAU, vis, 2.0, 1.2)
		"wide":
			_rect(ci, c, Rect2(-18, -100, 36, 16), body, col, 2.2)
			Neon.orb(ci, _mx(c, Vector2(2, -92)), 2.6, vis, 1.0)
			Neon.orb(ci, _mx(c, Vector2(11, -92)), 2.6, vis, 1.0)
		"monitor":
			# 主機：螢幕臉（表情隨血量/被打變化）
			_rect(ci, c, Rect2(-18, -112, 36, 26), Color("#04110c"), col, 2.4)
			var face := Color("#7dffb0") if c.ratio > 0.3 else Color("#ff4d5e")
			var blink: bool = int(c.time * 1.3) % 5 == 0 and fmod(c.time * 1.3, 1.0) < 0.15
			for s in [-1.0, 1.0]:
				var e := _mx(c, Vector2(2 + s * 7, -102))
				if blink:
					Neon.line(ci, e - Vector2(3, 0), e + Vector2(3, 0), face, 2.0, 0.8)
				else:
					ci.draw_rect(Rect2(e - Vector2(2.5, 3), Vector2(5, 6)), face)
			Neon.line(ci, _mx(c, Vector2(-5, -93)), _mx(c, Vector2(9, -93)), Color(face, 0.8), 1.5, 0.6)


# ---------- 前景配件（畫在手臂之上） ----------

static func front(ci: CanvasItem, c: Dictionary) -> void:
	var body: Color = c.body
	var col: Color = c.col
	match c.model.shoulder:
		"pads":
			for s in [-1.0, 1.0]:
				var p := _mx(c, Vector2(s * 19, -76))
				_shape(ci, c, [Vector2(s * 13, -82), Vector2(s * 25, -80), Vector2(s * 26, -70), Vector2(s * 14, -72)], body, col, 2.0, 0.8)
		"coil":
			# 銅線圈肩甲
			for s in [-1.0, 1.0]:
				for k in 4:
					var p := _mx(c, Vector2(s * 18, -82 + k * 4))
					_flat(ci, c, p, 0.35)
					Neon.arc(ci, Vector2.ZERO, 9.0, 0, TAU, COPPER, 2.0, 0.6)
					_flat_end(ci, c)
		"block":
			for s in [-1.0, 1.0]:
				_rect(ci, c, Rect2(s * 26 - 9, -88, 18, 18), body, col, 2.4)
		"insulator":
			# 礙子：疊起來的陶瓷盤，頂端放電
			for s in [-1.0, 1.0]:
				for k in 3:
					var p := _mx(c, Vector2(s * 26, -90 - k * 8))
					_flat(ci, c, p, 0.4)
					ci.draw_circle(Vector2.ZERO, 9.0 - k * 1.5, Color(CERAMIC, 0.9))
					Neon.arc(ci, Vector2.ZERO, 9.0 - k * 1.5, 0, TAU, Color("#99aabb"), 1.2, 0.3)
					_flat_end(ci, c)
				if int(c.time * 7.0 + s) % 3 == 0:
					var top := _mx(c, Vector2(s * 26, -116))
					Neon.line(ci, top, top + Vector2(randf_range(-8, 8), -12), Color("#fff3a0"), 1.5, 0.8)
