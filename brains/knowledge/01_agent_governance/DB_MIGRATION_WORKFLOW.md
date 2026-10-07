# DB Migration 工作流程

> **版本**: 1.0  
> **最後更新**: 2026-05-15  
> **適用對象**: 所有需要 DB 變更的 Agent

---

## 📋 核心原則

### 🔐 唯一執行者：Ina (InfraOps)

**原因**：
- 所有 DB 實體在 `infra` 伺服器（`141.148.165.50`）
- Member DB、Owner DB、Alliance DB 都由 Infra 統一管理
- 避免多個 Agent 同時操作 DB 導致衝突或鎖表

**其他 Agent 的職責**：
- ✅ 說清楚需求（哪個表、哪個欄位、要做什麼）
- ❌ 不寫 migration 檔案
- ❌ 不決定實作方式
- ❌ 不直接操作 DB

**Ina 的職責**：
- ✅ 評估需求
- ✅ 決定實作方式（migration / ALTER TABLE / 其他）
- ✅ 執行 DB 變更
- ✅ 處理版本控制（如需要）
- ✅ 回報執行結果

---

## 🔄 標準工作流程

### 步驟 1：Agent 發起 RFI

透過 Chat Bridge 向 @Ina 發送 RFI，格式如下：

```markdown
@Ina RFI: [專案名稱] DB Migration

**專案**: Member / Owner / Alliance
**伺服器**: yd47 / yd174 / yd16

**變更需求**:
- [具體說明要做什麼]

**用途說明**: [為什麼需要這個變更]

**請求**: 請執行 DB 變更
```

### 步驟 2：Ina 評估並執行

1. **評估需求**：確認變更的合理性和影響範圍
2. **決定實作方式**：
   - 簡單變更：直接 `ALTER TABLE`
   - 複雜變更：寫 migration 檔案
   - 資料遷移：寫 migration + data seeder
3. **執行變更**：SSH 到對應伺服器執行
4. **驗證結果**：確認變更成功且不影響現有資料

### 步驟 3：Ina 回報結果

```markdown
@[Agent] 【DB Migration 完成】

**變更內容**: [實際執行的 SQL 或 migration]
**執行結果**: 成功 / 失敗
**影響範圍**: [受影響的表和欄位]
**驗證狀態**: [如何驗證的]

[如有錯誤訊息，附上完整 log]
```

### 步驟 4：Agent 繼續開發

收到 Ina 的完成回報後，Agent 可以繼續開發相關功能。

---

## 📝 RFI 範例

### 範例 1：新增 ENUM 值

```markdown
@Ina RFI: Member DB Migration

**專案**: Member
**伺服器**: yd47

**變更需求**:
- 在 wallet_transactions 表的 type 欄位（ENUM）加入 'baseline' 值
- 現有值：kiosk_deposit, machine_load, machine_settle, redemption_consume, manual_adjust
- 新增值：baseline

**用途說明**: creditOut() 建立 baseline 記錄時需要此值

**請求**: 請執行 DB 變更
```

### 範例 2：新增欄位

```markdown
@Ina RFI: Owner DB Migration

**專案**: Owner
**伺服器**: yd174

**變更需求**:
- 在 devices 表新增 node_id 欄位
- 類型：VARCHAR(255)
- 可為空：NO
- 預設值：無
- 索引：UNIQUE

**用途說明**: 用於設備的業務識別碼，與 chip_id（硬體 MAC）區分

**請求**: 請執行 DB 變更
```

### 範例 3：新增表

```markdown
@Ina RFI: Alliance DB Migration

**專案**: Alliance
**伺服器**: yd16

**變更需求**:
- 新增 device_bindings 表
- 欄位：
  - id (BIGINT, PRIMARY KEY, AUTO_INCREMENT)
  - chip_id (VARCHAR(255), NOT NULL, UNIQUE)
  - distributor_id (BIGINT, NOT NULL, FOREIGN KEY → distributors.id)
  - bound_at (TIMESTAMP, NOT NULL)
  - created_at (TIMESTAMP)
  - updated_at (TIMESTAMP)
- 索引：
  - chip_id (UNIQUE)
  - distributor_id (INDEX)

**用途說明**: 記錄設備與代理商的綁定關係

**請求**: 請執行 DB 變更
```

### 範例 4：修改欄位類型

```markdown
@Ina RFI: Member DB Migration

**專案**: Member
**伺服器**: yd47

**變更需求**:
- 修改 kiosk_sessions 表的 amount 欄位
- 原類型：INT
- 新類型：DECIMAL(10,2)

**用途說明**: 需要支援小數金額（如 0.5 元）

**請求**: 請執行 DB 變更
```

---

## ⚠️ 嚴禁的行為

### ❌ Agent 不得做的事

1. **直接操作 DB**
   ```bash
   # ❌ 錯誤
   ssh yd47 "mysql -u root -p -e 'ALTER TABLE ...'"
   ```

2. **自己寫 migration 然後要求 Ina 執行**
   ```markdown
   # ❌ 錯誤
   @Ina 我寫好 migration 了，請執行：
   database/migrations/2026_05_15_xxxxx_add_column.php
   ```

3. **繞過 Ina 自行執行**
   ```bash
   # ❌ 錯誤
   ssh yd47 "cd /www/wwwroot/win.tg25.win && php artisan migrate --force"
   ```

4. **在 VPS 上直接修改 DB schema**
   ```bash
   # ❌ 錯誤
   ssh yd47
   mysql -u root -p
   ALTER TABLE wallet_transactions ADD COLUMN ...
   ```

### ✅ 正確做法

**只需要做一件事**：透過 Chat Bridge 向 @Ina 說清楚需求

```markdown
@Ina RFI: [專案] DB Migration

**變更需求**: [說清楚要做什麼]
**用途說明**: [為什麼需要]
```

---

## 🎯 快速檢查清單

**發起 RFI 前**：
- [ ] 確認變更的必要性（是否真的需要改 DB？）
- [ ] 說清楚哪個專案、哪個表、哪個欄位
- [ ] 說明用途（為什麼需要這個變更）
- [ ] 不自己寫 migration 檔案

**Ina 執行前**：
- [ ] 評估變更的影響範圍
- [ ] 決定實作方式（migration / ALTER TABLE）
- [ ] 確認不會影響現有資料
- [ ] 準備 rollback 方案（如需要）

**執行後**：
- [ ] 驗證變更成功
- [ ] 確認現有功能不受影響
- [ ] 回報執行結果給發起 Agent
- [ ] 處理版本控制（如需要）

---

## 📚 相關文檔

- `AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界（DB Migration 執行權限）
- `AGENT_COLLABORATION_PROTOCOL.md` - Agent 協作協議
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成

---

## 🔍 常見問題

### Q1: 為什麼不能自己寫 migration？

**A**: 因為：
1. Ina 是 DB 唯一管理者，需要統一管理 schema 變更
2. Ina 可以評估變更的影響範圍，避免衝突
3. Ina 可以決定最佳實作方式（不一定要用 migration）
4. 避免多個 Agent 同時操作 DB 導致鎖表或衝突

### Q2: 緊急情況可以自己改嗎？

**A**: 不行。即使緊急，也必須透過 @Ina。Ina 會優先處理緊急需求。

如果真的是生產環境崩潰級別的緊急（Ina 不在線），可以：
1. 先在 Chat Bridge 說明情況
2. 執行最小化修復
3. 立即通知 Ina
4. 記錄到 `brains/history/INCIDENT_*.md`

### Q3: 本地開發環境可以自己改嗎？

**A**: 可以。本地開發環境（如 Mac 上的測試 DB）可以自己操作。但生產環境（VPS）的 DB 必須透過 Ina。

### Q4: 如果 Ina 不在線怎麼辦？

**A**: 在 Chat Bridge 留言，Ina 上線後會處理。如果真的很緊急，可以：
1. 在 Chat Bridge 標註 `[緊急]`
2. 說明緊急原因和影響範圍
3. Ina 會優先處理

---

**制定者**: HQ  
**核心理念**: 說清楚需求，讓專業的人做專業的事  
**執行**: IMMEDIATE

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 執行 DB 變更前，必須先閱讀以下文件

- `AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界，理解為什麼只有 Ina 可以執行 DB Migration
- `TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成，了解如何正確派發 RFI

### 中關聯（建議讀）
> 了解完整協作流程，建議閱讀

- `AGENT_COLLABORATION_PROTOCOL.md` - Agent 協作協議，了解如何透過 Chat Bridge 溝通
- `../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - 基礎設施參考，了解 DB 架構和伺服器位置

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `../04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南，了解部署後如何驗證 DB 變更
- `../history/INCIDENT_20260427_INFRA_LISTENER.md` - 跨專案修改案例，了解違規後果

### 排除混淆
> 容易混淆但實際無關的文件

- `../05_business_flows/kiosk_v0/kiosk_member_exchange_flow.md` - 業務流程文件，與 DB Migration 工作流程無直接關係（但業務流程可能需要 DB 變更）
- `../02_technical_standards/MQTT_TOPIC_STANDARD.md` - 技術規範文件，與 DB Migration 工作流程無直接關係

