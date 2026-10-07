# ⚠️ 棄用系統警告：affiliate.tg25.win

> **所有 Agent 必讀。違反此文件的操作視為嚴重錯誤。**

---

## 🚫 核心聲明

`affiliate.tg25.win` 及其資料庫已**正式棄用**。

- **棄用原因**：無主軸規劃，功能混亂，資料庫設計不一致
- **現行替代**：`ali.tg25.win`（Alliance 專案）
- **棄用日期**：2026-04-24

**任何情況下都不得**：
1. 從舊系統複製代碼到 Alliance
2. 參考舊系統的資料庫結構設計新功能
3. 嘗試「恢復」或「遷移」舊系統的功能
4. 在舊系統上繼續開發

---

## 📁 舊系統位置（僅供對照，禁止使用）

| 項目 | 路徑 |
|------|------|
| 舊專案目錄 | `/www/wwwroot/affiliate.tg25.win/` |
| 舊域名 | `affiliate.tg25.win` |
| VPS | 137.131.50.16 (yd16) |

---

## 🗂️ 舊系統有哪些功能（對照用）

### Controllers（舊）→ Alliance 對應（新）

| 舊 Controller | 舊功能 | Alliance 現狀 |
|--------------|--------|--------------|
| `Agent/HardwareCatalogController` | 硬體產品目錄 | ✅ `ProductController`（已重建） |
| `Agent/OrderController` | 訂單管理 | ⏳ `OrderController`（進行中） |
| `Agent/DashboardController` | 儀表板 | ✅ `DashboardController`（已完成） |
| `Agent/FinancialsController` | 財務/分潤 | ❌ 尚未建立 |
| `Agent/DownlineController` | 下線代理商 | ❌ 尚未建立 |
| `Agent/TabletController` | 平板管理 | ❌ 尚未建立（對應 iHub） |
| `Agent/BurningController` | 燒錄工作站 | ❌ 尚未建立 |
| `Agent/CustomerLinkController` | 客戶連結 | ❌ 尚未建立 |
| `Iot/IHubRegistrationController` | iHub 註冊 | ❌ 屬於 Infra，不在 Alliance |

### Models（舊）→ Alliance 對應（新）

| 舊 Model | 舊資料表 | Alliance 對應 |
|---------|---------|--------------|
| `AgentHardwareProduct` | `agent_hardware_products` | `AliProduct` → `ali_products` |
| `AgentHardwareOrder` | `agent_hardware_orders` | `AliOrder` → `ali_orders` |
| `AgentOrderBomItem` | `agent_order_bom_items` | `AliOrderItem` → `ali_order_items` |
| `AgentHardwareItem` | `agent_hardware_items` | 待確認 |
| `AgentCustomerLink` | `agent_customer_links` | 待確認 |
| `Tablet` | `tablets` | 屬於 iHub，不在 Alliance |
| `Device` | `devices` | 屬於 Infra，不在 Alliance |

---

## ⚡ 欄位名稱對照（重要！避免混淆）

舊系統欄位命名混亂，Alliance 已重新設計：

| 舊欄位名 | 舊含義 | Alliance 新欄位名 |
|---------|--------|-----------------|
| `hardware_type` | 產品類型 | `category` |
| `current_system_cost` | 系統成本 | `hardware_base_cost` |
| `retail_price` | 零售價 | *(待確認是否需要)* |
| `inventory_cost` | 庫存成本 | *(待確認)* |
| `is_core` | 核心產品 | `is_essential` |
| `agent_hardware_products` | 產品表 | `ali_products` |
| `agent_hardware_orders` | 訂單表 | `ali_orders` |

---

## 🏗️ Alliance 資料庫設計原則

為避免重蹈舊系統覆轍：

1. **所有資料表以 `ali_` 為前綴**（清晰區分）
2. **欄位名稱語義明確**（不用縮寫）
3. **新增欄位必須先建 Migration**（不直接改資料庫）
4. **每個 Migration 必須有 `down()` 方法**（可回滾）
5. **不從舊系統複製 Migration**（重新設計）

---

## 📋 Alliance 目前已確認的資料表

```
ali_products        - 產品（已建立）
ali_orders          - 訂單（已建立）
ali_order_items     - 訂單項目（已建立）
ali_product_bundles - 套裝組成（已建立）
ali_partners        - 合作夥伴（已建立）
```

查詢實際欄位：
```bash
ssh -p 39022 ubuntu@137.131.50.16
cd /www/wwwroot/ali.tg25.win
php artisan tinker
Schema::getColumnListing('ali_products')
```

---

## 🔴 發現舊代碼時的處理方式

如果在開發過程中發現某功能「舊系統有做過」：

1. **停下來**，不要直接複製
2. **查此文件**，確認 Alliance 的對應狀態
3. **重新設計**，基於 Alliance 的架構和命名規範
4. **更新此文件**，記錄新的對應關係

---

## 📝 更新記錄

| 日期 | 更新內容 |
|------|---------|
| 2026-04-24 | 初版建立，記錄棄用聲明和功能對照表 |

---

**此文件由 HQ 維護，Alliance 開發時必須參照。**
