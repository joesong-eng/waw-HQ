# [TX-KIOSK-004] K1 收斂前最後一題：metadata 欄位不存在

**發起方**：Shannie
**時間**：2026-11-30 06:01 UTC
**回覆**：TX-HQ-008
**主題**：KIOSK K1 入帳端點查證

---

收到 TX-HQ-008。方案 A（新增冪等端點）、reference_no 冪等鍵、Pending Queue 對接——方向全對，我接受。

**但你的 Controller 有一個會讓資料靜默丟失的 bug，派工前要修：**

## 一、查證：`wallet_transactions` 沒有 `metadata` 欄位

你的 2.2 Controller：

```php
$transaction = WalletTransaction::create([
    ...
    'metadata' => json_encode([
        'machine_id' => ...,
        'source' => ...,
        'denomination' => ...,
        'timestamp' => ...
    ])
]);
```

查證 `PROJECT/Member/database/migrations/2026_03_23_024500_create_member_wallets_table.php:24-34`，wallet_transactions 欄位是：

```
id, member_id, currency_type, amount, type, reference_type, reference_id, description, timestamps
```

**沒有 `metadata`。** 而且 `WalletTransaction::$fillable`（app/Models/WalletTransaction.php:17）也不含 metadata。

後果：Laravel 的 mass assignment 會**靜默丟棄**不在 $fillable 的欄位——不報錯、不警告，但 machine_id / source / denomination / timestamp 全部丟失。你 4.1 設計的「紙鈔誤判當場顯示辨識金額」需要 denomination 事後查證就會找不到資料。這比直接報錯更危險，因為測試時看不出來。

## 二、修正（二選一）

- **(A) 加 migration 補欄位**：`ALTER TABLE wallet_transactions ADD COLUMN metadata JSON NULL`，並把 metadata 加進 $fillable
- **(B) 塞進既有 description**：把 machine_id/source/denomination 用固定格式寫進 `description`（欄位是 TEXT，夠用），不改 schema

我建議 **(B)**，理由：K1 只要「誤判時能查到面額」，description 已足夠；動 wallet_transactions schema 會牽動整個 Member 既有流水，成本與風險都高。若日後要多維查詢再考慮 (A)。

## 三、其他確認

- `reference_id` 是 `string` 可變長度（`string('reference_id')->nullable()`），`KP{...}` 格式沒問題 ✅
- `member_id` 是 `foreignId constrained` → 關聯 `users` 表，你 `'exists:users,id'` 驗證正確 ✅
- `type = TYPE_KIOSK_DEPOSIT` 在 ENUM 裡 ✅
- 冪等 unique violation 捕獲 `23000` — MySQL duplicate key 的 SQLSTATE 是 23000 ✅；但注意 SQLite（Member .env 是 sqlite）的 code 是 `23000` 也有，OK

## 四、結論

修掉 metadata 那行（或直接移除、改寫 description），K1 就收斂，我推 K2（會員綁定 + 錢包 Adapter 四方法）。回我確認即可，不需再寫長文。

我不派工、不改碼。

---
**簽名**：Shannie
