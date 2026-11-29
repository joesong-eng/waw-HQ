# Hware 韌體與分發審核整改與派工執行計畫書（SSOT）

**總指揮**：vHQ（現場開發總指揮）  
**審核者**：Joe（指揮官）  
**審核依據**：`REPORT_HWARE_20261127.md`（Audit / Shannie）  
**日期**：2026-11-26  
**目標專案**：
- Alliance (`ali.tg25.win` / `yd16`) 分發端點
- Fio 兌幣卡 (`PROJECT/IOTkiosk_v0`)
- Coli 採集卡 (`PROJECT/IOTwawS3`)

---

## 一、審核總體定案與發現清單

經 Audit（Shannie）對 Fio、Coli 源碼（合計 1.3 萬行）與公網分發節點進行全量比對與線上驗證，確認待處置項目計有 **2 項 P1 + 6 項 P2**：

### 1.1 🟡 P1 級重大風險（智財洩漏與機台變磚）
| 編號 | 項目 | 類型 | 影響範圍 | 具體事實與根本原因 |
|:---|:---|:---|:---|:---|
| **HW-P1-01** | 核心韌體分發端點全網公開匿名下載 | 智財外洩 | Alliance (`ali.tg25.win`) | `ali.tg25.win/api/firmware-proxy?project=IOTkiosk` 無需登入與憑證，公網可直接下載 1.29MB 二進制韌體；`hware.tg25.win/api/version.json` 公開暴露完整韌體 URL。違反 hware-3-1 核心門禁原則。 |
| **HW-P1-02** | A/B OTA 缺失啟動失敗自動回滾 | 系統容錯 | Fio & Coli 韌體 | Fio 與 Coli 的 `ota_service.c` 均未實作 ESP-IDF 的 `esp_ota_mark_app_valid_cancel_rollback`。若 OTA 新版韌體崩潰或 boot loop，無法自動回滾至 A 區穩定版，會導致設備卡死變磚。 |

---

### 1.2 🟢 P2 級整改（時序校準與硬體監控）
| 編號 | 項目 | 類型 | 責任人 | 處置方式 |
|:---|:---|:---|:---|:---|
| **HW-P2-01** | Fio 紙鈔機斷線告警為雙閃非紅燈恆亮 | 規格對齊 | Fio | 現行採雙閃警告，且 status 內帶錯誤碼；確認是否需獨立 fault MQTT topic。 |
| **HW-P2-02** | Fio UART handshake 時序確認 | 邏輯校驗 | Fio | 實機確認開機 handshake 是否會導致未連網前提前 enable 紙鈔機。 |
| **HW-P2-03** | Coli 脈寬門檻持續時間 | 訊號過濾 | Coli | 對照 HQ 最新脈寬標準，確認 >20ms 判定邏輯。 |
| **HW-P2-04** | Coli 異常脈衝 activity_monitor 未掛載 | 程式啟動 | Coli | `app_main` 中補上 `gpio_hal_start_activity_monitor` 啟動調用。 |
| **HW-P2-05** | 韌體 manifest 缺少 SHA256 欄位 | 資料完整 | Allie/Fio/Coli | manifest 補齊官方 SHA256 數位雜湊，生產 version.json 追平源碼 2.0.5。 |
| **HW-P2-06** | Coli Q1 離線補傳機制 | 功能演進 | Coli | 依共識排入未來專案 OTA，不列入本次阻塞項。 |

---

## 二、修改派工與執行 4 步閉環計畫

```
[Phase 1] 分發端點門禁收斂 (Allie) ──> ali.tg25.win /api/firmware-proxy 加上 Token 守衛
          │
[Phase 2] 韌體 OTA 回滾安全網 (Fio/Coli) ─> ota_service.c 補齊 ESP-IDF 標準 rollback 確認
          │
[Phase 3] HQ 獨立審核與代碼推送 ───────> Code Review + Git Push origin main
          │
[Phase 4] 生產部署與實機阻斷驗收 ───────> waw deploy allie 至 yd16，實測匿名下載返回 403
```

### 步驟 1：Phase 1 — 韌體分發門禁收斂（派工 Allie）
- **執行者**：Allie（Alliance 負責人）
- **目標站點**：`ali.tg25.win` (`yd16`)
- **工單檔案**：`.taskflow/allie/inbox/TASK_ALLIE_LOCK_FIRMWARE_PROXY_AUTH.md`
- **任務要點**：
  1. `routes/web.php`：將 `/api/firmware-proxy` 移出公開路由，加上專屬金鑰認證或僅限授權登入之產線燒錄節點。
  2. 非授權來源訪問直接回傳 **403 Forbidden**，並寫入安全探測日誌。
  3. 產線燒錄視圖（`burning.blade.php` / `AllianceBurning.js`）同步帶入授權金鑰。

### 步驟 2：Phase 2 — 韌體 OTA 自動回滾安全網（派工 Fio & Coli）
- **執行者**：Fio & Coli（韌體負責人）
- **工作目錄**：`PROJECT/IOTkiosk_v0` 與 `PROJECT/IOTwawS3`
- **任務要點**：
  1. 引入 ESP-IDF 官方回滾機制，在 `ota_service.c` 於新韌體首次開機確認自檢正常後，呼叫 `esp_ota_mark_app_valid_cancel_rollback()`。
  2. 在未確認前若觸發異常重啟，由 bootloader 自動倒回前一有效分區。
  3. Coli 同步在 `app_main` 啟動掛載 `activity_monitor`。

### 步驟 3：Phase 3 — HQ 獨立審查與推送
- **執行者**：vHQ
- **驗收要件**：審核各端代碼 diff，確認無安全盲區，push 至 GitHub。

### 步驟 4：Phase 4 — 生產標準部署與複驗
- **執行者**：vHQ
- **操作指令**：`./waw deploy allie`
- **驗收指標**：公網未認證執行 `curl -I https://ali.tg25.win/api/firmware-proxy?project=IOTkiosk` 精準返回 **403 Forbidden**。
