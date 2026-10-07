# 跨 Session 記憶機制 (CROSS_SESSION_MEMORY)

## 🎯 目標
確保每個 Agent 都能快速找到前一個 Session 的關鍵資訊，避免重複詢問或遺漏重要決策。

## 🔍 啟動時必做 (MANDATORY)
每個 Agent 收到任務後，必須執行以下查詢：

```javascript
// 1. 查詢任務相關歷史
session_search(query="任務關鍵字 OR 模組名稱")

// 2. 查詢技術決策歷史
session_search(query="API OR 資料庫 OR 配置")

// 3. 查詢錯誤和解決方案
session_search(query="錯誤 OR 問題 OR 修正")
```

## 📝 記憶分類與用途

### memory() - 持久化事實
- 環境配置（資料庫連線、API 金鑰位置）
- 技術約束（版本限制、相容性問題）
- 用戶偏好（程式碼風格、部署流程）

### DISPATCH_BOARD.md - 任務狀態
- 當前任務進度
- 技術決策記錄
- 阻礙和解決方案

### 設計文件 - 架構規格
- API 規格定義
- 資料表結構
- 業務流程說明

## 🔄 更新機制
- 發現新的環境事實 → 立即更新 memory()
- 做出技術決策 → 立即更新 DISPATCH_BOARD.md
- 完成架構設計 → 更新相關設計文件

## 🎯 查詢策略

### 任務開始時
1. **廣泛查詢**: 使用任務關鍵字查詢相關歷史
2. **技術查詢**: 查詢相關技術棧的歷史決策
3. **錯誤查詢**: 查詢類似問題的解決方案

### 遇到問題時
1. **具體查詢**: 使用錯誤訊息關鍵字查詢
2. **模組查詢**: 查詢相關模組的歷史問題
3. **工具查詢**: 查詢相關工具的使用經驗

### 完成任務時
1. **決策記錄**: 將重要技術決策記錄到 memory()
2. **經驗總結**: 將解決方案記錄供後續參考
3. **陷阱警告**: 記錄遇到的陷阱和避免方法

## 📋 記憶內容範本

### 環境配置記憶
```
資料庫連線：透過 SSH 隧道 localhost:3308 連接 iotv9
API 認證：Member 端使用 INFRA_CALLBACK_INTERNAL_KEY
Redis 配置：localhost:6379，用於 Infra 快取
```

### 技術約束記憶
```
Laravel 版本：v9.x，使用 Eloquent ORM
PHP 版本：8.1+，支援 typed properties
前端框架：Blade + jQuery，避免引入新框架
```

### 解決方案記憶
```
CORS 問題：在 Infra 端設定 Access-Control-Allow-Origin
權限驗證：Owner 端使用 middleware('auth:admin')
快取策略：TTL 300 秒，Redis 失敗時降級到 MySQL
```

## ⚠️ 注意事項
- 不要將臨時任務狀態存入 memory()
- 避免記錄會快速過時的資訊
- 優先記錄可重複使用的技術決策
- 定期清理過時的記憶內容