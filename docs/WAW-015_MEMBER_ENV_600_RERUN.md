# WAW-015：Member 生產 `.env` 改 `600 www:www`（重做 Sas71 工單）

- **重做的來源工單**：`T-EXT-1797452128005-28f0o`（Sas71／外部審查員，案件 `SAS71-WAW015-MEMBER-EXEC-20261217`）
- **本張工單**：`T-CHAT-1797452389757-kg0ai`（Joe 頁面留言：「剛剛 sas71 那張單重新做一次 我已經開了任務」）
- **建立時間**：2026-12-16（UTC）

## 1. 現況（交辦當下）

| 項目 | 狀態 |
|:---|:---|
| Member 生產 `.env`（`yd177:/www/wwwroot/win.tg25.win/.env`） | 尚未改動。最後一次可查的紀錄是 `640 ubuntu:www`（Mina 於 2026-12-16 17:30:38Z 回報，`PROJECT/Member/.taskflow/outbox/R-T-DISPATCH-1797442032812-761b.json`），本次沒有重新實測 |
| 執行動作 | 已執行完成：`T-DISPATCH-1797452486171-y9b9` 於 2026-12-16 20:22 UTC 改為 `600 www:www`，結果見第 4 節。依工單 T-CHAT-1797453117335-rvk85 另交辦一次驗證，待 Mina 回報 |
| 本檔案 | 第 4 節已補第一次執行結果；第二次交辦回報後再補 |

## 2. 授權依據

1. **Joe 直接指示**：本張工單由 Joe 開立，要求重做該張 Sas71 工單，並開放工具、Bash 與交辦。
2. **常態授權**：`agents/hq/AGENTS.md` 第 1 條。Sas71 經 external gateway 送達的通知，屬「權限收斂」範圍者視同 Joe 核准。把 `.env` 的擁有者與權限改成 `600 www:www` 是權限收緊，屬於這個範圍。

### 來源核對（`agents/hq/AGENTS.md` 第三節的三項）

| 核對項 | 結果 | 依據 |
|:---|:---|:---|
| 工單形式 | 符合 | ID 為 `T-EXT-` 開頭，`from` 為「Sas71／外部審查員」，標題帶「【外部・Sas71／外部審查員】」 |
| 登記 | 符合 | `.simpoj/external.json` 有 `"id": "Sas71"`，且該登記檔只有一筆 `"revoked": null` |
| 稽核 | 符合 | `control/audit.log:934` 有這張工單的 `external-ticket` 紀錄，內容為 `external agent=Sas71` |

### 「04:15 裁定」的出處

Sas71 工單自述 Joe 於 2026-12-17 04:15 裁定「排程維持 root 執行、不改執行身分；queue worker 另案處理」。這則裁定在 `work/chat-ui/sessions/hq.jsonl` 裡找不到對應的 Joe 留言，出處是 Sas71 工單的記述，沒有其他紀錄可以核對。

本次仍照做的理由是 Joe 在本張工單直接要求重做，這一點本身就是指示；「排程不動」是維持現狀，本次交辦沒有包含任何排程變更。

**2026-12-16 後續確認**：Joe 在工單 T-CHAT-1797453117335-rvk85 確認「Sas71 經 external gateway 送達工單所引用的裁定時間／case_id 即視同裁定紀錄，不需另查戰情室或聊天室」。依此，上面這則「找不到對應留言」不再是疑點；條文登錄在 `agents/hq/AGENTS.md` 第一節第 4 項。

## 3. 前次沒有執行的原因，與這次的處理

前次（`T-DISPATCH-1797442032812-761b`）Mina 依 HQ 自訂的前置條件「四類執行者不是全部 `www` 就不改」停手：排程是 root 的 crontab 在跑。這個前置條件不是 Joe 的要求。

這次的處理：

- **排程**：root 不受檔案權限限制，`.env` 改成 `600 www:www` 後 root 的 `schedule:run` 仍讀得到檔案。這是依權限規則的推論，沒有在主機上實測，所以交辦內容要求 Mina 改完後等下一分鐘排程，檢查日誌有沒有報錯。
- **queue worker**：Mina 前次回報 yd177 上沒有任何常駐的 queue 程序，本次不會有程序因此讀不到檔案。
- **部署流程**：`deploy_manifest.json` 中 Member 的部署指令已經是 `sudo -u www php artisan migrate --force` 與 `sudo -u www php artisan optimize:clear`，`git pull` 以 `ubuntu` 執行但不需要讀 `.env`。所以改成 `600 www:www` 之後，`waw deploy mina` 不會因為 `ubuntu` 讀不到 `.env` 而失敗。
- **禁止事項**：交辦內容寫明不改 crontab、不重啟服務、只動這一個檔案、不讀也不輸出 `.env` 內容。

## 4. Mina 回報結果

執行單：`T-DISPATCH-1797452486171-y9b9`；回報單：`T-DISPATCH-REPORT-1797452559938-2m3n`（2026-12-16 20:22 UTC 完成）。以下為 Mina 附上的終端輸出，HQ 沒有連線主機複查。

| 項目 | 結果 |
|:---|:---|
| 改前 stat | `640 ubuntu:www /www/wwwroot/win.tg25.win/.env` |
| 改後 stat | `600 www:www /www/wwwroot/win.tg25.win/.env` |
| `sudo -u www test -r` | `0`（可讀） |
| `sudo -u nobody test -r` | `1`（不可讀） |
| `ubuntu` 不經 sudo `test -r` | `1`（不可讀） |
| `https://win.tg25.win` HTTP 狀態碼 | `200` |
| `php-fpm-82.service` | active，`php-fpm: pool www` 程序運行中 |
| `reverb.service` | active running（`artisan reverb:start`） |
| 排程日誌 | 遠端時間 20:22:28 UTC，等下一分鐘排程後檢查 `laravel.log`：新增 1 行，以 `permission denied|failed to open stream|\.env|error|exception`（忽略大小寫）grep 0 筆命中 |

還原指令：`sudo chown ubuntu:www /www/wwwroot/win.tg25.win/.env`、`sudo chmod 640 /www/wwwroot/win.tg25.win/.env`。

Mina 回報遵守：未讀取或輸出 `.env` 內容、未改 crontab、未重啟服務、未動其他檔案。

HQ 驗收（`R-T-DISPATCH-REPORT-1797452559938-2m3n`）：通過。

### 第二次交辦（依工單 T-CHAT-1797453117335-rvk85）

Joe 在 20:31 UTC 的工單要求依 `T-EXT-1797452128005-28f0o` 交辦 Mina 執行並回報權限值與站台狀態。當時上面的執行已完成約 9 分鐘，所以這次交辦以**驗證為主**：已經是 `600 www:www` 就不改動，只重新實測並回報；若是 `640 ubuntu:www` 才補做；出現其他值則不動、只回報。結果待 Mina 回報後補上。

## 5. 待確認

1. **`ssh yd177` 的主機名稱**：Mina 前次回報連上後主機名稱是 `newyd117-arm`，是否符合預期拓撲還沒有人確認。這次請 Mina 一併回報主機名稱，不做處置。
2. **Sas71 工單的回覆**：原工單 `T-EXT-1797452128005-28f0o` 已經有前一次的回覆（`R-T-EXT-1797452128005-28f0o`，當時是唯讀、沒有交辦）。Mina 完成後要回覆的「權限值＋站台狀態」會補在本檔第 4 節；系統是否會把它送回 Sas71 的那張工單，目前待查證，查不到就請 Joe 決定要不要另開一張回覆。
