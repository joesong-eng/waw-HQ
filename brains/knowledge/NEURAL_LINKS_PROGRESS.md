# 文件神經連結建置進度

> **最後更新**：2026-05-25  
> **目標**：為所有核心文件建立神經連結，形成知識網路

---

## 📊 總體進度

- **已完成**：11 份文件
- **待補充**：約 15 份文件
- **完成率**：約 42%

---

## ✅ 已完成神經連結的文件

### 技術標準（3/5）

- ✅ `02_technical_standards/MQTT_TOPIC_STANDARD.md`
- ✅ `02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md`
- ✅ `02_technical_standards/QRCODE_FORMAT_STANDARD.md`
- ⏳ `02_technical_standards/hardware_pulse_mapping.md`
- ⏳ `02_technical_standards/signal_flow_monitor.md`

### Agent 治理（4/4）

- ✅ `01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md`
- ✅ `01_agent_governance/AGENT_EXECUTION_PROTOCOL.md`
- ✅ `01_agent_governance/AGENT_COLLABORATION_PROTOCOL.md`
- ✅ `01_agent_governance/TASK_ROUTING_AND_COMPLETION.md`

### 部署運維（1/3）

- ✅ `04_deployment_operations/INFRASTRUCTURE_REFERENCE.md`
- ⏳ `04_deployment_operations/DEPLOYMENT_GUIDE.md`
- ⏳ `04_deployment_operations/V9_OPS_AUTOMATION.md`

### 業務流程 - kiosk_v0（2/6）

- ⏳ `05_business_flows/kiosk_v0/kiosk_three_screen_ux_flow.md`
- ✅ `05_business_flows/kiosk_v0/kiosk_member_exchange_flow.md`
- ✅ `05_business_flows/kiosk_v0/kiosk_identification_system.md`
- ⏳ `05_business_flows/kiosk_v0/kiosk_bill_acceptor_interaction_flow.md`
- ⏳ `05_business_flows/kiosk_v0/kiosk_ux_design.md`
- ⏳ `05_business_flows/kiosk_v0/kiosk_engineering_dashboard_design.md`

### 業務流程 - game_v0（0/3）

- ⏳ `05_business_flows/game_v0/redemption_vending_architecture.md`
- ⏳ `05_business_flows/game_v0/game_v0_flow.md`
- ⏳ `05_business_flows/game_v0/qrcode_url_unification_plan.md`

### 根層文件（1/5）

- ✅ `NAMING_AUTHORITY.md`
- ✅ `DOCUMENT_INDEX.md`（本次更新）
- ⏳ `FILE_REGISTRATION_SYSTEM.md`
- ✅ `NEURAL_LINKS_PROGRESS.md`（本文件）
- ⏳ `STEERING_FILE_TEMPLATE.md`

---

## 🎯 下一步優先順序

### 優先級 1：核心業務流程（高頻使用）

1. `05_business_flows/kiosk_v0/kiosk_three_screen_ux_flow.md` - 三螢幕 UX 流程
2. `05_business_flows/kiosk_v0/kiosk_bill_acceptor_interaction_flow.md` - 紙鈔機互動流程
3. `04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南

### 優先級 2：技術標準補充

4. `02_technical_standards/hardware_pulse_mapping.md` - 硬體脈衝對應
5. `05_business_flows/game_v0/game_v0_flow.md` - 遊戲機流程

### 優先級 3：其他文件

6. `05_business_flows/kiosk_v0/kiosk_ux_design.md`
7. `05_business_flows/kiosk_v0/kiosk_engineering_dashboard_design.md`
8. `05_business_flows/game_v0/redemption_vending_architecture.md`
9. `05_business_flows/game_v0/qrcode_url_unification_plan.md`
10. `04_deployment_operations/V9_OPS_AUTOMATION.md`

---

## 📝 神經連結格式檢查清單

為文件添加神經連結時，確保：

- [ ] 章節標題為「## 🔗 文件神經連結」
- [ ] 包含四個子章節：強關聯、中關聯、弱關聯、排除混淆
- [ ] 每個連結都有簡短說明（為何必讀/關聯性/參考價值/為何混淆）
- [ ] 使用相對路徑（從當前文件位置出發）
- [ ] 路徑正確（實際文件存在）
- [ ] 更新 `DOCUMENT_INDEX.md` 的神經連結狀態欄位

---

## 🔄 維護規範

### 新增文件時

1. 在文件末尾添加神經連結章節
2. 更新本文件的進度追蹤
3. 更新 `DOCUMENT_INDEX.md` 的對應章節
4. 更新相關文件的神經連結（雙向連結）

### 移動文件時

1. 更新該文件內的所有相對路徑
2. 更新所有引用該文件的神經連結
3. 更新本文件的路徑
4. 更新 `DOCUMENT_INDEX.md` 的路徑

### 刪除文件時

1. 檢查是否有其他文件引用
2. 移除所有引用該文件的神經連結
3. 從本文件移除該項目
4. 從 `DOCUMENT_INDEX.md` 移除該項目

---

## 📈 進度歷史

| 日期 | 完成數 | 新增文件 | 備註 |
|------|--------|---------|------|
| 2026-05-24 | 7 | MQTT, WebSocket, QR Code, NAMING_AUTHORITY, INFRASTRUCTURE_REFERENCE, kiosk_member_exchange_flow, kiosk_identification_system | 初始建置 |
| 2026-05-25 | 11 | AGENT_RESPONSIBILITY_BOUNDARIES, AGENT_EXECUTION_PROTOCOL, AGENT_COLLABORATION_PROTOCOL, TASK_ROUTING_AND_COMPLETION | Agent 治理文件完成 |
| 2026-05-25 | 11 | - | 完成 TASK_20260525_001（QR Code 格式統一），驗證兩階段派發 SOP |

---

## 🎓 經驗總結

### 神經連結的價值

1. **減少重複閱讀**：知道哪些文件必讀，哪些可選
2. **避免遺漏**：強關聯文件確保不會漏讀重要規範
3. **排除混淆**：明確指出容易混淆的文件，避免走錯方向
4. **提升效率**：從一個文件快速找到相關文件，不需要在目錄中搜尋

### 建置經驗

1. **強關聯要精準**：只列出真正必讀的文件（3-5 份為宜）
2. **排除混淆很重要**：特別是業務域不同但名稱相似的文件
3. **相對路徑要正確**：從當前文件位置出發，使用 `../` 返回上層
4. **雙向連結**：A 引用 B 時，B 也應該引用 A（如果有關聯）

---

*維護者: HQ | 最後更新: 2026-05-25*
