# kiosk_v0 業務域

**韌體**：`IOTkiosk_v0`（紙鈔機收鈔卡）
**MQTT 前綴**：`kiosk/{chip_id}/`
**資料庫**：`waw_member_production`（yd47）、`iotv9.kiosks`（infra）
**負責 Agent**：Mina（Member）、Hubie（iHub）、Fio（韌體）、Ina（Infra）

## 文件清單

| 文件 | 說明 |
|------|------|
| `kiosk_three_screen_ux_flow.md` | 三端 UX 流程（iHub / Member / sim-bill），設計定稿 |
| `kiosk_member_exchange_flow.md` | 兌幣業務流程與 API 規範 |
| `kiosk_bill_acceptor_interaction_flow.md` | 紙鈔機硬體互動流程（RS232 時序） |
| `kiosk_ux_design.md` | UX 設計規格 |
| `kiosk_engineering_dashboard_design.md` | 工程測試頁設計 |

## 邊界聲明

本域的文件**不引用** `game_v0/` 的業務邏輯。
跨域共用的技術標準（MQTT 格式、WebSocket 頻道）在 `02_technical_standards/` 查詢。
