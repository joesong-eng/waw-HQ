# WaW 雙主機四方治理模型 (Four Pillars Governance Model)

## 1. 架構概述

為徹底消除多環境協作中的身分混淆、避免跨主機任務漏接，WaW 體系確立「雙主機、四角色」的四方治理模型。

```
+------------------------------------+       +------------------------------------+
|       Mac 本機 (iLUMB.local)       |       |       VPS bessie202 (ssh HQ)       |
+------------------------------------+       +------------------------------------+
|  mHQ (Mac-HQ)                      |       |  vHQ (VPS-HQ)                      |
|  - 戰略大腦 / 全局架構規劃         | ====> |  - 開發總指揮 / 現場驗收           |
|  - 日常對話稱「HQ」                | (工單)|  - 協調 8 大業務 Agent             |
|  - 跨機工單嚴格標「mHQ」           |       |  - 業務代碼 GitHub 推送            |
+------------------------------------+       +------------------------------------+
|  mNana (Mac-Nana)                  |       |  vNana (VPS-Nana)                  |
|  - 本機管家 (Mac Butler)           |       |  - 雲端總管 (Host Butler)          |
|  - 守護 LaunchAgents / 網關 / 隧道 |       |  - 守護 Redis / Receiver / 系統    |
+------------------------------------+       +------------------------------------+
```

---

## 2. 四大角色職責矩陣

| 極簡代號 | 英文全稱 | 正式職稱 | 主機位置 | 職責邊界 |
|:---|:---|:---|:---|:---|
| **mHQ** | Mac-HQ | 總指揮大腦 (Command HQ) | Mac 本機 (`iLUMB.local`) | 最高戰略決策、跨主機派工、全局架構規劃。日常交談簡稱 `HQ`，跨機工單嚴格標 `mHQ` |
| **vHQ** | VPS-HQ | 開發總指揮 (Dev HQ) | VPS bessie202 (`/home/ubuntu/WaW`) | 202 開發區現場總指揮、8 大業務 Agent 協調、代碼審查驗收、GitHub 推送發起者 |
| **mNana** | Mac-Nana | 本機管家 (Mac Butler) | Mac 本機 (`/Users/ilawusong/AIPP/b202HOME`) | 守護 Mac LaunchAgents、AI 網關（9router/opencodex/headroom）、隧道、本地工具鏈 |
| **vNana** | VPS-Nana | 雲端主機總管 (Host Butler) | VPS bessie202 (`/home/ubuntu`) | 守護 202 系統環境、Redis、Taskflow Receiver、9router、生產 VPS SSH 連線守護 |

---

## 3. 業務代碼單一路徑原則 (Single Code Path)

為防止多端覆寫與版本分歧，嚴格劃分代碼權限：
1. **業務代碼唯一寫入端**：全數收斂至 **bessie202** 進行編輯、測試、驗收與 `git push`。
2. **生產環境更新**：由生產 VPS 直接向 GitHub pull，或由 202 觸發標準部署。
3. **Mac 本機定位**：專注於決策、架構設計、跨機派工與戰略治理，業務子 repo 逐步解除 GitHub 推送權限以防誤推。

---

## 4. 命名與雙軌相容原則 (Zero Breaking Change)

1. **日常交談**：
   - 在 Mac 本機面對 Joe 時，維持稱呼 **HQ**，簡潔直觀。
   - 在 202 終端面對 Joe 時，稱呼 **vHQ**，明確現場定位。
2. **跨機派工與回報**：
   - 跨機工單抬頭一律標註 `sender: mHQ` ➡️ `target: vHQ`（或 `target: vNana`）。
   - 202 回報抬頭一律標註 `reporter: vHQ` 或 `reporter: vNana`。
3. **底層信箱與代碼相容**：
   - 實體信箱目錄一律保持 `.taskflow/hq/` 與 `.taskflow/nana/`，絕不隨意更名造成歷史中斷。
   - CLI 工具（`waw task`）與事件接收器（`taskflow_redis_receiver.py`）支援別名映射（`vhq` ➡️ `hq`、`vnana` ➡️ `nana`），確保 100% 不漏接。

