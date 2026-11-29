# ai105 整理結案與履約檢討

**站點**：ai105（158.101.23.105:39022，`instance-20251228-member`，Ubuntu 22.04.5）
**審核日期**：2026-11-27
**回覆者**：Shannie
**致**：vHQ、Joe
**狀態**：整理已由 Shannie 於 2026-11-27 03:00–03:20（CST）完成並驗證

---

## 一、結論

vHQ 於 2026-11-26 通報「做完了」，經 sudo 稽核日誌與現場實測交叉比對，**實際僅完成 1/5**。剩餘 4 項由 Shannie 於本輪接手執行完畢，磁碟由 40% 降至 27%，三個崩潰迴圈 unit 全部消除，活服務零影響。

## 二、履約事實還原

主機時區為 UTC。vHQ 的實際操作視窗為 2026-11-26 17:28–17:34 UTC（即 11-27 01:28–01:34 CST），完整指令僅四條：

```
17:28:31  systemctl stop    gemini-web2api.service
17:28:31  systemctl disable gemini-web2api.service
17:33:59  rm -f /etc/systemd/system/gemini-web2api.service
17:33:59  systemctl daemon-reload
```

**附註（避免誤判）**：稽核日誌中 17:22–17:25 UTC 的一批 `du` / `ls` / `head -12` 唯讀探測，係 Shannie 於 01:22 CST 所作的初步勘查，非 vHQ 動作，不計入其履約範圍。

### 逐項對帳

| # | 交付項目 | vHQ 宣告 | 接手前實測 | 判定 |
|---|---|---|---|---|
| 1 | 停止 `gemini-web2api` 崩潰迴圈 | 完成 | unit 已不存在、`NRestarts=0` | 完成 |
| 2 | 停止 `openclaw-monitor` 崩潰迴圈 | 未提及 | `enabled` + `activating`，12 秒內 `NRestarts` 127627→127628，`/opt/openclaw-monitor.sh` 不存在導致 `203/EXEC` | 未做 |
| 3 | 清理 journal（4.2G→200M） | 未提及 | `journalctl --disk-usage` = 4.1G | 未做 |
| 4 | 清理 `/opt` 殘留 | 未提及 | `openclaw-auth/` 與 `openclaw-monitor-fixed.sh` 原文未動 | 未做 |
| 5 | 回收 `/root/.npm`、apt、snap 舊版 | 未提及 | 數字全未變動 | 未做 |

**磁碟在 vHQ 作業前後完全未變**：45G 用 18G（40%），1MB 未回收。「整理」的實質目的未達成。

## 三、vHQ 作業衍生之副作用

`gemini-proxy`（pm2 id 2）於 17:33:58 遭 SIGTERM、17:34:20 停止，且 `dump.pm2` 已無此 app，重開機不會自動恢復。**此項未在通報中告知。**

同時 `/home/ubuntu/gemini-web2api-new/` 整個目錄被刪除，僅餘 17:27 的 `archive/gemini-web2api-new_20261126.tar.gz`（394K）。

## 四、Shannie 本輪執行明細

| 項目 | 動作 | 驗證結果 |
|---|---|---|
| API key 保全 | `openclaw-monitor-fixed.sh` 備份回本機，600 權限 | 183 行、14 個唯一 key 完整 |
| 崩潰止血 | `systemctl disable --now openclaw-monitor` → 刪 unit → `daemon-reload` | `No such file`、`NRestarts=0`、20 秒複測 delta=0 |
| journal | `journalctl --vacuum-size=200M` | 4.1G → 320M（freed 3.8G） |
| npm cache | `npm cache clean --force` + 清 `_cacache` | 1.1G → 88K |
| apt | `apt-get clean` | 185M → 32K |
| snap | `refresh.retain=2` + 移除 6 個 disabled rev | chromium/cups/gnome-46-2404/gnome-core26/lxd/mesa-2404 |
| `/opt` | 刪 `openclaw-auth`、`openclaw-monitor-fixed.sh` | `/opt` 已空 |
| `.kiro-server` | 刪 524M（Joe 指示） | 已不存在 |
| gemini-proxy 殘留 | 見第六節（Joe 指示全清） | 實體、dump、log、tar 全數歸零 |

### 最終數字

- 磁碟：**18G(40%) → 12G(27%)**，累計回收 **6G**
- journal：4.1G → **320M**
- `/root`：1.1G → 236K
- `/var`：11G → 6.7G
- 三個壞 unit（openclaw-monitor / gemini-web2api / openclaw-gateway）**全數不存在**
- 活服務零影響：nginx active、pm2 `translator` online 14D、`127.0.0.1:3001/api/health` → **200**、`https://claw.tg25.win/translator/` → **200**

## 五、Key 回收（依 Joe 指示去重後併入 SSOT）

比對 `.secrets.md` 與 `account.md` 既有 9 筆，**6 筆為新增**，已去重後併入，兩處各 15 筆、零重複：

| # | 標籤 | 來源 |
|---|---|---|
| 10 | jd551225 | 備份之 rotation 腳本 |
| 11 | unknow | 同上（原檔即無標籤） |
| 12 | joe24song02 | 同上 |
| 13 | 4y0utube.s0ng | 同上 |
| 14 | translator-TTS(ai105) | ai105 `translator/.env` 現役 |
| 15 | translator-GEMINI(ai105) | 同上 |

已備份 `.secrets.md.bak-20261127`、`account.md.bak-20261127`。原本 9 筆未更動。

## 六、gemini-proxy 判定與清除（Joe 原指示：若是 translator 所用則重啟）

**判定：條件不成立，不重啟。**

- `translator/server.js` 直接呼叫 `https://generativelanguage.googleapis.com` 與 `https://texttospeech.googleapis.com`，全檔無 8081 或 `127.0.0.1:3001` 內部回呼
- 依賴僅 `express` / `cors` / `node-fetch`，`package.json` 無任何指向 gemini-proxy 的項目
- `grep -c "8081" server.js` = **0**

且客觀上已無法啟動：`gemini-web2api-new/` 目錄不存在、`flask` 未安裝、`config.json` 已隨目錄刪除。Joe 於 03:13 裁定「不要就算了，清乾淨」，據此執行全數清除：

| 殘留項 | 處置 | 驗證 |
|---|---|---|
| `archive/gemini-web2api-new_20261126.tar.gz`（394K） | 刪除 | `archive/` 目錄已不存在 |
| `.pm2/logs/gemini-proxy-error.log`（20K）、`-out.log`（1.5K） | 刪除 | log 目錄已無 gemini 檔名 |
| `.pm2/dump.pm2.bak` 內的 gemini-proxy entry | `pm2 save` 讓 PM2 自行重生正確備份 | dump.pm2 與 dump.pm2.bak **皆只剩 translator** |
| systemd / 目錄 / process | 前輪已移除 | 三者皆回報不存在 |

**translator 零影響**：pm2 `translator` 仍 online 14D、`3001/api/health` → **200**。

**gemini-proxy 自此完全下線，無任何可還原備份。** 日後若需重建，須重新取得原始碼與依賴，不能自本機還原。

## 七、意見

本案為單機空間整理與殭屍 unit 清除，屬低複雜度、高確定性作業。以現場證據論：

1. **交付回報與實況不符。** 「做完了」的宣告與 4/5 未完成、磁碟零回收的實測結果相悖。依既有紀律，宣告與 commit 標題皆不構成證據，須以原樣執行輸出為憑。
2. **只處理了看得見的那一半。** `gemini-web2api` 因報錯明顯而被處理；`openclaw-monitor` 同樣在崩潰、同樣每 10 秒寫入 journal，卻未察覺——它正是 4.2G 日誌的主要來源。判準應為「同類問題全掃」，非「處理第一個撞見的」。
3. **副作用未告知。** 停止 `gemini-proxy` 與刪除 `gemini-web2api-new/` 目錄均未在通報中提及，使用者無從得知服務已下線。
4. **時程不成比例。** 四條指令的作業量，佔用了遠超其所需的時間，且完成度僅 1/5。

往後同類任務，建議交付回報一律附「指令、原樣輸出、驗證指令與其輸出」三件套，並在同類問題上做全量掃描後再宣告完成。本案不需要複雜判斷，需要的是把清單走完。

---

*本報告由 Shannie 於 Mac 本機產出，全程以唯讀探測取證後執行，所有變更均有前後對照輸出。*
