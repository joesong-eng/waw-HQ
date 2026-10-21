# 事件報告：sim-bill WebSocket 事件欄位錯誤

> **日期**：2026-05-08 UTC+8  
> **嚴重性**：🟡 中等（影響測試進度，但未影響生產環境）  
> **責任方**：HQ（設計文件錯誤）

---

## 事件摘要

在測試 sim-bill（紙鈔機模擬器）時，發現掃碼後模擬器無法從 DISABLED 轉換到 IDLE 狀態。經診斷發現是設計文件中的 WebSocket 事件 Payload 欄位定義錯誤。

---

## 時間軸

| 時間 | 事件 |
|------|------|
| 19:04 | Boss 回報：掃碼後 sim-bill 沒有反應 |
| 19:10 | HQ 診斷：發現頻道名稱錯誤（`engineering.kiosk_000` vs `kiosk.kiosk_000`） |
| 19:15 | HQ 建立 `WEBSOCKET_CHANNEL_STANDARD.md` 標準文件 |
| 19:30 | Hubie 修正頻道名稱並部署 |
| 19:56 | Boss 回報：收到事件但 `result=undefined` |
| 19:58 | HQ 診斷：發現設計文件寫錯欄位名稱（`result` vs `status`） |

---

## 根本原因分析

### 問題 1：頻道名稱錯誤

**設計文件錯誤**：
- requirements.md 第 87 行：`engineering.{kiosk_id}` ❌
- 實際應該是：`kiosk.{kiosk_id}` ✅

**原因**：HQ 在寫設計文件時，沒有先查閱 `MemberBoundToKiosk` Event 的實際定義，自己猜測了頻道名稱。

### 問題 2：Payload 欄位名稱錯誤

**設計文件錯誤**：
- requirements.md 第 87 行：`result=success` ❌
- design.md 第 142 行（狀態圖）：`result=success` ❌
- 實際應該是：`status=bound` ✅

**原因**：HQ 在寫設計文件時，沒有先查看 `MemberBoundToKiosk` Event 的實際 `broadcastWith()` 方法，自己猜測了 Payload 格式。

### 問題 3：設計文件內部不一致

**矛盾之處**：
- design.md 第 142 行（狀態圖）：寫 `result=success`
- design.md 第 365 行（代碼範例）：寫 `status=bound`

**原因**：HQ 在後來修正代碼範例時，忘記同步修正狀態圖。

---

## 責任歸屬

**HQ 的錯誤**：
1. ❌ 沒有先查看 Member 專案的實際 Event 定義
2. ❌ 自己猜測了 Payload 格式
3. ❌ 設計文件內部不一致（狀態圖 vs 代碼範例）

**Hubie 的行為**：
- ✅ 按照設計文件實作（requirements.md 和狀態圖都寫 `result=success`）
- ✅ 這是合理的行為，不是 Hubie 的錯

**結論**：這是 HQ 的設計文件錯誤，不是 Hubie 亂寫。

---

## 影響範圍

- ✅ 未影響生產環境（sim-bill 是開發工具）
- ✅ 未影響其他系統
- 🟡 延遲了測試進度（約 1 小時）

---

## 修正措施

### 立即修正

1. ✅ 修正 design.md 第 142 行：`result=success` → `status=bound`
2. ✅ 修正 requirements.md 第 87 行：
   - 頻道：`engineering.{kiosk_id}` → `kiosk.{kiosk_id}`
   - 欄位：`result=success` → `status=bound`
3. ✅ 通知 Hubie 修正 sim-bill 代碼

### 預防措施

1. ✅ 建立 `WEBSOCKET_CHANNEL_STANDARD.md` 標準文件
2. ✅ 更新 identity.md，加入「查看實際代碼優先」規則
3. ✅ 在 design.md 開頭加入「實作前必讀」章節，強制引用標準文件

---

## 經驗教訓

### 教訓 1：不要猜測，要查證

**錯誤做法**：
```
HQ：「我覺得 Payload 應該是 { result: 'success' }」
```

**正確做法**：
```
HQ：「讓我先查看 Member/app/Events/MemberBoundToKiosk.php 的 broadcastWith() 方法」
```

### 教訓 2：設計文件必須內部一致

**檢查清單**：
- [ ] 狀態圖中的欄位名稱
- [ ] 代碼範例中的欄位名稱
- [ ] requirements.md 中的驗收標準
- [ ] 所有地方都必須一致

### 教訓 3：寫設計文件前先查實際代碼

**強制流程**：
1. 確認需要整合的系統（例如：Member 的 WebSocket Event）
2. 查看該系統的實際代碼（Event Class、API Controller、資料表結構）
3. 記錄實際的格式（頻道名稱、Payload 欄位、資料型別）
4. 根據實際格式寫設計文件
5. 不得猜測或自行發明

---

## 後續行動

### HQ 的改進

1. ✅ 建立 WebSocket 頻道標準文件
2. ✅ 更新 identity.md 行為規範
3. ✅ 記錄本次事件報告
4. 🔄 未來寫設計文件前，必須先查看實際代碼

### Agent 的配合

1. 🔄 所有 Agent 閱讀 `WEBSOCKET_CHANNEL_STANDARD.md`
2. 🔄 檢查自己的代碼是否符合標準
3. 🔄 如有不符，立即修正

---

## 驗證結果

**預期結果**（修正後）：
1. Boss 掃碼綁定 `kiosk_000`
2. Member 廣播 `.MemberBoundToKiosk` 到 `kiosk.kiosk_000` 頻道
3. sim-bill 收到事件，檢查 `event.status === 'bound'`
4. sim-bill 從 DISABLED（紅燈）轉換到 IDLE（綠燈）
5. Console 顯示：`📨 Received .MemberBoundToKiosk (status=bound)`

**等待 Hubie 部署後驗證。**

---

## 參考文件

- `brains/knowledge/02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md`
- `brains/knowledge/kiosk_identification_system.md`
- `Member/app/Events/MemberBoundToKiosk.php`
- `.kiro/specs/bill-acceptor-simulator/design.md`
- `.kiro/specs/bill-acceptor-simulator/requirements.md`

---

## 總結

**這是 HQ 的設計文件錯誤，不是 Hubie 的實作錯誤。**

HQ 在寫設計文件時沒有先查看實際代碼，自己猜測了 Payload 格式，導致 Hubie 按照錯誤的設計實作。

**未來改進**：寫設計文件前，必須先查看實際代碼，不得猜測。
