# History Index - 踩坑記錄索引

> 本索引記錄所有 incident 和 lesson，並定義觸發條件，確保相關經驗能在需要時被調用。

---

## 診斷效率

### LESSON_20260525_HQ_DIAGNOSTIC_EFFICIENCY.md
- **觸發條件**：用戶說「A 可以，B 不行」或提供對比信息
- **核心教訓**：直接對比差異，真的無法解決才問用戶
- **關鍵原則**：
  - 對比信息 = 最強線索
  - 查代碼和 log，不靠問用戶猜測
  - 不問顯而易見的問題
  - 5 分鐘內定位問題，否則重新審視方向
- **自動載入**：`.kiro/steering/diagnostic-rules.md`

---

## MQTT / 設備通訊問題

### INCIDENT_20260525_GAME_CREDIT_MQTT_TOPIC_MISMATCH.md
- **觸發條件**：MQTT 相關問題、設備通訊問題
- **核心教訓**：MQTT 主題必須完全匹配，不得縮寫或修改
- **關鍵檢查**：
  - 對比發送端和接收端的主題格式
  - 查閱 `brains/knowledge/02_technical_standards/MQTT_TOPIC_STANDARD.md`
  - 用測試腳本驗證主題是否正確

---

## 部署協作

### LESSON_20260513_QRCODE_BROKE_BILL_CHAIN.md
- **觸發條件**：多 Agent 協作改動、跨專案依賴變更
- **核心教訓**：定義部署順序，確保向下相容
- **關鍵步驟**：
  1. 在任務計劃裡明確寫出部署順序
  2. 前一個 Agent 完成並經 HQ 驗證後，才通知下一個 Agent 開始
  3. 向下相容必須作為驗收條件

### LESSON_20260511_IHUB_BUILD_DEPLOY.md
- **觸發條件**：iHub 前端部署問題
- **核心教訓**：iHub 部署後必須驗證 dist 時間戳
- **關鍵步驟**：
  - `npm run build` 後檢查 `dist/assets/*.js` 時間戳
  - 確認瀏覽器看到的是最新版本

---

## 業務邏輯問題

### LESSON_20260512_CREDIT_CUMULATIVE_VS_DELTA.md
- **觸發條件**：開分/洗分邏輯問題
- **核心教訓**：累積值 vs 增量值的處理差異
- **關鍵概念**：韌體發送累積值，但沒有存原始累積值導致 lost 封包時誤差

### INCIDENT_20260525_GAME_DEVICE_INACTIVE.md
- **觸發條件**：設備狀態問題、數據庫不一致
- **核心教訓**：Owner 和 Infra 連接不同數據庫導致狀態不同步

### INCIDENT_20260525_TOKEN_CONFUSION.md
- **觸發條件**：Token 混淆、登入問題
- **核心教訓**：區分不同類型的 token，避免覆蓋

---

## 使用說明

### 對 HQ
遇到以下情況時，**必須先讀取對應的 lesson**：
1. 用戶提供對比信息（A 可以 B 不行）→ 診斷效率
2. MQTT 或設備通訊問題 → MQTT 主題匹配
3. 多 Agent 協作改動 → 部署順序
4. iHub 部署 → 驗證 dist 時間戳

### 對其他 Agent
可以透過 Chat Bridge 請求 HQ 分享相關 lesson。

---

## 歸檔說明

舊的 TASK、DAILY_LOG、CONSOLIDATION、INCIDENT（2026-04/05）已歸檔至 `archive/`。

---

*維護者：HQ | 最後更新：2026-05-26*
