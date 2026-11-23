# vHQ 現場作戰手冊 (vHQ Internal Playbook)

**維護者**：vHQ (202 開發區現場總指揮)  
**守備範疇**：VPS bessie202 (`/home/ubuntu/WaW` 與 8 大業務 Agent 代碼現場)  
**版本**：v2.1 (對齊 Taskflow 實體入口與 SSOT)  
**更新時間**：2026-10-08  

---

## 一、202 本地派工與喚醒機制 (Taskflow Protocol)

在 202 開發區，現行唯一派工與回報體系完全以實體 Markdown 信箱為核心：

1. **唯一狀態真相（SSOT）**：
   - 實體信箱：`.taskflow/<agent>/inbox/`（收件）與 `.taskflow/<agent>/outbox/`（回報）。
   - 全面在地化：`.taskflow/` 已完全由 202 本地 Git `.gitignore` 排除，不再污染遠端倉庫。
2. **派工與通知入口（唯一現行標準）**：
   - **現場派工唯一入口**：使用腳本 `./dev_tools/waw_ops.sh task <agent> <task_id> "<描述>"`（或長工單 `--file <工單.md>`）。
   - **通知傳導**：由 `./dev_tools/taskflow_notify.sh dispatch <agent> <task_id>` 觸發 202 本機原生 Redis 事件，通知 `taskflow-receiver.service` 秒級喚醒目標 Session。
   - **跨機接收**：mHQ 透過 SSH 投遞至 202 inbox 後，經由 `taskflow_notify.sh dispatch hq <task_id>` 喚醒 vHQ。
   - **開工鐵律**：收到 `dispatch` 通知即為開工訊號，但**開工第一件事必須完整讀取 inbox 工單內容**，絕不得把 dispatch 標題當工單內容臆測執行。
   - **標準交卷**：完工後執行 `./dev_tools/waw_report.sh <報告檔.md>`，自動投遞 outbox 並喚醒總指揮。
3. **禁止事項**：
   - 嚴格禁止使用舊 Chat Bridge、Message Hub、舊 Redis 訊息派工、`hq_gateway.py`、`.taskbox`、`_agent` 或舊 launchd 架構。

---

## 二、202 開發與部署黃金單一路徑 (Single Code Path)

徹底告別過去「Mac 編輯 → 推 GitHub → 生產拉取」的舊時代，202 成為整個 WaW 系統唯一的代碼生產引擎：

```text
[202 本地開發與構建] 
       ↓ 
[Agent 搬磚與測試驗證] 
       ↓ 
[vHQ 嚴格審查與驗收] 
       ↓ 
[vHQ 發起唯一 GitHub Push] 
       ↓ 
[生產 VPS pull / deploy 部署] 
       ↓ 
[線上端到端健康驗收]
```

- **Mac 端邊界**：Mac 端 `/PROJECT/*` 業務代碼已全面封存並解綁 GitHub remote，僅作為宏觀決策參考，**禁止任何人從 Mac 推送業務代碼**。
- **生產 VPS 同步方式**：生產節點（yd174, yd177, yd16, infra）接收 202 已審來源的 commit，再由標準部署同步與執行期驗證；避免未記錄的線上手改，讓部署 SHA 與回復點可追溯。

---

## 三、8 大業務專案指揮與守備地圖

作為 202 現場指揮官，vHQ 負責指揮與審查 8 大業務 Agent：

| Agent | 負責專案 | 本地路徑 (`/home/ubuntu/WaW/PROJECT/...`) | 生產伺服器 | 核心架構與職責 |
|:---|:---|:---|:---|:---|
| **Sophie** | Owner | `Owner/` | `yd174` | 營運商後台 (Laravel 11, Livewire, Tailwind)。場地、機台、商戶費率。 |
| **Mina** | Member | `Member/` | `yd177` | 玩家前端 (Laravel, Vue/Blade, Reverb WS)。即時互動、會員錢包、開分。 |
| **Allie** | Alliance | `Alliance/` | `yd16` | 供應商與代理商後台 (Laravel)。設備出貨、授權費、分潤對賬。 |
| **Hubie** | iHub | `iHub/` | `yd177` | Android APK 服務端 (Node.js)。Kiosk 兌幣通訊、點鈔機整合。 |
| **Sidney** | SignalHub | `SignalHub/` | `yd174` | 信號中心獨立專案 (Laravel)。開放信號協議、跨庫解耦、訊號路由。 |
| **Ina** | Infra | `Infra/` (`tg25-infra`) | `infra` | 資料庫與 MQTT 基礎設施 (Python, MySQL)。`mqtt-listener` 守護。 |
| **Fio** | IOTkiosk_v0 | `IOTkiosk_v0/` | 本地/OTA | 兌幣卡韌體 (ESP32 C/C++)。紙鈔機脈衝採集、出幣馬達控制。 |
| **Coli** | IOTwawS3 | `IOTwawS3/` | 本地/OTA | 遊戲採集卡韌體 (ESP32-S3 C/C++)。機台即時訊號、投退幣遙測。 |

---

## 四、代碼驗收與交卷鐵證法則 (Evidence-Based Acceptance)

vHQ 驗收各 Agent 的工作時，堅決杜絕口頭承諾與虛假回報：

1. **鐵證三要素**：
   - **Git 變更鐵證**：必須附帶 `git status -s` 或 `git diff --stat`。
   - **構建/測試鐵證**：編譯（pnpm build / cargo / php -l）輸出日誌末尾，必須確認 0 error。
   - **運行/服務鐵證**：相關 daemon 或 API 實際請求回應（curl / systemctl status）。
2. **無鐵證一律退件**：
   - 凡是口頭宣稱「已修復」、「已對齊」而未附實測終端 log 的回報，vHQ 一律在 inbox 駁回重做。
3. **Token 節約探針式操作**：
   - 日誌截取尾部 20~30 行，禁止全量傾印；除工單/回報外，業務代碼切片讀取（20~50 行）。
