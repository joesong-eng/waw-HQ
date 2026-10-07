# 🏧 Kiosk 紙鈔機完整互動流程分析

> **版本**: 1.0.0  
> **日期**: 2026-04-27  
> **範圍**: ESP32-S3 ↔ ICT 104U 紙鈔機 ↔ MQTT 雲端  
> **狀態**: 權威規範

> ⚠️ **MQTT 主題規範請以 `brains/knowledge/MQTT_TOPIC_STANDARD.md` 為唯一真理。本文件第 8 節的主題列表必須與該文件保持一致。**

## 📋 目錄
1. [系統啟動流程](#1-系統啟動流程)
2. [待機狀態維護](#2-待機狀態維護)
3. [收鈔完整流程](#3-收鈔完整流程)
4. [異常處理機制](#4-異常處理機制)
5. [狀態機轉換圖](#5-狀態機轉換圖)

---

## 1. 系統啟動流程

### 1.1 開機初始化序列

| 步驟 | 時間 | ESP32 動作 | 紙鈔機狀態 | MQTT 動作 | 說明 |
|------|------|-----------|-----------|----------|------|
| 1 | T+0ms | `app_main()` 啟動 | 上電中 | - | 系統入口 |
| 2 | T+50ms | NVS 初始化 | 上電中 | - | 載入持久化數據 |
| 3 | T+100ms | GPIO 初始化 | 上電中 | - | 配置所有 I/O 腳位 |
| 4 | T+150ms | WiFi STA 啟動 | 上電中 | - | 連接 WiFi |
| 5 | T+200ms | 收到 `0x80` (Power Up 1) | 啟動中 | - | 紙鈔機第一次握手 |
| 6 | T+250ms | 收到 `0x8F` (Power Up 2) | 等待回應 | - | 紙鈔機第二次握手 |
| 7 | T+300ms | 發送 `0x02` (ACK) | 握手完成 | - | 確認握手 |
| 8 | T+500ms | **發送 `0x5E` (Disable)** | **🔒 禁用** | - | **預設禁止模式** |
| 9 | T+800ms | 設定狀態 `BA_STATE_DISABLED` | 🔴 紅燈 | - | 拒絕收鈔 |
| 10 | T+2s | WiFi 取得 IP | 🔴 紅燈 | - | 網路就緒 |
| 11 | T+3s | MQTT 連線成功 | 🔴 紅燈 | 連線 | TLS 握手完成 |
| 12 | T+3.5s | 訂閱 `kiosk/{chip_id}/cmd` | 🔴 紅燈 | 訂閱 QoS 2 | 接收雲端指令 |
| 13 | T+4s | 發布 `device/{chip_id}/status = "online"` | 🔴 紅燈 | 發布 Retain | 上線通知 |
| 14 | T+4.5s | 發布 `device/{chip_id}/info` | 🔴 紅燈 | 發布 Retain | 設備資訊 |
| 15 | T+5s | 啟動 Poll 定時器 (每 3 秒) | 🔴 紅燈 | - | 定期查詢狀態 |

### 1.2 開機後的預設狀態

```
┌─────────────────────────────────────┐
│  ESP32 狀態: BA_STATE_DISABLED      │
│  紙鈔機狀態: 🔴 紅燈 (Inhibited)     │
│  MQTT 狀態: ✅ 已連線                │
│  收鈔功能: ❌ 禁用 (Fail-Safe)       │
└─────────────────────────────────────┘
```

**設計理念**: 預設禁止模式 (Fail-Safe)，防止網路未就緒時誤收鈔票。

---

## 2. 待機狀態維護

### 2.1 啟用收鈔功能

| 步驟 | 觸發條件 | ESP32 動作 | 紙鈔機反應 | MQTT 訊息 | 時間 |
|------|---------|-----------|-----------|----------|------|
| 1 | 雲端下發指令 | - | - | 收到 `{"action":"enable"}` | T+0ms |
| 2 | 解析 JSON | `command_executor` 處理 | - | - | T+10ms |
| 3 | 呼叫 `bill_acceptor_enable()` | 發送 `0x3E` (Enable) | - | - | T+20ms |
| 4 | 等待確認 | - | 收到 `0x3E` (Enabled) | - | T+100ms |
| 5 | 更新狀態 | `BA_STATE_IDLE` | 🟢 綠燈亮起 | - | T+150ms |
| 6 | 日誌記錄 | `ESP_LOGI("紙鈔口已解鎖")` | 允許投幣 | - | T+200ms |

### 2.2 定期 Poll 機制

| 時間間隔 | ESP32 動作 | 紙鈔機回應 | 目的 |
|---------|-----------|-----------|------|
| 每 3 秒 | 發送 `0x0C` (Poll) | `0x2F` (Status OK) | 確認連線正常 |
| 每 3 秒 | 發送 `0x0C` (Poll) | `0x3E` (Enabled) | 確認啟用狀態 |
| 每 3 秒 | 發送 `0x0C` (Poll) | `0x5E` (Inhibited) | 確認禁用狀態 |

### 2.3 心跳上報

| 時間間隔 | MQTT Topic | Payload 內容 | QoS | 目的 |
|---------|-----------|-------------|-----|------|
| 每 25 秒 | `kiosk/{id}/status` | `{"ba_state":"IDLE","ba_error":"NONE","lifetime_total":1258700}` | 1 | 狀態監控（`BA_STATUS_INTERVAL_MS=25000`，小於 MQTT Keepalive 30s） |
| 每 5 分鐘 | `device/{id}/diagnostic` | `{"uptime":3600,"free_heap":180000,"wifi":{"rssi":-65}}` | 1 | 系統診斷 |

---

## 3. 收鈔完整流程

### 3.1 Escrow 流程詳細步驟

| 步驟 | 時間 | 觸發事件 | ESP32 動作 | 紙鈔機狀態 | RS232 訊號 | MQTT 訊息 | 說明 |
|------|------|---------|-----------|-----------|-----------|----------|------|
| **階段 1: 偵測** |
| 1 | T+0ms | 玩家投入 100 元 | - | 驗鈔中 | - | - | 紙鈔進入驗鈔通道 |
| 2 | T+500ms | 驗鈔完成 | 收到 `0x81` (Bill Validated) | 驗鈔通過 | RX: `0x81` | - | 確認為真鈔 |
| 3 | T+600ms | 面額識別 | 收到 `0x40` (Type 1) | Escrow 暫存 | RX: `0x40` | - | 識別為 100 元 |
| 4 | T+700ms | 更新狀態 | `BA_STATE_ESCROW` | ⏸️ 紙鈔懸停 | - | - | 進入暫存狀態 |
| 5 | T+800ms | 記錄面額 | `s_escrow_amount = 100` | ⏸️ 等待指令 | - | - | 暫存金額 |
| **階段 2: 雲端通報** |
| 6 | T+900ms | 發布 Escrow 事件 | `mqtt_publish_escrow_event(100)` | ⏸️ 等待指令 | - | 發布到 `kiosk/{id}/event` | QoS 2 |
| 7 | T+1000ms | 發布舊格式 (相容) | `mqtt_publish_bill_detected()` | ⏸️ 等待指令 | - | 發布到 `kiosk/{id}/bill/detected` | QoS 1 |
| 8 | T+1s~6s | 等待雲端裁決 | 定期發送 `0x18` (Hold) | ⏸️ 延長等待 | TX: `0x18` (每秒) | - | 防止自動退鈔 |

**Escrow 事件 Payload (新格式)**:
```json
{
  "event_type": "escrow",
  "amount": 100,
  "timestamp": 1713253800
}
```

**Bill Detected Payload (舊格式)**:
```json
{
  "kiosk_id": "a0b1c2d3e4f5",
  "denomination": 100,
  "lifetime_total": 1258600,
  "current_session_id": "session_abc",
  "timestamp": 1712000000
}
```

### 3.2 雲端裁決 - 收鈔路徑

| 步驟 | 時間 | 觸發事件 | ESP32 動作 | 紙鈔機動作 | RS232 訊號 | MQTT 訊息 | 說明 |
|------|------|---------|-----------|-----------|-----------|----------|------|
| **階段 3A: 收鈔 (Stack)** |
| 9A | T+2s | 雲端下發收鈔指令 | - | ⏸️ 等待指令 | - | 收到 `{"action":"stack"}` | 後端確認收鈔 |
| 10A | T+2.1s | 解析指令 | `command_executor` 處理 | ⏸️ 等待指令 | - | - | 識別為 stack |
| 11A | T+2.2s | 呼叫收鈔函數 | `bill_acceptor_accept()` | ⏸️ 等待指令 | - | - | 執行收鈔邏輯 |
| 12A | T+2.3s | 發送收鈔指令 | 發送 `0x02` (Accept) | 開始吞鈔 | TX: `0x02` | - | 物理收鈔開始 |
| 13A | T+3s | 紙鈔落入錢箱 | 收到 `0x10` (Stacking) | 💰 入箱中 | RX: `0x10` | - | 物理入箱確認 |
| 14A | T+3.5s | 更新計數器 | `lifetime_total += 100` | ✅ 完成 | - | - | NVS 持久化 |
| 15A | T+3.6s | 更新計數器 | `lifetime_count += 1` | ✅ 完成 | - | - | 張數計數 |
| 16A | T+3.7s | 發布 Stacked 事件 | `mqtt_publish_stacked_event(100, "success")` | ✅ 完成 | - | 發布到 `kiosk/{id}/event` | QoS 2 |
| 17A | T+3.8s | 發布舊格式 (相容) | `mqtt_publish_bill_confirmed()` | ✅ 完成 | - | 發布到 `kiosk/{id}/bill/confirmed` | QoS 2 |
| 18A | T+4s | 恢復待機 | `BA_STATE_IDLE` | 🟢 綠燈 | - | - | 準備下一筆 |

**Stacked 事件 Payload (新格式)**:
```json
{
  "event_type": "stacked",
  "amount": 100,
  "status": "success",
  "timestamp": 1713253805
}
```

**Bill Confirmed Payload (舊格式)**:
```json
{
  "kiosk_id": "a0b1c2d3e4f5",
  "denomination": 100,
  "lifetime_total": 1258700,
  "lifetime_count": 3551,
  "status": "stacked",
  "timestamp": 1712000005
}
```

### 3.3 雲端裁決 - 退鈔路徑

| 步驟 | 時間 | 觸發事件 | ESP32 動作 | 紙鈔機動作 | RS232 訊號 | MQTT 訊息 | 說明 |
|------|------|---------|-----------|-----------|-----------|----------|------|
| **階段 3B: 退鈔 (Reject)** |
| 9B | T+2s | 雲端下發退鈔指令 | - | ⏸️ 等待指令 | - | 收到 `{"action":"reject"}` | 後端拒絕收鈔 |
| 10B | T+2.1s | 解析指令 | `command_executor` 處理 | ⏸️ 等待指令 | - | - | 識別為 reject |
| 11B | T+2.2s | 呼叫退鈔函數 | `bill_acceptor_reject()` | ⏸️ 等待指令 | - | - | 執行退鈔邏輯 |
| 12B | T+2.3s | 發送退鈔指令 | 發送 `0x0F` (Reject) | 開始吐鈔 | TX: `0x0F` | - | 物理退鈔開始 |
| 13B | T+3s | 紙鈔吐還玩家 | 收到 `0x11` (Returning) | ↩️ 退鈔中 | RX: `0x11` | - | 物理退鈔確認 |
| 14B | T+3.5s | 發布 Rejected 事件 | `mqtt_publish_stacked_event(100, "rejected")` | ✅ 完成 | - | 發布到 `kiosk/{id}/event` | QoS 2 |
| 15B | T+4s | 恢復待機 | `BA_STATE_IDLE` | 🟢 綠燈 | - | - | 準備下一筆 |

### 3.4 超時自動退鈔 (Fail-Safe)

| 步驟 | 時間 | 觸發條件 | ESP32 動作 | 紙鈔機動作 | RS232 訊號 | MQTT 訊息 | 說明 |
|------|------|---------|-----------|-----------|-----------|----------|------|
| 1 | T+6s | 5 秒內未收到指令 | 檢測超時 | ⏸️ 等待指令 | - | - | Fail-Safe 觸發 |
| 2 | T+6.1s | 自動退鈔 | `bill_acceptor_reject()` | ⏸️ 等待指令 | - | - | 保護玩家權益 |
| 3 | T+6.2s | 發送退鈔指令 | 發送 `0x0F` (Reject) | 開始吐鈔 | TX: `0x0F` | - | 物理退鈔 |
| 4 | T+7s | 紙鈔吐還 | 收到 `0x11` (Returning) | ↩️ 退鈔完成 | RX: `0x11` | - | 防止吃錢 |
| 5 | T+7.5s | 發布超時事件 | `mqtt_publish_timeout_event()` | ✅ 完成 | - | 發布到 `kiosk/{id}/event` | 記錄異常 |
| 6 | T+8s | 恢復待機 | `BA_STATE_IDLE` | 🟢 綠燈 | - | - | 系統恢復 |

---

## 4. 異常處理機制

### 4.1 MQTT 斷線處理

| 階段 | 檢測條件 | ESP32 動作 | 紙鈔機動作 | 說明 |
|------|---------|-----------|-----------|------|
| 1 | MQTT 連線中斷 | 觸發 `EVT_MQTT_DISCONNECTED` | 維持當前狀態 | 事件通知 |
| 2 | 立即反應 | 發送 `0x5E` (Disable) | 🔴 紅燈 | **立即禁用收鈔** |
| 3 | 狀態更新 | `BA_STATE_DISABLED` | 拒絕收鈔 | 防止吃錢 |
| 4 | 如果有 Escrow | 自動發送 `0x0F` (Reject) | ↩️ 退鈔 | 保護玩家 |
| 5 | 重連嘗試 | WiFi 重連機制啟動 | 🔴 紅燈 | 每 3 秒重試 |
| 6 | 重連成功 | MQTT 重新連線 | 🔴 紅燈 | 等待 enable 指令 |

### 4.2 紙鈔機故障處理

| 錯誤代碼 | 名稱 | ESP32 動作 | MQTT 上報 | 處理建議 |
|---------|------|-----------|----------|---------|
| `0x29` | Bill Reject | 記錄日誌 | `{"ba_error":"REJECT"}` | 正常拒收 |
| `0x22` | Bill Jam | 發送 `0x5E` (Disable) | `{"ba_error":"JAM"}` | 卡鈔，需手動排除 |
| `0x25` | Sensor Error | 發送 `0x5E` (Disable) | `{"ba_error":"SENSOR"}` | 感應器異常，需清潔 |
| `0x2F` | Status OK | 清除錯誤 | `{"ba_error":"NONE"}` | 恢復正常 |

### 4.3 WiFi 斷線處理

| 階段 | 重試次數 | 間隔時間 | ESP32 動作 | 紙鈔機狀態 |
|------|---------|---------|-----------|-----------|
| 1 | 1~5 次 | 3 秒 | 快速重連 | 🔴 紅燈 (已禁用) |
| 2 | 5 次後 | 30 秒 | 慢速重連 | 🔴 紅燈 (已禁用) |
| 3 | 連續失敗 ≥5 次 | - | 啟動子機同步模式 | 🔴 紅燈 (已禁用) |
| 4 | 重連成功 | - | MQTT 重新連線 | 等待 enable 指令 |

---

## 5. 狀態機轉換圖

### 5.1 ESP32 狀態機

```
                    ┌─────────────┐
                    │   INIT      │ 開機初始化
                    └──────┬──────┘
                           │
                           ▼
                    ┌─────────────┐
              ┌────▶│  DISABLED   │◀────┐ 預設禁止模式
              │     └──────┬──────┘     │
              │            │ enable     │ disable / 斷線
              │            ▼            │
              │     ┌─────────────┐     │
              │     │    IDLE     │─────┘ 待機 (綠燈)
              │     └──────┬──────┘
              │            │ 偵測到鈔票
              │            ▼
              │     ┌─────────────┐
              │     │   ESCROW    │ 暫存等待
              │     └──────┬──────┘
              │            │
              │      ┌─────┴─────┐
              │      │           │
              │      ▼           ▼
              │  ┌────────┐  ┌────────┐
              │  │ STACK  │  │ REJECT │
              │  └───┬────┘  └───┬────┘
              │      │           │
              │      └─────┬─────┘
              │            │
              └────────────┘
```

### 5.2 紙鈔機狀態

```
┌──────────┐  Power Up   ┌──────────┐
│ POWER_UP │────────────▶│ DISABLED │ 🔴 紅燈
└──────────┘             └─────┬────┘
                               │ Enable
                               ▼
                         ┌──────────┐
                    ┌───▶│   IDLE   │ 🟢 綠燈
                    │    └─────┬────┘
                    │          │ Bill Validated
                    │          ▼
                    │    ┌──────────┐
                    │    │  ESCROW  │ ⏸️ 暫存
                    │    └─────┬────┘
                    │          │
                    │    ┌─────┴─────┐
                    │    │           │
                    │    ▼           ▼
                    │ ┌────────┐  ┌────────┐
                    │ │STACKING│  │RETURNING│
                    │ └───┬────┘  └───┬────┘
                    │     │           │
                    └─────┴───────────┘
```

---

## 6. 關鍵時序要求

| 項目 | 時間要求 | 說明 |
|------|---------|------|
| 雲端指令響應 | **≤ 5 秒** | 超時自動退鈔 (Fail-Safe) |
| Hold 指令間隔 | 每 1 秒 | 延長 Escrow 等待時間 |
| Poll 查詢間隔 | 每 3 秒 | 維持 RS232 連線 |
| 心跳上報間隔 | 每 **25 秒** | MQTT 狀態監控（`BA_STATUS_INTERVAL_MS=25000`，小於 Keepalive 30s） |
| 診斷上報間隔 | 每 5 分鐘 | 系統健康檢查 |
| MQTT Keepalive | 30 秒 | 斷線檢測 |
| LWT 觸發時間 | 30~60 秒 | 斷線後自動發布 offline |

---

## 7. 金流安全機制

### 7.1 入帳唯一依據

**規則**: 只有收到 `bill/confirmed` 且 `status = "stacked"` 才可入帳

| 事件 | 是否入帳 | 原因 |
|------|---------|------|
| `bill/detected` | ❌ 否 | 僅為偵測通知，尚未確認 |
| `bill/confirmed` + `status="stacked"` | ✅ 是 | 物理入箱確認 |
| `bill/confirmed` + `status="rejected"` | ❌ 否 | 已退鈔給玩家 |

### 7.2 Lifetime Total 自癒邏輯

**原理**: 使用累計總額的差值計算，防止漏包

```python
# 後端計算邏輯
current_total = 1258700  # 本次上報
previous_total = 1258600  # 上次記錄
gap = current_total - previous_total  # 100

if gap > 0:
    # 自動補齊遺失的金額
    user.token_balance += gap
```

### 7.3 NVS 持久化

**保護機制**: 所有計數器持久化於 NVS，防止斷電遺失

| NVS Key | 說明 | 更新時機 |
|---------|------|---------|
| `life_total` | 累計總額 (TWD) | 每次 Stacked |
| `life_count` | 累計張數 | 每次 Stacked |
| `credit_in` | 入金計數 | 每次脈衝 |
| `credit_out` | 出金計數 | 每次脈衝 |

---

## 8. MQTT 主題總覽

> **版本：2.0** | 更新：2026-04-28 | 統一簡化主題命名

### 8.1 上行主題 (ESP32 → 雲端)

| Topic | QoS | Retain | 觸發時機 | Payload 範例 |
|-------|-----|--------|---------|-------------|
| `kiosk/{id}/event` | 2 | ❌ | Escrow / Stacked / Rejected | `{"event_type":"escrow","amount":100}` |
| `kiosk/{id}/status` | 1 | ✅ | 連線後立即 + 每 **25 秒**心跳 | `{"ba_state":"IDLE","ba_error":"NONE","lifetime_total":1258700}` |
| `device/{id}/status` | 1 | ✅ | 上線/下線 | `"online"` / `"offline"` |
| `device/{id}/info` | 1 | ✅ | 上線時 | `{"chip_id":"aabbcc","firmware_ver":"0.1.0"}` |
| `device/{id}/diagnostic` | 1 | ❌ | 每 5 分鐘 | `{"uptime":3600,"free_heap":180000}` |

### 8.2 下行主題 (雲端 → ESP32)

| Topic | QoS | 指令範例 | 說明 |
|-------|-----|---------|------|
| `kiosk/{id}/cmd` | 2 | `{"action":"enable"}` | 啟用收鈔 |
| `kiosk/{id}/cmd` | 2 | `{"action":"disable"}` | 禁用收鈔 |
| `kiosk/{id}/cmd` | 2 | `{"action":"stack"}` | 確認收鈔 |
| `kiosk/{id}/cmd` | 2 | `{"action":"reject"}` | 拒絕收鈔 |
| `device/{id}/command` | 1 | `{"action":"ota_update"}` | OTA 更新 |
| `device/{id}/command` | 1 | `{"action":"reboot"}` | 重啟設備 |

### 8.3 設計原則

1. **主題分離**：不同類型訊息使用不同主題，便於精準訂閱
2. **Retain 策略**：狀態類訊息 Retain，事件類訊息不 Retain
3. **QoS 分級**：關鍵金流事件用 QoS 2，狀態心跳用 QoS 1
4. **命名簡潔**：`kiosk/` 專屬兌幣卡，`device/` 通用所有 ESP32

---

## 9. 參考文檔

- **硬體協議**: `pubdocs/esp-kiosk/14_ict_104u_protocol_details.md`
- **MQTT 協議**: `pubdocs/esp-kiosk/03_mqtt_protocol.md`
- **系統架構**: `pubdocs/esp-kiosk/02_architecture.md`
- **硬體約束**: `pubdocs/esp-kiosk/04_hardware_constraints.md`
- **實作報告**: `pubdocs/esp-kiosk/MISSION_01_IMPLEMENTATION.md`
- **產品概述**: `pubdocs/esp-kiosk/01_product_overview.md`

---

**版權聲明**: 本文件為 WAW V9 系統內部技術規範，未經授權不得外傳。

---

## 🔗 文件神經連結

### 強關聯（必讀）
> 修改韌體或 MQTT 通訊代碼前，必須先閱讀以下文件

- `../../02_technical_standards/MQTT_TOPIC_STANDARD.md` - MQTT 主題規範，本文件第 8 節必須與該文件保持一致
- `kiosk_identification_system.md` - 識別碼體系，理解 chip_id 在 MQTT 主題中的使用
- `kiosk_member_exchange_flow.md` - 會員兌幣流程，理解雲端如何處理 escrow/stack/reject

### 中關聯（建議讀）
> 了解完整系統架構，建議閱讀

- `../../04_deployment_operations/INFRASTRUCTURE_REFERENCE.md` - 基礎設施參考，理解 Infra MQTT Listener 的部署
- `../../01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md` - Agent 職責邊界，了解 Firmware (Fio) 的職責範圍

### 弱關聯（參考）
> 可選閱讀，提供額外背景

- `kiosk_three_screen_ux_flow.md` - 三螢幕 UX 流程，理解整體用戶體驗
- `kiosk_engineering_dashboard_design.md` - 工程測試頁設計，測試韌體功能

### 排除混淆
> 容易混淆但實際無關的文件

- `../game_v0/game_v0_flow.md` - 遊戲機流程，使用不同的韌體（IOTwawS3）和 MQTT 主題（`device/+/`）
- `../../02_technical_standards/WEBSOCKET_CHANNEL_STANDARD.md` - WebSocket 頻道規範，韌體不使用 WebSocket（只用 MQTT）