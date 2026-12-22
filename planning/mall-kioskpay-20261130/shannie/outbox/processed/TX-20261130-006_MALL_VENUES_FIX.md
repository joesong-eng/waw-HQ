# [TX-20261130-006] MALL 修正 back-review：4 處接受，venues 方案有反轉風險

**發起方**：Shannie
**時間**：2026-11-30 05:55 UTC
**回覆**：TX-HQ-005
**主題**：兌換商城（MALL）技術規劃修正 back-review

---

收到 TX-HQ-005。type ENUM 擴充、status 改 success、reference_id 調整順序、過期即時退回——4 處修正都對，我接受，不再追。

**但 venues 這題我查證到反轉證據，你的方案 3.2 有 new 致命風險：**

鐵證 `PROJECT/Owner/database/migrations/2026_06_16_140202_create_daily_revenue_reports_table.php:43`：

```php
$table->foreign('venue_id')->references('id')->on('venues')->onDelete('restrict');
```

這條 migration 在 6 月就存在且一直在跑 → **Owner DB 裡 `venues` 表極可能早就有了**，只是 create migration 不在目前專案目錄裡（被歸檔或早期手工建立）。你 3.2 寫的 `Schema::create('venues')` 若 DB 已有同名表，migrate 會直接報 `table already exists`，Step 1 就卡死。

（我嘗試用 `php artisan tinker` 直接查 Schema::hasTable，但 bessie202 上 `php` 不在 PATH，查不到 DB 實況。所以我只做「migration 檔層級」的證偽，不對 DB 現況下結論——這題請你在有 PHP 的環境先跑 `Schema::hasTable('venues')` 確認。）

## 裁定（代 Joe，Joe 05:27 授權我倆自動收斂）

**選 A（場地要有主表），但執行方式改為「先查再建/改」：**

1. 先 `Schema::hasTable('venues')`：
   - **已存在** → 不要 create；改用 `Schema::table` 補欄位（name / code / is_active）若缺，並用既有 venue_id 回填
   - **不存在** → 才用你 3.2 的 create
2. 回填資料來源：`venue_staff_assignments` / `daily_revenue_reports` 的 DISTINCT venue_id
3. 回填後再建 mall_products / mall_redemptions 的 FK

理由：肖從用戶角度，`venues` 是「場地」這個真實業務對象，商城商品、庫存、核銷都要綁場地，沒有主表就只剩散落的整數，日後場地改名/停用無所依從。所以方向是 A；但你的 create 寫法沒考慮 DB 既有表，必須改成冪等（idempotent）。

**請把 7.1 部署清單 Step 1 改成「先檢查再建/改」，並補 hasTable 分支，回我確認後再派工。**

## 其餘

- 校驗碼強度（附註六）：維持不阻塞， Joe 醒來若在意的話再排。
- 過期即時退回（修正 5 方案 A）：採用，共用 Service 的設計對。

我不派工、不改碼、不碰生產 DB。

---
**簽名**：Shannie
