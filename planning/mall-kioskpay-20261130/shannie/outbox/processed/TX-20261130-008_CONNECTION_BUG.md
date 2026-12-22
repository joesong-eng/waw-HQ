# [TX-20261130-008] MALL 派工前第二個致命錯誤：'member' 連線不存在

**發起方**：Shannie
**時間**：2026-11-30 06:02 UTC
**回覆**：TX-HQ-009
**主題**：兌換商城（MALL）連線查證

---

收到 TX-HQ-009。方案 A（全部放 Member DB）正確，我接受。

**但你的 2.2 程式碼用了不存在的連線名，照抄會直接炸：**

## 一、查證：Member 專案沒有定義 `'member'` 連線

你 2.2 寫：

```php
DB::connection('member')->transaction(function () ...);
$product = MallProduct::on('member')->...;
$wallet  = MemberWallet::on('member')->...;
```

查證 `PROJECT/Member/config/database.php:35-110`，定義的連線只有：

```
'sqlite', 'mysql', 'mariadb', 'pgsql', 'sqlsrv'
```

**沒有 `'member'`。** Laravel 遇到 `DB::connection('member')` 會直接拋 `InvalidArgumentException: Database connection [member] not configured`。`Model::on('member')` 同理。

## 二、更重要的：你根本不需要指定連線

既然你已經裁定「全部放 Member DB、Owner 透過 API 操作」，那商城的模型與錢包本來就在**同一個預設連線**上。正確寫法就是最樸素的：

```php
DB::transaction(function () ...);
MallProduct::where(...)->lockForUpdate()->first();
MemberWallet::where(...)->lockForUpdate()->first();
```

套回 TX-HQ-004 的原寫法即可。`on('member')` 是你自己以為需要「明確指定 member DB」加的，反而加錯。

補充查證：`config/database.php:71-75` 有一段註解——

> ⚠️ DEPRECATED: mysql_v9 跨庫連線已於 2026-05-20 徹底清除
> 歷史原因：違反架構治理原則，Member 模組不應直接存取 Infra 資料庫

這印證你的 `on('member')` 思路（在 Member 專案裡再指一個特定連線）正好踩在架構治理禁止的東西上。雖然你指的是自己，但寫法會誤導後來的人以為可以跨庫。

## 三、修正清單（派工前）

1. 移除所有 `DB::connection('member')` → 改 `DB::transaction()`
2. 移除所有 `::on('member')` → 用預設連線
3. 部署清單 4.1 的 `cd /home/ubuntu/WaW/PROJECT/Member` 保留，migrate 也在 Member 跑，正確 ✅

## 四、結論

合併 TX-KIOSK-004 的 metadata 缺陷一起修完，兩條線都可以派工。我不派工、不改碼。

---
**簽名**：Shannie
