extends Control
## 新手教學：分頁圖解。用「水管」比喻講電壓/電阻/電流，不需要先懂歐姆定律。
## 最後一頁接訓練場。← → 換頁、Esc 返回。

signal back
signal start_training

var page := 0
var _title: Label
var _body: RichTextLabel
var _visual: HBoxContainer
var _page_label: Label
var _prev: Button
var _next: Button

## 每頁：標題 + 內文（英文原文為 key，顯示時翻譯）+ 圖解種類
const PAGES := [
	{"title": "1. The idea", "visual": "zapper", "body": [
		"Every weapon is a small [b]circuit[/b]: batteries push electricity through parts, and the output device turns it into an attack.",
		"A stronger circuit hits harder. A circuit that is [color=#ff6b6b]too strong burns YOU[/color].",
		"You build two weapons in the Workshop, then fight with them in real time."]},
	{"title": "2. Electricity is like water in a pipe", "visual": "pipe", "body": [
		"[color=#7bd389][b]Voltage V[/b][/color] = water pressure. Batteries add pressure: 9V + 9V = 18V.",
		"[color=#c9b79c][b]Resistance R[/b][/color] = a narrow pipe. Resistors slow the flow. Every circuit already has 2 Ω inside.",
		"[color=#7dfcff][b]Current I[/b][/color] = how much flows:  [b]I = V ÷ R[/b]. More pressure or a wider pipe = more flow.",
		"[color=#ffd23f][b]Damage[/b][/color] grows with current x current: double the current = about 4x the damage."]},
	{"title": "3. Strong vs. overload", "visual": "examples", "body": [
		"Each circuit has a [b]current limit (6 A)[/b]. Go over it and every shot [color=#ff6b6b]backfires and hurts you[/color].",
		"Fixes: a [b]resistor[/b] (less current, less damage), a [b]heatsink[/b] (raises the limit) or a [b]fuse[/b] (caps the current)."]},
	{"title": "4. Special parts", "visual": "", "body": []},
	{"title": "5. Output devices: how the weapon hits", "visual": "", "body": []},
	{"title": "6. Controls", "visual": "", "body": [
		"[b]Move[/b]  A / D or Arrow keys        [b]Jump[/b]  W / Up / Space (press again in mid-air to double jump)",
		"[b]Drop through a platform[/b]  S / Down        [b]Fire[/b]  J = weapon 1,  K = weapon 2",
		"[b]Combo[/b]  tap U up close (4 hits, the last one knocks down). Down + U launches: jump after them and keep hitting!",
		"[b]Guard[/b]  hold L: takes 60% less damage, but drains energy and slows you down",
		"Gamepads work too. On phones, use the on-screen buttons.",
		"Every shot costs [color=#7dfcff]energy[/color] (blue bar). It refills by itself over time."]},
	{"title": "7. Tips", "visual": "", "body": [
		"The Workshop tells you in plain words when a circuit overloads and how to fix it.",
		"Watch the enemy's wind-up: a baton or coil flashes just before it hits. Guard or step away.",
		"A [b]diode[/b] pierces guard, so don't just hold guard against it.",
		"Mines can be jumped over. Arc pillars flicker before they fire: get out of the way.",
		"Bosses have a signature move marked with [b]![/b]. They stand still while charging: dodge it, then hit back.",
		"Press [b]Shift[/b] (or O) to [b]dash[/b]. The start of a dash is invincible: dash through an attack for a [b]DODGE![/b] that also fills your SUPER gauge.",
		"Land hits back to back for a [b]combo[/b] (+5% damage per hit). Dealing and taking damage fills the gold [b]SUPER[/b] gauge: when full, press [b]I[/b] for a screen-wide OVERDRIVE beam. Guarding barely helps against it: jump over it!",
		"Melee hits [b]refill energy[/b]: open with a combo, then cancel into a weapon (J / K). Whiffed swings leave you open, and guarding pushes the attacker away.",
		"Win a stage to unlock new parts and output devices.",
		"Ready? Try everything in the [b]Training Ground[/b]."]},
]

## 第 3 頁的範例電路
const EXAMPLES := [["bat_9v"], ["bat_9v", "bat_9v"], ["bat_9v", "bat_9v", "res_2"], ["bat_9v", "bat_9v", "heatsink"]]


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var head := Label.new()
	head.text = I18n.t("How to Play")
	head.add_theme_font_size_override("font_size", 20)
	head.add_theme_color_override("font_color", Color("#9aa3d6"))
	vb.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 36)
	_title.add_theme_color_override("font_color", Color("#ffd23f"))
	vb.add_child(_title)

	_visual = HBoxContainer.new()
	_visual.add_theme_constant_override("separation", 14)
	_visual.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_visual)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 21)
	_body.add_theme_font_size_override("bold_font_size", 21)
	vb.add_child(_body)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	vb.add_child(bar)
	_btn(bar, I18n.t("Menu"), func(): back.emit())
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp)
	_prev = _btn(bar, "<  " + I18n.t("Prev"), func(): _go(page - 1))
	_page_label = Label.new()
	_page_label.custom_minimum_size = Vector2(90, 0)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_page_label)
	_next = _btn(bar, I18n.t("Next") + "  >", func(): _go(page + 1))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sp2)
	var tr := _btn(bar, I18n.t("Training Ground"), func(): start_training.emit())
	tr.add_theme_color_override("font_color", Color("#7dffb0"))
	_go(0)


func _btn(parent: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 54)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		_go(page + 1)
	elif event.is_action_pressed("ui_left"):
		_go(page - 1)
	elif event.is_action_pressed("ui_cancel"):
		back.emit()


func _go(p: int) -> void:
	page = clampi(p, 0, PAGES.size() - 1)
	var pg: Dictionary = PAGES[page]
	_title.text = I18n.t(pg.title)
	_page_label.text = "%d / %d" % [page + 1, PAGES.size()]
	_prev.disabled = page == 0
	_next.disabled = page == PAGES.size() - 1
	for c in _visual.get_children():
		c.queue_free()
	var lines: Array = []
	for l in pg.body:
		lines.append("• " + I18n.t(l))
	match page:
		3:
			lines = _parts_lines()
		4:
			lines = _emitter_lines()
	_body.text = "\n".join(lines)
	match pg.visual:
		"zapper":
			_add_circuit(["bat_9v", "res_2"], "gun", Vector2(520, 220), "")
		"pipe":
			var pipe := PipeDiagram.new()
			pipe.custom_minimum_size = Vector2(900, 190)
			_visual.add_child(pipe)
		"examples":
			for ex in EXAMPLES:
				_add_circuit(ex, "gun", Vector2(290, 120), _verdict(Circuit.analyze(ex, "gun")), _parts_name(ex))


func _add_circuit(parts: Array, em: String, sz: Vector2, caption: String, head: String = "") -> void:
	var col := VBoxContainer.new()
	_visual.add_child(col)
	if head != "":
		var h := Label.new()
		h.text = head
		h.add_theme_font_size_override("font_size", 18)
		h.add_theme_color_override("font_color", Color("#ffd23f"))
		col.add_child(h)
	var cv := CircuitView.new()
	cv.interactive = false
	cv.compact = head != ""   # 小圖不畫文字標籤，改用上方標題
	cv.custom_minimum_size = sz
	cv.set_circuit(parts, em)
	col.add_child(cv)
	if caption != "":
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.custom_minimum_size = Vector2(sz.x, 0)
		l.add_theme_font_size_override("normal_font_size", 17)
		l.text = caption
		col.add_child(l)


static func _parts_name(parts: Array) -> String:
	var names: Array = []
	for id in parts:
		names.append(I18n.t(ComponentDB.get_item(id).name))
	return " + ".join(names)


## 範例電路底下的一句話判定。
static func _verdict(s: Dictionary) -> String:
	var t := "I = %.1f A / %s\n" % [s.i, I18n.t("limit %.0f A") % s.i_max]
	if s.overload:
		t += "[color=#ff6b6b]%s[/color]" % (I18n.t("OVERLOAD: -%d HP to you per shot") % s.backfire)
	else:
		t += "[color=#7bd389]%s[/color]" % I18n.t("Safe")
	t += "   %s %d" % [I18n.t("Damage"), s.damage]
	return t


func _parts_lines() -> Array:
	var out: Array = []
	for id in ComponentDB.all_ids():
		var it := ComponentDB.get_item(id)
		out.append("[color=%s][b]%s[/b][/color]  %s" % [it.color, I18n.t(it.name), I18n.t(it.desc)])
	out.append("")
	out.append("[color=#9aa3d6]%s[/color]" % I18n.t("New parts unlock as you clear stages."))
	return out


func _emitter_lines() -> Array:
	var out: Array = []
	for id in EmitterDB.all_ids():
		var e := EmitterDB.get_item(id)
		var unlock := "" if int(e.unlock) == 0 else "  [color=#9aa3d6](%s)[/color]" % (I18n.t("unlocks after stage %d") % int(e.unlock))
		out.append("[color=%s][b]%s[/b][/color]%s\n    %s" % [e.color, I18n.t(e.name), unlock, I18n.t(e.desc)])
	out.append("")
	out.append(I18n.t("Pick one output device per weapon in the Workshop. The same circuit hits differently with each."))
	return out


## 第 2 頁的水管示意圖：電池＝幫浦（壓力），電阻＝細管，流量＝電流。
class PipeDiagram extends Control:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var y := size.y * 0.5
		var font := get_theme_default_font()
		# 三段：幫浦 → 寬管 → 細管 → 寬管
		var pipe_col := Color("#3d4676")
		draw_rect(Rect2(150, y - 30, w * 0.35 - 150, 60), pipe_col)
		draw_rect(Rect2(w * 0.35, y - 12, w * 0.25, 24), pipe_col)
		draw_rect(Rect2(w * 0.6, y - 30, w * 0.4 - 20, 60), pipe_col)
		# 幫浦（電池）
		draw_rect(Rect2(20, y - 50, 130, 100), Color("#4ecdc4"))
		draw_string(font, Vector2(20, y + 8), "9V", HORIZONTAL_ALIGNMENT_CENTER, 130, 30, Color("#14182b"))
		# 水流粒子：細管內一樣的流量（速度變快但管子細）
		for i in 22:
			var x := fmod(_t * 160.0 + i * 45.0, w - 170.0) + 150.0
			var narrow := x > w * 0.35 and x < w * 0.6
			var dy := sin(i * 1.7) * (6.0 if narrow else 18.0)
			draw_circle(Vector2(x, y + dy), 5.0, Color("#7dfcff"))
		# 標籤
		var lab := [[Vector2(20, y - 62), I18n.t("Voltage = pressure"), Color("#7bd389")],
			[Vector2(w * 0.35, y - 30), I18n.t("Resistor = narrow pipe"), Color("#c9b79c")],
			[Vector2(w * 0.62, y + 56), I18n.t("Current = flow"), Color("#7dfcff")]]
		for l in lab:
			draw_string(font, l[0], l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, l[2])
		draw_string(font, Vector2(w * 0.62, y - 44), "I = V ÷ R", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#ffd23f"))
