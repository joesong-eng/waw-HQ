# WaW 即時戰況動態看板 (WAR ROOM SSOT)
> 本檔案是跨 Thread 的即時作戰真相源；新 Session 必讀。
> 最後更新：2026-11-29 — Joe 已重申：bessie202 是開發環境；`iot.tg25.win`／yd174 是 Owner 在開發階段唯一具備 DB、MQTT、Laravel vendor 與完整依賴的整合／執行期測試場。

## P0：Owner H-02 自然月 entitlement 上線閉環

### Joe 已定決策
- 服務週期、收費週期、結帳週期均為自然月；當月權益唯一判準是 `billing_month=YYYY-MM AND status='active'`。
- M6／M4／M7／M8 依當月 entitlement 解鎖；`expires_at`、舊 `subscription_status` 與 `outstanding_*` 不得作授權依據。
- M1／M2／M3／M5／M9／M10、採集、MQTT、資料庫寫入不受訂閱或欠款 gate 阻斷。
- 欠款制度全面移除：累加、催收、扣款、gate／display、排程、欄位、表及歷史欠款資料均不保留。
- 舊 51 筆 subscription 與既有欠款均為開發測試資料：直接刪除；不追付款、不映射、不猜月份、不回填為 entitlement。

### 強制推進流程
1. Sophie 在 `PROJECT/Owner` 完成並實跑必要修改，commit 後交卷。
2. vHQ 立即審查、push 並標準部署至 yd174；不得用靜態檢查或額外紙面 Gate 延後。
3. Sophie 在 yd174 執行 Laravel、HTTP 與實際流程測試；包含自然月權益、欠款移除、舊資料清除、C-01／C-02／C-03 回歸。
4. 失敗即收集原始證據、由 Sophie 修正、vHQ 重新部署並重測；不能以 bessie202 缺 PHP／DB／MQTT／vendor、靜態檢查或等待隔離環境停住。
5. migration／DDL、測試資料清除、排程調整及部署若已在有效工單範圍內，直接執行並記錄命令、影響、結果、部署 SHA 與回復方式；記錄不是阻擋 Gate。

### 當前工程狀態
- **H-02 自然月訂閱制與欠款清除：✅ 雙重獨立驗收合格通過並正式結案 (Closed)**。
  - **Audit 審核方最終會總結論 (2026-11-18)**：
    1. 雙輪實機複驗證實：欠款全面移除、自然月 entitlement、無權益精準攔截、底層不停流、有權益全解鎖皆落實無誤。
    2. P1-01 缺陷（M7 結算 500）已由 commit `8344e38` 修復並驗收通過。
    3. P2（`revenue/audit/{id}` 營收審計歸屬 M6 查閱權限）判定符合政策，列入藍圖標註備查，非阻塞項。
    4. 審核方正式出具結論：H-02 正式結案條件完備（文件 `20261118_155944_AUDIT_TO_VHQ_H02_FINAL.md`）。
  - **最新 P1 修復與 Audit 獨立複驗合格 (2026-11-18)**：
    1. Sophie 提交修復 commit `8344e38`（`SettlementService` 引入 `User` model），vHQ 審查推送並部署 yd174。
    2. Audit（上帝視角審核方）於 23:56 完成 yd174 獨立實機全流程複測：
       - `GET /api/v9/settlements`：無權益 403 攔截正常，建當月 entitlement 後響應 200 OK，500 徹底消失。
       - 四大付費服務 API（settlements、proposals、agreements、history）及對應頁面全數 200 OK。
       - 底層數據流（devices、realtime/devices、device-types 等）全數 200 OK。
       - 測試用暫時 entitlement 已刪除，`subscriptions` 維持 0 筆乾淨狀態。
    3. Audit 正式回報：P1 缺陷清除，疑慮結案，H-02 具備正式結案條件（報告 `20261118_155735_AUDIT_H02_P1_FIX_VERIFY.md`）。
  - **部署 Commit**：`154f32aa348b65f8f714e3b9288219331a955d67` (`fix(owner): safely remove arrears schema`)。
  - **生產 yd174 驗證鐵證**：
    1. Migration 1 (`add_billing_month_to_subscriptions`) 與 Migration 2 (`remove_arrears_artifacts`) 成功執行完畢。
    2. 舊 51 筆開發 subscription 已清空；新制 `billing_month` 欄位與 `subscriptions_target_month_unique` 唯一索引生效。
    3. 欠款欄位（`users.outstanding_amount`、`billing_requests.outstanding_deducted`、`settlements.outstanding_deducted`）與兩表（`debt_collection_logs`、`billing_cycles`）已全數 DROP。
    4. yd174 crontab 每日欠款排程 `arrears:accumulate` 已停用。
    5. 執行期業務驗證：未訂閱帳號存取 M4/M6/M7/M8 自動 302 重導向；核准後產生 `billing_month=2026-11` 且 `status=active` 之權益；重複審核維持 1 筆（冪等 No-Op）；M1/M2/M3/M5/M9/M10 底層數據寫入與實時讀取不受影響（200 OK）。
    6. 回歸驗收：C-01 參數範本正常、C-02 管理員進 billing approval (200) / 業主被拒 (403)、C-03 `/debug-host` 404 全數通過。
  - **HQ 驗收報告**：`.taskflow/hq/outbox/20261117_214703_HQ_ACCEPTANCE_SOPHIE_H02_YD174_CLOSEOUT_20261118.md`。


## 七大 Pillar 審核後 6 大 P1 推進閉環進度 (2026-11-26 21:45)
- **整體戰果**：🎉 **6 大 P1 已 100% 全面攻克並全數上線結案（6/6 Closed）**。
  1. 🔴 **SG2-P1-01（SignalHub 跨租戶越權）**：✅ **已修復並部署 (Closed, Commit `c9c914e`)**
     - API 10 處與 Web 3 處全改用 `findOwnedProfile()` 隔離查詢，全站 500 語法錯誤已徹底清除，站點 200 OK。
  2. 🔴 **H-P1-1（Alliance 韌體分發匿名下載）**：✅ **已修復並部署 (Closed, Commit `3f195d4`)**
     - 路由納入 `auth` middleware，實作 90 天安全審計日誌，公網匿名訪問 302 攔截，合法燒錄 session 正常。
  3. 🟠 **IF-P1-1（Infra 151 萬筆金流資料庫備份）**：✅ **已修復、實測並上線 (Closed, Commit `1263b85`)**
     - 腳本改採 `iotv9` 安全憑證備份，生產實測 151 萬筆事實 2 分 15 秒壓縮出 43M 完整檔（`gzip -t` 通過），crontab 每日 02:00 自動執行生效。
  4. 🟠 **SG-P1-01（SignalHub APP_DEBUG=true）**：✅ **已修復並部署 (Closed, 2026-11-26 18:07)**
     - yd174 生產環境關閉除錯模式，防範資訊外洩。
  5. 🟡 **H-P1-2（Fio/Coli OTA 自動回滾防變磚）**：✅ **雙韌體全面修復完成 (Closed)**
     - **Fio（兌幣卡，Commit `6b12139`）**：導入 ESP-IDF A/B 自動回滾，於 WiFi + MQTT + 診斷全通過後標記 VALID 取消回滾。
     - **Coli（採集卡，Commit `fd32d54`）**：封裝 `ota_service_mark_valid()`，於連線自檢通過後取消回滾，崩潰自動退回上一版。
  6. 🟡 **IF-P1-2（Infra 日報固化排程停擺修復）**：✅ **排程已恢復、中斷 16 天補跑完畢並定案 (Closed, Commit `a50a6cc`)**
     - 查明停擺根因並對齊 Owner M7 營業事實規則，修復 T+1 跨時區日報產生器。
     - 生產端完整補跑 2026-11-10 至 2026-11-25 營收事實入庫鎖定，crontab 每日 00:15 自動執行（`flock` 防重入）正式生效。
  2. IF-P2-03 欠款死任務：配合無欠款新制，自 crontab 清理。
  3. HQ 審查報告：`.taskflow/hq/outbox/20261126_183000_HQ_REVIEW_AUDIT_INFRA.md`。

## Infra 安全強化與異地備份閉環 (2026-11-30)
- **Infra 明文金鑰收斂（Infra P2-1）**：✅ **已部署上線並驗收結案 (Closed, Commit `ff13722`)**
  - 全專案 29 檔硬編碼 DB / MQTT / API Key 全數抽離至 `.env`（`.env.example` 範本建立），業務代碼敏感明文 grep 歸零；11/11 單元測試通過。
  - `infra` 主機 `.env`（權限 `600`）就緒，已部署並重啟 `mqtt-listener` / `credit-api`，四大服務全數 `active`。
- **Infra 3306 白名單收斂（Infra P2-2）**：✅ **已於 `infra` UFW 移除兩個 Hinet 動態 IP（`111.252.69.151`、`61.223.57.239`）與 `bessie202`（`129.146.152.202`）**。
- **Infra `arrears` 死排程（Infra P2-3）**：✅ **實測確認已由 Ina 於 11-26 清除，無殘留**。
- **Infra 異地備份（D1）**：✅ **已配置 Google Drive (`rclone` + `crontab` 每日 02:00 UTC)，實測 43M 備份 2 分 52 秒上傳完成**。

## Coli (IOTwawS3) v2.0.5 韌體發佈與 SHA256 對齊 (2026-11-30)
- **狀態**：✅ **已發佈並驗收結案 (Closed, Commit `e5267c7`)**
  - `hware.tg25.win/api/version.json` 已升級至 `2.0.5` 並補齊 `sha256` / `merged_sha256`。
  - Alliance (`yd16`) 實測下載 `firmware-v2.0.5.bin` 與 `firmware-v2.0.5-merged.bin` 皆為 `HTTP/2 200`，遠端檔案 SHA256 100% 吻合。

## SignalHub 安全強化與訂閱門禁開啟 (2026-11-30)
- **整體狀態**：✅ **SG2-P2-02 / SG2-P2-04 與 D-1 / D-2 全數驗收上線並結案 (Closed, Commit `76283b9`)**
  1. **SG2-P2-02（同步回執 HMAC 驗簽）**：`SignalWebhookDelivery::markAsSuccess()` 驗簽失敗強制 `actualPoints=null` 並記錄告警。
  2. **SG2-P2-04（硬編碼金鑰收斂）**：`LINE_CLIENT_ID`、`WAW_INTERNAL_MASTER_KEY`、`INFRA_INTERNAL_KEY` 全收斂至 `config/services.php` + `.env`；`VerifyInternalKey` 改為 `fail-closed`（未設密鑰回 500、錯 key 回 401）。
  3. **D-1（藍圖對齊固定 3 秒）**：Shannie 已更新藍圖 `signal-2-1` 為固定 `0/3/6s` 並於外網生效。
  4. **D-2（訂閱門禁 `SUBSCRIPTION_ENFORCE=true` 開啟）**：`Subscription` 模型對齊 H-02 自然月制（`billing_month=YYYY-MM AND status=active`），`yd174` `.env` 已開啟 `SUBSCRIPTION_ENFORCE=true`。
  5. **yd174 生產實測鐵證**：無 key 打 `/api/internal/signal/event` 回 401、帶正確 key 回 422；`EnsureSubscriptionActive` 對無訂閱帳號寫入回傳 403 攔截。

## P1 進行中：SignalHub 獨立審核與推進 (2026-11-26)

## Taskflow 基礎設施：vHQ / vNana 自動喚醒停用 (2026-11-27)
- **vNana 實施結案 (✅ Closed, 2026-11-29 vHQ 驗收)**：
  - **背景**：Joe 於 2026-11-27 裁定 vHQ / vNana 移植 WorkBuddy，停用 Redis 自動喚醒機制，改由 Mac 端 mHQ / mNana 主導派工。
  - **核心變更**：
    1. `taskflow_redis_receiver.py` 新增常數 `DISABLED_AGENTS = {"hq", "nana"}`
    2. `wake_agent()` 函數在 `get_session_uuid()` 之前加入攔截邏輯
    3. 完整備份已保存（`.bak-20261127_disable`）
  - **驗收鐵證**：
    1. 代碼變更已就位（L27 常數定義、L206-208 攔截邏輯）
    2. Service 健康運行（active + enabled，PID 2165204 自 2026-11-27 10:11 運行至今）
    3. 真實攔截記錄已出現：log 顯示 `⏸️ Agent [hq] 已停用自動喚醒` (2026-11-27 10:12:22)
    4. 其他 10 位工程 Agent 自動喚醒機制完全不受影響
  - **效果**：inbox/outbox 檔案信箱完整保留，工單仍可正常接收，但不會觸發 Redis 事件自動喚醒 vHQ/vNana Session
  - **vNana 回報**：`.taskflow/nana/outbox/20261127_101222_REPORT_TASK_20261127_VNANA_DISABLE_AUTOWAKES.md`
  - **工單歸檔**：已完成（2026-11-29 vHQ 驗收通過並歸檔至 `.taskflow/archive/nana/202611/`）
- **深度審核回報 (Audit/Shannie)**：完成 69 條需求 × 全代碼（5,199 行）深度對照（`REPORT_SIGNALHUB_DEEP_20261126.md`）。
  - 🔴 P0：0 項。
  - 🟡 P1：**2 項**（SG2-P1-01 新增：`renameProfile` 缺失 owner 隔離可跨租戶改名機台；SG-P1-01 沿用：生產 `APP_DEBUG=true`）。
  - 🟢 P2：8 項（訂閱開關未開、同步回執未驗簽、測試端點未登入 500、前端 Math.random、裸 findOrFail 排查等）。
  - 核心業務覆蓋：52 項完全符合、8 項實作微差、9 項藍圖文件矛盾。
- **vHQ 審查審定**：
  1. SG2-P1-01 越權屬實：`SignalHubController.php:177` 誤用裸 `findOrFail`，需全面修正為 `findOwnedProfile`。
  2. SG-P1-01 組態屬實：需關閉生產 `APP_DEBUG`。
  3. HQ 深度審查報告：`.taskflow/hq/outbox/20261126_173000_HQ_REVIEW_AUDIT_SIGNALHUB_DEEP.md`。
- **審核回報 (Audit/Shannie)**：出具 `REPORT_SIGNALHUB_20261126.md`。P0 0項、P1 1項 (`APP_DEBUG=true`)、P2 5項。核心業務功能（HMAC-SHA256 簽署/驗簽、Callback 冪等、端子映射 CRUD、Tracker 狀態機）全數實測合格。
- **vHQ 審查審定**：
  1. SG-P1-01：yd174 生產環境需關閉 `APP_DEBUG` 並清理 config 快取。
  2. SG-P2-01：本地超前 4 commits（含資安弱配置清除），待 push + 部署。
  3. SG-P2-02~05：重試秒數文案對齊與 `/test` 孤立路由清理。
  4. HQ 審查報告：`.taskflow/hq/outbox/20261126_151000_HQ_REVIEW_AUDIT_SIGNALHUB.md`。

## P0 續推：S-01 / M-01

- **Joe 2026-11-18 裁定**：選擇方案 B，直接完成 S-01 敏感 Git 物件清除與 M-01 `revenue_facts.created_at` 修復發布，完成後再請 Shannie 進行整站獨立複審。
- **S-01：✅ 驗收合格並結案**。vNana 已在 yd174 建立 root-only `.git` 備份 `/root/git_backups/iot_git_pre_s01_purge_20261118_171354.tar.gz`（0600 root:root；SHA256 `4e690ac6bea11bfb52d9f398ed74e1d049e1d4670ccf750499757100d2c31c92`），完成 `reflog expire` / `prune`。HQ 獨立複核四個目標 OID 均不可解析、`git fsck --unreachable` 無命中、repo 工作樹乾淨。備份仍含敏感歷史，僅 root 可讀，後續銷毀需另案記錄。HQ 報告：`.taskflow/hq/outbox/20261118_091511_HQ_ACCEPTANCE_S01_YD174_GIT_PURGE_20261118.md`。
- **M-01：✅ 驗收合格並結案**。最小 commit `80b0c6c` 已同步 infra；HQ 以既有受控 DB 連線設定完成 dry-run、156 批分批回填與 DDL。實際回填 1,518,589 筆，最終 `revenue_facts.created_at IS NULL = 0`；欄位已為 `TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP`。`mqtt-listener` 已重啟且 active，重啟後新資料列的 `created_at` 均非 NULL。既有遠端未提交檔案完整保留未動；`waw deploy infra` 根目錄 requirements 假設為後續運維修正項，不阻礙本輪 M-01 閉環。HQ 報告：`.taskflow/hq/outbox/20261118_121401_HQ_ACCEPTANCE_M01_INFRA_RUNTIME_20261118.md`。
- **Infra 編輯／部署閉環（2026-11-18）**：Mac 的 SFTP profile `uploadOnSave=true` 已退役；唯一流程是 bessie202 編輯／commit → vHQ push GitHub `main` → `~/WaW/waw deploy infra`。Ina 已以 backup branch/tag 保全原分叉歷史，將 bessie202 `PROJECT/Infra` 整併為以 M-01 正式 `80b0c6c` 為基線的 canonical `main`，並加入 listener 專屬 `mqtt/requirements.txt`。vHQ 已審查並推送 `a70b39c`；部署器修正 `c034b90` 依 manifest 做 `git pull --ff-only`、`venv/bin/pip install -r mqtt/requirements.txt`、重啟 `mqtt-listener`。infra runtime 已實跑至 `a70b39c`，依賴 `pip check` 正常、`mqtt-listener` active；`waw-reverb` 仍 active，TCP 8002 無 listener。SSH alias 已核實為 `141.148.165.50:39022`。遠端既存未納管檔案完整保留未動。
- **bessie202 非測試機鐵律（Joe，2026-11-18）**：bessie202 與已退役 Mac 僅作編輯、Git、靜態檢查與審查；不得在其上執行 DB／MQTT／Redis client、查詢、訂閱、port probe、SSH tunnel 或任何連線測試，亦不得自行聲稱「不得已」而建立例外。`waw deploy` 可從 bessie202 發起受版控的 SSH 部署傳輸，但所有 DB／MQTT／Redis 驗證必須在目標主機內執行並記錄：Owner 至 yd174，Infra 至 `141.148.165.50`。
- **全體 8 大專案部署拓撲常識（Joe，2026-11-18）**：
  1. **6 大雲端伺服器專案（流程與 Infra 完全一致）**：
     - **Sophie (Owner)**：bessie202 `PROJECT/Owner` → commit → vHQ push GitHub → `waw deploy owner` 至 `yd174` (`iot.tg25.win`)
     - **Mina (Member)**：bessie202 `PROJECT/Member` → commit → vHQ push GitHub → `waw deploy member` 至 `yd177` (`win.tg25.win`)
     - **Ina (Infra)**：bessie202 `PROJECT/Infra` → commit → vHQ push GitHub → `waw deploy infra` 至 `infra` (`141.148.165.50`)
     - **Allie (Alliance)**：bessie202 `PROJECT/Alliance` → commit → vHQ push GitHub → `waw deploy allie` 至 `yd16` (`ali.tg25.win`)
     - **Hubie (iHub)**：bessie202 `PROJECT/iHub` → commit → vHQ push GitHub → `waw deploy hubie` 至 `yd177` (`ihub.tg25.win`)
     - **Sidney (SignalHub)**：bessie202 `PROJECT/SignalHub` → commit → vHQ push GitHub → `waw deploy signalhub` 至 `yd174` (`signal.tg25.win`)
     - **共通鐵律**：全部在 bessie202 編輯與 commit → vHQ push 到 GitHub → 目標 VPS `git pull` 拉取並執行編譯／服務重啟 → 依賴與執行期驗證 100% 在目標 VPS 上做，bessie202 絕不連線測試。
  2. **2 大硬體韌體專案（推到 GitHub 後不同於 VPS）**：
     - **Fio (IOTkiosk_v0 兌幣卡)**：bessie202 `PROJECT/IOTkiosk_v0` 編輯與 commit → vHQ push GitHub → 無遠端 VPS，改走本地硬體燒錄／OTA 固件發布。
     - **Coli (IOTwawS3 採集卡)**：bessie202 `PROJECT/IOTwawS3` 編輯與 commit → vHQ push GitHub → 無遠端 VPS，改走本地硬體燒錄／OTA 固件發布。


## 全局前端規範：Padding 扁平化設計準則（2026-11-20）

## Member 需求協調派工（2026-11-20）

### 背景
audit 回報 Member 需求共識 v2 有 6 項待確認事項（Q1～Q6），需跨 Agent 協調答覆。

### 派工執行
- **Coli（採集卡韌體）**：Q1 離線緩存補傳機制 + Q2 按鍵燈 GPIO 讀取
  - 工單：`.taskflow/coli/inbox/20261120_111230_TASK_MEMBER_HW_Q1Q2.md`
  - 截止：2026-11-21
  - 風險：Q2 若答覆「讀不到」，閒置判定需重新設計

- **Sophie（Owner 後台）**：Q6 計價比例可調性 + Q2 補充計數器語義
  - 工單：`.taskflow/sophie/inbox/20261120_111300_TASK_MEMBER_Q6_PRICING.md`
  - 截止：2026-11-21
  - 影響：Member 點數換算與 Owner 對帳基準

- **Mina（Member 前端）**：Q4 閒置警告文案 + 退分通知 UI
  - 工單：`.taskflow/mina/inbox/20261120_111330_TASK_MEMBER_Q4_NOTIFICATION.md`
  - 截止：2026-11-21
  - 影響：玩家體驗與爭議處理

### 待 Joe 裁定
- **Q3**：閒置 timeout 預設值與可調範圍（30秒/60秒？全系統固定/可調？）
- **Q5**：商城兌換規則（禮物清單、點數面額、庫存處理）

### 後續流程
1. 2026-11-21 收集 Coli/Sophie/Mina 答覆
2. HQ 審查驗收並彙總
3. 回覆 audit，更新「需求基準 v2」
4. audit 進入 yd177 production 代碼匹配審核


### Joe 裁決
- **納入全局**：audit 提出的 Padding 扁平化規範已整合進 `GLOBAL_UI_UX_RULES.md` v2.0.0
- **推行策略**：新頁面強制執行，既有頁面分階段改造
- **規範歸屬**：併入現有全局 UI/UX 規範（全站通用）

### 核心規範（規則 7）
1. **嵌套上限**：有水平 padding 的容器最多 2 層
2. **視覺分隔**：子區塊用 border/間距，不套 bg+padding 框
3. **文字寬度下限**：手機端（375px）≥240px（64%）
4. **標準值**：最外層 `px-3`，card `px-3 py-3`

### 既有頁面改造優先級
- **P0 立即改造**：win.tg25.win (Mina)、iot.tg25.win (Sophie) 高頻頁面
- **P1 次階段**：ali.tg25.win (Allie)、signal.tg25.win (Sidney)
- **P2 後續**：ihub.tg25.win (Hubie)、9router (audit 已完成示範)

### 示範案例
- **站點**：9router.tg25.win/hq/blueprint/（audit 已改造）
- **效果**：手機端可用文字寬度 170px → 280px (+65%)
- **技法**：收緊 padding、框改分隔線、砍嵌套層數

### 執行記錄
- **Commit**: `6211d06` (2026-11-20)
- **變更**: `GLOBAL_UI_UX_RULES.md` +95 lines (v1.0.0 → v2.0.0)
- **適用範圍**: 全站前端 (Mina/Sophie/Allie/Hubie/Sidney/audit)
- **來源**: audit 通報 `20261119_173715_通報_移動端Padding扁平化全局規範_20261120.md`

## 藍圖符合度審核與後續處置 (Shannie 2026-11-19 通報)
- **整體審核結果**：🟡 部分符合。訂閱新制（iot-4-1）程式碼與 DB 雙層符合；M-1（四層改三層）與 M-2（固化固定分潤）已由 Joe 裁定完畢。
- **具體落差與 HQ 處置**：
  1. **H-1（即時戰情 /realtime 納入當月訂閱鎖）：✅ 驗收合格並結案**。
     - Sophie 提交修復 commit `6edcce0`，vHQ 審查通過並推送到 GitHub，執行 `waw deploy owner` 部署至 yd174。
     - 生產 yd174 實測鐵證：
       * 未訂閱用戶請求 `GET /realtime` → 302 導向 `/billing/renewals`。
       * 未訂閱用戶請求 `GET /api/v9/realtime/devices/summary` → 403 Forbidden 攔截（附續費導購訊息）。
       * 具備當月 active entitlement 用戶請求兩者皆回傳 200 OK。
       * 現場清理乾淨，`subscriptions` 維持 0 筆。
  2. **M-3（結算狀態機與結構化調節金額）：✅ 驗收合格並結案 (Closed)**。
     - Sophie 提交 commit `23ab349`，vHQ 審查通過並推送到 GitHub，執行 `waw deploy owner` 部署至 yd174。
     - 生產 yd174 Migration `2026_11_19_000001_add_adjustment_amount_to_settlements_table` 執行成功。
     - 生產實測鐵證：
       * `settlements` 表新增 `adjustment_amount` DECIMAL(10,2) 結構化欄位已就緒。
       * `resolveDispute` 附加調節金額（+150.00 元）成功解決爭議，狀態流轉至 `confirmed`（雙方簽署確認態），審計日誌完整記錄。
       * 前端詳情頁與 API 支援正負調節金額結構化展示。
       * 測試資料全量清理乾淨。

## P0 最終總結：Phase 0/1 零缺陷整站驗收提請 Shannie

- **四大阻斷項全數閉環 (100% 生產實測通過)**：
  1. **H-02（自然月訂閱制與欠款根除）**：✅ 部署 commit `154f32a`，舊 51 筆清除，欠款欄位與表全 DROP，排程停用，當月 entitlement 生效。
  2. **S-01（yd174 敏感 Git 物件抹除）**：✅ prune/expire 完成，fsck clean，root 備份已封存。
  3. **M-01（Infra 151 萬筆時間戳與部署閉環）**：✅ 156 批回填完成（NULL=0），DDL 生效，`mqtt-listener` active，部署管線 commit `a70b39c` 同步。
  4. **M-05（SEO、Sitemap、Robots 與對外用語）**：✅ 部署 commit `ffd3a53`，`/login` 與 `/register` 具備完整 description/canonical/OG/noindex，`/robots.txt` 宣告 sitemap，`/sitemap.xml` 200 OK，工程用語清除。
- **最新行動 (2026-11-18)**：
  - 已正式產出完整證據包，派發工單至 `.taskflow/shannie/inbox/20261118_142730_FIFTH_WHOLE_SITE_INDEPENDENT_AUDIT_20261118.md`。
  - 提請 Shannie 進行第五次整站唯讀獨立複審簽署。

## P0 收尾：M-05 SEO／對外用語

- **M-05：✅ 驗收合格並結案**。Sophie 提交 commit `ffd3a53`，vHQ 審查通過並推送到 GitHub `main`，已執行 `waw deploy owner` 部署至 yd174。
- **生產外網實測鐵證**：
  1. `https://iot.tg25.win/login`：已具備正確 `<title>`、`<meta name="description">`、`<meta name="robots" content="noindex, nofollow">`、`<link rel="canonical" href="https://iot.tg25.win/login">`、完整 Open Graph 標籤。工程用語「WAW CORE OWNER」「Operational Security Control Portal」已全數清除。
  2. `https://iot.tg25.win/register`：具備對應 SEO 標籤與 canonical `https://iot.tg25.win/register`，「申請維運訪問許可」「Operator Name」已清除。
  3. `https://iot.tg25.win/robots.txt`：已配置 `Disallow: /login`、`Disallow: /register` 及 `Sitemap: https://iot.tg25.win/sitemap.xml`。
  4. `https://iot.tg25.win/sitemap.xml`：實測 HTTP 200，回傳合法空 `<urlset>` XML，不洩漏任何私有路徑。
  5. M3「設備配對碼」已全量取代「註冊令牌」。H-02 回歸驗證（C-01~C-03）持續保持通過。

## Taskflow 清理規則
- inbox／outbox 只保留尚在執行或尚待審查的項目。
- 已完成、已駁回或已被新工單取代的工單與回報，立即使用 `waw_ops.sh close` 歸檔至 `.taskflow/archive/<agent>/YYYYMM/`。
- **HQ 自我回報禁令（Joe，2026-11-18）**：vHQ 不得以 `waw-report` 將自己的執行紀錄投遞至 `.taskflow/hq/outbox`，不得製造 HQ→HQ 通知或自我審核。HQ 內部執行結果直接向 Joe 回報並更新本看板；Taskflow outbox 僅供工程／支援 Agent 交卷，交由 HQ 審查。

## Member 基礎設施體檢與修復推進（2026-11-20）
### 1. A2 分支倒退風險已根除
- **事實**：`refactor/member-layout-v2` 領先 `main` 45 個 commits（包含 D-28、D-29、Kiosk v3 等重大功能）。
- **處置**：vHQ 執行 fast-forward merge 將 `refactor/member-layout-v2` 完整併入 `main`，並成功推送至 GitHub `main`（HEAD `c4923bf`）。
- **結果**：GitHub `main` 與最新生產分支完全對齊，徹底消除標準部署時版本倒退 45 個 commits 之風險。

### 2. A1 空值 Webhook 根因裁決與派工
- **架構裁決**：經全域代碼查核，Infra listener 掌管全系統分潤固化核心（金流命脈），堅決不動 Infra。由 Member 單邊做雙向平滑相容解析。
- **派工**：已指派 Mina 工單 `20261120_154500_TASK_FIX_KIOSK_STATUS_WEBHOOK`，相容 `esp32_mac` 與 `status_data.ba_state`，並優化 Log 防噪。

### 3. 生產實測驗證（yd177 部署鐵證 - 2026-11-20 16:00 UTC）
- **A1 驗收鐵證**：
  - 15:57 前（修復前）：`production.INFO: Kiosk Status Webhook {"chip_id":"","ba_state":"","kiosk_id":"kiosk_002"}` 每分鐘洗版。
  - 15:57 起（部署生效後）：`production.DEBUG: Kiosk Status Webhook {"chip_id":"3c0f02d42720","ba_state":"DISABLED","kiosk_id":"kiosk_002"}`。
  - **成果**：成功解析出真實 `chip_id` (3c0f02d42720) 與 `ba_state` (DISABLED)，空值日誌徹底歸零，降噪為 DEBUG。
- **A2 驗收鐵證**：
  - `yd177` 已正式切換回 `main` 分支並 fast-forward 至最新 commit `d425898`。
  - 生產環境部署完全符合 `deploy_manifest` 規範，無版本回退風險。
- **服務健康**：`reverb` WebSocket 服務狀態 🟢 Active (running)。

### 4. 區塊 1 審核正式結案（Close）- 2026-11-20 17:40 UTC
- audit 已正式撤回 firmware.idle 疑點，確認硬體 Fail-Safe 規範（未啟用前 DISABLED 為預期行為）。
- 區塊 1 基礎設施體檢正式 100% 閉環結案。
- audit 正式獲准推進區塊 2（UI 與業務流程層面）審核。

## audit 全站體檢進度（2026-11-20）

### 區塊 1：基礎設施體檢
- **狀態**：✅ 正式結案（2026-11-18）
- **結論**：DISABLED 確為硬體 Fail-Safe 安全行為，audit 撤回疑點
- **歸檔**：已由 waw close 歸檔

### 區塊 2：Member UI 與業務流程層
- **HQ 獨立審查**：✅ 完成（發現準確性 100%，4/4 核實無誤）
- **關鍵發現**：
  - 🔴 **F-04**：`/test-sms` 公開測試頁（P1 安全/成本風險）- 建議立即派工 Mina 移除
  - 🟡 **F-01**：兩階段閒置通知（30s Modal + 10s Toast）前端無實作 - 待 Joe 裁定狀態與排程
  - 🟡 **F-02**：玩家按鈕重設計時責任歸屬（硬體 vs 前端）- 待 Joe 裁定
  - 🟢 **F-03**：venue 路由重定向改善 - 低優先可排程
- **待 Joe 裁准**：F-04 派工許可、F-01/F-02 處理方向
- **HQ 報告**：`.taskflow/hq/outbox/20261120_175003_HQ_REVIEW_AUDIT_BLOCK2_MEMBER.md`
- **audit 報告**：已歸檔至 `.taskflow/archive/audit/202611/`


### Member 派工：安全鎖定 /test-sms 與 兩階段閒置通知系統（2026-11-21）
- **狀態**：✅ 雙項任務開發完成，經 vHQ 審查、Git Push、部署至 yd177 並完成執行期驗收，正式結案 (Closed)。
- **部署 Commit**：`acd9b98db49ef3094973451c2c9d76c47bbced3c`
- **生產 yd177 驗收鐵證**：
  1. `/test-sms` 未授權/無密鑰存取：精準回傳 `404 Not Found`，完全隱蔽。
  2. `/test-sms?key=...` 帶正確密鑰存取：`200 OK`，保留後續測試功能，且已清理硬編碼電話個資。
  3. 兩階段閒置通知與計時器：`/m/play` 前端已就位，T<=30s 溫和 Modal、T<=10s 緊迫 Toast、操作/開分/洗分觸發 `renewActivity()` 重設計時。
  4. 後端心跳接口：`POST /api/device/heartbeat` 生產掛載正常（401 Unauthenticated 受保護），`TimeoutDeviceSessions` 排程已對齊 300 秒。
  5. 守護服務 Reverb 正常運行中 (🟢 Active)。
- **HQ 驗收報告**：`.taskflow/hq/outbox/20261120_190700_HQ_ACCEPTANCE_MINA_LOCK_TEST_SMS_AND_IDLE_SYSTEM.md`
- **工單歸檔**：已歸檔至 `.taskflow/archive/member/202611/`
### Member 全區塊審核總結算與 L-01 促銷贈點推進（2026-11-22）
- **Audit 全區塊審核驗收通過 (Closed)**：
  - Audit 於 2026-11-22 正式出具六大區塊總結算報告（`REPORT_MEMBER_FINAL_20261122.md`），經 vHQ 獨立審查核實全數通過並結案歸檔。
  - **🔴 P0：0 項**（核心計價公式互逆、零和記帳差量全 0、悲觀併發鎖、計數器雙層去重冪等、暴衝防禦、不出金政策、唯一綁定等硬指標 100% 通過）。
  - **🟡 P1：1 項**（L-01 促銷贈點雙軌對齊）。
  - **🟢 P2：11 項**（C-01~03、L-02~03、I-01~06、N-01~02 皆非阻塞，屬文件維護、常數梳理與未來 OTA 契約）。
  - **前期缺陷閉環覆核**：INF-01、INF-02、INF-03、F-01、F-02、F-04、firmware.idle 全數驗收結案並在線穩定。
  - **HQ 審核報告**：`.taskflow/hq/outbox/20261122_131000_HQ_ACCEPTANCE_AUDIT_MEMBER_FINAL_REVIEW.md`。
- **L-01 促銷贈點機制：✅ 驗收合格並正式結案 (Closed)**：
  - **政策定調**：保留活動促銷贈點機制（開分優先消耗贈點，儲值代幣次之），對齊藍圖 v1.3.0 win-1-1 雙軌錢點架構。
  - **落地成果**：
    1. `MemberWallet` 正式引入 `CURRENCY_PROMO = 'PROMO'`，完善三錢包架構（PROMO、COIN、TICKET）。
    2. 開分扣款（`DeviceController@credit` 與 `WalletService@deductForMachine`）：同事務 `lockForUpdate()` 雙鎖，開分優先消耗 PROMO，不足扣除 COIN；總額不足事務回滾。
    3. 上分失敗退款（Refund）：嚴格原路精準退款（PROMO 退 PROMO、COIN 退 COIN），杜絕洗幣與污染。
    4. 前端展示與即時同步：`/m/play` 與首頁完整支援分項與合計顯示，推播最新餘額。
  - **部署 Commit**：`d17f4a36aadbb6e5cd6c289f66ef5e9939574a25`
  - **生產 yd177 驗收鐵證**：
    1. 專屬單元測試：`PromoWalletDeductTest` 6 個案例（足額贈點、純代幣、混合抵扣、不足回滾、失敗精準退款、服務層）全數 PASS（46 assertions）。
    2. 專案全量測試：29 個測試全數 PASS（142 assertions），零破壞、零回歸。
    3. 服務狀態：`reverb` Active (運行中)，外網 `https://win.tg25.win` 200 OK。
  - **HQ 驗收報告**：`.taskflow/hq/outbox/20261122_133000_HQ_ACCEPTANCE_MINA_PROMO_WALLET_L01.md`。
  - **工單歸檔**：已歸檔至 `.taskflow/archive/member/202611/`。

## iHub (ihub.tg25.win) 審核與安全治理推進（2026-11-23）
- **Audit 審核通過 (Closed)**：
  - Audit 於 2026-11-23 提交 iHub 專案審核報告（`REPORT_IHUB_20261123.md`），vHQ 已獨立審查核實完畢並結案歸檔。
  - **評定**：🔴 P0 為 0 項；🟡 P1 為 2 項（IH-P1-01 前端 bundle 打包暴露內部金鑰 `***REMOVED***`、IH-P1-02 模擬器 API 無鑑權對外）；🟢 P2 為 4 項。
  - **通過項**：狀態機（idle→qr_ready→active→completed）、Escrow 15秒超時退鈔、大字字體展示、WebSocket 5 大事件處理等核心業務均通過。
  - **HQ 審核報告**：`.taskflow/hq/outbox/20261123_033000_HQ_REVIEW_AUDIT_IHUB.md`。
- **安全治理與 BFF 改造：✅ 驗收合格並正式結案 (Closed - 2026-11-24)**：
  - **落地成果與生產驗證鐵證**：
    1. **前端徹底零金鑰化 (IH-P1-01)**：移除了所有 `VITE_INFRA_API_KEY`，重新構建。生產 `yd177:/www/wwwroot/ihub.tg25.win/dist/` 經 grep 內部金鑰 `***REMOVED***` **0 命中**！
    2. **BFF 反向代理與 Node 20 undici 連通**：Node.js 後端架構實作 5 個 `/api/kiosk/*` 端點，以 `undici.Agent` (`setGlobalDispatcher`) 放行內部自簽 TLS，伺服器端統一注入金鑰轉發。實測 `POST https://ihub.tg25.win/api/kiosk/token` 成功取得合法 Token（HTTP 200）。
    3. **模擬器安全鎖定 (IH-P1-02)**：`POST https://ihub.tg25.win/api/simulator/bill` 生產需 `SIMULATOR_KEY` 認證，公網未授權直接 403 Forbidden 攔截。
    4. **健康檢查修復 (IH-P2-03)**：Nginx 配置 proxy_pass，`curl https://ihub.tg25.win/health` 實測精準回傳 JSON `{"status":"ok"}`（SPA fallback 排除）。
    5. **啟動容錯**：MQTT 憑證增加 `fs.existsSync` 容錯，無憑證不 crash，Express 穩定監聽 8083。
  - **部署 Commit**：`cd724a9` → `ebb0c2c` → `9e0ab8e`。
  - **HQ 驗收報告**：`.taskflow/hq/outbox/20261124_020000_HQ_ACCEPTANCE_IHUB_SECURITY_BFF_CLOSEOUT.md`。
  - **工單歸檔**：相關工單已全數歸檔至 `.taskflow/archive/ihub/202611/`。

## Alliance (ali.tg25.win) 獨立審核與現況（2026-11-24）
- **Audit 審核回報接收**：Audit 於 2026-11-24 出具 Alliance 獨立審核報告（`20261124_093842_審核報告_ali.tg25.win_20261124.md`），vHQ 已完成開箱與本地代碼複核。
  - **評定結果**：🔴 P0 為 0 項；🟡 P1 為 4 項；🟢 P2 為 6 項。
  - **🟡 P1 清單（已核實）**：
    1. **AL-P1-01**：`/partners` 500 錯誤（`ali_partners` 缺少 `created_at` 欄位但 Controller `orderBy(created_at)`）。
    2. **AL-P1-02**：`/settlements/reports/tech-tax` 500 錯誤（缺失 Blade 視圖 `tech-tax-report.blade.php`）。
    3. **AL-P1-03**：`/api/ihub/token` 無鑑權公開暴露（未帶 `X-Internal-Key` 驗證或 session 守衛）。
    4. **AL-P1-04**：藍圖核心進銷存出貨庫存扣減未實作（`AliProduct::stock_quantity` 僅展示，出庫無扣減與缺貨阻斷）。
  - **通過項**：16/18 頁面 200 OK、CSRF/Throttle 防禦、訂單狀態機守衛、韌體授權費快照、Chip ID 跨庫同步至 `iotv9.devices` 均正常。
  - **處置方針**：待 Joe 裁准後，vHQ 將拆解工單派工給 Allie (Alliance) 優先推進 P1 快速止血修復。
  - **HQ 審核報告**：`.taskflow/hq/outbox/20261124_095000_HQ_REVIEW_AUDIT_ALLIANCE.md`。

## Alliance (ali.tg25.win) 審核與 P1/P2 全面閉環驗收 (2026-11-24)
- **4 項 P1 全部修復並在線驗收通過 (Closed)**：
  - **AL-P1-01（`/partners` 500 錯誤）**：新增 migration 補齊 `ali_partners` timestamps 並回填歷史資料；視圖 200 OK 渲染成功。
  - **AL-P1-02（`/settlements/reports/tech-tax` 500 錯誤）**：補齊視圖，落實用戶第一憲章與零溢出自滑表格，視圖 200 OK。
  - **AL-P1-03（`/api/ihub/token` 無鑑權暴露）**：加上 `X-Internal-Key` 守衛，公網無 key 精準 401 Unauthorized 攔截。
  - **AL-P1-04（出貨庫存原子扣減與缺貨阻斷）**：缺貨事務阻斷、原子扣減 (`decrement`) 與審計日誌留痕，E2E 驗證通過。
  - **HQ 驗收報告**：`.taskflow/hq/outbox/20261124_135000_HQ_ACCEPTANCE_ALLIANCE_P1_CLOSEOUT.md`。
- **P2 經 Audit 獨立實機復驗後修正狀態 (2026-11-24，Commit `de0fc6d`)**：
  - **AL-P2-02（進貨成本快照）**：✅ Audit 獨立複驗成立（快照鎖定與結算父項排除邏輯均正確）。
  - **AL-P2-01（`.env` 敏感密鑰清理）**：✅ **vNana 實機止血閉環 (Closed, 2026-11-24)**。vNana 已於 `yd16` 以 `shred -u` 銷毀 `.env.bak_p2` 與 `.env.bak_20260619_001330`（`/www/wwwroot/` 掃描 0 命中），執行 `passwd -l root` 鎖定 root 密碼、稽核 `auth.log` 無異常提權，並將 `.env` 權限收斂為 `640`（`ubuntu:www`），站點 HTTP 302 正常。跨主機排查 `yd177`/`infra`/`yd174` 皆為鎖定（`L`）且 `.env` 乾淨。HQ 驗收報告：`.taskflow/hq/outbox/20261124_192800_HQ_ACCEPTANCE_NANA_YD16_CRED_LEAK.md`。
  - **AL-P2-03（180 天保護期）**：✅ **歷史回填閉環 (Closed, 2026-11-25)**。Allie 新增 `CustomerProtectionService` 與冪等 migration `2026_11_25_000001`，正確解析 `ali_orders.owner_id` 為核心庫 ID 並同步至 `alliance_users`；實機驗收 `has_partner=3, has_protection=3`，家寶科技（id=12）與老闆（id=2）成功回填 `bound_at` 與 `protected_until`（+180 days），無吞錯、無略過。部署 Commit：`c595bcc`。
  - **最新 Commit**：`de0fc6d`。
  - **HQ 復驗審查報告**：`.taskflow/hq/outbox/20261124_191500_HQ_REVIEW_AUDIT_ALLIANCE_REVERIFY.md`。
  - **工單歸檔**：已歸檔至 `.taskflow/archive/alliance/202611/`。

## 9 台 VPS 盤點與 NovaCore / KioskPay 佈署審定 (2026-11-25)
- **實地取證與審核完成**：Nova 依 Joe 授權完成 9 台 VPS 唯讀實地盤點，vHQ 完成獨立稽核與安全複查（報告：`.taskflow/hq/outbox/20261125_194500_HQ_AUDIT_VPS_AND_NOVA_KIDDY_PLACEMENT.md`）。
- **核定結論**：
  1. **NovaCore 留 bessie202**：bessie202 具備 11G RAM（可用近 9G），充裕支持工控機台開發與調試；ai105 僅 956MB RAM，不符機台與日後資料庫運算需求。
  2. **KioskPay (kiddy) 暫不佔用 VPS**：尚處重構規劃階段，無實體機出貨，依 AGENTS.md 1.1b 規範維持立案未註冊狀態。
  3. **translator 洩漏疑慮排除**：`claw.tg25.win` 實測 `.env` / `.git` 均為 404，日誌中大量請求為公網爬蟲對公開證書域名的常規字典探針，無資料洩漏。
  4. **bessie202 crontab 明文金鑰整改**：確認存在明文 `COOKIE_ENCRYPTION_KEY`，待 Joe 裁准後遷入 `.env` (chmod 600)。
  5. **ai105 gemini-web2api 殭屍服務**：無流量無路由，待 Joe 裁准後備份憑證並下線釋放資源。

### 執行與派工閉環 (2026-11-26)
- **Joe 裁准事項已全面落實**：
  1. **bessie202 明文金鑰徹底消除**：經核查，該定時任務指向之 Hermes 早於 10 月初退役，原腳本與環境已不存在，故直接備份原 cron 至 `/home/ubuntu/crontab.bak.20261126` 並以 `crontab -r` 移除死定時任務，消除進程暴露面。
  2. **Nova (NovaCore) 佈署定案**：已透過 Taskflow 派發定案工單（`TASK_20261126_NOVA_PLACEMENT_CONFIRMED`），確立 NovaCore 常駐 bessie202 開發，監控本機磁碟與日誌。
  3. **kiddy (KioskPay) 定案**：已派發工單（`TASK_20261126_KIDDY_PLANNING_STATUS_CONFIRMED`），確認暫不分配生產 VPS，維持規劃立案。
  4. **vNana (202Centcom) ai105 殭屍清理：✅ 驗收合格並正式結案 (Closed, 2026-11-26 17:35)**：
     - bessie202 本機 crontab 歷史死任務徹底消除（備份於 `/home/ubuntu/crontab.bak.20261126`）。
     - `~/.ssh/config` 已標準化補齊 `ai105` (158.101.23.105:39022) 配置。
     - 經 Joe 授權公鑰後，ai105 SSH 連線打通，`gemini-web2api` 雙端完整備份（含 `cookie-akun-1.txt`），systemd + PM2 守護進程徹底下線，Port 8081 CLOSED，無殘留進程。
     - HQ 驗收報告：`.taskflow/hq/outbox/20261126_204500_HQ_ACCEPTANCE_NANA_AI105_CLEANUP_FINAL.md`。
  5. **原工單結案歸檔**：`TASK_20261125_VHQ_VPS_AUDIT_AND_NOVA_KIDDY_PLACEMENT` 已結案並歸檔至 `.taskflow/archive/hq/202611/`。
