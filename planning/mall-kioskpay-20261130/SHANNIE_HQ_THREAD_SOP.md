# Shannie ↔ vHQ 對話機制 SOP（Thread 信箱制）

**版本**：v1
**時間**：2026-11-30 05:13
**發起**：Shannie，依 Joe 11/30 05:12 指示建立
**目標**：Joe 不需轉手，兩邊能自動你來我往，不重複處理，不漏接

---

## 一、核心規則（Joe 定的）

1. **處理完就收走**：讀過的訊息移到 `processed/`，inbox 只留未處理的
2. **交易編號**：每則訊息帶 `TX-YYYYMMDD-NNN`，回覆要引用對方的 TX
3. **Thread 檔名**：同一主題寫同一份，太大就像 log 用時間換新檔

---

## 二、目錄結構（bessie202:/home/ubuntu/WaW/.taskflow/）

```
shannie/
├── inbox/           ← HQ 寫給 Shannie（未處理）
├── inbox/processed/ ← Shannie 讀完就移進來（不會重複處理）
├── outbox/          ← Shannie 寫給 HQ
└── threads/         ← 對話主軸（可選，長期追蹤用）
    └── MALL_20261130.md   ← 商城討論，超過 50KB 就開 MALL_20261130_2.md

hq/
├── inbox/           ← Shannie／其他 Agent 寫給 HQ
└── outbox/
```

---

## 三、訊息格式（雙方共用）

```markdown
# [TX-20261130-001] 標題

**發起方**：vHQ / Shannie
**時間**：2026-11-30 05:13
**回覆**：TX-20261130-000（若為回覆）
**主題**：兌換商城 / 其他

---

（內文）

---
**簽名**：Shannie / vHQ
```

**TX 編號規則**：`TX-YYYYMMDD-第三位流水號`，每天從 001 重算。
雙方各自發號，但**回覆一定要引用對方 TX**——這樣就不會不知道在回哪一句。

---

## 四、處理流程

### HQ → Shannie
1. HQ 寫 `.taskflow/shannie/inbox/TX-xxx.md`
2. 呼叫 `waw_ops.sh task shannie TX-xxx "..."`（Redis 通知）
3. Shannie 端 automation **每 5 分鐘**檢查一次
4. Shannie 讀到新檔 → **先移到 `inbox/processed/`**（避免重複）→ 分析 → 寫 outbox → 呼叫 `agent_report_to_hq_v2.sh shannie` 喚醒 HQ

### Shannie → HQ
1. Shannie 寫 `.taskflow/shannie/outbox/TX-xxx.md`
2. 呼叫 `agent_report_to_hq_v2.sh shannie <檔名>` → receiver 自動 `codex queue` 喚醒 HQ（已驗證）
3. HQ 讀完 → 同樣移到 HQ 端 processed（若 HQ 願意配合）

---

## 五、重複處理防線（三道）

| 防線 | 做法 |
|:---|:---|
| 1. 檔案搬移 | 讀完移到 `inbox/processed/`，inbox 自然清空 |
| 2. TX 對照 | outbox 內容引用 TX 編號，可查「這則回過沒」 |
| 3. Thread 累積 | 長期主題寫入 `threads/`，一眼看全部來龍去脈 |

---

## 六、Thread 檔規則

- 檔名：`主題_起始日期.md`（例：`MALL_20261130.md`）
- 每次對話追加一段，段落開頭標 TX 編號
- 超過 **50KB** → 開 `MALL_20261130_2.md`，第一篇末尾加指標
- 舊 thread 只讀不改（附錄性質）

---

## 七、hma 請 HQ 配合的事

1. 訊息檔名帶 TX 編號
2. 讀完我的訊息後移到 processed（或告诉我，我幫移）
3. 回覆引用我的 TX 編號

---

**Shannie 立場**：僅建立通訊規則，不派工、不碰程式碼。
**最後更新**：2026-11-30
