# 7 天 AI 網路創業挑戰 — 電氣安規版

> 依《零粉絲用 AI 賺第一個 1000 美金》影片方法，套用到「電氣安全認證／測試報告審查」背景。
> 研究日期：2026-12-01。市場資料來自公開搜尋，價格與平台規則需在 Day 5 前再次查證。

## 結論（先講）

**優先測試方向：「Amazon / 電商 Electrical Safety Compliance Document Review」**
幫被 Amazon 要求補 UL/CSA/IEC 62368-1 等安規文件、或文件被退件的賣家，48 小時內判讀他手上的 test report / CB report 能不能過審、缺什麼、該叫工廠補什麼。

- 單價：US$99（Basic）/ US$199（Standard）/ US$399（Premium）→ 達成 US$1,000 約需 5–10 單
- 交付物：一份 PDF Gap Report（見 `mvp-sample-report.md`）
- 不需開發 App；你本業就是在做「測試報告審查」，交付能力 = 已具備

---

## Day 1：客群假設（依你的背景推導，需你確認）

| 候選客群 | 你的理解度 | 接觸難易 | 付費意願 | 能否 7 天內交付 | 判定 |
|---|---|---|---|---|---|
| A. Amazon / 跨境電商賣家（電子產品被要求補安規文件） | 高（報告審查本業） | 高（Seller Forums、Reddit r/FulfillmentByAmazon 公開求助多） | 高（listing 被擋 = 每天損失營收） | ✅ 只看文件 | **保留・優先** |
| B. 硬體新創 / Maker（送測前 IEC 62368-1 設計預審） | 高（62368-1、ESP32 都熟） | 中（Reddit、Hackaday、Kickstarter 社群） | 中高（一次 fail 重測成本數千美金） | ⚠️ 需看線路圖/PCB，2 天可做樣品 | **保留・第二** |
| C. 台灣小量進口商（BSMI 商品檢驗） | 高（CNS 15598-1） | 中 | 中 | ⚠️ 代辦市場已成熟、價格競爭 | 淘汰 |
| D. 醫材新創（IEC 60601-1） | 高 | 低 | 高 | ❌ 責任風險高、週期長 | 淘汰（之後再談） |
| E. 測試實驗室同業（Python 報告自動化工具） | 高 | 中 | 低（多半自己寫或公司不買） | ❌ 付費證據弱 | 淘汰（改當內容行銷素材） |

### 你仍需親自確認的 5 題（取代 15 題自我訪談，約 15 分鐘）

1. **雇主規範**：勞動契約／保密協議是否禁止兼職或同業接案？是否禁止使用公司客戶資料？（⚠️ 最大風險，先確認再上架）
2. 你審過最多的是哪類報告（CB TRF、UL、TÜV、BSMI）？→ 決定 gig 主打哪個 standard
3. 能否不具名、以個人身分出具「意見」而非「證書」？
4. 每週可投入幾小時？（建議 Basic 單 ≤ 2 小時完成）
5. 英文書面溝通 OK 嗎？（海外客群佔大宗）

---

## Day 2：真實市場與付費證據

| 證據類型 | 發現 | 來源 |
|---|---|---|
| 痛點（附原文） | 賣家被 Amazon 要求 UL/CSA 62368-1，搞不清楚自己的產品是否適用 | [Seller Forums – Power strip 62368-1 confusion](https://sellercentral.amazon.com/seller-forums/discussions/t/03b6c82d-a108-4146-9a7e-657ff8b59f99) |
| 痛點 | 文件被退件：「not the documents we require… submit a full test report from an ISO 17025 accredited laboratory」 | [Seller Forums](https://sellercentral.amazon.ca/seller-forums/discussions/t/341c21f7-b51a-4093-881e-66da35050fb1) |
| 痛點 | 報告型號不符、未涵蓋全部強制標準即不被接受 | [ComplianceGate – Amazon electronics requirements](https://www.compliancegate.com/amazon-electronics-requirements/) |
| **已存在的付費服務** | Fiverr 有賣 product safety compliance consultation、labeling review、CE DoC / GPSR 文件 | [steve_yan1011](https://fiverr.com/steve_yan1011/provide-product-quality-safety-compliance-services)、[labeling review](https://fiverr.com/steve_yan1011/conduct-product-labeling-review)、[GPSR docs](https://fiverr.com/rayawest/prepare-gpsr-technical-documentation-and-eu-compliance-product-safety-documents) |
| 已存在的付費服務 | Upwork 有「full product compliance report」「manual compliance check」等定價服務 | [Upwork – compliance report](https://www.upwork.com/services/product/consulting-hr-what-directives-are-applicable-1823291606062095012)、[manual check](https://www.upwork.com/services/product/consulting-hr-manual-compliance-check-plus-statements-that-need-to-be-in-the-manual-1827776459209065921) |
| 價格帶 | Upwork 產品合規顧問約 US$50–100/hr | [Upwork safety consultants](https://www.upwork.com/hire/safety-consultants/) |
| **市場缺口** | 搜不到明確以 IEC 62368-1 **條款層級**審報告的 gig；現有 gig 多為 CE DoC 文書代寫 | 同上 Fiverr 搜尋結果 |
| B 方向佐證 | 送測失敗重測成本高；UL 建議送測前先自評 | [Predictable Designs – certification cost](https://predictabledesigns.com/certification-costs-what-it-really-takes/)、[UL submittal FAQ](https://www.ul.com/help/product-submittal-process-faq) |

**差異化定位**：別人賣「幫你寫 DoC」，你賣「真正的測試工程師幫你看報告能不能過」——這是對手做不到的信用。

---

## Day 3–4：最小可交付版本（已完成草稿）

- `mvp-sample-report.md` — 交付給客戶的 Gap Report 樣本（Day 5 拿去當作品集截圖）
- `gig-listing.md` — Fiverr / Upwork 上架文案（英文）與三階定價

**你要做的**：找一份公開的產品資訊（Amazon listing + 賣家貼出的報告首頁截圖，或自己的 ESP32 產品）實際跑一次樣本報告，記錄耗時。超過 2 小時就調整 Basic 範圍。

## Day 5–7：找客戶

- `lead-radar-prompt.md` — 給 Claude Schedule 每天 09:00 執行的雷達 prompt
- 規則：AI 只掃描＋擬草稿，**你親自回覆**；論壇禁止廣告，先給有用答案，簽名檔/個人頁放服務連結
- 目標漏斗：每天回 3 則 → 7 天 ~15 則有價值回覆 → 3–5 個私訊 → 1–3 單

---

## 風險與對策

| 風險 | 影響 | 對策 |
|---|---|---|
| 雇主競業／保密條款 | 🔴 可能違約 | Day 1 先查契約；不使用任何公司客戶、報告、模板 |
| 責任歸屬（客戶以為你保證過審） | 🟠 | 報告首頁明確聲明「pre-assessment opinion, not certification」；不簽名於任何認證文件 |
| 標準版權 | 🟡 | 只引條款編號與自己的判讀，不貼標準原文 |
| Amazon 規則變動 | 🟡 | 每月更新 checklist；把變動寫成內容行銷 |
| Fiverr 新帳號曝光低 | 🟡 | 主攻論壇回覆導流；Upwork 主動投標「compliance」job |

## 之後（拿到第一批付費後）

1. 收集 5 份實際案例 → 抽出最常見缺失 → 做成 US$29 的「Amazon Electrical Compliance Self-Check Kit」（Excel checklist + 範本信）
2. B 方向（送測前 62368-1 設計預審，US$500+）用第一批客戶中有自有設計的升級
3. 用 Python 把 Gap Report 半自動化（解析報告 PDF 的 model / standard edition / lab accreditation）
