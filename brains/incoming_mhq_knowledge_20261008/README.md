# HQ 知識庫

> **只有 HQ 可寫入。Agent 如需更新，透過 `.taskflow` 向 HQ 提交，由 HQ 審核後寫入。**

---

## 目錄結構

```
brains/knowledge/
├── 01_agent_governance/     # Agent 協作規範（執行、職責、任務路由）
├── 02_technical_standards/  # 技術標準（MQTT、WebSocket、硬體脈衝）
├── 03_system_architecture/  # 系統架構
├── 04_deployment_operations/ # 部署與基礎設施
├── 05_business_flows/       # 業務流程（按域分目錄）
│   ├── kiosk_v0_exchange/            # IOTkiosk_v0 業務域
│   └── game_v0_arcade/             # IOTwawS3 業務域
├── 06_alliance_system/       # Alliance 維護與診斷
├── 07_archive_reference/     # 本機歷史參考，不傳送給 vHQ
├── DOCUMENT_INDEX.md        # 完整文件清單
├── NAMING_AUTHORITY.md      # 名稱定義來源索引
└── VHQ_TRANSFER_SCOPE.md    # vHQ 精簡知識包收錄規則
```

## 核心規則

- 兩種韌體主題不可混淆：`kiosk/{chip_id}/`（kiosk_v0）vs `device/{chip_id}/`（game_v0）
- 發任務前三確認：資料來源、通訊主題、系統邊界
- 文件導覽見 `DOCUMENT_INDEX.md`
- vHQ 僅讀取精簡知識包；本機封存、過渡歷程與已棄用派工體系不傳送。

---

## 📌 行動規格書 (Action Specs)

- `WAW_CLEANUP_AND_TASKS_SPEC_20261003.md` — 舊派工系統清除與待辦收斂 SPEC（Phase 1-2 已完成，Phase 3 進行中）

---

## 🆕 最新更新 (2026-10-08)

### 系統架構文檔
- **[WAW Core System Assessment](./03_system_architecture/WAW_CORE_SYSTEM_ASSESSMENT.md)**
  - Laravel 11 IoT 平台完整評估
  - 基於代碼分析，非 .env.example
  - 包含架構、API、業務流程、技術債

### 評估方法論
- ✅ 從代碼與 config 檔案分析
- ✅ 明確標註需從生產環境確認的項目
- ✅ 整合知識庫既有文檔
- ❌ 不依賴 .env.example 評估生產環境
