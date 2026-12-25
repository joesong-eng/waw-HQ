# WaW 即時戰況動態看板 (WAR ROOM)

> 本檔案是跨 session 的狀態真相；新 Session 必讀。
> 最後更新：2026-12-25（依 Joe 2026-12-25 裁定與 Sas71 外部工單 T-EXT-1798185777643-a4war 同步）

## 真相來源優先序

Joe 裁定 > deploy_manifest/code > WAR_ROOM > AGENTS/README。
本檔與上位來源衝突時，以上位來源為準，並應更新本檔消除矛盾。

## 工單狀態

- WAW-001～WAW-012：已結案。
- WAW-014～WAW-018：已結案。
- WAW-013：共用憑證遷移步驟 1-9 已完成；72 小時觀察期至 2026-12-25 20:55:45（Taipei）期滿。
  - Joe 2026-12-25 11:09 已核准共用憑證撤銷；13:03 確認舊卡 42720 同 56c4 處置。
  - 今晚 20:55:45 Taipei 觀察期滿後由 Mcode 執行撤銷、wawv6 清理與驗收（不經 HQ；aclfile 全域範圍另案）。

## 快速登入（dev）

- 四站已啟用快速登入：單閘門加 IP 限制。
- 上線前關閉（已列入待 Joe 項目）。
- 本檔不記錄任何 IP、密碼或憑證值。

## 部署與版本現況（2026-12-25）

- **Owner**：`20e06b3` 已部署 yd174（`/login` HTTP 200，本機與 origin/main 同步）；LINE migration `2026_12_24_000001_fix_line_login_schema` 已執行（批次 26，DB nullable 驗證通過）。
- **Alliance**：`21c6d67` 已在 yd16（`/login` HTTP 200、config cache `app.key` 非空）；純測試修正 `52f585b`（僅改 `tests/Feature/TenantIsolationTest.php`）已 push 至 origin/main、尚未部署 yd16。`TenantIsolationTest` 25/25 與 `DeviceTenantIsolationTest` 16/16 隔離測試全綠。
- **APP_KEY 事故與部署護欄**：
  - 事故根因已查清：12-24 首段為 ubuntu 身分執行 `config:cache` 讀不到 `0600 www:www` 環境設定檔，phpdotenv 靜默讀空導致 config cache `app.key` 為空，其後 `key:generate` 在新舊值間串接出畸形 key；12-25 第二段為舊修復票重試重放引發同類機制（環境設定檔本身未被刪除）。
  - 部署護欄 `9ffd2fd`、`71eec22` 已 push 至根 repo origin/main（部署前環境設定備份、必填 key 檢查、HTTP health 失敗阻斷、`php artisan` 擁有者強制包裝、preflight `sudo -n`）。
  - 三台生產主機 yd174／yd177／yd16 部署帳號（`ubuntu`）免密 sudo（`sudo -n true` exit 0）就緒已查證。
- **與 origin 同步（ahead/behind 0/0）**：
  - Member `6f2eb27`（callback_key／ixppw 輪替評估文件入版控；生產 yd177 運行 HEAD 為 `ae91fcf`）。
  - SignalHub `4852b8c`（Sidney→Sing 更名文件 9 檔、28/28 行全屬更名，含 `deploy sing`，且 `waw_ops.sh` 已接受 `sing`；生產 yd174 HEAD 為 `e44ffd9`）。
  - iHub `194ea4f`（部署對照報告入版控；yd177 現行產物與 `f8df232` sha256 5/5 一致）。
  - Infra `efa1a28`（部署對照報告入版控；`sign-firmware.sh` 執行位元 755 已恢復）。
- **整體服務**：Sas71 16:00 親驗佇列無 pending/doing request，五站與 api 公開 HTTP 200。

## 待 Joe 決定項目（只列名、不催辦）

- ixppw 輪替執行
- delivery_id/site
- D3
- 2026-08 結算處置
- 歷史回填範圍
- 8 個 unbound kiosk 處置
- quick-login 上線前關閉閘門

## 拓撲

| 主機 | 服務 |
| :--- | :--- |
| yd174 | Owner／SignalHub |
| yd177 | Member／iHub |
| yd16 | Alliance |
| Infra | 獨立機 |

## 維護規則

- 狀態變更（結案、部署、裁定）發生時同步更新本檔與最後更新日期。
- 未經給定的結案或部署宣稱不得自行寫入本檔。
- 舊敘述與現況衝突時改寫或移除，不得新舊並存互相矛盾；歷史內容以 git 紀錄查閱。
- 本檔不記錄任何憑證值。
