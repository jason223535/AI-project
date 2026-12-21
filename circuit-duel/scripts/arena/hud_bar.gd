class_name HudBar
extends Control
## 對戰 HUD（單一玩家）：名字、霓虹斜角血條（含白色殘血條）、分段能量條、兩張武器卡（圖示＋冷卻掃描）。
## 全部自繪；flip = true 時左右鏡像（P2 在右側）。

const BAR_H := 20.0
const SKEW := 12.0

var f: Fighter
var flip := false
var _chip := 0.0          # 殘血：受傷後延遲一下才縮短
var _chip_delay := 0.0
var _last_hp := 0.0
var _t := 0.0


func setup(fighter: Fighter, mirrored: bool) -> void:
	f = fighter
	flip = mirrored
	_chip = f.hp
	_last_hp = f.hp
	custom_minimum_size = Vector2(0, 122)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if f == null:
		return
	if f.hp < _last_hp:
		_chip_delay = 0.45
	_last_hp = f.hp
	_chip_delay -= delta
	if _chip_delay <= 0.0:
		_chip = move_toward(_chip, f.hp, f.max_hp * 0.8 * delta)
	_chip = maxf(_chip, f.hp)
	queue_redraw()


## 鏡像座標：P2 由右往左畫。
func _x(x: float) -> float:
	return size.x - x if flip else x


func _draw() -> void:
	if f == null:
		return
	var font := ThemeDB.fallback_font
	var w := size.x
	var bar_w := w - 20.0
	var col := f.color
	# 名字
	var name_s := f.display_name
	var tag_w := font.get_string_size(f.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var name_w := font.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var tx := _x(4.0) if not flip else _x(4.0) - tag_w
	draw_string(font, Vector2(tx, 20), f.tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(col, 0.8))
	var nx := _x(tag_w + 12.0) if not flip else _x(tag_w + 12.0) - name_w
	draw_string_outline(font, Vector2(nx, 22), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(nx, 22), name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

	# 血條：斜角平行四邊形；底 → 殘血(白) → 目前血量(角色色，低血量閃紅)
	var y0 := 30.0
	_para(0.0, bar_w, y0, BAR_H, Color(0, 0, 0, 0.55))
	var chip_k := _chip / f.max_hp
	var hp_k := f.hp / f.max_hp
	if chip_k > hp_k:
		_para(bar_w * hp_k, bar_w * chip_k, y0, BAR_H, Color(1, 1, 1, 0.85))
	var low := hp_k < 0.3
	var hp_col := col.lerp(Color("#ff4d5e"), 0.6 + 0.4 * sin(_t * 10.0)) if low else col
	if hp_k > 0.0:
		_para(0.0, bar_w * hp_k, y0, BAR_H, hp_col)
		_para(0.0, bar_w * hp_k, y0, 5.0, Color(1, 1, 1, 0.35))   # 上緣高光
	var outline := _para_pts(0.0, bar_w, y0, BAR_H)
	outline.append(outline[0])
	Neon.polyline(self, outline, Color(hp_col, 0.9), 1.5, 0.8)

	# 能量：12 格
	var ey := y0 + BAR_H + 6.0
	var seg := Fighter.MAX_ENERGY
	var gap := 3.0
	var sw := (bar_w - SKEW - gap * (seg - 1)) / seg
	for i in int(seg):
		var x0 := SKEW + i * (sw + gap)
		var fill := clampf(f.energy - i, 0.0, 1.0)
		_box(x0, sw, ey, 7.0, Color(0.1, 0.13, 0.25, 0.9))
		if fill > 0.0:
			_box(x0, sw * fill, ey, 7.0, Color("#4ef0ff") if fill >= 1.0 else Color("#4ef0ff", 0.55))
	# 武器卡
	var cy := ey + 14.0
	var cw := (bar_w - 8.0) / 2.0
	for k in f.weapons.size():
		_weapon_card(k, k * (cw + 8.0), cy, cw, 32.0, font)
	_overdrive_gauge(cy + 40.0, bar_w, font)
	_combo(cy + 92.0, font)


## 必殺量表：滿了發光閃爍並顯示「必殺 READY」。
func _overdrive_gauge(y: float, bar_w: float, font: Font) -> void:
	var gw := bar_w * 0.5
	var k := clampf(f.charge / Fighter.CHARGE_MAX, 0.0, 1.0)
	var full := k >= 1.0
	var gold := Color("#ffd23f")
	_para(0.0, gw, y, 9.0, Color(0, 0, 0, 0.55))
	if k > 0.0:
		var c := gold.lerp(Color.WHITE, 0.35 + 0.35 * sin(_t * 12.0)) if full else Color(gold, 0.75)
		_para(0.0, gw * k, y, 9.0, c)
	var ol := _para_pts(0.0, gw, y, 9.0)
	ol.append(ol[0])
	Neon.polyline(self, ol, Color(gold, 0.9 if full else 0.4), 1.2, 1.4 if full else 0.4)
	var label := I18n.t("SUPER READY") if full else I18n.t("SUPER")
	var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var lx := _x(gw + 12.0) if not flip else _x(gw + 12.0) - lw
	var lc := gold if full else Color(1, 1, 1, 0.5)
	if full:
		draw_string_outline(font, Vector2(lx, y + 10.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(lx, y + 10.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, lc)


## 連段數：命中時跳出放大，結束後淡出；段數越高顏色越熱。
func _combo(y: float, font: Font) -> void:
	if f.combo_show < 2 or f.combo_show_t <= 0.0:
		return
	var n := f.combo_show
	var a := clampf(f.combo_show_t / 0.4, 0.0, 1.0)
	var pop := 1.0 + 0.35 * clampf((f.combo_show_t - 1.2) / 0.2, 0.0, 1.0)   # 剛命中時放大
	var sz := int((34 + mini(n, 8) * 3) * pop)
	# 2–3 青、4–5 黃、6+ 紅橘
	var col := Color("#7dfcff") if n <= 3 else (Color("#ffd23f") if n <= 5 else Color("#ff6b3d"))
	var txt := I18n.t("%d HITS") % n
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := _x(8.0) if not flip else _x(8.0) - tw
	draw_string_outline(font, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 7, Color(0, 0, 0, 0.75 * a))
	draw_string(font, Vector2(x, y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(col, a))
	if n >= 3:
		var bonus := "+%d%%" % roundi(minf(25.0, 5.0 * (n - 1)))
		var bx := x + tw + 8.0 if not flip else x - 8.0 - font.get_string_size(bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string(font, Vector2(bx, y), bonus, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.8 * a))


func _weapon_card(k: int, x: float, y: float, w: float, h: float, font: Font) -> void:
	var s: Dictionary = f.weapons[k].stats
	var e := EmitterDB.get_item(s.emitter)
	var ecol := Color(e.color)
	var ready := f.can_fire(k)
	var r := Rect2(minf(_x(x), _x(x + w)), y, w, h)
	draw_rect(r, Color(0.04, 0.05, 0.12, 0.85))
	# 冷卻掃描：剩餘冷卻以暗色覆蓋
	var cdk := 0.0
	if f.cooldowns[k] > 0.0:
		cdk = clampf(f.cooldowns[k] / maxf(0.01, f.cd_max[k]), 0.0, 1.0)
		var cw := w * cdk
		draw_rect(Rect2(r.end.x - cw if not flip else r.position.x, y, cw, h), Color(ecol, 0.18))
	Neon.rect(self, r, Color(ecol, 1.0 if ready else 0.35), 1.5, 1.0 if ready else 0.3)
	# 圖示
	var ic := Vector2(r.position.x + 18.0, y + h / 2.0)
	_icon(s.emitter, ic, Color(ecol, 1.0 if ready else 0.45))
	# 文字：名稱 + 狀態
	var state := I18n.t("%d dmg") % s.damage
	var st_col := Color(1, 1, 1, 0.75)
	if f.cooldowns[k] > 0.05:
		state = "%.1fs" % f.cooldowns[k]
		st_col = Color(ecol, 0.8)
	elif f.energy < s.energy:
		state = I18n.t("need %d en") % s.energy
		st_col = Color("#ff8a8a")
	var txt := "%s  ·  %s" % [f.weapons[k].name, state]
	draw_string(font, Vector2(r.position.x + 36.0, y + h / 2.0 + 6.0), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 42.0, 15,
		Color(1, 1, 1, 0.95) if ready else st_col)


func _icon(emitter: String, c: Vector2, col: Color) -> void:
	match emitter:
		"baton":
			Neon.line(self, c + Vector2(-7, 8), c + Vector2(6, -7), col, 3.0, 0.8)
			Neon.orb(self, c + Vector2(7, -8), 2.5, col, 0.6)
		"tesla":
			for i in 3:
				Neon.arc(self, c + Vector2(0, 5 - i * 5), 5.0, 0, TAU, col, 1.2, 0.5)
		"mine":
			Neon.arc(self, c, 7.0, 0, TAU, col, 1.5, 0.6)
			Neon.orb(self, c, 2.5, col, 0.6)
		_:
			Neon.polyline(self, PackedVector2Array([c + Vector2(3, -9), c + Vector2(-4, 1), c + Vector2(3, 1), c + Vector2(-3, 10)]), col, 2.0, 0.8)


## 斜角平行四邊形（血條用），x 從 a 到 b（未鏡像座標）。
func _para_pts(a: float, b: float, y: float, h: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(a + SKEW, y), Vector2(b + SKEW, y), Vector2(b, y + h), Vector2(a, y + h)])
	for i in pts.size():
		pts[i].x = _x(pts[i].x + 6.0)
	return pts


func _para(a: float, b: float, y: float, h: float, col: Color) -> void:
	if b - a < 0.5:
		return
	draw_colored_polygon(_para_pts(a, b, y, h), col)


func _box(a: float, w: float, y: float, h: float, col: Color) -> void:
	if w < 0.5:
		return
	var x0 := _x(a + 6.0)
	var x1 := _x(a + 6.0 + w)
	draw_rect(Rect2(minf(x0, x1), y, absf(x1 - x0), h), col)


## 中央計時器：六角形霓虹框。
class HudTimer extends Control:
	var label: Label
	var urgent := false
	var _t := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(120, 92)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		label = Label.new()
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 40)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 8)
		add_child(label)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, -4)
		var hexp := PackedVector2Array()
		for k in 6:   # 多邊形不可重複首點，否則三角化失敗
			hexp.append(c + Vector2.from_angle(k * TAU / 6.0) * 52.0 * Vector2(1.0, 0.8))
		var outline := hexp.duplicate()
		outline.append(hexp[0])
		var col := Color("#ff4d5e") if urgent and int(_t * 4.0) % 2 == 0 else Color("#ffd23f")
		draw_colored_polygon(hexp, Color(0.03, 0.04, 0.1, 0.85))
		Neon.polyline(self, outline, col, 2.0, 1.0)
		label.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.5))
