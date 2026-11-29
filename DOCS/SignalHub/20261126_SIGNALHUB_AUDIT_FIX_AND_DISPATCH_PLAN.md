# SignalHub 審核整改與派工執行計畫書（SSOT）

**總指揮**：vHQ（現場開發總指揮）  
**審核者**：Joe（指揮官）  
**審核依據**：
1. `REPORT_SIGNALHUB_20261126.md`（初審抽樣，覆蓋率 ~78%）
2. `REPORT_SIGNALHUB_DEEP_20261126.md`（深度補充審核，69 條需求 × 全代碼 5,199 行全量對照，覆蓋率 ~100%）
3. Joe 與 Shannie 討論定案之最終共識
**日期**：2026-11-26  
**目標專案**：SignalHub (`signal.tg25.win`)  
**本機路徑**：`/home/ubuntu/WaW/PROJECT/SignalHub`  
**生產主機**：`yd174` (`129.153.116.174`) / `/www/wwwroot/signal.tg25.win`

---

## 一、審核總體定案與發現清單

經 Joe 與 Shannie 全面複檢與證偽，排除無效虛警與藍圖矛盾後，確認需要執行處置的事項共計 **2 項 P1 + 5 項 P2**：

### 1.1 🟡 P1 級修復（高優先級，安全與租戶隔離）
| 編號 | 項目 | 類型 | 影響範圍 | 具體事實與根本原因 |
|:---|:---|:---|:---|:---|
| **SG-P1-01** | 生產環境 `APP_DEBUG=true` 暴露 | 運維組態 | 生產主機 (`yd174`) | `yd174:/www/wwwroot/signal.tg25.win/.env` 為 true，遇 500 錯誤直接對公網暴露堆疊、環境變數與 DB 連線字串。 |
| **SG-P1-02** | `renameProfile` 跨租戶越權漏洞 | 代碼安全 | 業務代碼 (Sidney) | `SignalHubController.php:177` 使用裸 `SignalProfile::findOrFail($id)`，未加 `forOwner` 作用域。實測任何登入用戶均可改名他人機台配置。 |

---

### 1.2 🟢 P2 級整改（代碼健壯性、資安收斂與清理）
| 編號 | 項目 | 類型 | 責任人 | 處置方式 |
|:---|:---|:---|:---|:---|
| **SG-P2-01** | 同步 HTTP 200 回執點數驗簽缺失 | 代碼安全 | Sidney | `SignalWebhookDelivery::markAsSuccess()` 接收第三方 HTTP 200 回執解析點數時，補上 HMAC 驗簽檢查（比照非同步 callback-ack 雙軌驗簽標準）。 |
| **SG-P2-02** | 測試端點未登入回 500 錯誤 | 異常處理 | Sidney | `routes/api.php` 的 `/test-endpoint/generate` 缺乏 auth 守衛，直接呼叫 `auth()->user()->effectiveOwnerId()` 致 500。加上登入中間件或未登入回傳 401。 |
| **SG-P2-03** | 前端弱隨機數產生 HMAC Secret | 資安收斂 | Sidney | `webhooks.blade.php:642` 採用 `Math.random()` 生成密鑰，改為呼叫後端安全隨機 API 或以前端原生 `window.crypto.getRandomValues` 生成。 |
| **SG-P2-04** | 全站 Controller 裸 `findOrFail` 排查 | 防禦修補 | Sidney | 排查 `SignalHubWebController.php:27, 37` 等處之 `SignalProfile::findOrFail($id)`，補齊 owner 隔離檢查。 |
| **SG-P2-05** | 根目錄測試路由殘留清理 | 代碼整潔 | Sidney | 清理 `routes/web.php:7` 孤立於 domain group 外之 `Route::get('/test', ...)` 路由。 |

---

### 1.3 澄清與不需改動項（證偽與定案結論）
1. **弱預設 Token（已證偽無攻擊面）**：本機 commit `c02728a` 已移除，生產環境實際由 `INFRA_INTERNAL_KEY` 驗證，本次隨部署同步即可。
2. **重試排程（0/3/6s vs 指數退避）**：經確認，0/3/6s 為機台開洗分即時特化邏輯，程式碼維持現行穩定邏輯，改由 vHQ 修正藍圖文字對齊代碼。
3. **超時告警「10s」文案**：順手由 Sidney 對齊為實際超時重試說明。
4. **訂閱開關 `SUBSCRIPTION_ENFORCE`**：現況維持預設放行，待商業收費策略拍板後再議。

---

## 二、修改派工與執行 4 步閉環計畫

- **Phase 1** 現場運維止血 (vNana) ──> 即刻關閉 yd174 生產 APP_DEBUG
- **Phase 2** 代碼修復派工 (Sidney) ──> 修復 P1 越權 + P2 代碼安全 (Git Commit)
- **Phase 3** HQ 獨立驗收與推送 (vHQ) ──> 本地 Code Review + Push GitHub
- **Phase 4** 生產標準部署與複驗 ───> waw deploy signalhub 至 yd174 閉環驗收

### 步驟 1：Phase 1 — 生產環境即刻止血（運維面）
- **執行者**：vNana（雲端主機總管）
- **目標主機**：`yd174` (`129.153.116.174`)
- **操作指令**：
  ```bash
  ssh yd174 "sed -i 's/^APP_DEBUG=true/APP_DEBUG=false/' /www/wwwroot/signal.tg25.win/.env && cd /www/wwwroot/signal.tg25.win && php artisan config:clear"
  ```
- **驗收指標**：
  - `grep "^APP_DEBUG" /www/wwwroot/signal.tg25.win/.env` 為 `APP_DEBUG=false`。
  - 公網訪問觸發未捕獲錯誤時不再返回 call stack。

---

### 步驟 2：Phase 2 — Sidney 代碼修改派工（工程面）
- **執行者**：Sidney（SignalHub 工程負責人）
- **工作目錄**：`/home/ubuntu/WaW/PROJECT/SignalHub`
- **派工工單**：`TASK_SIDNEY_FIX_P1_RENAME_AUTH_AND_P2_SECURITY`
- **具體任務項目**：
  1. **修復 P1 越權**：
     - `app/Http/Controllers/Api/V9/SignalHubController.php:177`：改為 `$profile = $this->findOwnedProfile($id);`
  2. **全面收斂裸 `findOrFail`**：
     - `app/Http/Controllers/Web/SignalHubWebController.php`：檢核機台展示路由，補上當前登入使用者的 owner 檢查。
  3. **修復測試端點未登入 500**：
     - `routes/api.php`：將 `/test-endpoint/generate` 移入需要登入認證的 middleware 群組，未登入回傳 401。
  4. **修復前端弱隨機數**：
     - `resources/views/signal-hub/webhooks.blade.php:642`：改用 `window.crypto.getRandomValues` 或後端 Token 端點生成 HMAC 密鑰。
  5. **同步回執驗簽加固**：
     - `app/Models/SignalWebhookDelivery.php:markAsSuccess()`：同步取回點數時校驗簽章。
  6. **代碼清理**：
     - 移除 `routes/web.php:7` 孤立的 `/test` 路由。
     - 微調 `SignalNotificationService` 告警文案文字。
- **提交規範**：在 `PROJECT/SignalHub` 提交 atomic commit，附上 `git diff --stat`，透過 `waw-report` 提交成果回報。

---

### 步驟 3：Phase 3 — vHQ 獨立驗收與代碼推送（指揮面）
- **執行者**：vHQ
- **驗收要件**：
  1. 完整審查 Sidney 的回報與 `git diff`。
  2. 檢查無越權漏洞、無硬編碼。
  3. 審核通過後，由 vHQ 將本地積存的 commits（包含安全修復 `c02728a` 及 Sidney 新 commit）統一 push 至 GitHub：
     ```bash
     cd /home/ubuntu/WaW/PROJECT/SignalHub && git push origin main
     ```

---

### 步驟 4：Phase 4 — 生產標準部署與實機驗收（閉環面）
- **執行者**：vHQ
- **部署指令**：
  ```bash
  cd /home/ubuntu/WaW && ./waw deploy signalhub
  ```
- **yd174 實機驗收重點**：
  1. 跨租戶改名測試：以審核帳號 PATCH 非所屬 profile，必須精準返回 **404 或 403**，不可改名成功。
  2. 未登入訪問測試端點：返回 401，不再觸發 500。
  3. Webhook 流程回歸：profiles、webhooks、deliveries 各 API 與頁面 200 OK。
  4. 驗收合格後更新 `WAR_ROOM.md` 並將工單歸檔結案。
