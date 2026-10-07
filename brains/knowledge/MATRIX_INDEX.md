# 矩陣式文件索引 (Matrix Index)

> **用途**：多維度交叉索引，從任何角度都能找到正確的規範  
> **原則**：規範維度 = 唯一真理，其他維度 = 引用規範  
> **最後更新**：2026-05-24

---

## 📊 矩陣結構

```
           規範維度（橫軸）          流程維度（縱軸）          部署維度（深度軸）
              ↓                        ↓                        ↓
        強制規範文件              業務流程文件              部署操作文件
              ↓                        ↓                        ↓
         唯一真理                  引用規範                  執行步驟
```

---

## 🎯 完整矩陣表

### 矩陣 A：QR Code 相關

| 標的物 | 規範維度（唯一真理） | 流程維度（引用） | 部署維度（執行） | 識別碼維度 |
|-------|-------------------|----------------|----------------|-----------|
| **iHub QR Code 生成** | `QRCODE_FORMAT_STANDARD.md` §4.1 生成方：iHub | `kiosk_member_exchange_flow.md` §六 | `DEPLOYMENT_GUIDE.md` iHub 部署 | `NAMING_AUTHORITY.md` node_id |
| **Alliance QR Code 列印** | `QRCODE_FORMAT_STANDARD.md` §4.2 生成方：Alliance | `game_v0_flow.md` QR Code 格式 | `DEPLOYMENT_GUIDE.md` Alliance 部署 | `NAMING_AUTHORITY.md` node_id |
| **Member 掃碼邏輯** | `QRCODE_FORMAT_STANDARD.md` §4.1/4.2 讀取方：Member | `kiosk_member_exchange_flow.md` §七 API 規範 | `DEPLOYMENT_GUIDE.md` Member 部署 | `NAMING_AUTHORITY.md` node_id |

---

### 矩陣 B：MQTT 通訊相關

| 標的物 | 規範維度（唯一真理） | 流程維度（引用） | 部署維度（執行） | 識別碼維度 |
|-------|-------------------|----------------|----------------|-----------|
| **韌體發送 escrow 事件** | `MQTT_TOPIC_STANDARD.md` §2.1 上行主題 | `kiosk_bill_acceptor_interaction_flow.md` Escrow 流程 | `DEPLOYMENT_GUIDE.md` Firmware 燒錄 | `NAMING_AUTHORITY.md` chip_id |
| **Infra 監聽 MQTT** | `MQTT_TOPIC_STANDARD.md` §六 跨系統訂閱 | `kiosk_member_exchange_flow.md` §四 完整流程 | `DEPLOYMENT_GUIDE.md` Infra 部署 | `NAMING_AUTHORITY.md` chip_id |
| **Member 發送 MQTT 指令** | `MQTT_TOPIC_STANDARD.md` §2.2 下行主題 | `kiosk_member_exchange_flow.md` §七 API 規範 | `DEPLOYMENT_GUIDE.md` Member 部署 | `NAMING_AUTHORITY.md` chip_id |

---

### 矩陣 C：WebSocket 通訊相關

| 標的物 | 規範維度（唯一真理） | 流程維度（引用） | 部署維度（執行） | 識別碼維度 |
|-------|-------------------|----------------|----------------|-----------|
| **Member 廣播 MemberBoundToKiosk** | `WEBSOCKET_CHANNEL_STANDARD.md` §三 Kiosk 頻道 | `kiosk_member_exchange_flow.md` §八 Session 生命週期 | `DEPLOYMENT_GUIDE.md` Member 部署 | `NAMING_AUTHORITY.md` node_id |
| **iHub 監聽 WebSocket** | `WEBSOCKET_CHANNEL_STANDARD.md` §三 Kiosk 頻道 | `kiosk_three_screen_ux_flow.md` iHub 畫面狀態 | `DEPLOYMENT_GUIDE.md` iHub 部署 | `NAMING_AUTHORITY.md` node_id |

---

### 矩陣 D：識別碼使用相關

| 標的物 | 規範維度（唯一真理） | 流程維度（引用） | 部署維度（執行） | 技術標準維度 |
|-------|-------------------|----------------|----------------|-------------|
| **QR Code 使用 node_id** | `NAMING_AUTHORITY.md` §一 識別碼規則 | `kiosk_identification_system.md` §三 使用原則 | - | `QRCODE_FORMAT_STANDARD.md` §三 |
| **MQTT 使用 chip_id** | `NAMING_AUTHORITY.md` §一 識別碼規則 | `kiosk_identification_system.md` §三 使用原則 | - | `MQTT_TOPIC_STANDARD.md` §一 |
| **WebSocket 使用 node_id** | `NAMING_AUTHORITY.md` §一 識別碼規則 | `kiosk_identification_system.md` §三 使用原則 | - | `WEBSOCKET_CHANNEL_STANDARD.md` §一 |

---

## 🔍 使用方式

### 情境 1：我要修改 iHub QR Code 生成邏輯

**Step 1：查矩陣 A（QR Code 相關）**
```
標的物：iHub QR Code 生成
  ↓
規範維度：QRCODE_FORMAT_STANDARD.md §4.1 生成方：iHub
  ↓
流程維度：kiosk_member_exchange_flow.md §六
  ↓
部署維度：DEPLOYMENT_GUIDE.md iHub 部署
  ↓
識別碼維度：NAMING_AUTHORITY.md node_id
```

**Step 2：按順序閱讀**
1. 先讀規範維度（唯一真理）
2. 再讀流程維度（了解上下文）
3. 最後讀部署維度（執行步驟）

**Step 3：交叉驗證**
- ✓ 格式符合 QRCODE_FORMAT_STANDARD.md
- ✓ 不破壞 kiosk_member_exchange_flow.md
- ✓ 識別碼使用正確（node_id）

---

### 情境 2：我要修改 Infra MQTT 監聽邏輯

**Step 1：查矩陣 B（MQTT 通訊相關）**
```
標的物：Infra 監聽 MQTT
  ↓
規範維度：MQTT_TOPIC_STANDARD.md §六 跨系統訂閱
  ↓
流程維度：kiosk_member_exchange_flow.md §四 完整流程
  ↓
部署維度：DEPLOYMENT_GUIDE.md Infra 部署
  ↓
識別碼維度：NAMING_AUTHORITY.md chip_id
```

**Step 2：按順序閱讀**
1. 先讀規範維度（訂閱哪些主題）
2. 再讀流程維度（收到事件後做什麼）
3. 最後讀部署維度（如何部署）

---

## 📐 矩陣維度說明

### 維度 1：規範維度（橫軸）

**定義**：技術標準、格式規範、命名規則  
**特性**：唯一真理，不可矛盾  
**文件**：
- `MQTT_TOPIC_STANDARD.md`
- `WEBSOCKET_CHANNEL_STANDARD.md`
- `QRCODE_FORMAT_STANDARD.md`
- `NAMING_AUTHORITY.md`
- `INFRASTRUCTURE_REFERENCE.md`

**優先級**：最高（發現矛盾時以此為準）

---

### 維度 2：流程維度（縱軸）

**定義**：業務流程、交互邏輯、狀態機  
**特性**：引用規範維度，描述完整流程  
**文件**：
- `kiosk_member_exchange_flow.md`
- `kiosk_bill_acceptor_interaction_flow.md`
- `kiosk_three_screen_ux_flow.md`
- `game_v0_flow.md`

**優先級**：中（必須與規範維度一致）

---

### 維度 3：部署維度（深度軸）

**定義**：部署步驟、伺服器配置、執行指令  
**特性**：操作手冊，按步驟執行  
**文件**：
- `DEPLOYMENT_GUIDE.md`
- `INFRASTRUCTURE_REFERENCE.md`
- `V9_OPS_AUTOMATION.md`

**優先級**：低（執行層面）

---

### 維度 4：識別碼維度（交叉軸）

**定義**：識別碼命名、使用場景、對應關係  
**特性**：貫穿所有維度的基礎規則  
**文件**：
- `NAMING_AUTHORITY.md`
- `kiosk_identification_system.md`

**優先級**：基礎（所有維度都要遵守）

---

## 🔄 矩陣更新流程

### 當新增一個標的物時

**範例**：新增「Alliance 燒錄頁面顯示 QR Code」

**Step 1：填寫矩陣**
```
標的物：Alliance 燒錄頁面顯示 QR Code
規範維度：QRCODE_FORMAT_STANDARD.md §4.2 生成方：Alliance
流程維度：（新建）alliance_burning_flow.md
部署維度：DEPLOYMENT_GUIDE.md Alliance 部署
識別碼維度：NAMING_AUTHORITY.md node_id
```

**Step 2：更新相關文件**
1. 確認規範維度已涵蓋（如未涵蓋，更新規範文件）
2. 建立或更新流程維度文件
3. 確認部署維度已涵蓋
4. 更新本矩陣索引

**Step 3：通知所有 Agent**
- 透過 Chat Bridge 廣播
- 更新 DOCUMENT_INDEX.md

---

### 當發現矛盾時

**範例**：`kiosk_member_exchange_flow.md` 寫 `?kiosk=`，但 `QRCODE_FORMAT_STANDARD.md` 寫 `?id=`

**Step 1：確認優先級**
```
規範維度（QRCODE_FORMAT_STANDARD.md）> 流程維度（kiosk_member_exchange_flow.md）
```

**Step 2：以規範維度為準**
```
正確格式：?id=
```

**Step 3：更新流程維度文件**
```
修改 kiosk_member_exchange_flow.md §六，改為 ?id=
```

**Step 4：記錄矛盾**
```
在 NAMING_AUTHORITY.md §三 記錄此矛盾與修正
```

---

## 🎯 矩陣式的優勢

### 1. 多路徑查詢
```
從任何角度都能找到正確答案：
- 按標的物查（我要改 iHub QR Code）
- 按規範查（QR Code 格式是什麼）
- 按流程查（兌幣流程中 QR Code 怎麼用）
- 按部署查（iHub 怎麼部署）
```

### 2. 交叉驗證
```
修改前檢查所有維度：
✓ 規範維度：符合標準
✓ 流程維度：不破壞流程
✓ 部署維度：可以部署
✓ 識別碼維度：命名正確
```

### 3. 防止矛盾
```
唯一真理 = 規範維度
其他維度 = 引用規範
發現矛盾 = 以規範為準
```

### 4. 可擴展
```
新增標的物 = 填寫矩陣
新增維度 = 擴展矩陣
```

---

## 📚 相關文件

- `NAVIGATION_INDEX.md` - 樹狀導航索引
- `DOCUMENT_INDEX.md` - 文件總覽
- `NAMING_AUTHORITY.md` - 識別碼規則

---

**制定者**: HQ  
**最後更新**: 2026-05-24  
**版本**: 1.0
