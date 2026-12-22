class_name InputSetup
extends RefCounted
## 在執行期建立輸入對應（避免手寫 project.godot 的 InputEvent 序列化）。
## P1：WASD + J/K/L（或 Space 跳）  · 手把 0
## P2：方向鍵 + , . /（或 Numpad 1/2/3） · 手把 1
## 手把：左搖桿/D-pad 移動、A 跳、X 武器1、B 武器2、RB 防禦、Y 必殺、下 = 穿越平台
## 必殺：P1 = I，P2 = ; 或 Numpad 4
## 衝刺：P1 = 左 Shift / O，P2 = ' 或 Numpad 5，手把 LB
## 近身攻擊：P1 = U，P2 = M 或 Numpad 0，手把 RT；下 + 攻擊 = 挑飛

const ACTIONS := ["left", "right", "jump", "down", "fire1", "fire2", "guard", "super", "dash", "attack"]


static func ensure() -> void:
	if InputMap.has_action("p1_left"):
		return
	var keys := {
		"p1": {"left": [KEY_A], "right": [KEY_D], "jump": [KEY_W, KEY_SPACE], "down": [KEY_S],
			"fire1": [KEY_J], "fire2": [KEY_K], "guard": [KEY_L], "super": [KEY_I], "dash": [KEY_SHIFT, KEY_O], "attack": [KEY_U]},
		"p2": {"left": [KEY_LEFT], "right": [KEY_RIGHT], "jump": [KEY_UP], "down": [KEY_DOWN],
			"fire1": [KEY_COMMA, KEY_KP_1], "fire2": [KEY_PERIOD, KEY_KP_2], "guard": [KEY_SLASH, KEY_KP_3], "super": [KEY_SEMICOLON, KEY_KP_4], "dash": [KEY_APOSTROPHE, KEY_KP_5], "attack": [KEY_M, KEY_KP_0]},
	}
	var pad := {"jump": JOY_BUTTON_A, "fire1": JOY_BUTTON_X, "fire2": JOY_BUTTON_B,
		"guard": JOY_BUTTON_RIGHT_SHOULDER, "super": JOY_BUTTON_Y, "dash": JOY_BUTTON_LEFT_SHOULDER, "left": JOY_BUTTON_DPAD_LEFT,
		"right": JOY_BUTTON_DPAD_RIGHT, "down": JOY_BUTTON_DPAD_DOWN}
	for p in ["p1", "p2"]:
		var device := 0 if p == "p1" else 1
		for a in ACTIONS:
			var name: String = p + "_" + a
			InputMap.add_action(name, 0.3)
			for k in keys[p][a]:
				var ev := InputEventKey.new()
				ev.physical_keycode = k
				if k == KEY_SHIFT:
					ev.location = KEY_LOCATION_LEFT   # 只用左 Shift（右 Shift 靠近 P2 的按鍵）
				InputMap.action_add_event(name, ev)
			if not pad.has(a):
				continue      # attack 用扳機（類比軸），下面另外加
			var jb := InputEventJoypadButton.new()
			jb.device = device
			jb.button_index = pad[a]
			InputMap.action_add_event(name, jb)
		for pair in [["left", -1.0], ["right", 1.0]]:
			var jm := InputEventJoypadMotion.new()
			jm.device = device
			jm.axis = JOY_AXIS_LEFT_X
			jm.axis_value = pair[1]
			InputMap.action_add_event(p + "_" + pair[0], jm)
		var rt := InputEventJoypadMotion.new()
		rt.device = device
		rt.axis = JOY_AXIS_TRIGGER_RIGHT
		rt.axis_value = 1.0
		InputMap.action_add_event(p + "_attack", rt)
		var down := InputEventJoypadMotion.new()
		down.device = device
		down.axis = JOY_AXIS_LEFT_Y
		down.axis_value = 1.0
		InputMap.action_add_event(p + "_down", down)
