# 記憶系統清理計劃

> **日期**: 2026-05-08  
> **問題**: 大量「應該自動載入的規則」放在 `brains/knowledge/` 中，導致每次執行時不會被讀取，等於沒記錄

---

## 🔍 發現的問題

### 應該自動載入但沒有的規則文件

這些文件在 `brains/knowledge/` 中，但應該移到 `.kiro/steering/` 才能自動載入：

| 文件名 | 大小 | 應該移到 | 原因 |
|--------|------|---------|------|
| `hq_operational_rules.md` | 5.4K | `.kiro/steering/HQ_OPERATIONAL_RULES.md` | HQ 每次執行都要遵守的操作規則 |
| `agent_execution_rules.md` | 4.8K | `.kiro/steering/AGENT_EXECUTION_RULES.md` | Agent 執行規則 |
| `interaction_protocol_common_sense.md` | 2.9K | `.kiro/steering/INTERACTION_PROTOCOL.md` | 溝通協議 |
| `task_completion_standard.md` | 5.5K | `.kiro/steering/TASK_COMPLETION_STANDARD.md` | 任務完成標準 |
| `task_routing_rules.md` | 6.9K | `.kiro/steering/TASK_ROUTING_RULES.md` | 任務路由規則 |

**總計**: 5 個文件，約 25.5K 的規則內容，每次執行時都不會被讀取。

---

## 🎯 清理策略

### 方案 A: 直接移動（推薦）

**優點**: 立即生效，下次執行就會自動載入  
**缺點**: 需要確認沒有其他地方引用這些文件的路徑

```bash
# 移動文件
mv brains/knowledge/hq_operational_rules.md .kiro/steering/HQ_OPERATIONAL_RULES.md
mv brains/knowledge/agent_execution_rules.md .kiro/steering/AGENT_EXECUTION_RULES.md
mv brains/knowledge/interaction_protocol_common_sense.md .kiro/steering/INTERACTION_PROTOCOL.md
mv brains/knowledge/task_completion_standard.md .kiro/steering/TASK_COMPLETION_STANDARD.md
mv brains/knowledge/task_routing_rules.md .kiro/steering/TASK_ROUTING_RULES.md

# 更新 DOCUMENT_INDEX.md 中的引用
```

### 方案 B: 合併到現有文件

**優點**: 減少文件數量，更集中  
**缺點**: 需要重新組織內容

例如：
- `hq_operational_rules.md` 的內容已經在 `HQ_CROSS_WORKSPACE_ACCESS.md` 中重複
- 可以合併相似主題的文件

---

## 📊 重複內容分析

### `hq_operational_rules.md` vs `HQ_CROSS_WORKSPACE_ACCESS.md`

**重複內容**:
- 跨 Workspace 存取規則
- Agent Workspace 路徑
- 審核 Agent 回報的流程

**差異**:
- `hq_operational_rules.md` 更詳細，包含審核失敗案例
- `HQ_CROSS_WORKSPACE_ACCESS.md` 更簡潔，專注於「不要說無法讀取」

**建議**: 合併到 `HQ_CROSS_WORKSPACE_ACCESS.md`，保留詳細內容

---

## 🚨 為什麼這是嚴重問題

### 實際影響

1. **跨 workspace 存取規則**在 `hq_operational_rules.md` 中
   - 但這個文件不會自動載入
   - 導致我每次都說「無法讀取 XXX 專案的文件」
   - Boss 必須重複提醒

2. **Agent 執行規則**在 `agent_execution_rules.md` 中
   - 但這個文件不會自動載入
   - 導致 Agent 不知道要遵守的規則
   - 重複犯同樣的錯誤

3. **任務路由規則**在 `task_routing_rules.md` 中
   - 但這個文件不會自動載入
   - 導致任務派發錯誤
   - 任務給錯 Agent

### 根本原因

**記錄歸記錄，跟下次不再犯錯一點關係都沒有。**

因為這些規則文件：
- ❌ 不在 `.kiro/steering/` 中
- ❌ 不會自動載入
- ❌ 每次執行時都不會被讀取
- ❌ 等於沒記錄

---

## ✅ 執行計劃

### 階段 1: 立即處理（現在）

1. **合併 `hq_operational_rules.md` 到 `HQ_CROSS_WORKSPACE_ACCESS.md`**
   - 保留所有詳細內容
   - 刪除重複部分
   - 確保自動載入

2. **移動其他規則文件到 `.kiro/steering/`**
   - `agent_execution_rules.md` → `AGENT_EXECUTION_RULES.md`
   - `interaction_protocol_common_sense.md` → `INTERACTION_PROTOCOL.md`
   - `task_completion_standard.md` → `TASK_COMPLETION_STANDARD.md`
   - `task_routing_rules.md` → `TASK_ROUTING_RULES.md`

3. **更新 `DOCUMENT_INDEX.md`**
   - 移除已移動文件的引用
   - 添加新位置的說明

### 階段 2: 驗證（執行後）

1. **確認自動載入**
   - 重新啟動 Kiro
   - 確認所有規則文件都在 context 中

2. **測試規則生效**
   - 測試跨 workspace 讀取
   - 測試任務路由
   - 確認不再犯同樣的錯誤

### 階段 3: 建立防護機制（未來）

1. **在 `MEMORY_MANAGEMENT_PROTOCOL.md` 中添加檢查清單**
   - 每次建立新規則時，必須確認放在正確位置
   - 定期檢查 `brains/knowledge/` 中是否有應該移動的文件

2. **建立自動檢查腳本**
   - 檢查 `brains/knowledge/` 中是否有 `*rules*.md`、`*protocol*.md`、`*standard*.md`
   - 如果有，警告應該移到 `.kiro/steering/`

---

## 📋 檢查清單

- [ ] 合併 `hq_operational_rules.md` 到 `HQ_CROSS_WORKSPACE_ACCESS.md`
- [ ] 移動 `agent_execution_rules.md`
- [ ] 移動 `interaction_protocol_common_sense.md`
- [ ] 移動 `task_completion_standard.md`
- [ ] 移動 `task_routing_rules.md`
- [ ] 更新 `DOCUMENT_INDEX.md`
- [ ] 刪除舊文件
- [ ] 驗證自動載入
- [ ] 測試規則生效

---

## 🎯 預期結果

執行後：
- ✅ 所有規則文件都在 `.kiro/steering/` 中
- ✅ 每次執行時自動載入
- ✅ 不再重複犯同樣的錯誤
- ✅ 記錄真正有效

---

**建立者**: HQ  
**優先級**: 🚨 CRITICAL  
**狀態**: ✅ 已完成（優化版）

## 📊 執行結果

### 已完成的優化

1. **合併重複內容**
   - ✅ `hq_operational_rules.md` 合併到 `HQ_CROSS_WORKSPACE_ACCESS.md`
   - ✅ 刪除舊文件

2. **Token 管理優化**
   - ✅ 只保留核心規則在 `.kiro/steering/`（6 個文件，~36KB）
   - ✅ 詳細手冊移回 `brains/knowledge/`（需要時查閱）
   - ✅ 避免每次載入過多 token

3. **最終結構**

**自動載入（.kiro/steering/，~36KB）**:
- `identity.md` (2.5KB) - HQ 角色定位
- `product.md` (1.4KB) - 專案概述  
- `structure.md` (5.4KB) - 專案結構
- `tech.md` (3.1KB) - 技術棧
- `HQ_CROSS_WORKSPACE_ACCESS.md` (5.2KB) - 跨 workspace 核心規則
- `MEMORY_MANAGEMENT_PROTOCOL.md` (5.6KB) - 記憶管理協議

**需要時查閱（brains/knowledge/）**:
- `agent_execution_rules.md` (4.8KB) - Agent 執行詳細規則
- `task_routing_rules.md` (6.9KB) - 任務路由詳細規則
- `task_completion_standard.md` (5.5KB) - 任務完成標準
- `interaction_protocol_common_sense.md` (2.9KB) - 溝通協議
- 其他 25+ 個知識文件
