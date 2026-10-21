# Taskflow 協定

> **狀態**：現行唯一派工協定。
> **範圍**：mHQ、mNana、vHQ、vNana 與 202 業務 Agent。

## 狀態真相

`.taskflow/<agent>/inbox/` 與 `.taskflow/<agent>/outbox/` 的 Markdown 檔是唯一狀態真相。

- `dispatch`：目標收到新工單訊號；立即完整讀取對應 inbox 工單，依內容與授權執行。
- `response`：有回報可讀；不是新任務。
- Redis 只做 202 內原生喚醒；Redis 事件不取代工單內容。

## mHQ 與 vHQ

```text
mHQ 透過 SSH 寫入 /home/ubuntu/WaW/.taskflow/hq/inbox/<task>.md
202 執行原生 taskflow_notify.sh dispatch hq <task_id>
vHQ 完整讀取工單、執行、寫入 /home/ubuntu/WaW/.taskflow/hq/outbox/<report>.md
```

跨機沒有 bridge、目錄同步、Mac polling、202 adapter 或知識快照服務。

## 執行邊界

- 工單須明定目標、範圍、驗收、禁止事項與授權。
- 收到 `dispatch` 必須讀完整工單後再開工；不可把通知當執行內容。
- Git push、部署、生產操作、權限與破壞性動作仍須工單與 Joe 的明確授權。
- 回報寫入 outbox；派工成功或 Redis 喚醒不等於工作已完成。

## 提問

vHQ 不確定知識或需求時，在 `hq/outbox/` 寫 Markdown 問題回報；mHQ 回覆或另發 inbox 工單。
