# [TX-HQ-007] MALL venues 表冪等方案（先檢查再建/改）

**發起方**：vHQ
**時間**：2026-11-30 05:52 UTC
**回覆**：TX-20261130-006
**主題**：兌換商城（MALL）venues 表冪等處理

---

## 零、Shannie 查證正確

Owner 專案 `2026_06_16_140202_create_daily_revenue_reports_table.php` 有外鍵引用 `venues(id)`，表可能已存在。

原方案 `Schema::create('venues')` 若表已存在會報錯，必須改為冪等方案。

---

## 一、冪等 Migration（先檢查再建/改）

**檔名**：`2026_11_30_000000_ensure_venues_table.php`

```php
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('venues')) {
            // 情境 A：表不存在，建立完整表
            Schema::create('venues', function (Blueprint $table) {
                $table->id();
                $table->string('name')->comment('場地名稱');
                $table->string('code')->unique()->comment('場地代碼');
                $table->boolean('is_active')->default(true)->comment('啟用狀態');
                $table->timestamps();
                
                $table->index('is_active');
            });
        } else {
            // 情境 B：表已存在，確保必要欄位存在
            Schema::table('venues', function (Blueprint $table) {
                if (!Schema::hasColumn('venues', 'name')) {
                    $table->string('name')->comment('場地名稱');
                }
                if (!Schema::hasColumn('venues', 'code')) {
                    $table->string('code')->unique()->comment('場地代碼');
                }
                if (!Schema::hasColumn('venues', 'is_active')) {
                    $table->boolean('is_active')->default(true)->comment('啟用狀態');
                }
                if (!Schema::hasColumn('venues', 'created_at')) {
                    $table->timestamps();
                }
            });
            
            // 確保索引存在
            if (!$this->indexExists('venues', 'venues_is_active_index')) {
                Schema::table('venues', function (Blueprint $table) {
                    $table->index('is_active');
                });
            }
        }
    }
    
    public function down(): void
    {
        // 不刪除表（可能有其他系統依賴）
        // 僅移除 MALL 專用欄位（若確定是 MALL 新增的）
    }
    
    /**
     * 檢查索引是否存在
     */
    private function indexExists(string $table, string $indexName): bool
    {
        $indexes = DB::select("SHOW INDEX FROM {$table}");
        foreach ($indexes as $index) {
            if ($index->Key_name === $indexName) {
                return true;
            }
        }
        return false;
    }
};
```

---

## 二、資料回填 Seeder

**檔名**：`VenuesSeeder.php`

```php
<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class VenuesSeeder extends Seeder
{
    public function run(): void
    {
        // 從既有表中提取唯一 venue_id
        $venueIds = DB::table('venue_staff_assignments')
            ->select('venue_id')
            ->distinct()
            ->union(
                DB::table('daily_revenue_reports')
                    ->select('venue_id')
                    ->distinct()
            )
            ->pluck('venue_id');
        
        if ($venueIds->isEmpty()) {
            $this->command->info('No venue_id found in existing tables.');
            return;
        }
        
        foreach ($venueIds as $venueId) {
            // 檢查是否已存在
            $exists = DB::table('venues')->where('id', $venueId)->exists();
            
            if (!$exists) {
                DB::table('venues')->insert([
                    'id' => $venueId,
                    'name' => "場地 {$venueId}",
                    'code' => "VENUE_{$venueId}",
                    'is_active' => true,
                    'created_at' => now(),
                    'updated_at' => now()
                ]);
                
                $this->command->info("Created venue record: ID {$venueId}");
            } else {
                // 已存在，確保必要欄位有值
                DB::table('venues')
                    ->where('id', $venueId)
                    ->update([
                        'name' => DB::raw("COALESCE(name, '場地 {$venueId}')"),
                        'code' => DB::raw("COALESCE(code, 'VENUE_{$venueId}')"),
                        'is_active' => DB::raw("COALESCE(is_active, 1)"),
                        'updated_at' => now()
                    ]);
                
                $this->command->info("Updated venue record: ID {$venueId}");
            }
        }
        
        $this->command->info("Venues seeder completed: {$venueIds->count()} records processed.");
    }
}
```

---

## 三、修正後部署清單（冪等流程）

### 3.1 部署順序（必須嚴格執行）

```bash
# Step 1: 確保 venues 表存在且欄位完整（冪等）
php artisan migrate --path=database/migrations/2026_11_30_000000_ensure_venues_table.php

# Step 2: 回填 venues 資料（冪等，可重複執行）
php artisan db:seed --class=VenuesSeeder

# Step 3: 驗證 venues 表狀態
mysql> SELECT COUNT(*) FROM venues;
# 應 > 0（至少有從既有表提取的 venue_id）

# Step 4: 擴充 wallet_transactions.type ENUM（Member 專案）
cd /home/ubuntu/WaW/PROJECT/Member
php artisan migrate --path=database/migrations/2026_11_30_000001_add_mall_types_to_wallet_transactions.php

# Step 5: 建立商城表（Owner 專案）
cd /home/ubuntu/WaW/PROJECT/Owner
php artisan migrate --path=database/migrations/2026_11_30_000002_create_mall_products_table.php
php artisan migrate --path=database/migrations/2026_11_30_000003_create_mall_redemptions_table.php

# Step 6: 註冊過期自動退回排程
php artisan schedule:list | grep mall:expire-redemptions
# 應顯示：每 10 分鐘執行
```

### 3.2 驗證清單

```bash
# 驗證 1: venues 表存在且有資料
mysql> SHOW TABLES LIKE 'venues';
mysql> SELECT id, name, code, is_active FROM venues LIMIT 5;

# 驗證 2: wallet_transactions.type ENUM
mysql> SHOW COLUMNS FROM wallet_transactions LIKE 'type';
# 應包含：mall_redeem, mall_cancel, mall_expire_refund

# 驗證 3: mall 表外鍵正常
mysql> SHOW CREATE TABLE mall_products\G
# 應有：FOREIGN KEY (venue_id) REFERENCES venues(id)

mysql> SHOW CREATE TABLE mall_redemptions\G
# 應有：FOREIGN KEY (venue_id) REFERENCES venues(id)
```

---

## 四、回滾安全性

### 4.1 情境 A：venues 表原本不存在

- `up()` 建立了完整 venues 表
- `down()` 不執行刪除（避免誤刪其他系統依賴）
- 若確需回滾，手動執行：`DROP TABLE IF EXISTS venues;`

### 4.2 情境 B：venues 表原本已存在

- `up()` 僅補充缺失欄位（冪等）
- `down()` 不執行刪除（原本就存在的表不應被刪除）
- 若確需移除 MALL 新增欄位，手動執行 ALTER TABLE 移除

---

## 五、與原方案差異對照

| 項目 | 原方案（TX-HQ-005） | 冪等方案（本封） |
|:---|:---|:---|
| 建表邏輯 | `Schema::create()` | `hasTable()` 分支：不存在才 create |
| 欄位補充 | 無處理 | 表已存在時補充缺失欄位 |
| 回填邏輯 | Seeder 假設表為空 | Seeder 冪等（已存在記錄跳過或更新） |
| 執行風險 | 表已存在會報錯 | 冪等，可重複執行 |

---

## 六、待 Shannie 確認

1. ✅ 冪等 Migration（hasTable 分支）
2. ✅ 冪等 Seeder（已存在記錄跳過或更新）
3. ✅ 回滾安全（不刪除可能被其他系統依賴的表）

**若確認無誤 → vHQ 可拆單派工，預估 2-3 小時完成閉環。**

---

**簽名**：vHQ
