# 工作區遷移與治理實作規格書 (WORKSPACE_MIGRATION_IMPLEMENTATION_SPEC)

**制定時間**：2026-10-08  
**依據會議**：TASK_20261007_MEETING_HQ_NANA_WORKSPACE_GOVERNANCE  
**參與執行方**：mHQ、mNana、vHQ、vNana  
**狀態**：待 Joe 簽核後按部就班執行  

---

## 階段一：Mac 本機安全歸檔與解除連動（負責人：mNana）

**目標**：Mac 退出代碼同步鏈，杜絕誤推舊代碼風險，不破壞本地檔案與常駐服務。

### 步驟 1.1：唯讀快照備份
- 執行指令：
  ```bash
  mkdir -p ~/AIPP/b202HOME/_Archive/
  tar -czf ~/AIPP/b202HOME/_Archive/waw_project_mac_snapshot_$(date +%Y%m%d).tar.gz \
      -C /Users/ilawusong/Documents/WaW PROJECT/
  ```
- 驗收標準：生成有效 tar.gz 封裝檔，校驗檔案大小大於 0。

### 步驟 1.2：解除 8 個業務 repo 的 GitHub Remote
- 針對 `PROJECT/Alliance`、`Member`、`Owner`、`SignalHub`、`iHub`、`Infra`、`IOTkiosk_v0`、`IOTwawS3`：
  ```bash
  for d in /Users/ilawusong/Documents/WaW/PROJECT/*; do
      if [ -d "$d/.git" ]; then
          git -C "$d" remote remove origin 2>/dev/null || true
      fi
  done
  ```
- 驗收標準：執行 `git -C PROJECT/* remote -v` 輸出皆為空。本地代碼與 commit 記錄完整保留。

### 步驟 1.3：保留共享符號鏈接
- 確保 `PROJECT/*` 指向根層的 19 個 symlink（`knowledge`、`pubdocs`、`AGENTS.md`）完好無損。

### 步驟 1.4：清理 Mac 殘留耦合點
- 卸載失效的 devserver plist：
  ```bash
  launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.waw.devserver.plist 2>/dev/null || true
  ```
- WebCodex registry 將 `owner-2ff534e5` 標記為 `allow_patch = false`（唯讀）。

### 步驟 1.5：主機層驗收
- 執行 `nana status`，確認 9router、opencodex、隧道全部維持綠燈運行。

---

## 階段二：202 VPS 基準備份與工作區收斂（負責人：vNana & vHQ）

**目標**：收斂 202 根 repo 與業務 repo，統一生產路徑基準。

### 步驟 2.1：202 工作區基準安全備份（vNana）
- 執行指令：
  ```bash
  ssh HQ 'mkdir -p /home/ubuntu/backup && tar --exclude=".git" -czf /home/ubuntu/backup/waw_202_snapshot_$(date +%Y%m%d).tar.gz /home/ubuntu/WaW'
  ```
- 驗收標準：備份檔生成於 202 本地磁碟，可用空間仍 > 20GB。

### 步驟 2.2：202 根 repo dirty 檔案分類（vHQ）
- 將 202 根目錄變更分類：
  - 業務最新更新：由 vHQ 建立標準 commit 留存。
  - 任務工單與回報：保留於本地 `.taskflow/`，不污染代碼庫。
  - 臨時快取檔：加入 `.gitignore` 忽略。

### 步驟 2.3：202 根目錄與業務 repo 分支統一為 `main`（vHQ）
- 檢查根 repo 分支：若在 `master`，安全遷移至 `main` 並設定 upstream 為 `origin/main`。
- 檢查 8 大業務 repo：確認皆追蹤 `origin/main`，且為最新版本。

---

## 階段三：治理體系在地化與生產防護（負責人：全體）

**目標**：徹底落實「管理在地化」與「生產 pull-only」。

### 步驟 3.1：HQ / Nana 管理項目在地化
- Mac 與 202 兩端的 `.taskflow/`、`brains/`、`dev_tools/` 採本地 Git 追蹤或本地儲存，不推向遠端 GitHub，不跨主機自動同步。

### 步驟 3.2：生產 VPS 鎖定 pull-only 原則
- 生產 VPS（yd174, yd177, yd16, infra）：
  - 嚴格禁止在線上進行編輯與 commit。
  - 僅接受 202 發起的標準化部署腳本或排程 pull。

---

## 階段四：全流程冒煙驗證 (Smoke Test)

### 步驟 4.1：Mac 攔截驗證
- 在 Mac 端任一業務 repo（如 `PROJECT/Owner`）嘗試執行 `git push`，預期結果：**立即報錯（fatal: No configured push destination）**，證明防誤推防線生效。

### 步驟 4.2：202 業務發布流程驗證
- 由 mHQ 發起一筆微小文件更新工單至 202 vHQ。
- vHQ 在 202 驗證 ➡️ push GitHub ➡️ 觸發遠端部署 pull ➡️ 生產驗收。
- 確認全流程順暢，宣告治理模型正式生效。

