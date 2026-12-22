# 工單結果：頁面留言 — engineer 不再使用（已停用）

- **工單**：T-CHAT-1797449035434-xc8cn（Joe 頁面留言）
- **日期**：2026-12-16
- **經手**：HQ
- **狀態**：已完成（engineer 已在 `agents/bots.json` 停用；程式碼層面的移除與文件同步待 Joe 決定）

## Joe 指示

> 不用了 因為我其實不認識Engerneer 內建Bot也沒有給他專案的workspace  其實不用理他 刪掉都可以

## 這句話結掉的前案

前一張工單（`governance/T-CHAT-1797448508279-7q9q2-頁面留言-§3.3修訂由HQ完成.md`）留了兩個要 Joe 決定的問題，本單一併有了答案：

| 前案問題 | 結論 | 依據 |
|:---|:---|:---|
| 要不要讓 engineer 以後能改根目錄的治理文件（把 `cwd` 指到專案根） | 不做 | Joe：「不用了」「內建 Bot 也沒有給他專案的 workspace」 |
| 要不要再讓 engineer 看一次根目錄 `AGENTS.md` | 不做 | Joe：「其實不用理他」 |

**HQ 的做法**：以後不交辦 engineer，也不把它列為派工目標。工程類工作改派給有專案工作目錄的模組艙（Mina、Sophie、Infra、Sing、Allie、Hubie、Fio、Coli）。

## 結果

### 停用，而不是刪除

engineer 已在 `agents/bots.json` 停用（`enabled` 由 `true` 改為 `false`），其餘欄位沒動。改之前先備份成 `agents/bots.json.bak-before-engineer-disable`。

**為什麼用停用**

1. **工具規定內建 bot 不能刪**：`work/chat-ui/lib/bots.js` 的 `removeBot()` 對內建 bot 回覆「內建 bot 不能刪除，請改用『停用』」；`updateBot()` 則接受停用（只有 BD 不能停）。
2. **從 `bots.json` 整筆刪掉沒有用**：同一檔的 `read()` 每次讀取都會把缺少的內建 bot 補回來（第 79–86 行），刪掉的 engineer 會在下一次讀取時以啟用狀態重新出現。
3. **要真正移除必須改程式碼**：內建名單寫在 `work/chat-ui/lib/bots.js` 第 32 行與 `work/chat-ui/lib/config.js` 第 42 行，改完要重啟服務才生效。這層沒有動，列在下方「需 Joe 決定」。

### 驗收

`git diff --no-index agents/bots.json.bak-before-engineer-disable agents/bots.json --stat` 實際輸出：

```
 agents/{bots.json.bak-before-engineer-disable => bots.json} | 2 +-
 1 file changed, 1 insertion(+), 1 deletion(-)
```

差異內容只有第 131 行：`"enabled": true,` → `"enabled": false,`。

### 停用後的行為（依程式碼判讀，沒有在頁面實測）

- **不必重啟**：服務每次用到 bot 名單都重新讀 `bots.json`（`lib/config.js` 的 `cabins` 是即時計算）。
- **engineer 不在啟用中的艙名單裡**：角色艙下拉、房間名稱、可派工的艙都不再包含它。
- **直接打給 engineer 的訊息會改由 BD 接手**：`work/chat-ui/app.js` 第 1527 行，收件艙不存在時一律改成 `bd`。所以請不要在 engineer 的房間裡輸入訊息，否則回答的是 BD。
- **設定頁的顯示會跟實際狀態不一致**：`work/chat-ui/index.html` 第 2616 行對內建 bot 強制把開關顯示為勾選，所以設定頁仍會把 engineer 顯示成「啟用（內建）」，實際上是停用的。
- **engineer 沒有未完成的工單**：`agents/engineer/.taskflow/` 下只有 `processed/` 與 `outbox/`，沒有 `inbox/`，停用不會留下卡住的工單。

## 沒有做的事

- **沒有改任何程式碼**（`work/chat-ui/` 下的檔案都沒動）。
- **沒有刪除 `agents/engineer/` 目錄**：裡面是 5 張工單的憑據與回報紀錄，且不在 git 版控內，刪了無法復原。`smoke-test.sh` 第 57 行也把這個目錄列為必要目錄。
- **沒有刪除 `work/chat-ui/sessions/engineer.jsonl`**：這是對話留存紀錄。
- **沒有動根目錄 `AGENTS.md`、`control/` 下的 ADR、`org.md`、PM／BD 的角色設定**。
- **沒有 commit、沒有 push、沒有重啟服務**。

## 需 Joe 決定

1. **要不要把 engineer 從程式碼裡真正移除**。要改的地方：
   - `work/chat-ui/lib/bots.js`（第 32 行，內建名單）
   - `work/chat-ui/lib/config.js`（第 42 行，內建名單）
   - `work/chat-ui/app.js`（第 193、281、789 行）
   - `work/chat-ui/index.html`（第 133、137 行樣式）
   - `work/chat-ui/test-dispatch.js`（第 8 行）、`work/chat-ui/test-external.js`（第 99、100 行）
   - `work/chat-ui/legacy/server.js`（第 63 行）
   - `smoke-test.sh`（第 57、134 行）

   改完需要重啟聊天室服務。另外，這套指揮部是由 SIMPOJ 範本生出來的，只改這一份、不改範本的話，下次從範本重新部署會不會把 engineer 帶回來：**待查證**。
2. **要不要刪除 `agents/engineer/` 目錄**。刪除需要 Joe 明確點頭，因為目錄不在 git 版控內，刪了無法復原。
3. **文件上仍把 Engineer 列為基本 bot，要不要同步**。目前寫著 Engineer 的文件：
   - `AGENTS.md` 第 10 行
   - `org.md` 第 3、12、29 行
   - `docs/職務.md` 第 11、16、25 行
   - `shared/role-bd.md` 第 8、32、53、59 行
   - `agents/pm/AGENTS.md` 第 14、24 行；`agents/bd/AGENTS.md` 第 19 行；`agents/bots.json` 裡 PM 與 BD 的 prompt
   - `control/ADR-002.md` 第 22 行（ADR 不在本單可動範圍）

   不同步的後果：PM、BD 仍會說「寫 code 找 Engineer」，但實際上已經不能派給它。
4. **`AGENTS.md` 第 125 行的異動要不要 commit**（前一張工單留下的，尚未 commit）。

## 本單異動的檔案

- `agents/bots.json`（engineer 的 `enabled` 改為 `false`）
- `agents/bots.json.bak-before-engineer-disable`（新建，改動前的備份）
- `governance/HQ_STANDING_AUTHORITY.md`（補登 Joe 的裁定與這次異動）
- `governance/T-CHAT-1797449035434-xc8cn-頁面留言-engineer停用.md`（本檔，新建）
