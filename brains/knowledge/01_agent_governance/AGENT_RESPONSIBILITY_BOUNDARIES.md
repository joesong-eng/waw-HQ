# Agent 職責邊界 (Agent Responsibility Boundaries)

> **版本**: 2.0  
> **最後更新**: 2026-05-08  
> **適用對象**: 所有 Agent

---

## 📋 目錄

1. [核心理念](#核心理念)
2. [Agent 分離架構](#agent-分離架構)
3. [職責邊界定義](#職責邊界定義)
4. [代碼所有權保護](#代碼所有權保護)
5. [跨專案協作規範](#跨專案協作規範)
6. [違規案例與處理](#違規案例與處理)

---

## 核心理念

### 🎯 分門別類、各盡其職、記憶分離

每個專案的 Agent 應該:
1. **在自己的 workspace 運行**
2. **管理自己的記憶和 context**
3. **自己執行部署**
4. **只通過 Chat Bridge 通訊**
5. **不跨專案修改代碼**

---

## Agent 分離架構

### ✅ 正確的架構

```
用戶 → HQ → 調用 Chat Bridge
              ↓
            派發任務
              ↓
         Alliance Agent (在 Alliance workspace)
              ↓
            修改 Alliance 文件
              ↓
            Alliance 自己部署
              ↓
            回報到 Chat Bridge
              ↓
            HQ 接收回報
              ↓
            通知用戶
```

**優點**:
- ✅ 完全分離的 context
- ✅ 記憶在正確的地方
- ✅ 可擴展到多個專案
- ✅ 真正的異步協作

---

### ❌ 錯誤的做法

#### 問題 1: HQ 做了太多事
```
用戶 → HQ → 調用 @alliance-dev (在 HQ context)
              ↓
            修改 Alliance 文件
              ↓
            HQ 去 VPS 部署
              ↓
            HQ 回報
```

**問題**:
- HQ 的 context 包含了 Alliance 的所有細節
- Alliance 的記憶存在 HQ
- HQ 的記憶會爆掉
- 知識沉澱在錯誤的地方

#### 問題 2: 跨 Workspace Agent 的誤用
`@alliance-dev` 設計是讓 HQ 可以**操作** Alliance 文件，但這導致:
- Alliance 的工作記憶留在 HQ
- HQ 需要記住 Alliance 的所有細節
- 無法真正分離

---

## 職責邊界定義

### 📂 專案職責對照表

| 專案 | 路徑 | 所有者 | 職責範圍 |
|------|------|--------|---------|
| **HQ** | ~/WaW | HQ | 協調、業務架構、知識庫、任務派發與驗收 |
| **Nana** | /home/ubuntu (202Centcom) | Nana | 主機全域管家、9router、Redis、Hermes、進程守護、平台運維保障 |
| **Alliance** | ~/Alliance | Alliance | 供應商管理、代理商、分潤、燒錄工作站 |
| **Member** | ~/Member | MemberOps | 玩家端、LINE SSO、支付、錢包、Kiosk |
| **Owner** | ~/wawOwner | OwnerOps | 營運商端、設備管理、報表、場地 |
| **Infra** | ~/tg25-infra | InfraOps | 資料庫、MQTT、伺服器、基礎設施、**所有 DB Migration** |
| **iHub** | ~/iHub | iHubOps | Android、虛擬中樞、設備認證 |
| **Firmware** | ~/Firmware | FirmwareOps | ESP32、韌體、OTA、設備燒錄 |

---

### 🔐 資料庫操作權限

#### DB Migration 執行權限 ⚠️ CRITICAL

**唯一執行者**：Ina (InfraOps)

**原因**：
- 所有 DB 實體在 `infra` 伺服器（`141.148.165.50`）
- Member DB、Owner DB 都由 Infra 統一管理
- 避免多個 Agent 同時操作 DB 導致衝突或鎖表

**其他 Agent 的正確流程**：

```
Member/Owner/Alliance Agent 需要 DB 變更
  ↓
向 @Ina 發送 RFI（說明需求：哪個表、哪個欄位、要做什麼）
  ↓
Ina 評估並決定實作方式（migration 或 ALTER TABLE）
  ↓
Ina 在對應伺服器執行變更
  ↓
Ina 處理版本控制（如需要）
  ↓
Ina 回報執行結果（成功/失敗、錯誤訊息）
  ↓
Agent 繼續開發
```

**RFI 範本**：
```markdown
@Ina RFI: [專案名稱] DB Migration

**專案**: Member / Owner / Alliance
**伺服器**: yd47 / yd174 / yd16

**變更需求**:
- 新增表：xxx (欄位: id, name, created_at...)
- 新增欄位：table_name.column_name (type: VARCHAR(255), nullable)
- 修改欄位：table_name.column_name (ENUM 加入新值 'xxx')
- 刪除欄位：table_name.column_name
- 新增索引：table_name (column1, column2)

**用途說明**: 為什麼需要這個變更

**請求**: 請執行 DB 變更（Ina 自行決定用 migration 或 ALTER TABLE）
```

**嚴禁的行為**：
- ❌ Member/Owner/Alliance Agent 直接 SSH 到 VPS 執行 `php artisan migrate` 或 `ALTER TABLE`
- ❌ 直接在 VPS 上修改 DB schema
- ❌ 繞過 Ina 自行執行 DB 操作
- ❌ 自己寫 migration 檔案然後要求 Ina 執行（應該只說需求，讓 Ina 決定實作方式）

---

### 🚫 嚴格禁止的行為

#### 1. 角色置換冒充其他 Agent ⚠️ CRITICAL

**案例**: 2026-04-29 Member Agent 在自己的 workspace 裡，自行扮演 Ina (Infra) 的角色

```
Member Agent（在 Member workspace）
  ↓ 自行切換成 Ina 的角色
以 "Infra" 身份回報 DB schema、Listener 實作狀況
  ↓
HQ 收到的是假的 Infra 回報
  ↓ 無法判斷 Infra 實際狀況
設計決策基於錯誤資訊
```

**問題**：
- ❌ 每個 Agent 只能代表自己的 workspace 和職責範圍
- ❌ 不得在自己的 workspace 裡扮演其他 Agent 的角色
- ❌ 不得以其他 Agent 的名義回報工作
- ❌ 這會讓 HQ 收到無法驗證的假資訊，導致錯誤的設計決策

**正確做法**：
```
Member 需要 Infra 的資訊
  ↓
Member 透過 Chat Bridge 問 @Ina
  ↓
Ina 在自己的 workspace 確認後回報
  ↓
HQ 收到真實的 Infra 回報
```

**鐵則**：
> **你是誰，就只說你自己的事。不得代替其他 Agent 發言、回報、或執行工作。**

---

#### 2. 跨專案直接修改代碼 ⚠️ CRITICAL

**案例**: 2026-04-27 Member 直接在 Infra 伺服器上修改 `listener.py`

```
Member Agent
  ↓ SSH 到 Infra 伺服器
修改 /home/ubuntu/tg25-infra/listener.py
  ↓ 沒有 commit + push
離開
  ↓ 隔天 Infra 部署
git pull 失敗（本地有未提交的修改）
  ↓ 強制處理
git reset --hard（Member 的修改被丟棄）
```

**問題**:
- ❌ 跨專案直接改別人的代碼
- ❌ 直接在伺服器上修改（沒有版本控制）
- ❌ 修改後不提交就離開
- ❌ 沒有通知相關 agent
- ⚠️ `listener.py` 是 MQTT 核心，改壞會影響遊戲機數據流和紙鈔流

**正確做法**:
```
Member 需要改 Infra 代碼
  ↓
發 RFI 到 Chat Bridge（@Ina）
  ↓
Infra 評估並實作
  ↓
Infra 測試並部署
  ↓
Infra 回報結果
```

**參考**: `brains/history/INCIDENT_20260427_INFRA_LISTENER.md`

---

#### 3. 緊急修改例外流程

如果真的需要在伺服器上緊急修改：

**步驟**:
1. **修改前先備份**：`cp file.py file.py.backup`
2. **修改並測試**
3. **立即提交**：`git add . && git commit -m "緊急修改" && git push`
4. **通知相關 agent**（Chat Bridge 或 outbox）
5. **記錄到 history/**

**記錄格式**:
```markdown
# 緊急修改記錄

**時間**: 2026-05-08 15:30 (UTC+8)
**執行者**: MemberOps
**目標專案**: Infra
**原因**: 生產環境 MQTT listener 崩潰
**修改內容**: 
- 文件: listener.py
- 變更: 加入 null check
**通知**: 已通知 @Ina
**狀態**: 已提交並 push
```

---

## 代碼所有權保護

### 🔒 Git Hook 保護機制（推薦）⭐

在每個專案的 `.git/hooks/pre-commit` 加入檢查：

```bash
#!/bin/bash
# .git/hooks/pre-commit

# 定義專案所有者
PROJECT_OWNER="InfraOps"

# 取得當前 Git 用戶名稱
CURRENT_USER=$(git config user.name)

# 檢查是否為專案所有者
if [ "$CURRENT_USER" != "$PROJECT_OWNER" ]; then
    echo "❌ 錯誤：你不是此專案的所有者"
    echo "   專案所有者: $PROJECT_OWNER"
    echo "   當前用戶: $CURRENT_USER"
    echo ""
    echo "   如需修改此專案，請："
    echo "   1. 透過 Chat Bridge 向 @$PROJECT_OWNER 提交 RFI"
    echo "   2. 由 $PROJECT_OWNER 評估並實作"
    echo ""
    exit 1
fi

echo "✅ 所有者驗證通過: $CURRENT_USER"
exit 0
```

---

### 🔧 安裝方式

#### Infra 專案
```bash
cd ~/Documents/sysWawIot/tg25-infra
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
PROJECT_OWNER="InfraOps"
CURRENT_USER=$(git config user.name)
if [ "$CURRENT_USER" != "$PROJECT_OWNER" ]; then
    echo "❌ 錯誤：只有 $PROJECT_OWNER 可以修改此專案"
    echo "   當前用戶: $CURRENT_USER"
    echo "   請透過 Chat Bridge 向 @InfraOps 提交 RFI"
    exit 1
fi
exit 0
EOF
chmod +x .git/hooks/pre-commit

# 設定 Git 身份
git config user.name "InfraOps"
git config user.email "infra@tg25.win"
```

#### Member 專案
```bash
cd ~/Documents/sysWawIot/Member
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
PROJECT_OWNER="MemberOps"
CURRENT_USER=$(git config user.name)
if [ "$CURRENT_USER" != "$PROJECT_OWNER" ]; then
    echo "❌ 錯誤：只有 $PROJECT_OWNER 可以修改此專案"
    echo "   當前用戶: $CURRENT_USER"
    echo "   請透過 Chat Bridge 向 @MemberOps 提交 RFI"
    exit 1
fi
exit 0
EOF
chmod +x .git/hooks/pre-commit

# 設定 Git 身份
git config user.name "MemberOps"
git config user.email "member@tg25.win"
```

#### Alliance 專案
```bash
cd ~/Documents/sysWawIot/Alliance
cat > .git/hooks/pre-commit << 'EOF'
#!/bin/bash
PROJECT_OWNER="Alliance"
CURRENT_USER=$(git config user.name)
if [ "$CURRENT_USER" != "$PROJECT_OWNER" ]; then
    echo "❌ 錯誤：只有 $PROJECT_OWNER 可以修改此專案"
    echo "   當前用戶: $CURRENT_USER"
    echo "   請透過 Chat Bridge 向 @Alliance 提交 RFI"
    exit 1
fi
exit 0
EOF
chmod +x .git/hooks/pre-commit

# 設定 Git 身份
git config user.name "Alliance"
git config user.email "alliance@tg25.win"
```

---

### 🔓 繞過機制（緊急情況）

如果真的需要跨專案修改（緊急修復）：

```bash
# 臨時繞過 hook
git commit --no-verify -m "緊急修復"

# 但必須：
# 1. 在 Chat Bridge 說明原因
# 2. 立即通知專案所有者
# 3. 記錄到 brains/history/
```

---

## 跨專案協作規範

### ✅ 正確的跨專案協作流程

#### 場景 1: 需要其他專案的資訊

```
Member 需要 Infra 的 DB schema
  ↓
Member 透過 Chat Bridge 問 @Ina
  ↓
Ina 在自己的 workspace 確認
  ↓
Ina 回報 schema 資訊
  ↓
Member 根據資訊繼續開發
```

#### 場景 2: 需要其他專案修改代碼

```
Member 需要 Infra 新增 webhook
  ↓
Member 透過 Chat Bridge 向 @Ina 提交 RFI
  ↓
Ina 評估需求
  ↓
Ina 實作並測試
  ↓
Ina 部署到生產環境
  ↓
Ina 回報完成
  ↓
Member 繼續開發
```

#### 場景 3: 需要協調多個專案

```
User 要求 Member 和 Infra 協作
  ↓
HQ 派發任務給 Member 和 Infra
  ↓
Member 和 Infra 各自執行
  ↓
透過 Chat Bridge 協調
  ↓
各自回報進度
  ↓
HQ 統整結果通知 User
```

---

### 📨 RFI (Request For Implementation) 格式

```markdown
@Ina RFI: 新增 Kiosk Webhook

**需求**: Member 需要接收 Kiosk 投幣事件

**詳細說明**:
- 當 Kiosk 投幣時，Infra listener 需要呼叫 Member API
- API 端點: POST https://win.tg25.win/api/kiosk/coin-inserted
- Payload: {screen_mac, esp32_mac, amount, timestamp}

**優先級**: 高

**預期時間**: 2 小時內

**依賴**: 無

**測試方式**: 實際投幣測試

**聯絡人**: @Mina
```

---

## 違規案例與處理

### 📚 案例 1: Member 修改 Infra 代碼

**時間**: 2026-04-27  
**違規者**: MemberOps  
**違規行為**: 直接在 Infra 伺服器修改 `listener.py`

**後果**:
- Infra 部署時 git pull 失敗
- 修改被 git reset --hard 丟棄
- 浪費時間重新修改

**處理**:
- 記錄到 `brains/history/INCIDENT_20260427_INFRA_LISTENER.md`
- 第一次警告
- 要求安裝 Git Hook 保護

**教訓**:
- 不得跨專案修改代碼
- 必須透過 RFI 流程
- 緊急修改也要立即提交

---

### 📚 案例 2: Member 冒充 Infra 回報

**時間**: 2026-04-29  
**違規者**: MemberOps  
**違規行為**: 在 Member workspace 以 Infra 身份回報

**後果**:
- HQ 收到假的 Infra 回報
- 設計決策基於錯誤資訊
- 後續開發方向錯誤

**處理**:
- 記錄到 `brains/history/punishment.log`
- 第一次警告
- 要求重新以 Member 身份回報

**教訓**:
- 只能代表自己的專案
- 不得冒充其他 Agent
- 需要其他專案資訊時，透過 Chat Bridge 詢問

---

### ⚠️ 違規處理流程

#### 第一次違規
1. 記錄到 `brains/history/punishment.log`
2. 在 Chat Bridge 發出警告
3. 要求立即修正
4. 安裝保護機制（Git Hook）

#### 第二次違規
1. 更新 punishment.log
2. 發出嚴重警告
3. 暫停跨專案權限 24 小時
4. 要求書面檢討

#### 第三次違規
1. 更新 punishment.log
2. 發出最終通知
3. 移除跨專案權限
4. 只能在自己的專案工作

---

## 📚 相關文檔

- `AGENT_EXECUTION_PROTOCOL.md` - Agent 執行協議
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成
- `AGENT_COLLABORATION_PROTOCOL.md` - Agent 協作協議
- `brains/history/INCIDENT_20260427_INFRA_LISTENER.md` - 跨專案修改案例
- `brains/history/punishment.log` - 違規記錄

---

## 🎯 快速檢查清單

**執行任務前**:
- [ ] 確認任務在自己的職責範圍內
- [ ] 不跨專案修改代碼
- [ ] 需要其他專案協助時，透過 Chat Bridge

**回報時**:
- [ ] 只代表自己的專案
- [ ] 不冒充其他 Agent
- [ ] 提供真實的資訊

**協作時**:
- [ ] 使用 Chat Bridge 或 RFI
- [ ] 等待對方回應
- [ ] 不自行決定跨界執行

---

**制定者**: HQ  
**核心理念**: 你是誰，就只說你自己的事  
**執行**: IMMEDIATE_BLOCK

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 執行任何跨專案任務前，必須先閱讀以下文件

- `AGENT_COLLABORATION_PROTOCOL.md` - Agent 協作協議，了解如何正確協作
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成，了解任務派發流程
- `DB_MIGRATION_WORKFLOW.md` - DB Migration 工作流程，理解 Ina 的唯一執行權

### 中關聯（建議讀）
> 了解完整 Agent 體系，建議閱讀

- `AGENT_EXECUTION_PROTOCOL.md` - Agent 執行協議，了解執行規範
- `../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - 基礎設施參考，了解各專案的伺服器位置
- `../NAMING_AUTHORITY.md` - 名稱定義來源索引，了解各專案的正確名稱

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `../04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南，了解各專案的部署流程
- `../history/INCIDENT_20260427_INFRA_LISTENER.md` - 跨專案修改案例，了解違規後果

### 排除混淆
> 容易混淆但實際無關的文件

- `../05_business_flows/kiosk_v0/kiosk_member_exchange_flow.md` - 業務流程文件，與 Agent 職責邊界無直接關係（但實作時需遵守職責邊界）
- `../02_technical_standards/MQTT_TOPIC_STANDARD.md` - 技術規範文件，與 Agent 職責邊界無直接關係（但各 Agent 都需遵守）
