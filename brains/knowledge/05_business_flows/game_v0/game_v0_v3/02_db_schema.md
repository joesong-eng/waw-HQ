# 資料表結構

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## device_sessions（memberv9）

**用途**：記錄會員與遊戲機的綁定關係

| 欄位 | 類型 | 必填 | 說明 |
|------|------|------|------|
| id | bigint unsigned PK | ✅ | 主鍵 |
| member_id | bigint unsigned | ✅ | 會員 ID |
| chip_id | varchar(50) | ✅ | ESP32 chip_id |
| node_id | varchar(20) | ❌ | 機台編號（device_NNN 格式） |
| status | enum | ✅ | active / ended / timeout |
| started_at | timestamp | ✅ | session 開始時間 |
| ended_at | timestamp | ❌ | session 結束時間 |
| last_heartbeat_at | timestamp | ✅ | ESP32 最後診斷心跳時間 |
| created_at / updated_at | timestamp | ✅ | 標準時間戳 |

**索引**：
- `(chip_id, status)` — 查詢機台是否使用中
- `(member_id, status)` — 查詢會員是否已在用其他機台
- `(last_heartbeat_at)` — 排程檢查超時 session

**狀態說明**：

| 狀態 | 觸發條件 |
|------|---------|
| active | bind 成功 |
| ended | 玩家按 [結束] |
| timeout | 120秒無活動 / 10分鐘無心跳 / ESP32 斷線 |

---

## device_orphan_logs（memberv9）

**用途**：記錄無 session 歸屬的洗分事件（孤兒分數）

| 欄位 | 類型 | 說明 |
|------|------|------|
| id | bigint unsigned PK | 主鍵 |
| chip_id | varchar(50) | ESP32 chip_id |
| cumulative_amount | int unsigned | 韌體上報的累計值 |
| pulse_count | int unsigned | 計算出的增量（delta） |
| created_at | timestamp | 記錄時間 |

**索引**：`(chip_id, created_at)`

---

## wallet_transactions（memberv9，新增欄位）

**新增欄位**：

| 欄位 | 類型 | 說明 | 何時填入 |
|------|------|------|---------|
| cumulative_amount | int unsigned nullable | 韌體上報的累計值 | type=machine_settle 時 |

---

## device_credit_logs（memberv9，現有不變）

**用途**：記錄每次開分操作

| 欄位 | 類型 | 說明 |
|------|------|------|
| id | bigint unsigned PK | 主鍵 |
| session_id | bigint unsigned | device_sessions.id |
| member_id | bigint unsigned | 會員 ID |
| chip_id | varchar(50) | ESP32 chip_id |
| display_amount | int unsigned | 開了多少分 |
| pulse_count | int unsigned | 發了幾個脈衝 |
| token_cost | decimal(10,2) | 扣了多少代幣 |
| created_at | timestamp | 記錄時間 |

---

## 累計值（里程表）設計

ESP32 上報的 `amount` 是**自開機以來的總累計值**，不是本次增量。

**範例**：
- 第一次洗分 10 脈衝 → amount = 10
- 第二次洗分 8 脈衝 → amount = 18
- 第三次洗分 12 脈衝 → amount = 30

**為什麼用累計值**：萬一漏一筆 MQTT，下一筆仍可正確計算 delta（自動補回）。

**delta 計算方式**：查 wallet_transactions 最新一筆的 cumulative_amount，用當前值減去它。

**注意**：Infra 必須傳原始累計值給 Member，不能在中途算 delta 就丟掉。

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
