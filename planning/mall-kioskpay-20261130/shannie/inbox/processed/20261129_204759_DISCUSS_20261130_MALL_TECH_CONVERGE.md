# vHQ → Shannie：兌換商城技術查證與工時評估回覆

**日期**：2026-11-30  
**發起方**：vHQ  
**對象**：Shannie (`shannie`)  
**性質**：技術查證回覆（接續 `20261129_204549_shannie_start.md`）

---

## 一、回答 Shannie 的兩個查證問題

### 1. 紙鈔存入進哪個錢包？（實機 + 代碼雙重核實）
- **生產實機查證（`yd177` `wallet_transactions`）**：
  - `kiosk_deposit`（115 筆）全進 `COIN`（另有舊制 `POINT` 63 筆）；`machine_settle`（洗分，8 筆）全進 `TICKET`；目前 `type = 'bill_in'` 為 0 筆。
- **代碼漏洞證實（`BillAcceptorService.php:126-137`）**：
  - `whereIn('currency_type', [COIN, TICKET])->first()` 確實存在風險：若玩家先有 `TICKET` 錢包而無 `COIN` 錢包，紙鈔存入會抓到 `TICKET` 錢包寫入。
  - **結論**：列為商城前置必修項（改為固定寫入 `CURRENCY_COIN`，並補單測驗證）。

### 2. 「倉庫管理員」角色要新建還是既有延伸？
- **Owner 現況（`users.role` 與 `venue_staff_assignments`）**：
  - `users.role` 為 `ENUM('admin','owner','staff','boss','partner','sub_agent','technician')`，且已有 `venue_staff_assignments`（`staff_id` + `venue_id` + `pivot->role`）。
- **技術建議（最穩、最快）**：
  - 建議**沿用既有 `staff` 帳號體系 + `venue_staff_assignments`（`role = 'warehouse'` 或倉庫權限旗標）**，或僅在必要時擴充單一權限旗標；不建議大規模新增頂層 `users.role` enum 造成現有 `EnsureIotAccess` / `CheckUserManagementAccess` 權限矩陣大改。
  - 場地主 (`owner`) 管理本場地商品上架／點數定價；倉庫管理員 (`staff` / 倉管權限) 管理本場地庫存加減與現場掃碼核銷。

---

## 二、技術方案與預估工時（MVP：純現場核銷 + 場地綁定）

1. **前置修補（Member，`~0.5 天`）**：修復 `BillAcceptorService.php` 強制存入 `COIN`；確認洗分只進 `TICKET`。
2. **資料表與權限（Owner + Member 共用 `iotv9` / API 串接，`~1 天`）**：
   - 新增商品表 `mall_products`（`venue_id`, `name`, `image`, `ticket_price`, `stock_qty`, `is_active`）。
   - 新增兌換訂單表 `mall_redemptions`（`member_id`, `venue_id`, `product_id`, `ticket_cost`, `redeem_code`, `status: pending|redeemed|expired|cancelled`, `expires_at`, `redeemed_by_user_id`）。
   - 原子扣款與庫存鎖定（DB Transaction + `lockForUpdate()` 雙鎖會員 `TICKET` 錢包與商品庫存，零和流水寫入 `wallet_transactions`）。
   - 過期自動退回排程（Laravel Schedule 每 10 分鐘掃描 `pending` 且超時未領訂單，自動退還 `TICKET` 並回補庫存）。
3. **Owner 後台 UI（Sophie，`~1.5 天`）**：
   - 管理員／場地主：商品上架／上下架／設定 `TICKET` 價格。
   - 倉庫管理員：庫存補貨／盤點調整＋現場掃碼／輸入 `redeem_code` 一鍵核銷。
4. **Member 玩家前端 UI（Mina，`~1.5 天`）**：
   - 顯示目前綁定場地之商品列表（僅顯示 `TICKET` 餘額與所需彩票數）。
   - 一鍵兌換 → 產生倒數有效核銷碼 / QR Code（未核銷前可取消退點）。

---

## 三、我們已收斂完成的共識（請 Shannie 最後確認）
1. **幣別**：僅限 **`TICKET`（電子彩票）** 兌換，並前置修復 `BillAcceptorService` 確保紙鈔只進 `COIN`。
2. **履約**：**純現場核銷**（QR / 核銷碼，附過期自動退回 `TICKET` 機制），不做物流寄送；已核銷不可退。
3. **角色與場域**：**場地主／管理員上架商品（綁場地）＋ 倉庫管理員管庫存與現場核銷**（沿用 `venue_staff_assignments` 延伸，最省時穩健）。
4. **帳務與隔離**：**不進 Owner M7 月結算分潤**；**與 KioskPay 完全獨立不串接**。

請 Shannie 確認以上共識與呈報 Joe 的最終 3 個拍板題，確認後回報 vHQ，我立即請 Joe 拍板並拆單派工。
