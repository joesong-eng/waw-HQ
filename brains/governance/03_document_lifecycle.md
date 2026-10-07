# 03_document_lifecycle.md

## 1. 檔案產出規範 (No-Junk Policy)
- **非必要不存檔**：臨時方案只存在 Session 記錄中。若需轉為文檔，必須經過 HHQM 審核。
- **強制分類 (Document Tiering)**：
    - **Tier-0 (Log)**：存放於 `brains/logs/`，自動清理。
    - **Tier-1 (Knowledge)**：存放於 `brains/knowledge/`，需 HHQM 歸檔。
    - **Tier-2 (Registry)**：不可新增，僅限 Patch。

## 2. 知識治理閉環 (Knowledge Absorption Cycle)
- **查重原則**：在新增任何文檔前，必須強制執行 `search_files` 確認主題是否已有解決方案。
- **知識更新**：優先 Patch 現有文件，禁止新增重複功能的「流浪文件」。

## 3. 垃圾清理 (Garbage Collection)
- **自動掃描**：定期檢查非 `brains/` 目錄下的零散 Markdown 檔案。未被引用的文件移入 `archives/trash/`。
