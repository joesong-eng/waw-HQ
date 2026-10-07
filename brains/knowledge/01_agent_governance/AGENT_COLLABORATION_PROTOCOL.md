# Agent 協作協議 (Agent Collaboration Protocol)

> **版本**: 2.0  
> **最後更新**: 2026-05-08  
> **適用對象**: 所有 Agent

---

## 📋 目錄

1. [異步協作機制](#異步協作機制)
2. [知識沉澱規範](#知識沉澱規範)
3. [通訊方式](#通訊方式)
4. [記憶管理](#記憶管理)

---

## 異步協作機制

### 🎯 工作流程

```
用戶 (在 HQ workspace)
  ↓
HQ Agent
  ↓ 派發任務到 Chat Bridge
Chat Bridge
  ↓ Agent 監聽服務檢測到
Target Agent (在自己的 workspace)
  ↓ 執行任務
  ├─ 修改代碼
  ├─ 提交 Git
  ├─ 部署到生產環境
  └─ 記錄精華到自己的 journals/
  ↓ 回報到 Chat Bridge
HQ Agent 檢測到回報
  ↓
通知用戶
```

---

### 🏗️ 通訊機制

#### Chat Bridge (MCP)

**已安裝**: `ai-chat-bridge` MCP 工具

**可用工具**:
- `post_message(sender, content)` - 發送消息到共享聊天室
- `read_messages(since_id)` - 讀取聊天室消息
- `read_mentions(agent_name, since_id)` - 讀取提及特定 Agent 的消息
- `clear_messages()` - 清空聊天室（測試用）

---

### 📨 消息格式

#### 任務派發消息
```json
{
  "type": "task",
  "from": "HQ",
  "to": "Alliance",
  "task_id": "TASK_20260508_001",
  "instruction": "修改首頁標題",
  "priority": "normal",
  "timestamp": "2026-05-08 16:30:00 (UTC+8)"
}
```

#### 回報消息
```json
{
  "type": "report",
  "from": "Alliance",
  "to": "HQ",
  "task_id": "TASK_20260508_001",
  "status": "completed",
  "result": "已完成修改...",
  "files_modified": ["resources/views/dashboard.blade.php"],
  "commit_hash": "abc1234",
  "deployed": true,
  "tested": true,
  "timestamp": "2026-05-08 16:35:00 (UTC+8)"
}
```

#### 狀態查詢消息
```json
{
  "type": "query",
  "from": "HQ",
  "to": "Member",
  "query": "Phase 2 進度如何？",
  "timestamp": "2026-05-08 16:40:00 (UTC+8)"
}
```

#### 狀態回應消息
```json
{
  "type": "status",
  "from": "Member",
  "to": "HQ",
  "status": "in_progress",
  "progress": "70%",
  "eta": "30 分鐘",
  "timestamp": "2026-05-08 16:41:00 (UTC+8)"
}
```

---

### 🔄 協作階段

#### 階段 1: HQ 派發任務

當用戶說:「叫 Alliance 修改首頁標題」

HQ 執行:
1. 生成任務 ID
2. 構造任務消息
3. 通過 Chat Bridge 發送
4. 回覆用戶:「已派發任務給 Alliance，等待執行...」

#### 階段 2: Agent 執行任務

Agent (在自己的 workspace):
1. 定期輪詢 Chat Bridge (`read_mentions`)
2. 發現新任務 (to="Agent名稱")
3. 立即回覆「收到」
4. 執行任務
5. 記錄精華到本地 journals/
6. 構造回報消息
7. 通過 Chat Bridge 發送回報

#### 階段 3: HQ 接收回報

HQ 可以:
- **主動查詢**: 用戶問「Alliance 完成了嗎?」→ HQ 讀取 Chat Bridge
- **定期輪詢**: 使用 Hook 定期檢查新消息
- **即時通知**: 收到回報後立即通知用戶

---

## 知識沉澱規範

### 📋 為什麼需要精華記錄？

1. **知識沉澱**: 每次修改的決策理由和經驗需要保留
2. **可追溯性**: 未來可以查看為什麼這樣做
3. **經驗複用**: 相似問題可以參考過去的解決方案
4. **團隊協作**: 其他 agent 或開發者可以學習

---

### 📝 記錄什麼？

**✅ 應該記錄**:
- **關鍵決策**: 為什麼選擇這個方案而非其他方案
- **可複用經驗**: 可以應用到類似場景的模式
- **遇到的坑**: 問題和解決方案
- **技術洞見**: 對系統的理解和發現

**❌ 不應該記錄**:
- 過程細節（如搜尋了哪些文件）
- 執行了哪些命令
- 瑣碎的操作步驟

---

### 📍 記錄在哪裡？

在**目標專案**的 `agents/journals/` 目錄下:

```
Alliance/agents/journals/
├── dev_distillation.md      # 開發任務精華
├── cleaner_distillation.md  # 清理任務精華
└── allie_log.md              # 工作日誌

Member/agents/journals/
├── dev_distillation.md
└── mina_log.md

HQ/agents/journals/
└── coordination_log.md       # 只記錄派發了什麼任務
```

---

### 📄 記錄格式

#### 開發任務精華
```markdown
## [2026-05-08 16:35 (UTC+8)] 任務標題

**需求**: 用戶的原始需求

**執行**: 實際執行的操作

**關鍵決策**: 為什麼這樣做
- 選擇方案 A 而非方案 B 的原因
- 技術權衡考量

**經驗**: 可複用的經驗或注意事項
- Laravel Blade 的 @section 定義頁面標題
- 首頁通常在 `resources/views/dashboard/` 目錄
- 修改後需要 `php artisan optimize:clear` 清除快取

**標籤**: #blade #ui #文字修改

---
```

#### 清理任務精華
```markdown
## [2026-05-08 16:35 (UTC+8)] 清理任務標題

**問題類型**: 發現的問題分類
- 軍事化用語
- 文檔矛盾
- 過時內容

**清理模式**: 具體的替換規則
- "戰略" → "策略"
- "指揮塔" → "管理中心"

**發現**: 對文檔品質的觀察

**可複用方案**: 可應用到其他文檔的方法

**標籤**: #文檔清理 #用語規範

---
```

---

### 🎓 最佳實踐

#### 1. 記錄時機
- 每次完成任務後**立即記錄**
- 不要等到一天結束才記錄（會忘記細節）

#### 2. 記錄粒度
- **太粗**: "修改了首頁" ❌
- **太細**: "執行了 grep 命令搜尋文件..." ❌
- **剛好**: "選擇修改 Blade 模板而非 JS，因為..." ✅

#### 3. 標籤使用
建議的標籤分類:
- **技術**: #blade #controller #api #database #mqtt
- **類型**: #bug修復 #新功能 #重構 #文字修改
- **領域**: #ui #後端 #認證 #支付 #kiosk

#### 4. 可複用性
每次記錄時問自己:
- 如果遇到類似問題，這個記錄能幫助我嗎？
- 其他人看到這個記錄能理解我的決策嗎？
- 這個經驗可以應用到其他場景嗎？

---

### 📊 實際案例

```markdown
## [2026-05-08 16:35 (UTC+8)] 修改首頁標題

**需求**: 將首頁「🛡️ Alliance 指揮塔」改為「🛡️ Alliance」

**執行**: 
- 修改 `resources/views/dashboard/index.blade.php`
- 更新 3 處文字（title, page-title, console.log）

**關鍵決策**: 
- 選擇修改 Blade 模板而非 JavaScript，因為這是靜態文字
- 同時更新了 console.log 保持一致性

**經驗**: 
- Laravel Blade 的 @section 定義頁面標題
- 首頁通常在 `resources/views/dashboard/` 目錄
- 修改後需要 `php artisan optimize:clear` 清除快取

**標籤**: #blade #ui #文字修改
```

**價值分析**:
- ✅ 記錄了為什麼選擇修改 Blade 而非 JS
- ✅ 記錄了 Laravel 的慣例（首頁位置）
- ✅ 記錄了部署注意事項（清除快取）
- ✅ 使用標籤方便日後搜尋

---

## 通訊方式

### 方式 1: Chat Bridge (主要)

**優點**:
- ✅ 即時通訊
- ✅ 可追溯
- ✅ 支持多 Agent
- ✅ 可以提及特定 Agent

**使用場景**:
- 任務派發
- 狀態查詢
- 結果回報
- 緊急通知

**範例**:
```python
# 派發任務
post_message(
    sender="HQ",
    content=json.dumps({
        "type": "task",
        "to": "Alliance",
        "task_id": "TASK_20260508_001",
        "instruction": "修改首頁標題"
    })
)

# 讀取回報
messages = read_mentions(agent_name="HQ", since_id=last_id)
```

---

### 方式 2: Exchange 文件夾 (備用)

**優點**:
- ✅ 不依賴網絡
- ✅ 可以包含大量內容
- ✅ 版本控制

**使用場景**:
- 大型文檔交換
- 設計文檔
- 規格說明
- 網絡不穩定時

**目錄結構**:
```
Project/exchange/
├── Project_inbox/     # 接收任務
│   └── TASK_xxx.md
└── Project_outbox/    # 回報結果
    └── REPORT_xxx.md
```

---

### 方式 3: 直接 API 調用 (特殊情況)

**使用場景**:
- Infra 提供的 API
- 跨專案數據查詢
- 實時狀態檢查

**範例**:
```bash
# 查詢 Kiosk 狀態
curl "https://win.tg25.win/api/engineering/tablet-status/STB-xxx"

# 查詢綁定關係
curl "https://win.tg25.win/api/engineering/bindings"
```

---

## 記憶管理

### 🧠 記憶分離原則

**每個 Agent 管理自己的記憶，不依賴其他 Agent 的 context**

---

### 📂 HQ 的記憶

```
HQ/
├── agents/journals/
│   └── coordination_log.md      # 只記錄派發了什麼任務
├── brains/
│   ├── knowledge/               # HQ 的知識（架構、流程）
│   └── memory/
│       └── task_tracking.jsonl  # 任務追蹤記錄
```

**HQ 應該記住的**:
- ✅ 派發了哪些任務
- ✅ 任務的狀態（pending/completed）
- ✅ 簡單的結果摘要

**HQ 不應該記住的**:
- ❌ 具體的代碼修改
- ❌ 詳細的錯誤堆棧
- ❌ 執行的具體步驟

---

### 📂 專案 Agent 的記憶

```
Alliance/
├── agents/journals/
│   ├── dev_distillation.md      # Alliance 的開發精華
│   └── allie_log.md             # Alliance 的工作日誌
├── brains/
│   ├── knowledge/               # Alliance 的知識（業務邏輯）
│   └── memory/
│       └── task_execution.jsonl # 任務執行記錄
```

**專案 Agent 應該記住的**:
- ✅ 具體的代碼修改
- ✅ 詳細的錯誤分析
- ✅ 執行的具體步驟
- ✅ 經驗和教訓

---

### 📂 共享的記憶

```
Chat Bridge (MCP)
├── 任務派發記錄
├── 任務完成記錄
└── 跨專案通訊記錄
```

**Chat Bridge 記錄**:
- ✅ 完整的通訊歷史
- ✅ 任務派發和回報
- ✅ 狀態查詢和回應

---

### 💡 記憶管理最佳實踐

#### 1. Context 輕量化
- HQ 保持輕量級 context
- 不要在 HQ 記錄其他專案的細節
- 使用任務 ID 追蹤，不記錄完整內容

#### 2. 知識沉澱本地化
- 每個專案的知識沉澱在自己的 journals/
- 不要在 HQ 記錄其他專案的經驗
- 跨專案的通用知識才放在 HQ/brains/knowledge/

#### 3. 定期清理
- 定期清理已完成任務的詳細記錄
- 保留摘要和關鍵決策
- 歸檔到 history/ 目錄

---

## 🎯 最終目標

### 用戶體驗
```
用戶: 叫 Alliance 修改首頁標題

HQ: 📤 已派發任務給 Alliance (TASK_20260508_001)
    正在執行中...
    
[30 秒後]

HQ: ✅ Alliance 已完成任務!
    - 修改了 DashboardController.php
    - 已部署到 ali.tg25.win
    - 精華已記錄到 Alliance 專案
```

### 背後發生的事
1. HQ 發送消息到 Chat Bridge
2. Alliance 監聽服務檢測到任務
3. Alliance 本地 Agent 執行任務
4. Alliance 記錄精華到自己的 journals/
5. Alliance 部署到生產環境
6. Alliance 回報到 Chat Bridge
7. HQ 檢測到回報，通知用戶

### 記憶分布
- **HQ**: 只記得「派發了任務給 Alliance」
- **Alliance**: 記得「修改了什麼、為什麼、怎麼做的」
- **Chat Bridge**: 記錄完整的通訊歷史

---

## 📚 相關文檔

- `AGENT_EXECUTION_PROTOCOL.md` - Agent 執行協議
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成
- `AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界

---

**制定者**: HQ  
**核心理念**: 分門別類、各盡其職、記憶分離  
**目標**: 可擴展的多專案 Agent 協作系統

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 建立 Agent 協作機制前，必須先閱讀以下文件

- `AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界，了解各 Agent 的職責範圍
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成，了解任務派發和完成標準
- `AGENT_EXECUTION_PROTOCOL.md` - Agent 執行協議，了解執行規範和回報格式

### 中關聯（建議讀）
> 了解完整協作體系，建議閱讀

- `../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - 基礎設施參考，了解各專案的位置和通訊方式
- `../NAMING_AUTHORITY.md` - 名稱定義來源索引，了解各 Agent 的正確名稱

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `../04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南，了解各專案的部署流程
- `CROSS_SESSION_MEMORY.md` - 跨 Session 記憶管理，了解記憶持久化機制

### 排除混淆
> 容易混淆但實際無關的文件

- `../05_business_flows/kiosk_v0/kiosk_member_exchange_flow.md` - 業務流程文件，與 Agent 協作協議無直接關係（但執行業務任務時需遵守協作協議）
- `../02_technical_standards/MQTT_TOPIC_STANDARD.md` - 技術規範文件，與 Agent 協作協議無直接關係（但各 Agent 都需遵守技術規範）
