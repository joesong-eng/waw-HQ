# 遊戲機開分/洗分完整流程設計

> **版本**: 1.0.0  
> **日期**: 2026-05-11  
> **維護者**: HQ  
> **狀態**: 🟡 設計確認中，待各 Agent 實作

---

## 一、設計決策記錄

### Q1：credit_options 存在哪裡？

**決策：加入 `config_json` 欄位，格式由本文件定義。**

理由：
- `iotv9.devices.config_json` 目前全為 null，沒有任何現有規範，可以安全定義
- 不需要新增欄位，減少 migration 風險
- `parameter_templates` 系統已有完整的 `pulse_to_display`、`pulse_to_token`、`out_pulse_to_ticket`，`credit_options` 是衍生設定，放 `config_json` 語意合理
- Sophie 在 Owner 後台 m3 設備管理頁面編輯設備時，新增 `credit_options` 輸入區塊

**`config_json` 格式定義**：
```json
{
  "credit_options": [50, 100, 200, 500],
  "credit_default": 100
}
```

- `credit_options`：可選分數列表（整數陣列），必須是 `pulse_to_display` 的整數倍
- `credit_default`：預設選項，必須在 `credit_options` 內
- 若 `config_json` 為 null 或無此欄位，Member 前端使用預設值 `[100]`

---

### Q2：洗分是否需要 active session？

**決策：強制要求 active session（方案 A）。**

理由：
- 玩家必須先掃碼建立 session，才能開分（扣代幣）
- 若允許無 session 洗分，彩票無法歸屬到玩家，業務邏輯無法成立
- 正確操作順序：掃碼 → 開分 → 玩 → 退彩 → 結束 session
- 若玩家先退彩再結束 session，時序上 session 仍是 active，不會有問題
- 若玩家忘記結束 session 就離開，機台被鎖定 → 需要 **session 超時自動結束機制**（見第六節）

---

## 二、核心狀態機

```
無 session
    │
    │ 玩家掃碼 POST /api/device/bind
    ▼
session: active
    │
    │ 玩家選分確認 POST /api/device/credit（可重複）
    │ ← 扣代幣 → 發 MQTT trigger_pulse
    │
    │ 機台退彩鍵（被動）MQTT device/{chip_id}/data/credit_out
    │ ← 採集脈衝 → 入彩票（需要 active session）
    │
    │ 玩家按 [結束] POST /api/device/unbind
    ▼
session: ended
    │
    ▼
無 session（機台解鎖）
```

---

## 三、資料表設計

### 3.1 `waw_member_production.device_sessions`（Member DB，yd47）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `id` | bigint unsigned PK | |
| `member_id` | bigint unsigned | 玩家 ID，關聯 members 表 |
| `chip_id` | varchar(50) | 遊戲機識別碼（`iotv9.devices.chip_id`） |
| `device_uuid` | varchar(100) | `iotv9.devices.device_id`（UUID），用於呼叫 Infra API |
| `status` | enum('active','ended','timeout') | session 狀態 |
| `started_at` | timestamp | 開始時間 |
| `ended_at` | timestamp nullable | 結束時間 |
| `created_at` | timestamp | |
| `updated_at` | timestamp | |

索引：
- `UNIQUE KEY (chip_id, status)` WHERE status = 'active'（確保同一機台只有一個 active session）
- `INDEX (member_id, status)`

### 3.2 `waw_member_production.device_credit_logs`（Member DB，yd47）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `id` | bigint unsigned PK | |
| `session_id` | bigint unsigned | 關聯 device_sessions |
| `member_id` | bigint unsigned | 冗餘存，方便查詢 |
| `chip_id` | varchar(50) | 冗餘存 |
| `display_amount` | int unsigned | 開了多少分（例：100） |
| `pulse_count` | int unsigned | 發了幾個脈衝（例：10） |
| `token_cost` | decimal(10,2) | 扣了多少代幣（例：10.00） |
| `created_at` | timestamp | |

### 3.3 `iotv9.devices.config_json` 格式（Owner DB，infra）

```json
{
  "credit_options": [50, 100, 200, 500],
  "credit_default": 100
}
```

**無需新增欄位**，使用現有 `config_json` 欄位。

### 3.4 彩票入帳（已有機制）

`waw_member_production.member_wallets` + `wallet_transactions` 已存在，且已有 `machine_settle` type。

洗分入帳使用：
- `member_wallets`：`currency_type = 'TICKET'`（需確認是否已有此 currency_type，現有：CASH / COIN / POINT / TOKEN）
- `wallet_transactions`：`type = 'machine_settle'`（已有此 type）

> ⚠️ **待確認**：彩票用哪個 `currency_type`？現有四種（CASH/COIN/POINT/TOKEN），沒有 TICKET。需要 Mina 確認彩票餘額存在哪個 currency_type，或是否需要新增。

---

## 四、API 設計

### 4.1 掃碼綁定

**`POST /api/device/bind`**（Member，Bearer token）

Request：
```json
{ "chip_id": "24587cd63e14" }
```

Member 後端處理：
1. 呼叫 Infra API `GET /api/device/{chip_id}` 確認設備存在且 `status = active`
2. 查 `device_sessions` 是否有 `chip_id + status=active` → 有則回 409
3. 建立 `device_sessions`（member_id, chip_id, status=active）
4. 回傳機台資訊

Response 200：
```json
{
  "session_id": 123,
  "device": {
    "chip_id": "24587cd63e14",
    "name": "機台A",
    "pulse_to_display": 100,
    "pulse_to_token": 1.0,
    "out_pulse_to_ticket": 1.0,
    "credit_options": [50, 100, 200, 500],
    "credit_default": 100
  }
}
```

Response 409：
```json
{ "message": "此機台使用中，請移步其他機台" }
```

---

### 4.2 開分

**`POST /api/device/credit`**（Member，Bearer token）

Request：
```json
{
  "chip_id": "24587cd63e14",
  "display_amount": 100
}
```

Member 後端處理：
1. 查 `device_sessions`：chip_id + status=active，確認 member_id 屬於此玩家
2. 從 Infra API 取得設備參數（`GET /api/device/{chip_id}`，`pulse_to_display`、`pulse_to_token`）
3. 計算：`pulse_count = display_amount / pulse_to_display`
4. 計算：`token_cost = pulse_count × pulse_to_token`
5. 驗證 `display_amount` 必須是 `pulse_to_display` 的整數倍
6. 確認玩家代幣餘額 ≥ token_cost
7. **原子操作**：扣代幣 + 記錄 `device_credit_logs`
8. 呼叫 Infra API `POST /api/device/trigger-pulse`（Infra 發 MQTT）

Response 200：
```json
{
  "display_amount": 100,
  "pulse_count": 10,
  "token_cost": 10.0,
  "token_balance": 90.0
}
```

---

### 4.3 洗分（被動，Infra → Member）

**`POST /internal/device/credit-out`**（Infra → Member，X-Internal-Key）

觸發：Infra Listener 收到 `device/{chip_id}/data/credit_out`

Request：
```json
{
  "chip_id": "24587cd63e14",
  "pulse_count": 60
}
```

Member 後端處理：
1. 查 `device_sessions`：chip_id + status=active → **找不到則回 422，不入帳**
2. 從 Infra API 取得 `out_pulse_to_ticket`
3. 計算：`ticket_count = pulse_count × out_pulse_to_ticket`
4. 增加玩家彩票餘額（`ticket_transactions`）
5. WebSocket 推送 `device.credit_out` 事件

Response 200：
```json
{
  "member_id": 456,
  "ticket_count": 60,
  "ticket_balance": 1060
}
```

Response 422（無 active session）：
```json
{ "message": "no active session for this device" }
```

---

### 4.4 結束 session

**`POST /api/device/unbind`**（Member，Bearer token）

Request：
```json
{ "chip_id": "24587cd63e14" }
```

Member 後端處理：
1. 查 `device_sessions`：chip_id + status=active，確認 member_id 屬於此玩家
2. 更新 `status = ended`，`ended_at = now()`

Response 200：
```json
{ "message": "session ended" }
```

---

## 五、MQTT 規範（依 MQTT_TOPIC_STANDARD.md）

### 5.1 開分指令（雲端 → ESP32）

**Topic**：`device/{chip_id}/command`  
**QoS**：1  
**Payload**：
```json
{ "action": "trigger_pulse", "count": 10 }
```

由 Infra 發送，Member 呼叫 Infra API 觸發。

### 5.2 洗分採集（ESP32 → 雲端）

**Topic**：`device/{chip_id}/data/credit_out`  
**QoS**：1  
**Retain**：✅  
**Payload**：
```json
{ "count": 60, "lifetime": 1234 }
```

Infra Listener 收到後，呼叫 Member `/internal/device/credit-out`。

---

## 六、Session 超時機制

**問題**：玩家忘記結束 session，機台被永久鎖定。

**設計**：
- Session 超時時間：**4 小時**（可配置）
- Member 後端排程（每 15 分鐘執行）：查找 `started_at < now() - 4h` 且 `status=active` 的 session，自動設為 `status=timeout`
- 玩家掃碼時，若發現 active session 已超時，自動結束舊 session 並建立新 session

---

## 七、WebSocket 事件

| 事件名稱 | 觸發時機 | Payload |
|---------|---------|---------|
| `device.credit_out` | 洗分入帳成功 | `{"chip_id":"...","ticket_count":60,"ticket_balance":1060}` |

頻道：`private-member.{member_id}`（需登入）

---

## 八、Infra API 需求（已查證）

> 查證日期：2026-05-11

### 8.1 現有 API 盤點（已查證 2026-05-11）

| API | 路徑 | 狀態 | 說明 |
|-----|------|------|------|
| 查設備資訊（by chip_id） | `GET /api/device/{chip_id}` | ✅ 已有 | 回傳 name、status、pulse_to_display、pulse_to_token、out_pulse_to_ticket、config_json |
| 發 trigger_pulse | `POST /api/device/trigger-pulse` | ✅ 已有 | 接收 {chip_id, count}，發 MQTT `device/{chip_id}/command` |

**Member 直接查 Infra API，不需要 Owner 介入。**

### 8.2 device_id vs chip_id（已解決）

整個開分/洗分流程只用 `chip_id`。Infra API 的 `GET /api/device/{chip_id}` 直接接受 chip_id，無需轉換。

---

## 九、Owner 後台需求（Sophie）

**m3 設備管理頁面新增**：

1. `credit_options` 編輯欄位（逗號分隔輸入，例：`50,100,200,500`）
2. `credit_default` 下拉選單（從 credit_options 選）
3. 儲存時寫入 `config_json`，格式如第一節定義
4. 驗證：每個選項必須是 `pulse_to_display` 的整數倍

> ℹ️ `GET /api/v9/devices?chip_id` 不再需要，Member 直接查 Infra API。

---

## 十、任務分配

| 任務 | 負責 Agent | 優先順序 |
|------|-----------|---------|
| 建立 `device_sessions`、`device_credit_logs` migration | Mina | 1 |
| 實作 `POST /api/device/bind`、`/credit`、`/unbind` | Mina | 1 |
| 實作 `POST /internal/device/credit-out` | Mina | 1 |
| Session 超時排程 | Mina | 2 |
| Infra Listener 訂閱 `device/+/data/credit_out` 並轉發 | Ina | 1 |
| m3 設備管理頁面新增 credit_options 編輯 | Sophie | 2 |
| Member 前端掃碼判斷 type=device 走遊戲機流程 | Mina | 1 |

---

## 十一、待確認事項

- [x] 彩票用哪個 `currency_type`？→ `CURRENCY_TICKET` 已存在於 MemberWallet.php ✅
- [x] Owner API 是否支援 `?chip_id=xxx` 查詢？→ **不再需要，改查 Infra API** ✅
- [x] WebSocket 頻道名稱？→ `member.{member_id}`（Public Channel），已在 WEBSOCKET_CHANNEL_STANDARD.md 定義 ✅

---

*制定者：HQ | 版本：1.0.0 | 日期：2026-05-11*
