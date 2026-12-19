# sysWawIot 全系統稽核報告
**日期**: 2026-05-27  
**稽核人**: hHQ (HHQM)  
**範疇**: 設計文件 vs 實作代碼 不合理/矛盾點紀錄  
**原則**: 只讀不改，純紀錄，不執行任何代碼變更  
**狀態**: 🔄 稽核進行中（2/7 完成）

---

## 稽核進度

| 模組 | 狀態 |
|------|------|
| tg25-infra | ✅ 完成 |
| wawOwner | ✅ 完成 |
| Member | 🔄 進行中 |
| IOTwawS3 | ⏳ 待稽核 |
| IOTkiosk_v0 | ⏳ 待稽核 |
| iHub | ⏳ 待稽核 |
| Alliance | ⏳ 待稽核 |

---

## 1. tg25-infra (hIna — Infra)

### 文件結構概覽

**設計/規格文件：**
- `AI_CONTEXT.md` — 主要角色定義、血淚坑點手冊、架構記憶（614 行）
- `DB_MANIFEST.md` — 資料庫地圖（三個 DB、表結構索引）
- `_agent/TASK_20260522_001_HINA_REPORT.md` — API 缺口評估報告
- `_agent/TASK_20260522_002_IMPLEMENTATION_REPORT.md` — Kiosk pair/unpair/node-id 三端點實作報告
- `db/migrations/v9/M6_COMPLETION_NOTICE.md` — revenue_facts 表建立說明
- `db/migrations/v9/M6_EXECUTION_GUIDE.md` — 執行指南（含 pulse_ratio 欄位定義）

**主要實作文件：**
- `api/credit-relay/main.py` — FastAPI 主程式
- `api/credit-relay/routers/device.py` — 設備管理 API
- `api/credit-relay/routers/internal.py` — 系統內部 API
- `api/credit-relay/routers/kiosk.py` — Kiosk 控制 API
- `api/credit-relay/services/database.py` — MySQL 連接池
- `mqtt/scripts/listener.py` — MQTT 訊息接收主程式（1268 行）

---

### 🔴 嚴重矛盾

**【矛盾 1】`update_device_status` 仍在覆寫業務狀態 ——「已決定修復」卻尚未修復**
- AI_CONTEXT.md 坑 #17 明確說「不應修改 status 欄位，只更新 last_seen_at」並列出修復方案
- 實際 listener.py 行 298–310 仍寫 `UPDATE devices SET status = %s, last_seen_at = NOW()`
- **影響**：Owner 後台手動設 `active`，設備一斷線 LWT 觸發，Listener 強制改回 `maintenance`

**【矛盾 2】`devices` 表欄位名稱混用 `pulse_ratio` vs `pulse_to_token`**
- DB_MANIFEST.md 定義欄位為 `pulse_to_token`、`pulse_to_display`、`out_pulse_to_ticket`
- `services/database.py` 行 323 直接查 `SELECT pulse_ratio FROM devices`（不存在的欄位名）
- `listener.py` 行 211 用 `pulse_to_token as pulse_ratio` 別名拼湊
- `revenue_facts` 表才有 `pulse_ratio` 欄位，概念不同
- **影響**：`database.py` 中的查詢若命中生產環境必然 SQL Error

**【矛盾 3】`kiosk/token` 端點字段名稱不一致：`kiosk_id` vs `node_id`**
- `HeartbeatRequest` 用 `node_id`
- `TokenRequest` 用 `kiosk_id`
- 同一路由器同一概念（機台識別碼）兩個不同字段名

**【矛盾 4】`MEMBER_BILL_API_URL` 使用但從未定義（NameError 炸彈）**
- `listener.py` 行 967 使用 `MEMBER_BILL_API_URL`
- 環境變數定義區段（行 37–90）找不到此變數
- `.env.example` 也無此變數
- **影響**：`trigger_member_bill_detected` 被呼叫時必然 `NameError` 崩潰

**【矛盾 5】API 服務 Port 文件內部自相矛盾**
- AI_CONTEXT.md 坑 #3（行 366）：「FastAPI uvicorn port 8083」
- config.py（行 13）：`api_port: int = 8080`
- AI_CONTEXT.md 行 92：提到 `:8080`
- 同一份文件先說 8083 後說 8080

**【矛盾 6】MQTT 新統一主題訂閱缺失（新格式永遠收不到）**
- listener.py MQTT_TOPICS 只訂閱舊格式 `device/+/data/credit_in`、`device/+/data/credit_out`
- AI_CONTEXT.md 定義新統一格式為 `device/{chip_id}/data`（payload 含 type 欄位）
- 代碼邏輯（行 1140）同時支援新格式處理，但因未訂閱新主題，新格式永遠靜默失效

**【矛盾 7】`verify_internal_key` 與 `verify_infra_key` 用同一 Header 驗不同 key，且 `INFRA_KEY` 未在 `.env.example` 定義**
- `.env.example` 只有 `MEMBER_INTERNAL_KEY`，無 `INFRA_KEY`
- **影響**：`INFRA_KEY` 未設定，所有 iHub 相關 API（kiosk heartbeat/token/escrow）永遠 401

---

### 🟡 設計疏漏

**【疏漏 1】`/api/device/command` 端點是名存實亡的殭屍 API**
- `routers/device.py` 行 114–165 有兩個 `# TODO`（發送 MQTT、建立工單）
- 直接回傳 `batch_id=None` 的假成功，無任何實際邏輯

**【疏漏 2】`listener.py` 中 `handle_v9_credit_in/out` 與舊版 `handle_credit_in/out` 同時觸發（雙寫）**
- 設計未說明「雙寫」是否為意圖，無 deprecation 標記

**【疏漏 3】DB_MANIFEST.md 只記錄 2 個 DB，AI_CONTEXT.md 說管理 3 個**
- AI_CONTEXT.md 行 83 列出 `iotmember`，DB_MANIFEST.md 未列入
- `iotmember` 可能是廢棄殘留，但文件未明確說明

**【疏漏 4】Kiosk heartbeat 監控欄位打到錯誤 DB**
- AI_CONTEXT.md 說監控 `waw_member_production.kiosk_sessions.last_active_at`
- routers/kiosk.py heartbeat 實際更新 `iotv9.kiosks.updated_at`
- 兩端完全對不上

**【疏漏 5】`device/{chip_id}/register` 和 `device/{chip_id}/auth` 的 handler 寫了但未訂閱**
- 代碼處理邏輯存在（行 1098–1117），但 MQTT_TOPICS 訂閱清單沒有這兩個主題
- 同樣，`device/{chip_id}/activity` 未訂閱但有 handler

**【疏漏 6】`CALLBACK_INTERNAL_KEY` 在 `.env.example` 缺失**
- config.py 讀 `CALLBACK_INTERNAL_KEY`，但 `.env.example` 只有 `MEMBER_INTERNAL_KEY`

---

### 🟠 邏輯疑問

**【疑問 1】Kiosk escrow 事件同步阻塞 MQTT event loop（最長 5 秒）**
- `on_message` 是同步函數，escrow 事件觸發同步 `requests.post` timeout=5
- 其他 handler（credit_out 等）正確用 `threading.Thread` 非同步，escrow 獨漏

**【疑問 2】`pulse_to_token` 當 `pulse_ratio` 用，但語意完全不同**
- `pulse_to_token` = 「1 脈衝扣 N 代幣」（代幣數量）
- M6_COMPLETION_NOTICE.md `pulse_ratio` = 「1 脈衝 = N 元」（法幣金額）
- 用代幣數量計算法幣收入，revenue_facts 金額必然錯誤

**【疑問 3】FastAPI 路由順序導致 `/by-node/{node_id}` 永遠不可達**
- `routers/device.py` 行 222 `/{chip_id}` 在行 255 `/by-node/{node_id}` 之前定義
- FastAPI 路由順序匹配，`/by-node/xxx` 會被 `/{chip_id}` 先攔截，`by-node` 被解析成 chip_id

**【疑問 4】`screen_mac` 欄位定義語意不明（設備 ID 格式 vs MAC 地址格式）**
- AI_CONTEXT.md 例子：`STB-T1BQTYBDUEGX`（帶橫線的設備 ID）
- routers/kiosk.py GET /node-id 說明：「全小寫無冒號的 MAC 地址」
- 兩種格式完全不相容

---

### ℹ️ 觀察

1. `mqtt/scripts/migrate_iot_to_v9.py` 硬編碼兩個 DB 密碼，已提交進版本庫
2. `device.py` 行 35 硬編碼 `INTERNAL_API_KEY = "<PLACEHOLDER>"`，key 變換後此端點成漏洞
3. `BROADCAST_ENABLED = True` 但函數說明「暫時禁用」，廣播目標 `wawv8.tg25.win` 可能已不存在
4. `kiosk_bridge.py` 與 `listener.py` 中 Kiosk 處理邏輯可能重疊，若同時運行有事件重複處理風險
5. `/api/kiosk/token` bridge 在 FastAPI async 環境使用同步 `requests`，阻塞 event loop
6. `update_device_heartbeat` 每次建立新 pymysql 連線而非用連接池，高頻場景有壓力

---

## 2. wawOwner (hSophie — Owner Portal)

### 文件結構概覽

- `_agent/IDENTITY.md`、`.kiro/steering/identity.md` — 身分宣告
- `_agent/DISPATCH_BOARD.md` — 任務派發板
- `KNOWLEDGE_MAP.md` — 知識地圖
- `.kiro/steering/known-bugs.md` — 已知問題（22 項，部分已修）
- `.kiro/steering/kiro-device-ops-memory.md` — 設備操作知識（317 行，核心參考）
- `wawv9/database/migrations/` — Laravel migrations

---

### 🔴 嚴重矛盾

**【矛盾 1】`UserManagementController::store()` 寫入 `sub_agent`，但放行清單只認 `staff`**
- PHPDoc 注解（行 70）寫：`role: 'staff' (hardcoded)`
- 實際代碼（行 116）寫：`'role' => 'sub_agent'`
- `EnsureIotAccess.php` 行 22：放行 `['admin', 'owner', 'staff']`，不含 `sub_agent`
- **影響**：透過 UI 建立的所有新員工帳號，登入後立即收到 403，功能完全癱瘓（生產 Bug）

**【矛盾 2】`kiro-device-ops-memory.md` 同一天寫下互相矛盾的架構原則**
- 行 147：「把 pulse_to_display/ticket_mode 等加在 V9 devices 表的方向是**錯的**」
- 行 159：「V9 連的就是 Infra DB（iotv9），migration **繼續跑就對了**」
- 兩段結論相反，架構決策未收斂就執行，留下混亂記錄

**【矛盾 3】`system_settings` 表存在但 Phase 2/3 從未實作**
- DISPATCH_BOARD.md：Phase 1 完成（建表），Phase 2 UI 和 Phase 3 API 均標「🔄 待實作」
- `GET/POST /api/v9/settings/device-session-timeout` 端點不存在
- 表孤立運作，設定功能形同虛設

---

### 🟡 設計疏漏

**【疏漏 1】`partner` 角色在代碼中完全未實作**
- 系統描述角色體系為 `owner/sub_agent/partner`
- EnsureIotAccess 放行清單、所有 Policy、路由保護均無 `partner`
- Alliance 端的 `partner` 用戶若嘗試登入 Owner 站，必然 403

**【疏漏 2】`node_id` 分發設計在 Owner 端缺失**
- 設備啟用（Setup）流程文件提到 `node_id` 分發
- 整個 `wawv9/app` 目錄未見 `node_id` 讀寫邏輯
- `devices` 表 Migration 未見 `node_id` 欄位

**【疏漏 3】`DeviceRegistrationController` 與 `DeviceController` 令牌生成邏輯重複且不一致（Known Bug A1，未修復）**
- 兩個 Controller 有各自的 `generateToken()`，權限規則不同
- 兩條路由都開放，依呼叫路徑不同行為不同

**【疏漏 4】設備參數 V2 Migration 002 未完整執行**
- rename/drop 完成，但四個新欄位（`ticket_mode`、`out_pulse_to_ticket`、`ticket_value`、`direct_prize_cost`）受 table lock 未寫入
- 代碼已按 V2 更新，DB 欄位缺失，存在 SQL Error 風險

---

### 🟠 邏輯疑問

**【疑問 1】`DeviceController::claim()` 使用 `owner_id !== 1` 魔術數字（Known Bug A2，未修復）**
- 以 ID=1 代表出廠預設 owner，若帳號 ID 不是 1 邏輯失效

**【疑問 2】脈衝參數命名跨層不一致**
- kiro-device-ops-memory.md 行 257 仍用舊名 `credit_amount`
- Migration 已改為 `pulse_to_display`
- 行 261 備忘「新參數 `ticket_per_score`、`credit_out_value`」但 Migration V2 實際用 `ticket_value`、`direct_prize_cost`
- 三套命名方案，文件沒有一份收斂

**【疑問 3】`MqttPulseDataHandler` 直接 `new` 繞過 DI（Known Bug C4，未修復）**
- `InternalPulseController.php` L87：`$handler = new MqttPulseDataHandler()`
- `PulseConverter` 依賴未注入，呼叫時拋出 `ArgumentCountError`

**【疑問 4】跨系統快取同步問題（E2）是架構設計缺陷**
- Owner 後台修改設備狀態，只清 Owner Redis 快取，不清 Infra API 快取
- 設備修改後 Infra 端仍讀舊快取，狀態不同步
- 目前狀態「調查中」，無修復計劃

---

### ℹ️ 觀察

1. `LineLoginController` 有 hardcoded `LINE_CLIENT_SECRET`，直接寫在 Controller 常量（L16），應移至 `.env`
2. `GenerateMockSnapshots.php` 測試 Command 仍存在於 `app/Console/Commands/`，Known-bugs #12 聲稱「已清理」矛盾
3. Known Bug A1、A2、C4 確認仍未修復（known-bugs.md 無「已修復」標示）
4. DISPATCH_BOARD `TASK_20260519_001` Phase 1 完成後 Phase 2/3 已停滯，但狀態仍標「🟡 執行中」

---

## 3. Member (hMina — Member System)

> ⚠️ 稽核子代理超時（600 秒 / 50 次 API 呼叫用盡），正在重新分派...

---

## 4. IOTwawS3 (hColi — Communication Card Firmware)

> ⏳ 稽核進行中...

---

## 5. IOTkiosk_v0 (hFio — Currency Card)

> ⏳ 稽核進行中...

---

## 6. iHub (hihub — Display Frontend)

> ⏳ 稽核進行中...

---

## 7. Alliance (hAlie — Alliance Portal)

> ⏳ 稽核進行中...

---

## 跨模組矛盾彙整（初步）

> 待各模組完成後填入完整版。初步發現：
> - tg25-infra 的 `INFRA_KEY` 未定義 → iHub/Kiosk 相關 API 全部 401（跨 infra↔ihub）
> - MQTT 新統一主題 `device/{chip_id}/data` 未訂閱 → 若 IOTwawS3 韌體已升級使用新格式，Infra 端永遠收不到（跨 infra↔iotwaws3）
> - `pulse_to_token` 語意在 Infra 和 wawOwner 兩端命名不一致，金額計算邏輯恐出錯（跨 infra↔owner）
> - wawOwner `UserManagementController` 寫 `sub_agent` 但 EnsureIotAccess 只放行 `staff`（owner 內部矛盾，同時影響 Alliance 角色體系）

---

*報告持續更新中，完成後通知 Joe。*
