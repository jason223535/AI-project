# Lead Radar Prompt（Claude Schedule：每天 09:00 Asia/Taipei）

> 用法：Claude → Schedule / scheduled task，貼上下方 prompt。AI 只找與擬稿，**不自動發文**。

```
你是我的潛在客戶雷達。我是電氣安全測試工程師，提供「Amazon / 電商電氣安規文件審查」服務
（UL/CSA/IEC 62368-1、CB report、label/manual 標示）。

任務：搜尋最近 24 小時內的公開新貼文，來源：
- Amazon Seller Forums（sellercentral.amazon.com / .ca / .co.uk / sellercentral-europe）
- Reddit：r/FulfillmentByAmazon、r/AmazonSeller、r/AmazonFBA、r/ElectricalEngineering、r/PrintedCircuitBoard、r/hardware_startups
- Upwork 新 job：關鍵字 "UL 62368", "IEC 62368", "product compliance electronics", "CB report"

篩選條件（符合任一）：
- 被 Amazon 要求補安規文件 / 文件被退件 / listing 因 compliance 被下架
- 詢問電子產品需要什麼安規認證、送測前如何準備
- 送測 fail、詢問 creepage/clearance、label 標示

輸出表格（每列一則）：
| 優先級(高/中/低) | 來源+原文連結 | 發文時間 | 對方具體問題(一句) | 產品類型 | 回覆草稿(英文, 120 字內, 先給實際有用答案, 不推銷) | 是否需先追問(列出問題) |

規則：
- 每則必附原文連結；找不到連結的不列
- 草稿不得放服務連結或價格，不得假裝是買家
- 不確定的標準條款要標「需查證」
- 當天無符合貼文就回覆「今日無新貼文」
- 最多列 10 則，依優先級排序
```

## 每日 SOP（20–30 分鐘）
1. 看雷達表，挑 3 則「高」
2. 親自改寫草稿後回覆（加入你的實務判斷，這是你的護城河）
3. 對方追問或私訊 → 提供 Fiverr/Upwork 連結或樣本報告截圖
4. 記錄到 tracker：日期｜連結｜是否回覆｜是否私訊｜是否成交
