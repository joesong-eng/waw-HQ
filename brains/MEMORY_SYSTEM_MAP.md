# HQ 記憶體系地圖

> **最後更新**：2026-05-25  
> **用途**：快速找到各類記憶的索引和內容位置

---

## 記憶體系概覽

```
brains/
├── knowledge/          # 常識型記憶（技術標準、業務流程、系統架構）
│   └── DOCUMENT_INDEX.md  ← 索引在這裡
├── history/            # 經驗型記憶（踩過的坑、教訓）
│   └── INDEX.md        ← 索引在這裡
├── memory/             # 持久化記憶（跨 session 記憶、chat log）
├── governance/         # 治理規則（執行協議、文件生命週期）
└── registry/           # 註冊表（任務看板、介面索引）
```

---

## 1. 常識型記憶（Knowledge）

### 索引位置
**`brains/knowledge/DOCUMENT_INDEX.md`**

### 內容分類

#### 🔴 強制規範（樹幹層級 - 修改代碼前必讀）
- **MQTT 主題**：`02_technical_standards/MQTT_TOPIC_STANDARD.md`
- **WebSocket 頻道**：`02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md`
- **QR Code 格式**：`02_technical_standards/QRCODE_FORMAT_STANDARD.md`
- **基礎設施**：`04_deployment_operations/INFRASTRUCTURE_REFERENCE.md`
- **命名規範**：`NAMING_AUTHORITY.md`

#### 🧭 Agent 治理
- **職責邊界**：`01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md`
- **執行協議**：`01_agent_governance/AGENT_EXECUTION_PROTOCOL.md`
- **協作協議**：`01_agent_governance/AGENT_COLLABORATION_PROTOCOL.md`
- **任務路由**：`01_agent_governance/TASK_ROUTING_AND_COMPLETION.md`

#### 📊 業務流程
- **兌幣機（kiosk_v0）**：`05_business_flows/kiosk_v0/`
  - 三端 UX 流程：`kiosk_three_screen_ux_flow.md`
  - 兌幣業務流程：`kiosk_member_exchange_flow.md`
  - 識別碼體系：`kiosk_identification_system.md`
  
- **遊戲機（game_v0）**：`05_business_flows/game_v0/`
  - 開分流程：`game_v0_flow.md`
  - QR Code 規劃：`qrcode_url_unification_plan.md`
  - 識別碼體系：`device_identification_system.md`

#### 🚀 部署運維
- **基礎設施參考**：`04_deployment_operations/INFRASTRUCTURE_REFERENCE.md`
- **部署指南**：`04_deployment_operations/DEPLOYMENT_GUIDE.md`

### 特點
- **唯一寫入權**：只有 HQ 可以修改
- **神經連結**：文件之間互相關聯，不是樹狀結構
- **強制閱讀**：修改相關代碼前必須先讀規範

---

## 2. 經驗型記憶（History）

### 索引位置
**`brains/history/INDEX.md`**

### 內容分類

#### 🔍 診斷效率
- **對比診斷法**：`LESSON_20260525_HQ_DIAGNOSTIC_EFFICIENCY.md`
  - 觸發：用戶說「A 可以，B 不行」
  - 教訓：直接對比差異，真的無法解決才問用戶
  
- **HQ 職責邊界**：`LESSON_20260513_HQ_BYPASSED_AGENT_FLOW.md`
  - 觸發：HQ 想直接修改代碼
  - 教訓：透過 Agent 派發任務，不跳過流程

#### 📡 MQTT / 設備通訊
- **主題不匹配**：`INCIDENT_20260525_GAME_CREDIT_MQTT_TOPIC_MISMATCH.md`
  - 觸發：MQTT 相關問題
  - 教訓：主題必須完全匹配，不得縮寫（`cmd` vs `command`）

#### 🚢 部署協作
- **部署順序**：`LESSON_20260513_QRCODE_BROKE_BILL_CHAIN.md`
  - 觸發：多 Agent 協作改動
  - 教訓：定義部署順序，確保向下相容
  
- **iHub 部署**：`LESSON_20260511_IHUB_BUILD_DEPLOY.md`
  - 觸發：iHub 前端部署
  - 教訓：驗證 dist 時間戳，確認瀏覽器看到最新版本

#### 💡 業務邏輯
- **累積值 vs 增量值**：`LESSON_20260512_CREDIT_CUMULATIVE_VS_DELTA.md`
  - 觸發：開分/洗分邏輯問題
  - 教訓：開分發送增量，洗分讀取累積值

#### 🐛 其他 Incidents
- 設備狀態：`INCIDENT_20260525_GAME_DEVICE_INACTIVE.md`
- Token 混淆：`INCIDENT_20260525_TOKEN_CONFUSION.md`
- API 404：`INCIDENT_20260503_ESCROW_404.md`
- WebSocket：`INCIDENT_20260508_SIMULATOR_WEBSOCKET.md`

### 特點
- **觸發條件**：每個 lesson 都有明確的觸發條件
- **快速查找**：遇到類似問題時，查索引找到對應 lesson
- **避免重蹈覆轍**：記錄踩過的坑，避免再犯

---

## 3. 規則型記憶（Steering）

### 索引位置
**`.kiro/steering/` 目錄**（自動載入到 context）

### 內容分類

#### 🎯 診斷規則
**`.kiro/steering/diagnostic-rules.md`**
- 核心原則：直接對比差異，真的無法解決才問用戶
- 觸發規則：
  1. 用戶說「A 可以，B 不行」
  2. MQTT 或設備通訊問題
  3. 多 Agent 協作改動
- 5 分鐘規則
- 檢查清單

#### 🏢 Workspace 常識
**`.kiro/steering/workspace-common-sense.md`**
- 操作前必查索引（SSH 別名、專案位置、DB 架構）
- 各專案伺服器速查表
- 固定事實（不需要查文件）

#### 🛠️ 技術操作
**`.kiro/steering/tech.md`**
- 各專案常用指令
- 高風險操作規則
- 跨 Workspace 讀文件方式

#### 📁 目錄結構
**`.kiro/steering/structure.md`**
- HQ Workspace 目錄結構
- 各目錄用途速查

#### 🎭 產品概覽
**`.kiro/steering/product.md`**
- 專案概覽
- Agent 系統
- 業務域

#### 👤 角色定位
**`.kiro/steering/identity.md`**
- HQ 角色定位
- 行為規範
- Agent 分工
- 任務委派流程

#### 📝 編碼規範
**`.kiro/steering/coding-guidelines.md`**
- Think Before Coding
- Simplicity First
- Surgical Changes
- Goal-Driven Execution

#### 🚫 禁止編造規範
**`~/.kiro/steering/no-fabrication-rule.md`**（全局）
- 嚴禁猜測編造技術數據
- 無文件時回報「文件未找到」

### 特點
- **自動載入**：每次對話都會載入到 context
- **強制遵守**：這些是行為規範，必須嚴格遵守
- **分層覆蓋**：Workspace 規則 > 全局規則

---

## 4. 持久化記憶（Memory）

### 位置
**`brains/memory/`**

### 內容

#### Chat Bridge Log
- `chat_bridge_log.jsonl` - 當前 Chat Bridge 訊息記錄
- `chat_bridge_log_old.jsonl` - 歷史訊息歸檔

#### 跨 Session Lesson
- `LESSON_AGENT_SECURITY_THINKING.md` - Agent 安全思維
- `LESSON_DOCUMENTATION_CONFLICT_RESOLUTION.md` - 文件衝突解決

### 特點
- **跨 session 持久化**：不會因為對話結束而消失
- **Chat Bridge 記錄**：所有 Agent 間的通訊記錄

---

## 5. 治理規則（Governance）

### 位置
**`brains/governance/`**

### 內容
- `AGENT_EXECUTION_PROTOCOL.md` - Agent 執行協議
- `CROSS_SESSION_MEMORY.md` - 跨 session 記憶管理
- `TASK_HANDOFF_CHECKLIST.md` - 任務交接檢查清單
- `DELEGATE_CONTEXT_TEMPLATE.md` - 委派 context 模板
- `02_execution_policy.md` - 執行政策
- `03_document_lifecycle.md` - 文件生命週期

### 特點
- **流程規範**：定義 Agent 如何執行任務
- **記憶管理**：如何保存和讀取記憶

---

## 6. 註冊表（Registry）

### 位置
**`brains/registry/`**

### 內容
- `DISPATCH_BOARD.md` - 任務派發看板
- `INTERFACE_INDEX.md` - 介面索引

### 特點
- **任務追蹤**：當前進行中的任務
- **介面管理**：系統間的介面定義

---

## 快速查找指南

### 我要修改代碼，應該讀什麼？

1. **先查強制規範**：`brains/knowledge/DOCUMENT_INDEX.md` → 🔴 強制規範章節
2. **查相關業務流程**：`brains/knowledge/DOCUMENT_INDEX.md` → 📊 業務流程章節
3. **查是否有踩過的坑**：`brains/history/INDEX.md` → 找相關的 INCIDENT/LESSON

### 我遇到問題，應該怎麼診斷？

1. **先查診斷規則**：`.kiro/steering/diagnostic-rules.md`（已自動載入）
2. **查是否有類似問題**：`brains/history/INDEX.md` → 找觸發條件匹配的 lesson
3. **按規則執行**：對比差異、查代碼、查 log，真的無法解決才問用戶

### 我要部署專案，應該查什麼？

1. **查 SSH 別名**：`.kiro/steering/workspace-common-sense.md` → 各專案伺服器速查表
2. **查部署指令**：`brains/knowledge/04_deployment_operations/DEPLOYMENT_GUIDE.md`
3. **查基礎設施**：`brains/knowledge/04_deployment_operations/INFRASTRUCTURE_REFERENCE.md`

### 我要派任務給 Agent，應該怎麼做？

1. **查 Agent 職責**：`brains/knowledge/01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md`
2. **查派任務流程**：`.kiro/steering/identity.md` → 任務委派流程
3. **查任務路由**：`brains/knowledge/01_agent_governance/TASK_ROUTING_AND_COMPLETION.md`

---

## 記憶體系的維護

### 新增常識型記憶
1. 在 `brains/knowledge/` 對應目錄新增文件
2. 更新 `brains/knowledge/DOCUMENT_INDEX.md`
3. 在文件末尾添加神經連結
4. 更新相關文件的神經連結

### 新增經驗型記憶
1. 在 `brains/history/` 新增 INCIDENT 或 LESSON 文件
2. 更新 `brains/history/INDEX.md`
3. 如果是重要教訓，考慮加入 `.kiro/steering/diagnostic-rules.md`

### 新增規則型記憶
1. 在 `.kiro/steering/` 新增或修改 steering 文件
2. 重啟 Kiro 或重新載入 workspace（steering 會自動載入）

---

*維護者：HQ | 最後更新：2026-05-25*
