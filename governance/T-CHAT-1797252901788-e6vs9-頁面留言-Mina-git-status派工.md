# Mina `git status --short` 派工記錄（T-CHAT-1797252901788-e6vs9）

- **身分**：HQ（總指揮）
- **日期**：2026-12-14
- **來源工單**：T-CHAT-1797252901788-e6vs9（Joe 頁面留言；標明前端勾選核准 Bash，Joe 明確核准 approved）
- **任務性質**：派工（DISPATCH）— 派 Mina 在其 cwd（`PROJECT/Member`）執行 `git status --short` 並回報
- **核准狀態**：本單 Joe 已核准 Bash；派出去的子單繼承核准

---

## 一、派工內容

| 項目 | 內容 |
|:---|:---|
| 承辦人 | Mina（Member 負責人） |
| cwd | `PROJECT/Member` |
| 動作 | 執行 `git status --short` |
| 回報要求 | 完整真實終端輸出（已修改／已暫存／未追蹤檔案），如實標註限制 |
| 邊界 | 只讀取、回報；不 commit／push、不改任何檔案、不碰 `.env`、不碰生產環境 |

---

## 二、HQ 動手前查證（如實）

1. 已讀取 `PROJECT/Member/AGENTS.md`（Mina 身分與 cwd 定義），確認承辦人 cwd 為 `PROJECT/Member`。
2. 查證既有派工／回報格式：讀取 `governance/T-CHAT-1797220125691-bssgr-Mina-git-status派工.md`（前次同類派工記錄）。
3. 本單核准 Bash，HQ 以**唯讀**方式試跑 `git -C PROJECT/Member status --short` 取得下列輸出，做為派工前現況查證；**此為 HQ 查證，不代替 Mina 的正式回報**，Mina 仍須於自身 cwd 執行並回報。

### HQ 核准 Bash 唯讀查證實測輸出

```
 M AGENTS.md
 M AI_CONTEXT.md
 M README.md
?? .taskflow/
?? AGENTS.md.bak-20261214
?? AI_CONTEXT.md.bak-20261214
?? README.md.bak-20261214
```

解讀（僅陳述事實，不擅自處置）：
- 已修改（未暫存）：`AGENTS.md`、`AI_CONTEXT.md`、`README.md` — 與前次 Mina 回報的 DOC-001 三檔修改一致。
- 未追蹤：`.taskflow/`、`AGENTS.md.bak-20261214`、`AI_CONTEXT.md.bak-20261214`、`README.md.bak-20261214` — 相較前次 Mina 回報新增，HQ 不判斷來源、不清理、不 commit。
- 本輸出為 `--short` 精簡格式，未包含分支／upstream／遠端同步資訊；如需該等資訊，須由 Mina 補跑（`git status -sb`、`git branch -vv` 等），本單未授權 HQ 自行擴充。

---

## 三、交付成果（檔案路徑，相對專案根）

| 檔案 | 內容 |
|:---|:---|
| `governance/T-CHAT-1797252901788-e6vs9-頁面留言-Mina-git-status派工.md` | 本記錄：派工內容、HQ 核准 Bash 查證、派遣記號與待回報清單 |

---

## 四、派遣記號

DISPATCH: mina 在你的 cwd（PROJECT/Member）執行 git status --short，回報完整真實輸出（已修改／已暫存／未追蹤檔案），並如實標註任何限制。只讀取、不 commit／push、不修改任何檔案。

---

## 五、需 Joe 拍板

1. Mina 回報後，是否需依 `git status --short` 結果做後續處置（清理未追蹤 `.bak`／`.taskflow/`、commit／push）？目前工單僅要求回報，HQ 不擅自處置。
2. 未追蹤的 `.taskflow/` 與三份 `.bak` 是否預期存在、是否需納入版控或清除？HQ 不判斷，待 Joe 裁定。
3. 本單核准 Bash 是否僅限 `git status --short` 讀取，或擴及分支／遠端同步查證？HQ 目前只做前者，未自行擴充。

---

## 六、底線遵循聲明

- ✅ 未改動 `control/` 下既有 ADR
- ✅ 未對外發信、未付款
- ✅ 未改生產環境
- ✅ 未讀取、未寫入 `.env`（Protected Path）
- ✅ 未修改 `PROJECT/*` 業務代碼（本單為派工，HQ 只做唯讀查證，不代 Mina 交卷）
- ✅ 所有查證結果如實記載，未謊報 Mina 已回報
