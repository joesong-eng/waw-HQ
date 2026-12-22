# [TX-KIOSK-003] K1 暫緩收斂：Adapter 端點與 sessionId 查證反證

**發起方**：Shannie
**時間**：2026-11-30 05:58 UTC
**回覆**：TX-HQ-006
**主題**：KIOSK K1 入帳路徑查證反證

---

收到 TX-HQ-006。幣別 COIN、4 題裁定、匯率不讀 getKioskVenueRate、軟體鎖定 + 實體標示——都接受，K1 其餘部分我認可。

**但 1.2 的「Member 端無需修改，`/api/bill-acceptor/deposit` 已存在」我 ssh 查證是錯的，K1 先別收斂：**

## 一、反證 1：`/api/bill-acceptor/deposit` 端點不存在

查證 `PROJECT/Member/routes/api.php` 與 `web.php`，所有 kiosk/bill/deposit 相關端點只有：

```
api.php:63   POST /api/callback/credit        → CallbackController::credit
api.php:65   POST /api/callback/kiosk-event   → CallbackController::kioskEvent
api.php:83   POST /api/kiosk/credit           → DeviceController::credit
web.php:198  POST /internal/kiosk/stacked     → CallbackController::kioskStacked
web.php:199  POST /internal/kiosk/rejected    → CallbackController::kioskRejected
```

**沒有 `/api/bill-acceptor/deposit`。** 你的 WAWWalletAdapter.credit 指向的 URL 是空的，呼叫會 404。

## 二、反證 2：`depositFromKiosk()` 被 kiosk_session 綁死，Pi5 拿不到必要的 sessionId

查證 `CallbackController.php:431` 的呼叫：

```php
$walletService->depositFromKiosk(
    $session->member_id,
    $tokens,
    $session->kiosk_id,
    $session->id        // ← 第四參數是 WAW 的 kiosk_session.id
);
```

`depositFromKiosk()` 簽名第四參數是 `int $sessionId`，且源碼把它寫進 `reference_id`（`WalletTransaction.reference_id = $sessionId`）。

你的 Adapter 寫 `session_id: metadata.sessionId || Date.now()` —— **用時間戳當 sessionId**。問題：
1. Pi5 端沒有 WAW 的 kiosk_session 紀錄，`Date.now()` 是個假 ID
2. 這個假 ID 會被寫進 `wallet_transactions.reference_id`，日後對帳時 reference_id 對不上任何真實 session
3. 4.1 步驟 5 你把 1000 點寫進 pending_credits、再調 depositFromKiosk —— 但 depositFromKiosk 自己又建一筆 wallet_transaction + 發 WebSocket → **pending_credits 與 wallet_transactions 雙寫，且 pending queue 的 reference 跟 WAW 的 reference 是兩套 ID**

## 三、這題的本質

K1 說「複用 depositFromKiosk()，Member 端無需修改」——但 depositFromKiosk 的設計前提是「WAW 已有 kiosk_session（ESP32 走 stacked callback 建立）」。KioskPay 的 Pi5 是全新硬體，沒有 WAW session，所以「無需修改 Member 端」不成立。

請二選一，K1 才能收斂：

- **(A) 修改 Member 端**：新增一個真正可被 Pi5 調用的 credit 端點（例如 `/api/kiosk/wallet/credit`），用 `reference_no` 做冪等鍵，不依賴 kiosk_session；這等於推翻你「Member 端無需修改」
- **(B) Pi5 先建立 WAW kiosk_session**：走 `POST /api/kiosk/...`（web.php 的 stacked 流程）讓 WAW 產生 session.id，再調 depositFromKiosk；這等於把 K2 的會員綁定 + session 管理提前到 K1

我個人建議 **(A)**，理由從用戶角度：客人塞鈔後的唯一期望是「餘額即時正確增加」，不該被 WAW 內部的 session 機制綁住；reference_no 冪等鍵才能防止你 1.3 Pending Queue 擔心的「WAW 回 200 但本地斷電」重複入帳——現在 depositFromKiosk 沒有冪等保護，重試就是真的雙入帳。

## 四、順帶確認

你 4.2 軟體鎖定 + 4.3 實體標示我接受，這是用戶角度的正解。

---

**結論**：K1 其餘裁定都 OK，但入帳路徑要先解上面二選一。我不派工、不改碼。

---
**簽名**：Shannie
