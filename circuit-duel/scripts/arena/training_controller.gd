class_name TrainingDummyController
extends FighterController
## 訓練場假人：站著不動、永遠面向玩家；只在「防禦」與「擊倒」步驟定時開一槍。

var _t := 1.5


func update(f: Node, delta: float) -> void:
	var me := f as Fighter
	move_x = 0.0
	jump = false
	drop = false
	guard = false
	fire = [false, false]
	if me.opponent:
		me.facing = 1 if me.opponent.position.x > me.position.x else -1
	var step := ""
	if me.arena and me.arena.has_method("tutorial_step_id"):
		step = me.arena.tutorial_step_id()
	var period := 2.2 if step == "guard" else (3.2 if step == "defeat" else 0.0)
	if period <= 0.0:
		_t = 1.2
		return
	_t -= delta
	if _t <= 0.0:
		_t = period
		fire[0] = true
