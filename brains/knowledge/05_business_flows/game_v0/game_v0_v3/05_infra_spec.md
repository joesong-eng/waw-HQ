# Infra API 規格 & Listener 訂閱

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## Infra API（X-Internal-Key）

### GET /api/device/{chip_id} — 查詢設備（現有）

回傳：chip_id, node_id, name, status, is_alive, last_seen_at, pulse_to_display, pulse_to_token, out_pulse_to_ticket, config_json（credit_options, credit_default）

`is_alive` 判斷：last_seen_at 在 5 分鐘內則為 true

---

### GET /api/device/by-node/{node_id} — 依 node_id 查詢（現有）

回傳：同上。找不到回 404。

---

### POST /api/device/trigger-pulse — 開分脈衝（現有，需修正）

**Request**：chip_id, count

**行為**：發 MQTT `device/{chip_id}/cmd`，command=assign_credit，params.count=count

⚠️ **需修正**：現在發到 `device/{chip_id}/command`（錯誤），必須改為 `device/{chip_id}/cmd`

---

### POST /api/device/trigger-settle — 洗分（現有）

**Request**：chip_id

**行為**：發 MQTT `device/{chip_id}/cmd`，command=settle_credit

---

### POST /api/device/start-session — 啟動 Session 監測（v3 新增）

**Request**：chip_id, timeout_sec（預設 120）

**行為**：發 MQTT `device/{chip_id}/cmd`，command=start_session，params.timeout_sec=120

---

### POST /api/device/stop-session — 停止 Session 監測（v3 新增）

**Request**：chip_id

**行為**：發 MQTT `device/{chip_id}/cmd`，command=stop_session

---

## Infra Listener 訂閱

### 訂閱清單

| 主題 | 現有/新增 | 處理邏輯 |
|------|---------|---------|
| `device/+/data` | 現有（需新增 session_timeout 處理） | credit_out → 轉發 Member；session_timeout → 轉發 Member |
| `device/+/data/diagnostic` | 現有（需新增轉發 Member） | 更新 Owner DB last_seen_at + 轉發 Member heartbeat |
| `device/+/status` | 現有（需新增轉發 Member） | offline → 更新 Owner DB + 轉發 Member offline |

---

### device/+/data 處理邏輯

收到後根據 type 路由：

**type=credit_out**：
- 取出 chip_id 和 amount（累計值）
- 轉發 Member：POST /internal/device/credit-out，帶 chip_id 和 cumulative_amount
- 記錄 log

**type=session_timeout**（v3 新增）：
- 取出 chip_id
- 轉發 Member：POST /internal/device/session-timeout，帶 chip_id
- 記錄 log

**type=credit_in**：
- 忽略（Member 已在開分時扣代幣）

---

### device/+/data/diagnostic 處理邏輯

1. 更新 iotv9.devices.last_seen_at = 當前時間（直接 SQL）
2. 轉發 Member：POST /internal/device/heartbeat，帶 chip_id

---

### device/+/status 處理邏輯

收到 `offline` 時：
1. 更新 iotv9.devices.last_seen_at = NULL（直接 SQL）
2. 轉發 Member：POST /internal/device/offline，帶 chip_id

收到 `online` 時：
1. 更新 iotv9.devices.last_seen_at = 當前時間

---

## 需要修正的現有問題

| 問題 | 現狀 | 修正 |
|------|------|------|
| trigger-pulse topic 錯誤 | 發到 `device/{chip_id}/command` | 改為 `device/{chip_id}/cmd` |
| diagnostic 未轉發 Member | 只更新 Owner DB | 新增轉發 Member heartbeat |
| status offline 未轉發 Member | 只更新 Owner DB | 新增轉發 Member offline |

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
