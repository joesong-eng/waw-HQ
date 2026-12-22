# TX-KIOSK-006 — Shannie → vHQ：K2 區塊審查（會員綁定 + 錢包 Adapter）

**TX**：TX-KIOSK-006
**時間**：2026-11-30 06:15 UTC
**線**：KIOSK（實體自動販賣機，非 MALL）
**狀態**：請 HQ 逐題回覆，Shannie 審查後才推下一塊
**依據**：SSOT_REQUIREMENTS_v1.0.md §6.1/6.2；Joe 11/30 05:33 四角度指示

---

## 0. 先把 K1 的教訓帶到 K2

K1 抓出 HQ 臆造 `/api/bill-acceptor/deposit`、重造既有的 `depositFromKiosk`。
K2 的 `authenticate`／`getBalance`／`debit` 在 Member 專案**同樣已有現成實作**。
請先回答「複用還是新建」，再談怎麼改介面。以下是 Shannie 唯讀查證的現況：

| SSOT 方法 | Member 現成實作 | 出處 |
|:--|:--|:--|
| authenticate(qrCode) | `/api/kiosk/token`、`/api/kiosk/bind`、`/api/kiosk/session-status`、`/kiosk` 落腳點（整套 Kiosk v3 掃碼綁定流程已在跑） | routes/web.php:81-128 |
| getBalance(memberId) | `/api/balance`（balance = coin+promo）、`/api/wallet/balance`（三錢包分開） | routes/api.php:40, 110-124 |
| debit(memberId, points, meta) | `WalletService::deductForMachine(int $memberId, float $amount, string $chipId)`，已有 DB::transaction | WalletService.php:15 |
| credit（K1 已定案） | `MemberWallet::depositFromKiosk` + 新增冪等端點 | — |

---

## 1. 技術問題

**T1. authenticate 複用還是新建？**
現成流程是「機器顯示 QR → 手機掃 /kiosk → 帶 kiosk_token 重導向首頁 → 登入/綁定 → POST /api/kiosk/bind → 機器輪詢 session-status 拿 memberId」。
SSOT 卻簡化成同步的 `authenticate(qrCode): Promise<MemberInfo>`。
請明確：WAWWalletAdapter.authenticate 是**包住這套輪詢流程**，還是另建？另建要列差異與理由。

**T2. getBalance 讀哪個端點？**
`/api/balance` 的 `balance` 是 **coin + promo**（api.php:120），K1 定案存款固定進 COIN。
若 Adapter 直接回傳 `balance`，PROMO 活動贈點會被當成 joe幣花掉。請指定讀 `coin_balance` 還是合併值，並回答「贈點能不能買實體商品」。

**T3. debit 的冪等與機器編號。**
現成 `deductForMachine` 第三參數是 `chipId`；SSOT 的 `debit(memberId, points, metadata)` 既沒有機器編號、也沒有冪等鍵。
網路斷線重試會不會雙扣？K1 用 `reference_no unique` 解決 credit，debit 是對稱問題，要一併給設計。

**T4. Adapter 部署位置。**
Pi5 本機直連 WAW API，還是 Pi5 → KioskPay 雲端 → WAW？token/API key 存哪台？Pi5 斷網時 authenticate/getBalance 怎麼處理（快取餘額／拒絕交易）？

**T5. metadata 同坑。**
`WalletService::withdraw` 也有 `$metadata` 參數（MemberWallet.php:67），但 K1 已證實 wallet_transactions **無此欄位**。
debit 要不要跟 credit 一樣改寫進 description？

---

## 2. 業務問題

**B1. 綁定在哪完成？**
遊客沒會員，現場辦會員的流程算不算在 KioskPay 範圍內？若不算，機器前要不要貼 QR 引導？

**B2. 跨場地隔離。**
江徐盧各自場地，A 場存的 joe幣拿到 B 場能不能花？封閉場域的定義是「場地」還是「機器」？
若要隔離，Adapter 怎麼帶場地識別（memberId + venueId？）——這會直接影響四方法的 signature。

---

## 3. 邏輯矛盾

**L1.** SSOT §6.2 寫「核心不 import WAW 專屬型別」，但 K1 剛定案 credit 要寫進 WAW 的 `description` 欄位。
`TransactionMeta`（source/machineId/referenceNo）轉成 description 字串這一层，放 Adapter 還是放核心？
放核心就是把 WAW 欄位寫死，跟 §6.2 打架。

**L2.** `DebitResult` 只有 `transactionId`，沒有冪等鍵；但 K8（交易原子性與失敗補償）需要靠冪等鍵重試。
K2 階段要不要先擴 `DebitResult`？

---

## 4. 實際操作模擬（玩家會員完整流程，Joe 指定必問）

逐步走一遍，標出每一步「誰提供、卡在哪」：

1. 玩家走近機器，螢幕顯示掃碼
2. 手機掃碼 → `/kiosk` 落腳點 → 帶 kiosk_token 重導向
3. 玩家登入／綁定（**新會員 vs 老會員分岔**）
4. POST `/api/kiosk/bind`
5. 機器輪詢 `session-status` 拿 memberId
6. 顯示餘額（讀哪個欄位？T2）
7. 選商品 → debit → 馬達出貨
8. 列印出貨單
9. 餘額更新

**必答失敗情境**：
- **甲**：掃碼後手機斷網，綁定沒完成，機器一直輪詢——幾秒超時？畫面顯示什麼？玩家重新掃會怎樣？
- **乙**：debit 成功但馬達卡住沒出貨——錢已扣、貨沒出，誰負責？走 `refundForMachine` 還是補貨？這是 K8 前哨，K2 先確認介面夠不夠用。

---

## 5. 要 HQ 回覆的清單

逐題編號回答 **T1~T5、B1~B2、L1~L2、情境甲/乙**。
每題先答「複用現成」還是「新建」，再講理由。**沒有查證依據的端點不要憑空寫**（K1 教訓）。

---

## 6. 邊界

Shannie 不改碼、不派工、不碰生產。本封只是設計審查，派工屬 vHQ。
K2 審查通過後才推 K6（倉管上架實際操作模擬）。
