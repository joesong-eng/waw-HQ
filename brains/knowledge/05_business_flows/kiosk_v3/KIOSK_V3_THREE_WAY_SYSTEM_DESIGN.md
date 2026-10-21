# Kiosk v3 兌幣儲值三端拓撲全鏈路系統設計規格書
# (System Architecture & Interactive Design Specification)

**文件路徑**：`brains/knowledge/05_business_flows/kiosk_v3/KIOSK_V3_THREE_WAY_SYSTEM_DESIGN.md`  
**版本**：v3.0.0 (Production Blueprint)  
**發起人**：Joe ＆ HQ 總指揮  
**適用角色**：Mina (Member 玩家端)、Hubie (iHub 平板端)、Fio (兌幣卡韌體)、Ina (Infra 中樞)  
**狀態**：APPROVED / READY_FOR_DISPATCH  
**建立日期**：2026-10-19  

---

## 壹、設計背景與痛點根因 (RCA)

### 1.1 現場故障現象（老邱實測 Session 1086/1087/1088）
1. **阻斷式彈窗死卡**：第 1 張鈔票捲入後，iHub 平板在 3 秒後強制跳出 `next-step-modal`（【繼續兌換】與【離開】），且完全沒有自動關閉機制，死死遮蔽螢幕。
2. **第二張塞鈔無反應與總額未累加**：因彈窗未關，阻擋了後續投幣刷新；且舊版文案只顯示單次代幣（`tokensThisRound`），未呈現「本次已累計投入法幣（`total_deposited`）」，造成玩家恐慌以為吃錢。
3. **主控權打架**：舊架構假設「手機不在身邊」，強迫人在平板上做金流裁決；但現場真實情況是「玩家一手拿手機、一手塞鈔票站在機台前」，雙端主控權互相衝突，易觸發逾時滅燈。

### 1.2 舊版設計缺陷（舊規格 `kiosk_three_screen_ux_flow.md`）
- 舊規格第 `st3.1.2` 條款硬性規定：「STACKED 完成後必須進入 DISABLED，等待人去按平板上的【繼續兌換】發送 MQTT enable」。這正是連續塞鈔卡死的直接罪魁禍首。

---

## 貳、三端實體拓撲與網路協定架構 (Three-Way Topology)

```
========================================================================================
【現場實體空間（現場 50 公分物理共域）】
========================================================================================

    ┌──────────────────────────┐             ┌──────────────────────────┐
    │     玩家手持設備         │             │    iHub 平板 (Android)   │
    │  (Member 玩家手機 PWA)   │             │ (固定在機台正面 / 預設看板) │
    │                          │             │                          │
    │  - 鏡頭掃碼發起綁定      │             │  - 固定載入 ihub.tg25.win │
    │  - 唯一業務控制器        │             │  - 帶有 screen_mac 身分   │
    │  - 掌握【完成兌幣】權限  │             │  - 接收 Reverb WS 廣播    │
    └─────────────┬────────────┘             └─────────────▲────────────┘
                  │                                        │
                  │ (4G/Wi-Fi HTTPS)                       │ (4G/Wi-Fi Reverb WS)
                  ▼                                        │
==================│========================================│============================
【雲端大腦中樞 (Cloud Central Services)】                  │
==================│========================================│============================
                  │                                        │
                  │  POST /api/kiosk/bind                  │
                  ▼                                        │
    ┌───────────────────────────────────┐                  │
    │   Member 玩家服務 (yd177)         │                  │
    │   https://win.tg25.win            │                  │
    │                                   │                  │
    │   1. 驗證玩家 Sanctum Token       │                  │
    │   2. 鎖定 active KioskSession     │                  │
    │   3. 收到 Escrow 立即 Auto-Stack  │                  │
    │   4. 收到 Stacked 執行錢包入帳    │                  │
    │   5. 觸發 Reverb WebSocket 廣播 ──┼──────────────────┘
    └─────────▲───────────────┬─────────┘ (推播 KioskSessionUpdated)
              │               │
  Webhook 轉發│               │ MQTT Publish 指令 (enable / stack / disable)
  (/internal/ │               ▼
  kiosk/*)    │   ┌───────────────────────────────────┐
              │   │   Infra 基礎設施 (yd141 / api)    │
              │   │   MQTT Broker (EMQX) + Listener   │
              │   │                                   │
              │   │   - 維護 screen_mac ↔ node_id     │
              │   │   - 監聽 kiosk/{mac}/event        │
              └───┼── 轉發 Webhook 給 Member          │
                  │   - 發布指令至 kiosk/{mac}/cmd    │
                  └───▲───────────────┬───────────────┘
                      │ (MQTT QoS 1)  │ (MQTT QoS 1)
                      │               │
======================│===============│=================================================
【機箱內部硬體 (Cabinet Hardware)】   │
======================│===============│=================================================
                      │               │
                  ┌───┴───────────────▼───┐
                  │   IOTkiosk_v0 兌幣卡   │
                  │      (ESP32 主控)     │
                  │                       │
                  │  - MAC: 3c0f02d42720  │
                  │  - 管理 NVS Lifetime  │
                  │  - 執行 RS232 狀態機  │
                  └───▲───────────────┬───┘
                      │ (UART 9600)   │ (UART 9600)
                      │ 0x81/0x10     │ 0x3E/0x02/0x5E
                      │               ▼
                  ┌───┴───────────────────┐
                  │    TP 系列 RS232 紙鈔機│
                  │   (104U Protocol 機頭) │
                  │                       │
                  │  - 綠燈/紅燈狀態指示  │
                  │  - 實體進鈔、暫存、壓箱│
                  └───────────────────────┘
```

---

## 參、三端核心角色職責定義 (Separation of Concerns)

| 端點 | 角色定位 | 核心職責 | 禁制條款 (Anti-Patterns) |
|:---|:---|:---|:---|
| **iHub 平板**<br>(HUB-003) | **純動態視覺看板**<br>(Digital Signage) | 1. 待機時展示動態 QR Code。<br>2. 綁定後顯示玩家暱稱與「🟢 請投入紙鈔」。<br>3. 連續塞鈔時**即時跳動中央超大字本次累計總額**。<br>4. 播放光暈粒子動效與聲光回饋。<br>5. 收到結束事件顯示大綠勾感謝畫面。 | ❌ **嚴禁在畫面上保留任何可點擊按鈕**。<br>❌ **嚴禁跳出 `next-step-modal` 等阻斷式彈窗**。<br>❌ 嚴禁發起 Session 結束請求（除工程測試模式外）。 |
| **Member 手機**<br>(MEM-005) | **唯一業務操作控制器**<br>(Master Controller) | 1. 鏡頭掃碼發起綁定。<br>2. 顯示個人錢包餘額與機台即時換算匯率。<br>3. 即時同步本次累計存入總額。<br>4. **常駐唯一的【完成兌換】按鈕**，由玩家親自決定何時結算離開。 | ❌ 塞鈔讀取中（Escrow）禁止點擊結束（自動反灰防抽拉）。<br>❌ 前端嚴禁使用 `+=` 自行累加金額，必須嚴格對齊後端 `total_deposited`。 |
| **硬體兌幣卡**<br>(IOTkiosk_v0) | **實體紙鈔狀態機**<br>(Hardware State Engine) | 1. 透過 RS232 驅動紙鈔機機頭（104U 協議）。<br>2. 收到鈔票上報 `escrow`。<br>3. 收到後端 `stack` 指令收鈔入箱。<br>4. 入箱完成上報 `stacked` 並自動保持 `IDLE` 綠燈就緒。<br>5. 管理 NVS 累加器（`lifetime_total`）作為對帳唯一真值。 | ❌ 嚴禁在吃完一張鈔票後私自進入 `DISABLED`。<br>❌ 嚴禁在未收到合法 Session 命令前擅自收鈔。 |

---

## 肆、v3 全鏈路生命週期與事件時序 (Lifecycle Specification)

### 階段 1：身分建立與就緒 (Onboarding & Binding)
1. **平板待機**：
   - iHub 平板向 Infra 查詢身分（`GET /kiosk/node-id?screen_mac=STB-XXXX`），取得 `node_id = kiosk_002`，`esp32_mac = 3c0f02d42720`。
   - iHub 向 Member 請求 Token 並繪製動態 QR Code（5 分鐘倒數刷新）。
   - 此時紙鈔機維持 🔴 紅燈（`DISABLED`），防止未綁定吞鈔。
2. **手機掃碼**：
   - 玩家開啟手機鏡頭掃碼，呼叫 `POST /api/kiosk/bind`。
   - Member 伺服器驗證成功，建立 `KioskSession`（狀態 `active`，鎖定會員）。
   - Member 透過 Infra 發送 MQTT `enable (0x3E)` 給 ESP32，紙鈔機馬達啟動亮 🟢 綠燈。
   - Member 透過 Reverb 廣播 `MemberBoundToKiosk`。
3. **畫面聯動**：
   - **iHub 平板**：切入待機塞鈔看板，顯示「老邱 歡迎光臨」，中央大字「本次累計存入：NT$ 0」，提示「🟢 請投入紙鈔」。
   - **Member 手機**：切入 v3 兌換主控台，顯示累計 NT$ 0，亮起【完成兌換】按鈕。

---

### 階段 2：連續塞鈔與即時入帳循環 (Continuous Deposit Loop)
*本階段設計允許玩家以任意節奏連續投入紙鈔（100 / 500 / 1000），全程零阻斷。*

```
[玩家塞入紙鈔]
      │
      ▼
1. 紙鈔機吸入 (Escrow 暫存)
   - UART 送出 0x81 -> 0x4x (面額代碼)
   - ESP32 進入 BA_STATE_ESCROW，發布 MQTT kiosk/{mac}/event (type: escrow)
   - Infra 轉發 Webhook POST /internal/kiosk/escrow 給 Member
   - 【畫面聯動】：
     * iHub 平板：提示「🟡 鈔票讀取中，請稍候...」
     * Member 手機：提示「讀取中...」，【完成兌換】按鈕暫時反灰（Disable 防抽拉）
      │
      ▼
2. 雲端秒級 Auto-Stack 裁決
   - Member 確認有 active session，立即透過 Infra MQTT 發送 {"action": "stack"} 指令
   - ESP32 收到指令，送出 0x02 ACK 給紙鈔機馬達，狀態切換為 BA_STATE_STACKING
      │
      ▼
3. 鈔票捲入入箱 (Stacked 確認)
   - 鈔票完全掉入錢箱，紙鈔機 UART 回傳 0x10 STACKED
   - ESP32 更新 NVS 累加器 (+面額)，發布 MQTT kiosk/{mac}/event (type: stacked)
   - ESP32 狀態自動復位至 BA_STATE_IDLE，紙鈔機維持 🟢 綠燈就緒！
   - Infra 轉發 Webhook POST /internal/kiosk/stacked 給 Member
      │
      ▼
4. 核心金融記帳與即時推播
   - Member 伺服器：
     * 冪等性檢查 (event_id)
     * 寫入 kiosk_transactions
     * 玩家錢包入帳 (depositFromKiosk)
     * Session 累加 total_deposited
     * 觸發 Reverb WebSocket 廣播 KioskSessionUpdated
      │
      ▼
5. 雙端即時動態反饋 (Zero-Modal Realtime Feedback)
   - iHub 平板 (大看板)：
     * 中央超大字即時滾動跳增為最新累計值：NT$ ${e.total_deposited}
     * 噴發 +${e.tokens_credited} 代幣光暈粒子動畫
     * 提示文字切回「🟢 請繼續投入紙鈔（支援 100 / 500 / 1000）」
     * ❌ 絕對不彈出任何 Modal！
   - Member 手機 (主控台)：
     * 本次累計即時跳增為 NT$ ${e.total_deposited}
     * 錢包代幣餘額同步增加
     * 【完成兌換】按鈕恢復亮起，隨時可按
      │
      ▼
[玩家可立即塞入下一張鈔票 ── 重複回到步驟 1]
```

---

### 階段 3：兌換結束與結算離場 (Session Completion)
1. **玩家主動結束**：
   - 玩家塞完所有紙鈔，在**自己的手機上**點擊【完成兌換】按鈕。
   - 手機向 Member 發送 `POST /api/kiosk/complete`。
2. **機台安全滅燈**：
   - Member 將 `KioskSession` 標記為 `ended`。
   - Member 透過 Infra 發送 MQTT `disable (0x5E)` 給 ESP32，紙鈔機即刻滅燈變 🔴 紅燈，關閉進鈔口。
   - Member 透過 Reverb 廣播 `KioskSessionEnded`。
3. **離場結算展示**：
   - **Member 手機**：彈出「兌換成功！已入帳至您的錢包」，平滑返回首頁 Dashboard 大廳。
   - **iHub 平板**：切換為結算完成全螢幕卡片，展示大綠勾、本次存入總額 NT$ X、換算獲得 Y 枚代幣，3 秒倒數後自動切回階段 1 的動態 QR Code，迎接下一位客人。

---

## 伍、異常邊界防禦機制 (Fail-Safe & Edge Cases)

1. **實體離場防禦（玩家投幣後直接走人、未點結束）**：
   - **雙重逾時保險**：
     - 若紙鈔機回到 IDLE 後，連續 90 秒未收到任何新鈔票 Escrow 事件；
     - 伺服器定時任務或心跳檢測自動觸發 Session 結算退出，發送 `disable` 滅燈，並推播 `KioskSessionEnded`。
     - 徹底杜絕下一位路人走過來直接投幣入到前人帳戶的漏洞。
2. **連續塞鈔物理冷卻互鎖（Motor Jam Protection）**：
   - 紙鈔機從吸入到完全壓平約需 1.5 ~ 2.0 秒。在 `BA_STATE_STACKING` 期間：
   - 平板大螢幕保持「🟡 讀取中」提示，綠燈暫滅。
   - 只有收到硬體 `0x10 STACKED` 且狀態恢復 `IDLE` 後，平板大螢幕才亮起「🟢 請繼續投入紙鈔」，在視覺上自然引導玩家的操作節奏，防止硬塞卡鈔。
3. **網路抖動與斷線保險**：
   - 若現場 4G/Wi-Fi 突發斷線，ESP32 韌體具備 15 秒 Fail-Safe 超時：
   - 若在 Escrow 狀態下 15 秒內未收到雲端 `stack` 指令，ESP32 自動命令紙鈔機執行 `0x0F Reject` 退鈔，確保玩家現金不被吞沒。

---

## 陸、工程實施分工 (Task Allocation)

| 責任 Agent | 所屬專案 | 交付成果標的 |
|:---|:---|:---|
| **Hubie** | `PROJECT/iHub` | 1. 徹底廢除 `showNextStepModal` 及其 HTML/CSS。<br>2. 移除平板所有點擊按鈕，重構成「純大字動態看板」。<br>3. 監聽 `KioskSessionUpdated`，以 `e.total_deposited` 絕對真值刷新中央超大字。<br>4. 確保舊機台身分綁定不受影響。 |
| **Mina** | `PROJECT/Member` | 1. 開發全新獨立視圖 `welcome-v3.blade.php`（或 `/v3/kiosk` 控制台）。<br>2. 實作常駐【完成兌換】按鈕與 Escrow 反灰邏輯。<br>3. 修正前端累加邏輯，全面改用後端真值 `total_deposited`。<br>4. 正規化 `end_reason` 欄位映射，修復 SQL `1265 Data truncated` 報錯。 |
| **Ina** | `PROJECT/Infra` | 確保 MQTT Broker QoS 1 穩定性，維持 `kiosk/{mac}/event` 與 `cmd` 雙向轉發。 |
| **Fio** | `PROJECT/IOTkiosk_v0` | 驗證 `ba_handle_result` 在收到 `STACKED` 後自動保持 `IDLE` 綠燈就緒，無需外力 enable。 |

---

## 柒、驗收鐵證標準 (Acceptance Criteria)

1. **現場操作流暢度**：
   - 連續塞入 3 張紙鈔（例：100 ➡️ 500 ➡️ 1000），平板與手機中央數字流暢跳轉為：`100` ➡️ `600` ➡️ `1,600`。
   - **全程零彈窗遮蔽、零阻斷、無需在每一張之間手動按確認**。
2. **手機主控權驗證**：
   - 平板無任何按鈕可按；
   - 玩家在手機上點擊【完成兌換】，機台在 1 秒內滅燈變紅燈，平板跳出感謝大綠勾並在 3 秒後回到 QR Code 待機。
3. **系統日誌健康度**：
   - 伺服器 Laravel Log 零 SQL 報錯、零 Exception。
   - 端到端推播延遲維持在 200ms 以內。
