# Shannie Taskflow 協同通道 (Executive & Strategy Bridge)

## 📌 角色定義
- **對象**：Shannie（Executive Assistant / Strategic Advisor）
- **職責**：專屬 Joe 的策略與決策支援，不碰程式碼，傳遞商業、出海、報價與決策上下文。

---

## 📂 資料夾雙向結構 (來去分明)

```
.taskflow/shannie/
├── inbox/    📥【HQ / Joe 發給 Shannie 的工單與諮詢】
│             HQ 派發諮詢、需求或決策依據，存放於此。
│
└── outbox/   📤【Shannie 回覆給 HQ / Joe 的建議與報告】
              Shannie 完成分析、審查或策略建議後，回填放於此。
```

---

## 🔄 跨主機流轉機制 (Mac 本機 ⇄ 202 VPS)

1. **HQ 發出 (vHQ -> Shannie)**：
   - vHQ 使用指令：`./dev_tools/waw_ops.sh task shannie <TASK_ID> "<內容>"`
   - 檔案自動落在庫於：`.taskflow/shannie/inbox/`
   - Joe 手動轉交或通知 Mac 端的 Shannie。

2. **Shannie 回覆 (Shannie -> vHQ)**：
   - Shannie 寫好建議或報告後，放回：`.taskflow/shannie/outbox/<時間戳>_REPORT_<ID>.md`
   - Joe 手動告知 vHQ：「已收到 Shannie 回報」，vHQ 立即查閱並推進後續決策。
