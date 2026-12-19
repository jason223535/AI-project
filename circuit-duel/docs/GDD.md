# Circuit Duel — 遊戲設計與上架計畫 (v0.1)

## 1. 一句話定位
**「自己接電路當武器」的回合制對戰遊戲**：玩家在工坊用電池、電阻、電容、二極體、電晶體等元件串出武器，傷害與風險由 Ohm's law 即時算出；設計不當會過載反噬 (arc flash)。

差異化：市面上的電路題材多是「解謎/教學」(接線讓燈亮)，把**電學取捨變成戰鬥 build** 的很少。工程背景讓元件效果「有根據」，可當行銷賣點（STEM、Maker 社群、教育市場）。

## 2. 核心循環
```
工坊配裝 ──▶ 對戰 (回合制, vs AI) ──▶ 勝: 解鎖下一關 / 敗: 回工坊改電路
   ▲                                                    │
   └────────────────────────────────────────────────────┘
```

## 3. 電路模型（MVP 版本，見 `scripts/circuit.gd`）

| 量 | 公式 | 說明 |
|---|---|---|
| V | Σ 電池電壓 | 串聯相加 |
| R | 2 Ω (內阻) + Σ 電阻 | |
| I | V / R | Ohm's law |
| I_max | 6 A + Heatsink | 安全電流上限 |
| 過載 | I > I_max | 每次開火反噬 (I − I_max)·V·0.25 HP |
| Fuse | I 箝位於 I_max | 不反噬，但傷害封頂 |
| P | I²·R | 輸出功率 |
| Damage | P × 0.25 × Π gain | Transistor ×1.5、Capacitor ×1.6 |
| Energy | 1 + ⌈P·gain/40⌉ + 額外 | 高功率武器較耗能 |

元件效果：

| 元件 | 點數 | 效果 |
|---|---|---|
| AA Cell / 9V / Li-ion | 1 / 2 / 4 | 3 V / 9 V / 24 V |
| Resistor 2Ω / 5Ω | 1 | 限流：降傷害、降能耗、避免過載 |
| Capacitor | 2 | ×1.6 傷害，開火後冷卻 1 回合 |
| Inductor | 2 | 反電動勢：2 回合各 20% 持續傷害（無視防禦） |
| Diode | 2 | 單向導通：穿透 Insulate 防禦 |
| LED | 1 | 閃光：敵方下一擊 35% miss |
| Transistor | 3 | ×1.5 傷害，+2 能量 |
| Heatsink | 2 | I_max +4 A |
| Fuse | 1 | 過流箝位，不反噬 |

限制：每把武器 5 格、10 點；每人 2 把武器。每回合行動：武器 A / 武器 B / Insulate (−60% 傷害) / Recharge (+5 能量)。HP 150、能量上限 12、每回合 +3。

平衡模擬結果（`tests/run_tests.gd`，AI vs AI，各 400 場）：

| 玩家配裝 | Stage 1 | Stage 2 | Stage 3 |
|---|---|---|---|
| 初始配裝 | 100% | 0% | 0% |
| 調整後配裝 (24V Rail + 18V Diode Needle) | 100% | 100% | 72% |

→ 刻意設計：第 1 關教學，第 2 關起**必須回工坊改電路**，逼玩家理解限流與取捨。真人玩家勝率會比 AI 高，正式版需再以 playtest 調整。

## 4. 平台策略

| 階段 | 平台 | 重點 |
|---|---|---|
| 1 | Steam (Win/Mac/Linux) | 先上 Steam 頁面 + 免費 Demo，收 wishlist |
| 2 | Android | 同一專案匯出 AAB；UI 已是大按鈕 / 觸控友善、橫向 |
| 3 | iOS | 需 macOS + Xcode 匯出 |

技術上已預先處理：
- Renderer 用 **GL Compatibility**（低階手機/舊顯卡都能跑）
- `stretch_mode = canvas_items` + `aspect = expand`：自動適應 16:9 / 19.5:9 / 平板
- UI 只用 Button/觸控，不依賴 hover 或右鍵
- 純邏輯 (`Circuit`, `BattleEngine`) 與 UI 分離，日後要加連線對戰或換 UI 不必重寫規則

Steam 整合：使用 GodotSteam (GDExtension) 做成就、Steam Cloud、排行榜；手機版以 `OS.has_feature("mobile")` 判斷不載入。

## 5. 費用與門檻（⚠ 金額/規則可能已變動，上架前請到官方頁面查證）

| 項目 | 費用（以撰寫時所知） | 備註 |
|---|---|---|
| Steam Direct | USD 100 / 每款遊戲 | 營收達一定門檻可回收；需報稅資料、銀行帳戶 |
| Steam 抽成 | 30%（高營收級距遞減） | |
| Google Play 開發者 | USD 25 一次性 | 新個人帳號有封閉測試人數與天數要求 |
| Apple Developer | USD 99 / 年 | 必須有 Mac |
| Godot | 免費 (MIT) | 無版稅 |
| 美術/音效 | 0 ~ 數萬台幣 | 可先用 itch.io/Kenney 等 CC0 素材；AI 生成素材上 Steam 需在問卷揭露 |

## 6. Roadmap

| 里程碑 | 內容 | 估計工時 (兼職) |
|---|---|---|
| **M0 原型 (完成)** | 元件系統、工坊、3 關 AI 對戰、存檔、測試 | — |
| M1 可玩 Demo | 元件圖示與電路圖視覺化、音效、8–10 關、教學關、中文/英文在地化 | 4–6 週 |
| M2 Steam 頁面 | 膠囊圖、截圖、預告片；開 Coming Soon 收 wishlist；Steam Next Fest 報名 | 2 週 |
| M3 內容擴充 | 並聯電路（分流）、AC/頻率元件、敵人 Boss 機制、Roguelite 模式（隨機元件獎勵） | 6–10 週 |
| M4 Steam 上架 | 成就、雲端存檔、平衡、在地化 | 2–4 週 |
| M5 手機版 | 觸控微調、Android AAB、IAP 或付費版、iOS | 3–4 週 |
| M6（選配） | 1v1 非同步 PvP：上傳配裝讓別人的 AI 打（不需即時伺服器） | 4 週 |

## 7. 風險

| 風險 | 影響 | 對策 |
|---|---|---|
| 題材偏硬，一般玩家看不懂電學 | 轉換率低 | 數值永遠用「傷害/能量/反噬」呈現，電學當彩蛋；教學關 |
| 回合制 vs AI 重玩性不足 | 評價、留存 | M3 加 Roguelite 模式 / 每日挑戰；M6 非同步 PvP |
| 美術是最大工時黑洞 | 延期 | 走極簡「電路板/示波器」風格，用 shader + 向量圖，不畫角色 |
| 兼職開發拖太長 | 失去動力 | 以 Steam Next Fest 檔期為硬性 deadline |
| 手機變現與 Steam 付費模式衝突 | 定價混亂 | Steam 買斷 (USD 4.99–7.99)；手機「免費試玩 3 關 + 一次性解鎖」，不放廣告 |

## 8. 下一步建議（優先順序）
1. 自己玩 30 分鐘，記下「最想改的 3 件事」
2. 決定美術方向（建議：示波器綠 / PCB 綠底 + 元件 schematic symbol 作圖示）
3. ~~電路圖視覺化~~（已完成：`CircuitView`）→ 下一步可加開火時電流沿走線衝向 OUTPUT 的動畫、音效
4. 開 Steam 開發者帳號並準備 Coming Soon 頁面（越早開越早累積 wishlist）
