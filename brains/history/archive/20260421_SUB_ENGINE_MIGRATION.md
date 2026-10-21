# 📒 決策日誌：訂閱分成引擎架構大遷移

**日期**：2026-04-21  
**決策者**：老大 (iLawsong) & HQ 
**案由**：實現 V9 訂閱費對代理商的分成結算，同時保持 V9 站純淨。

---

## 📌 最終決策架構 (Final Decision)

### 1. 職能拆分
*   **V9 站 (Owner)**：完全不碰分成邏輯。只負責提供一個 `Internal API` 回傳業主訂閱數據。
*   **Alliance 站 (代理商)**：開發核心。負責管理「代理商-客戶掛鉤」、計算佣金、生成月度解凍計畫。

### 2. 資料流向
`V9 Subscriptions` (數據源) -> `V9 Internal API` -> `Alliance Settlement Engine` (處理) -> `Commissions` (結果)

### 3. 當前開發順序
1.  **[OwnerOps]** 進行登入 UX 優化 (Dashboard 異步載入)。
2.  **[AllianceOps]** 建立 `agent_customer_links` 表與 Admin 管理介面。
3.  **[OwnerOps]** 提供內部查詢接口。
4.  **[AllianceOps]** 實現分期結算引擎。

---
**本紀錄已存入 HQ 記憶體，作為後續驗收唯一準則。**
