# 7 天 AI 網路創業挑戰（v2：非安規方向）

> 方法依《零粉絲用 AI 賺第一個 1000 美金》影片。研究日期 2026-12-01。
> v1（安規文件審查）因「下班不想碰安規＋責任風險」已擱置，保存在 `archive-compliance/`。

## 結論

**優先測試：「工程量測資料 → 一鍵 Excel 報告」Python 自動化（產品化服務）**
把儀器／產線／實驗室吐出的 CSV，變成有 Pass/Fail、Cpk、良率圖的 Excel 報告，客戶之後每次點一下就能更新。

- 定價：US$120（Basic）/ US$250（Standard）/ US$450（Premium）→ US$1,000 ≈ 4–8 單
- 時間限制：每週 < 5 小時 → **只賣固定範圍**的產品化服務，不接無底洞客製
- 作品集 MVP 已完成：`mvp/csv2report.py`（附 `demo_report.xlsx`）

## Day 1：確認後的前提

| 項目 | 你的回答 | 對策略的影響 |
|---|---|---|
| 雇主限制 | 無 | 可公開接案 |
| 排除領域 | 安規（不想碰＋責任風險） | 方向改用 Python／硬體／AI 技能 |
| 熟悉產品 | 電源供應器／充電器、IT/AV | 示範資料用電源產線測試，客戶讀得懂 |
| 每週時數 | < 5 小時 | 只做固定範圍、非同步交付，不做需要實體硬體的案子 |
| 英文 | AI 輔助可以 | 主攻 Fiverr/Upwork；訊息用 AI 潤稿 |

## Day 2：三個方向的市場證據

| 方向 | 付費證據 | 競爭 | 每週 5h 可行？ | 判定 |
|---|---|---|---|---|
| **A. 工程資料 Excel/Python 自動化** | Fiverr 一般 Excel/Python 自動化賣家 209 則評價（Top Rated）；另一個 159 則；已有「automate your engineering data」gig（CSV → 驗證 → KPI → Excel 報告），但數量少 | 一般自動化很擠；**工程／製造利基少** | ✅ 純軟體、可非同步 | **保留・優先** |
| B. ESP32 / IoT 接案 | 大量 gig，多數 US$50–100，評價多半只有 1–9 則，少數 136 則 | 很高、低價競爭 | ❌ 要寄硬體、除錯，範圍會膨脹 | 淘汰 |
| C. AI 工作流程導入（Claude/ChatGPT） | 部落格稱 US$80–350／workflow，但資料多來自 SEO 文、方法不透明；搜到的同類 gig 有 4 個顯示 *On Hold* | 高、信用難建立 | ✅ | **併入 A 當加值**（用 Claude API 解析 PDF 報告 → Excel） |

痛點佐證：Minitab 客戶案例描述「花無數小時把 CMM 量測結果貼進肥大的 Excel」；常見每週流程為「抓 CSV → 重排 → 貼模板 → 更新樞紐」。

**差異化**：別人賣「Excel automation」，你賣「**懂量測與 Cpk 的工程師**幫你做測試資料報告」——客戶不用解釋什麼是 LSL/USL、為何超規要追溯序號。

## Day 3–4：最小可交付版本 ✅

`mvp/csv2report.py`：
- 讀單檔或整個資料夾的 CSV（自動合併、保留來源檔名）
- `limits.csv` 設定 LSL/USL（可單邊）
- 輸出 Summary（整體良率、各參數 mean/std/Cp/Cpk，Cpk 紅黃綠色階、良率長條圖）、Data（超規儲存格標紅）、Failures（序號＋超規值清單）

```bash
pip install pandas openpyxl
python csv2report.py --demo
```

**你要做的**：
1. 打開 `mvp/demo_report.xlsx` 截 3 張圖（Summary、Data 標紅、Failures）→ 作品集
2. 用你自己的一份真實格式 CSV（去識別化）跑一次，記下改程式花多久 → 決定 Basic 範圍

## Day 5–7：找客戶

- `gig-listing.md`：Fiverr / Upwork 上架文案與三階方案
- `lead-radar-prompt.md`：Claude 排程雷達（r/excel、r/manufacturing、r/QualityAssurance、Upwork job）
- 照 Sitalyze 的做法：在 r/excel 等論壇用**截圖**分享「把 3 天測試 CSV 變一鍵報告」的作法（教學分享，不是廣告）

## 風險

| 風險 | 對策 |
|---|---|
| 客製需求無止境，吃掉 5h/週 | 上架就寫死範圍：≤ 3 種 CSV 格式、≤ 20 參數、1 次修改 |
| 資料格式一變，腳本就壞 | 交付時附欄位檢查與清楚錯誤訊息；維護另收費（US$30/次） |
| 客戶資料保密 | 只收去識別化樣本；交付後刪除；可簽 NDA |
| 計算錯誤責任 | 報告註明「工具輸出供參考，客戶需驗證」；附 demo 對照計算 |
| 新帳號曝光低 | 論壇分享＋Upwork 主動投標比等 Fiverr 曝光快 |

## 之後

有 3–5 個客戶後，把最常見的需求（儀器 CSV 格式、SPC 圖）做成**可下載模板 / 小工具**（US$29–49），收入不再綁時間。

## Sources
- [Fiverr – automate engineering data with Python](https://fiverr.com/kamyarzmi/automate-your-engineering-data-with-python)
- [Fiverr Pro – rapidtech1898v2（209 reviews）](https://pro.fiverr.com/freelancers/rapidtech1898v2)
- [Fiverr – hamzaasif505（159 reviews）](https://fiverr.com/hamzaasif505/clean-analyze-and-visualize-your-data-by-using-python)
- [Fiverr – ESP32 IoT firmware gig](https://fiverr.com/saleh__b/do-your-custom-esp32-iot-project)
- [Minitab – drowning in spreadsheets](https://blog.minitab.com/en/i-was-drowning-in-spreadsheets-then-i-found-prolink)
- [betonai – AI automation gig earnings (June 2026, 需查證)](https://betonai.net/the-10-highest-earning-ai-automation-gigs-on-fiverr-upwork-in-june-2026-what-is-actually-selling-real-earnings-data-and-the-gig-templates-that-convert/)
- [DEV – AI freelancer guide 2026（需查證）](https://dev.to/ioneldigital/how-to-earn-3000-5000month-as-an-ai-freelancer-on-fiverr-and-upwork-2026-guide-a4p)
