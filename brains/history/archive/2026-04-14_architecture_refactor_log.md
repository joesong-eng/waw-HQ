# 決策日誌：2026-04-14 架構重構與安全加固 (BaseWorker v1.1)

## 一、 背景與發現
在針對多智能體 (Multi-Agent) 協作系統的深度審核中，我們發現了幾個將阻礙系統擴張的潛在風險：
1. **代碼冗餘與行為不一致**：各專員 (Workers) 依賴各自複製的腳本執行（例如 Heartbeat 監控有的是獨立線程，有的則是迴圈空轉），導致錯誤排查困難。
2. **安全注射 (Injection) 風險**：部分專員直接使用 `shell=True` 執行未經淨化的老闆指令，一旦指令含有引號或惡意命令，將造成遠端主機災難。
3. **觀察者陷阱 (Hallucination Loop)**：若 LLM 出現幻覺並持續生成錯誤內容，各個 Agent 會開始互相回報錯誤或靜默失敗，但系統並無全局的煞車機制。
4. **知識蒸餾混亂**：原本所有的經驗法則都寫入單一的 `SYSTEM_MAP.md`，隨著時間推移，過長的上下文導致 LLM 取回重點資訊的能力大幅下滑（發生「中間失憶」現象）。

## 二、 執行決策與技術變更

### 1. 導入工廠模式：抽象出 `BaseWorker`
*   **實作**：建立統一的 `BaseWorker` 類別 (`agents/base_worker.py`)。
*   **優勢**：集中管理路徑自適應 (尋找 PM 目錄)、標準化的非阻塞心跳 (Background Thread Heartbeat)、統一的日誌格式。
*   **影響**：將 Member, Alliance, Owner, Infra, Firmware 等 5 大專員全部進行繼承重構，代碼總量降低，邏輯更堅固。

### 2. 安全防禦：指令提煉機制 `distill_bash`
*   **實作**：在 `BaseWorker` 中建立 `distill_bash()` 方法。
*   **行為**：在專員嘗試發出 SSH 命令之前，先強迫經過一次 LLM 的過濾。LLM 會扮演 Linux 專家，將用戶的自然語言請求「嚴格轉譯」成包裹在 ```bash``` 中的單一安全命令。不僅防止了注入，更提高了指令的成功率。

### 3. 全局緊急停機機制 (Kill-Switch)
*   **實作**：PA Agent 新增了 `/stop` 與 `/resume` 的 Telegram 監聽指令。
*   **行為**：
    *   接收到 `/stop` 時，系統會在 `exchange/` 下生成 `EMERGENCY_STOP` 旗標檔案。
    *   所有的 BaseWorker 實例在每一迴圈 (`while not stop_event.is_set()`) 都會主動檢查這個檔案。一旦發現，便立刻將 `stop_event` 設置為 True 並優雅退出 (Graceful Shutdown)。

### 4. 分類水晶知識檔案 (Categorized Crystal Files)
*   **實作**：修改 `pm_orchestrator.py` 的 `update_system_map`。
*   **行為**：不再只寫入全局 `SYSTEM_MAP.md`。現在根據發生經驗的特徵，將 `xxx_logic.md` 分拆出黎（例如 `ownerops_logic.md`）。這讓調度時能餵給 LLM 更「精準、短小」的提示詞，減少上下文噪音。

### 5. SSH 隧道修復 (waw-tunnel)
*   **實作**：重新檢驗 `.ssh/config`，確認 `141.148.165.50` (`infra`) 主機的連線狀態。
*   **行為**：將 PM (`bessie202`) 的 `id_ed25519.pub` 公鑰佈署到 `infra` 主機中。這確保了系統底層 MySQL (3308) 與 Redis (6380) 的通訊加密隧道可以藉由 Systemd 背景無密碼開啟，解決了 `Permission denied (publickey)` 問題。

## 三、 後續展望
這次升級確立了系統從小作坊腳本，轉變為企業級的「微服務 AI 平台」。未來的擴展可以簡單透過繼承 `BaseWorker` 建立如 `AuditOps`（財報審核）或 `GameOps`（遊戲機率調整）等擴充角色。
