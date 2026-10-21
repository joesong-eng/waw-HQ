# LESSON: Alpine.js 陣列直接賦值不觸發響應式更新

**日期**：2026-05-26  
**來源**：INCIDENT_20260526_DEVICE_FIELDS_AUTO_RESET  
**發現者**：Sophie

---

## 問題

Owner 後台設備 Modal 儲存後，重新打開時欄位顯示舊值（空值）。

## 根本原因

Alpine.js v2 中，直接對陣列索引賦值**不會觸發響應式更新**：

```javascript
// ❌ 錯誤：不觸發 re-render
this.activeDevices[index] = result.data;
```

存檔後 device card 沒有更新，下次點擊時傳入 Modal 的仍是舊物件（含空值）。

## 正確做法

```javascript
// ✅ 正確：splice() 觸發響應式更新（v2/v3 均適用）
this.activeDevices.splice(index, 1, result.data);
```

## 適用範圍

- Alpine.js v2（直接賦值完全無效）
- Alpine.js v3（直接賦值在某些情況也可能失效）
- Vue 2（同樣問題，需用 `Vue.set()` 或 `splice()`）

## 記憶點

**陣列更新一律用 `splice(index, 1, newValue)`，不用 `array[index] = value`。**

---

*發現者：Sophie | 記錄者：HQ*
