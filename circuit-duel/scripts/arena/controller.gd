class_name FighterController
extends RefCounted
## 角色「意圖」介面：每個 physics frame 由 Fighter 呼叫 update()，再讀取下列欄位。
## 玩家（鍵盤/手把/觸控）與 AI 都實作同一介面，所以角色程式不分人或電腦。

var move_x := 0.0
var jump := false       # 本幀按下
var drop := false       # 本幀按下（穿越平台）
var fire: Array[bool] = [false, false]   # 按住 = 冷卻好就連發
var guard := false
var special := false    # 本幀按下：過載必殺
var dash := false       # 本幀按下：衝刺
var attack := false     # 本幀按下：近身連段
var down := false       # 按住「下」（下 + 攻擊 = 挑飛）


func update(_f: Node, _delta: float) -> void:
	pass

