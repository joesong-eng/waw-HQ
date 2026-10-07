# game_v0 完整設計文件（v3.0）

> **版本**: 3.0.0  
> **日期**: 2026-05-15  
> **維護者**: HQ（唯一寫入權）  
> **狀態**: ✅ 設計定稿，待派任務實作

---

## 文件結構

本目錄包含 game_v0（遊戲機開分/洗分）的完整設計文件，分為以下部分：

### 核心設計
| 文件 | 說明 |
|------|------|
| `01_design_decisions.md` | 核心設計決策、三層保護機制、業務規則 |
| `02_db_schema.md` | 資料表結構、欄位定義、索引 |
| `03_api_spec.md` | Member API 規格（完整） |
| `04_mqtt_spec.md` | MQTT 主題、Payload、QoS |
| `05_infra_spec.md` | Infra API 規格、Listener 訂閱 |

### 情境與流程
| 文件 | 說明 |
|------|------|
| `06_session_lifecycle.md` | Session 生命週期、狀態機、超時機制 |
| `07_scenarios_matrix.md` | 12 種情境交叉配對矩陣 |
| `08_user_scenarios.md` | 小明視角的完整情境演示 |

### 實作指南
| 文件 | 說明 |
|------|------|
| `09_task_allocation.md` | 各 Agent 任務分配、優先順序、驗收標準 |
| `10_testing_guide.md` | 測試參數、curl 指令、驗收清單 |

---

## 快速導航

### 我是 Agent，要開始實作
1. 先讀 `01_design_decisions.md`（理解核心設計）
2. 再讀 `09_task_allocation.md`（找到自己的任務）
3. 根據任務類型讀對應規格：
   - Member 後端 → `03_api_spec.md` + `02_db_schema.md`
   - Infra 後端 → `05_infra_spec.md` + `04_mqtt_spec.md`
   - ESP32 韌體 → `04_mqtt_spec.md`
   - 前端 → `03_api_spec.md` + `08_user_scenarios.md`

### 我是 HQ，要派發任務
1. 讀 `09_task_allocation.md`（任務清單）
2. 讀 `01_design_decisions.md`（設計決策，用於回答 Agent 疑問）
3. 讀 `07_scenarios_matrix.md`（情境矩陣，用於驗收）

### 我是 Joe，要審核設計
1. 讀 `01_design_decisions.md`（核心設計）
2. 讀 `06_session_lifecycle.md`（Session 機制）
3. 讀 `08_user_scenarios.md`（用戶體驗）

---

## 設計摘要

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

## 測試設備

| 參數 | 值 |
|------|---|
| chip_id | i767e3ieju7wncy2（模擬器） |
| node_id | device_001 |
| 簡化參數 | 1元=1代幣=1分=1彩票（全部 1:1） |

---

*維護者：HQ | 最後更新：2026-05-15*
