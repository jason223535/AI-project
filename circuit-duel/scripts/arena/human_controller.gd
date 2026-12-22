class_name HumanController
extends FighterController
## 讀 InputMap 動作（鍵盤、手把、觸控虛擬按鈕都對應到同一組 action）。

var prefixes: Array[String] = []


func _init(p: Array[String]) -> void:
	prefixes = p


func update(_f: Node, _delta: float) -> void:
	move_x = 0.0
	jump = false
	drop = false
	fire = [false, false]
	guard = false
	special = false
	dash = false
	attack = false
	down = false
	for p in prefixes:
		move_x += Input.get_action_strength(p + "_right") - Input.get_action_strength(p + "_left")
		jump = jump or Input.is_action_just_pressed(p + "_jump")
		drop = drop or Input.is_action_just_pressed(p + "_down")
		fire[0] = fire[0] or Input.is_action_pressed(p + "_fire1")
		fire[1] = fire[1] or Input.is_action_pressed(p + "_fire2")
		guard = guard or Input.is_action_pressed(p + "_guard")
		special = special or Input.is_action_just_pressed(p + "_super")
		attack = attack or Input.is_action_just_pressed(p + "_attack")
		down = down or Input.is_action_pressed(p + "_down")
		dash = dash or Input.is_action_just_pressed(p + "_dash")
	move_x = clampf(move_x, -1.0, 1.0)
