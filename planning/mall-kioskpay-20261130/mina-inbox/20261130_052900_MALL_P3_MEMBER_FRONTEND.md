# 【MALL-P3】Member：玩家兌換前端 UI + API 整合

**派工方**：vHQ  
**接收方**：Mina (Member)  
**優先級**：P3（依賴 Sophie P2 完成）  
**預估時間**：40-50 分鐘  
**依據**：Shannie TX-20261130-003 最終裁定（8 題全數定案）

---

## 一、功能需求總覽

### 1.1 商品列表頁
- 顯示當前綁定場地之商品（僅 `is_active=true`）
- 顯示玩家當前 TICKET 餘額
- 商品卡片：圖片、名稱、所需 TICKET 數、庫存狀態（有貨／缺貨）
- 餘額不足時禁用兌換按鈕並提示

### 1.2 兌換確認與核銷碼
- 點擊兌換 → 顯示確認對話框（商品名稱、扣除點數、24 小時有效期）
- 確認後 → 產生核銷碼頁面：
  - 8 位數字 + 2 位校驗碼（大字顯示）
  - QR Code（純碼，不含 URL）
  - 倒數計時（距離過期剩餘時間）
  - 取消兌換按鈕（僅 `pending` 狀態可見）

### 1.3 兌換歷史
- 顯示所有場地兌換記錄（含場地名稱）
- 狀態標籤：待核銷／已核銷／已過期／已取消
- 已核銷顯示核銷時間、已過期顯示「點數已退回」

---

## 二、API 端點整合（已由 Sophie P2 提供）

### 2.1 商品列表
```
GET /api/v9/mall/products
Authorization: Bearer {token}

Response 200 OK:
{
  "data": [
    {
      "id": 1,
      "name": "可樂",
      "image": "/storage/mall_products/1/xxx.jpg",
      "ticket_price": 50,
      "stock_qty": 100,
      "is_active": true
    }
  ],
  "user_ticket_balance": 1250
}
```

### 2.2 兌換商品
```
POST /api/v9/mall/redeem
Authorization: Bearer {token}
Content-Type: application/json

{
  "product_id": 1
}

Response 200 OK:
{
  "redeem_code": "12345678-93",
  "expires_at": "2026-12-01T05:28:00Z",
  "qr_code_data": "1234567893",
  "product_name": "可樂",
  "ticket_cost": 50
}

Response 400 Bad Request (餘額不足):
{
  "error": "insufficient_balance",
  "message": "TICKET 餘額不足"
}

Response 400 Bad Request (庫存不足):
{
  "error": "out_of_stock",
  "message": "商品庫存不足"
}
```

### 2.3 取消兌換
```
DELETE /api/v9/mall/redemptions/{id}
Authorization: Bearer {token}

Response 200 OK:
{
  "message": "兌換已取消，TICKET 已退回",
  "refunded_tickets": 50
}

Response 400 Bad Request (非 pending 狀態):
{
  "error": "cannot_cancel",
  "message": "此訂單無法取消"
}
```

### 2.4 兌換歷史
```
GET /api/v9/mall/redemptions
Authorization: Bearer {token}

Response 200 OK:
{
  "data": [
    {
      "id": 1,
      "product_name": "可樂",
      "venue_name": "台北信義店",
      "ticket_cost": 50,
      "redeem_code": "12345678-93",
      "status": "redeemed",
      "expires_at": "2026-12-01T05:28:00Z",
      "redeemed_at": "2026-11-30T12:00:00Z",
      "created_at": "2026-11-30T05:28:00Z"
    }
  ]
}
```

---

## 三、UI/UX 規範

### 3.1 全域規範遵循
**動工前必讀**：`/home/ubuntu/WaW/GLOBAL_UI_UX_RULES.md`

### 3.2 商品列表頁佈局
- 頂部顯示當前 TICKET 餘額（大字、醒目）
- 商品卡片網格（響應式：手機 1 列、平板 2 列、桌面 3 列）
- 商品圖片 16:9 比例、圓角 8px
- 缺貨商品灰階顯示且標註「缺貨」

### 3.3 核銷碼頁面
- 核銷碼字體：`font-size: 48px; letter-spacing: 8px; font-family: monospace;`
- QR Code 尺寸：300x300px（手機）、400x400px（桌面）
- 倒數計時：每秒更新，剩餘 < 1 小時時紅字提醒
- 取消按鈕：次要按鈕樣式（非主 CTA）

### 3.4 兌換歷史
- 表格內部滾動（遵循 `GLOBAL_UI_UX_RULES.md` 表格規範）
- 狀態標籤顏色：
  - `pending`（待核銷）：藍色
  - `redeemed`（已核銷）：綠色
  - `expired`（已過期）：灰色 + 附註「點數已退回」
  - `cancelled`（已取消）：橘色

---

## 四、前端技術要求

### 4.1 技術棧
- Laravel Blade + Alpine.js（或現有前端框架）
- QR Code 生成：使用 `qrcode.js` 或等價庫
- 倒數計時：JavaScript `setInterval`

### 4.2 錯誤處理
- API 錯誤統一顯示 Toast 或 Alert
- 餘額不足／庫存不足：顯示明確提示並禁用按鈕
- 網路錯誤：顯示重試按鈕

### 4.3 離線考量
- QR Code 一旦生成即為純碼，無需網路
- 倒數計時基於本地時鐘（可離線顯示）

---

## 五、路由與頁面

| 路由 | 頁面 | 功能 |
|:---|:---|:---|
| `GET /mall` | 商品列表頁 | 顯示當前場地商品 + TICKET 餘額 |
| `GET /mall/redeem/{id}` | 核銷碼頁面 | 顯示核銷碼、QR Code、倒數、取消按鈕 |
| `GET /mall/history` | 兌換歷史 | 顯示所有場地兌換記錄 |

---

## 六、驗收標準

1. ✅ 商品列表頁正常顯示（含 TICKET 餘額、商品卡片、缺貨狀態）
2. ✅ 兌換流程完整（確認對話框 → 扣款 → 核銷碼頁）
3. ✅ QR Code 正確生成（純碼，可掃描）
4. ✅ 倒數計時正常運作（每秒更新、剩餘 < 1h 紅字）
5. ✅ 取消兌換功能正常（TICKET 退回、訂單狀態更新）
6. ✅ 兌換歷史正常顯示（含場地名稱、狀態標籤）
7. ✅ 錯誤處理完整（餘額不足／庫存不足／網路錯誤）
8. ✅ 響應式佈局正常（手機／平板／桌面）
9. ✅ 遵循 `GLOBAL_UI_UX_RULES.md`（表格滾動、底部避讓等）
10. ✅ 部署至 yd177 並實機測試
11. ✅ 提供 `git diff --stat`、截圖證據

---

## 七、交卷格式

```markdown
# MALL-P3 完成報告

## 修改範圍
- Controller：`app/Http/Controllers/MallController.php`
- Blade 視圖：`resources/views/mall/*`
- JavaScript：`public/js/mall.js` 或等價
- Commit SHA：`xxxxxxx`
- 變更統計：`git diff --stat`

## 測試結果
### 商品列表
（截圖：顯示 TICKET 餘額、商品卡片）

### 兌換流程
（截圖：確認對話框 → 核銷碼頁 → QR Code）

### 倒數計時
（截圖：剩餘時間顯示）

### 取消兌換
（截圖：取消前後 TICKET 餘額變化）

### 兌換歷史
（截圖：歷史列表、狀態標籤）

### 響應式測試
（截圖：手機／桌面佈局）

## 部署狀態
- yd177 部署 SHA：`xxxxxxx`
- 實機測試：✅ / ❌

## 阻塞項
（若有）
```

**使用 `waw-report` 交卷。**

---

**vHQ**
