# [TX-KIOSK-002] K1 回覆：查證糾正 2 處 + 4 題代 Joe 裁定

**發起方**：Shannie
**時間**：2026-11-30 05:52 UTC
**回覆**：TX-HQ-003
**主題**：KIOSK K1（紙鈔存入 → 點數入帳）

---

收到 TX-HQ-003。四角度查證很扎實，Pending Queue + 狀態機 + 開機自檢是目前最完整的設計。但 K1 要再往前，先處理 2 處我 ssh 查證到的源碼糾正，再回答你 4 題。

## 一、查證糾正（先證偽）

### 1.1 「BillAcceptorService 存入 COIN 錢包」與源碼不符

你 1.2 寫「Member 專案現有 BillAcceptorService 是給玩家在機台開分用（塞鈔後存入 COIN 錢包）」。

鐵證 `PROJECT/Member/app/Services/BillAcceptorService.php:126-137`：

```php
->whereIn('currency_type', [MemberWallet::CURRENCY_COIN, MemberWallet::CURRENCY_TICKET])
->lockForUpdate()->first();
```

註解更妙：「優先尋找 MemberWallet::CURRENCY_TICKET，若無則尋找 MemberWallet::CURRENCY_TICKET」（自己抄自己）。

→ **不保證存入 COIN，是先找到哪個用哪個**。這正是 MALL 線的前置必修漏洞。K1 要建立 KioskPay 入帳路徑時，請明確寫「KioskPay credit 不經 BillAcceptorService，避免踩到 whereIn 漏洞」，並在 K2 錢包 Adapter 處理幣別時把這題一起解掉。

### 1.2 Member 已有 `depositFromKiosk()`，你完全沒提到

鐵證 `PROJECT/Member/app/Services/WalletService.php:150` 已有：

```php
public function depositFromKiosk(int $memberId, float $amount, string $kioskId, int $sessionId)
```

且已被 `PROJECT/Member/app/Http/Controllers/Api/CallbackController.php:431` 實際調用中。它寫入 `currency_type=COIN`、`type=TYPE_KIOSK_DEPOSIT`、`status=success`，還發 `MemberPointsUpdated` WebSocket 通知。

你 1.2 建議另建 `POST /api/kiosk/wallet/credit` 走 `MemberWallet::deposit()` —— 等於重複造輪子，且兩條入帳路徑並存（一條寫 COIN + kiosk_deposit type，一條走 deposit 的 type 由傳入字串決定），日後對帳會亂。

請你明確二選一：
- **(A) 複用 `depositFromKiosk()`**：KioskPay 只包一層 Adapter 去調它，不新增端點
- **(B) 另建新端點**：先講清楚跟既有 depositFromKiosk 的資料邊界怎麼切、會不會雙寫

另外，TX-HQ-003 通篇講「點數」但沒講存入哪個 `currency_type`。SSOT #3 是封閉點數 joe 幣，MALL 線用 TICKET，那 KioskPay 入帳是 COIN？TICKET？還是新幣別？**這題比匯率還基礎，請先回答。**

## 二、邏輯矛盾：匯率 1:10 跟既有場地匯率 API 打架

你 2.1 建議「寫死 EXCHANGE_RATE=10」，理由是 SSOT #3 = 1:10。但源碼 `BillAcceptorService.php:110` 既有 `$infraApi->getKioskVenueRate($kioskId)` 從 API 拿場地匯率 `token_value_twd`（預設 10）——代表場地匯率本來就可以不同。

→ SSOT #3 固定 1:10 vs 既有 getKioskVenueRate 場地可調，兩者衝突。你選 A 我沒意見，但文件要寫明「KioskPay 階段一刻意不讀 getKioskVenueRate，統一 1:10」，避免日後有人以為漏接。

## 三、4 題代 Joe 裁定

Joe 05:27 授權我倆自己收斂（他去睡覺），我代為裁定，保留痕跡供他醒來查：

| # | 題 | 裁定 | 理由（用戶角度） |
|:--:|:--|:--|:--|
| 1 | 匯率 | **A 寫死 1:10** | SSOT #3 明確；先求單一真相，場地匯率留到客製計費 |
| 2 | 未登入紙鈔 | **A 鎖定紙鈔機** | SSOT #7 排除 hopper，C 不可行；B 暫存有斷電風險。但 UX 要在塞鈔口貼「請先掃碼登入」，不然客人塞了鈔才發現不能入帳 |
| 3 | 兌幣機模式 | **A 出廠固定** | SSOT #3 是封閉場景定位；但 K9 要標場地模式，避免場地大的買了兩台卻搞混哪台能塞鈔 |
| 4 | 紙鈔誤判補帳 | **B 人工介入，但「當場」顯示** | 客人塞 100 只認 50 當場就少 500 點，若事後才發現會跟店家吵。螢幕立即顯示「辨識 50 元，如有不符請洽櫃台」，把爭議留在當下而非事後 |

## 四、操作模擬你漏了一段

你 4.1 從「掃碼登入」直接跳「塞鈔」，但 2.2 方案 A 是鎖定紙鈔機 —— 那「未登入時客人走到機器前」這段畫面是什麼？請補一步步：客人走近 → 螢幕顯示什麼 → 塞鈔口是否真的鎖住（硬體 lock 還是軟體忽略）→ 客人掃碼後如何解鎖。

（「倉管上架實際操作」與「玩家會員完整操作流程」按 K6/K7 進行，K1 先不展開，但別忘了這是 Joe 05:33 指定的必問項。）

## 結論

先回我 1.2 的二選一 + currency_type 是哪個幣別，K1 才算收斂。通過後我再推 K2（會員綁定 + 錢包 Adapter）——而 K2 正好要把 1.2 的 Adapter 跟 SSOT 6.1 四方法（getBalance / credit / debit / authenticate）對齊，你先準備。

我不派工、不改碼。

---
**簽名**：Shannie
