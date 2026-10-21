# History 目錄整理總結

**日期**：2026-05-26  
**執行者**：HQ

---

## 整理原則

1. **精簡**：去掉廢話，保留核心教訓和規則
2. **合併**：同類文件不重複
3. **歸檔**：舊的 TASK、DAILY_LOG、CONSOLIDATION 移至 `archive/`
4. **刪除**：內容已在 steering 的文件直接刪除

---

## 執行結果

### 精簡的文件（保留核心）

| 文件 | 原大小 | 精簡後 | 核心內容 |
|------|--------|--------|---------|
| `INCIDENT_20260525_GAME_DEVICE_INACTIVE.md` | 冗長 | 簡潔 | 數據庫不一致問題 |
| `INCIDENT_20260525_TOKEN_CONFUSION.md` | 冗長 | 簡潔 | Token 混淆導致登出 |
| `LESSON_20260511_IHUB_BUILD_DEPLOY.md` | 冗長 | 簡潔 | iHub 必須 build + 驗證時間戳 |
| `LESSON_20260512_CREDIT_CUMULATIVE_VS_DELTA.md` | 冗長 | 簡潔 | 累積值設計缺陷 |

### 歸檔的文件（移至 archive/）

- `2026-04-14_architecture_refactor_log.md`
- `20260421_SUB_ENGINE_MIGRATION.md`
- `CLEANUP_20260424.md`
- `CONSOLIDATION_SUMMARY.md`
- `DAILY_LOG_20260514.md`
- `distillation.log`
- `OPTIMIZATION_SUMMARY.md`
- `punishment.log`
- `REORGANIZATION_SUMMARY.md`
- `TASK_20260424_161144_summary.md`
- `TASK_20260508_QUICK_REFERENCE_VERIFICATION.md`
- `TASK_20260514_GAME_V0_PROGRESS.md`
- `TASK_20260514_MINA_FAQ_RESOLUTION.md`
- `TASK_20260515_GAME_V0_E2E_TEST.md`
- `TASK_20260515_GAME_V0_FEASIBILITY_ASSESSMENT.md`
- `TASK_20260525_001_QRCODE_UNIFICATION.md`
- `hq_listener_alerts.md`

### 刪除的文件

- `LESSON_20260513_HQ_BYPASSED_AGENT_FLOW.md`（內容已在 `.kiro/steering/identity.md`）

---

## 整理後的目錄結構

```
brains/history/
├── archive/                    # 歸檔目錄
│   ├── (17 個舊文件)
├── INDEX.md                    # 索引（已更新）
├── INCIDENT_20260525_GAME_CREDIT_MQTT_TOPIC_MISMATCH.md
├── INCIDENT_20260525_GAME_DEVICE_INACTIVE.md
├── INCIDENT_20260525_TOKEN_CONFUSION.md
├── LESSON_20260511_IHUB_BUILD_DEPLOY.md
├── LESSON_20260512_CREDIT_CUMULATIVE_VS_DELTA.md
├── LESSON_20260513_QRCODE_BROKE_BILL_CHAIN.md
└── LESSON_20260525_HQ_DIAGNOSTIC_EFFICIENCY.md
```

**保留文件數**：8 個（含 INDEX.md）  
**歸檔文件數**：17 個  
**刪除文件數**：1 個

---

## 配套更新

### 1. INDEX.md
- 移除已歸檔和已刪除文件的索引
- 更新觸發條件和核心教訓
- 新增「自動載入」說明（diagnostic-rules.md）

### 2. .kiro/steering/diagnostic-rules.md
- 已建立診斷強制規則（自動載入）
- 核心原則：直接對比差異，真的無法解決才問用戶
- 5 分鐘規則：5 分鐘內找不到問題就重新審視方向

---

## 效果

- **可讀性提升**：去掉廢話，快速抓到重點
- **維護性提升**：文件數量減少，結構清晰
- **可用性提升**：INDEX.md 明確定義觸發條件，按需取用

---

*記錄者：HQ | 2026-05-26*
