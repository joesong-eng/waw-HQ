# Session 生命週期

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 狀態機

```
無 session（空閒）
    │
    │ 玩家掃碼 + ESP32 alive
    ▼
  active ◄─── 玩家再掃碼（回傳現有 session）
    │
    ├─ 玩家按 [結束] ──────────────► ended
    │
    ├─ 120秒無 GPIO 活動（session_timeout）─► timeout
    │
    ├─ ESP32 斷線（LWT offline）──────────► timeout
    │
    └─ 10分鐘無心跳（排程兜底）──────────► timeout
```

---

## Session 建立

**觸發**：玩家掃碼 POST /api/device/bind

**前置檢查**（依序）：
1. 會員是否已在用其他機台 → 有則 409
2. 此機台是否被他人使用 → 有則 409
3. 此機台是否被自己使用 → 有則直接回傳現有 session
4. ESP32 is_alive → false 則 503

**建立後**：
- 寫入 device_sessions（status=active, last_heartbeat_at=now()）
- 呼叫 Infra start-session → ESP32 啟動 120 秒計時器

---

## 三層保護機制

### Layer 1：玩家活動監測（120 秒）

- bind 成功 → Infra 發 start_session 給 ESP32
- ESP32 啟動 120 秒計時器
- GPIO IN4 有活動 → 重置計時器（不發 MQTT，ESP32 內部計時）
- 120 秒無活動 → ESP32 發 session_timeout → Infra 轉發 Member → session timeout

**用途**：判斷「玩家已離開」

---

### Layer 2：診斷心跳（5 分鐘）

- ESP32 每 5 分鐘發送診斷心跳
- Infra 轉發 Member → 更新 last_heartbeat_at
- Member 排程每分鐘檢查：last_heartbeat_at 超過 10 分鐘 → 強制 timeout

**用途**：判斷「ESP32 存活」，兜底保護

---

### Layer 3：MQTT LWT（即時）

- ESP32 斷線 → MQTT Broker 立刻發布 LWT（offline）
- Infra 轉發 Member → 立刻強制 timeout

**用途**：即時偵測「ESP32 斷線」

---

## Session 結束方式

| 方式 | 觸發 | DB 狀態 | 是否發 stop_session |
|------|------|---------|-------------------|
| 玩家主動結束 | POST /api/device/unbind | ended | ✅ 是 |
| 玩家活動超時 | ESP32 session_timeout | timeout | ❌ 否（ESP32 自己停止） |
| ESP32 斷線 | MQTT LWT offline | timeout | ❌ 否（ESP32 已斷線） |
| 心跳超時（兜底） | Member 排程 | timeout | ✅ 是（盡力而為） |

---

## 空窗期

Session 結束後，機台上可能有殘留分數，但無人綁定。

| 操作 | 結果 |
|------|------|
| 任何人掃碼 | 建立新 session（可繼續玩殘留分數） |
| 按機台物理洗分鍵 | 孤兒分數（記錄但不入帳） |

**業務決策**：接受空窗期撿便宜的風險（類比真實街機）

---

## 時序圖（正常流程）

```
玩家     Member      Infra       ESP32
  │         │            │           │
  │ bind    │            │           │
  │────────►│            │           │
  │         │ start-sess │           │
  │         │───────────►│           │
  │         │            │start_sess │
  │         │            │──────────►│
  │◄────────│            │           │ 計時器啟動
  │ 合約條款│            │           │
  │ 同意    │            │           │
  │         │            │           │
  │ credit  │            │           │
  │────────►│            │           │
  │         │ trig-pulse │           │
  │         │───────────►│           │
  │         │            │assign_crd │
  │         │            │──────────►│ 計時器重置（GPIO）
  │◄────────│            │           │
  │         │            │           │
  │ settle  │            │           │
  │────────►│            │           │
  │         │ trig-settl │           │
  │         │───────────►│           │
  │         │            │settle_crd │
  │         │            │──────────►│
  │         │            │ credit_out│
  │         │            │◄──────────│
  │         │ credit-out │           │
  │         │◄───────────│           │
  │ WS push │            │           │
  │◄────────│            │           │
  │         │            │           │
  │ unbind  │            │           │
  │────────►│            │           │
  │         │ stop-sess  │           │
  │         │───────────►│           │
  │         │            │stop_sess  │
  │         │            │──────────►│ 計時器停止
  │◄────────│            │           │
```

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
