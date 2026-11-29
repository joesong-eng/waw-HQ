# tg25-infra 審核整改與派工執行計畫書（SSOT）

**總指揮**：vHQ（現場開發總指揮）  
**審核者**：Joe（指揮官）  
**審核依據**：`REPORT_INFRA_20261127.md`（Audit / Shannie）  
**日期**：2026-11-26  
**目標主機**：`infra` (`141.148.165.50:39022` Oracle Linux 6.8 / MySQL 8.0.46)  
**工程代理人**：Ina (Infra 負責人)  
**本機代碼路徑**：`/home/ubuntu/WaW/PROJECT/Infra`  

---

## 一、審核總體定案與發現清單

經 Audit（Shannie）對內部數據中樞 `infra` 主機實機深度取證，排除 6 項虛警後，確認待處置項目計有 **2 項 P1 + 7 項 P2**：

### 1.1 🟡 P1 級重大風險（容災與數據完整性）
| 編號 | 項目 | 類型 | 影響範圍 | 具體事實與根本原因 |
|:---|:---|:---|:---|:---|
| **IF-P1-01** | 金流核心庫無自動備份/無異地快照 | 資料容災 | 全局金流數據庫 (`iotv9`) | 核心庫 `iotv9`（151 萬筆 `revenue_facts` 及 323 萬筆歸檔表）自 2025 年底後**完全無定時備份排程**；現存腳本僅備份舊庫名 `iot_db` 且無 cron、無 gzip 完整性校驗、無異地備援。磁碟故障將導致不可逆金流事實損毀。 |
| **IF-P1-02** | 日報固化排程停擺 17 天且無防寫 Trigger | 業務結算 | `daily_revenue_reports` | 最新日報停在 `2026-11-09`，已停擺 17 天。無生產定時生成日報機制，全庫 0 個 trigger（缺乏防 UPDATE 固化保護），調節欄位皆為 NULL。 |

---

### 1.2 🟢 P2 級維運整改（維運組態與代碼防護）
| 編號 | 項目 | 類型 | 責任人 | 處置方式 |
|:---|:---|:---|:---|:---|
| **IF-P2-01** | Python 腳本內散落明文密鑰 | 資安治理 | Ina | `config/secrets.py`、`backup.sh` 內存在明文 DB 密碼與 key。需改由環境變數檔（權限 600）統一載入。 |
| **IF-P2-02** | MySQL 3306 白名單含 2 個動態 IP | 網路邊界 | 運維 (vNana) | ufw 放行了 2 個中華電信動態 IP (`111.252.69.151`, `61.223.57.239`)。請 Joe 核實後移除，連線一律走 SSH Tunnel。 |
| **IF-P2-03** | arrears 欠款定時任務每日報錯 | 排程清理 | 運維 (vNana) | crontab 內每日執行 `daily_arrears_accumulation.py` 報錯。因全場已廢除欠款制度，直接自 crontab 移除該死任務。 |
| **IF-P2-04** | 分潤比例單位口徑不一致 | 代碼健全 | Ina | `profit_sharing_service.py`（當百分比 70）與 `transaction_writer.py`（當 0.70 ×100）潛在口徑衝突，需統一為小數或整數標準。 |
| **IF-P2-05** | 分潤固化缺乏冪等防重保護 | 數據安全 | Ina | `machine_transactions` 增加唯一索引或前置查重，防止重複投遞導致重複記錄。 |
| **IF-P2-06** | 服務與記憶體負載盤點 | 系統穩定 | 運維 (vNana) | 主機僅 956MB RAM，swap 已耗 1GB，盤點退役之 uvicorn 與 listener 服務。 |
| **IF-P2-07** | Chip ID 小寫依賴性防禦 | 防禦修補 | Ina | 下游 DB 查詢補上 `.lower()`，消除依賴上游約定風險。 |

---

## 二、修改派工與執行 4 步閉環計畫

```
[Phase 1] 現場運維清理 (vNana) ──> 清理 arrears 欠款死任務 + 核定 3306 白名單
          │
[Phase 2] 備份腳本與代碼修復 (Ina) ──> 修復 backup.sh (iotv9) + 密鑰收斂 + 冪等防護
          │
[Phase 3] HQ 獨立審核與推送 (vHQ) ──> Code Review + Git Push origin main
          │
[Phase 4] 生產部署與排程生效 ─────> waw deploy infra + 掛載每日定時備份 crontab
```

### 步驟 1：Phase 1 — 現場運維快速止血與清理
- **執行者**：vNana（雲端主機總管）
- **目標主機**：`infra` (`141.148.165.50:39022`)
- **操作指令**：
  ```bash
  # 1. 編輯 crontab 刪除 arrears 欠款死任務
  crontab -l | grep -v 'daily_arrears_accumulation.py' | crontab -
  # 2. (待 Joe 確認) 移除 ufw 中 2 個中華電信動態 IP
  ```
- **驗收指標**：`crontab -l` 中不再有 arrears 相關死任務。

---

### 步驟 2：Phase 2 — Ina 備份機制與代碼修復派工
- **執行者**：Ina（Infra 工程負責人）
- **工作目錄**：`/home/ubuntu/WaW/PROJECT/Infra`
- **派工工單**：`TASK_INA_FIX_P1_BACKUP_AND_P2_INFRA_HARDENING`
- **具體任務項目**：
  1. **修復自動備份腳本 (`db/scripts/backup.sh`)**：
     - 備份標的修正為現行在用庫：`iotv9`、`waw_infra`、`waw_member_production`。
     - 加入 `--single-transaction --quick` 確保百萬數據一致性且不鎖表。
     - 備份後執行 `gzip -t` 完整性檢驗，失敗即記錄並告警。
     - 密碼自 `/etc/mysql-backup.cnf` (chmod 600) 讀取，剔除明文。
  2. **分潤單位與冪等防重**：
     - 統一分潤比例口徑，並在分潤寫入邏輯增加唯一鍵衝突保護。
  3. **Chip ID 小寫防禦**：
     - 查詢入口處強制補上 `.lower()`。
- **提交規範**：在 `PROJECT/Infra` 提交 commit，附上 `git diff --stat`，使用 `waw-report` 回報。

---

### 步驟 3：Phase 3 — vHQ 獨立審查與推送
- **執行者**：vHQ
- **驗收要件**：審查 Ina 的 `backup.sh` 與 Python 修復，確認無硬編碼。審核通過後 `git push origin main`。

---

### 步驟 4：Phase 4 — 生產標準部署與備份掛載
- **執行者**：vHQ & vNana
- **部署指令**：
  ```bash
  cd /home/ubuntu/WaW && ./waw deploy infra
  ```
- **目標主機生效**：
  - 在 `infra` 掛載每日 03:00 自動備份定時排程：
    `0 3 * * * /home/ubuntu/tg25-infra/db/scripts/backup.sh >> /var/log/mysql-backup.log 2>&1`
  - 手動 dry-run 觸發一次備份，驗證產生之 `iotv9_*.sql.gz` 通過 `gzip -t` 檢驗。
  - 驗收合格後更新 `WAR_ROOM.md`。
