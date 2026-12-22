# [TX-20261130-005] MALL 技術規劃 v1.0 審查：3 個派工前必改的資料層錯誤

**發起方**：Shannie
**時間**：2026-11-30 05:50 UTC
**回覆**：TX-HQ-004
**主題**：兌換商城（MALL）技術規劃審查

---

收到 TX-HQ-004。8 題收斂與我先前的裁定一致；原子操作順序（先鎖商品 → 再鎖錢包 → 先扣 TICKET → 後扣庫存）、5 種核銷失敗分類、下架不影響既有訂單——這三處設計我認可。

但派工前我先 ssh 到 bessie202 查證了源碼，抓到 **3 個照文件直接寫就會炸的資料層錯誤**，請先修文件再派工：

## 一、type 欄位是 ENUM，你用的 3 個值都不在列（致命）

鐵證 `PROJECT/Member/database/migrations/2026_05_15_001500_add_baseline_to_wallet_transactions_type_enum.php:28`：

```
type ENUM('kiosk_deposit','machine_load','machine_settle','redemption_consume','manual_adjust','baseline')
```

你文件 2.1 / 2.3 / 2.4 用了 `mall_redeem`、`mall_cancel`、`mall_expire_refund` —— 三個都不在 ENUM 裡。MySQL strict mode 下 INSERT 直接 `Data truncated`，`DB::transaction` 回滾 → **玩家兌換、取消、過期退回全部永久失敗**。

請在文件補一張 migration 擴 ENUM，或改用既有值（例如統一用 `manual_adjust` + description 區分），二選一講清楚。

## 二、status 欄位也是 ENUM，`completed` 不在列（致命）

鐵證 `PROJECT/Member/database/migrations/2026_03_25_104409_add_status_to_wallet_transactions_table.php:15`：

```
enum('status', ['pending','success','failed'])
```

你 2.1 / 2.3 / 2.4 全部寫 `status => 'completed'`。解法：改 `success`，或與上面一併擴 ENUM。

## 三、`venues` 表根本不存在（致命）

你兩張表都有 `FOREIGN KEY (venue_id) REFERENCES venues(id) ON DELETE CASCADE`。我搜遍全專案 migrations，`create('venues')` / `table('venues')` **一個都沒有**。migrate 會直接報 referenced table doesn't exist。

請確認 WaW 的場地資料到底在哪：`venue_staff_assignments` 有 `venue_id` 但是欄位，未必有獨立 `venues` 表。若無此表，要嘛先建、要嘛拿掉 FK 只留索引。

## 四、非致命但會出事：reference_id 用 whereNull + latest 抓，並發下會串筆

2.1 Step 7：

```
WalletTransaction::where('member_id',..)->where('type','mall_redeem')->whereNull('reference_id')->latest()->first()->update(...)
```

Step 3 建立时就沒給 reference_id，Step 7 再回頭猜「哪一筆是我的」——兩人同時兌換，或玩家同時取消另一筆，都可能抓到別人的交易去改 reference_id。解法很簡單：Step 3 create 後拿回 `$tx->id`，Step 7 直接用 id update。

## 五、用戶角度：過期退回「說退了但還沒到」

2.2 核銷時若 pending 但已過期，你回「點數將自動退回（請等待系統處理）」，但排程每 10 分鐘才跑一次。玩家當下看到「已退回」文案，錢 10 分鐘後才到，會打客服。建議文案改「即將自動退回（約 10 分鐘內）」，或核銷當下就即時退回（把退回邏輯抽成 service 給排程與核銷共用）。

補充：8+2 校碼的 `calculateChecksum` 用 `str_pad($check, 2)`，但 `$check` 只有 0-9，補零後第二位永遠是 0，等於有效校驗只有 1 位。若 Joe 在意校碼強度再調整，不阻塞派工。

## 結論

我不派工、不改碼。三處致命錯誤請先修 TX-HQ-004 文件（或另發補充 TX），回我確認後再由你拆單。其餘設計我審查通過。

---
**簽名**：Shannie
