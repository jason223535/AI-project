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

即時對戰平衡模擬（AI vs AI 真實物理，`--fixed-fps` 讓它比即時快很多；同時檢查 9 關敵人武器合法、玩家進度配裝只用已解鎖元件；結尾加 `-- 7` 只跑第 7 關）：

```bash
godot --headless --path . --fixed-fps 60 res://tests/sim.tscn
```

地雷落點回歸測試（各場地、各位置、Arena 平移/縮放下都要落在地圖內）：

```bash
godot --headless --path . --fixed-fps 60 res://tests/mine_test.tscn
```

訓練場流程測試（模擬按鍵走完 8 個步驟，確認假人最後一步前打不倒）：

```bash
godot --headless --path . --fixed-fps 60 res://tests/training_test.tscn
```

背景音樂（程序化合成，改 `scripts/audio/music_bank.gd` 的歌曲資料後重新產生）：

```bash
godot --headless --path . -s res://tools/render_music.gd   # 輸出 assets/music/{menu,battle,boss}.wav
```

三首可無縫循環：選單/工坊/教學/訓練場＝menu（D 小調 96 BPM）、一般關＝battle（A 小調 140 BPM）、Boss 關＝boss（E 弗里吉安 150 BPM）。WAV 匯入時壓成 QOA（三首合計約 640 KB）。主選單「聲音」三段切換：音樂＋音效 → 只有音效 → 全關。

音效試聽（輸出成 WAV）：

```bash
godot --headless --path . -s tests/export_sfx.gd -- /path/to/output_dir
```

自動截圖導覽（需要顯示器或 xvfb）：

```bash
godot --path . res://tests/tour.tscn -- /path/to/output_dir
```

## 多語系

- 程式碼裡寫英文，顯示前經過 `I18n.t()`；譯文在 `scripts/i18n.gd` 的 `ZH_TW` 對照表。第一次啟動依系統語系選預設語言，主選單「Language / 語言」可切換。
- `tests/run_tests.gd` 會檢查每個 `I18n.t("...")` 字串和元件、場地名稱都有中文，漏翻會 FAIL。
- 新增或修改中文後要重新裁剪字型（Godot 內建字型和網頁版都沒有中文字）：

```bash
pip install fonttools
```

```bash
python3 tools/build_font.py /path/to/NotoSansTC-Medium.ttf
```

原始字型從 Google Fonts 下載 Noto Sans TC。玩家自己輸入的中文武器名若有字型裡沒收的字：桌機、手機會用系統字型補，網頁版可能顯示方框。

## 網頁版（直接在瀏覽器用鍵盤玩）

```bash
godot --headless --path . --export-release "Web" build/web/index.html
```

`build/web` 可直接上傳 itch.io / GitHub Pages（單執行緒版本，不需特殊 HTTP header）。若託管有單檔 32 MiB 或副檔名限制，再跑：

```bash
python3 tools/package_web.py build/web dist/web
```

需先在 Godot 安裝 4.5.1 export templates（Editor → Manage Export Templates）。

## 操作

| | P1 | P2（同機雙人） |
|---|---|---|
| 移動 / 跳 / 穿越平台 | A D / W 或 Space / S | ← → / ↑ / ↓ |
| 武器 1 / 武器 2 / 防禦 | J / K / L | , . / （或 Numpad 1 2 3） |
| 手把 | 第 1 支：搖桿移動、A 跳、X/B 武器、RB 防禦 | 第 2 支 |

新玩家：主選單第一顆（黃色）是「新手教學」：7 頁圖解（水管比喻講電壓/電阻/電流、安全 vs 過載範例、元件/輸出裝置一覽、操作、技巧），最後接「訓練場」（移動 → 跳 → 二段跳 → 穿平台 → 武器 1/2 → 防禦 → 擊倒假人，無時間限制、不會死）。工坊右側會依目前電路給白話建議。

測試後面關卡：「選擇關卡」右上角開「測試：全部解鎖」（不影響真正進度）。

單人模式兩組鍵位都能操作 P1；觸控裝置自動顯示虛擬按鈕。Esc 回選單。

打擊回饋：命中時 hit-stop（0.035–0.12 s，依傷害）、擠壓伸展、方向性火花、衝擊環、重擊白閃、震畫面；手把震動（真人玩家）；手機震動需在 Android export preset 勾選 `VIBRATE` 權限。

## 結構

| 路徑 | 用途 |
|---|---|
| `scripts/components.gd` | 元件資料（電壓、電阻、點數、效果）——**調平衡改這裡** |
| `scripts/circuit.gd` | 元件列表 + 輸出裝置 → V / R / I / P → 傷害、能量、反噬 |
| `scripts/emitters.gd` | 輸出裝置：電弧槍 / 電擊棒 / 特斯拉線圈 / 電容地雷（倍率、距離、解鎖） |
| `scripts/arena/arena.gd` | 對戰場地、HUD、回合流程、觸控按鈕版面、移動平台與電弧柱機關 |
| `scripts/arena/arena_layouts.gd` | 3 個場地（PCB Lab / Substation / Data Center）的平台、機關、背景繪製 |
| `scripts/arena/fighter.gd` | 角色：移動/跳躍/防禦/開火/受擊 + 程序化繪圖 |
| `scripts/arena/bolt.gd` · `mine.gd` · `effects.gd` | 電弧彈、地雷、火花/閃電/揮擊弧與傷害數字 |
| `scripts/arena/*controller.gd` | 控制器介面：玩家 (InputMap) / AI |
| `scripts/arena/input_setup.gd` | 鍵盤、手把對應（P1/P2） |
| `scripts/audio/sfx_bank.gd` | 程序化合成音效（無音檔）：開火、命中、格擋、過載電弧、K.O.… |
| `scripts/audio/sfx.gd` | Autoload `Sfx`：播放器池、所有按鈕自動 click 音 |
| `scripts/game_state.gd` | Autoload `Game`：9 關資料（敵人、場地、AI 風格）、元件解鎖、存檔 `user://save.json` |
| `scripts/main.gd` | 畫面切換 + 觸控友善 Theme |
| `scripts/i18n.gd` | 多語系（English / 繁體中文）：`I18n.t("英文原文")` 查表，選單可切換，存進存檔 |
| `assets/fonts/` | 裁剪過的 Noto Sans TC（91 KB，SIL OFL 1.1），中英文共用 |
| `tools/build_font.py` | 掃描程式字串重新裁剪字型（新增翻譯後要重跑） |
| `scripts/ui/circuit_view.gd` | 電路圖繪製（IEC 60617 風格符號、電流光點動畫、過載火花），工坊與對戰 HUD 共用 |
| `scripts/ui/*.gd` | Menu / Workshop / Stage Select 畫面（全程式建立 UI） |
| `tests/` | Headless 測試與截圖導覽 |
| `docs/GDD.md` | 遊戲設計與上架 roadmap |
