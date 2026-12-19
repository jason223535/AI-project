# Circuit Duel（原型）

用電子元件自組武器的**即時 1v1 人物對戰**遊戲（vs AI / 同機雙人，支援鍵盤、手把、手機觸控）。武器數值直接由簡化的 DC 串聯電路（Ohm's law）算出。引擎：**Godot 4.5**，目標先上 Steam（Windows/macOS/Linux），再上 Android/iOS。

設計與上架計畫見 [`docs/GDD.md`](docs/GDD.md)。

## 執行

1. 下載 [Godot 4.5.x](https://godotengine.org/download)（標準版即可，不需 .NET）
2. Godot → Import → 選 `circuit-duel/project.godot` → Run (F5)

## 測試（headless）

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . -s tests/run_tests.gd
```

即時對戰平衡模擬（AI vs AI 真實物理，`--fixed-fps` 讓它比即時快很多）：

```bash
godot --headless --path . --fixed-fps 60 res://tests/sim.tscn
```

自動截圖導覽（需要顯示器或 xvfb）：

```bash
godot --path . res://tests/tour.tscn -- /path/to/output_dir
```

## 操作

| | P1 | P2（同機雙人） |
|---|---|---|
| 移動 / 跳 / 穿越平台 | A D / W 或 Space / S | ← → / ↑ / ↓ |
| 武器 1 / 武器 2 / 防禦 | J / K / L | , . / （或 Numpad 1 2 3） |
| 手把 | 第 1 支：搖桿移動、A 跳、X/B 武器、RB 防禦 | 第 2 支 |

單人模式兩組鍵位都能操作 P1；觸控裝置自動顯示虛擬按鈕。Esc 回選單。

## 結構

| 路徑 | 用途 |
|---|---|
| `scripts/components.gd` | 元件資料（電壓、電阻、點數、效果）——**調平衡改這裡** |
| `scripts/circuit.gd` | 元件列表 → V / R / I / P → 傷害、能量、反噬 |
| `scripts/arena/arena.gd` | 對戰場地、HUD、回合流程、觸控按鈕版面 |
| `scripts/arena/fighter.gd` | 角色：移動/跳躍/防禦/開火/受擊 + 程序化繪圖 |
| `scripts/arena/bolt.gd` · `effects.gd` | 電弧投射物、火花與傷害數字 |
| `scripts/arena/*controller.gd` | 控制器介面：玩家 (InputMap) / AI |
| `scripts/arena/input_setup.gd` | 鍵盤、手把對應（P1/P2） |
| `scripts/game_state.gd` | Autoload `Game`：配裝、關卡、存檔 `user://save.json` |
| `scripts/main.gd` | 畫面切換 + 觸控友善 Theme |
| `scripts/ui/circuit_view.gd` | 電路圖繪製（IEC 60617 風格符號、電流光點動畫、過載火花），工坊與對戰 HUD 共用 |
| `scripts/ui/*.gd` | Menu / Workshop 畫面（全程式建立 UI） |
| `tests/` | Headless 測試與截圖導覽 |
| `docs/GDD.md` | 遊戲設計與上架 roadmap |
