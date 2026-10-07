# MQTT 主題統一規範 (MQTT Topic Standard)

> **版本**: 2.0  
> **最後更新**: 2026-05-08  
> **狀態**: 🔴 **強制執行** - 所有 Agent 必須遵守  
> **適用範圍**: Firmware (Fio, Coli)、Infra (Ina)、Member (Mina)、Owner (Sophie)

---

## ⚠️ 重要聲明

**本文件是 V9 系統 MQTT 主題的唯一權威規範。**

- ✅ 所有新開發必須遵循本規範
- ✅ 所有舊代碼必須遷移至本規範
- ❌ 任何 Agent 不得自行修改主題格式
- ❌ 發現不一致時，以本文件為準

**舊版文件已廢棄**：
- ❌ `pubdocs/02_protocols/PROTOCOL_KIOSK_BILL_ACCEPTOR.md`（使用 `v9/kiosk/` 前綴，已廢棄）
- ❌ 任何使用 `waw/`、`up/`、`down/`、`v9/` 前綴的文件

---

## 一、主題命名原則

### 1.1 設計理念

- **簡潔優先**：移除所有冗餘前綴（`v9/`、`waw/`、`up/`、`down/`）
- **類型分離**：`kiosk/` 專屬兌幣卡，`device/` 通用所有 ESP32
- **功能明確**：`status`（狀態）、`event`（事件）、`cmd`（指令）、`command`（系統指令）

### 1.2 主題層級結構

```
{category}/{chip_id}/{function}
```

- `category`: `kiosk` 或 `device`
- `chip_id`: ESP32 的 MAC address（小寫，無冒號），例如 `e072a1f73a78`
- `function`: 功能類型（status / event / cmd / command / data / pulse 等）

---

## 二、兌幣卡主題（kiosk_v0 / IOTkiosk_v0）

### 2.1 上行主題（ESP32 → 雲端）

| Topic | QoS | Retain | 觸發時機 | Payload 格式 |
|-------|-----|--------|---------|-------------|
| `kiosk/{chip_id}/status` | 1 | ✅ | 連線後立即 + 每 60 秒 | `{"ba_state":"IDLE","ba_error":"NONE","lifetime_total":1258700}` |
| `kiosk/{chip_id}/event` | 2 | ❌ | Escrow / Stacked / Rejected | `{"event_type":"escrow","amount":100,"timestamp":1713253800}` |
| `device/{chip_id}/status` | 1 | ✅ | 上線/下線（LWT） | `"online"` 或 `"offline"` |
| `device/{chip_id}/info` | 1 | ✅ | 上線時 | `{"chip_id":"e072a1f73a78","firmware_ver":"1.3.2"}` |
| `device/{chip_id}/diagnostic` | 1 | ❌ | 每 5 分鐘 | `{"uptime":3600,"free_heap":180000,"wifi_rssi":-65}` |

### 2.2 下行主題（雲端 → ESP32）

| Topic | QoS | 指令格式 | 說明 |
|-------|-----|---------|------|
| `kiosk/{chip_id}/cmd` | 2 | `{"action":"enable"}` | 啟用收鈔 |
| `kiosk/{chip_id}/cmd` | 2 | `{"action":"disable"}` | 禁用收鈔 |
| `kiosk/{chip_id}/cmd` | 2 | `{"action":"stack"}` | 確認收鈔 |
| `kiosk/{chip_id}/cmd` | 2 | `{"action":"reject"}` | 拒絕收鈔 |
| `device/{chip_id}/command` | 1 | `{"action":"ota_update","url":"..."}` | OTA 更新 |
| `device/{chip_id}/command` | 1 | `{"action":"reboot"}` | 重啟設備 |

---

## 三、通訊卡主題（game_v0 / IOTwawS3）

### 3.1 上行主題（ESP32 → 雲端）

| Topic | QoS | Retain | 觸發時機 | Payload 格式 |
|-------|-----|--------|---------|-------------|
| `device/{chip_id}/status` | 1 | ✅ | 連線後立即 + 每 60 秒 | `{"state":"online","uptime":3600}` |
| `device/{chip_id}/data/credit_in` | 1 | ✅ | 入金脈衝 | `{"count":1234,"lifetime":5678}` |
| `device/{chip_id}/data/credit_out` | 1 | ✅ | 出金脈衝 | `{"count":567,"lifetime":1234}` |
| `device/{chip_id}/pulse` | 1 | ❌ | 脈衝事件 | `{"type":"credit_in","value":1}` |
| `device/{chip_id}/diagnostic` | 1 | ❌ | 每 5 分鐘 | `{"uptime":3600,"free_heap":180000}` |

### 3.2 下行主題（雲端 → ESP32）

| Topic | QoS | 指令格式 | 說明 |
|-------|-----|---------|------|
| `device/{chip_id}/command` | 1 | `{"command":"assign_credit","transaction_id":"...","params":{"count":5}}` | 遠端開分 |
| `device/{chip_id}/command` | 1 | `{"command":"settle_credit","transaction_id":"..."}` | 遠端洗分 |
| `device/{chip_id}/command` | 1 | `{"command":"ota_update","transaction_id":"...","params":{"url":"..."}}` | OTA 更新 |
| `device/{chip_id}/command` | 1 | `{"command":"reboot","transaction_id":"..."}` | 重啟設備 |
| `device/{chip_id}/command` | 1 | `{"command":"simulate_pulse","transaction_id":"...","params":{"type":"credit_in","count":5}}` | 模擬採集脈衝 (測試用) |

---

## 四、Payload 格式規範

### 4.1 兌幣卡 Event Payload

**Escrow 事件**（鈔票暫存）：
```json
{
  "event_type": "escrow",
  "amount": 100,
  "timestamp": 1713253800
}
```

**Stacked 事件**（收鈔確認）：
```json
{
  "event_type": "stacked",
  "amount": 100,
  "status": "success",
  "timestamp": 1713253805
}
```

**Rejected 事件**（退鈔）：
```json
{
  "event_type": "rejected",
  "amount": 100,
  "reason": "timeout",
  "timestamp": 1713253810
}
```

### 4.2 兌幣卡 Status Payload

```json
{
  "ba_state": "IDLE",
  "ba_error": "NONE",
  "lifetime_total": 1258700,
  "timestamp": 1713253800
}
```

**ba_state 可能值**：
- `DISABLED` - 禁用（開機預設）
- `IDLE` - 就緒（綠燈）
- `ESCROW` - 暫存等待
- `STACKING` - 吞鈔中
- `REJECTING` - 退鈔中
- `FAULT` - 故障

### 4.3 兌幣卡 Command Payload

```json
{
  "action": "stack"
}
```

**action 可能值**：
- `enable` - 啟用收鈔
- `disable` - 禁用收鈔
- `stack` - 確認收鈔
- `reject` - 拒絕收鈔

---

## 五、QoS 與 Retain 策略

### 5.1 QoS 分級原則

| QoS | 用途 | 範例 |
|-----|------|------|
| 0 | 不重要的診斷資訊 | `debug` |
| 1 | 狀態心跳、診斷資訊、指令回報 | `status`、`diagnostic`、`command/response` |
| 2 | 關鍵金流事件、控制指令 | `event`、`cmd` |

### 5.2 Retain 策略

| Retain | 用途 | 範例 |
|--------|------|------|
| ✅ 是 | 狀態類訊息（新訂閱者需要最新狀態） | `status`、`info` |
| ❌ 否 | 事件類訊息（不可重複處理） | `event`、`pulse` |

---

## 六、跨系統訂閱規範

### 6.1 Infra Listener 訂閱清單

```python
# listener.py 必須訂閱以下主題
SUBSCRIPTIONS = [
    ("kiosk/+/status", 1),      # 兌幣卡狀態
    ("kiosk/+/event", 2),       # 兌幣卡事件
    ("device/+/status", 1),     # 通訊卡狀態
    ("device/+/data/#", 1),     # 通訊卡數據
    ("device/+/pulse", 1),      # 通訊卡脈衝
    ("device/+/diagnostic", 1), # 診斷資訊
]
```

### 6.2 Member WebSocket 事件命名

Infra Listener 收到 MQTT 後，轉發到 Member WebSocket 的事件名稱：

| MQTT Topic | WebSocket Event | Payload |
|-----------|----------------|---------|
| `kiosk/{chip_id}/status` | `kiosk.ba_state` | `{"chip_id":"...","ba_state":"IDLE",...}` |
| `kiosk/{chip_id}/event` | `kiosk.bill_event` | `{"chip_id":"...","event_type":"escrow",...}` |
| `device/{chip_id}/status` | `device.status` | `{"chip_id":"...","state":"online"}` |
| `device/{chip_id}/pulse` | `device.pulse` | `{"chip_id":"...","type":"credit_in",...}` |

---

## 七、ACL 權限規範

### 7.1 Mosquitto ACL 配置

```
# ESP32 設備（依 client_id 綁定）
pattern write kiosk/%c/status
pattern write kiosk/%c/event
pattern read kiosk/%c/cmd

pattern write device/%c/status
pattern write device/%c/data/#
pattern write device/%c/pulse
pattern read device/%c/command

# Infra Listener（local-joesong 憑證）
user local-joesong
topic read kiosk/#
topic read device/#
topic write kiosk/+/cmd
topic write device/+/command

# Member 後端（如需直接發 MQTT）
user member-backend
topic write kiosk/+/cmd
topic write device/+/command
```

### 7.2 ACL 變更流程

**任何 MQTT 主題格式變更，必須同步更新 ACL**：

1. 更新韌體代碼
2. 更新 `/etc/mosquitto/acl`
3. 重啟 Mosquitto：`sudo systemctl restart mosquitto`
4. 驗證權限：`mosquitto_sub -t "kiosk/+/event"`
5. 更新本規範文件

---

## 八、版本遷移指南

### 8.1 從舊版遷移

| 舊格式 | 新格式 | 狀態 |
|--------|--------|------|
| `v9/kiosk/{id}/up/bill` | `kiosk/{chip_id}/event` | ✅ 已遷移 |
| `v9/kiosk/{id}/dn/bill` | `kiosk/{chip_id}/cmd` | ✅ 已遷移 |
| `waw/kiosk/{id}/status` | `kiosk/{chip_id}/status` | ✅ 已遷移 |
| `up/kiosk/{id}/event` | `kiosk/{chip_id}/event` | ✅ 已遷移 |
| `down/kiosk/{id}/cmd` | `kiosk/{chip_id}/cmd` | ✅ 已遷移 |

### 8.2 相容性策略

**目前不保留舊格式相容**。所有系統必須使用新格式。

---

## 九、文件優先級

當發現主題格式不一致時，以下文件的優先級：

1. 🥇 **本文件**（`brains/knowledge/MQTT_TOPIC_STANDARD.md`）- 唯一真理
2. 🥈 `brains/knowledge/kiosk_bill_acceptor_interaction_flow.md` - 詳細流程（必須與本文件一致）
3. 🥉 `agents/fio.md`、`agents/coli.md` - Agent 定義（必須與本文件一致）
4. ❌ `pubdocs/02_protocols/PROTOCOL_KIOSK_BILL_ACCEPTOR.md` - 已廢棄

**發現不一致時的處理**：
1. 以本文件為準
2. 更新其他文件
3. 通知所有相關 Agent

---

## 十、變更管理

### 10.1 主題格式變更流程

**任何主題格式變更必須經過以下流程**：

1. **HQ 提案** - 說明變更原因、影響範圍
2. **影響評估** - 列出需要修改的系統（Firmware / Infra / Member / Owner）
3. **更新本文件** - 修改版本號、記錄變更歷史
4. **通知所有 Agent** - 透過 Chat Bridge 廣播
5. **同步更新**：
   - Firmware 代碼
   - Infra Listener 訂閱清單
   - Mosquitto ACL
   - 所有相關文件
6. **驗證** - 確認所有系統正常運作

### 10.2 變更歷史

| 版本 | 日期 | 變更內容 |
|------|------|---------|
| 2.0 | 2026-04-28 | 移除所有前綴（`v9/`、`waw/`、`up/`、`down/`），統一為 `kiosk/` 和 `device/` |
| 1.0 | 2026-04-14 | 初版（使用 `v9/kiosk/` 前綴） |

---

## 十一、檢查清單

在發任務給 Agent 前，HQ 必須確認：

- [ ] 主題格式符合本規範
- [ ] Payload 格式符合本規範
- [ ] QoS 和 Retain 設定正確
- [ ] ACL 權限已設定
- [ ] 所有相關 Agent 都知道此規範

---

## 十二、參考文件

- `brains/knowledge/kiosk_bill_acceptor_interaction_flow.md` - 紙鈔機完整互動流程
- `brains/knowledge/hardware_pulse_mapping.md` - 硬體脈衝映射
- `pubdocs/02_protocols/PROTOCOL_KIOSK_IDENTITY_V2.md` - Kiosk 識別規格（node_id）
- `.kiro/steering/identity.md` - HQ 角色定位

---

**制定者**: HQ  
**最後更新**: 2026-04-29  
**版本**: 2.0

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 修改 MQTT 主題前，必須先閱讀

- `../NAMING_AUTHORITY.md` - 識別碼命名規則（chip_id 用於 MQTT）
- `../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - Mosquitto 配置位置（infra 伺服器）

### 中關聯（建議讀）
> 了解 MQTT 在業務流程中的使用

- `../05_business_flows/kiosk_v0/kiosk_bill_acceptor_interaction_flow.md` - 紙鈔機 MQTT 互動流程
- `WEBSOCKET_CHANNEL_STANDARD.md` - Infra 將 MQTT 轉為 WebSocket
- `../04_deployment_operations/DEPLOYMENT_GUIDE.md` - Infra 部署步驟

### 弱關聯（參考）
> 提供額外背景

- `../05_business_flows/kiosk_v0/kiosk_identification_system.md` - chip_id 與 node_id 的區別

### 排除混淆
> 容易誤以為相關，但實際無關

- `QRCODE_FORMAT_STANDARD.md` - QR Code 使用 node_id，不使用 chip_id；韌體不處理 QR Code

