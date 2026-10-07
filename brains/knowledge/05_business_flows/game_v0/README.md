# game_v0 業務域

**韌體**：`IOTwawS3`（遊戲機通訊卡）  
**MQTT 前綴**：`device/{chip_id}/`  
**Session 管理**：Member（`memberv9.device_sessions`）  
**負責 Agent**：Mina（Member）、Coli（韌體）、Ina（Infra）

---

## 📁 v3 完整設計文件（推薦）

**目錄**：`game_v0_v3/`

完整的 v3 設計文件，分為 10 個清晰的文件：

| 文件 | 說明 |
|------|------|
| `README.md` | 📖 目錄索引、快速導航 |
| `01_design_decisions.md` | 🎯 核心設計決策、三層保護機制、業務規則 |
| `02_db_schema.md` | 🗄️ 資料表結構、欄位定義、Migration |
| `09_task_allocation.md` | 📋 各 Agent 任務分配、驗收標準 |

**其他文件**（待創建）：
- `03_api_spec.md` - Member API 規格
- `04_mqtt_spec.md` - MQTT 主題、Payload
- `05_infra_spec.md` - Infra API 規格
- `06_session_lifecycle.md` - Session 生命週期
- `07_scenarios_matrix.md` - 12 種情境矩陣
- `08_user_scenarios.md` - 用戶情境演示

👉 **開始實作請先讀**：`game_v0_v3/README.md`

---

## 📄 其他文件

| 文件 | 說明 | 狀態 |
|------|------|------|
| `DESIGN_SUMMARY_V3.md` | v3 設計摘要（單一文件版本） | ✅ 完整 |
| `session_scenarios_matrix.md` | 完整情境矩陣 | ✅ 完整 |
| `game_v0_flow.md` | v2 設計文件（歷史參考） | ⚠️ 過時 |
| `redemption_vending_architecture.md` | 彩票/代幣雙軌資產架構 | ✅ 有效 |

---

## 📝 臨時文件（Temps/）

| 文件 | 說明 | 狀態 |
|------|------|------|
| `scenario_xiaoming_game_machine.md` | 小明視角的完整遊戲流程（10 種情境） | ✅ v3 |
| `game_v0_design_v2.md` | v2 設計草稿 | ❌ 廢棄 |

---

## 🎯 核心設計（v3）

### Session 表位置
- **表名**: `memberv9.device_sessions`
- **管理方**: Member（不是 Owner）

### 三層保護機制
1. **Layer 1**: Session 監測（120秒，ESP32 發 `session_timeout`）
2. **Layer 2**: 診斷心跳（5分鐘，判斷 ESP32 存活）
3. **Layer 3**: MQTT LWT（即時，判斷 ESP32 斷線）

### 關鍵業務規則
- ✅ 一人一台（只查 `device_sessions`）
- ✅ 空窗期撿便宜（接受業務風險）
- ✅ 孤兒分數（記錄但不補償）
- ✅ 洗分流程（不需要再掃碼）
- ✅ 重複掃碼（回傳現有 session）
- ✅ ESP32 離線（提示未連線，不強制結束）
- ✅ 合約條款（掃碼時顯示）

---

## ⚠️ 邊界聲明

本域的文件**不引用** `kiosk_v0/` 的業務邏輯。  
跨域共用的技術標準（MQTT 格式、WebSocket 頻道）在 `02_technical_standards/` 查詢。

**嚴禁混淆**：
- `game_v0` 的 session 在 `memberv9.device_sessions`
- `kiosk_v0` 的 session 在 `memberv9.kiosk_sessions`
- 兩者完全分離，互不影響

---

*維護者：HQ | 最後更新：2026-05-15*

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 開發遊戲機功能前，必須先閱讀以下文件

- `../../02_technical_standards/MQTT_TOPIC_STANDARD.md` - MQTT 主題規範，`device/{chip_id}/` 主題的唯一真理
- `../../02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md` - WebSocket 頻道規範，遊戲機即時通訊
- `../../NAMING_AUTHORITY.md` - 名稱定義來源索引，確保使用正確的識別碼格式
- `game_v0_v3/README.md` - v3 完整設計文件索引（推薦從這裡開始）

### 中關聯（建議讀）
> 了解完整業務流程，建議閱讀

- `../../01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界，了解 Mina/Coli/Ina 的分工
- `../../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - 基礎設施參考，了解 Member/Infra 的伺服器位置
- `redemption_vending_architecture.md` - 彩票/代幣雙軌資產架構，理解資產系統

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `session_scenarios_matrix.md` - 完整情境矩陣，了解 12 種業務情境
- `../../04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南，部署 Member 專案

### 排除混淆
> 容易混淆但實際無關的文件

- `../kiosk_v0/kiosk_member_exchange_flow.md` - 兌幣機流程，不同的業務域（兌幣 vs 遊戲）
- `../kiosk_v0/kiosk_identification_system.md` - 兌幣機識別碼，使用不同的識別碼體系（kiosk_id vs device_id）
- `game_v0_flow.md` - v2 設計文件，已過時，請使用 v3 文件
