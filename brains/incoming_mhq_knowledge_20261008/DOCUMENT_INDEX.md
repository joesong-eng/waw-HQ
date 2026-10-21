# 知識庫索引

> **最後更新**：2026-10-08
> **原則**：現行治理、技術規格與業務知識放在 `brains/knowledge/`；明確已棄用或已取代內容移至 `brains/retired_knowledge/`，不傳送給 vHQ。

## 先讀

1. `JOE_READ_ME_FIRST.md`
2. `ENVIRONMENT.md`
3. `01_agent_governance/TASKFLOW_PROTOCOL.md`
4. 與目前任務相符的領域文件

## 目錄

| 目錄 | 用途 |
|---|---|
| `01_agent_governance/` | 權責、協作、Taskflow、資料庫流程 |
| `02_technical_standards/` | MQTT、WebSocket、硬體、識別規格 |
| `03_system_architecture/` | 系統與資料架構決策 |
| `04_deployment_operations/` | VPS 拓撲、部署與遠端操作規範 |
| `05_business_flows/` | Kiosk、Game、設備連線與 WAW2 流程 |
| `06_alliance_system/` | Alliance 維護與診斷 |
| `07_archive_reference/` | 歷史背景與來源參考；不可當現行執行規範 |
| `skills_manuals/` | 舊式操作手冊；使用前須先對照現行 Taskflow 與實際工具 |

## 禁止混用

- 派工只依 `TASKFLOW_PROTOCOL.md`。
- 不使用 Chat Bridge、Message Hub、Redis Pub/Sub 派工、`hq_gateway.py`、`.taskbox`、`_agent` 或舊 launchd。
- `brains/retired_knowledge/` 只供 mHQ 追溯，不是 vHQ 移交內容。
