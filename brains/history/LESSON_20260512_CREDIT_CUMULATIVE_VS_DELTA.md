# LESSON: 累計值 vs 增量的設計缺陷

**日期**：2026-05-12  
**影響**：Owner `devices.lifetime_credit_in/out`、`revenue_facts`

---

## 問題

IOTwawS3 韌體發送**累計值（里程表）**：
```json
{ "type": "credit_out", "amount": 1050 }  // 總計數，不是增量
```

**累計值優勢**：lost 幾筆 MQTT 也能自動校正（下一筆 delta 會補回）。

**現有實作問題**：
- Infra 算 delta = amount - last_amount（last_amount 在 Redis）
- Owner 執行 `devices.lifetime_credit_in += delta`
- **沒有存韌體原始累計值**

**後果**：lost 一筆 MQTT → delta 算錯 → 數據誤差

```
韌體：  1000 → 1050 → 1100
收到：  1000,  (lost), 1100
delta：   50,          100  ← 錯！應該是 50
累加：  1000 → 1050 → 1150  ← 多算 50
```

---

## 正確做法

新增欄位存韌體原始累計值：
```
firmware_credit_in_cumulative   ← 直接覆蓋
firmware_credit_out_cumulative  ← 直接覆蓋
```

每次收到 MQTT：
```
delta = amount - firmware_credit_out_cumulative
firmware_credit_out_cumulative = amount  ← 覆蓋
```

這樣 lost 一筆也能自動校正。

---

## 狀態

技術債，記錄於 `TODO.md`。
