# Electrical Safety Compliance Gap Report（樣本）

> **Pre-assessment opinion only. This is NOT a certification, test report, or guarantee of marketplace approval.**
> Reviewer: [你的名字／暱稱], Electrical Safety Test Engineer (IEC / UL / CNS)
> Turnaround: 48h ｜ Package: Standard

## 1. 客戶提供資料

| 項目 | 內容 |
|---|---|
| Product | USB-C 65 W GaN charger（範例） |
| Marketplace / Region | Amazon.com（US） |
| Amazon request | "Provide UL/CSA 62368-1 test report from ISO/IEC 17025 accredited lab" |
| Documents received | ① CB Test Certificate ② IEC 62368-1 TRF（42 pp.）③ Label artwork ④ User manual PDF |

## 2. 結論摘要

| 判定 | 說明 |
|---|---|
| 🔴 **目前文件大概率會被退件** | 3 項 Critical、2 項 Major |
| 預估補件路徑 | 向工廠索取 UL/CSA national differences 報告或 NRTL 證書；修正 label |
| 預估成本／時程 | 若工廠已有 NRTL 證書：0 成本、1 週；若需新測：US$3k–8k、4–8 週（向實驗室報價確認） |

## 3. 逐項檢查（clause-by-clause）

| # | 檢查項目 | 依據 | 發現 | 等級 | 建議動作 |
|---|---|---|---|---|---|
| 1 | 報告型號與 listing 型號一致 | Amazon 要求報告對應實際販售產品 | TRF 列 Model A65-01；listing 為 A65-01**P** | 🔴 Critical | 請工廠出具 model difference 聲明或報告增補 |
| 2 | 標準版本 | IEC 62368-1 | TRF 為 Ed. 2（2014）；建議確認 Ed. 3 / Ed. 4 是否被接受 | 🟠 Major | 詢問平台目前接受版本 |
| 3 | 美國國家差異 | UL 62368-1 / CSA C22.2 No. 62368-1 | CB 報告未附 US/CA national differences | 🔴 Critical | 索取含 US/CA ND 之報告或 NRTL listing |
| 4 | 實驗室資格 | ISO/IEC 17025 | 報告首頁無認證標誌與編號 | 🔴 Critical | 請實驗室提供 accreditation certificate |
| 5 | 額定標示 | IEC 62368-1 Clause F.3 | Label 缺 rated input frequency | 🟠 Major | 修改 label artwork（附修改範例） |
| 6 | 安全說明 | IEC 62368-1 Clause F.4/F.5 | Manual 有基本 safety instructions | ✅ OK | — |
| 7 | 電源分類 / 安全防護 | Clause 5、Annex B | TRF 有 PS/ES 分類、異常測試完整 | ✅ OK | — |

## 4. 給工廠的英文請求信（可直接寄）

> Dear [Factory],
> Amazon requires a UL/CSA 62368-1 compliant test report for model A65-01P. Please provide:
> 1. Test report including US/CA national differences (or NRTL certificate, e.g. UL/ETL/CSA file number)
> 2. A model-difference declaration covering A65-01P
> 3. ISO/IEC 17025 accreditation certificate of the testing lab
> Thank you.

## 5. 7 天執行計畫與驗收標準

| Day | 行動 | 驗收標準 |
|---|---|---|
| 1 | 寄出第 4 節請求信 | 工廠回覆確認 |
| 2–4 | 收齊補件 | 三項文件齊全 |
| 5 | 修正 label 並更新 listing 圖 | 標示含 V / Hz / A / W |
| 6 | 回傳補件給 Reviewer 做 15 分鐘複查（Standard 含 1 次） | 無 Critical |
| 7 | 送 Amazon Compliance | 收到提交成功通知 |

---
*本報告僅基於客戶提供之文件進行判讀，未進行實體測試。最終接受與否由平台與認證機構決定。*
