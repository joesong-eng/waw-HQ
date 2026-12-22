# Mina git status 派工記錄（T-CHAT-1797220125691-bssgr）

- **身分**：HQ（總指揮）
- **日期**：2026-12-14
- **來源工單**：T-CHAT-1797220125691-bssgr（Joe 頁面留言，Joe 明確核准 approved）
- **任務性質**：派工（DISPATCH）— 派 Mina 在其 cwd（`PROJECT/Member`）執行 `git status`，回報同步（sync）結果
- **核准狀態**：本單 Joe 已核准；派出去的子單繼承核准

---

## 一、派工內容

| 項目 | 內容 |
|:---|:---|
| 承辦人 | Mina（Member 負責人） |
| cwd | `PROJECT/Member` |
| 動作 | 執行 `git status`，回報工作區同步（sync）結果 |
| 回報要求 | 真實終端輸出：分支、追蹤狀態、已修改／已暫存／未追蹤檔案、是否與遠端同步 |
| 邊界 | 只讀取、回報；不 commit／push、不改任何檔案、不碰 `.env`、不碰生產環境 |

---

## 二、HQ 動手前查證（如實）

1. 已讀取 `PROJECT/Member/AGENTS.md`（Mina 身分與 cwd 定義，含其軟連結 `CLAUDE.md` 完整內容）。
2. 查證 `.sync` 是否為實體檔：Glob `**/*.sync*` 於整個 WaW 查無命中 → 判定「.sync 結果」為 **git 工作區同步狀態**之簡寫，非特定檔案名。
3. 查證既有派工／回報格式：讀取 `PROJECT/Member/.taskflow/outbox/R-T-DISPATCH-1797216908859-lo9v.json`（Mina 前次 DOC-001 回報）與 `governance/T-CHAT-1797217889478-n1fyt-裁決處理.md`（HQ 前次裁決記錄）。
4. HQ 從 WaW 根試探執行 `git status --short -- PROJECT/Member`：無輸出。此為**根目錄視角**（Member 可能為獨立 repo 或被忽略），**不能替代** Mina 於自身 cwd 的正式回報，故仍依工單派 Mina 執行。

---

## 三、交付成果（檔案路徑，相對專案根）

| 檔案 | 內容 |
|:---|:---|
| `governance/T-CHAT-1797220125691-bssgr-Mina-git-status派工.md` | 本記錄：派工內容、查證、派遣記號與待回報清單 |

---

## 四、派遣記號

DISPATCH: mina 在你的 cwd（PROJECT/Member）執行 git status，回報完整真實輸出（分支、追蹤狀態、已修改／已暫存／未追蹤檔案、與遠端同步狀態），並標註.sync結果。只讀取、不 commit／push、不修改任何檔案。

---

## 五、需 Joe 拍板

1. 「.sync 結果」的確切定義：若特指某同步工具／檔案（而非 git 工作區狀態），請 Joe 指明，HQ 再補派。
2. Mina 回報後，是否需依 git status 結果做後續處置（如清理未追蹤檔、commit／push）？目前工單僅要求回報，HQ 不擅自處置。

---

## 六、底線遵循聲明

- ✅ 未改動 `control/` 下既有 ADR
- ✅ 未對外發信、未付款
- ✅ 未改生產環境
- ✅ 未讀取、未寫入 `.env`（Protected Path）
- ✅ 未修改 `PROJECT/*` 業務代碼（本單為派工，HQ 不代 Mina 動手）
- ✅ 所有查證結果如實記載，未謊報完成
