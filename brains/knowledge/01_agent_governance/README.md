# Agent Governance 知識庫

> **版本**: 4.0（2026-12-22 徹底修訂，工單 T-CHAT-1797875846380-d8so6）
> **最後更新**: 2026-12-22
> **維護者**: HQ（總指揮；舊稱 vHQ 已廢止）
> **優先序**: 本目錄為 HQ 訓練文件第五層（見根目錄 `AGENTS.md` §0-0）。與根目錄 `AGENTS.md`、`agents/hq/AGENTS.md` 或 Joe 最新裁定衝突時，以後三者為準。
> **現行派工**: 指揮部聊天室 DISPATCH 記號（見根目錄 `AGENTS.md` §3.3）；舊 Redis／Markdown 信箱／Kiro steering symlink／Chat Bridge 敘述均為歷史，待逐份清理，不得據以派工。
> **舊命名文件**: `VHQ_ARCHITECTURE_AND_STANDARDS_SUMMARY.md`、`VHQ_OPERATIONAL_STANDARD.md`、`VHQ_INTERNAL_PLAYBOOK.md`、`SYSTEM_FIX_PLAN_20260528.md`、`PHASED_ROLLOUT_PLAN_20260528.md` 為歷史文件，改名／封存待 Joe 核准（刪檔屬不可逆，不自行執行）。

---

## 📋 目錄

本目錄包含所有 Agent 必須遵守的治理規範文件。

### 核心文件

| 文件 | 用途 | 適用對象 |
|------|------|---------|
| `AGENT_EXECUTION_PROTOCOL.md` | 核心執行協議 | 所有 Agent（必須） |
| `AGENT_RESPONSIBILITY_BOUNDARIES.md` | 職責邊界定義 | 所有 Agent（必須） |
| `TASK_ROUTING_AND_COMPLETION.md` | 任務路由與完成規範 | 所有 Agent（必須） |
| `AGENT_COLLABORATION_PROTOCOL.md` | 跨專案協作協議 | 需要協作的 Agent |
| `DB_MIGRATION_WORKFLOW.md` | DB Migration 工作流程 | 需要 DB 操作的 Agent |

---

## 🔗 Steering 注入策略

各專案的 `.kiro/steering/` 目錄已透過 symlink 連結到本目錄的文件。

### 完整配置（需要協作）

以下專案包含完整的 4 個核心文件：

- **Alliance** (`~/Documents/sysWawIot/Alliance/.kiro/steering/`)
- **Member** (`~/Documents/sysWawIot/Member/.kiro/steering/`)
- **wawOwner** (`~/Documents/sysWawIot/wawOwner/.kiro/steering/`)
- **tg25-infra** (`~/Documents/sysWawIot/tg25-infra/.kiro/steering/`)
- **iHub** (`~/Documents/sysWawIot/iHub/.kiro/steering/`)

配置內容：
```
01_agent_execution_protocol.md -> AGENT_EXECUTION_PROTOCOL.md
02_agent_responsibility_boundaries.md -> AGENT_RESPONSIBILITY_BOUNDARIES.md
03_task_routing_and_completion.md -> TASK_ROUTING_AND_COMPLETION.md
04_agent_collaboration_protocol.md -> AGENT_COLLABORATION_PROTOCOL.md
```

### 基礎配置（無需協作）

以下專案只包含基礎的 3 個文件（不含協作協議）：

- **IOTkiosk_v0** (`~/Documents/sysWawIot/IOTkiosk_v0/.kiro/steering/`)
- **IOTwawS3** (`~/Documents/sysWawIot/IOTwawS3/.kiro/steering/`)

配置內容：
```
01_agent_execution_protocol.md -> AGENT_EXECUTION_PROTOCOL.md
02_agent_responsibility_boundaries.md -> AGENT_RESPONSIBILITY_BOUNDARIES.md
03_task_routing_and_completion.md -> TASK_ROUTING_AND_COMPLETION.md
```

**原因**：Firmware 專案主要處理硬體相關任務，較少需要跨專案協作。

---

## 📝 文件內容概要

### 1. AGENT_EXECUTION_PROTOCOL.md

**核心原則**：
- 診斷優先於修復
- 溝通優先於執行
- 職責範圍內執行

**關鍵規範**：
- 禁止試錯規範
- 執行前三確認
- 遇到障礙的處理
- 溝通與回報規範
- 時間記錄規範（UTC+8）

### 2. AGENT_RESPONSIBILITY_BOUNDARIES.md

**核心理念**：
- 分門別類、各盡其職、記憶分離

**關鍵規範**：
- Agent 分離架構
- 職責邊界定義
- 代碼所有權保護
- 跨專案協作規範
- DB Migration 執行權限（唯一執行者：Ina）

**嚴格禁止**：
- 角色置換冒充其他 Agent
- 跨專案直接修改代碼

### 3. TASK_ROUTING_AND_COMPLETION.md

**核心原則**：
- HQ 只負責協調，不執行具體任務

**關鍵規範**：
- 任務派發 SOP（兩階段派發）
  - 第一階段：可行性報告
  - 第二階段：HQ 審核通過後實作
- 任務路由規則
- 任務完成標準（部署完成 + 測試通過 + 完整回報）
- 完成回報格式（強制模板）
- HQ 驗證流程
- 違規處理

**UI 任務特別要求**：
- 必須附上截圖
- 涵蓋所有相關 stage / 頁面狀態
- 包含橫屏和直屏兩種方向

### 4. AGENT_COLLABORATION_PROTOCOL.md

**核心理念**：
- 異步協作、知識沉澱、記憶分離

**關鍵規範**：
- 異步協作機制（Chat Bridge）
- 知識沉澱規範（journals/ 目錄）
- 通訊方式（Chat Bridge / Exchange / API）
- 記憶管理（HQ 輕量級、Agent 詳細記錄）

**消息格式**：
- 任務派發消息
- 回報消息
- 狀態查詢消息
- 狀態回應消息

---

## 🔄 更新流程

### 修改 Governance 文件

1. **只有 HQ 可以修改本目錄的文件**
2. 修改後，所有專案的 symlink 會自動生效
3. 無需手動同步到各專案

### 新增專案

如需為新專案建立 steering 配置：

```bash
HQ_KNOWLEDGE=~/Documents/sysWawIot/HQ/brains/knowledge/01_agent_governance
PROJECT_NAME="NewProject"

# 建立目錄
mkdir -p ~/Documents/sysWawIot/$PROJECT_NAME/.kiro/steering
cd ~/Documents/sysWawIot/$PROJECT_NAME/.kiro/steering

# 建立 symlink（基礎配置）
ln -sf "$HQ_KNOWLEDGE/AGENT_EXECUTION_PROTOCOL.md" 01_agent_execution_protocol.md
ln -sf "$HQ_KNOWLEDGE/AGENT_RESPONSIBILITY_BOUNDARIES.md" 02_agent_responsibility_boundaries.md
ln -sf "$HQ_KNOWLEDGE/TASK_ROUTING_AND_COMPLETION.md" 03_task_routing_and_completion.md

# 如需協作協議
ln -sf "$HQ_KNOWLEDGE/AGENT_COLLABORATION_PROTOCOL.md" 04_agent_collaboration_protocol.md
```

---

## 📚 相關文檔

- `brains/history/punishment.log` - 違規記錄
- `brains/history/INCIDENT_*.md` - 事件記錄
- `brains/history/LESSON_*.md` - 教訓記錄

---

## 🎯 快速檢查清單

**執行任務前**：
- [ ] 確認東西不存在（不重複建立）
- [ ] 確認在職責範圍內
- [ ] 查閱相關文檔

**遇到問題時**：
- [ ] 停止執行
- [ ] 收集日誌和錯誤信息
- [ ] 回報 HQ（使用標準格式）
- [ ] 等待診斷指示

**收到指令時**：
- [ ] 立即回覆「收到」
- [ ] 確認理解任務
- [ ] 開始執行

**完成任務時**：
- [ ] 提供完整回報（參考 TASK_ROUTING_AND_COMPLETION.md）
- [ ] 包含測試證明
- [ ] UI 任務附截圖
- [ ] 標註時間（含時區）

---

**制定者**: HQ  
**執行**: IMMEDIATE_BLOCK  
**配置日期**: 2026-05-19 (UTC+8)
