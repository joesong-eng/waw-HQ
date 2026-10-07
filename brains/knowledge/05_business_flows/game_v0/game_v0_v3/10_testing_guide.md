# 測試指南

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 測試環境

| 項目 | 值 |
|------|---|
| chip_id | i767e3ieju7wncy2（模擬器） |
| node_id | device_001 |
| Member | `https://win.tg25.win` |
| Infra | `https://api.tg25.win` |
| MQTT Broker | `mqtt.tg25.win` |
| SSH Member | `ssh yd47`，路徑 `/www/wwwroot/win.tg25.win` |
| SSH Infra | `ssh infra` |

---

## 一、DB 驗收

SSH 到 yd47，進入 Member 專案，用 `php artisan tinker` 執行：

- 確認 device_sessions 表存在，欄位包含：id, member_id, chip_id, node_id, status, started_at, ended_at, last_heartbeat_at
- 確認 device_orphan_logs 表存在，欄位包含：id, chip_id, cumulative_amount, pulse_count
- 確認 wallet_transactions 有 cumulative_amount 欄位
- 確認目前無 active session

---

## 二、正常流程驗收

### 步驟 1：掃碼綁定

用 Bearer token 呼叫 `POST /api/device/bind { "node_id": "device_001" }`

預期：
- Response 200，包含 session_id、device 資訊、player 餘額
- DB：device_sessions 有一筆 status=active 的記錄
- MQTT：收到 `device/i767e3ieju7wncy2/cmd`，command=start_session

---

### 步驟 2：開分

呼叫 `POST /api/device/credit { "chip_id": "i767e3ieju7wncy2", "display_amount": 100 }`

預期：
- Response 200，token_balance 減少 100
- DB：wallet_transactions 有一筆 type=machine_load
- DB：device_credit_logs 有一筆 pulse_count=100
- MQTT：收到 command=assign_credit，params.count=100

---

### 步驟 3：模擬洗分

用 MQTT 工具發布：Topic=`device/i767e3ieju7wncy2/data`，Payload=`{"type":"credit_out","amount":80,"timestamp":...}`

等待 2-3 秒後驗證：
- DB：wallet_transactions 有一筆 type=machine_settle，cumulative_amount=80，pulse_count=80
- DB：TICKET 餘額增加 80
- WebSocket：收到 DeviceCreditOut 事件

---

### 步驟 4：結束遊戲

呼叫 `POST /api/device/unbind { "chip_id": "i767e3ieju7wncy2" }`

預期：
- Response 200
- DB：device_sessions status=ended
- MQTT：收到 command=stop_session

---

## 三、三層保護機制驗收

### Layer 1：session_timeout

1. 掃碼綁定
2. 用 MQTT 工具發布：Topic=`device/i767e3ieju7wncy2/data`，Payload=`{"type":"session_timeout","timestamp":...}`
3. 驗證：device_sessions status=timeout

---

### Layer 2：心跳超時（排程兜底）

1. 掃碼綁定
2. 用 tinker 手動將 last_heartbeat_at 設為 11 分鐘前
3. 等待排程執行（最多 1 分鐘）
4. 驗證：device_sessions status=timeout

---

### Layer 3：LWT offline

1. 掃碼綁定
2. 用 MQTT 工具發布：Topic=`device/i767e3ieju7wncy2/status`，Payload=`offline`，Retain=true
3. 等待 2-3 秒
4. 驗證：device_sessions status=timeout

---

## 四、孤兒分數驗收

1. 確認無 active session
2. 用 MQTT 工具發布：Topic=`device/i767e3ieju7wncy2/data`，Payload=`{"type":"credit_out","amount":50,"timestamp":...}`
3. 驗證：device_orphan_logs 有一筆記錄，TICKET 餘額不變

---

## 五、診斷心跳驗收

1. 掃碼綁定
2. 用 MQTT 工具發布：Topic=`device/i767e3ieju7wncy2/data/diagnostic`，Payload 任意 JSON
3. 驗證：device_sessions last_heartbeat_at 更新
4. 驗證：SSH infra，查 iotv9.devices.last_seen_at 更新

---

## 六、錯誤情境驗收

| 情境 | 操作 | 預期 HTTP |
|------|------|----------|
| 機台使用中 | 用另一個帳號掃碼同一台 | 409 |
| 機台未連線 | 發 offline LWT 後掃碼 | 503 |
| 代幣不足 | 代幣為 0 時開分 | 400 |
| 無 session 洗分 | 無 active session 時呼叫 settle | 403 |

---

## 七、Infra API 驗收

SSH 到 infra，用 curl 呼叫（帶 X-Internal-Key）：

- `POST /api/device/start-session { chip_id, timeout_sec: 120 }` → 預期 MQTT 發送成功
- `POST /api/device/stop-session { chip_id }` → 預期 MQTT 發送成功
- `POST /api/device/trigger-pulse { chip_id, count: 100 }` → 確認 topic 是 `device/{chip_id}/cmd`（不是 command）

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
