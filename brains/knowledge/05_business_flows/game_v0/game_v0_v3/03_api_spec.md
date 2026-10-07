# Member API 規格

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 公開 API（Bearer token）

### POST /api/device/bind — 掃碼綁定

**Request**：`{ "node_id": "device_001" }`（向下相容：可傳 chip_id）

**後端邏輯**：
1. 若傳 node_id → 呼叫 Infra 取得 chip_id
2. 呼叫 Infra 確認機台 status=active 且 is_alive=true
3. 查 device_sessions：會員是否已在用其他機台 → 有則 409
4. 查 device_sessions：此機台是否被他人使用 → 有則 409
5. 查 device_sessions：此機台是否被自己使用 → 有則直接回傳現有 session
6. 建立新 session，last_heartbeat_at=now()
7. 呼叫 Infra start-session（發 start_session 給 ESP32）
8. 回傳機台資訊 + 玩家餘額

**Response 200**：session_id、device 資訊（chip_id, node_id, name, pulse_to_display, pulse_to_token, out_pulse_to_ticket, credit_options）、player 餘額（token_balance, ticket_balance）

**錯誤回應**：

| HTTP | 情境 |
|------|------|
| 401 | 未登入 |
| 403 | 帳號凍結 |
| 404 | node_id 不存在 |
| 400 | 機台設定不完整 / 機台暫停服務 |
| 503 | ESP32 離線（is_alive=false） |
| 409 | 機台被他人使用 / 會員已在用其他機台 |

---

### POST /api/device/credit — 開分

**Request**：`{ "chip_id": "...", "display_amount": 100 }`

**後端邏輯**：
1. 查 device_sessions 確認 active session 屬於自己 → 找不到回 403
2. 呼叫 Infra 取得機台參數
3. 驗證 display_amount 是 pulse_to_display 的整數倍
4. 計算 pulse_count 和 token_cost
5. 確認代幣餘額足夠
6. DB transaction：扣代幣、寫 wallet_transactions(machine_load)、寫 device_credit_logs
7. 呼叫 Infra trigger-pulse
8. 若 Infra 失敗 → 回滾 transaction，退還代幣

**Response 200**：display_amount, pulse_count, token_cost, token_balance

**錯誤回應**：403 無 session / 400 金額無效或代幣不足 / 500 開分失敗已退款

---

### POST /api/device/settle — 洗分

**Request**：`{ "chip_id": "..." }`

**後端邏輯**：
1. 查 device_sessions 確認 active session 屬於自己 → 找不到回 403
2. 確認 ESP32 is_alive → 否則回 503
3. 呼叫 Infra trigger-settle
4. 回傳 queued（彩票等 MQTT 上報後才入帳）

**Response 200**：`{ "status": "queued", "message": "洗分指令已發送，彩票將於洗分完成後入帳" }`

**錯誤回應**：403 無 session / 503 機台未連線

---

### POST /api/device/unbind — 結束 session

**Request**：`{ "chip_id": "..." }`

**後端邏輯**：
1. 查 device_sessions 確認 active session 屬於自己 → 找不到回 403
2. 更新 status=ended, ended_at=now()
3. 呼叫 Infra stop-session

**Response 200**：`{ "message": "session ended" }`

---

## 內部 API（X-Internal-Key，Infra 呼叫）

### POST /internal/device/heartbeat — 診斷心跳

**Request**：`{ "chip_id": "..." }`

**後端邏輯**：查 active session → 更新 last_heartbeat_at=now()（找不到則靜默回 200）

---

### POST /internal/device/offline — ESP32 斷線

**Request**：`{ "chip_id": "..." }`

**後端邏輯**：查 active session → 更新 status=timeout, ended_at=now()（找不到則靜默回 200）

---

### POST /internal/device/session-timeout — 玩家活動超時

**Request**：`{ "chip_id": "..." }`

**後端邏輯**：查 active session → 更新 status=timeout, ended_at=now()（找不到則靜默回 200）

---

### POST /internal/device/credit-out — 洗分入帳

**Request**：`{ "chip_id": "...", "cumulative_amount": 80 }`

**後端邏輯（有 active session）**：
1. 查 wallet_transactions 最新一筆 cumulative_amount（例：0）
2. delta = 80 - 0 = 80
3. ticket_count = delta × out_pulse_to_ticket
4. 增加 TICKET 餘額，寫 wallet_transactions(machine_settle, cumulative_amount=80, pulse_count=80)
5. WebSocket 推送 DeviceCreditOut

**後端邏輯（無 active session，孤兒分數）**：
1. 計算 delta（同上）
2. 寫入 device_orphan_logs
3. 彩票不入帳，回傳 `{ "status": "orphan" }`

---

## 排程任務

**每分鐘執行**：查 device_sessions WHERE status=active AND last_heartbeat_at < 10分鐘前 → 更新 status=timeout，呼叫 Infra stop-session

---

## WebSocket 事件

**Channel**：`member.{member_id}`  
**Event**：`DeviceCreditOut`  
**Payload**：chip_id, ticket_count, ticket_balance, token_balance

---

## 前端流程說明

**掃碼後**：顯示合約條款 → 用戶同意 → 顯示遊戲畫面（[開分選項] [洗分] [結束]）

**洗分後**：顯示「洗分處理中...」→ 等 WebSocket DeviceCreditOut → 更新彩票餘額

**結束後**：顯示本次統計（開分代幣數、洗分彩票數）

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
