extends Control
## 畫面切換器：Menu / Workshop / Battle。UI 全部以程式建立，免美術資源即可跑。

const MenuScreen := preload("res://scripts/ui/menu.gd")
const WorkshopScreen := preload("res://scripts/ui/workshop.gd")
const StageSelectScreen := preload("res://scripts/ui/stage_select.gd")
const HowToScreen := preload("res://scripts/ui/howto.gd")
const RunRewardScreen := preload("res://scripts/ui/run_reward.gd")
const SwarmScreen := preload("res://scripts/swarm/swarm.gd")
const DeckBattleScreen := preload("res://scripts/ui/deck_battle.gd")
const DeckChoiceScreen := preload("res://scripts/ui/deck_choice.gd")

## 訓練場的假人與它的練習武器（弱槍）
const TRAINING_BOT := {"name": "Training Bot", "ai": 0.0, "color": "#8a93b8", "arena": "lab", "hp": 0.6,
	"weapons": [{"name": "Practice Zapper", "parts": ["bat_9v"]}, {"name": "Practice Zapper", "parts": ["bat_9v"]}]}

var current: Node


func _ready() -> void:
	theme = _make_theme()
	var bg := ColorRect.new()
	bg.color = Color("#14182b")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	show_menu()


func _swap(screen: Node) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)
	if screen is Control:
		(screen as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_menu() -> void:
	Sfx.play_music("menu")
	var m := MenuScreen.new()
	m.start_battle.connect(show_battle.bind("cpu"))
	m.start_versus.connect(show_battle.bind("2p"))
	m.open_workshop.connect(show_workshop)
	m.open_stages.connect(show_stage_select)
	m.open_howto.connect(show_howto)
	m.start_swarm.connect(show_swarm)
	_swap(m)


func show_howto() -> void:
	Sfx.play_music("menu")
	Game.howto_seen = true
	Game.save_game()
	var h := HowToScreen.new()
	h.back.connect(show_menu)
	h.start_training.connect(show_battle.bind("training"))
	_swap(h)


func show_stage_select() -> void:
	Sfx.play_music("menu")
	var st := StageSelectScreen.new()
	st.back.connect(show_menu)
	st.picked.connect(func(i: int):
		Game.stage = i
		Game.save_game()
		show_battle("cpu"))
	_swap(st)


func show_workshop() -> void:
	Sfx.play_music("menu")
	var w := WorkshopScreen.new()
	w.back.connect(show_menu)
	_swap(w)


# ---------- 元件風暴（割草動作原型） ----------

func show_swarm() -> void:
	Sfx.play_music("battle")
	var s := SwarmScreen.new()
	s.quit.connect(show_menu)
	s.retry.connect(show_swarm)
	_swap(s)


# ---------- 電路牌組（回合制原型） ----------

func start_deck() -> void:
	Game.deck_run = DeckRun.new()
	if Game.deck_best == 0:
		_deck_choice("intro", show_deck_node)
	else:
		show_deck_node()


func _deck_choice(mode: String, next: Callable) -> void:
	Sfx.play_music("menu")
	var s := DeckChoiceScreen.new()
	s.run = Game.deck_run
	s.mode = mode
	s.done.connect(next)
	s.retry.connect(start_deck)
	s.quit.connect(show_menu)
	_swap(s)


## 目前這一站：工作台或戰鬥。
func show_deck_node() -> void:
	var r: DeckRun = Game.deck_run
	if r.kind() == "bench":
		_deck_choice("bench", func():
			r.advance()
			show_deck_node())
		return
	Sfx.play_music("boss" if r.kind() == "boss" else "battle")
	var s := DeckBattleScreen.new()
	s.run = r
	s.finished.connect(func(won: bool):
		if not won:
			r.battle_lost()
			_deck_choice("lost", show_menu)
		elif r.battle_won(s.b.hp):
			Game.deck_wins += 1
			Game.deck_best = DeckRun.NODES.size()
			_deck_choice("won", show_menu)
		else:
			Game.deck_best = maxi(Game.deck_best, r.node + 1)
			_deck_pending()
		Game.save_game())
	s.quit.connect(show_menu)
	_swap(s)


## 戰鬥後依序顯示該拿的獎勵，拿完往下一站。
func _deck_pending() -> void:
	var r: DeckRun = Game.deck_run
	if r.pending.is_empty():
		r.advance()
		show_deck_node()
	else:
		_deck_choice(r.pending.pop_front(), _deck_pending)


# ---------- 遠征（Roguelite 原型） ----------

func start_run() -> void:
	Game.run = Run.new()
	show_run_reward()       # 出發前先選一個起始獎勵


func show_run_room(force_touch: bool = false) -> void:
	var r: Run = Game.run
	var room := r.current_room()
	var touch := DisplayServer.is_touchscreen_available() or force_touch
	Sfx.play_music("boss" if room.boss else "battle")
	var a := Arena.new()
	a.setup({"mode": "run", "touch": touch, "arena": "lab", "waves": room.waves,
		"run": {"room": r.room, "rooms": Run.ROOMS, "last": r.is_last()},
		"title": "%s - %s" % [I18n.t("Room %d/%d") % [r.room + 1, Run.ROOMS], I18n.t(room.title)],
		"hint": I18n.t("Move A/D or Arrows · Jump W / Up / Space (double jump) · Drop S / Down · Combo U (S+U launch) · Fire J, K · Guard L · Dash Shift / O · Super I · Esc menu"),
		"p1": {"name": "Volt", "tag": "P1", "color": Color("#4ecdc4"), "weapons": r.weapons,
			"controller": HumanController.new(["p1", "p2"] as Array[String]),
			"hp": r.hp, "max_hp": r.max_hp, "mods": r.mods}})
	a.finished.connect(func(w: int):
		if w == 0:
			var cleared := r.room + 1
			if r.room_cleared(a.fighters[0].hp):
				Game.run_clears += 1
				a.result_note = I18n.t("Upgrades: ") + ", ".join(r.taken.map(func(n): return I18n.t(n)))
			Game.run_best = maxi(Game.run_best, cleared)
		else:
			r.failed()
		Game.save_game())
	a.run_next.connect(show_run_reward)
	a.retry_pressed.connect(start_run)
	a.menu_pressed.connect(show_menu)
	_swap(a)


func show_run_reward() -> void:
	Sfx.play_music("menu")
	var s := RunRewardScreen.new()
	s.run = Game.run
	s.picked.connect(show_run_room)
	s.quit_run.connect(func():
		Game.run.failed()
		show_menu())
	_swap(s)


## mode: "cpu" = 玩家 vs AI（關卡）、"2p" = 同機雙人、"demo" = AI vs AI（展示/截圖）、"training" = 訓練場
func show_battle(mode: String = "cpu", force_touch: bool = false) -> void:
	var enemy: Dictionary = TRAINING_BOT if mode == "training" else Game.current_enemy()
	var touch := (DisplayServer.is_touchscreen_available() or force_touch) and mode != "demo"
	var p1_ctrl: FighterController
	var p2_ctrl: FighterController
	match mode:
		"2p":
			p1_ctrl = HumanController.new(["p1"] as Array[String])
			p2_ctrl = HumanController.new(["p2"] as Array[String])
			touch = false
		"demo":
			p1_ctrl = AIController.new(0.7)
			p2_ctrl = AIController.new(enemy.ai, -1, enemy.style)
		"training":
			p1_ctrl = HumanController.new(["p1", "p2"] as Array[String])
			p2_ctrl = TrainingDummyController.new()
		_:
			# 單人：兩組鍵位都可以操作 P1
			p1_ctrl = HumanController.new(["p1", "p2"] as Array[String])
			p2_ctrl = AIController.new(enemy.ai, -1, enemy.style)
	var hint := I18n.t("Move A/D or Arrows · Jump W / Up / Space (double jump) · Drop S / Down · Combo U (S+U launch) · Fire J, K · Guard L · Dash Shift / O · Super I · Esc menu")
	if mode == "2p":
		hint = I18n.t("P1: A D W S + J K L, Combo U, Dash Shift, Super I     P2: Arrows + , . /, Combo M, Dash ', Super ;  (or Numpad 0-5)     Gamepads supported")
	var training := mode == "training"
	# Boss 關換 Boss 曲；訓練場維持選單曲（輕鬆一點）
	Sfx.play_music("menu" if training else ("boss" if mode == "cpu" and enemy.get("boss", false) else "battle"))
	var a := Arena.new()
	a.setup({"tutorial": training,
		"mode": mode, "touch": touch, "hint": hint, "time_limit": 99.0,
		"arena": enemy.arena, "title": I18n.t("Training Ground") if training else (Game.stage_title(Game.stage) if mode != "2p" else ""),
		"p1": {"name": "Volt", "tag": "P1", "color": Color("#4ecdc4"), "weapons": Game.weapons, "controller": p1_ctrl},
		"p2": {"name": enemy.name if mode != "2p" else "Ampere", "tag": "BOT" if training else ("CPU" if mode != "2p" else "P2"),
			"color": Color(enemy.color) if mode != "2p" else Color("#ff9f43"), "weapons": enemy.weapons, "controller": p2_ctrl,
			"hp_mult": float(enemy.get("hp", 1.0)) if mode != "2p" else 1.0,
			"special": enemy.get("special", "") if mode in ["cpu", "demo"] else ""},
	})
	a.finished.connect(func(w: int):
		if training:
			Game.tutorial_done = true
			Game.save_game()
		if mode == "cpu" and w == 0:
			var names: Array = []
			for n in Game.on_battle_won():
				names.append(I18n.t(n))
			if not names.is_empty():
				a.result_note = I18n.t("Unlocked: ") + ", ".join(names))
	a.menu_pressed.connect(show_menu)
	a.workshop_pressed.connect(show_workshop)
	if training:
		a.retry_pressed.connect(func():
			Game.stage = 0
			show_battle("cpu"))
	else:
		a.retry_pressed.connect(show_battle.bind(mode))
	_swap(a)


## 大字體、大按鈕：同一套 UI 可在 Steam (滑鼠) 與手機 (觸控) 使用。
func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = ThemeDB.fallback_font
	t.default_font_size = 22
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#262c4a")
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(12)
	normal.border_color = Color("#3d4676")
	normal.set_border_width_all(2)
	var hover := normal.duplicate()
	hover.bg_color = Color("#323a63")
	hover.border_color = Color("#ffd23f")
	var pressed := normal.duplicate()
	pressed.bg_color = Color("#ffd23f")
	var disabled := normal.duplicate()
	disabled.bg_color = Color("#1b1f36")
	disabled.border_color = Color("#262c4a")
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_pressed_color", "Button", Color("#14182b"))
	t.set_color("font_disabled_color", "Button", Color("#5a6190"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#1c2140")
	panel.set_corner_radius_all(12)
	panel.set_content_margin_all(14)
	t.set_stylebox("panel", "PanelContainer", panel)
	return t
