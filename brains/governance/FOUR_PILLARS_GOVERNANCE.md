# 四方治理架構與職責矩陣 (Four Pillars Governance Model)

**版本**：v1.0 (2026-10-07)  
**權威來源**：Joe 指揮官與四方治理會議決議 (`TASK_20261007_MEETING_HQ_NANA_WORKSPACE_GOVERNANCE`)  
**適用主機**：Mac 本機 (`iLUMB.local`) 與 VPS bessie202 (`oracle-arm-instance`)

---

## 1. 架構核心定義：雙主機、四角色

為徹底杜絕跨主機權限混淆與職責不清，全系統將指揮與運維體系正式劃分為 **雙主機、四角色**：

```
       [ 最高指揮官 Joe ]
               |
  +------------+------------+
  |                         |
[Mac 本機環境]         [bessie202 開發 VPS]
  |                         |
  +-- mHQ (Mac-HQ)          +-- vHQ (VPS-HQ)
  |   總指揮大腦                現場開發總指揮
  |   跨主機架構決策            8 大業務代碼驗收與推送
  |                         |
  +-- mNana (Mac-Nana)      +-- vNana (VPS-Nana)
      本機主機管家              雲端主機管家
      守護 Mac 環境與隧道       守護 Redis/9router/VPS 環境
```

---

## 2. 四方職責矩陣 (Responsibility Matrix)

| 極簡代號 | 英文正式 ID | 正式職稱 | 物理主機 / CWD | 核心職責與守護邊界 | 嚴格禁令 |
|:---|:---|:---|:---|:---|:---|
| **mHQ** | `Mac-HQ` | 總指揮大腦 (Command HQ) | Mac 本機 (`iLUMB.local`)<br>`/Users/ilawusong/Documents/WaW` | • 與 Joe 共同進行戰略決策與架構規劃<br>• 發起全局治理與跨主機會議工單<br>• 總覽業務出海與系統宏觀方向 | 嚴禁直接編輯業務代碼部署生產<br>不干涉 202 現場細部編譯細節 |
| **mNana** | `Mac-Nana` | 本機總管 (Mac Butler) | Mac 本機 (`iLUMB.local`)<br>`/Users/ilawusong/AIPP/b202HOME` | • 守護 Mac LaunchAgents 常駐服務<br>• 維護 AI 網關 (9router/opencodex/headroom)<br>• 維護 SSH 隧道與本機 WebCodex 後端<br>• 封存 Mac 端業務 repo，防止誤推 | 嚴禁介入 WaW 業務代碼開發<br>嚴禁向 GitHub 推送 Mac 舊業務碼 |
| **vHQ** | `VPS-HQ` | 開發總指揮 (Dev HQ) | bessie202 VPS<br>`/home/ubuntu/WaW` | • 202 開發區現場總指揮官<br>• 指揮與驗收 8 大業務 Agent 代碼<br>• 唯一的 GitHub 業務代碼推送發起者<br>• 裁決代碼衝突、運行時 Taskflow 審核 | 嚴禁在生產 VPS 上直接修改代碼<br>非經授權不破壞本地治理歷史 |
| **vNana** | `VPS-Nana` | 雲端主機總管 (Host Butler) | bessie202 VPS<br>`/home/ubuntu` (202Centcom) | • 守護 202 系統環境 (Redis, 9router)<br>• 守護 Taskflow Redis Receiver 常駐進程<br>• 守護通往生產 VPS 的 SSH 網絡通道<br>• 202 磁碟監控、備份與權限治理 | 嚴禁介入 WaW 業務代碼開發<br>嚴禁私自 reset/clean 業務工作區 |

---

## 3. 業務代碼唯一標準路徑

全系統業務代碼變更與發布，**唯一合法路徑** 定義為：

```
1. 需求派發 (mHQ 或 vHQ 建立工單)
   ↓
2. 現場開發 (8 大業務 Agent 於 bessie202 編輯與測試)
   ↓
3. 嚴格驗收 (vHQ 進行終端鐵證審查與代碼 review)
   ↓
4. 推送遠端 (vHQ 或授權 Agent 從 bessie202 push 至 GitHub origin/main)
   ↓
5. 生產拉取 (生產 VPS 如 yd174/yd177/yd16/infra 執行 git pull，嚴格 pull-only)
   ↓
6. 線上驗收 (完成交付)
```

**鐵律**：Mac 本機業務 repo 不再具備 GitHub push 權限（解除 remote 或封存），嚴禁由 Mac 發布生產代碼。

---

## 4. 治理與管理資料本地化原則

1. **管理與工單不污染業務 GitHub**：
   - Taskflow 工單 (`.taskflow/`)、會議記錄、主機設定等管理資料，屬於各主機本地治理範疇。
   - 不向 GitHub 倉庫進行跨主機強制自動同步，避免設定互相污染。
2. **各自主機版本追蹤**：
   - 各自主機透過本地 Git 歷史或專用治理備份追蹤變更，確保每台主機狀態自給自足、隨時可回溯。

---

## 5. 通訊與通知防落空機制 (Anti-Drop Guarantee)

為了防止代號升級過程中發生訊息遺漏：
1. **信箱目錄雙軌映射**：
   - 實體信箱保持標準目錄 (`.taskflow/hq/`, `.taskflow/nana/`)。
   - 建立軟連結 (`.taskflow/vhq` -> `hq`, `.taskflow/vnana` -> `nana`)。
2. **工具別名支援**：
   - `waw task`、`waw-report`、`taskflow_redis_receiver.py` 同時支援 `vhq`、`vnana`、`hq`、`nana`，確保秒級喚醒百分之百送達。
