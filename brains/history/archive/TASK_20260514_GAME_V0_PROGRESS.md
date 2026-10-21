# game_v0 開發進度追蹤

> **時間**：2026-05-14  
> **狀態**：即將完成，等待 Mina 最終驗證

---

## 📋 任務派發時間線

### 第一次派發（可行性報告）

**05:15:29** - HQ 派發任務給 Ina（Infra 層）
**05:15:53** - HQ 派發任務給 Mina（Member 層）
**05:16:07** - HQ 派發任務給 Coli（IOTwawS3 韌體）

---

## 📊 各 Agent 執行狀態

### ✅ Coli (IOTwawS3 韌體) - 已完成並部署

**時間線**：
- **05:40:16** - 回報實作完成（可行性報告 + 實作一起完成）
- **06:43:27** - 編譯驗證完成 ✅
- **07:00:04** - 韌體 v1.0.18 部署完成 ✅

**修改內容**：
- 硬體對齊：PIN_IN3/PIN_IN4 移至 GPIO 1/2（避開 USB 衝突）
- 實作邏輯：GPIO 2 電平變化偵測，200ms debounce
- MQTT 發布：`device/{chip_id}/activity` { "timestamp": unix_ts } (QoS 0)
- 建立 `HARDWARE_NOTES.md` 記錄硬體配置

**編譯驗證**：
- 指令：`pio run -e esp32-s3-devkitc-1`
- 結果：✅ SUCCESS
- 固件大小：1,117,373 bytes
- 記憶體佔用：RAM 11.6% / Flash 35.5%

**部署狀態**：
- Git Push：✅ SUCCESS (Commit: `39107a7`)
- 自動化流程：已觸發 GitHub Actions
- 版本號：v1.0.18

**HQ 審核**：✅ 驗收通過

**狀態**：✅ 完成

---

### ✅ Ina (Infra) - 已完成所有任務

**時間線**：
- **05:43:23** - 提交可行性報告
- **05:51:54** - HQ 審核通過 ✅
- **06:40:32** - 回報 Infra 層實作完成並部署
- **06:59:59** - 完成 Member DB migration 執行 ✅

**修改內容**：
- **Task A**: 修正 `trigger-pulse` 主題為 `device/{chip_id}/cmd`
- **Task B**: 新增 `POST /api/device/trigger-settle` API
- **Task C**: Listener 訂閱 `device/+/data`，實作 `credit_out` 累計值轉發
- **Task D**: Listener 訂閱 `device/+/activity`，實作保活訊號轉發

**部署驗證**：
- 環境: `141.148.165.50` (Infra)
- 本地 curl 測試通過 ✅
- MQTT 指令下發正常 ✅
- Listener 服務已重啟並加載新配置 ✅

**Migration 執行**：
- ✅ `add_last_activity_at_to_device_sessions`
- ✅ `add_cumulative_amount_to_wallet_transactions`
- ✅ `create_device_orphan_logs_table`
- 狀態：所有 migration 已標記為 Ran (Batch 16)

**狀態**：✅ 完成

---

### ⏳ Mina (Member) - 等待最終驗證

**時間線**：
- **05:41:12** - 提交可行性報告（有 3 個疑問）
- **05:43:48** - 補充可行性報告（疑問已從設計文件找到答案）
- **05:48:01** - 再次補充（仍有 3 個疑問待 HQ 裁決）
- **05:51:47** - HQ 裁決 3 個疑問，審核通過 ✅
- **06:29:41** - 回報實作完成
- **06:43:24** - Git push 完成（commit `ed168a7`）
- **06:43:43** - 發現 creditOut 冷啟動安全性問題，等待 HQ 裁決
- **06:55:38** - 基線邏輯修正完成並 push（commit `c39e592`）✅
- **07:00:xx** - 等待執行 `php artisan optimize:clear` 並驗證部署

**修改內容**：
- **Migrations**:
  - `add_last_activity_at_to_device_sessions`
  - `add_cumulative_amount_to_wallet_transactions`（新增 `cumulative_amount` INT + `chip_id` INDEX）
  - `create_device_orphan_logs_table`
- **Models**: `DeviceSession`, `WalletTransaction` 更新 fillable；新增 `DeviceOrphanLog`
- **DeviceController**:
  - `bind()`: 新增一人一機檢查（只查 device_sessions）
  - `settle()`: 新增 API 呼叫 Infra `trigger-settle`
  - `creditOut()`: 重構為 Delta 計算邏輯，支援 `cumulative_amount`、實作 Orphan Log、**基線邏輯**
  - `activity()`: 新增內部 API 更新 `last_activity_at`
- **Console**: `TimeoutDeviceSessions` 改為 120s 無活動 / 1200s 保底雙門檻

**Commits**：
- `ed168a7` - 原始實作（migrations + controller + console）
- `c39e592` - 基線邏輯修正（creditOut 冷啟動安全性）

**待辦**：
- 執行 `php artisan optimize:clear`
- 驗證部署（首頁、遊戲機頁面、現有功能）
- 回報驗證結果

---

## 🎯 當前待辦事項

### 高優先級

1. ✅ **Coli**: 韌體 v1.0.18 部署完成（07:00:04）
2. ✅ **Ina**: Infra 層實作完成並部署（06:40:32）
3. ✅ **Ina**: Member DB migration 執行完成（06:59:59）
4. ⏳ **Mina**: 執行 `php artisan optimize:clear` 並驗證部署
5. ⏳ **HQ**: 端對端測試（Mina 驗證通過後）

---

## 🚨 新發現的問題與解決

### Mina 發現：creditOut 冷啟動安全性問題（06:43:43）

**問題描述**：
舊機台（已有累計洗分值 100,000）在完成 `game_v0` 遷移後第一次發生洗分事件，此時 `wallet_transactions` 中尚無該 `chip_id` 的 `cumulative_amount` 紀錄。
- 原邏輯：`lastAmount = 0` -> `delta = 100,000` -> **玩家瞬間獲得 10 萬點**

**HQ 裁決**：
- **採用方案 1**：第一筆記錄視為基線，不入帳點數
- **理由**：安全性優先，避免舊機台遷移後瞬間給玩家巨額點數
- **實作**：第一筆記錄 `amount = 0`, `type = 'baseline'`，後續記錄正常計算 Delta

**Mina 實作**（06:55:38）：
- Commit: `c39e592`
- 邏輯：第一次上報建立 baseline 記錄，不增加點數
- Model 更新：新增 `TYPE_BASELINE = 'baseline'` 常數
- 狀態：✅ 完成

---

## 📚 HQ 裁決記錄

### Mina 的 3 個疑問裁決（05:51:47）

**疑問 1（任務 B - cumulative_amount 寫入方式）**：
- 裁決：直接用 `WalletTransaction::create()` 寫入，不改 `deposit()` 簽名
- 理由：避免影響其他流程（kiosk 兌幣、充值等）

**疑問 2（任務 E - Infra API 依賴）**：
- 裁決：Member 端先實作，Infra 未就緒時回 503
- 部署順序：Ina → Mina

**疑問 3（任務 F - 查詢條件）**：
- 裁決：條件是 `chip_id`（跨 session 的里程表累計值），不是 `session_id`
- 查詢邏輯：`WalletTransaction::where('chip_id', $chip_id)->whereNotNull('cumulative_amount')->latest()->first()`

---

## 🔄 實際部署順序

1. ✅ **Coli** (05:40:16): 韌體實作完成 → (06:43:27) 編譯驗證 → (07:00:04) v1.0.18 部署
2. ✅ **Ina** (05:43:23): 可行性報告 → (06:40:32) Infra 層部署 → (06:59:59) Member migration 執行
3. ⏳ **Mina** (05:41:12): 可行性報告 → (06:29:41) 實作完成 → (06:55:38) 基線邏輯修正 → (07:00:xx) 等待最終驗證
4. ⏳ **HQ**: 端對端測試

---

## 📝 教訓與觀察

### 🌟 亮點

1. **Mina 主動發現安全性問題**：
   - 在實作完成後，主動思考冷啟動場景
   - 發現舊機台遷移後可能給玩家巨額點數的風險
   - 提出 3 個解決方案並等待 HQ 裁決
   - 快速修正並 push（12 分鐘內完成）

2. **Ina 主動檢查 Git**：
   - 在執行 migration 前先檢查 Git
   - 發現 Mina 的檔案還沒 push
   - 主動回報並要求 Mina 先 push

3. **Coli 完整的驗證流程**：
   - 可行性報告 + 實作一起完成
   - 編譯驗證、記憶體檢查、腳位衝突檢查
   - 建立 HARDWARE_NOTES.md 記錄硬體配置
   - 主動部署到 GitHub Actions

4. **所有 Agent 正確遵循 SOP**：
   - 先提交可行性報告
   - 等待 HQ 審核通過
   - 才開始實作
   - 正確使用 RFI 協作

### ⚠️ 需改進

1. **Mina 的 Git 流程**（已改進）：
   - 第一次回報「已 Push (commit ef8c2d1)」，但實際上 migration 檔案還沒 push
   - Ina 發現後，Mina 立即修正並 push
   - **建議**：回報前先執行 `git status` 確認所有檔案都已提交

---

## 🎉 成果總結

### 完成的功能

1. **Infra 層**：
   - ✅ MQTT topic 修正
   - ✅ trigger-settle API
   - ✅ Listener 訂閱 device/+/data 和 device/+/activity
   - ✅ 累計值轉發和保活訊號轉發

2. **Member 層**：
   - ✅ 3 個 migration（last_activity_at、cumulative_amount、device_orphan_logs）
   - ✅ 一人一機檢查
   - ✅ settle API
   - ✅ creditOut Delta 計算邏輯（含基線邏輯）
   - ✅ activity API
   - ✅ Session 超時排程（120s 無活動 / 1200s 保底）

3. **韌體層**：
   - ✅ GPIO IN4 活動偵測
   - ✅ 200ms debounce
   - ✅ MQTT activity 發布
   - ✅ v1.0.18 部署

### 安全性改進

- ✅ 冷啟動基線邏輯（避免舊機台遷移後給玩家巨額點數）
- ✅ 一人一機檢查（避免玩家同時使用多台機台）
- ✅ Orphan Log 記錄（無 session 時的洗分記錄）

---

**記錄者**：HQ  
**最後更新**：2026-05-14 07:00
