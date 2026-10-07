# MQTT 規格

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 主題命名

前綴：`device/{chip_id}/`（game_v0 專用，不可與 kiosk 混用）

| 方向 | 主題 | 用途 |
|------|------|------|
| 雲端 → ESP32 | `device/{chip_id}/cmd` | 指令下發 |
| ESP32 → 雲端 | `device/{chip_id}/cmd/response` | 指令回應 |
| ESP32 → 雲端 | `device/{chip_id}/data` | 數據上報 |
| ESP32 → 雲端 | `device/{chip_id}/data/diagnostic` | 診斷心跳（每 5 分鐘） |
| ESP32 → 雲端 | `device/{chip_id}/status` | 在線狀態（LWT） |

---

## 雲端 → ESP32（指令）

所有指令 QoS=1，Retain=false，發到 `device/{chip_id}/cmd`。

### 開分指令

| 欄位 | 值 |
|------|---|
| command | `assign_credit` |
| params.count | 脈衝數（整數） |
| transaction_id | UUID |

ESP32 行為：觸發 PIN_OUT1 count 次 → 機台上分

---

### 洗分指令

| 欄位 | 值 |
|------|---|
| command | `settle_credit` |
| transaction_id | UUID |

ESP32 行為：觸發 PIN_OUT2 **1 次**（固定，不接受 count）→ 機台洗分 → 採集退分脈衝 → 上報 credit_out

---

### 啟動 Session 監測（v3 新增）

| 欄位 | 值 |
|------|---|
| command | `start_session` |
| params.timeout_sec | 120 |
| transaction_id | UUID |

ESP32 行為：啟動 120 秒計時器，GPIO IN4 活動重置計時器，120 秒無活動發送 session_timeout

---

### 停止 Session 監測（v3 新增）

| 欄位 | 值 |
|------|---|
| command | `stop_session` |
| transaction_id | UUID |

ESP32 行為：停止計時器

---

## ESP32 → 雲端（回應）

主題：`device/{chip_id}/cmd/response`，QoS=1

| 欄位 | 說明 |
|------|------|
| transaction_id | 對應請求的 UUID |
| command_type | 指令類型 |
| status | success / error |
| timestamp | Unix timestamp |

---

## ESP32 → 雲端（數據上報）

主題：`device/{chip_id}/data`，QoS=1

### 開分採集（credit_in）

| 欄位 | 說明 |
|------|------|
| type | `credit_in` |
| amount | 累計值（自開機以來總脈衝數） |
| timestamp | Unix timestamp |

Infra Listener 收到後**忽略**（Member 已在開分時扣代幣）

---

### 洗分採集（credit_out）

| 欄位 | 說明 |
|------|------|
| type | `credit_out` |
| amount | 累計值（自開機以來總退分脈衝數） |
| timestamp | Unix timestamp |

Infra Listener 收到後轉發 Member（傳原始累計值，不算 delta）

---

### Session 超時（session_timeout，v3 新增）

| 欄位 | 說明 |
|------|------|
| type | `session_timeout` |
| timestamp | Unix timestamp |

觸發條件：ESP32 收到 start_session 後，120 秒無 GPIO IN4 活動  
Infra Listener 收到後轉發 Member

---

## ESP32 → 雲端（診斷心跳）

主題：`device/{chip_id}/data/diagnostic`，QoS=1，每 5 分鐘發送

Payload 包含：uptime、free_heap、wifi_rssi、timestamp（具體欄位由 Coli 定義）

Infra Listener 收到後：
1. 更新 iotv9.devices.last_seen_at
2. 轉發 Member POST /internal/device/heartbeat

---

## ESP32 → 雲端（在線狀態）

主題：`device/{chip_id}/status`，QoS=1，Retain=true

| 值 | 時機 |
|----|------|
| `online` | ESP32 連線時主動發布 |
| `offline` | ESP32 斷線時由 MQTT Broker 自動發布（LWT） |

Infra Listener 收到 offline 後：
1. 更新 iotv9.devices.last_seen_at = NULL
2. 轉發 Member POST /internal/device/offline

---

## 累計值說明

ESP32 上報的 amount 是**自開機以來的總累計值**，不是本次增量。

優點：萬一漏一筆 MQTT，下一筆仍可正確計算 delta（自動補回）。

Infra 必須傳原始累計值給 Member，由 Member 計算 delta。

---

## QoS 選擇

所有主題均使用 QoS=1（確保送達，不使用 QoS=2 避免開銷過大）

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
