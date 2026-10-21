# HQ 任務儀表板 (Global Dispatch Board)
最後更新: 2026-05-19 03:00 UTC+8

| Task ID | Agent | 任務說明 | 狀態 | 進度 | 負責人 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| TASK_20260519_001 | HHQM | [game_v0] 擬定全系統 game_v0 開洗分任務與看板登記 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I1 | hIna | [game_v0] 修正 trigger-pulse API 發送的 MQTT 主題為 device/{chip_id}/cmd | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I2 | hIna | [game_v0] 新增 start-session API (POST /api/device/start-session) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I3 | hIna | [game_v0] 新增 stop-session API (POST /api/device/stop-session) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I4 | hIna | [game_v0] Listener 新增診斷心跳轉發至 Member API | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I5 | hIna | [game_v0] Listener 新增 LWT 離線事件轉發至 Member API | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_I6 | hIna | [game_v0] Listener 新增 session_timeout 倒數超時轉發至 Member API | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M1 | hMina | [game_v0] 建立 device_sessions 資料表 (Migration 與 Model) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M2 | hMina | [game_v0] 建立 device_orphan_logs 資料表 (Migration 與 Model) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M3 | hMina | [game_v0] 於 wallet_transactions 新增 cumulative_amount 欄位 (Migration) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M4 | hMina | [game_v0] bind 成功後顯示合約條款的前端 UX 整合 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M5 | hMina | [game_v0] bind 綁定成功後，呼叫 Infra 的 start-session API | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M6 | hMina | [game_v0] 實作診斷心跳內部 API (POST /internal/device/heartbeat) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M7 | hMina | [game_v0] 實作離線事件內部 API (POST /internal/device/offline) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M8 | hMina | [game_v0] 實作 Session 超時內部 API (POST /internal/device/session-timeout) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M9 | hMina | [game_v0] 修改 credit-out 接口，實作無 session 時的孤兒分數記錄 (device_orphan_logs) | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M10 | hMina | [game_v0] unbind 結束綁定時，呼叫 Infra 的 stop-session API | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M11 | hMina | [game_v0] 實作 10 分鐘無心跳之 Laravel Scheduler 排程自動清理機制 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_M12 | hMina | [game_v0] bind 綁定時先檢查 ESP32 診斷狀態，若 offline 則回傳 503 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260519_A1 | hAlliance | [game_v0] 燒錄頁面 QR Code 改為標準跳轉 URL 格式 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_017 | hIna | 修正 MQTT Listener (listener.py)，改為純累計值透傳 (cumulative_amount) 並優化直連連線，排除 WAF 阻斷 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_018 | hMina | 配合累計值直傳，驗證與硬化 Member 端 /internal/device/credit-out 容錯與安全機制 | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_016 | hMina | 修正手機端 (welcome.blade.php) 投鈔完成後，Escrow 交易彈窗卡讀秒之同步邏輯 Bug | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_015 | hMina | 修正 KioskSession.php 於重新整理螢幕/請求新 token 時，自動終止前一次未結束的 bound session | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_014 | Hubie | 修復 iHub 模擬器 sim-bill 投鈔 500 錯誤（採用 Host + Origin 直連方案） | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_012 | HHQM | Member KioskController 移除 mysql_v9 直連並改用 Kiosk API 正式部署（CURLOPT_RESOLVE 繞過 cf 301 解決方案） | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_013 | Hubie | 移除 iHub 專案 Git 對 .env 與 server/.env 的追蹤，防止敏感資訊進 GitHub | ✅ 已完成 / 待審計 | 100% | HHQM |
| TASK_20260518_011 | HHQM | 建立 HQ 標準部署 SOP v1（GitHub push + server pull + build/migration/restart gate，只寫治理文件） | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_010 | hMina | Member KioskController 移除 mysql_v9 直連並改用 Infra Kiosk API（已批准實作） | ✅ 已完成 / 已審計關板 | 100% | HHQM |
| TASK_20260518_009 | hMina | Member KioskController 改用 Infra Kiosk API 提案（只讀、不改碼） | ✅ 提案完成 / 待批准實作 | 100% | HHQM |
| TASK_20260518_008 | hIna | Infra Kiosk API contract hardening（已批准實作） | ✅ 已完成 / 已審計 | 100% | HHQM |
| TASK_20260518_007-R1 | hIna | Infra Kiosk API 契約修正提案重派（窄化，只產出 Proposal） | ✅ 已完成 / 已批准 TASK_008 | 100% | HHQM |
| TASK_20260518_007 | hIna | Infra Kiosk API 契約修正提案（只讀、不改碼） | 🟠 中斷 / 已重派 R1 | 30% | HHQM |
| TASK_20260518_006 | HHQM | Agent 監控儀表板升級（status.sh + _agent/status.md，只治理文件） | ✅ 已完成 | 100% | HHQM |
| TASK_20260518_005 | hIna | Infra 端 Kiosk API 可用性與契約審計（只讀、不重啟、不改配置） | ✅ 已完成 / PARTIAL | 100% | HHQM |
| TASK_20260518_004 | hMina | KioskController mysql_v9 跨庫直查殘留增量審計（只讀、不改碼） | ✅ 已完成 / 風險確認 | 100% | HHQM |
| TASK_20260518_INIT_ALL | Multi-Agent | 其餘 5 個模組背景初始化 | 🟡 執行中 | 20% | HHQM |
| TASK_20260518_003 | hIna | Infra 身份覺醒與初始化 | ✅ 已完成 | 100% | hIna |
| TASK_20260518_002 | hMina | Member index.html 還原簡體 (tmux) | ✅ 已完成 | 100% | hMina |
| TASK_20260518_001 | hMina | Member index.html 繁體化 | ✅ 已完成 | 100% | hMina |
| TASK_20260517_001 | hMina | Member 業務目錄環境清掃 | ✅ 已完成 | 100% | hMina |
| TASK_20260517_002 | hIna/hMina | 跨模組對帳協議 (Reconciliation) | ⚪ 等待啟動 | 0% | HHQM |

---
*註：您隨時可以詢問我「進度如何」，我會讀取此表並為您分析異常。*
