# 遊戲機開分/洗分 — 完整流程

> **版本**: 3.0.0
> **日期**: 2026-05-15
> **維護者**: HQ（唯一寫入權）
> **狀態**: ✅ 設計定稿，待派任務實作
> **公開路徑**: `pubdocs/02_projects/hq/01_業務場景故事/game_v0_flow.md`

---

## ⚠️ Agent 執行守則（必讀，違反視為重大失職）

1. **本文件是唯一設計依據**。實作前必須完整閱讀，不得憑記憶或猜測動手。
2. **禁止自作主張修改設計**。任何覺得「這樣更好」的想法，一律透過 Chat Bridge 回報 HQ，等待裁決後才能執行。
3. **禁止另外尋求解決方案**。遇到技術困難、規格不清、或發現衝突，停下來回報 HQ，不得自行繞路或發明替代方案。
4. **有問題一律回報 HQ 裁決**。不確定的事情問比做錯了再修更省時間。
5. **回報必須附驗證結果**。不接受口頭回報「已完成」，必須附上 curl 結果、log 截圖或時間戳證明。

---

## 一、設計決策（已拍板，不再討論）

| 決策 | 結論 |
|------|------|
| Session 表位置 | `memberv9.device_sessions`（Member DB，不是 iotv9） |
| Session 三層保護 | Layer 1: ESP32 Session 監測（120秒，GPIO 活動重置，發 session_timeout）<br>Layer 2: 診斷心跳（5分鐘，已有，更新 last_heartbeat_at）<br>Layer 3: MQTT LWT（即時，已有，立刻強制 timeout） |
| 一人一台 | bind 時只查 `device_sessions`，不影響 `kiosk_sessions` |
| 空窗期撿便宜 | **接受業務風險**（類比真實街機，不告知店員就離開，別人可能拿走分數） |
| 孤兒分數 | 記錄 `device_orphan_logs`，不補償 |
| 洗分方式 | 手機按洗分鍵 → Infra 發 `settle_credit` → 韌體觸發 PIN_OUT2 一次 |
| 洗分流程 | **不需要再掃碼**，頁面直接顯示 [繼續開分] [洗分] [結束] |
| 重複掃碼 | 存活期再掃同一台 → 回傳現有 session（允許重新打開頁面） |
| ESP32 離線處理 | 提示「機台未連線」，不強制結束 session（等待恢復或 10 分鐘自動 timeout） |
| 累計值傳遞 | Infra 傳原始累計值給 Member，Member 自己算 delta 並存 `cumulative_amount` |
| MQTT topic | 韌體訂閱 `device/{chip_id}/cmd`（不是 `command`） |
| QR Code 格式 | URL 格式：`https://win.tg25.win/m/play?node_id=device_001` |
| 簡化參數（測試） | 1元=1代幣=1分=1彩票（全部 1:1 比例） |
| 測試設備 | chip_id=i767e3ieju7wncy2, node_id=device_001（模擬器） |
| 合約條款 | 掃碼時顯示遊戲規則，用戶同意後才能 bind |

---

## 二、硬體物理機制（必讀）

### 開分的物理過程

```
玩家手機按開分
  → Member 扣代幣
  → Infra 發 MQTT assign_credit（脈衝數 N）到 device/{chip_id}/cmd
  → ESP32 觸發 PIN_OUT1（開分腳）N 次
  → 遊戲機收到脈衝，上分
  → 遊戲機開分計數器跳動 N 下
  → ESP32 PCNT 採集開分計數器脈衝，累計 credit_in += N
  → MQTT 上報 device/{chip_id}/data { type: "credit_in", amount: 累計值 }
```

### 洗分的物理過程

```
玩家手機按洗分
  → Member 確認 active session
  → Infra 發 MQTT settle_credit 到 device/{chip_id}/cmd
  → ESP32 觸發 PIN_OUT2（洗分腳）1 次（固定，不接受 count）
  → 遊戲機收到脈衝，自行將所有分數歸零
  → 遊戲機退分計數器根據剩餘分數跳動 N 下（例：100分÷10跳/次 = 10下）
  → ESP32 PCNT 採集退分計數器脈衝，累計 credit_out += N
  → MQTT 上報 device/{chip_id}/data { type: "credit_out", amount: 累計值 }
  → Infra Listener 收到 → 轉發給 Member（傳原始累計值）
  → Member 計算 delta → 彩票入帳
```

### 累計值（里程表）設計

ESP32 上報的 `amount` 是**自開機以來的總累計值**，不是本次增量。

```
開機後第一次洗分 10 脈衝 → amount = 10
第二次洗分 8 脈衝 → amount = 18（不是 8）
第三次洗分 12 脈衝 → amount = 30（不是 12）
```

**為什麼用累計值**：萬一中間漏一筆 MQTT，下一筆收到時仍可正確計算 delta：
```
正常：10 → 18 → 30，delta = 10, 8, 12 ✅
漏一筆：10 → (漏18) → 30，delta = 10, 20 ✅（自動補回）
```

**累計值必須完整傳到 Member DB，不能在中途算 delta 就丟掉。**

---

## 三、核心狀態機

```
無 session
    │ 玩家掃碼 POST /api/device/bind
    ▼
session: active
    │
    ├─ 玩家選分確認 POST /api/device/credit（可重複）
    │    → 扣代幣 → Infra 發 MQTT assign_credit → 機台上分
    │
    ├─ 玩家按手機洗分鍵 POST /api/device/settle
    │    → Infra 發 MQTT settle_credit → 機台洗分
    │    → ESP32 採集退分脈衝 → MQTT credit_out
    │    → Infra Listener → POST /internal/device/credit-out → 彩票入帳
    │
    ├─ 遊戲中按鍵觸發 MQTT device/{chip_id}/activity
    │    → Infra → POST /internal/device/activity
    │    → Member 更新 last_activity_at（保活）
    │
    ├─ 120 秒無 activity → 排程自動 timeout
    │
    └─ 玩家按 [結束] POST /api/device/unbind
    ▼
session: ended / timeout
```

---

## 四、資料表設計

### `device_sessions`（Member DB，yd47）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `id` | bigint unsigned PK | |
| `member_id` | bigint unsigned | 玩家 ID |
| `chip_id` | varchar(50) | 遊戲機識別碼 |
| `node_id` | varchar(20) nullable | device_NNN 格式 |
| `status` | enum('active','ended','timeout') | |
| `started_at` | timestamp | |
| `ended_at` | timestamp nullable | |
| `last_activity_at` | timestamp nullable | GPIO 活動保活用 ⚠️ 需新增 migration |
| `created_at` / `updated_at` | timestamp | |

### `wallet_transactions`（新增欄位）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `cumulative_amount` | int unsigned nullable | 韌體原始累計值（洗分時填入）⚠️ 需新增 migration |

### `device_orphan_logs`（新建表）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `id` | bigint unsigned PK | |
| `chip_id` | varchar(50) | |
| `cumulative_amount` | int unsigned | 韌體上報的原始累計值 |
| `pulse_count` | int unsigned | 計算出的 delta |
| `created_at` | timestamp | |

### `device_credit_logs`（現有，不變）

| 欄位 | 類型 | 說明 |
|------|------|------|
| `id` | bigint unsigned PK | |
| `session_id` | bigint unsigned | |
| `member_id` | bigint unsigned | |
| `chip_id` | varchar(50) | |
| `display_amount` | int unsigned | 開了多少分 |
| `pulse_count` | int unsigned | 發了幾個脈衝 |
| `token_cost` | decimal(10,2) | 扣了多少代幣 |
| `created_at` | timestamp | |

---

## 五、API 規格

### 5.1 掃碼綁定 `POST /api/device/bind`（Bearer token）
**負責**：Mina

```json
Request: { "node_id": "device_001" }
// 向下相容：{ "chip_id": "iot002" }
```

後端邏輯：
1. 若傳 node_id → 呼叫 Infra `GET /api/device/by-node/{node_id}` 取得 chip_id
2. 呼叫 Infra `GET /api/device/{chip_id}` → 確認 status=active
3. **一人一台檢查**：查 `device_sessions` WHERE member_id=我 AND status=active
   - 有（任何一台）→ 409「您已在使用另一台機台，請先結束後再掃碼」
   - ⚠️ 只查 `device_sessions`，**絕對不碰 `kiosk_sessions`**
4. 查 `device_sessions` WHERE chip_id + status=active
   - 有，member_id ≠ 我 → 409「此機台使用中，請移步其他機台」
   - 有，member_id = 我 → 直接回傳現有 session
   - 無 → 建立新 session，`last_activity_at = now()`
5. 回傳機台資訊 + 玩家代幣/彩票餘額

```json
Response 200:
{
  "session_id": 42,
  "device": {
    "chip_id": "iot002",
    "node_id": "device_001",
    "name": "街機A",
    "pulse_to_display": 100,
    "pulse_to_token": 1.0,
    "out_pulse_to_ticket": 1.0,
    "credit_options": [100, 200, 500],
    "credit_default": 100
  },
  "player": { "token_balance": 350.0, "ticket_balance": 1060.0 }
}
```

| 情境 | HTTP | 訊息 |
|------|------|------|
| 機台不存在 | 404 | 找不到此機台 |
| 機台維修中 | 400 | 此機台暫停服務 |
| 機台使用中（他人） | 409 | 此機台使用中，請移步其他機台 |
| 會員已綁其他機台 | 409 | 您已在使用另一台機台，請先結束後再掃碼 |

---

### 5.2 開分 `POST /api/device/credit`（Bearer token）
**負責**：Mina

```json
Request: { "chip_id": "iot002", "display_amount": 100 }
```

後端邏輯：
1. 查 `device_sessions` WHERE chip_id + status=active + member_id=我 → 找不到回 403
2. 呼叫 Infra `GET /api/device/{chip_id}` 取得 `pulse_to_display`、`pulse_to_token`
3. 驗證 `display_amount` 是 `pulse_to_display` 的整數倍
4. 計算：`pulse_count = display_amount / pulse_to_display`，`token_cost = pulse_count × pulse_to_token`
5. 確認 COIN 餘額 ≥ token_cost
6. DB transaction：扣 COIN + 寫 `wallet_transactions(type=machine_load)` + 寫 `device_credit_logs`
7. 呼叫 Infra `POST /api/device/trigger-pulse { chip_id, count: pulse_count }`（非同步；失敗需退款）

```json
Response 200: { "display_amount": 100, "pulse_count": 1, "token_cost": 1.0, "token_balance": 349.0 }
```

---

### 5.3 手機洗分 `POST /api/device/settle`（Bearer token）
**負責**：Mina（新增）

```json
Request: { "chip_id": "iot002" }
```

後端邏輯：
1. 查 `device_sessions` WHERE chip_id + status=active + member_id=我 → 找不到回 403
2. 呼叫 Infra `POST /api/device/trigger-settle { chip_id }`
3. 回傳 queued

```json
Response 200: { "status": "queued", "message": "洗分指令已發送，彩票將於洗分完成後入帳" }
```

> ⚠️ 彩票**不在此 API 入帳**。等 ESP32 採集到退分脈衝上報後，走 credit-out 鏈路入帳。

---

### 5.4 洗分入帳 `POST /internal/device/credit-out`（X-Internal-Key，Infra 呼叫）
**負責**：Mina（修改現有）

```json
Request: { "chip_id": "iot002", "cumulative_amount": 1080 }
```

後端邏輯：
1. 驗證 X-Internal-Key
2. 查 `device_sessions` WHERE chip_id + status=active
   - **找到** → 正常入帳
   - **找不到** → 孤兒洗分，寫入 `device_orphan_logs`，回 200 `{status:"orphan"}`，不報錯
3. 查 `wallet_transactions` 最新一筆的 `cumulative_amount`（例：1050）
4. `delta = 1080 - 1050 = 30`
5. `ticket_count = delta × out_pulse_to_ticket`
6. DB transaction：增加 TICKET 餘額 + 寫 `wallet_transactions(type=machine_settle, cumulative_amount=1080, pulse_count=30)`
7. WebSocket 推送 `DeviceCreditOut`

```json
Response 200: { "member_id": 456, "ticket_count": 30, "ticket_balance": 1120 }
Response 200: { "status": "orphan", "message": "no active session, logged" }
```

---

### 5.5 GPIO 活動保活 `POST /internal/device/activity`（X-Internal-Key，Infra 呼叫）
**負責**：Mina（新增）

```json
Request: { "chip_id": "iot002" }
```

後端邏輯：
1. 驗證 X-Internal-Key
2. 查 `device_sessions` WHERE chip_id + status=active
   - 找到 → 更新 `last_activity_at = now()`
   - 找不到 → 靜默回 200

```json
Response 200: { "status": "ok" }
```

---

### 5.6 結束 session `POST /api/device/unbind`（Bearer token）
**負責**：Mina

```json
Request: { "chip_id": "iot002" }
```

後端邏輯：
1. 查 `device_sessions` WHERE chip_id + status=active + member_id=我 → 找不到回 403
2. 更新 status=ended、ended_at=now()

```json
Response 200: { "message": "session ended" }
```

---

## 六、MQTT 規範（從 IOTwawS3 原始碼查證）

### 6.1 開分指令（雲端 → ESP32）
**負責修正 topic**：Ina

**Topic**：`device/{chip_id}/cmd`（⚠️ 是 `cmd`，不是 `command`，Infra 現在發錯了）
**QoS**：1
**Payload**：
```json
{ "command": "assign_credit", "params": { "count": 1 }, "transaction_id": "uuid" }
```

**ESP32 回應**：
```
Topic: device/{chip_id}/cmd/response
Payload: { "transaction_id": "uuid", "command_type": "assign_credit", "status": "success" }
```

---

### 6.2 洗分指令（雲端 → ESP32）
**負責新增 API**：Ina

**Topic**：`device/{chip_id}/cmd`
**QoS**：1
**Payload**：
```json
{ "command": "settle_credit", "transaction_id": "uuid" }
```

> 韌體固定觸發 PIN_OUT2（洗分腳）1 次，不接受 count 參數（防作弊）。

---

### 6.3 洗分採集（ESP32 → 雲端）

**Topic**：`device/{chip_id}/data`
**QoS**：1
**Payload**：
```json
{ "type": "credit_out", "amount": 1080, "timestamp": 1715456887 }
```

`amount` 是累計值，見第二節說明。

---

### 6.4 開分採集（ESP32 → 雲端，目前忽略）

**Topic**：`device/{chip_id}/data`
**Payload**：`{ "type": "credit_in", "amount": 累計值, "timestamp": ... }`

Infra Listener 收到後目前忽略（Member 已在開分時扣代幣）。

---

### 6.5 GPIO 活動保活（ESP32 → 雲端）
**負責新增**：Coli（韌體）、Ina（Listener）

**Topic**：`device/{chip_id}/activity`
**QoS**：0
**Payload**：`{ "timestamp": 1715456887 }`

**觸發條件**：IN4（PIN_IN4=GPIO 2，預留腳位）偵測到信號變化
**接線**：接遊戲機活動鍵（start鍵、射擊鍵、油門鍵等遊戲中持續觸發的按鍵）
**防抖**：韌體 debounce 200ms

---

## 七、Infra API 規格

### 7.1 現有 API 需修正
**負責**：Ina

| API | 問題 | 修正 |
|-----|------|------|
| `POST /api/device/trigger-pulse` | topic 發到 `device/{chip_id}/command` | 改為 `device/{chip_id}/cmd` |

### 7.2 新增 API
**負責**：Ina

**`POST /api/device/trigger-settle`**
```
Header: X-Internal-Key
Body: { "chip_id": "iot002" }

→ MQTT Publish:
  Topic: device/{chip_id}/cmd
  QoS: 1
  Payload: { "command": "settle_credit", "transaction_id": "uuid" }

Response 200: { "success": true }
```

### 7.3 Listener 新增訂閱
**負責**：Ina

| 新增訂閱 | 處理邏輯 |
|---------|---------|
| `device/+/data` | type=credit_out → Redis 覆蓋（即時監控用）+ POST `/internal/device/credit-out { chip_id, cumulative_amount }` |
| `device/+/activity` | POST `/internal/device/activity { chip_id }` |

> ⚠️ Infra 傳給 Member 的是**原始累計值**（`cumulative_amount`），不是 delta。delta 由 Member 自己計算。

---

## 八、Session 生命週期

| 觸發 | 動作 |
|------|------|
| 玩家掃碼 bind | 建立 session，`last_activity_at = now()` |
| 收到 MQTT activity | 更新 `last_activity_at = now()` |
| 排程每分鐘掃描 | `last_activity_at` 超過 **120 秒** → status=timeout |
| 排程保底 | `started_at` 超過 **1200 秒（20 分鐘）** → status=timeout |
| 玩家按 unbind | status=ended |

**排程邏輯**（Member Laravel Scheduler，每分鐘執行）：
```sql
-- 主要機制：120秒無 activity
UPDATE device_sessions SET status='timeout', ended_at=NOW()
WHERE status='active' AND last_activity_at < NOW() - INTERVAL 120 SECOND;

-- 保底：20分鐘（防 GPIO 未接線永久鎖死）
UPDATE device_sessions SET status='timeout', ended_at=NOW()
WHERE status='active' AND started_at < NOW() - INTERVAL 1200 SECOND;
```

**負責**：Mina

---

## 九、WebSocket 事件

| 事件 | Channel | Payload |
|------|---------|---------|
| `DeviceCreditOut` | `member.{member_id}` | `{"chip_id":"...","ticket_count":30,"ticket_balance":1120,"token_balance":349}` |

**負責**：Mina

---

## 十、IOTwawS3 韌體修改
**負責**：Coli

新增 GPIO IN4 活動偵測：
- 腳位：IN4（PIN_IN4 = GPIO 2，目前為預留輸入）
- 接線：接遊戲機活動鍵
- 邏輯：偵測信號變化（上升沿或下降沿），debounce 200ms
- 觸發後發 MQTT `device/{chip_id}/activity { "timestamp": unix_timestamp }`，QoS 0

---

## 十一、Alliance 燒錄頁面修改
**負責**：Allie

檔案：`resources/views/devices/burning.blade.php`，`showQrPreview` 函數

```javascript
// 改前
const content = JSON.stringify({ type, chip_id: chipId, mac });

// 改後（遊戲機 type=collector）
if (type === 'collector') {
  if (!nodeId) {
    alert('請先至 Owner 後台設定此機台的機台編號（node_id），再列印 QR Code');
    return;
  }
  const content = `https://win.tg25.win/m/play?node_id=${nodeId}`;
  // 用 content 生成 QR Code
}
```

> `node_id` 從 `iotv9.devices.node_id` 取得（`device_NNN` 格式）。
> 兌幣機的 QR Code 由 iHub 生成，不在此修改。
> 錯誤提示是給 Allie（老邱）在燒錄站看的，不是給玩家看的。

---

## 十二、任務分配總覽

| Agent | 任務 | 優先順序 |
|-------|------|---------|
| **Ina** | trigger-pulse 修正 topic（`command` → `cmd`） | 🔴 P1 |
| **Ina** | 新增 trigger-settle API | 🔴 P1 |
| **Ina** | Listener 補訂閱 `device/+/data`，傳 cumulative_amount 給 Member | 🔴 P1 |
| **Ina** | Listener 補訂閱 `device/+/activity`，轉發 Member | 🔴 P1 |
| **Mina** | `device_sessions` 新增 `last_activity_at`（migration） | 🔴 P1 |
| **Mina** | `wallet_transactions` 新增 `cumulative_amount`（migration） | 🔴 P1 |
| **Mina** | 新建 `device_orphan_logs` 表（migration） | 🔴 P1 |
| **Mina** | `POST /api/device/bind` 新增一人一台檢查 | 🔴 P1 |
| **Mina** | 新增 `POST /api/device/settle` | 🔴 P1 |
| **Mina** | 修改 `POST /internal/device/credit-out`（接收 cumulative_amount，算 delta，孤兒 log） | 🔴 P1 |
| **Mina** | 新增 `POST /internal/device/activity` | 🔴 P1 |
| **Mina** | Session 活動超時排程（120s + 1200s 保底） | 🔴 P1 |
| **Coli** | IOTwawS3 新增 GPIO IN4 活動偵測 | 🔴 P1 |
| **Allie** | 燒錄頁面 QR Code 改 URL 格式 | 🟡 P2 |

---

## 十三、孤兒分數說明（業務決策，2026-05-13）

**根本問題**：ESP32 採集卡無法得知遊戲機上的分數狀態，session 超時後無法判斷機台是否有殘留分數。不管超時時間設多長，孤兒分數問題都存在。

| 場景 | 結果 |
|------|------|
| session 已死，無人掃碼，有人按機台洗分鍵 | credit_out 無 session 歸屬 → 孤兒 log，彩票不入帳 |
| session 已死，玩家 B 掃碼建立新 session，洗分 | credit_out 歸入玩家 B → 殘留分數被撿走，系統無法防止 |

系統邊界：記錄孤兒 log，不補償，不介入。待累積數據後評估。

---

## 十四、參數體系

| DB 欄位 | 說明 | 可設定？ |
|---------|------|---------|
| `pulse_to_display` | 1脈衝 = 幾分 | ✅ Owner 後台 |
| `pulse_to_token` | 1脈衝 = 幾代幣 | ❌ 待 Sophie 新增後台入口（測試期間用 DB 預設值 1.00） |
| `out_pulse_to_ticket` | 1洗分脈衝 = 幾彩票 | ✅ Owner 後台 |
| `config_json.credit_options` | 開分選項（分數） | ❌ 待 Sophie 新增後台入口 |
| `config_json.credit_default` | 預設開分選項 | ❌ 待 Sophie 新增後台入口 |

---

*制定者：HQ | 版本：2.0.0 | 日期：2026-05-14*
