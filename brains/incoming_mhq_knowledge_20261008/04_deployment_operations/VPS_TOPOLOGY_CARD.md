# WAW 全域環境拓撲與連線權威常識卡 (SSOT)

> **版本**: 3.0.0  
> **更新日期**: 2026-12-02  
> **權威等級**: 🔴 最高指導規範 (MANDATORY & AUTHORITATIVE)  
> **維護者**: HQ (協調中心) / Nana (主機運維)  
> **適用對象**: 所有 Agent (Sophie, Mina, Ina, Allie, Hubie, Fio, Coli, Sing) 與協調者

---

## 🛡️ 核心紅線禁令 (Zero-Tolerance Rules)

1. **嚴禁使用 raw IP 直連與猜測 Port 22**：
   - 本機（Mac）已配置好 `~/.ssh/config`，**必須一律使用 SSH 別名**（例如 `ssh yd174`、`ssh mina`）。
   - Oracle Cloud VPS 一律為 **Port 39022**、使用者 **ubuntu**、憑證 **~/.ssh/id_rsa**。
   - 嚴禁用 `root@<ip>`，嚴禁使用預設 Port 22 直連！
2. **嚴禁在 CLI 命令列洩漏明文密碼**：
   - 嚴禁執行 `mysql -u root -p<password>` 或任何包含密碼的 Shell 一行指令！此類動作會被系統日誌與行程監控捕獲。
3. **嚴禁混淆伺服器角色與資料庫拓撲**：
   - Web 伺服器（`yd174`, `yd177`, `yd16`）**並非資料庫本體**。
   - 所有業務資料庫（`iotv9` 等）集中託管在 **Infra DB 伺服器（`infra`, 141.148.165.50）**。
   - Web 專案是透過 Laravel `.env` 或 Port 3308 穿透連線。**在 Web 伺服器本機下 `mysql` 直連是無效且錯誤的行為**。
4. **本機代碼純淨原則**：
   - 本機環境僅供程式碼撰寫與 Git 版本控制。
   - 嚴禁在本機執行 `php artisan`（migrate, serve, tinker）、`npm/pnpm build`、本地 Web 伺服器或測試指令。

---

## 🗺️ 伺服器拓撲與別名對照表 (SSH Alias Mapping)

| 別名 (SSH Alias) | 實體 IP | SSH 端口 | 使用者 | 金鑰路徑 | 負責 Agent | 託管站點 / 服務 | 伺服器實體路徑 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`yd174`**<br>`v9`, `Owner`, `blc` | `129.153.116.174` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | **Sophie**<br>**Sing** | Owner 後台 (`iot.tg25.win`)<br>SignalHub (`signal.tg25.win`) | `/www/wwwroot/iot.tg25.win`<br>`/www/wwwroot/signal.tg25.win` |
| **`yd177`**<br>`mina`, `ihub`, `yd47` | `129.146.103.177` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | **Mina**<br>**Hubie** | Member 前端 (`win.tg25.win`)<br>iHub API (`ihub.tg25.win`) | `/www/wwwroot/win.tg25.win`<br>`/www/wwwroot/ihub.tg25.win` |
| **`yd16`**<br>`alliance` | `137.131.50.16` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | **Allie** | Alliance 代理/供應商 (`ali.tg25.win`) | `/www/wwwroot/ali.tg25.win` |
| **`infra`**<br>`db` | `141.148.165.50` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | **Ina** | **Central MySQL (`iotv9`)**<br>MQTT Broker (`mosquitto`) | `/home/ubuntu/tg25-infra` |
| **`bessie202`**<br>`HQ` | `132.226.87.202` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | **HQ** / **Nana** | HQ 協調中樞 / Redis Taskflow / 9Router | `/home/ubuntu` |
| **`ai105`** | `158.101.23.105` | `39022` | `ubuntu` | `~/.ssh/id_ed25519` | — | AI 伺服器 / OCI nginx | — |
| **`yd21`**<br>`shopping`, `wawv2`, `iban` | `129.146.92.21` | `22` | `ubuntu` | `~/.ssh/id_ed25519` | — | 購物 / WaW v2 | — |
| **`tg180`**<br>`taiwantour`, `syswaw`, `bot` | `132.226.30.180` | `20220` | `joesong` | `~/.ssh/id_ed25519` | — | 台灣旅遊 / syswaw / bot<br>**Agent2API (Port 3065)** | — |
| **`bt202`** | `129.146.152.202` | `20220` | `ubuntu` | `~/.ssh/id_ed25519` | — | VPN 備用伺服器 (Xray/VMess) | — |

---

## 🗄️ 資料庫架構與查詢標準

1. **資料庫位置**：
   - 核心業務 DB `iotv9` 位於 `infra`（`141.148.165.50`）。
2. **Web 專案（Owner / SignalHub / Member / Alliance）如何查資料？**：
   - **標準方式 1**：透過 Laravel Tinker（由 Laravel 依據 `.env` 建立連線）：
     ```bash
     ssh yd174 "cd /www/wwwroot/signal.tg25.win && php artisan tinker --execute='echo json_encode(App\\Models\\Device::limit(3)->get());'"
     ```
   - **標準方式 2**：由 **Ina (Infra)** 負責直接在 `infra` 上執行資料庫檢查與維護，其他 Agent 不得跨權限操作 DB。
3. **嚴格禁止**：
   - ❌ 嚴禁在 `yd174` 或其他 Web 主機上執行 `mysql -u root ...`。

---

## 🛠️ 開發與遠端維運指令標準 (Dev Tools Priority)

所有遠端操作與部署，**第一優先使用 WAW 總控工具**：

```bash
# 1. 在遠端 VPS 執行指令 (自動帶入對應主機與路徑)
./dev_tools/waw_ops.sh remote <agent> "<指令>"
# 範例：檢查 Sing 路由
./dev_tools/waw_ops.sh remote sing "php artisan route:list"

# 2. 一鍵標準部署 (自動 pull, migrate, cache clear, build, 重啟服務)
./dev_tools/waw_ops.sh deploy <agent>
# 範例：部署 Sing
./dev_tools/waw_ops.sh deploy sing

# 3. 需手動連線時，直接使用別名
ssh yd174
ssh mina
ssh alliance
ssh infra
```

---

## 🔐 VPS 安全與應急繞過碼 (Bypass Codes)

> ⚠️ **機密等級**: 僅限 Joe 與授權 Agent 存取

### yd117song (yd177 / Mina & iHub 主機)
- 繞過碼組 1：`862508388557`
- 繞過碼組 2：`490839120084`

### lin010lin
- 繞過碼：`484108975588`

---

## 📊 維護日誌

### 2026-12-02 VPS 全域清理與 SSH 配置更新

**執行者**: Nana (vNana)  
**目的**: 確保 bessie202 可連線所有現役 VPS，並執行系統清理

#### SSH 配置更新
- 更新 bessie202 `~/.ssh/config`，統一使用 `id_ed25519`
- 新增 yd21、tg180、bt202 連線配置
- 從 Mac 端授權 bessie202 公鑰至 tg180、yd21

#### 系統清理結果

| 主機 | 清理前 | 清理後 | 釋放空間 |
|------|--------|--------|----------|
| bessie202 | 53% | 53% | 維護完成 |
| yd177 | 28% | 26% | 952 MB journal |
| yd16 | 29% | 28% | 56 MB journal |
| yd174 | 58% | 52% | 2.9 GB journal |
| infra | 42% | 36% | 2.4 GB journal + 113 MB 套件 |
| ai105 | 24% | 24% | 狀態良好 |
| bt202 | 29% | 29% | 維護完成 |
| tg180 | 41% | 32% | 3.8 GB journal |
| yd21 | 57% | 56% | 維護完成 |

**總計釋放**: 約 **10.1 GB**

#### 檢查項目
- ✅ 殭屍進程：全數主機無殭屍進程
- ✅ 失敗服務：全數主機無失敗服務
- ✅ journal 日誌：已清理超過 7 天的日誌
- ✅ APT 快取：已清理
- ✅ 舊套件：已移除

---

### 2026-12-03 Agent2API 部署於 tg180

**執行者**: Nana (vNana)

#### 部署資訊

| 項目 | 值 |
|:--|:--|
| 專案 | `aimod-cc/Agent2API` (v3.6.1, AGPL-3.0) |
| 部署方式 | Docker (`aimodcc/agent2api:latest`, amd64) |
| 主機 | tg180 (132.226.30.180) |
| Port | 3065 (0.0.0.0 對外) |
| 資料卷 | `/home/joesong/agent2api-data:/data` |
| 健康檢查 | `curl http://127.0.0.1:3065/health` → `{"status":"ok"}` |
| 資源佔用 | RAM 34 MiB / CPU <1% |
| 容器狀態 | `Up (healthy)`，已設 `--restart unless-stopped` |

#### SSH 別名（bessie202）

```bash
ssh a2a    # → tg180, Port 20220, User joesong
```

#### 用途定位

Agent2API = **本地 AI 路由網關 + Agent 客戶端接管**（複用各 AI 客戶端登入態，統一 OpenAI / Anthropic / Images API）；
與既有 9Router（多 Provider 路由 + 帳號選路 + 報表）互補。

#### 對外網域（待辦）

- `agent2api.tg25.win` — DNS 尚無記錄，可直接使用
- ⚠️ tg180 的 80/443 已被 xray 獨占且無 `fallbacks` 機制，**不可直接搶 443**
- 待選方案：Cloudflare Tunnel / xray fallback / Cloudflare Origin Port

#### 常見維護指令

```bash
ssh a2a "docker ps --filter name=agent2api"
ssh a2a "docker logs agent2api --tail 50"
ssh a2a "docker restart agent2api"
ssh a2a "docker pull aimodcc/agent2api:latest && ssh a2a 'docker restart agent2api'"
```

---

## 📝 歷史版本

| 版本 | 日期 | 變更內容 | 維護者 |
|------|------|----------|--------|
| 3.0.0 | 2026-12-02 | 整合 VPS 清單、新增 yd21/tg180/bt202、加入維護日誌 | Nana |
| 2.1.0 | 2026-09-06 | 原始版本 | HQ |
