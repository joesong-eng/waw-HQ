# 🎯 WaW 即時戰況動態看板 (WAR ROOM SSOT)
> 本檔案為跨模型、跨 Thread 的現場即時記憶單一真相源。
> 每次新對話啟動時，vHQ 必須讀取此看板取得當前作戰上下文。
> 最後更新：2026-11-17 (vHQ) — Sophie 已確認收到有效 H-02 欠款政策答覆及更正通知；回報無程式碼變更，將續辦既有本機實作工單。舊欠款欄位/歷史資料不動；生產清除/停排程未授權。M-01 Q1 工作樹本機測試 11/11；未 commit/push/部署。

---

## 🚀 1. 當前主線作戰目標 (Current Sprint: P0)
- **Phase 0/1 零缺陷獨立驗收閉環（H-02, M-01, S-01, M-05）**：
  - **作戰依據**：Shannie 2026-11-17 第三次獨立複審否決結論（HEAD 停滯 31.5 小時，4 大問題實測未除）。
  - **HQ 鐵律**：承擔不可轉嫁之獨立驗收責任，不以「已派工」「Agent 自稱完成」「本機有 code」視為通過。
  - **當前戰局**：Shannie 第三次複審仍否決。Sophie 已在本機提交 H-02/M-05 進度回報，HQ 已審查 11 個 tracked + 2 個 untracked 變更，發現 H-02 日鎖完成標記非原子、Device 53 狀態案例未處理；M-05 sitemap 為空、robots 禁止全站爬取、24 項用語覆核未完成。Sophie 已交最終本機回報，但仍未驗收：Cache at-most-once 有故障漏跑風險且未執行 PHP 測試；24 項用語未逐項完成；sitemap 僅列會 redirect 登入頁的 `/`，未做外網驗證。Sophie 後續回報已逐項列出 24 個用語狀態，但多個仍未驗證/殘留；sitemap 空集符合無公開 URL 的揭露，仍待 HQ/業務裁定與外網檢驗。Sophie 已回報 `TASK_SOPHIE_H02_COMPLETION_MARKER_POST_COMMIT_20261117` 限範圍修正：只有 transaction callback 同一例外（rollback）才清 marker，post-commit/commit 不明保留；HQ 靜態核對邏輯符合 at-most-once，但 PHP/PHPUnit 缺失，新增測試未執行。H-02 cache claim fail-closed 候選已由 HQ 靜態核對；Sophie 回報 Laravel 11 API/mock 相容性靜態核對且未改檔；HQ 核對測試 finally 有還原 cache store。bessie202 刻意不裝 PHP/Composer/vendor 以控體積；Feature test 排入部署後生產環境驗證，這不是開發階段的本機阻斷。報告 command diff stat 59+/6- 與 HQ 實測 53+/6- 有落差（測試檔 157+；總數仍 210+/6-），後續交付時校正。put+has 僅作最低應用層 claim 檢查，at-most-once 仍有漏跑風險；HQ 初審發現欠費查詢按無有效訂閱納入而非明確要求資源 expired，Sophie 只讀盤點已證實：沒有有效 active 訂閱的有主設備/場地即被計費，不要求資源 expired；Sophie 已完成資格規則唯讀盤點並由 HQ 抽查：零訂閱與 NULL expiry 會落入計費集合；expiry 未來但 subscription status=expired 仍計費；資源 legacy 欄位不參與判斷。上述舊制邊界收費政策阻塞已由 Joe 2026-11-17 自然月政策解除：採 `subscriptions.billing_month=當月 YYYY-MM AND status=active` 解鎖查閱／結帳；不訂閱不生欠款，`expires_at` 不作解鎖判準，底層採集不停。政策 SSOT SHA256 `b1fd1a61190fa53f15828b0f646f46d88c93f63f2200a1752cfae3fe87265dfc`。51 筆既有訂閱月份推斷若不唯一須 fail closed 並列明。Sophie preflight 指出現行付款以單筆 Subscription + duration_months=1..36 表示跨期；HQ 已裁定 billing_month 必須按每 target、每個自然月表示 entitlement，先核對唯一鍵/FK/付款關聯。Sophie 只讀續辦報告稱：51 列舊訂閱無可證明已付月份（0 確定、51 待核；非證明從未付款），20 列無 billing request、31 列連 7 個 approved requests，20 個 BillingCycle 全 overdue/無 paid_at；外部 schema 無 target-month 唯一鍵。HQ 接受為暫定證據，舊列禁止按日期猜測分拆。已另派 `TASK_SOPHIE_H02_BILLING_MONTH_IMPL_CONTINUE_20261117`，不等待舊映射即續作新制本機 entitlement、四服務入口、停止新增欠款邏輯與 fail-closed migration 草稿；舊資料逐筆證據獨立盤點。禁止生產 DB/排程/帳務清除、push 或部署。Shannie 唯讀金額基線 4 人 NT$36,140，執行前須重新唯讀核實；清除與停排程仍需 Joe 對精確命令/範圍明確核准。Ina 唯讀盤點已完成：基線 5 個 tracked + 1 個 untracked；兩支手動 writer 與 listener/backfill 觸及可確認屬本輪核准操作，但 listener/backfill hunks 無法逐行切分。migration 為基線前既有差異，HQ 已唯讀審查：DDL 耗時 5–15 秒無同規模依據、LOCK=NONE 仍有 MDL 等待；backfill UPDATE 仍有 row locks。「無鎖」與確定耗時Ina 已依只改文字工單移除無依據 5–15 秒估值，標明等規模副本量測及 MDL 風險，將「無鎖」改為分批限速且 UPDATE 仍有 row locks；HQ 對照確認 ALTER 語句未變、diff-check 通過。本回報窄範圍接受，但已被 20:44 UTC 擴充工單 `TASK_INA_M01_REVIEW_FINDINGS_FIX_20261117` 取代；統一 writer DB 時鐘與 fake-cursor/backfill 行為測試已由 mHQ 在本機完成（11/11）；尚未 commit，M-01 未做生產驗收，未授權 push/部署/DB 操作。vNana 的 S-01 計畫通過 HQ 文件複核，但生產操作未獲 Joe 授權。
  - **H-02 最新**：Sophie 已於 10:18/10:20 UTC 分別確認收悉政策答覆及更正通知；確認回合未改程式碼，並將依有效工單續辦原本授權的本機實作。10:15 的首次確認工單因 HQ shell quoting 錯誤而損毀，已於 10:16 重派完整正本、10:17 送出更正通知；Sophie 明確確認忽略錯誤檔。10:25 UTC 已將這組已完成的澄清/確認往返及其前置盤點工單與回報（共 10 檔）移至 `.taskflow/archive/owner/202611/`；唯一仍進行中的 H-02 實作工單 `20261117_100313_TASK_SOPHIE_H02_BILLING_MONTH_IMPL_CONTINUE_20261117.md` 留在 Owner inbox。授權僅限 Owner 本機程式碼移除/停用舊欠款累加、催收、扣除及 gate/display，保留必要營收/分成/結算；`outstanding_amount`、`outstanding_deducted` 欄位與歷史資料不動，migration 不執行。禁止生產清帳、DDL/backfill、停排程、push/deploy。
  - **核心台帳**：`/home/ubuntu/WaW/TASK_HQ_INDEPENDENT_ACCEPTANCE_20261117.md`

---

## 🚨 2. Shannie 11/17 獨立複審否決基準 vs. 最新工程取證鐵證 (SSOT)

| 項目 | 審核方 11/17 否決基線 | 11/16 晚間 Agent 突破性取證鐵證 | 當前驗收判定 | 待 Joe 親自裁准決策點 |
|:---|:---|:---|:---|:---|
| **H-02 (欠費累加)** | outstanding 每日 +220 (owner2=15430, 全體=35800)；13 台設備標記 | **【重大真相突破】**：<br>1. 13 台誤罰機（ID 1~12, 67）在 subscriptions 均 active，增量實為 0！<br>2. 每日 +220 來自 **yd174 系統 crontab 每日 18:00 UTC 的 `arrears:accumulate`**，計入了 Device 53 (+10，狀態 expired 但到期日在 2027) 與 Venue 1/2 (+50 各)。<br>3. Sophie 已加裝 D-13 90天保留期與已結算保護防線 (commit `edcf60f`)；最新本機候選以 transaction callback rollback 同一例外才清 marker，commit/post-commit 不明則保留。新回報檢查 put=false/讀回 has=false，於 DB transaction 前 fail-closed；新增 claim-failure 測試但 PHP 未執行。HQ 靜態核對符合預期；at-most-once 漏跑風險、Device 53 政策與歷史帳務仍未解。 | 🟡 **政策已定；本機改造待交卷／審查，生產止血與清除未授權** | 1. Joe 核准精確停排程與欠款清除命令／範圍及備份核對程序。<br>2. HQ 獨立審查 Sophie 本機改造與測試，再另議一般交付/部署。 |
| **M-01 (created_at NULL)** | 近 6 小時 6875/6875 NULL (100% NULL)；欄位欄位可為 NULL | Ina 限範圍本機驗證與 HQ 獨立重跑 7/7 OK，compile/diff-check 通過。HQ 初審發現 backfill 測試僅檢 source 字串、缺 fake DB 行為測試；writer 混用 app host datetime 與 DB 時鐘。Ina 已完成窄範圍 DDL/backfill 風險文案修正（估時移除、MDL/row-lock 風險明示，ALTER 不變）；Q1 本機工作樹已對齊，unittest 11/11；尚未 commit，不是生產驗收。 | 🟡 **本機候選待補測與 HQ 複審**；不等於生產驗收。 | Ina 已交風險文案校正，HQ 獨立複核接受此窄範圍部分交付；擴充工單要求統一 created_at DB 時鐘、補 backfill 行為測試，尚待回報與審查。HQ 後續裁定一般交付/部署。生產 DDL/backfill 仍須 Joe 明確授權。 |
| **S-01 (敏感 Git Blob)** | 生產機 yd174 .git 仍存 3 敏感 blob (43734/41826/9178 B)，可由 commit `f7c23ec` 還原 | **【重大真相突破】**：<br>1. 生產群僅 yd174 存有此問題，Commit `f7c23ec` 與 3 個 blob 均為 **Loose Objects** (存於 unreachable object 集合)。<br>2. vNana 完成唯讀盤點及分階段清理計畫；未執行備份、凍結或清理。 | 🟡 **清理計畫經 HQ 複核通過，維持未通過**<br>（待 Joe 明確核准備份、凍結窗口及不可逆清理） | 1. 核准備份目的地、存取名單、保存期限及故障域。<br>2. 核准部署/Git/維運凍結窗口與負責人。<br>3. 核准 `reflog expire` / `prune` 不可逆操作。 |
| **M-05 (登入 SEO/用語)** | /login metadata 缺漏、全站 canonical=0、2 處工程用語殘留 | Sophie 最新回報逐項揭露 24 項狀態；A-3/C-2/E-3/G-1/G-4/G-5 仍部分未完成或待環境驗證。空 sitemap 基於無已確認公開 URL，robots Allow 且私有頁 noindex；PHP 測試與外網 HTTP 未執行。 | 🔴 **未驗收** | HQ 獨立核對可驗證項與正式站 HTTP；剩餘術語項按範圍裁定。 |

---

## 📋 3. 呈報指揮官 Joe 的決策包 (Decision Packet for Joe)
1. **【H-02 欠費止血決策】**：
   - 提議操作：暫停 `yd174` 系統 crontab 中每日 18:00 UTC 的 `arrears:accumulate`，先徹底終結每日 +220 / +680 的非預期累加。
   - 帳目校準：將 Device 53 (subscription 49) 狀態由 `expired` 校正為 `active`；確認西門旗艦店與台中一中店之訂閱計費政策。
2. **【M-01 時間戳部署決策】**：
   - 提議操作：核准 Ina 提交本機變更（commit: `fix(infra): explicit created_at on all writers and safe event_ts backfill`），push 至 GitHub，並排定低峰期由 vHQ 部署重啟 `mqtt-listener.service`。
   - 資料庫變更：待新寫入驗證 NULL=0 後，再安排窗口執行 DDL 與限速分批回填。
3. **【S-01 敏感物件抹除決策】**：
   - 提議操作：核准 vNana 備份 `yd174` 的 `.git` 目錄後，執行 `git reflog expire --expire=now --all` 與 `git prune --expire=now`，並清除 loose objects，以 `git cat-file -t` 驗收不可還原。

---

## 📊 4. 8 大工程專案現狀 (Engineering Status)

| Agent | 專案 | 技術棧 / 生產主機 | 最新戰況與重點進度 (2026-11-17) |
|:---|:---|:---|:---|
| **Sophie** | Owner (營運商後台) | Laravel (`yd174`) | 既有 H-02、註冊 UX、M-05 修復已提交至 `e10d14f`；本機 18 tracked + 2 untracked 修改已多次交卷，HEAD 仍為 `e10d14f`；最新回報列出 24 項狀態但多項未驗證/未完成，外網 HTTP 尚未驗證；H-02 marker 修正已有本機候選，Laravel Feature 測試排入部署後生產環境驗證（bessie202 刻意不安裝 vendor）；Device 53/歷史帳務未解，均未驗收。 |
| **Ina** | Infra (DB / MQTT) | Python (`infra`) | M-01 限範圍本機測試與 HQ 重跑 7/7 OK，compile/diff-check 通過；Ina reverify 僅重驗無新改檔。Ina 風險文字修正回報已由 HQ 獨立複核接受（ALTER 未變、diff-check 通過）；mHQ 已在本機工作樹完成 Q1：created_at 統一為 DB CURRENT_TIMESTAMP，unittest 11/11（含 backfill fake-cursor）。未 commit、未 push、未部署、未執行 DDL/backfill。 |
| **vNana** | 202Centcom / Host | VPS bessie202 | S-01 唯讀盤點與清理計畫經 HQ 文件複核；生產 Git 物件仍在，未備份、未凍結、未清理，等待 Joe 明確授權。 |
| **Mina** | Member (玩家前端) | Laravel + Reverb (`yd177`) | Kiosk v3 手機端已部署；QR Scanner 正方形視窗優化驗收完畢。 |
| **Allie** | Alliance (供應商代理商) | Laravel (`yd16`) | 燒錄站訂單選擇器與狀態同步重構完成。 |
| **Hubie** | iHub (平板 Android) | Node / Vue (`yd177`) | Kiosk v3 平板大字累加看板已上線，移除阻斷彈窗。 |
| **Sidney** | SignalHub (訊號中繼) | Laravel (`yd174`) | 知識萃取與訊號中繼規範已落實。 |
| **Fio / Coli** | Firmware (兌幣/採集卡) | C/C++ (ESP32 OTA) | Chip ID 小寫統一完成，固件待命中。 |
