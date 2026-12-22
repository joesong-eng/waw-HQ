# T-DISPATCH-1797667039212-amhy — HQ 裁決：auth_keys 補表與部署空窗

- 裁決者：HQ
- 日期：2026-12-19
- 依據：`PROJECT/Infra/docs/T-DISPATCH-1797666943128-f8zf_WAW017_DEPLOY_HEAD_AND_RESTART_WINDOW_VERIFY.md`（Ina 唯讀查證報告）
- 本單性質：**純裁決，未改任何代碼、未連線任何主機、未動任何資料庫**。所有結論來自本機讀取 Infra / Member 工作區的代碼與文件。

---

## 摘要

| 項目 | 裁決 | 執行狀態 |
|---|---|---|
| 1. `iotv9.auth_keys` 補表 | **補表，不改走環境變數**；表結構以既有遷移腳本為準，**不以 README 第 377–405 行為準** | 方向已定；執行前需 Joe 確認（見第 4 節） |
| 2. 部署零空窗（先起新行程、ready 後切流） | **現階段不做**；改做「重啟後就緒檢查」與「Member 冪等 GET 重試」兩項輕量措施 | 兩項措施需 Joe 點頭後另派工 |

---

## 1. auth_keys 補表

### 1.1 查到的事實

1. **缺表會讓所有帶 `X-API-Key` 的端點回 500，不是 401。** `middleware/auth.py` 的 `verify_api_key`、`verify_device_api_key`、`verify_admin_api_key` 都呼叫 `services/database.py` 的 `validate_api_key()`，該函式直接查 `auth_keys`。表不存在時 MySQL 拋 1146，沒有任何捕捉，所以變成 500。
2. **受影響的不只是測試請求。** Member 的 `PROJECT/Member/app/Http/Controllers/Api/DeviceController.php` 第 67 行會呼叫 `/api/device/by-node/{nodeId}`，該端點在 `routers/device.py` 第 349 行用 `verify_api_key` 驗證，正式環境上這條路現在是 500。這條路徑目前是否在玩家流程中使用：待查證（Mina）。
3. **Member 其他呼叫不受影響。** `/api/device/{chip_id}`、`trigger-pulse`、`internal.py`、`kiosk.py` 多數端點用的是 `verify_internal_key` / `verify_infra_key`，這兩個比對的是環境變數，與 `auth_keys` 無關。
4. **表曾經存在於另一個資料庫。** `PROJECT/Infra/db/migrations/consolidation/EXECUTION_PLAN.md` 記載 `iot_db.auth_keys` 有 2 筆記錄，並規劃在 2026-02-25 整併到 `iotv9`（腳本 `consolidation/scripts/01_migrate_credit_api_tables.sql`）。現在 `iotv9` 沒有這張表，原因待查證：可能是整併沒有執行，也可能是後來被移除。
5. **表結構有三種說法，彼此不一致。**

   | 來源 | `status` 值 | `key_type` 值 | 必填欄位 |
   |---|---|---|---|
  | 代碼（`database.py` 第 97–129 行，查詢條件） | `used` | `external_api`、`device`、`admin` | — |
   | 整併腳本 `01_migrate_credit_api_tables.sql` | `unused` / `used` / `revoked` | `internal` / `external_api` | `key_code` |
   | `api/credit-relay/README.md` 第 380–388 行 | `active` / `inactive` / `revoked` | `internal` / `external_api` | `key_name` |

   **如果照 README 建表，所有金鑰都會驗證失敗**：代碼只認 `status = 'used'`，README 的 `status` 根本沒有 `used` 這個值。Ina 報告第 6 節第 2 點建議以 README 為準，這一點不採用。

### 1.2 裁決

**補表，不改走環境變數。** 理由：

- 設計意圖明確。`.env.example` 第 4 行寫明「API 認證（向後相容，實際驗證從 auth_keys 表）」，代碼也照此實作。
- 改走環境變數的工程量遠大於補表。約 20 個端點使用 `verify_api_key` 系列，而且 `external_api_logs.auth_key_id`、`command_batches.auth_key_id` 兩個外部鍵都指向 `auth_keys(id)`。改驗證來源等於重做這整條認證與日誌鏈。
- 補表是純新增（`CREATE TABLE IF NOT EXISTS`），不需要重啟服務，沒有停機空窗；回復方式是刪掉這張新建的表。

**表結構以整併腳本 `01_migrate_credit_api_tables.sql` 為基準**，因為它的 `status`（`used`）與代碼一致。README 第 377–388 行與實際不符，一併修正。

**金鑰回填**：建表後必須至少回填 Member 現用的 `services.infra.api_key`，否則 by-node 會從 500 變成 401，問題沒有解決。回填只需要 SHA256 雜湊值，原始金鑰不離開所在主機。

### 1.3 附帶發現（不在本次裁決範圍，僅記錄）

- **`device` / `admin` 金鑰類型實際上無法區分。** 整併腳本的 `key_type` 列只有 `internal` / `external_api`，代碼卻查詢 `key_type IN ('external_api','device')` 與 `IN ('external_api','admin')`。MySQL 對 ENUM 欄位比對不在列舉內的值是報錯還是只給警告：待查證。若只是警告，則任何 `external_api` 金鑰都能通過管理員端點（`device_registration.py` 第 165 行）。這是既有設計問題，建議另開單處理。
- **`EXECUTION_PLAN.md` 內含明文資料庫 root 密碼**（第 101、110、117、132 行），該檔案已進版控。這與提交 `ff13722`「把明文憑證移到環境變數」的目標不符。密碼是否仍然有效：待查證。
- **倉庫內的 `credit-api.service` 與實際部署不符。** 倉庫版本寫 `WorkingDirectory=/opt/credit-api`、`--host 0.0.0.0`，但 Ina 報告的日誌顯示實際從 `/home/ubuntu/tg25-infra/api/credit-relay` 以 `127.0.0.1:8084` 執行。實際 unit 檔內容待查證。

---

## 2. 部署空窗

### 2.1 查到的事實

依 Ina 報告第 3 節的日誌，13 秒空窗由三段組成：

| 區間 | 長度 | 內容 |
|---|------|---|
| 06:59:09 → 06:59:10 | 約 1 秒 | 舊行程關閉（MQTT、Redis、Callback 依序斷開） |
| 06:59:10 → 06:59:15 | 約 5 秒 | 行程已結束，systemd 到 06:59:15 才記為 Deactivated。原因待查證 |
| 06:59:15 → 06:59:22 | 約 7 秒 | 新行程啟動（其中約 6 秒是 Python 載入模組），06:59:22 開始監聽 |

- `dev_tools/waw_ops.sh` 的 `deploy` 做法是 `git pull --ff-only` 後直接 `systemctl restart`。
- `waw_ops.sh` 的健康檢查（第 395 行）只看 `systemctl is-active`。服務是 `Type=simple`，一啟動就算 active，所以重啟後約 7 秒內連接埠尚未監聽，健康檢查仍會回報正常。
- `PROJECT/Infra/deploy/SOP.md` 第 12 行要求重啟 `credit-api`、`mqtt-listener`、`line-service` 三個服務。

### 2.2 裁決

**現階段不做「先起新行程、ready 後切流」。** 理由：

- credit-api 本身持有 MQTT 持久連線並訂閱 `iot/response/#`，也自己跑回調服務（Ina 報告日誌第 83–91 行）。新舊兩個行程同時在線時，兩邊都會收到同一批回應，有重複處理的風險。這表示「零空窗」不是改一行部署腳本就能達成，需要先把 MQTT 訂閱與回調服務從 API 行程拆出去，屬於架構變更。
- 目前是開發測試階段，沒有真實市場客戶，13 秒空窗的實際損害是部署當下幾筆請求失敗。

**改做兩項輕量措施**（需 Joe 點頭後派工）：

1. **重啟後就緒檢查**：部署流程在 `systemctl restart` 之後，輪詢到 8084 真正開始監聽並回應，才算部署成功，並記錄本次空窗秒數。對象是 `waw_ops.sh` 的健康檢查，屬全體 Agent 共用工具。
2. **Member 對 Infra 的冪等 GET 加上短重試**：連線被拒或 502 時重試 2–3 次（間隔 2–4 秒）。13 秒空窗內失敗的請求多數可由此吸收，只限 GET，不套用到寫入類請求。

另外兩個可順便釐清的點，併入 Infra 的查證：06:59:10 → 06:59:15 這 5 秒的成因，以及實際 unit 檔與倉庫版本為何不同。

---

## 3. 已交辦

**DISPATCH: infra**（唯讀查證與草稿，不執行、不部署）：

1. 在 infra 主機上唯讀確認：`iotv9` 是否有 `auth_keys`、`external_api_logs`、`command_batches` 三張表；`iot_db` 是否還在、其 `auth_keys` 有幾筆（只回報筆數，不輸出任何雜湊或金鑰）。
2. 唯讀取得實際的 `systemctl cat credit-api.service`，說明 06:59:10 → 06:59:15 這 5 秒的成因。
3. 依第 1.2 節起草遷移檔 `PROJECT/Infra/db/migrations/20261219_create_auth_keys.sql`，並修正 `api/credit-relay/README.md` 第 377–388 行。**只寫檔與本機 commit，不 push、不執行 SQL。**
4. 回報到 `PROJECT/Infra/docs/`，由 HQ 審過 SQL 後再送 Joe 確認是否執行。

---

## 4. 需 Joe 拍板

1. **補表是否執行。** HQ 建議執行。方向已定，但這是正式資料庫的新增表，而且無法排除這張表是刻意被移除的，所以等 Ina 的唯讀查證與 SQL 草稿回來、Joe 確認後才動手。
2. **金鑰回填範圍。** 是否只回填 Member 現用那一把？`POST /api/credit`、OTA、reset、設備註冊這些同樣使用 `X-API-Key` 的端點，現在是否還有其他呼叫方？若沒有，未回填的金鑰會得到 401，屬正常拒絕。
3. **是否採用第 2.2 節兩項輕量措施。** HQ 建議都做：`waw_ops.sh` 就緒檢查，以及 Member 冪等 GET 重試（派 mina）。
4. **`EXECUTION_PLAN.md` 內的明文 root 密碼如何處理。** 建議輪換該密碼，並把檔案內的密碼改為佔位符。版控歷史中的密碼是否要清除，一併決定。
5. **`device` / `admin` 金鑰類型無法區分的問題是否另開單。** HQ 建議開單，等 Ina 確認 MySQL 的實際行為後再定做法。
