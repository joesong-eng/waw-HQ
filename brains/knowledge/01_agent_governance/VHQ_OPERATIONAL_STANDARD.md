# vHQ 本機運維與派工實踐標準 (VHQ Operational Standard)

**版本**：v1.2 (對齊 Taskflow 實體入口與 SSOT)  
**守備主機**：VPS bessie202 (`/home/ubuntu/WaW`)  
**負責人**：vHQ (VPS-HQ / 開發總指揮)  

---

## 一、四方治理職責與邊界 (Four Pillars)

1. **mHQ (Mac-HQ)**：Mac 本機 (`iLUMB.local`)。負責戰略大腦、全局架構、跨主機派工、最高裁決。日常稱 HQ。
2. **mNana (Mac-Nana)**：Mac 本機 (`/Users/ilawusong/AIPP/b202HOME`)。負責 Mac LaunchAgents、AI 網關、SSH 隧道、本地工具鏈。
3. **vHQ (VPS-HQ)**：VPS 202 (`/home/ubuntu/WaW`)。現場總指揮，負責 8 大業務 Agent 協調、代碼審查與驗收、業務 GitHub 推送、遠端部署發起。
4. **vNana (VPS-Nana)**：VPS 202 (`/home/ubuntu`)。雲端主機總管，負責 202 系統環境、Redis、Taskflow Receiver、9router、生產 VPS SSH 通道守護與快照備份。

---

## 二、唯一代碼與部署流程 (Single Code Path)

```text
202 編輯與驗證 → vHQ 審查後 Push GitHub → 生產 VPS pull/deploy → 線上驗收
```

- **唯一寫入源**：202 為業務代碼的唯一編輯與編譯環境。
- **Mac 唯讀**：Mac 本機業務 repo 已解除 remote，僅作參考與封存，嚴禁 push。
- **生產 VPS Pull-Only**：生產 VPS（yd174, yd177, yd16, infra）嚴格限制 pull-only，嚴禁線上編輯、commit 或 push。
- **Taskflow 本地化**：202 的 `.taskflow/` 已完全在地化並由 `.gitignore` 排除，嚴禁推送到遠端 GitHub。

---

## 三、202 現行派工與接收協定 (Taskflow Protocol)

1. **狀態唯一真相**：
   - `.taskflow/<agent>/inbox/`（工單）與 `.taskflow/<agent>/outbox/`（回報）中的 Markdown 實體檔是唯一狀態來源。
2. **202 內部神經喚醒**：
   - 202 本機透過 Redis 事件（`taskflow_redis_receiver.py`）進行秒級喚醒。
   - **鐵律**：收到 `dispatch` 訊號後，必須**完整讀取 inbox 工單內容**才得開工，絕不能以 Redis dispatch 摘要作為工單執行內容。
3. **標準派工與回報流程**：
   - 派發工單：使用現場唯一標準腳本 `./dev_tools/waw_ops.sh task <agent> <task_id> "<描述>"`（或長工單 `--file <工單.md>`）。
   - 跨機接收：mHQ 透過 SSH 投遞至 202 inbox 後，經由 `./dev_tools/taskflow_notify.sh dispatch hq <task_id>` 喚醒 vHQ。
   - 標準交卷：完工後執行 `./dev_tools/waw_report.sh <報告檔.md>`。
4. **禁止混用**：
   - 嚴格禁止使用舊 Chat Bridge、Message Hub、舊 Redis 訊息派工、`hq_gateway.py`、`.taskbox`、`_agent` 或舊 launchd 架構。

---

## 四、生產 VPS 與業務專案對照表 (202 現場視角，需現場查證)

> **注意**：生產 VPS 連線配置以 `/home/ubuntu/.ssh/config` 為準，實際遠端主機 IP、部署路徑與運維守護服務需以現場實況核實：

| Agent | Module 別名 | 生產伺服器 (別名) | 參考部署路徑 | 專案類型 | 參考域名 | 守護服務 |
|:---|:---|:---|:---|:---|:---|:---|
| **Sophie** | owner | `yd174` | `/www/wwwroot/iot.tg25.win` | Laravel | `iot.tg25.win` | - |
| **Mina** | member | `yd177` | `/www/wwwroot/win.tg25.win` | Laravel | `win.tg25.win` | reverb |
| **Allie** | alliance | `yd16` | `/www/wwwroot/ali.tg25.win` | Laravel | `ali.tg25.win` | - |
| **Hubie** | ihub | `yd177` | `/www/wwwroot/ihub.tg25.win` | Node.js | `ihub.tg25.win` | - |
| **Sidney** | signalhub | `yd174` | `/www/wwwroot/signal.tg25.win` | Laravel | `signal.tg25.win` | - |
| **Ina** | infra | `infra` | `/home/ubuntu/tg25-infra` | Python | - | mqtt-listener |
| **Fio** | fio, kiosk | 本地硬體 | 本地韌體燒錄 / OTA | ESP32 | - | - |
| **Coli** | coli, waws3 | 本地硬體 | 本地韌體燒錄 / OTA | ESP32-S3 | - | - |

---

## 五、執行鐵律 (Core Discipline)

1. **嚴禁破壞性命令**：嚴禁執行未經授權的 `git reset --hard`、`git clean -fd` 或 force push。
2. **代碼驗收鐵證原則**：回報必須提供真實終端命令輸出（Git 變更 `--stat`、測試 Log、API 實際回傳）。口頭報告或無證據回報一律駁回。
3. **工單豁免原則**：閱讀工單與回報必須整檔完整讀取，嚴禁使用 `read_before`/`read_after` 切片。
