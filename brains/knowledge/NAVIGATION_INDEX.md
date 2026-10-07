# Knowledge Base 精準導航索引

> **用途**：AI 快速定位到具體的規範章節，不需要閱讀整份文件  
> **原則**：從樹幹到樹枝到樹葉，精準到「檔案 → 章節 → 列表項」  
> **最後更新**：2026-05-24

---

## 🎯 使用方式

### 情境 A：我要修改 MQTT 主題

```
查詢：「MQTT」
  ↓
定位：02_technical_standards/MQTT_TOPIC_STANDARD.md
  ↓
  ├─ 要改兌幣卡上行主題 → §二、兌幣卡主題 → §2.1 上行主題
  ├─ 要改兌幣卡下行指令 → §二、兌幣卡主題 → §2.2 下行主題
  ├─ 要改遊戲機主題 → §三、通訊卡主題
  └─ 要改 Payload 格式 → §四、Payload 格式規範
```

### 情境 B：我要修改 QR Code

```
查詢：「QR Code」
  ↓
定位：02_technical_standards/QRCODE_FORMAT_STANDARD.md
  ↓
  ├─ 要改 iHub 生成邏輯 → §四、生成與讀取規範 → §4.1 兌幣機 QR Code → 生成方：iHub
  ├─ 要改 Alliance 列印 → §四、生成與讀取規範 → §4.2 遊戲機 QR Code → 生成方：Alliance
  ├─ 要改 Member 掃碼 → §四、生成與讀取規範 → §4.1/4.2 → 讀取方：Member
  └─ 要確認格式 → §一、格式規範
```

### 情境 C：我要部署專案

```
查詢：「部署」
  ↓
定位：04_deployment_operations/INFRASTRUCTURE_REFERENCE.md
  ↓
  ├─ 要 SSH 到伺服器 → §一、SSH 別名速查表
  ├─ 要查 DB 位置 → §二、資料庫架構
  └─ 要查專案路徑 → §三、專案部署位置
```

---

## 📚 規範文件樹狀索引

### 🔴 Level 1：強制規範（修改前必讀）

```
02_technical_standards/
├─ MQTT_TOPIC_STANDARD.md 🔴
│  ├─ §一、主題命名原則
│  ├─ §二、兌幣卡主題（kiosk_v0）
│  │  ├─ §2.1 上行主題（ESP32 → 雲端）
│  │  └─ §2.2 下行主題（雲端 → ESP32）
│  ├─ §三、通訊卡主題（game_v0）
│  │  ├─ §3.1 上行主題
│  │  └─ §3.2 下行主題
│  ├─ §四、Payload 格式規範
│  │  ├─ §4.1 兌幣卡 Event Payload
│  │  ├─ §4.2 兌幣卡 Status Payload
│  │  └─ §4.3 兌幣卡 Command Payload
│  ├─ §五、QoS 與 Retain 策略
│  ├─ §六、跨系統訂閱規範
│  └─ §七、ACL 權限規範
│
├─ WEBSOCKET_CHANNEL_STANDARD.md 🔴
│  ├─ §一、頻道命名規範
│  ├─ §二、事件命名規範
│  ├─ §三、Kiosk 頻道事件
│  │  ├─ kiosk.{node_id} 頻道
│  │  └─ engineering.{node_id} 頻道
│  └─ §四、Device 頻道事件
│
└─ QRCODE_FORMAT_STANDARD.md 🔴
   ├─ §一、格式規範
   │  ├─ §1.1 兌幣機 QR Code（標準格式）
   │  └─ §1.2 遊戲機 QR Code（標準格式）
   ├─ §二、舊格式（向下相容）
   ├─ §三、識別碼規範
   │  ├─ §3.1 Kiosk 識別碼（node_id vs chip_id）
   │  └─ §3.2 遊戲機識別碼
   ├─ §四、生成與讀取規範
   │  ├─ §4.1 兌幣機 QR Code
   │  │  ├─ 生成方：iHub（檔案：iHub/src/main.js）
   │  │  └─ 讀取方：Member（檔案：Member/resources/views/welcome.blade.php）
   │  └─ §4.2 遊戲機 QR Code
   │     ├─ 生成方：Alliance（檔案：Alliance/resources/views/devices/burning.blade.php）
   │     └─ 讀取方：Member（檔案：Member/resources/views/welcome.blade.php）
   ├─ §五、部署順序規範（強制）
   └─ §六、驗收標準
```

```
04_deployment_operations/
└─ INFRASTRUCTURE_REFERENCE.md 🔴
   ├─ §一、SSH 別名速查表
   │  ├─ yd47（Member + iHub）
   │  ├─ yd174（Owner）
   │  ├─ yd16（Alliance）
   │  └─ infra（Infra）
   ├─ §二、資料庫架構
   │  ├─ waw_member_production（Member）
   │  ├─ iotv9（Owner + Infra）
   │  └─ alliance_production（Alliance）
   └─ §三、專案部署位置
```

```
NAMING_AUTHORITY.md 🔴
├─ §一、識別碼命名規則
│  ├─ node_id（產品層級）
│  └─ chip_id（硬體層級）
├─ §二、參數命名規則
└─ §三、已知矛盾與修正記錄
```

---

### 📘 Level 2：業務流程（按需查閱）

```
05_business_flows/kiosk_v0/
├─ kiosk_three_screen_ux_flow.md
│  ├─ §一、三端角色定位
│  ├─ §二、完整流程圖
│  └─ §三、各端畫面狀態機
│
├─ kiosk_member_exchange_flow.md
│  ├─ §一、業務概述
│  ├─ §四、完整流程
│  ├─ §五、資料庫設計
│  ├─ §六、QR Code 規範（⚠️ 應以 QRCODE_FORMAT_STANDARD.md 為準）
│  ├─ §七、API 規範
│  └─ §八、Session 生命週期
│
├─ kiosk_bill_acceptor_interaction_flow.md
│  ├─ §一、硬體通訊流程
│  └─ §二、Escrow 裁決機制
│
└─ kiosk_identification_system.md
   ├─ §一、識別碼層級
   │  ├─ 硬體層級（chip_id）
   │  └─ 產品層級（node_id）
   ├─ §二、識別碼對應關係（iotv9.kiosks 表）
   └─ §三、使用原則
```

```
05_business_flows/game_v0/
├─ game_v0_flow.md
│  ├─ §一、業務流程
│  └─ §二、技術決策
│
├─ qrcode_url_unification_plan.md（⚠️ 已被 QRCODE_FORMAT_STANDARD.md 取代）
│  └─ 僅供歷史參考
│
└─ redemption_vending_architecture.md
   ├─ §一、彩票/代幣雙軌架構
   └─ §二、販賣機控制
```

---

### 🛠️ Level 3：Agent 治理（派任務時查閱）

```
01_agent_governance/
├─ AGENT_EXECUTION_PROTOCOL.md
│  ├─ §一、執行前三確認
│  ├─ §二、禁止試錯原則
│  └─ §三、回報格式
│
├─ AGENT_RESPONSIBILITY_BOUNDARIES.md
│  ├─ §一、職責邊界
│  └─ §二、禁止跨專案修改
│
└─ TASK_ROUTING_AND_COMPLETION.md
   ├─ §一、任務路由規則
   └─ §二、完成標準
```

---

## 🔍 快速查詢表

### 按「我要做什麼」查詢

| 我要做什麼 | 查哪份文件 | 跳到哪個章節 |
|-----------|-----------|-------------|
| 修改 MQTT 主題 | `MQTT_TOPIC_STANDARD.md` | §二（兌幣卡）或 §三（遊戲機） |
| 修改 MQTT Payload | `MQTT_TOPIC_STANDARD.md` | §四、Payload 格式規範 |
| 修改 WebSocket 事件 | `WEBSOCKET_CHANNEL_STANDARD.md` | §三（Kiosk）或 §四（Device） |
| 修改 iHub QR Code 生成 | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.1 → 生成方：iHub |
| 修改 Alliance QR Code 列印 | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.2 → 生成方：Alliance |
| 修改 Member 掃碼邏輯 | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.1/4.2 → 讀取方：Member |
| 確認 QR Code 格式 | `QRCODE_FORMAT_STANDARD.md` | §一、格式規範 |
| SSH 到伺服器 | `INFRASTRUCTURE_REFERENCE.md` | §一、SSH 別名速查表 |
| 查詢 DB 位置 | `INFRASTRUCTURE_REFERENCE.md` | §二、資料庫架構 |
| 確認識別碼用法 | `NAMING_AUTHORITY.md` | §一、識別碼命名規則 |
| 部署專案 | `DEPLOYMENT_GUIDE.md` | 按專案查詢 |
| 了解兌幣流程 | `kiosk_member_exchange_flow.md` | §四、完整流程 |
| 了解 Escrow 機制 | `kiosk_bill_acceptor_interaction_flow.md` | §二、Escrow 裁決機制 |

---

### 按「檔案路徑」查詢

| 要修改的檔案 | 查哪份文件 | 跳到哪個章節 |
|-------------|-----------|-------------|
| `iHub/src/main.js` | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.1 → 生成方：iHub |
| `Alliance/resources/views/devices/burning.blade.php` | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.2 → 生成方：Alliance |
| `Member/resources/views/welcome.blade.php` | `QRCODE_FORMAT_STANDARD.md` | §四、生成與讀取規範 → §4.1/4.2 → 讀取方：Member |
| `Infra/kiosk_event_listener.py` | `MQTT_TOPIC_STANDARD.md` | §六、跨系統訂閱規範 |
| `Member/app/Events/*.php` | `WEBSOCKET_CHANNEL_STANDARD.md` | §三、Kiosk 頻道事件 |

---

### 按「關鍵字」查詢

| 關鍵字 | 查哪份文件 | 跳到哪個章節 |
|-------|-----------|-------------|
| `kiosk/{chip_id}/event` | `MQTT_TOPIC_STANDARD.md` | §二、兌幣卡主題 → §2.1 上行主題 |
| `kiosk/{chip_id}/cmd` | `MQTT_TOPIC_STANDARD.md` | §二、兌幣卡主題 → §2.2 下行主題 |
| `device/{chip_id}/command` | `MQTT_TOPIC_STANDARD.md` | §三、通訊卡主題 → §3.2 下行主題 |
| `kiosk.{node_id}` | `WEBSOCKET_CHANNEL_STANDARD.md` | §三、Kiosk 頻道事件 |
| `MemberBoundToKiosk` | `WEBSOCKET_CHANNEL_STANDARD.md` | §三、Kiosk 頻道事件 |
| `?id=` | `QRCODE_FORMAT_STANDARD.md` | §一、格式規範 → §1.1 兌幣機 QR Code |
| `?node_id=` | `QRCODE_FORMAT_STANDARD.md` | §一、格式規範 → §1.2 遊戲機 QR Code |
| `node_id` vs `chip_id` | `NAMING_AUTHORITY.md` | §一、識別碼命名規則 |
| `yd47` | `INFRASTRUCTURE_REFERENCE.md` | §一、SSH 別名速查表 |
| `waw_member_production` | `INFRASTRUCTURE_REFERENCE.md` | §二、資料庫架構 |

---

## 📌 文件優先級規則

當多份文件提到同一個主題時，優先級如下：

| 主題 | 優先級 1（唯一真理） | 優先級 2（詳細流程） | 優先級 3（歷史參考） |
|------|-------------------|-------------------|-------------------|
| MQTT 主題 | `MQTT_TOPIC_STANDARD.md` | `kiosk_bill_acceptor_interaction_flow.md` | - |
| WebSocket 事件 | `WEBSOCKET_CHANNEL_STANDARD.md` | `kiosk_member_exchange_flow.md` | - |
| QR Code 格式 | `QRCODE_FORMAT_STANDARD.md` | `kiosk_member_exchange_flow.md` | `qrcode_url_unification_plan.md` |
| 識別碼命名 | `NAMING_AUTHORITY.md` | `kiosk_identification_system.md` | - |
| SSH 別名 | `INFRASTRUCTURE_REFERENCE.md` | - | - |

**發現矛盾時**：以優先級 1 為準，更新其他文件。

---

## 🎯 AI 使用流程

### Step 1：確認任務類型

```
我要修改 iHub 的 QR Code 生成邏輯
  ↓
關鍵字：「QR Code」「iHub」「生成」
```

### Step 2：查詢導航索引

```
查詢「QR Code」
  ↓
找到：QRCODE_FORMAT_STANDARD.md
```

### Step 3：精準定位章節

```
查詢「iHub 生成」
  ↓
定位：§四、生成與讀取規範 → §4.1 兌幣機 QR Code → 生成方：iHub
```

### Step 4：讀取規範

```
檔案：iHub/src/main.js
正確寫法：await generateQR(`https://win.tg25.win/kiosk?id=${KIOSK_ID}&token=${data.token}`);
錯誤寫法：（列出 3 種常見錯誤）
```

### Step 5：開始實作

```
按照規範修改代碼
  ↓
提交可行性報告（引用規範章節）
  ↓
HQ 審核通過
  ↓
實作
```

---

**制定者**: HQ  
**最後更新**: 2026-05-24  
**版本**: 1.0
