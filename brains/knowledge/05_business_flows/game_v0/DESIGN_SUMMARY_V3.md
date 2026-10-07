# 遊戲機 Session 管理 - 設計摘要 v3.0

> **日期**: 2026-05-15  
> **狀態**: ✅ 設計定稿  
> **維護者**: HQ

---

## 核心設計決策

### Session 表位置
- **表名**: `memberv9.device_sessions`
- **管理方**: Member（不是 Owner）
- **理由**: Session 是「會員與機台的綁定關係」，屬於會員業務邏輯

### 三層保護機制

| 層級 | 機制 | 頻率 | 用途 | 負責方 |
|------|------|------|------|--------|
| Layer 1 | Session 監測 | 120秒 | 判斷「玩家已離開」 | ESP32 → Member |
| Layer 2 | 診斷心跳 | 5分鐘 | 判斷「ESP32 存活」 | ESP32 → Owner + Member |
| Layer 3 | MQTT LWT | 即時 | 判斷「ESP32 斷線」 | MQTT Broker → Member |

#### Layer 1: 玩家活動監測（120秒）
- Member bind 成功 → 發 `start_session` 給 ESP32（帶 timeout_sec=120）
- ESP32 啟動 120 秒計時器
- GPIO IN4 (SENSE_ACTIVITY) 有活動 → 重置計時器
- 120 秒無活動 → ESP32 發送 `session_timeout`
- Member 收到 → 解綁 session

#### Layer 2: 診斷心跳（5分鐘）
- ESP32 每 5 分鐘發送診斷心跳：`device/{chip_id}/data/diagnostic`
- Infra Listener 收到 → 轉發 Member: `POST /internal/device/heartbeat`
- Member 更新 `last_heartbeat_at`
- Member 排程檢查：10 分鐘無心跳 → 強制 timeout

#### Layer 3: MQTT LWT（即時）
- ESP32 斷線 → MQTT Broker 立刻發布 LWT
- Topic: `device/{chip_id}/status`, Payload: `offline`
- Infra Listener 收到 → 轉發 Member: `POST /internal/device/offline`
- Member 收到 → 立刻強制 timeout

---

## 業務規則

### 1. 一人一台
- 會員同時只能使用一台遊戲機
- bind 時只查 `device_sessions`，不影響 `kiosk_sessions`

### 2. 空窗期撿便宜（接受業務風險）
- 小明 timeout 後，機台上有剩餘分數
- 小李掃碼 → 可以繼續玩這些分數，也可以洗分拿走
- 系統不阻止，不警告
- **類比**: 真實街機，不告知店員就離開，別人可能拿走分數

### 3. 孤兒分數
- Session 已死，無人掃碼，有人按機台洗分鍵
- ESP32 採集 → credit_out → Member 查無 session
- 寫入 `device_orphan_logs`，彩票不入帳
- 不補償（業務決策）

### 4. 洗分流程
- ✅ **不需要再掃碼**
- Session alive + ESP32 alive → 頁面顯示 [繼續開分] [洗分] [結束]
- Session alive + ESP32 offline → 提示「機台未連線」，無法洗分
- 如果頁面關閉 → 再掃碼恢復

### 5. 重複掃碼
- 小明在存活期再掃自己的機台 → 回傳現有 session
- 顯示 [繼續開分] [洗分] [結束]

### 6. ESP32 離線處理
- 有 session 但 ESP32 離線 → 提示「機台未連線，請稍後再試」
- 不強制結束 session（等待恢復或 10 分鐘自動 timeout）

### 7. 合約條款
- **顯示時機**: 掃碼時（bind 前）
- **內容**:
  ```
  遊戲規則：
  1. 請保持手機連線以接收洗分金額
  2. 機台斷線時無法洗分，分數將無法找回
  3. 120 秒無遊戲活動將自動結束遊戲
  4. 結束遊戲前請先洗分
  
  [同意並開始] [取消]
  ```

---

## 簡化參數（測試用）

| 參數 | 值 | 說明 |
|------|---|------|
| 兌換比例 | 1元 = 1代幣 | 簡化 |
| 開分比例 | 1代幣 = 1分 | `pulse_to_display=1`, `pulse_to_token=1` |
| 洗分比例 | 1分 = 1彩票 | `out_pulse_to_ticket=1` |
| 開分選項 | [10, 50, 100, 200] | 可選開分金額 |
| 測試設備 | chip_id=i767e3ieju7wncy2 | 模擬器 |
| 測試設備 | node_id=device_001 | 模擬器 |

---

## DB 表結構

### device_sessions（memberv9）
```sql
CREATE TABLE device_sessions (
  id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  member_id BIGINT UNSIGNED NOT NULL,
  chip_id VARCHAR(50) NOT NULL,
  node_id VARCHAR(20),
  status ENUM('active', 'ended', 'timeout') NOT NULL,
  started_at TIMESTAMP NOT NULL,
  ended_at TIMESTAMP NULL,
  last_heartbeat_at TIMESTAMP NOT NULL COMMENT 'ESP32 診斷心跳時間',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_chip_status (chip_id, status),
  INDEX idx_member_status (member_id, status),
  INDEX idx_heartbeat (last_heartbeat_at)
);
```

**注意**: 不需要 `last_activity_at` 欄位（ESP32 自己計時）

### device_orphan_logs（memberv9）
```sql
CREATE TABLE device_orphan_logs (
  id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  chip_id VARCHAR(50) NOT NULL,
  cumulative_amount INT UNSIGNED NOT NULL COMMENT '韌體上報的累計值',
  pulse_count INT UNSIGNED NOT NULL COMMENT '計算出的增量',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_chip_created (chip_id, created_at)
);
```

### wallet_transactions 新增欄位
```sql
ALTER TABLE wallet_transactions 
ADD COLUMN cumulative_amount INT UNSIGNED NULL COMMENT '洗分時的累計值（用於追溯）';
```

---

## 任務分配

| Agent | 任務 | 優先順序 |
|-------|------|---------|
| **Coli** | IOTwawS3 新增 start_session / stop_session 指令 | 🔴 P1 |
| **Coli** | IOTwawS3 新增 session_timeout 事件 | 🔴 P1 |
| **Ina** | Infra 新增 start-session / stop-session API | 🔴 P1 |
| **Ina** | Listener 訂閱診斷心跳，轉發 Member | 🔴 P1 |
| **Ina** | Listener 訂閱 LWT，轉發 Member | 🔴 P1 |
| **Ina** | Listener 處理 session_timeout 事件 | 🔴 P1 |
| **Mina** | device_sessions 表（migration） | 🔴 P1 |
| **Mina** | device_orphan_logs 表（migration） | 🔴 P1 |
| **Mina** | wallet_transactions 加 cumulative_amount（migration） | 🔴 P1 |
| **Mina** | bind 前顯示合約條款 | 🔴 P1 |
| **Mina** | bind 成功後呼叫 Infra start-session | 🔴 P1 |
| **Mina** | 新增 POST /internal/device/heartbeat | 🔴 P1 |
| **Mina** | 新增 POST /internal/device/offline | 🔴 P1 |
| **Mina** | 新增 POST /internal/device/session-timeout | 🔴 P1 |
| **Mina** | 修改 POST /internal/device/credit-out（孤兒 log） | 🔴 P1 |
| **Mina** | unbind 時呼叫 Infra stop-session | 🔴 P1 |
| **Mina** | 排程檢查（10 分鐘無心跳 → 強制 timeout） | 🔴 P1 |
| **Mina** | bind 時檢查 ESP32 alive 狀態 | 🔴 P1 |
| **Allie** | 燒錄頁面 QR Code 改 URL 格式 | 🟡 P2 |

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
