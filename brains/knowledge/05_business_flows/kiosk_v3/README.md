# kiosk_v3 業務域 (連續塞鈔與手機主控架構)

**韌體**：`IOTkiosk_v0`（紙鈔機收鈔卡）
**MQTT 前綴**：`kiosk/{chip_id}/`
**負責 Agent**：Mina（Member）、Hubie（iHub）、Fio（韌體）、Ina（Infra）
**版本基準**：v3.0.0 (基於現場實測痛點升級，取代 kiosk_v0 舊有阻斷式流程)

## 文件清單 (Spec Inventory)

| 文件 | 說明 |
|------|------|
| `KIOSK_V3_THREE_WAY_SYSTEM_DESIGN.md` | **三端拓撲全鏈路系統設計**：現場硬體、iHub 看板、Member 控制器職責與通訊協定 |
| `KIOSK_V3_STEP_BY_STEP_IMPLEMENTATION_SPEC.md` | **分步工程實作規格書**：Phase 1~4 責任矩陣、代碼級行數修改與驗收鐵證指標 |
| `kiosk_three_screen_ux_flow_v3.md` | **三端畫面 UX 流程 v3**：廢除 st3.1.2 阻斷彈窗、硬體 IDLE 自動就緒、手機主控離場 |
| `SPEC_MEM-005_HUB-003_KIOSK_V3_EVENT_DRIVEN_FLOW.md` | **事件驅動架構規格**：MEM-005 與 HUB-003 事件流與畫面狀態映射 |

## 邊界聲明

1. 本目錄為 **kiosk_v3 專屬業務域**，與 `kiosk_v0/`（舊版歷史目錄）物理隔離，嚴禁交叉污染。
2. 平行架構：不破壞現行 v2 產線，APK 現場免重裝，完全由獨立視圖與事件狀態機驅動。
