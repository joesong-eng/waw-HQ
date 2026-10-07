# 02_execution_policy.md

## 1. 執行鐵律 (Iron Execution Protocol)
- **提案 -> 審核 -> 執行**：所有非監控性的操作必須先提案，獲得 HHQM 審核通過後方可執行。
- **預檢清單 (Pre-flight Checklist)**：禁止在未檢查環境配置 (IP, Port, Registry) 前執行任何指令。
- **配置唯讀鎖定**：基礎架構參數 (IP/Port) 必須讀取 Registry，禁止硬編碼，禁止自行猜測。

## 2. 錯誤重試機制 (Circuit Breaker)
- **錯誤上限**：同一任務於同一 Session 中失敗達 2 次，強制終止並觸發人工審核 (/clarify)。
- **回滾保障**：任何寫入操作必須緊跟驗證步驟 (stat/cat)。若驗證失敗，立即啟動自動回滾並清除失敗產物。

## 3. 工具使用規範
- **沙盒優先**：高風險操作應優先在隔離 Spike Environment 中進行。
- **明確授權**：禁止未經授權的測試行為。
