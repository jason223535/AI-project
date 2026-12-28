extends Control
## 電路牌組：戰鬥之間的畫面。mode：
## "intro" 玩法說明 / "card" 三選一拿新卡 / "relic" 三選一拿模組 / "bench" 工作台 / "won" / "lost"

signal done
signal retry
signal quit

var run: DeckRun
var mode := "card"
var _vb: VBoxContainer


## 可點的卡片
class CardView extends Control:
	signal pressed
	var id := ""
	var hover := false

	func _init(card_id: String, w: float) -> void:
		id = card_id
		custom_minimum_size = Vector2(w, w * 1.4)
		mouse_entered.connect(func(): hover = true; queue_redraw())
		mouse_exited.connect(func(): hover = false; queue_redraw())
		tooltip_text = "%s：%s" % [I18n.t(CardDB.CARDS[id].name), I18n.t(CardDB.CARDS[id].desc)]

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	func _draw() -> void:
		CardArt.draw_card(self, Rect2(Vector2.ZERO, size), id, {"hover": hover})


func _ready() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	add_child(margin)
	_vb = VBoxContainer.new()
	_vb.add_theme_constant_override("separation", 14)
	margin.add_child(_vb)
	match mode:
		"intro":
			_intro()
		"card":
			_cards()
		"relic":
			_relics()
		"bench":
			_bench()
		_:
			_result()


func _title(s: String, col: Color = Color("#ffd23f")) -> void:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(l)


func _line(s: String, size: int = 20, col: Color = Color("#c8d0f0")) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vb.add_child(l)
	return l


func _btn(parent: Control, s: String, cb: Callable, w: float = 260.0) -> Button:
	var bt := Button.new()
	bt.text = s
	bt.custom_minimum_size = Vector2(w, 56)
	bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bt.pressed.connect(cb)
	parent.add_child(bt)
	return bt


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	_vb.add_child(row)
	return row


func _spacer() -> void:
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_vb.add_child(sp)


func _status() -> void:
	_line(I18n.t("HP %d / %d   ·   Deck: %d cards") % [run.hp, run.max_hp, run.deck.size()], 18, Color("#7bd389"))


## 目前牌組（小卡）。on_pick 有給的話可以點。
func _deck_grid(on_pick: Callable = Callable()) -> void:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	_vb.add_child(flow)
	var sorted := run.deck.duplicate()
	sorted.sort()
	for id: String in sorted:
		var cv := CardView.new(id, 78.0 if on_pick.is_valid() else 64.0)
		if on_pick.is_valid():
			cv.pressed.connect(on_pick.bind(id))
		flow.add_child(cv)


func _intro() -> void:
	_title(I18n.t("Circuit Deck"))
	_spacer()
	for s in ["Each turn you draw 5 parts. Wire some of them into the board, then power on.",
			"The board has 3V built in; batteries add more. Every load shares the current: more loads, less current each.",
			"Each load's effect = current x its multiplier. The board shows the result before you commit.",
			"Go past the safe current and you overload: you take damage and the last load burns out.",
			"Enemies show what they will do next. Win a battle to add a new part to your deck."]:
		_line(I18n.t(s), 21).custom_minimum_size = Vector2(900, 0)
	_spacer()
	_btn(_vb, I18n.t("Start"), func(): done.emit()).grab_focus.call_deferred()
	_btn(_vb, I18n.t("Menu"), func(): quit.emit(), 180)


func _cards() -> void:
	_title(I18n.t("Pick a new part for your deck"))
	_status()
	_spacer()
	var row := _row()
	for id: String in run.card_offers():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		row.add_child(col)
		var cv := CardView.new(id, 190.0)
		cv.pressed.connect(func():
			run.add_card(id)
			Sfx.play("go", 1.2, -6.0, 0.0)
			done.emit())
		col.add_child(cv)
		var d := Label.new()
		d.text = I18n.t(CardDB.CARDS[id].desc)
		d.custom_minimum_size = Vector2(190, 66)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_size_override("font_size", 16)
		d.add_theme_color_override("font_color", Color("#c8d0f0"))
		col.add_child(d)
	_spacer()
	_line(I18n.t("Your deck"), 16, Color("#8a93b8"))
	_deck_grid()
	_btn(_vb, I18n.t("Skip"), func(): done.emit(), 180)


func _relics() -> void:
	_title(I18n.t("Elite down! Pick a module"))
	_status()
	_spacer()
	var row := _row()
	for id: String in run.relic_offers():
		var r: Dictionary = CardDB.RELICS[id]
		var bt := Button.new()
		bt.text = "%s\n\n%s" % [I18n.t(r.name), I18n.t(r.desc)]
		bt.custom_minimum_size = Vector2(320, 190)
		bt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bt.pressed.connect(func():
			run.add_relic(id)
			Sfx.play("go", 1.2, -6.0, 0.0)
			done.emit())
		row.add_child(bt)
	_spacer()


func _bench() -> void:
	_title(I18n.t("Workbench"))
	_status()
	_line(I18n.t("Repair yourself, or click a card below to scrap it (a thinner deck draws your best parts more often)."), 18)
	_btn(_vb, I18n.t("Repair +%d HP") % ceili(run.max_hp * DeckRun.BENCH_HEAL), func():
		run.bench_heal()
		done.emit(), 320).grab_focus.call_deferred()
	_spacer()
	_deck_grid(func(id: String):
		run.remove_card(id)
		Sfx.play("crackle", 1.0, -6.0)
		done.emit())
	_spacer()


func _result() -> void:
	_spacer()
	if mode == "won":
		_title(I18n.t("RUN CLEAR!"), Color("#7dffb0"))
		_line(I18n.t("Blackout Core is down. Your final deck:"))
	else:
		_title(I18n.t("BURNED OUT"), Color("#ff6b6b"))
		_line(I18n.t("Reached stop %d of %d. Your deck:") % [run.node + 1, DeckRun.NODES.size()])
	_deck_grid()
	_spacer()
	_btn(_vb, I18n.t("New run"), func(): retry.emit()).grab_focus.call_deferred()
	_btn(_vb, I18n.t("Menu"), func(): quit.emit(), 180)
	_spacer()
