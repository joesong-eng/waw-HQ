# vHQ 架構與技術標準速查手冊 (Architecture & Standards Summary)

**版本**：v1.3 (依 Joe 質疑與 mHQ 最新裁定校準版)  
**守備主機**：VPS bessie202 (`/home/ubuntu/WaW`)  
**負責人**：vHQ (VPS-HQ / 開發總指揮)  

---

## 一、MQTT 主題與 Chip ID 標準 (SSOT 引用與最新裁定)

> **最高原則**：全體 Agent 必須直接以 `brains/incoming_mhq_knowledge_20261008/02_technical_standards/MQTT_TOPIC_STANDARD.md`（版本 v2.1.0）為基準，並遵循最新現場裁定。

### 1. WAW-USS v1.0 唯一強制主標準路徑
```text
waw/v1/{site_id}/signal/{chip_id}/{action}
```
依據 Joe 與 mHQ 最新核實之現場實作 SSOT：
- `{chip_id}`：**12 碼小寫十六進位 (Hex) MAC、無冒號**（如 `df1e4c4b1105`）。
  - 實作鐵證：IOTwawS3 (`%02x`)、IOTkiosk_v0 韌體採樣與 Infra 跨庫 SQL `LOWER(TRIM(NEW.chip_id))` 皆已正規化為小寫。移交包舊文件之「大寫」記載已證實為過時描述，以現場實作為準。
- `{action}`：現行標準主題動作依 `MQTT_TOPIC_STANDARD.md` 定義為 4 個主動作：
  1. `event`：狀態變更與即時事件上報（硬體發布）。
  2. `status`：定期遙測與運行狀態（硬體發布，QoS 1，Retain true）。
  3. `cmd`：雲端對硬體的下行控制指令（雲端發布，QoS 1）。
  4. `ack`：指令執行結果回執（硬體發布，QoS 1）。
  - *注意*：關於 IOTwawS3 實作中發布之 `session_end` 等擴展動作與文檔之差異，遵循 mHQ 指示，**列入待後續獨立工單整併，不私自擴充裁定**。

### 2. 舊版相容層 (Legacy)
- 結構：`kiosk/{chip_id}/...` 與 `device/{chip_id}/...`
- 狀態：僅供歷史過渡硬體讀取，**嚴禁新增任何用途**。

---

## 二、即時通訊 (WebSocket Reverb)

- **規範來源**：參照 `02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md`。
- **守護角色**：由 Mina (Member, yd177) 守護 Reverb WS 服務，支援前端即時心跳與狀態推播。

---

## 三、資料庫與數據遷移治理 (需現場查證)

> **注意**：以下資料庫連線與結構資訊源自移交文檔，**實際連線帳密、遠端 host 與庫名變更需以 202 現場各專案 `.env` 及 MySQL 實測核實**，不盲目奉為唯一硬編碼。

1. **邏輯三庫分工**：
   - 商戶營運業務庫 (Sophie / Owner)
   - 基礎設施與設備遙測庫 (Ina / Infra)
   - 會員與前端互動庫 (Mina / Member)
2. **跨庫變更防線**：
   - 跨庫資料存取必須遵循 Ina 與各專案規範，嚴禁跨界無授權直連修改主表。

---

## 四、部署與運維標準 (需現場查證)

> **注意**：各專案之具體 build step（pnpm / npm / pip）、Artisan 指令與服務 systemd 名稱，**需在部署前依各專案 `package.json`、`composer.json` 及伺服器現場實況核實**。

1. **部署原則**：
   - 生產 VPS 嚴守 **pull-only**。
   - 所有代碼更新皆由 202 驗證通過、推送到 GitHub 後，再於目標 VPS 執行拉取與標準更新。
2. **目錄與權限慣例**：
   - 寶塔站點目錄慣例為 `/www/wwwroot/<domain>`，所有者慣例為 `www:www`。
