# HQ 知識庫

> **只有 HQ 可寫入。Agent 如需更新，透過 Chat Bridge 向 HQ 提交，由 HQ 審核後寫入。**

---

## 目錄結構

```
brains/knowledge/
├── 01_agent_governance/     # Agent 協作規範（執行、職責、任務路由）
├── 02_technical_standards/  # 技術標準（MQTT、WebSocket、硬體脈衝）
├── 03_system_architecture/  # 系統架構（文件已移至業務域目錄）
├── 04_deployment_operations/ # 部署與基礎設施
├── 05_business_flows/       # 業務流程（按域分目錄）
│   ├── kiosk_v0/            # IOTkiosk_v0 業務域
│   └── game_v0/             # IOTwawS3 業務域
├── 06_deprecated/           # 已棄用文件
├── DOCUMENT_INDEX.md        # 完整文件清單
├── NAMING_AUTHORITY.md      # 名稱定義來源索引
└── kiosk_identification_system.md  # 識別碼體系
```

## 核心規則

- 兩種韌體主題不可混淆：`kiosk/{chip_id}/`（kiosk_v0）vs `device/{chip_id}/`（game_v0）
- 發任務前三確認：資料來源、通訊主題、系統邊界
- 完整文件清單見 `DOCUMENT_INDEX.md`
