# Circuit Duel（原型）

用電子元件自組武器的回合制對戰遊戲。武器數值直接由簡化的 DC 串聯電路（Ohm's law）算出。引擎：**Godot 4.5**，目標先上 Steam（Windows/macOS/Linux），再上 Android/iOS。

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

包含公式驗證、規則驗證、AI vs AI 平衡模擬（每關 400 場）。

自動截圖導覽（需要顯示器或 xvfb）：

```bash
godot --path . res://tests/tour.tscn -- /path/to/output_dir
```

## 結構

| 路徑 | 用途 |
|---|---|
| `scripts/components.gd` | 元件資料（電壓、電阻、點數、效果）——**調平衡改這裡** |
| `scripts/circuit.gd` | 元件列表 → V / R / I / P → 傷害、能量、反噬 |
| `scripts/battle_engine.gd` | 回合制規則 + AI（純邏輯，可測試） |
| `scripts/game_state.gd` | Autoload `Game`：配裝、關卡、存檔 `user://save.json` |
| `scripts/main.gd` | 畫面切換 + 觸控友善 Theme |
| `scripts/ui/circuit_view.gd` | 電路圖繪製（IEC 60617 風格符號、電流光點動畫、過載火花），工坊與對戰共用 |
| `scripts/ui/*.gd` | Menu / Workshop / Battle 畫面（全程式建立 UI） |
| `tests/` | Headless 測試與截圖導覽 |
| `docs/GDD.md` | 遊戲設計與上架 roadmap |
