# 🌐 資料庫連線與治理規範 (Database Connection & Governance)


**[On-Demand]** — 上下文注入策略

> **版本**: 1.0.0
> **狀態**: 全域強制執行 (Inject to All Agents)
> **最後更新**: 2026-06-21

---

## 📍 資料庫位置與連接方式 (Where & How)

**核心真相：所有生產環境資料庫實體均位於 `infra` VPS (141.148.165.50)。**
除了 `Ina` (Infra Master) 外，任何 Agent 的本地環境或專屬 VPS 均**不具備**本地資料庫實體。

| 資料庫名稱 | 所在主機 (SSH Alias) | 主要使用方 (Agent) | 連接埠 (Port) |
| :--- | :--- | :--- | :--- |
| `iotv9` (Owner DB) | `infra` | Sophie, Allie, Hubie | 3308 (SSH Tunnel) |
| `waw_member_production` | `infra` | Mina | 3306 (Local on yd47*) |
| `Redis` | `infra` | 全體 | 6380 (SSH Tunnel) |

> *註：`yd47` (Member VPS) 透過內部網路連接 `infra` 的 MySQL，Agent 仍應視為遠端。

---

## 🛠️ 開發期資料庫變更與驗證

有效工單涵蓋資料庫變更時，對應工程 Agent 可建立 migration、執行 DDL／資料清除／回填，並在實際承載服務的環境完成驗證。對 Owner H-02，yd174／iot.tg25.win 是開發階段的整合測試場，不能以「需 Ina 另行審核」或「不可跑 migration」停住上線閉環。

每次操作須回報：

1. migration／SQL 與受影響資料的精確範圍；
2. 實際執行命令與結果；
3. 部署 SHA、驗證查詢與可回復方式。

---

## 🚫 禁止行為 (Hard Prohibitions)

- **連線方式**：依現場既有 SSH／應用程式設定連線；不要假設本機有資料庫服務。
- **變更來源**：Schema 與資料變更必須由受審程式、migration 或明確 SQL 執行，並保留可追溯記錄；不以未記錄的手改取代部署流程。
- **❌ 禁止本地 DB 假設**：不要假設執行環境有 MySQL 服務。所有連線必須經由 `.env` 配置的隧道埠口。

---

## 🔄 常識記憶注入 (Neural Link)

- **Sophie (Owner)**：Owner DB 位於 `infra`，應透過 yd174 的應用程式／既有連線設定執行 Owner 整合測試與 migration。
- **Mina (Member)**：你的資料在 `infra`，由 `Ina` 維護穩定性。
- **Allie (Alliance)**：你的資料也在 `infra`，這就是為什麼你之前 3308 連不上的原因（需要隧道）。
- **Hubie (iHub)**：APK 所有的資料上傳點最終都指向 `infra` 的資料庫。
- **Ina (Infra)**：你是資料庫的唯一守護者與執行者。

---

**制定者**：HQ (Coordinator)
**受眾**：Sophie, Mina, Ina, Allie, Hubie, Fio, Coli
