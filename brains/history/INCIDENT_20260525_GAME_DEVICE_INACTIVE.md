# INCIDENT: 遊戲機掃碼失敗 - 數據庫不一致

**日期**：2026-05-25  
**問題**：遊戲機掃碼顯示「機台錯誤」  
**原因**：Owner 和 Infra 連接不同數據庫，設備狀態不同步

---

## 根本原因

| 系統 | 數據庫 | Host | 設備狀態 |
|------|--------|------|---------|
| Owner | `iotwaw` | `129.153.116.174` (yd174) | `active` |
| Infra API | `iotv9` | `127.0.0.1` (infra) | `maintenance` |

**結果**：
- Sophie 在 `iotwaw` 改為 `active`
- Infra 查 `iotv9`，仍是 `maintenance`
- Infra API 回傳 `device not active`
- 用戶掃碼失敗

---

## 診斷過程

```bash
curl "https://api.tg25.win/api/device/by-node/device_002" \
  -H "X-API-Key: ***REMOVED***"
# 回應：{"detail":{"error":"device not active"}}
```

**對比**：
- ✅ 兌幣機掃碼正常
- ❌ 遊戲機掃碼失敗
- → 立刻測試 Infra API，發現 `device not active`

---

## 修復

Ina 在 Infra 本地數據庫修改：
```bash
ssh infra "mysql -h 127.0.0.1 -u iot_user -p iotv9 -e \"
UPDATE devices SET status='active' WHERE chip_id='3c0f02da358c';
\""
```

清除 Redis 緩存並重啟 Credit API。

---

## 教訓

1. **數據庫不一致是高風險問題**：Owner 和 Infra 應該連同一個數據庫
2. **錯誤訊息要明確**：「機台不存在或無法連線」無法判斷真正問題
3. **對比診斷法**：兌幣機可以 vs 遊戲機不行 → 立刻測試 Infra API

---

## 待解決

- [ ] 確認數據庫架構（為什麼有兩個數據庫？）
- [ ] 統一數據庫或建立同步機制
- [ ] 改進錯誤訊息（區分 404/422/500）
