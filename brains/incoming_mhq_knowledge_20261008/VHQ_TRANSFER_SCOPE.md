# vHQ 知識庫一次性移交規則

> **用途**：mHQ 完成明確廢棄內容整理後，將知識庫整包一次性複製到 vHQ 暫放區，供 vHQ 自行閱讀、蒸餾與建立其本機知識庫。不是同步、bridge、輪詢或快照服務。
> **原則**：mHQ 不替 vHQ 預先裁決一般歷史或領域內容；vHQ 不確定時透過 `.taskflow/hq/inbox/` 向 mHQ 詢問。

## 移交內容

- 整理後的 `brains/knowledge/` 全部內容，包括一般歷史、領域背景與參考資料。
- vHQ 先放在獨立暫放區，不覆蓋 vHQ 自己既有的知識。
- vHQ 完整閱讀後，擷取、改寫或建立它應保留的本機知識；暫放原包可在蒸餾驗收後依 Joe 決定刪除或保留。

## mHQ 整理時移出、不交付

- 明確標示為已棄用且會誤導執行的舊派工/自動化文件：Chat Bridge、Message Hub、Redis Pub/Sub、`hq_gateway.py`、`.taskbox`、`_agent`、舊 launchd 架構。
- 明確標為 superseded 的舊規格版本。
- 本機作業產物與任何憑證、設定秘密。

上述項目統一保存在 mHQ 的 `brains/retired_knowledge/`，不包含在移交來源。

歷史、完成紀錄、過渡背景、`07_archive_reference/` 不因名稱直接排除；是否保留由 vHQ 蒸餾時自行判斷。

## 唯一派工規則

```text
mHQ 寫入 /home/ubuntu/WaW/.taskflow/hq/inbox/
202 原生 Taskflow dispatch
vHQ 完整讀取工單、執行、寫入 .taskflow/hq/outbox/
```

知識包不觸發工作，也不取代工單。
