# 核心設計決策

> **版本**: 3.0.0  
> **日期**: 2026-05-15  
> **維護者**: HQ

---

## 一、設計決策總表（已拍板，不再討論）

| 決策 | 結論 | 理由 |
|------|------|------|
| Session 表位置 | `memberv9.device_sessions` | Session 是「會員與機台的綁定關係」，屬於會員業務邏輯 |
| Session 管理方 | Member（Mina） | 不是 Owner（Sophie） |
| Session 三層保護 | 120秒 + 5分鐘 + 即時 | 互相補充，確保機台不被永久鎖死 |
| 一人一台 | 只查 `device_sessions` | 不影響 `kiosk_sessions` |
| 空窗期撿便宜 | **接受業務風險** | 類比真實街機，不告知店員就離開，別人可能拿走分數 |
| 孤兒分數 | 記錄但不補償 | 寫入 `device_orphan_logs`，累積數據後評估 |
| 洗分方式 | 手機按洗分鍵 | Infra 發 `settle_credit` → 韌體觸發 PIN_OUT2 一次 |
| 累計值傳遞 | Infra 傳原始累計值 | Member 自己算 delta 並存 `cumulative_amount` |
| MQTT topic | `device/{chip_id}/cmd` | 不是 `command` |
| QR Code 格式 | URL 格式 | `https://win.tg25.win/m/play?node_id=device_001` |
| 簡化參數（測試） | 1:1 比例 | 1元=1代幣=1分=1彩票 |
| 測試設備 | i767e3ieju7wncy2 | 模擬器，node_id=device_001 |
| 重複掃碼 | 回傳現有 session | 允許重新打開頁面 |
| ESP32 離線處理 | 提示未連線 | 不強制結束 session，等待恢復或 10 分鐘自動 timeout |
| 合約條款 | 掃碼時顯示 | bind 成功後，遊戲畫面前 |

---

## 二、三層保護機制

### 設計理念
- **不限制遊戲時間**：玩家可以玩任意長時間（只要持續按鍵）
- **快速釋放機台**：玩家離開後 120 秒自動釋放
- **即時偵測斷線**：ESP32 斷線立刻釋放機台
- **兜底保護**：10 分鐘無心跳強制釋放（防止 GPIO 未接線）

### Layer 1: Session 監測（120 秒）

**用途**：判斷「玩家已離開」

**流程**：
```
Member bind 成功
  ↓
發送 MQTT: device/{chip_id}/cmd
  Payload: { "command": "start_session", "params": {"timeout_sec": 120} }
  ↓
ESP32 收到 → 啟動 120 秒計時器
  ↓
GPIO IN4 (SENSE_ACTIVITY) 有活動 → 重置計時器
  ↓
120 秒無活動 → ESP32 發送 MQTT
  Topic: device/{chip_id}/data
  Payload: { "type": "session_timeout" }
  ↓
Infra Listener → POST /internal/device/session-timeout
  ↓
Member 收到 → 解綁 session（status=timeout）
```

**關鍵**：
- ESP32 自己計時（不依賴 Member 排程）
- GPIO IN4 接遊戲機活動按鍵（start鍵、射擊鍵、油門鍵等）
- 不發送 activity MQTT（減少流量）

---

### Layer 2: 診斷心跳（5 分鐘）

**用途**：判斷「ESP32 存活」

**流程**：
```
ESP32 每 5 分鐘發送診斷心跳
  Topic: device/{chip_id}/data/diagnostic
  ↓
Infra Listener 收到：
  1. 更新 iotv9.devices.last_seen_at（Owner DB）
  2. 轉發 Member: POST /internal/device/heartbeat
  ↓
Member 後端：
  1. 查 device_sessions WHERE chip_id=xxx AND status=active
  2. 更新 last_heartbeat_at = now()
  ↓
Member 排程（每分鐘執行）：
  查詢 last_heartbeat_at < NOW() - INTERVAL 10 MINUTE
  → 強制 timeout
```

**關鍵**：
- 已有機制（IOTwawS3 已實作）
- 用於判斷 ESP32 是否存活（不是玩家是否在玩）
- 10 分鐘無心跳 → 強制 timeout（兜底保護）

---

### Layer 3: MQTT LWT（即時）

**用途**：即時偵測「ESP32 斷線」

**流程**：
```
ESP32 斷線（斷電、網路中斷等）
  ↓
MQTT Broker 立刻發布 LWT
  Topic: device/{chip_id}/status
  Payload: offline
  ↓
Infra Listener 收到：
  1. 更新 iotv9.devices.last_seen_at = NULL
  2. 轉發 Member: POST /internal/device/offline
  ↓
Member 後端：
  1. 查 device_sessions WHERE chip_id=xxx AND status=active
  2. 立刻強制 timeout：status=timeout, ended_at=now()
```

**關鍵**：
- 已有機制（IOTwawS3 已實作）
- 即時偵測（不需要等待）
- 立刻釋放機台

---

## 三、業務規則

### 1. 一人一台

**規則**：會員同時只能使用一台遊戲機

**實作**：
```sql
-- bind 時檢查
SELECT * FROM device_sessions 
WHERE member_id = ? AND status = 'active'
```

**注意**：
- 只查 `device_sessions`
- **不查** `kiosk_sessions`（兌幣機的 session）
- 兩者完全分離，互不影響

---

### 2. 空窗期撿便宜（接受業務風險）

**情境**：
1. 小明玩完遊戲，機台上還有 50 分
2. 小明忘記洗分，120 秒後 session timeout
3. 小李掃碼 → 建立新 session
4. 小李可以：
   - 繼續玩這 50 分
   - 洗分拿走 50 張彩票

**系統行為**：
- ✅ 不阻止
- ✅ 不警告
- ✅ 記錄在 wallet_transactions（小李的正常洗分）

**業務決策**：
**接受風險**，類比真實街機：
- 如果玩家不告知店員就離開
- 別人可能拿走剩餘分數
- 這是玩家自己的責任

**合約條款保護**：
> 「120 秒無遊戲活動將自動結束遊戲」  
> 「結束遊戲前請先洗分」

---

### 3. 孤兒分數

**情境**：
- Session 已死（timeout）
- 無人掃碼
- 有人按機台物理洗分鍵

**系統行為**：
```
ESP32 採集 → credit_out
  ↓
Member 收到 → 查無 active session
  ↓
寫入 device_orphan_logs：
  - chip_id
  - cumulative_amount
  - pulse_count
  ↓
彩票不入帳
```

**業務決策**：
- ✅ 記錄但不補償
- ✅ 累積數據後評估是否調整超時時間

---

### 4. 洗分流程

**規則**：不需要再掃碼

**流程**：
1. Session alive + ESP32 alive → 頁面顯示 [繼續開分] [洗分] [結束]
2. Session alive + ESP32 offline → 提示「機台未連線」，無法洗分
3. 如果頁面關閉 → 再掃碼恢復（情境：重複掃碼）

**不需要**：
- ❌ 洗分前再掃一次碼
- ❌ 洗分後再掃碼才能繼續

---

### 5. 重複掃碼

**情境**：小明在存活期再掃自己正在用的機台

**系統行為**：
```
POST /api/device/bind { "node_id": "device_001" }
  ↓
Member 後端：
  1. 查 device_sessions → 有 active session（member_id=2，小明自己）
  2. 查 Infra：ESP32 alive = true ✅
  3. 回傳現有 session
  ↓
前端顯示：[繼續開分] [洗分] [結束]
```

**用途**：
- 允許重新打開頁面
- 手機沒電、關閉頁面後可以重新掃碼

---

### 6. ESP32 離線處理

**情境**：有 session 但 ESP32 離線（alive = false）

**系統行為**：
```
POST /api/device/bind
  ↓
Member 檢查：
  1. 有 active session ✅
  2. ESP32 alive = false ❌
  3. 回傳 503「機台未連線」
  ↓
前端顯示：
  ⚠️ 機台未連線
  請確認機台電源後重新掃描
  [重新掃描] [結束遊戲]
```

**不強制結束 session**：
- 等待 ESP32 恢復 → 小明可以繼續遊戲
- 10 分鐘無心跳 → Member 排程自動 timeout

---

### 7. 合約條款

**顯示時機**：掃碼時（bind 成功後，遊戲畫面前）

**條款內容**：
```
遊戲規則：
1. 請保持手機連線以接收洗分金額
2. 機台斷線時無法洗分，分數將無法找回
3. 120 秒無遊戲活動將自動結束遊戲
4. 結束遊戲前請先洗分

[同意並開始] [取消]
```

**用戶操作**：
- 點擊 [同意並開始] → 顯示遊戲畫面
- 點擊 [取消] → 刪除 session，回到首頁

---

## 四、簡化參數（測試用）

| 參數 | 值 | 說明 |
|------|---|------|
| 兌換比例 | 1元 = 1代幣 | 簡化 |
| 開分比例 | 1代幣 = 1分 | `pulse_to_display=1`, `pulse_to_token=1` |
| 洗分比例 | 1分 = 1彩票 | `out_pulse_to_ticket=1` |
| 開分選項 | [10, 50, 100, 200] | 可選開分金額 |
| 測試設備 chip_id | i767e3ieju7wncy2 | 模擬器 |
| 測試設備 node_id | device_001 | 模擬器 |

---

## 五、與 kiosk_v0 的邊界

| 項目 | game_v0 | kiosk_v0 |
|------|---------|----------|
| 韌體 | IOTwawS3 | IOTkiosk_v0 |
| MQTT 前綴 | `device/{chip_id}/` | `kiosk/{chip_id}/` |
| Session 表 | `memberv9.device_sessions` | `memberv9.kiosk_sessions` |
| Session 管理 | Member（直接操作） | Member（直接操作） |
| 用途 | 遊戲機開分/洗分 | 紙鈔機兌幣 |
| 資產流向 | 代幣 → 開分，洗分 → 彩票 | 現金 → 代幣 |
| QR Code | `?node_id=device_NNN` | `?kiosk_id=kiosk_NNN` |

**⚠️ 嚴禁混淆**：
- 兩個域的 session 表完全分離
- bind 時只查自己的 session 表
- 一個會員可以同時：
  - 使用一台遊戲機（device_sessions）
  - 使用一台兌幣機（kiosk_sessions）

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
