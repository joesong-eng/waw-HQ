# 任務分配

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 任務總覽

| Agent | 任務數 | 優先順序 |
|-------|--------|---------|
| Coli（韌體） | 3 | 🔴 P1 |
| Ina（Infra） | 6 | 🔴 P1 |
| Mina（Member） | 12 | 🔴 P1 |
| Allie（Alliance） | 1 | 🟡 P2 |

---

## Coli（IOTwawS3 韌體）

### C1：新增 start_session 指令處理

訂閱 `device/{chip_id}/cmd`，處理 command=start_session。

收到後：啟動內部計時器（timeout_sec=120），監聽 GPIO IN4 活動，活動時重置計時器，回應 cmd/response。

---

### C2：新增 session_timeout 事件發送

計時器倒數結束（120 秒無 GPIO IN4 活動）時，發送 MQTT：
- Topic：`device/{chip_id}/data`
- Payload：type=session_timeout，timestamp

---

### C3：新增 stop_session 指令處理

收到 command=stop_session 時，停止計時器，回應 cmd/response。

---

## Ina（Infra 後端）

### I1：修正 trigger-pulse topic

現在發到 `device/{chip_id}/command`（錯誤），改為 `device/{chip_id}/cmd`。

---

### I2：新增 start-session API

`POST /api/device/start-session`，接收 chip_id 和 timeout_sec，發 MQTT command=start_session。

---

### I3：新增 stop-session API

`POST /api/device/stop-session`，接收 chip_id，發 MQTT command=stop_session。

---

### I4：Listener 新增診斷心跳轉發

訂閱 `device/+/data/diagnostic`（已有），在更新 Owner DB last_seen_at 之後，新增轉發 Member：POST /internal/device/heartbeat { chip_id }。

---

### I5：Listener 新增 LWT 轉發

訂閱 `device/+/status`（已有），收到 offline 時，在更新 Owner DB 之後，新增轉發 Member：POST /internal/device/offline { chip_id }。

---

### I6：Listener 新增 session_timeout 處理

訂閱 `device/+/data`（已有），新增處理 type=session_timeout，轉發 Member：POST /internal/device/session-timeout { chip_id }。

---

## Mina（Member 後端）

### M1：建立 device_sessions 表

Migration：建立 device_sessions 表，欄位與索引見 `02_db_schema.md`。

---

### M2：建立 device_orphan_logs 表

Migration：建立 device_orphan_logs 表，欄位見 `02_db_schema.md`。

---

### M3：wallet_transactions 新增 cumulative_amount 欄位

Migration：新增 cumulative_amount INT UNSIGNED NULL 欄位。

---

### M4：bind 前顯示合約條款

POST /api/device/bind 成功後，前端顯示合約條款（見 `01_design_decisions.md` 第七節），用戶同意後才顯示遊戲畫面，取消則刪除 session。

---

### M5：bind 成功後呼叫 Infra start-session

建立 session 後，呼叫 Infra POST /api/device/start-session { chip_id, timeout_sec: 120 }。

---

### M6：新增 POST /internal/device/heartbeat

收到後查 active session，更新 last_heartbeat_at=now()，找不到則靜默回 200。

---

### M7：新增 POST /internal/device/offline

收到後查 active session，更新 status=timeout, ended_at=now()，找不到則靜默回 200。

---

### M8：新增 POST /internal/device/session-timeout

收到後查 active session，更新 status=timeout, ended_at=now()，找不到則靜默回 200。

---

### M9：修改 POST /internal/device/credit-out（孤兒 log）

現有邏輯：查 session → 發放彩票。

新增邏輯：查無 active session 時，計算 delta，寫入 device_orphan_logs，回傳 { status: "orphan" }，彩票不入帳。

---

### M10：unbind 時呼叫 Infra stop-session

POST /api/device/unbind 更新 session 後，呼叫 Infra POST /api/device/stop-session { chip_id }。

---

### M11：排程檢查（10 分鐘無心跳）

Laravel Scheduler 每分鐘執行：查 device_sessions WHERE status=active AND last_heartbeat_at < 10 分鐘前，更新 status=timeout，呼叫 Infra stop-session（盡力而為）。

---

### M12：bind 時檢查 ESP32 alive 狀態

POST /api/device/bind 時，呼叫 Infra GET /api/device/{chip_id}，若 is_alive=false 回傳 503「機台未連線」。

---

## Allie（Alliance 燒錄站）

### A1：燒錄頁面 QR Code 改 URL 格式

檔案：`resources/views/devices/burning.blade.php`，函數 showQrPreview。

type=collector 時，QR Code 內容改為 URL 格式：`https://win.tg25.win/m/play?node_id={nodeId}`。

若 nodeId 為空，顯示提示：「請先至 Owner 後台設定機台編號（node_id），再列印 QR Code」。

---

## 任務依賴關係

```
C1-C3（韌體）
    ↓
I2-I3（Infra API）
    ↓
M1-M3（DB migrations）
    ↓
M4-M12（Member API）
    ↓
A1（QR Code）
```

I1（修正 topic）、I4-I6（Listener）可與其他任務並行。

---

## 驗收標準

| Agent | 驗收方式 |
|-------|---------|
| Coli | 發 start_session → ESP32 回應 success；10 秒無活動 → 收到 session_timeout |
| Ina | 呼叫 start-session API → MQTT 發送成功；診斷心跳 → Member 收到 heartbeat |
| Mina | 完整流程：掃碼→開分→洗分→結束，DB 狀態正確，WebSocket 推送正確 |
| Allie | 燒錄頁面生成 URL 格式 QR Code，掃描後可正確跳轉 |

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
