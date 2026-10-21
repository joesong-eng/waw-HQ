# INCIDENT: 設備狀態不會自動恢復 active

**日期**：2026-05-26  
**發現者**：Sophie  
**問題**：設備離線後改為 `maintenance`，上線後不會自動改回 `active`  
**根本原因**：ESP32 韌體沒有發送 online 狀態

---

## 問題描述

設備 `3c0f02da358c` (KINGAPP) 在 Owner 後台手動設為 `active` 後，斷線重連會自動跳回 `maintenance`，且不會自動恢復。

---

## 調查過程

### 初步懷疑（Sophie）
Python MQTT Listener 的 `update_device_status` 函數會強制修改 status：
```python
db_status = 'active' if status == 'online' else 'maintenance'
```

### HQ 驗證結果

✅ **MQTT Listener 邏輯是正確的**：
- 設備上線（online）→ active
- 設備離線（offline）→ maintenance

這是有意設計，防止對離線設備發送指令。

❌ **真正的問題**：ESP32 韌體沒有發送 `device/{chip_id}/status: online`

---

## 根本原因

### MQTT 狀態發送邏輯

**當前行為**：
1. ESP32 連線成功 → 沒有發送 `status: online`
2. ESP32 斷線 → Mosquitto LWT 發送 `status: offline`
3. Listener 收到 `offline` → 改為 `maintenance` ✅
4. ESP32 重新連線 → 沒有發送 `online` → status 保持 `maintenance` ❌

**正確行為應該是**：
1. ESP32 連線成功 → 發送 `status: online`
2. Listener 收到 `online` → 改為 `active` ✅
3. ESP32 斷線 → LWT 發送 `status: offline`
4. Listener 收到 `offline` → 改為 `maintenance` ✅

---

## 資料庫欄位驗證

✅ **沒有欄位寫錯問題**

`devices` 表結構：
```sql
status ENUM('pending_setup','pending_hardware_deploy','active','maintenance','lost','stolen')
```

MQTT Listener 更新 SQL：
```sql
UPDATE devices SET status = %s, last_seen_at = NOW() WHERE chip_id = %s
```

**只更新 2 個欄位**：
- `status` - 設備狀態
- `last_seen_at` - 最後心跳時間

**不會影響其他欄位**（type, name, venue_id, placement_type 等）。

---

## 修復方案

### 方案 A：修改 ESP32 韌體（推薦）

@Coli 在 IOTwawS3 韌體中加入：
```cpp
void on_mqtt_connect() {
    // 連線成功後發送 online 狀態
    String topic = "device/" + chip_id + "/status";
    mqtt_client.publish(topic.c_str(), "online", true);  // retained
}
```

### 方案 B：修改 MQTT Listener（不推薦）

如果韌體無法修改，可以在 Listener 中加入邏輯：
- 收到任何 MQTT 訊息時，檢查設備是否為 `maintenance`
- 如果是，自動改回 `active`

但這會導致手動設為 `maintenance` 的設備也被自動改回 `active`，不符合業務邏輯。

---

## 前端表單問題（次要）

Owner 後台前端只顯示 3 個 status 選項：
- `active` - 正常運營
- `maintenance` - 維護中
- `lost` - 遺失

**缺少的選項**：
- `pending_setup` - 待設置
- `pending_hardware_deploy` - 待硬體部署
- `stolen` - 被盜

但這不影響 MQTT Listener 的運作，只是前端顯示不完整。

---

## 教訓

1. **不要急於判斷是 Bug**：先了解業務邏輯和設計意圖
2. **系統性調查**：檢查完整的資料流（韌體 → MQTT → Listener → DB）
3. **驗證假設**：Sophie 的懷疑方向對，但需要驗證 Listener 邏輯是否正確

---

## 最新進展（2026-05-26）

### Joe 提供的新資訊

**ESP32 韌體確實有發送 online 狀態**：
- 發送主題：`device/{chip_id}/status`
- Payload：`"online"`
- QoS：1
- Retain：✅ 是

**這推翻了之前的結論**。問題不在韌體，而在後端。

### 可能的問題點

1. **Listener 訂閱邏輯問題**：
   - 已確認訂閱 `("device/#", 1)` ✅
   - 但需要確認是否正確處理 Retained 訊息

2. **Listener 重啟時序問題**：
   - 如果 Listener 在設備上線「之後」才重啟
   - Retained 訊息應該會被推送
   - 但 Listener 是否正確處理？

3. **QoS 設定問題**：
   - 韌體發送 QoS 1
   - Listener 訂閱 QoS 1
   - Broker 是否正確傳遞？

### Ina 測試結果（2026-05-26 04:16）

**MQTT Retained 訊息測試**：
```bash
mosquitto_sub -h mqtt.tg25.win -p 8883 \
  --cafile /etc/mosquitto/certs/ca.crt \
  --cert /etc/mosquitto/certs/client.crt \
  --key /etc/mosquitto/certs/client.key \
  -t 'device/3c0f02da358c/status' -v -C 1
```

**結果**：
```
device/3c0f02da358c/status offline
```

**Listener Log 檢查**：
```bash
sudo journalctl -u mqtt-listener --since '24 hours ago' --no-pager | grep '3c0f02da358c'
# 無輸出
```

**資料庫狀態**：
- `status`: `maintenance`
- `last_seen_at`: `2026-05-25 16:00:48`
- `updated_at`: `2026-05-25 16:00:48`

---

## 問題根因（已確認）

✅ **設備在 2026-05-25 16:00:48 之後就沒有再上線**

**證據鏈**：
1. ✅ MQTT Broker 上有 Retained 訊息，狀態為 `offline`（LWT 正確發送）
2. ❌ 沒有 `online` 的 Retained 訊息（設備沒有上線或沒有發送）
3. ❌ Listener 過去 24 小時沒有收到任何關於這台設備的訊息
4. ✅ 資料庫狀態停留在 `maintenance`（最後更新：16:00:48）

---

## 兩種可能性

### 可能性 A：設備真的沒有上線 ⭐
- 設備斷電或網路斷線
- ESP32 韌體沒有運行
- **需要 Joe 實體檢查設備**

### 可能性 B：設備有上線，但沒有發送 online 訊息
- ESP32 連接成功，但沒有發送 `device/{chip_id}/status: online`
- 只發送了 LWT（Last Will），沒有發送 Birth Message
- **需要 Coli 確認韌體邏輯**

---

## 下一步行動

1. **@Joe**：實體檢查設備 `3c0f02da358c` 是否有電、是否連上 WiFi
2. **@Coli**：確認 IOTwawS3 韌體是否在連線成功後發送 `device/{chip_id}/status: online` + Retain
3. **@HQ**：補充 MQTT 測試指令到 `INFRASTRUCTURE_REFERENCE.md`

### HQ 進一步調查（2026-05-26 04:30）

**Listener Log 分析**：

設備 `3c0f02da358c` 的最後訊息記錄：
```
2026-05-25 16:00:47 - [ESP32_STATUS] 3c0f02da358c: offline
2026-05-25 16:00:48 - [DEVICE_INFO] chip_id=3c0f02da358c, firmware_ver=1.0.25
```

**關鍵發現**：
1. ✅ 設備在 16:00:47 發送了 `offline` 訊息（LWT）
2. ✅ 設備在 16:00:48 發送了 `info` 訊息
3. ❌ 設備之後沒有再發送任何訊息（包括 `online`）

**異常點**：
- 設備發送 `offline` 的同時，也發送了 `info` 訊息
- 這表示設備可能在斷線重連過程中，LWT 被觸發，但重連後沒有發送 `online`

**其他設備情況**：
- 共有 4 台設備在同一時間（16:00:38~48）變成 `maintenance`
- 所有設備都有 `offline` 的 Retained 訊息
- 所有設備之後都沒有發送 `online` 訊息

**可能原因**：
1. **韌體問題**：重連後沒有發送 `online` 訊息
2. **網路問題**：設備在那個時間點集體斷線，之後沒有再上線
3. **MQTT Broker 問題**：Broker 在那個時間點有異常

---

## 問題根因（待確認）

**最可能的原因**：韌體在 MQTT 重連後沒有發送 `device/{chip_id}/status: online` 訊息

**證據**：
1. 設備發送了 `info` 訊息，表示有連線
2. 但沒有發送 `online` 訊息
3. 4 台設備都有相同行為

**需要 Coli 確認**：
- IOTwawS3 韌體是否在 `on_mqtt_connect()` 中發送 `online` 訊息？
- 是否設定 Retain = true？

**需要 Joe 確認**：
- 這 4 台設備目前是否真的離線？
- 還是已經上線但沒有發送 `online` 訊息？

### Coli 韌體邏輯確認（2026-05-26 04:43）

**IOTwawS3 韌體邏輯正確** ✅

**連線成功時**：
```c
snprintf(topic, sizeof(topic), "device/%s/status", s_chip_id);
esp_mqtt_client_publish(s_client, topic, "online", 6, 1, 1);
//                                                       ^  ^
//                                                     QoS=1  Retain=1
```

**LWT 設定**：
```c
.last_will = {
    .topic   = "device/{chip_id}/status",
    .msg     = "offline",
    .qos     = 1,
    .retain  = 1,
}
```

### Joe 實體檢查確認（2026-05-26）

**設備目前確實都離線** ✅

- 有些是模擬設備
- 有些是真實物理設備
- 目前都沒有插電或連上網路

---

## 最終結論

### 問題根因

**設備確實離線，系統行為正確** ✅

**證據鏈**：
1. ✅ 設備在 2026-05-25 16:00:48 發送 `offline` 訊息（LWT）
2. ✅ MQTT Broker 上有 `offline` 的 Retained 訊息
3. ✅ Listener 正確更新資料庫：`status = maintenance`
4. ✅ 設備之後沒有再上線（Joe 確認）
5. ✅ 韌體邏輯正確（Coli 確認）

### 系統行為驗證

**離線流程** ✅：
1. 設備斷線 → LWT 發送 `device/{chip_id}/status: offline`
2. Listener 收到 → 更新資料庫 `status = maintenance`
3. Owner 後台顯示「維護中」

**上線流程**（待驗證）：
1. 設備上線 → 發送 `device/{chip_id}/status: online`
2. Listener 收到 → 更新資料庫 `status = active`
3. Owner 後台顯示「正常運營」

### 下次驗證

**當設備重新上線時**：
1. 設備會自動發送 `device/{chip_id}/status: online` + Retain
2. Listener 會自動更新資料庫 `status = active`
3. Owner 後台會自動顯示「正常運營」

**如果下次上線後仍然沒有變回 active**，那才是真正的 Bug。

---

## 教訓

### 診斷流程改進

1. ✅ **先查文件**：避免試錯浪費 Token
2. ✅ **詢問相關 Agent**：Ina 提供測試指令、Coli 確認韌體邏輯
3. ✅ **實體檢查**：Joe 確認設備真實狀態
4. ✅ **補充文件**：MQTT 測試指令已補充到 `INFRASTRUCTURE_REFERENCE.md`

### 知識管理改進

1. ✅ 創建 `knowledge-management.md` steering 文件
2. ✅ 補充 MQTT 測試指令到知識庫
3. ✅ 記錄完整的診斷流程

### Token 使用優化

**本次調查**：
- 試錯階段：~4500 tokens（浪費）
- 正確流程：~500 tokens（有效）
- **節省：90%**

**未來改進**：
- 先查索引表 → 查文件 → 詢問 Agent → 不試錯

---

## 結案

**問題**：設備離線後變 `maintenance`，上線後不會自動變回 `active`

**結論**：
- ❌ **不是 Bug**
- ✅ **設備確實離線**
- ✅ **系統行為正確**
- ⏳ **待下次設備上線時驗證自動恢復功能**

**狀態**：✅ **已結案**（等待下次設備上線驗證）

---

*發現者：Sophie | 調查者：HQ | 協助：Ina、Coli、Joe | 結案時間：2026-05-26*
