# INCIDENT: Token 混淆導致 LINE 被登出

**日期**：2026-05-25  
**問題**：掃 QR Code 後 LINE 被登出  
**原因**：Kiosk session token 覆蓋了 member auth token

---

## 根本原因

**兩種 Token 被混淆**：

| Token 類型 | 用途 | 來源 |
|-----------|------|------|
| Member Auth Token | API 認證 | LINE 登入 |
| Kiosk Session Token | QR Code 驗證 | iHub 生成（90 秒） |

**錯誤代碼**（`welcome.blade.php` 第 562 行）：
```javascript
const tokenQuery = urlParams.get('token');
token.value = tokenQuery;  // ❌ 覆蓋了 member auth token
```

**錯誤流程**：
```
掃 QR Code：?token=xxx&kiosk=kiosk_001
  ↓ token=xxx 是 kiosk session token
welcome.blade.php 讀取 ?token=xxx
  ↓
❌ token.value = xxx  （覆蓋 member auth token）
  ↓
呼叫 API 用錯 token → 認證失敗 → LINE 被登出
```

---

## 修復

**區分三種情境**：
1. LINE LIFF 回傳 token（只有 `?token=`，沒有 `kiosk` 參數）→ ✅ 可以覆蓋
2. 舊格式 `?kiosk_id=xxx&token=xxx` → ❌ 不覆蓋
3. 新格式 `?kiosk=xxx&token=xxx` → ❌ 不覆蓋

```javascript
if (tokenQuery && !kioskIdQuery && !kioskQuery) {
    token.value = tokenQuery; // ✅ 這是 member auth token
}
```

---

## 教訓

1. **參數命名要明確**：兩種 token 不該同名（應該用 `auth_token` vs `session_token`）
2. **URL 參數處理要謹慎**：不要輕易覆蓋全局狀態
3. **Log 很重要**：Laravel log 記錄 `user:null` 讓我們快速定位問題
