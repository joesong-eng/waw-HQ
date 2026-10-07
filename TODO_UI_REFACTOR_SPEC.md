# WAW 全站頁面 UI 規範盤點與逐頁整頓專案規範書 (UI Refactoring Spec)
# 檔案路徑: /home/ubuntu/WaW/TODO_UI_REFACTOR_SPEC.md
# 權威基準: /home/ubuntu/WaW/GLOBAL_UI_STANDARDS.md
# 總指揮官: Joe
# 執行中樞: HQ (Centcom)
# 版本: v2.0 (全站 108 頁主控總冊完整版) | 2026-10-07

---

## 1. 專案目標與執行鐵律 (Core Principles)

### 1.1 專案目標
1. **全站 UI 標準統一**：全面遵循 `GLOBAL_UI_STANDARDS.md`（文件層捲動模型、手機端左右 padding 為 0、自適應卡片與桌面複合欄、統一字體/日期、PWA standalone）。
2. **基線掌握達成**：全站 5 大子系統已 100% 完成盤點，**全站總頁面數量精確掌握為 108 個頁面**。
3. **穩定單軌推進**：貫徹指揮官 Joe 的核心指導方針——「每次只交代一個 AI，一個頁面一個頁面看是誰的就每次一個安排，按照規則文件做修整」，絕不多線開工，防止狀態紊亂與 Token 爆炸。

### 1.2 核心執行鐵律 (Rules of Engagement)
- **單一 Agent 獨佔 (Single-Agent Exclusive)**：同一時刻 HQ 僅啟動一個 Agent 的工單，直到該頁面驗收結案並完成歸檔，才指派下一個。
- **單一頁面閉環 (Single-Page per Task)**：每個整修任務僅針對「1 個頁面代碼」，嚴禁跨頁面批量修改。
- **雙重審核與零錯誤交付鐵律 (Dual-Audit & Zero-HTTP-Error Policy - 指揮官最高指示)**：
  1. **第一重：Agent 提交前自我審核 (Agent Self-Audit)**：
     - **嚴禁 404 / 403 / 500 / JS Fatal 未經自檢就交卷**。
     - Agent 回報前必須在本地或生產環境實際執行：
       - `php -l` 或語法/編譯檢查通過。
       - 本地或遠端真實 HTTP 請求測試，確認狀態碼為 **HTTP 200 OK**（若需登入態需驗證重定向或 session 正常，絕不可有 404/403/500 報錯）。
       - 自檢 `GLOBAL_UI_STANDARDS.md` 規範（手機端 padding 0、捲動層、字體、複合欄等）。
     - 未經完整自審、出現 404/403 仍提交者，視為無效交付。
  2. **第二重：HQ 獨立嚴格覆審 (HQ Verification & Gatekeeping)**：
     - HQ 收到回報後，**必須親自執行指令覆驗**：包括 `curl -I` 驗證 HTTP 狀態碼、`git diff --stat` 比對真實變更、檢查是否合規。
     - 若 HQ 覆核發現 404、403、500 或 UI 破版，**立即退件並要求修正**，絕不盲目放行。
- **異常與中斷處理雙軌制 (Exception & Interrupt Handling)**：
  1. **非阻塞型異常 (Non-blocking Issue)**：若發現次要問題或代碼異味，**一律先記錄於本文件最後的「異常待辦池（Section 7）」，嚴禁中途分心，維持當前頁面任務完成並驗收後，再行排程處理**。
  2. **阻礙型中斷 (Blocking Blocker)**：若發現之問題直接阻礙當前任務之推進（如 檔案缺失/500/編譯中斷/相依破壞）：
     - **立即開啟臨時分支處理 (Branch Out Fix)**，集中火力修復該阻塞點。
     - **修復完成後，立即精準回到中斷處 (Resume Immediately)**，繼續推進原定頁面整修任務，不遺漏任何進度。
- **鐵證驗收法則 (Proof of Execution)**：Agent 完工回報必須包含真實終端命令輸出（Git `--stat`、HTTP 檢驗結果、UI 規範核對表）。
- **標準交卷流 (Taskflow Exemption & Redis Wakeup)**：所有任務透過 `.taskflow/<agent>/inbox/` 派發並觸發 Redis 秒級喚醒；回報以 `waw-report` 標準交卷。

---

## 2. 全站五大系統頁面數量統計大盤 (Grand Summary)

| 子系統 | 管轄 Agent | 職責定位 | 頁面總數 | 待整頓 | 部分合規 | 已合規 | 編號前綴 |
|:---|:---|:---|:---:|:---:|:---:|:---:|:---|
| **Owner** | Sophie | 營運商後台 | **43** | 18 | 10 | 15 | `OWN-001` ~ `OWN-043` |
| **Member** | Mina | 玩家前端 (Vue+Blade) | **14** | 9 | 3 | 2 | `MEM-001` ~ `MEM-014` |
| **Alliance** | Allie | 供應商/代理商平台 | **27** | 27 | 0 | 0 | `ALL-001` ~ `ALL-027` |
| **SignalHub** | Sidney | 信號中心與開放標準 | **12** | 12 | 0 | 0 | `SIG-001` ~ `SIG-012` |
| **iHub** | Hubie | 兌幣機 SPA / WebView | **12** | 6 | 4 | 2 | `HUB-001` ~ `HUB-012` |
| **全站總計** | **5 位 Agent** | **全站總平台** | **108 頁** | **72 頁 (66.7%)** | **17 頁 (15.7%)** | **19 頁 (17.6%)** | **108 個標準編號** |

---

## 3. 階段型實施路線圖 (Roadmap & Status)

```
[Phase 1: 分治盤點與統一編號] ─────────────> [x] 100% 圓滿達成！(全站 108 頁清點完畢)
  |-- Step 1.1: Sophie (Owner)     --> [x] 43 頁完成
  |-- Step 1.2: Mina (Member)       --> [x] 14 頁完成
  |-- Step 1.3: Allie (Alliance)    --> [x] 27 頁完成
  |-- Step 1.4: Sidney (SignalHub)  --> [x] 12 頁完成
  `-- Step 1.5: Hubie (iHub)        --> [x] 12 頁完成
                    |
                    v
[Phase 2: HQ 全站主控總冊匯總建立] ────────> [x] 已完成！(108 頁全數建冊於本規範第 4 節)
                    |
                    v
[Phase 3: 逐頁單軌派工修整與鐵證驗收] ─────> [ ] 即刻啟動排程！
  `-- 嚴格單軌推進：每次 1 個 Agent 執行 1 個頁面
      優先隊列：各子系統 Top 3 核心接觸點 -> 次要業務頁 -> 邊緣/設定頁
```

---

## 4. 全站 108 頁主控總冊 (Master Page Registry)

### 4.1 Owner 系統 (43 頁 - 負責人: Sophie)
| 編號 | 頁面名稱 | 路由 (Route) | 視圖檔案路徑 | 主要功能 | 現況 | 整修狀態 |
|:---|:---|:---|:---|:---|:---:|:---:|
| OWN-001 | 系統安全登入 | `GET /login` | `resources/views/iot/auth/portal-login.blade.php` | 營運商後台登入入口 | 待整頓 | ✅ 已完成 (Commit 376cd94) |
| OWN-002 | 舊版登入頁（閒置） | 無直接路由 | `resources/views/iot/auth/login.blade.php` | 舊版登入視圖（待清理） | 待整頓 | ⏳ 待排程 |
| OWN-003 | 訪問許可申請 | `GET /register` | `resources/views/iot/auth/register.blade.php` | 新營運商註冊申請表單 | 待整頓 | ⏳ 待排程 |
| OWN-004 | 用戶管理 | `GET /users` | `resources/views/iot/modules/m1/users.blade.php` | 系統用戶 CRUD、狀態切換 | 部分合規 | ⏳ 待排程 |
| OWN-005 | 權限管理 | `GET /permissions` | `resources/views/iot/modules/m1/permissions.blade.php` | 角色與權限分配管理 | 待整頓 | ⏳ 待排程 |
| OWN-006 | 服務訂閱中心 | `GET /subscriptions/status` | `resources/views/iot/modules/m2/status.blade.php` | 訂閱狀態總覽與方案切換 | 已合規 | ⏳ 待排程 |
| OWN-007 | 訂閱級距方案 | `GET /subscriptions/plans` | `resources/views/iot/modules/m2/plans.blade.php` | 級距方案比較與選購 | 已合規 | ⏳ 待排程 |
| OWN-008 | 訂閱管理清單 | `GET /subscriptions/list` | `resources/views/iot/modules/m2/list.blade.php` | Admin 訂閱管理與手動延展 | 已合規 | ⏳ 待排程 |
| OWN-009 | 設備管理 | `GET /devices` | `resources/views/iot/modules/m3/devices.blade.php` | 設備列表、QR 掃碼綁定 | 部分合規 | ⏳ 待排程 |
| OWN-010 | 設備分組 | `GET /devices/groups` | `resources/views/iot/modules/m3/groups.blade.php` | 設備分組管理與批次操作 | 待整頓 | ⏳ 待排程 |
| OWN-011 | 參數模板 | `GET /devices/parameter-templates` | `resources/views/iot/modules/m3/parameter-templates.blade.php` | 設備參數模板預設與套用 | 待整頓 | ⏳ 待排程 |
| OWN-012 | 設備索引 | `GET /devices/index` | `resources/views/iot/modules/m3/index.blade.php` | 設備索引概覽（輔助視圖） | 待整頓 | ⏳ 待排程 |
| OWN-013 | 場地管理 | `GET /venues` | `resources/views/iot/modules/m4/venues.blade.php` | 場地 CRUD、設備關聯管理 | 部分合規 | ⏳ 待排程 |
| OWN-014 | 場地統計 | `GET /venues/stats` | `resources/views/iot/modules/m4/stats.blade.php` | 場地營運數據統計分析 | 待整頓 | ⏳ 待排程 |
| OWN-015 | 分成提案 | `GET /profit-sharing/proposals` | `resources/views/iot/modules/m4/profit-sharing-proposals.blade.php` | 利潤分成提案建立與審批 | 待整頓 | ⏳ 待排程 |
| OWN-016 | 分成批次提案 | `GET /profit-sharing/proposals/batch` | `resources/views/iot/modules/m4/profit-sharing-proposals-batch.blade.php` | 批次分成提案建立 | 待整頓 | ⏳ 待排程 |
| OWN-017 | 通知中心 | `GET /notifications` | `resources/views/iot/modules/m5/notifications.blade.php` | 系統通知列表與管理 | 部分合規 | ⏳ 待排程 |
| OWN-018 | LINE 通知綁定 | `GET /notifications/bot` | `resources/views/iot/modules/m5/bot.blade.php` | LINE Bot 綁定與通知設定 | 已合規 | ⏳ 待排程 |
| OWN-019 | 通知日誌 | `GET /notifications/logs` | `resources/views/iot/modules/m5/logs.blade.php` | 通知發送歷史日誌查詢 | 已合規 | ⏳ 待排程 |
| OWN-020 | 營運看板 | `GET /statistics/dashboard` | `resources/views/iot/modules/m6/dashboard.blade.php` | 營運核心數據總覽 | 已合規 | ⏳ 待排程 |
| OWN-021 | 快捷儀表板 | `GET /dashboard/quick` | `resources/views/iot/modules/m6/quick-dashboard.blade.php` | 精簡版營運數據快覽 | 部分合規 | ⏳ 待排程 |
| OWN-022 | 報表列表 | `GET /statistics/reports` | `resources/views/iot/modules/m6/reports.blade.php` | 統計報表列表與篩選 | 部分合規 | ⏳ 待排程 |
| OWN-023 | 報表詳情 | `GET /statistics/reports/{id}` | `resources/views/iot/modules/m6/report-detail.blade.php` | 單筆報表明細檢視 | 部分合規 | ⏳ 待排程 |
| OWN-024 | 結算單管理 | `GET /settlements/statements` | `resources/views/iot/modules/m7/statements.blade.php` | 結算單列表與狀態管理 | 已合規 | ⏳ 待排程 |
| OWN-025 | 結算單詳情 | `GET /settlements/{id}` | `resources/views/iot/modules/m7/settlement-detail.blade.php` | 單筆結算明細檢視操作 | 已合規 | ⏳ 待排程 |
| OWN-026 | 銀行資訊 | `GET /settlements/bank` | `resources/views/iot/modules/m7/bank.blade.php` | 線下結算銀行帳戶管理 | 已合規 | ⏳ 待排程 |
| OWN-027 | 結算 PDF 模板 | Service 調用 | `resources/views/iot/modules/m7/settlement-pdf.blade.php` | 結算單 PDF 匯出模板 | 待整頓 | ⏳ 待排程 |
| OWN-028 | 月結帳單 | `GET /billing/invoices` | `resources/views/iot/modules/m8/invoices.blade.php` | 月結帳單與繳費歷史 | 已合規 | ⏳ 待排程 |
| OWN-029 | 帳單續約 | `GET /billing/renewals` | `resources/views/iot/modules/m8/renewals.blade.php` | 帳單續約管理 | 已合規 | ⏳ 待排程 |
| OWN-030 | 續費審核 | `GET /admin/billing/approval` | `resources/views/iot/modules/m8/admin-approval.blade.php` | Admin 續費申請審核 | 已合規 | ⏳ 待排程 |
| OWN-031 | 警報中心 | `GET /alerts` | `resources/views/iot/modules/m9/alerts.blade.php` | 即時警報 feed 與處理 | 待整頓 | ✅ 已完成 (Commit f5f4bf9) |
| OWN-032 | 全局設定 | `GET /settings` | `resources/views/iot/modules/m9/settings.blade.php` | 系統全局參數設定 | 待整頓 | ⏳ 待排程 |
| OWN-033 | 信號設定檔 | `GET /signal-hub/profiles` | `resources/views/iot/modules/m10/profiles.blade.php` | SignalHub 設定檔管理 | 已合規 | ⏳ 待排程 |
| OWN-034 | 設定檔腳位 | `GET /signal-hub/profiles/{id}/pins` | `resources/views/iot/modules/m10/pins.blade.php` | 腳位映射設定 | 待整頓 | ⏳ 待排程 |
| OWN-035 | 設定檔統計 | `GET /signal-hub/profiles/{id}/stats` | `resources/views/iot/modules/m10/stats.blade.php` | 信號統計數據 | 待整頓 | ⏳ 待排程 |
| OWN-036 | Webhook 測試 | `GET /signal-hub/test-webhook/{token}` | `resources/views/iot/modules/m10/test-webhook.blade.php` | Webhook 推送測試工具 | 待整頓 | ⏳ 待排程 |
| OWN-037 | 信號投遞紀錄 | `GET /signal-hub/deliveries` | `resources/views/iot/modules/m10/deliveries.blade.php` | 信號投遞歷史紀錄 | 待整頓 | ⏳ 待排程 |
| OWN-038 | Webhook 推送設定 | `GET /signal-hub/webhooks` | `resources/views/iot/modules/m10/webhooks.blade.php` | Webhook 端點管理 | 部分合規 | ⏳ 待排程 |
| OWN-039 | V9 系統門戶 | `GET /portal` | `resources/views/iot/portal.blade.php` | 登入後門戶、模組導航 | 部分合規 | ⏳ 待排程 |
| OWN-040 | 帳戶設定 | `GET /profile` | `resources/views/iot/profile.blade.php` | 個人資料與銀行資訊管理 | 部分合規 | ⏳ 待排程 |
| OWN-041 | 即時監控 | `GET /realtime` | `resources/views/iot/realtime.blade.php` | 設備即時狀態監控 WS | 部分合規 | ⏳ 待排程 |
| OWN-042 | 測試直播 | `GET /testlivestream` | `resources/views/iot/testlivestream.blade.php` | 設備直播串流測試頁 | 待整頓 | ⏳ 待排程 |
| OWN-043 | 歡迎頁 | `GET /` | `resources/views/welcome.blade.php` | 平台行銷首頁 | 待整頓 | ⏳ 待排程 |

### 4.2 Member 系統 (14 頁 - 負責人: Mina)
| 編號 | 頁面名稱 | 路由 (Route) | 視圖/元件檔案路徑 | 主要功能 | 現況 | 整修狀態 |
|:---|:---|:---|:---|:---|:---:|:---:|
| MEM-001 | 玩家登入頁 | `GET /` (login) | `welcome.blade.php` + `welcome-app.js` | LINE 登入入口、品牌展示 | 待整頓 | ⏳ 待排程 |
| MEM-002 | 玩家儀表板/大廳 | `GET /` (dashboard) | `welcome.blade.php` + `welcome-app.js` | 代幣/彩票餘額、快捷入金 | 待整頓 | ✅ 已完成 (Commit d58e5c8) |
| MEM-003 | QR Code 掃碼器 | `GET /` (scanner) | `welcome.blade.php` + `welcome-app.js` | 掃碼 iHub 綁定流程 | 部分合規 | ⏳ 待排程 |
| MEM-004 | 交易歷史紀錄 | `GET /` (history) | `welcome.blade.php` + `welcome-app.js` | 會員代幣/彩票明細分頁 | 待整頓 | ⏳ 待排程 |
| MEM-005 | 儲值機兌換流程 | `GET /` (exchange) | `welcome.blade.php` + `welcome-app.js` | 紙鈔入金進度、Escrow | 待整頓 | ⏳ 待排程 |
| MEM-006 | 隱私權說明 Modal | `GET /` (modal) | `resources/views/welcome.blade.php` | 底部彈出服務與隱私說明 | 部分合規 | ⏳ 待排程 |
| MEM-007 | 遊戲機台遊玩頁 | `GET /m/play` | `play.blade.php` + `play-app.js` | 開分/洗分/餘額即時同步 | 待整頓 | ✅ 已完成 (Commit 462b974) |
| MEM-008 | 服務訂閱中心 | `GET /venue/subscriptions` | `resources/views/venue/subscriptions.blade.php` | 場館方案訂閱管理 | 待整頓 | ⏳ 待排程 |
| MEM-009 | 設備清單即時監控 | `GET /venue/devices` | `resources/views/venue/devices.blade.php` | 場館設備狀態監控 | 待整頓 | ⏳ 待排程 |
| MEM-010 | 帳單與繳費 | `GET /venue/billing` | `resources/views/venue/billing.blade.php` | 場館帳單與繳費紀錄 | 待整頓 | ⏳ 待排程 |
| MEM-011 | Kiosk 工程測試面板 | `GET /engineering/kiosk` | `resources/views/engineering/kiosk.blade.php` | 儲值機調試、Signal Flow | 部分合規 | ⏳ 待排程 |
| MEM-012 | 隱私權政策 | `GET /privacy` | `resources/views/privacy.blade.php` | 完整條文頁面 | 已合規 | ⏳ 待排程 |
| MEM-013 | 服務條款 | `GET /terms` | `resources/views/terms.blade.php` | 完整條文頁面 | 已合規 | ⏳ 待排程 |
| MEM-014 | SMS 測試工具 | `GET /test-sms` | `resources/views/test_sms.blade.php` | 簡訊發送測試工具 | 待整頓 | ⏳ 待排程 |

### 4.3 Alliance 系統 (27 頁 - 負責人: Allie)
| 編號 | 頁面名稱 | 路由 (Route) | 視圖檔案路徑 | 主要功能 | 現況 | 整修狀態 |
|:---|:---|:---|:---|:---|:---:|:---:|
| ALL-001 | 聯盟登入頁 | `GET /login` | `resources/views/auth/login.blade.php` | 代理商/供應商安全登入 | 待整頓 | ⏳ 待排程 |
| ALL-002 | 聯盟總覽儀表板 | `GET /` | `resources/views/dashboard/index.blade.php` | 今日待辦、收益趨勢、核心指標 | 待整頓 | ✅ 已完成 (Commit 8e0a890) |
| ALL-003 | 訂單列表 | `GET /orders` | `resources/views/orders/index.blade.php` | 訂單清單、多維篩選、批次操作 | 待整頓 | ⏳ 待排程 |
| ALL-004 | 新建訂單 | `GET /orders/create` | `resources/views/orders/create.blade.php` | 樹狀 BOM 編輯、夥伴/客戶選擇 | 待整頓 | ⏳ 待排程 |
| ALL-005 | 訂單詳情 | `GET /orders/{order}` | `resources/views/orders/show.blade.php` | 7 步狀態機、設備綁定、結算 | 待整頓 | ✅ 已完成 (Commit b7fcf9d) |
| ALL-006 | 編輯訂單 | `GET /orders/{order}/edit` | `resources/views/orders/edit.blade.php` | 訂單修改、品項增刪 | 待整頓 | ⏳ 待排程 |
| ALL-007 | 出貨單列印 | `GET /orders/{order}/print` | `resources/views/orders/print.blade.php` | 出貨單 PDF 列印、明細計算 | 待整頓 | ⏳ 待排程 |
| ALL-008 | 設備燒錄工作站 | `GET /devices` | `resources/views/devices/burning.blade.php` | 設備燒錄進度、QR 生成、配對 | 待整頓 | ⏳ 待排程 |
| ALL-009 | 出貨整理列表 | `GET /packing` | `resources/views/orders/packing.blade.php` | 待出貨/已出貨列表、進度徽章 | 待整頓 | ⏳ 待排程 |
| ALL-010 | 單筆出貨整理 | `GET /packing/{order}` | `resources/views/orders/packing-show.blade.php` | 品項核對、包裝確認 | 待整頓 | ⏳ 待排程 |
| ALL-011 | 出貨標籤列印 | `GET /packing/{order}/label` | `resources/views/orders/packing-label.blade.php` | 標籤列印視圖 | 待整頓 | ⏳ 待排程 |
| ALL-012 | 客戶列表 | `GET /customers` | `resources/views/customers/index.blade.php` | 場主客戶清單、設備統計 | 待整頓 | ⏳ 待排程 |
| ALL-013 | 結算列表 | `GET /settlements` | `resources/views/settlements/index.blade.php` | 月度結算清單、成本分潤統計 | 待整頓 | ⏳ 待排程 |
| ALL-014 | 結算詳情 | `GET /settlements/{settlement}` | `resources/views/settlements/show.blade.php` | 單筆結算明細、分潤拆解 | 待整頓 | ⏳ 待排程 |
| ALL-015 | 韌體出貨款月結 | `GET /settlements/royalties` | `resources/views/settlements/royalties.blade.php` | 韌體授權費月結報表 | 待整頓 | ⏳ 待排程 |
| ALL-016 | 介紹人佣金月結 | `GET /settlements/referrals` | `resources/views/settlements/referrals.blade.php` | 佣金月結報表、訂單明細 | 待整頓 | ⏳ 待排程 |
| ALL-017 | 技術稅報表 | `GET /settlements/reports/tech-tax` | `resources/views/settlements/tech-tax-report.blade.php` | 技術稅統計報表 (需補建 Blade) | 待整頓 | ⏳ 待排程 |
| ALL-018 | 產品列表 | `GET /products` | `resources/views/products/index.blade.php` | 產品清單、授權費管理 | 待整頓 | ⏳ 待排程 |
| ALL-019 | 新建產品 | `GET /products/create` | `resources/views/products/create.blade.php` | 產品建立、SKU、BOM 組合 | 待整頓 | ⏳ 待排程 |
| ALL-020 | 編輯產品 | `GET /products/{product}/edit` | `resources/views/products/edit.blade.php` | 產品修改、組合管理 | 待整頓 | ⏳ 待排程 |
| ALL-021 | 夥伴列表 | `GET /partners` | `resources/views/partners/index.blade.php` | 代理商/子代理階層管理 | 待整頓 | ⏳ 待排程 |
| ALL-022 | 夥伴詳情 | `GET /partners/{partner}` | `resources/views/partners/show.blade.php` | 夥伴資料、績效分析 | 待整頓 | ⏳ 待排程 |
| ALL-023 | 新建夥伴 | `GET /partners/create` | `resources/views/partners/create.blade.php` | 新增代理商、分潤規則設定 | 待整頓 | ⏳ 待排程 |
| ALL-024 | 編輯夥伴 | `GET /partners/{partner}/edit` | `resources/views/partners/edit.blade.php` | 夥伴資料修改、分潤調整 | 待整頓 | ⏳ 待排程 |
| ALL-025 | 用戶管理 | `GET /users` | `resources/views/users/index.blade.php` | 系統用戶清單、角色管理 | 待整頓 | ⏳ 待排程 |
| ALL-026 | 操作日誌 | `GET /logs` | `resources/views/logs/index.blade.php` | 操作日誌、動作類型篩選 | 待整頓 | ⏳ 待排程 |
| ALL-027 | 個人資料 | `GET /profile` | `resources/views/profile/index.blade.php` | 個人資料、密碼修改 | 待整頓 | ⏳ 待排程 |

### 4.4 SignalHub 系統 (12 頁 - 負責人: Sidney)
| 編號 | 頁面名稱 | 路由 (Route) | 視圖檔案路徑 | 主要功能 | 現況 | 整修狀態 |
|:---|:---|:---|:---|:---|:---:|:---:|
| SIG-001 | 登入頁 | `GET /login` | `resources/views/signal/auth/login-simple.blade.php` | 帳密登入入口 | 待整頓 | ⏳ 待排程 |
| SIG-002 | 登入頁（舊版閒置） | 無直接路由 | `resources/views/signal/auth/login.blade.php` | 舊版視圖（待清理） | 待整頓 | ⏳ 待排程 |
| SIG-003 | 註冊頁 | `GET /register` | `resources/views/signal/auth/register.blade.php` | 申請維運訪問許可 | 待整頓 | ⏳ 待排程 |
| SIG-004 | 機台管理 (Profiles) | `GET /signal-hub/profiles` | `resources/views/signal-hub/profiles.blade.php` | 信號 Profile CRUD、設備指派 | 待整頓 | ✅ 已完成 (Commit 69e6c94) |
| SIG-005 | 腳位映射設定 | `GET /signal-hub/profiles/{id}/pins` | `resources/views/signal-hub/pins.blade.php` | ESP32-S3 GPIO 腳位映射 | 待整頓 | ✅ 已完成 (Commit 645df46) |
| SIG-006 | 統計規則 | `GET /signal-hub/profiles/{id}/stats` | `resources/views/signal-hub/stats.blade.php` | 統計公式規則定義管理 | 待整頓 | ⏳ 待排程 |
| SIG-007 | 合作推送 (Webhooks) | `GET /signal-hub/webhooks` | `resources/views/signal-hub/webhooks.blade.php` | Webhook 端點管理、測試發送 | 待整頓 | ⏳ 待排程 |
| SIG-008 | Webhook 測試端點 | `GET /signal-hub/test-webhook/{token}` | `resources/views/signal-hub/test-webhook.blade.php` | 外部接收端 payload 模擬 | 待整頓 | ⏳ 待排程 |
| SIG-009 | 開洗分紀錄 | `GET /signal-hub/deliveries` | `resources/views/signal-hub/deliveries.blade.php` | 信號投遞紀錄、重試監控 | 待整頓 | ⏳ 待排程 |
| SIG-010 | 機台測試 (模擬器) | `GET /signal-hub/simulator` | `resources/views/signal-hub/simulator.blade.php` | GPIO 信號模擬硬體測試 | 待整頓 | ⏳ 待排程 |
| SIG-011 | 開洗分規格書 | `GET /signal-hub/guide` | `resources/views/signal-hub/guide.blade.php` | WAW-USS API 規格指南 | 待整頓 | ⏳ 待排程 |
| SIG-012 | Mock Server Callback | `GET /mock/callback` | `resources/views/signal-hub/mock-callback.blade.php` | 遊戲商回調接收日誌查看 | 待整頓 | ⏳ 待排程 |

### 4.5 iHub 系統 (12 頁 - 負責人: Hubie)
| 編號 | 頁面名稱 | 路由/進入方式 | 檔案路徑 | 主要功能 | 現況 | 整修狀態 |
|:---|:---|:---|:---|:---|:---:|:---:|
| HUB-001 | 兌換待機主畫面 | `/` (idle) | `index.html` §stage-idle | Kiosk 待機、開始兌幣指引 | 待整頓 | ⏳ 待排程 |
| HUB-002 | QR 掃碼配對畫面 | `setState('qr_ready')` | `index.html` §stage-qr_ready | 動態 QR + 5分鐘倒數 | 待整頓 | ⏳ 待排程 |
| HUB-003 | 會員入金互動畫面 | `setState('active')` | `index.html` §stage-active | 會員資訊卡、投幣指引、餘額 | 待整頓 | ✅ 已完成 (Commit f4e4623) |
| HUB-004 | 兌換完成畫面 | `setState('completed')` | `index.html` §stage-completed | 代幣數、餘額、8秒自動返回 | 待整頓 | ⏳ 待排程 |
| HUB-005 | Escrow 確認 Modal | `showEscrow()` | `index.html` #escrow-modal | 紙鈔入帳確認、15秒倒數 | 待整頓 | ⏳ 待排程 |
| HUB-006 | 下一步選擇 Modal | `showNextStepModal()` | `index.html` #next-step-modal | 繼續兌換 / 離開選擇 | 待整頓 | ⏳ 待排程 |
| HUB-007 | 系統錯誤全螢幕 | `showError()` | `index.html` #error-screen | 全螢幕錯誤警告畫面 | 部分合規 | ⏳ 待排程 |
| HUB-008 | 工程日誌 Overlay | `toggleDebugOverlay()` | `index.html` #debug-overlay | Device ID、State、即時 Log | 待整頓 | ⏳ 待排程 |
| HUB-009 | 代幣入帳動畫 Overlay | `triggerBurst()` | `index.html` #burst-overlay | Canvas 粒子爆裂動畫效果 | 部分合規 | ⏳ 待排程 |
| HUB-010 | 測試模式入口 | `/test` | `public/test/index.html` | 開發者測試模式設定 | 部分合規 | ⏳ 待排程 |
| HUB-011 | 紙鈔機模擬器 | `/sim-bill` | `public/sim-bill/index.html` | 投幣控制、WS/SSE 日誌面板 | 部分合規 | ⏳ 待排程 |
| HUB-012 | Kiosk UI 原型設計稿 | 本地靜態檔 | `ihub-kiosk.html` | 純靜態前端原型 (未部署) | 已合規 | ⏳ 待排程 |

---

## 5. Phase 3 逐頁整修派工序列與排程機制 (Execution Order)

為避免亂序，Phase 3 採「單 Agent 單頁面排程隊列」，依核心接觸點與業務重要性優先整修：

### 5.1 第一波核心接觸點 (Wave 1: Top 15 核心高頻頁面) ✅ 全部完成 (2026-10-07)
| 順位 | 編號 | 負責 Agent | 頁面名稱 | 優先理由 |
|:---:|:---|:---|:---|:---|
| 1 | **OWN-001** | Sophie | 營運商後台安全登入 | 營運商門戶首頁，修復 standalone 與 layout 對齊 |
| 2 | **MEM-007** | Mina | 遊戲機台遊玩頁 | 玩家核心遊玩金流頁面，體驗第一線 |
| 3 | **ALL-002** | Allie | 聯盟總覽儀表板 | 代理商日常核心入口，數據密度最高 |
| 4 | **SIG-004** | Sidney | 機台管理 (Profiles) | 信號中心主控頁，Profile 配置入口 |
| 5 | **HUB-003** | Hubie | 會員入金互動畫面 | 玩家線下投幣最長停留介面 |
| 6 | **OWN-031** | Sophie | 警報中心 | 運維核心監控，拔除舊式 @push scripts |
| 7 | **MEM-002** | Mina | 玩家儀表板/大廳 | 玩家登入後第一大廳，餘額與導航門面 |
| 8 | **ALL-005** | Allie | 訂單詳情 | 訂單狀態機與設備綁定核心操作點 |
| 9 | **SIG-005** | Sidney | 腳位映射設定 | USS 開放標準配置頁，採集卡技術樞紐 |
| 10 | **HUB-002** | Hubie | QR 掃碼配對畫面 | 玩家進入兌幣流程第一視覺接觸 | ✅ 已完成 (Commit 4b2eeb3) |
| 11 | **OWN-005** | Sophie | 權限管理 | 系統權限與角色指派安全核心 | ✅ 已完成 (Commit 6a57109) |
| 12 | **MEM-005** | Mina | 儲值機兌換流程 | 紙鈔入金動畫與 Escrow 信任感建立 | ✅ 已完成 (Commit 5102895) |
| 13 | **ALL-003** | Allie | 訂單列表 | 代理商高頻搜尋、篩選與批次操作 | ✅ 已完成 (Commit 06e9a28) |
| 14 | **SIG-009** | Sidney | 開洗分紀錄 | 運維高頻監控、信號投遞與重試 | ✅ 已完成 (Commit 27c2525) |
| 15 | **HUB-005** | Hubie | Escrow 確認 Modal | 入金金額確認與決策防護介面 | ✅ 已完成 (Commit 3377af2) |

---

## 6. 單頁修整標準工單模板與事前防錯規範 (Task Template & Pre-Flight Checklist)

> **最高原則（事前防錯勝於事後駁回）**：
> 指揮官 Joe 嚴格指示——「駁回是問題發生後的補救，每一次派工都必須在工單內事前交代得一清二楚，讓 Agent 在動工前就完全掌握驗收指標與自檢標準，絕不在事後才做懲罰或補救制裁！」
> 因此，HQ 發出的每一張整修工單，**必須強制包含以下「五大事前防錯指引」**：

### 6.1 工單必須內建之事前防錯指引 (Mandatory Pre-Flight Instructions)
1. **明確頁面定位與檔案路徑**：具體指名 Route、Blade/JS 檔案路徑與進入方式。
2. **事前自審檢核清單 (Self-Audit Checklist)**：
   - [ ] **HTTP 200 自測**：修改後必須於終端執行 `curl -I` 或訪問自測，確認為 200 OK，**嚴禁出現 404 / 403 / 500**。
   - [ ] **語法與編譯通過**：PHP 執行 `php -l`，Vue/Vite 執行 build，零錯誤無警告。
   - [ ] **手機端 Padding 鐵律**：頁面最外層、Action Bar、主捲動區的手機左右 padding 必須為 0（僅 `sm:px-5`），禁止與 layout 疊加。
   - [ ] **單一捲動層**：頁面 root 不鎖定固定高度，僅唯一捲動層 `flex-1 overflow-y-auto`。
   - [ ] **自適應雙模式**：寬度 < 640px 自動為卡片，>= 640px 為複合欄表格。
3. **具體修改範例與對齊標準**：隨單附上 `GLOBAL_UI_STANDARDS.md` 對應代碼段，不讓 Agent 憑空猜測。
4. **異常即時分流準則**：
   - 若遇到阻礙當前頁面運行的致命 Bug（如相依套件壞死、後端接口缺失），立即在回報中說明阻礙點，申請分支修復。
   - 若遇到非阻礙之邊緣問題，在回報末尾列為「附帶發現」，由 HQ 收錄至異常待辦池，不私自擴大修改範圍。
5. **標準交卷鐵證格式**：回報必須附上真實終端輸出（`git diff --stat`、HTTP 200 測試輸出、自審勾選）。

---

## 7. 單頁 UI 修整檢驗標準 (Compliance Checklist)
每個頁面修整任務驗收時，必須逐條滿足：
1. **捲動模型**：文件層捲動（Document-level scroll），root 不鎖固定高度，手機自動收合網址列。
2. **Action Bar**：緊貼麵包屑，無重複頁面大標題；左側為統計數據，右側為操作按鈕。
3. **Padding 疊加杜絕**：手機端頁面層左右 padding 為 0（僅 `sm:px-5`），左右留白統一交由 layout `.v9-content-area` 提供。
4. **字體層級**：嚴禁假 class（如 text-smxl 等），按定義採用標準字體大小與粗細。
5. **日期格式**：所有日期顯示採用統一 JS fmt 函式（如 `fmt(d)` -> `26-0929`）。
6. **自適應雙模式**：手機寬度（< 640px）自動轉為卡片清單，桌機（>= 640px）採用複合欄表格。
7. **複合欄標準**：名稱+ID、起訖+剩餘天數、主數值+細項上下排複合，節省橫向空間。
8. **操作按鈕**：不超過 4 個文字按鈕，多於者採用圖示按鈕；狀態徽章配色語義統一。
9. **空間榨取**：卡片與表格不加額外 mx-，滿版區塊使用負 margin 抵銷。
10. **PWA standalone**：確保支援 standalone 模式以移除網址列。



---

## 8. 異常與問題待辦池 (Issue & Exception Backlog)

> **處理原則**：記錄推進過程中發現之非阻塞問題，當前任務全數完成並驗收後，再集中評估處理；若為阻塞問題，分支解決後在此記錄閉環日誌。

| 記錄編號 | 關聯頁面 / Agent | 問題描述 | 嚴重性 (阻塞/非阻塞) | 處理狀態 | 備註 / 解決日誌 |
|:---|:---|:---|:---:|:---:|:---|
| ISS-001 | ALL-017 / Allie | `tech-tax-report.blade.php` 實體檔案缺失 (Route 與 Controller 存在) | 非阻塞 (暫未訪問) | 待排程 | 整頓 ALL-017 時補建視圖 |
| ISS-002 | OWN-002 / Sophie | `login.blade.php` 疑似為廢棄舊版視圖 | 非阻塞 (無路由) | 待排程 | 建議後續安全清理或歸檔 |
| ISS-003 | SIG-002 / Sidney | `login.blade.php` 舊版視圖無路由引用 | 非阻塞 (無路由) | 待排程 | 建議整頓認證模組時評估移除 |
| ISS-004 | layouts/auth.blade.php / Sophie | 發現 text-smxl, text-smsss 假 class | 非阻塞 (register 佈局) | 待排程 | 整頓註冊頁時一併修正 |
| ISS-005 | iHub 部署腳本 / Hubie | 遠端 nginx root 指向 dist/，waw deploy rsync 目標路徑需優化 | 非阻塞 (部署設定) | 待排程 | 建議後續調整 deploy manifest 避免手動 rsync |
| ISS-006 | OWN-031 / Sophie | 原 alerts.blade.php 的 @push 缺少 @endpush（Blade 標籤未閉合 bug）| 非阻塞 (已修復) | ✅ 本次整頓已順帶修復 | 移除 @push 即解決 |
| ISS-007 | MEM-001/004/005 / Mina | welcome.blade.php login/history/exchange 區塊仍有約 10 處 text-[9px]/text-[10px] 假 class | 非阻塞 | 待排程 | 整頓各自視圖時一併修正 |
| ISS-008 | SIG-009 / Sidney | deliveries.blade.php 大量 cyan 色系（16 處），其他 SIG 頁已改 sky，此頁尚未跟進 | 非阻塞 | 待排程 | 建議 SIG Wave 2 統一色系遷移 |
| ISS-009 | SIG-009 / Sidney | deliveries.blade.php L130 使用 text-[10px] 非標準假 class，建議改為 text-xs | 非阻塞 | 待排程 | Wave 2 整頓時修正 |
| ISS-010 | SIG-009 / Sidney | deliveries.blade.php L191 Modal 容器用 rounded-2xl，§7 標準為 rounded-xl | 非阻塞 | 待排程 | Wave 2 整頓時統一 |
| ISS-011 | iHub / Hubie | index.html L1450/L1452：.session-progress 與 #session-timeout-bar 有 inline style（靜態，JS 無引用），HUB-005 工單範圍外漏掉 | 非阻塞 | 待排程 | Wave 2 iHub 整頓時一併清除，移至 .session-progress / #session-timeout-bar CSS |

---

---

### 5.2 第二波全站掃蕩 (Wave 2: 粗調，2026-10-07) ✅ 全部完成

**策略**：批次派發，每個 Agent 一次處理所有剩餘頁面，粗調（清除 inline style）後再安排細調。

| Agent | 工單 | 頁面數 | 派發時間 | 狀態 |
|:---|:---|:---:|:---|:---|
| Sophie (Owner) | TASK_UI_OWN_WAVE2 | 10 頁 | 2026-10-07 05:42 | ✅ 完成 (Commit 3592c97) |
| Allie (Alliance) | TASK_UI_ALL_WAVE2 | 14 頁 | 2026-10-07 05:42 | ✅ 完成 (Commit f6cbb56) |
| Mina (Member) | TASK_UI_MEM_WAVE2 | 5 頁 | 2026-10-07 05:42 | ✅ 完成 (Commit ce4339f) |
| Sidney (SignalHub) | TASK_UI_SIG_WAVE2 | 13 頁審查與修復 | 2026-10-07 05:42 | ✅ 完成 (Commit 08fd48b) |
| Hubie (iHub) | TASK_UI_HUB_WAVE2 | ISS-011 修復 + sim-bill | 2026-10-07 05:44 | ✅ 完成 (Commit 1819f0c) |

