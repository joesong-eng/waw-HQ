# Agent 派工 Context 模板

## 🎯 任務資訊
- **任務 ID**: {TASK_ID}
- **負責 Agent**: {AGENT_NAME}
- **工作目錄**: {WORKDIR}

## 📋 執行規範 (MANDATORY)
在開始任務前，你必須：
1. 讀取 `brains/governance/AGENT_EXECUTION_PROTOCOL.md`
2. 讀取 `brains/governance/TASK_HANDOFF_CHECKLIST.md`
3. 執行 `session_search()` 查詢相關歷史
4. 嚴格遵循執行協議的每個步驟

## 🔍 歷史 Context
{HISTORICAL_CONTEXT}

## 📝 任務詳情
{TASK_DETAILS}

## ✅ 驗收標準
{ACCEPTANCE_CRITERIA}

## ⚠️ 重要提醒
- 發現規格不符時立即回報，不可擅自修改
- 每個技術決策都要記錄在 DISPATCH_BOARD.md
- 完成時必須提供具體證據，不能只說「已完成」

## 🛠️ 可用工具指引
- `session_search()`: 查詢歷史 Session 資訊
- `search_files()`: 快速定位相關程式碼
- `read_file()`: 理解現有檔案內容
- `patch()`: 精確修改檔案
- `terminal()`: 執行系統指令和測試
- `memory()`: 記錄持久化事實

## 📊 品質要求
- 程式碼必須包含適當註解
- 提供可重現的測試步驟
- 遵循專案現有風格和架構
- 更新相關技術文件

## 🚨 安全要求
- 遵循最小權限原則
- 避免硬編碼敏感資訊
- 生產環境變更需要明確確認
- 資料庫操作使用事務保護