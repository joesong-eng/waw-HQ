# QR Code 統一 URL 格式 — 實作計劃

> **版本**: 1.1.0
> **日期**: 2026-05-13 (UTC+8)
> **狀態**: � Phase 1 完成 | 🟡 Phase 2 進行中（Allie、Hubie、Mina）
> **Chat Bridge 任務**: msg id=162, 167

---

## 目標

將 QR Code 從純文字格式統一改為 URL 格式：

| 機台類型 | 舊格式 | 新格式 |
|---------|--------|--------|
| 兌幣機 | `KIOSK:{node_id}:TOKEN:{token}` | `https://win.tg25.win/kiosk?id={node_id}&token={token}` |
| 遊戲機 | `{"type":"collector","chip_id":"...","mac":"..."}` | `https://win.tg25.win/m/play?node_id={node_id}` |

**效果**：手機相機掃到後自動跳轉，未登入導向 Member 登入頁。
**安全性**：遊戲機 QR Code 改用 `node_id`（`device_NNN`），不再暴露 MAC address。

---

## 識別碼規範

- 兌幣機 `node_id`：`kiosk_NNN`，定義見 `kiosk_v0/kiosk_identification_system.md`
- 遊戲機 `node_id`：`device_NNN`，定義見 `game_v0/device_identification_system.md`

---

## Phase 1：Ina（前置條件）✅ 已完成

### 1-A：DB Migration ✅

```sql
ALTER TABLE devices 
ADD COLUMN node_id VARCHAR(20) UNIQUE NULL 
COMMENT 'device_NNN 格式，例：device_001'
AFTER chip_id;
```

**完成時間**：2026-05-13 13:53
**驗證**：欄位已成功新增，UNIQUE 索引已建立

### 1-B：Infra 新增 API ✅

檔案：`api/credit-relay/routers/device.py`

新增端點：
```
GET /api/device/by-node/{node_id}
Header: X-API-Key: ***REMOVED***

Response 200:
{
  "success": true,
  "chip_id": "i767e3ieju7wncy2",
  "node_id": "device_001",
  "name": "娃娃機 #5",
  "status": "active",
  "pulse_to_display": 10,
  "pulse_to_token": 1.0,
  "out_pulse_to_ticket": 1.0,
  "config_json": {"credit_default":100,"credit_options":[100,200,300,500,1000]}
}
Response 404: {"error": "device not found"}
Response 422: {"error": "device not active"}
```

**完成時間**：2026-05-13 13:53
**驗證**：curl 測試通過，已部署到生產環境

---

## Phase 2：Phase 1 完成後同時進行 🟡 進行中

**開始時間**：2026-05-13 13:56
**Chat Bridge 通知**：msg id=167

### 2-A：Allie — 燒錄列印改格式 🟡

檔案：
- `resources/views/devices/burning.blade.php`：`window.printSingleQr`（L1474）
- `DeviceController.php`：`generateQrPdf`（L637）

改動：遊戲機 QR Code 從 JSON 字串改為 URL：
```
舊：{"type":"collector","chip_id":"...","mac":"..."}
新：https://win.tg25.win/m/play?node_id={node_id}
```

注意：
- `node_id` 從 `iotv9.devices.node_id` 取得
- `node_id` 為 null 時顯示錯誤「請先設定機台編號」
- 兌幣機的 QR Code 不需要改（由 iHub 生成）

---

### 2-B：Hubie — iHub QR Code 改格式 🟡

檔案：`iHub/src/main.js` 第 252 行

```javascript
// 改前
await generateQR(`KIOSK:${KIOSK_ID}:TOKEN:${data.token}`);

// 改後
await generateQR(`https://win.tg25.win/kiosk?id=${KIOSK_ID}&token=${data.token}`);
```

注意：
- `KIOSK_ID` 變數名稱不變，只是 URL 參數名從 `kiosk` 改為 `id`
- 改完後必須 `npm run build`，確認 `dist/assets/*.js` 時間戳更新
- 部署後用手機相機掃 QR Code，確認跳到正確 URL

---

### 2-C：Mina — Member 前端 + 後端 🟡

**前端（`welcome.blade.php`）**：

1. 第 911 行：`searchParams.get('kiosk')` 改為 `searchParams.get('id')`
2. 新增遊戲機 URL 判斷（在 `DEVICE:` 判斷之前）：
```javascript
if (decodedText.includes('win.tg25.win/m/play')) {
  const urlObj = new URL(decodedText);
  const nodeId = urlObj.searchParams.get('node_id');
  if (nodeId) {
    window.location.href = `/m/play?node_id=${encodeURIComponent(nodeId)}`;
  }
  return;
}
```
3. 保留舊格式 `KIOSK:` 和 `DEVICE:` 判斷（向下相容）

**路由（`routes/web.php`）**：
- `/kiosk` 加 auth middleware
- `/m/play` 加 auth middleware

**後端 bind API（`DeviceController.php`）**：
- `POST /api/device/bind` request body 從 `{chip_id}` 改為 `{node_id}`
- 呼叫 Infra：`GET https://api.tg25.win/api/device/by-node/{node_id}`
  - Header: `X-API-Key: ***REMOVED***`
- `device_sessions` 表新增 `node_id` 欄位（migration），改存 `node_id`

---

## 整合測試標準

Phase 2 全部完成後：

- [ ] 手機相機掃兌幣機 QR Code → 跳到 `win.tg25.win/kiosk?id=...&token=...` → 未登入導向登入頁
- [ ] 手機相機掃遊戲機 QR Code → 跳到 `win.tg25.win/m/play?node_id=device_001` → 未登入導向登入頁
- [ ] Member APP 內掃兌幣機 QR Code → 正常走兌幣流程
- [ ] Member APP 內掃遊戲機 QR Code → 正常走開分流程
- [ ] 舊格式 `KIOSK:` 在 APP 內掃仍然可用（向下相容）
- [ ] 舊格式 `DEVICE:` 在 APP 內掃仍然可用（向下相容）

---

## 進度追蹤

| 任務 | 負責人 | 狀態 | 完成時間 |
|------|--------|------|---------|
| 1-A: DB Migration | Ina | ✅ 完成 | 2026-05-13 13:53 |
| 1-B: Infra API | Ina | ✅ 完成 | 2026-05-13 13:53 |
| 2-A: Alliance 燒錄列印 | Allie | 🟡 進行中 | - |
| 2-B: iHub QR Code | Hubie | 🟡 進行中 | - |
| 2-C: Member 前後端 | Mina | 🟡 進行中 | - |

---

*制定者：HQ | 版本：1.1.0 | 最後更新：2026-05-13 13:56*

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 實作 QR Code 統一計劃前，必須先閱讀以下文件

- `../../02_technical_standards/QRCODE_FORMAT_STANDARD.md` - QR Code 格式規範，本計劃必須遵守的唯一真理
- `../kiosk_v0/kiosk_identification_system.md` - 兌幣機識別碼體系，理解 kiosk_id/node_id
- `README.md` - game_v0 業務域索引，理解遊戲機識別碼體系

### 中關聯（建議讀）
> 了解完整實作流程，建議閱讀

- `../../01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界，了解 Allie/Hubie/Mina/Ina 的分工
- `../../01_agent_governance/TASK_ROUTING_AND_COMPLETION.md` - 任務路由與完成，了解多 Agent 協作的部署順序規範
- `../../04_deployment_operations/DEPLOYMENT_GUIDE.md` - 部署指南，了解各專案的部署流程

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `../../NAMING_AUTHORITY.md` - 名稱定義來源索引，確保使用正確的識別碼格式
- `../kiosk_v0/kiosk_member_exchange_flow.md` - 兌幣流程，理解兌幣機 QR Code 的使用場景

### 排除混淆
> 容易混淆但實際無關的文件

- `../../02_technical_standards/MQTT_TOPIC_STANDARD.md` - MQTT 主題規範，與 QR Code 格式無直接關係（但都使用 chip_id/node_id）
- `../../02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md` - WebSocket 頻道規範，與 QR Code 格式無直接關係
