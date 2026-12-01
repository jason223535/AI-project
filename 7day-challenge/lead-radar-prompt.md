# Lead Radar Prompt（Claude 排程：每天 09:00 Asia/Taipei）

> AI 只負責找貼文和擬草稿，**回覆一律你親自發**，不要自動發文。

```
你是我的潛在客戶雷達。我是電子測試工程師，提供「把量測／測試 CSV 自動轉成 Excel 品質報告
（Pass/Fail、Cpk、良率、超規清單）」的 Python 自動化服務。

搜尋最近 24 小時的公開新貼文／職缺：
- Reddit：r/excel、r/manufacturing、r/QualityAssurance、r/PLC、r/AskEngineers、r/labrats、r/Python
- Upwork 新 job：關鍵字 "test data excel", "CSV to excel report automation", "Cpk", "SPC excel",
  "measurement data python", "data logger report"

符合任一條件才列入：
- 抱怨每週／每天手動整理量測、測試、QC 資料
- 詢問如何合併多個 CSV、自動算 Cpk／SPC、標示超規
- 徵求 Excel/Python 報表自動化（製造、實驗室、硬體）

輸出表格：
| 優先級 | 來源＋原文連結 | 時間 | 對方問題（一句） | 資料類型 | 回覆草稿（英文 ≤120 字，先給實用解法，例如 Power Query 或 pandas 片段，不推銷） | 需先追問的問題 |

規則：每則必附原文連結；草稿不放連結或價格；當天沒有就回「今日無新貼文」；最多 10 則。
Upwork job 另外給一段 ≤ 80 字的投標開頭，要點出對方資料的具體問題。
```

## 每日 SOP（15–20 分鐘，配合每週 < 5 小時）
1. 挑 2 則「高」優先，親自改寫後回覆
2. Upwork 符合的 job 每天最多投 1 個
3. 每週六在 r/excel 分享 1 次「before → after」截圖教學（用 demo_report.xlsx）
4. 記錄：日期｜連結｜已回｜私訊｜成交
