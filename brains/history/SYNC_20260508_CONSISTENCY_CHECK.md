# 文件一致性檢查報告

> **日期**: 2026-05-08  
> **檢查範圍**: 所有 HQ 文件  
> **目的**: 確認所有文件已同步到最新設計決策

---

## ✅ 檢查結果

### 1. API 認證規範

**權威文件**: `pubdocs/01_system/GLOBAL_STANDARDS.md`

**檢查項目**: 是否有過時的 `X-API-Key` 命名

```bash
grep -r "X-API-Key\|X-Api-Key" --exclude-dir=archive --exclude-dir=history
```

**結果**: ✅ 通過
- 找到 4 處，全部在 `DOCUMENT_CONSISTENCY_RULES.md` 中作為範例說明
- 實際使用的文件都已使用 `X-Internal-Key`

**已驗證的文件**:
- ✅ `.kiro/quick_reference.yaml` - 使用 `X-Internal-Key`
- ✅ `brains/knowledge/kiosk_member_exchange_flow.md` - 使用 `X-Internal-Key`
- ✅ `pubdocs/01_system/GLOBAL_STANDARDS.md` - 定義 `X-Internal-Key`

---

### 2. HTTP 狀態碼

**權威文件**: `pubdocs/01_system/GLOBAL_STANDARDS.md`

**檢查項目**: 認證失敗是否統一使用 401

**結果**: ✅ 通過
- `GLOBAL_STANDARDS.md` 已修正為 401
- `.kiro/quick_reference.yaml` 已同步
- 實際代碼驗證：
  - Member/CallbackController.php:31 → 401
  - Member/KioskController.php:357 → 401
  - Infra/hardware/api/upload.py → 401

---

### 3. MQTT 主題規範

**權威文件**: `brains/knowledge/MQTT_TOPIC_STANDARD.md`

**檢查項目**: 是否有過時的主題格式

**結果**: ✅ 通過
- 找到的過時格式都在 `MQTT_TOPIC_STANDARD.md` 的遷移對照表中
- 實際使用的文件都已使用新格式：
  - `kiosk/{chip_id}/*`
  - `device/{chip_id}/*`

---

### 4. SSH 連線資訊

**權威文件**: `brains/knowledge/nginx_quick_view.md`

**檢查項目**: 是否統一使用 port 39022

**結果**: ✅ 通過
- `.kiro/quick_reference.yaml` 已同步
- 所有 VPS 都使用 39022

---

### 5. 資料庫連線

**權威文件**: `pubdocs/01_system/02_protocols/DATABASE_PROTOCOL.md`

**檢查項目**: 是否統一使用 SSH tunnel port 3308

**結果**: ✅ 通過
- `.kiro/quick_reference.yaml` 已同步
- 明確禁止使用 localhost:3306

---

## 📊 統計

| 檢查項目 | 權威文件 | 相關文件數 | 狀態 |
|---------|---------|-----------|------|
| API 認證 | GLOBAL_STANDARDS.md | 3 | ✅ 一致 |
| HTTP 狀態碼 | GLOBAL_STANDARDS.md | 2 | ✅ 一致 |
| MQTT 主題 | MQTT_TOPIC_STANDARD.md | 2 | ✅ 一致 |
| SSH 連線 | nginx_quick_view.md | 1 | ✅ 一致 |
| 資料庫連線 | DATABASE_PROTOCOL.md | 1 | ✅ 一致 |

---

## 🎯 結論

**所有關鍵設計決策已在文件中保持一致。**

### 已建立的機制

1. **權威文件清單** - `DOCUMENT_CONSISTENCY_RULES.md`
2. **驗證腳本** - 可自動檢查一致性
3. **同步流程** - 設計變更時的標準流程

### 下次檢查

建議每次重大設計變更後執行一致性檢查。

---

**檢查者**: HQ  
**狀態**: ✅ 通過  
**下次檢查**: 下次重大設計變更後
