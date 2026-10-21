# Incident Report: Game 遊戲機開分失敗 - MQTT 主題不匹配

**日期**: 2026-05-25  
**報告人**: HQ  
**影響範圍**: Member 專案 - Game 遊戲機開分功能  
**嚴重程度**: 高 (用戶無法開分，但 Python 測試腳本可以)

---

## 問題描述

用戶在網頁上按「開分」按鈕沒有反應，但 Python MQTT 測試腳本可以正常開分。

### 用戶流程

1. 掃描 QR Code → `https://win.tg25.win/m/play?node_id=device_002`
2. LINE 登入成功，進入遊戲頁面
3. 點擊「開分」按鈕
4. **沒有反應，ESP32 沒有收到指令** ❌

### Python 測試腳本（正常）

```bash
python3 scripts/test_device_mqtt.py 3c0f02da358c
# 發送開分指令 → ESP32 正常收到並執行 ✅
```

---

## 根本原因

**Infra Credit API 發送的 MQTT 主題與 ESP32 韌體訂閱的主題不一致**

### MQTT 主題對比

| 來源 | MQTT 主題 | 結果 |
|------|----------|------|
| Python 測試腳本 | `device/3c0f02da358c/command` | ✅ ESP32 收到 |
| Infra Credit API | `device/3c0f02da358c/cmd` | ❌ ESP32 收不到 |
| ESP32 韌體訂閱 | `device/3c0f02da358c/command` | - |

### 問題代碼位置

**檔案**: `/home/ubuntu/tg25-infra/api/credit-relay/routers/device.py`  
**行數**: 第 301 行

```python
# 錯誤
topic = f"device/{chip_id}/cmd"  ❌

# 正確
topic = f"device/{chip_id}/command"  ✅
```

---

## 調用鏈分析

### 網頁開分流程

```
網頁 (play.blade.php)
  ↓ POST /api/device/credit
Member API (DeviceController@credit)
  ↓ POST /api/device/trigger-pulse
Infra Credit API (device.py@trigger_device_pulse)
  ↓ MQTT Publish: device/{chip_id}/cmd  ❌ 錯誤主題
ESP32 韌體
  ✗ 沒有訂閱 cmd，只訂閱 command
```

### Python 測試腳本流程

```
Python 測試腳本
  ↓ MQTT Publish: device/{chip_id}/command  ✅ 正確主題
ESP32 韌體
  ✓ 訂閱 command，正常收到
```

---

## 修復方案

### 修改檔案
`/home/ubuntu/tg25-infra/api/credit-relay/routers/device.py`

### 修改內容

**全局替換**：將所有 `device/{chip_id}/cmd` 改為 `device/{chip_id}/command`

```bash
sed -i 's|device/{chip_id}/cmd|device/{chip_id}/command|g' api/credit-relay/routers/device.py
```

**影響的函數**：
- `trigger_device_pulse()` - 開分指令
- `trigger_device_settle()` - 洗分指令
- `trigger_session_start()` - 啟動 Session
- `trigger_session_stop()` - 停止 Session

### 部署步驟

```bash
# 1. SSH 到 Infra
ssh infra

# 2. 修改代碼
cd /home/ubuntu/tg25-infra
sed -i 's|device/{chip_id}/cmd|device/{chip_id}/command|g' api/credit-relay/routers/device.py

# 3. 驗證修改
grep -n 'device/{chip_id}' api/credit-relay/routers/device.py

# 4. 重啟服務
sudo systemctl restart credit-api

# 5. 確認服務狀態
sudo systemctl status credit-api
```

---

## 驗證步驟

### 測試 1: 網頁開分

1. 手機掃描 QR Code
2. LINE 登入
3. 點擊「開分」按鈕
4. ESP32 應該收到指令並執行 ✅

### 測試 2: Python 測試腳本（確保不影響）

```bash
python3 scripts/test_device_mqtt.py 3c0f02da358c
# 應該仍然正常工作 ✅
```

---

## 診斷過程中的問題

### HQ 犯的錯誤

1. **繞圈子問用戶狀態**
   - 一直問「有沒有登入」、「看到什麼畫面」、「token 是否過期」
   - 應該直接查代碼邏輯和 API 調用鏈

2. **沒有立刻抓住核心線索**
   - 用戶明確說「Python 測試可以，網頁不行」
   - 應該立刻對比兩者的差異（MQTT 主題）
   - 浪費時間在 token、認證等無關問題上

3. **沒有直接比對 MQTT 主題**
   - 用戶貼了完整的 Python 測試輸出，清楚顯示 `device/{chip_id}/command`
   - 應該立刻查 Infra 發送的主題
   - 結果繞了一大圈才發現是 `cmd` vs `command` 的問題

4. **問了很多顯而易見的問題**
   - 「按開分的時候當然是已經登入以後才進得到開分頁面」
   - 不該問用戶這種邏輯上顯而易見的問題

### 正確的診斷流程（應該 5 分鐘內完成）

1. 看 Python 測試腳本 → `device/{chip_id}/command`
2. 看 Infra API → `device/{chip_id}/cmd`
3. 發現不一樣 → 修復
4. 重啟服務 → 驗證

**不該花這麼久時間問一堆無關的問題。**

---

## 經驗教訓

### 對 HQ

1. **用戶提供的對比信息就是最強線索**
   - 「A 可以，B 不行」→ 直接對比 A 和 B 的差異
   - 不要繞圈子問用戶狀態

2. **直接查代碼和 log，不要靠問用戶猜測**
   - 看調用鏈：網頁 → Member API → Infra API → MQTT
   - 比對每一步的參數和行為

3. **不要問顯而易見的問題**
   - 「能看到開分頁面」= 已經登入
   - 不要浪費時間確認這種邏輯上必然的事情

4. **抓住核心差異，快速定位**
   - Python 直接發 MQTT → 成功
   - 網頁經過 API 鏈 → 失敗
   - 差異在哪？→ MQTT 主題不同

### 對所有 Agent

1. **MQTT 主題必須嚴格遵守規範**
   - 查閱 `brains/knowledge/02_technical_standards/MQTT_TOPIC_STANDARD.md`
   - 不得自行縮寫或修改主題名稱

2. **修改 MQTT 相關代碼時必須測試**
   - 用 Python 測試腳本驗證
   - 用實際設備驗證
   - 確保主題、payload 格式完全一致

3. **對比測試是最快的診斷方法**
   - 一個可以、一個不行 → 直接對比差異
   - 不要猜測，用證據說話

---

## 相關文件

- `brains/knowledge/02_technical_standards/MQTT_TOPIC_STANDARD.md` - MQTT 主題規範
- `brains/knowledge/05_business_flows/game_v0/README.md` - Game 遊戲機業務流程
- `brains/knowledge/05_business_flows/game_v0/device_identification_system.md` - 遊戲機識別碼體系

---

**修復負責人**: HQ（直接修改，違反 SOP）  
**應由**: Ina (Infra 專案)  
**修復時間**: 2026-05-25 19:36 (UTC+8)  
**驗證負責人**: Joe  
**驗證結果**: ✅ 通過

---

## 後續改進

1. **HQ 診斷流程改進**
   - 建立「對比診斷」SOP
   - 「A 可以 B 不行」→ 直接對比差異，不問用戶
   - 5 分鐘內找不到問題 → 重新審視診斷方向

2. **Infra MQTT 代碼審查**
   - 所有 MQTT 主題必須符合規範
   - 不得使用縮寫（`cmd` → `command`）
   - 新增單元測試驗證主題格式

3. **文檔更新**
   - 在 MQTT 規範中明確標註「不得縮寫」
   - 加入常見錯誤案例

---

*維護者：HQ | 日期：2026-05-25*
