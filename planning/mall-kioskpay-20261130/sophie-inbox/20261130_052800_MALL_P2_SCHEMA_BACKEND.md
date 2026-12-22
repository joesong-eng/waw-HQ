# 【MALL-P2】Owner：兌換商城資料表 + 後台 UI + 權限

**派工方**：vHQ  
**接收方**：Sophie (Owner)  
**優先級**：P2（依賴 Mina P1 完成）  
**預估時間**：70-90 分鐘  
**依據**：Shannie TX-20261130-003 最終裁定（8 題全數定案）

---

## 一、功能需求總覽

### 1.1 商品管理（Owner 後台）
- **場地主／管理員**：上架商品、設定 TICKET 價格、上傳圖片、設定庫存警戒線、上下架
- **倉庫管理員**（`venue_staff_assignments` 延伸）：補貨、盤點、現場掃碼／手輸核銷

### 1.2 核銷流程（Owner 後台 + Member 前端協同）
- **Member 前端**：玩家兌換 → 產生 8 位數字 + 2 位校驗碼（QR Code 純碼）
- **Owner 後台**：倉管員手輸或掃碼 → 核銷成功扣庫存、失敗顯示明確原因

### 1.3 過期自動退回
- 未核銷訂單 24 小時過期 → 自動退還 TICKET + 回補庫存
- Laravel Schedule 每 10 分鐘執行

---

## 二、資料表結構

### 2.1 `mall_products`（商品表）
```php
Schema::create('mall_products', function (Blueprint $table) {
    $table->id();
    $table->foreignId('venue_id')->constrained('venues')->onDelete('cascade');
    $table->string('name');
    $table->string('image')->nullable(); // 存 storage/mall_products/
    $table->unsignedInteger('ticket_price'); // TICKET 點數
    $table->unsignedInteger('stock_qty')->default(0);
    $table->unsignedInteger('alert_threshold')->nullable(); // 庫存警戒線（場地主自訂）
    $table->boolean('is_active')->default(true); // 上下架
    $table->timestamps();
    
    $table->index(['venue_id', 'is_active']);
});
```

### 2.2 `mall_redemptions`（兌換訂單表）
```php
Schema::create('mall_redemptions', function (Blueprint $table) {
    $table->id();
    $table->foreignId('member_id')->constrained('users')->onDelete('cascade');
    $table->foreignId('venue_id')->constrained('venues')->onDelete('cascade');
    $table->foreignId('product_id')->constrained('mall_products')->onDelete('cascade');
    $table->unsignedInteger('ticket_cost'); // 當時價格快照
    $table->string('redeem_code', 10)->unique(); // 8 位數字 + 2 位校驗
    $table->enum('status', ['pending', 'redeemed', 'expired', 'cancelled'])->default('pending');
    $table->timestamp('expires_at'); // 24 小時後
    $table->foreignId('redeemed_by_user_id')->nullable()->constrained('users'); // 核銷人員
    $table->timestamp('redeemed_at')->nullable();
    $table->timestamps();
    
    $table->index(['redeem_code']);
    $table->index(['member_id', 'status']);
    $table->index(['venue_id', 'status']);
});
```

---

## 三、核心邏輯要求

### 3.1 原子扣款與庫存鎖定
兌換時必須 DB Transaction + `lockForUpdate()` 雙鎖：
1. 鎖定會員 `TICKET` 錢包
2. 鎖定商品庫存 `stock_qty`
3. 扣款、扣庫存、寫 `wallet_transactions`（零和流水）、建 `mall_redemptions`
4. 任一步驟失敗全數回滾

### 3.2 核銷碼生成規則
- 8 位數字（`00000001` ~ `99999999`）
- 2 位校驗碼（Luhn 或簡單 modulo）
- 範例：`12345678-93`

### 3.3 核銷失敗原因分類（8 題裁定 #2）
```php
enum RedemptionFailReason {
    case EXPIRED;        // 已過期，點數已退回
    case ALREADY_REDEEMED; // 已核銷
    case CANCELLED;      // 已取消
    case NOT_FOUND;      // 訂單不存在
    case WRONG_VENUE;    // 非本場地商品
}
```
Owner 後台與 API 回應必須返回明確原因。

### 3.4 過期自動退回（Artisan Command + Schedule）
```php
// app/Console/Commands/ExpireMallRedemptions.php
protected $signature = 'mall:expire-redemptions';

public function handle() {
    $expired = MallRedemption::where('status', 'pending')
        ->where('expires_at', '<', now())
        ->lockForUpdate()
        ->get();
    
    foreach ($expired as $redemption) {
        DB::transaction(function () use ($redemption) {
            // 退回 TICKET
            // 回補 stock_qty
            // 更新 status = 'expired'
        });
    }
}
```
註冊至 `app/Console/Kernel.php`：
```php
$schedule->command('mall:expire-redemptions')->everyTenMinutes();
```

---

## 四、Owner 後台 UI 路由與頁面

### 4.1 商品管理（場地主／管理員）
| 路由 | 功能 | 權限 |
|:---|:---|:---|
| `GET /owner/mall/products` | 商品列表（本場地，含庫存警示黃/紅燈） | `owner`, `admin` |
| `GET /owner/mall/products/create` | 新增商品表單（圖片上傳必填） | 同上 |
| `POST /owner/mall/products` | 儲存商品 | 同上 |
| `GET /owner/mall/products/{id}/edit` | 編輯商品 | 同上 |
| `PUT /owner/mall/products/{id}` | 更新商品 | 同上 |
| `DELETE /owner/mall/products/{id}` | 下架（`is_active=false`，不刪除） | 同上 |

### 4.2 核銷管理（倉庫管理員）
| 路由 | 功能 | 權限 |
|:---|:---|:---|
| `GET /owner/mall/redemptions` | 核銷記錄查詢（本場地，含狀態篩選） | `owner`, `admin`, `staff`（倉管權限） |
| `GET /owner/mall/redeem` | 核銷頁面（手輸或掃碼） | 同上 |
| `POST /owner/mall/redeem` | 執行核銷（返回明確失敗原因） | 同上 |

### 4.3 庫存管理（倉庫管理員）
| 路由 | 功能 | 權限 |
|:---|:---|:---|
| `GET /owner/mall/products/{id}/stock` | 庫存調整頁 | `owner`, `admin`, `staff`（倉管權限） |
| `POST /owner/mall/products/{id}/stock` | 補貨／盤點調整 | 同上 |

**權限檢查**：
- 場地主／管理員可管理本場地全部商品
- 倉管員**不可見 TICKET 金額統計**（僅核銷與庫存數量）

---

## 五、API 端點（供 Member 前端調用）

| 端點 | 功能 | 回應 |
|:---|:---|:---|
| `GET /api/v9/mall/products` | 當前綁定場地商品列表（僅 `is_active=true`） | JSON：商品陣列（含圖片、價格、庫存狀態） |
| `POST /api/v9/mall/redeem` | 玩家兌換（扣 TICKET、扣庫存、產生核銷碼） | JSON：`redeem_code`, `expires_at`, `qr_code_data` |
| `DELETE /api/v9/mall/redemptions/{id}` | 玩家取消兌換（僅 `pending` 可取消） | JSON：退回 TICKET 確認 |
| `GET /api/v9/mall/redemptions` | 玩家兌換歷史（所有場地，含場地名稱） | JSON：訂單陣列 |

---

## 六、圖片上傳與儲存

- 路徑：`storage/app/public/mall_products/{venue_id}/{timestamp}_{filename}`
- 驗證：檔案類型 `image/jpeg,image/png,image/webp`，大小 ≤ 5MB
- 存入 `mall_products.image` 為相對路徑

---

## 七、下架邏輯（8 題裁定 #8）

- 商品 `is_active=false` 後：
  - **新兌換**：API `/api/v9/mall/products` 不返回該商品
  - **既有訂單**：`pending` 狀態訂單仍可核銷、仍會過期退回

---

## 八、驗收標準

1. ✅ Migration 執行成功（本機 + yd174）
2. ✅ Artisan Command `mall:expire-redemptions` 註冊且手動執行通過
3. ✅ Owner 後台 UI 全部路由 200 OK（商品管理、核銷、庫存調整）
4. ✅ API 端點測試通過（Postman 或等價工具）
5. ✅ 原子扣款與庫存鎖定邏輯通過單元測試或手動驗證
6. ✅ 核銷失敗返回明確原因（5 種分類）
7. ✅ 下架商品不影響既有訂單
8. ✅ 倉管員權限隔離（不看金額統計）
9. ✅ 部署至 yd174 並實機驗證
10. ✅ 提供 `git diff --stat`、測試輸出、截圖證據

---

## 九、交卷格式

```markdown
# MALL-P2 完成報告

## 修改範圍
- Migration 檔案：`xxxx_create_mall_products_table.php`, `xxxx_create_mall_redemptions_table.php`
- Service：`app/Services/MallRedemptionService.php`
- Controller：`app/Http/Controllers/Owner/MallController.php`, API Controller
- Command：`app/Console/Commands/ExpireMallRedemptions.php`
- Blade 視圖：`resources/views/owner/mall/*`
- Commit SHA：`xxxxxxx`
- 變更統計：`git diff --stat`

## 測試結果
### Migration
（貼執行輸出）

### Artisan Command
（貼 `php artisan mall:expire-redemptions` 輸出）

### Owner 後台測試
- 商品上架：✅ / ❌（截圖）
- 核銷測試：✅ / ❌（含失敗原因顯示）
- 庫存警示：✅ / ❌

### API 測試
（貼 Postman 或 curl 結果）

## 部署狀態
- yd174 部署 SHA：`xxxxxxx`
- Migration 執行：✅ / ❌
- Schedule 註冊：✅ / ❌

## 阻塞項
（若有）
```

**使用 `waw-report` 交卷。**

---

**vHQ**
