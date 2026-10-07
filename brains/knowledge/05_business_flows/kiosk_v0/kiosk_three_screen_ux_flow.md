# Kiosk 三端畫面 UX 流程（用戶體驗視角）

> **版本**: 5.1.0
> **日期**: 2026-05-11 (UTC+8)
> **來源**: 實際代碼查證（iHub/src/main.js、Member/resources/views/welcome.blade.php）
> **狀態**: ✅ 設計定稿

---

## 畫面清單總覽

### iHub 畫面

| 畫面 | stage | 說明 |
|------|-------|------|
| A | `stage-idle` | 待機 |
| B | `stage-qr_ready` | QR Code 顯示中 |
| C | `stage-active` | 等待投幣（會員已綁定） |
| D | escrow-modal（浮層） | Escrow 確認框（疊在 C 上） |
| C' | `stage-active`（escrow 消失後） | 處理中 |
| C'' | `stage-active`（toast 顯示中） | 入帳成功 toast |
| E | next-step-modal（浮層） | 選擇繼續或離開（疊在 C'' 上） |
| F | `stage-completed` | 結算 |

### Member 畫面

| 畫面 | currentView | 說明 |
|------|-------------|------|
| 1 | `dashboard` | 首頁 |
| 2 | `scanner` | 掃碼器 |
| 3a | `exchange` / waiting | 兌換中 — 等待投幣 |
| 3b | `exchange` / depositing | 兌換中 — 已入帳 |
| 3c | `exchange` / settling | 兌換完成結算 |
| 3d | escrow overlay（浮層） | 交易進行中（疊在 3a 或 3b 上） |
| 4 | `history` | 交易明細 |

### sim-bill 畫面

| 狀態 | ba_state | 燈號 |
|------|----------|------|
| R | `DISABLED` | 🔴 紅燈 |
| G | `IDLE` | 🟢 綠燈 |
| Y | `ESCROW` | 🟡 黃燈閃爍 |
| B | `STACKING` | 🔵 藍燈閃爍 |
| Y2 | `REJECTING` | 🟡 黃燈閃爍 |

---

## 按鈕清單與決策狀態

### iHub 按鈕

| 按鈕 | 所在畫面 | 功能 |
|------|---------|------|
| [取消並返回] | B | `resetToIdle()` 回畫面 A |
| [結束兌換] | C | `completeSession('ihub_force_ended')` → 畫面 F |
| [確認入鈔] | D | `confirmEscrow()` |
| [取消退鈔] | D | `rejectEscrow()` |
| [↩ 繼續兌換] | E | `continueExchange()` 回畫面 C |
| [離開] | E | `completeSession('ihub_manual')` → 畫面 F |
| [點擊提前返回] | F | `resetToIdle()` 回畫面 A |

### Member 按鈕

| 按鈕 | 所在畫面 | 功能 |
|------|---------|------|
| [掃碼 Scan to Play] | 1 | `openScanner()` → 畫面 2 |
| [✕ 關閉] | 2 | `closeScanner()` 回畫面 1 |
| [確認]（手動輸入） | 2 | `onScanSuccess()`（測試用） |
| [立即返回主頁] | 3c | `exitExchangeFlow()` 回畫面 1 |

---

## 核心設計原則

**所有金流裁決動作必須在 iHub 平板上操作，不可在手機上。**

理由：手機不在機台旁邊。若允許手機確認，會發生：
1. 上一個客人沒按結束就離開
2. 下一個客人走到機台前投幣
3. 上一個客人的手機收到確認請求
4. 上一個客人在遠端確認 → 錢入帳給上一個人

因此：
- ✅ **iHub 平板**：確認入鈔、取消入鈔、繼續兌換、離開（唯一裁決方）
- ✅ **Member 手機**：純顯示狀態，無裁決按鈕
- ✅ **sim-bill**：模擬紙鈔機物理動作

---

## 三端角色定義

| 端 | 位置 | 操作者 | 職責 |
|----|------|--------|------|
| **iHub** | 固定在機台旁 | 在場的人（客人或工作人員） | 所有裁決動作 |
| **sim-bill** | 固定在機台旁 | 模擬紙鈔機 | 顯示燈號、模擬投幣 |
| **Member 手機** | 客人手上 | 客人 | 掃碼綁定、查看狀態、查看餘額 |

---

## st1. 機台空閒待機

| 端 | 畫面 |
|----|------|
| **iHub** | 「點擊開始兌幣」待機畫面 |
| **Member** | 首頁，掃碼器入口 / 兌換紀錄 |
| **sim-bill** | 🔴 紅燈（DISABLED），投幣按鈕禁用 |

---

## st1.1. iHub 點擊「開始兌幣」

| 端 | 畫面 |
|----|------|
| **iHub** | 顯示 QR Code + 5 分鐘倒數 |
| **Member** | 不變（首頁，等待掃碼） |
| **sim-bill** | 不變（🔴 紅燈） |

> 5 分鐘內未掃碼 → iHub 自動回 st1

---

## st2. 手機掃碼綁定成功

> 會員用手機掃描 iHub 上的 QR Code。

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 切換畫面 C：顯示會員卡（姓名、餘額）、「請投入鈔票」、Awaiting Deposit...；底部 [結束兌換] enabled；5 分鐘 idle timer 啟動 | `.MemberBoundToKiosk` |
| **Member** | 切換畫面 3a（waiting）：「等待投幣」、面額標籤 100/500/1000、頂部警告條 | 掃碼 API 成功後 |
| **sim-bill** | 🟢 綠燈（IDLE），[100] [500] [1000] 按鈕 enabled | MQTT `enable` → SSE |

---

## st3. 送入紙鈔（sim-bill 點擊 [100]）

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 彈出 escrow modal：「入帳確認中」、會員姓名、手機末4碼、投入金額 $100、獲得代幣 100 Tokens、[確認入鈔] [取消退鈔]、底部計時條 15s | `.KioskEscrowPending` |
| **Member** | escrow overlay 蓋上：⏳ 旋轉動畫、「交易進行中...」、倒數 15s（無確認/拒絕按鈕） | `.KioskEscrowPending` |
| **sim-bill** | 🟡 黃燈閃爍（ESCROW），投幣按鈕 disabled | iHub Server 自動發 |

---

## st3.1. 確認入鈔（按下「確認入鈔」瞬間）

| 端 | 畫面 |
|----|------|
| **iHub** | escrow modal 消失；「請投入鈔票」和「Awaiting Deposit...」隱藏；顯示「⏳ 處理中，請稍候...」（黃色）；底部 [結束兌換] disabled |
| **Member** | escrow overlay 消失；底層畫面不變（waiting 或 depositing） |
| **sim-bill** | 不變（🟡 黃燈閃爍 ESCROW） |

---

## st3.1.1. 收到入帳成功通知（`.KioskSessionUpdated`，約 1-3 秒後）

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 「處理中」切換為「✅ +100 代幣，餘額 XXX」（綠色 toast）；會員卡餘額更新；粒子噴發動畫 | `.KioskSessionUpdated` |
| **Member** | 飛入動畫「+100」；切換畫面 3b（depositing）：「本次累計 100 代幣」、60 秒倒數重置、餘額更新 | `.KioskSessionUpdated` |
| **sim-bill** | 🔵 藍燈（STACKING）→ 500ms → 🟢 綠燈（STACKED）→ 1.5s → **� 紅燈（DISABLED）**，錢盒 +100。**STACKED 完成後必須進入 DISABLED，投幣按鈕 disabled，等待 iHub 操作** | SSE `stack` |

> **設計原則**：每張鈔票 STACKED 後，sim-bill 必須先回到 🔴 紅燈（DISABLED），讓用戶在 iHub 選擇「繼續兌換」或「離開」。按下 [↩ 繼續兌換] 後，iHub 發送 MQTT `enable` 指令，sim-bill 才變回 🟢 綠燈（IDLE）。

---

## st3.1.2. 3 秒後 toast 消失，彈出選擇 modal

| 端 | 畫面 |
|----|------|
| **iHub** | toast 隱藏；「請投入鈔票」和「Awaiting...」繼續隱藏（不恢復）；彈出 next-step-modal：✓ 綠圈、「入帳成功！」、「已獲得 100 代幣，帳戶餘額 XXX 代幣」、[↩ 繼續兌換] [離開] |
| **Member** | 不變（depositing 狀態，60 秒倒數繼續跑） |
| **sim-bill** | � 紅燈（DISABLED），投幣按鈕 disabled，等待 iHub 操作 |

---

## st3.1.2a. 繼續兌換（按「繼續兌換」）

| 端 | 畫面 |
|----|------|
| **iHub** | modal 消失；「請投入鈔票」和「Awaiting Deposit...」恢復顯示；[結束兌換] 按鈕 enabled；idle timer 重置；發送 MQTT `enable` 指令 |
| **Member** | 不變（depositing 狀態，60 秒倒數繼續跑） |
| **sim-bill** | 收到 MQTT `enable` → 🟢 綠燈（IDLE），投幣按鈕 enabled，等待下一張 |

> 回到 st3（等待下一張投幣）

---

## st3.1.2b. 離開（按「離開」）

> iHub 呼叫 `completeSession('ihub_manual')`，等待 `.KioskSessionEnded`

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | modal 直接消失；等待 `.KioskSessionEnded`；切換畫面 F（stage-completed）：「兌換完成」、「本次成功兌換 N 枚代幣」、「系統將於 8 秒後自動返回」 | `.KioskSessionEnded` |
| **Member** | 切換畫面 3c（settling）：「兌換完成」、「本次兌換 N 代幣」、「目前餘額 N 代幣」、「X 秒後自動返回」、[立即返回主頁] | `.KioskSessionEnded` |
| **sim-bill** | 收到 MQTT `disable` → 🔴 紅燈（DISABLED），投幣按鈕 disabled | SSE `disable` |

> 8 秒後回 st1

---

## st3.1.x. 入帳失敗（後端錯誤）

| 端 | 畫面 |
|----|------|
| **iHub** | 「處理中」切換為「❌ 交易失敗，請洽客服櫃檯」（紅色） |
| **Member** | 顯示「交易失敗，請洽客服櫃檯」 |
| **sim-bill** | 維持 🟢 綠燈（IDLE）（鈔票已入盒，需人工對帳） |

---

## st3.2. 取消入鈔（按「取消退鈔」）

> 取消入鈔只是「這張不要」，session 繼續有效，可繼續投幣。

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | escrow modal 消失；顯示「↩ 退鈔中...」（灰色，1 秒後隱藏）；「請投入鈔票」和「Awaiting...」維持顯示；底部按鈕 enabled | 按下後立即 |
| **Member** | escrow overlay 消失；底層畫面不變（waiting 或 depositing） | overlay 關閉 |
| **sim-bill** | 🟡 黃燈閃爍（REJECTING）→ 🟢 綠燈（IDLE），退鈔動畫，投幣按鈕 enabled | SSE `reject` |

> 回到 st3（session 保留，可繼續投幣）

---

## st3.x. Escrow 15 秒超時（無人確認）

> 超時只是「這張來不及確認」，session 繼續有效，可繼續投幣。

| 端 | 畫面 |
|----|------|
| **iHub** | escrow modal 消失（倒數到 0）；顯示「⏱ 確認超時，鈔票已自動退回」（橘色，3 秒後隱藏）；「請投入鈔票」和「Awaiting...」維持顯示；[結束兌換] 按鈕 enabled |
| **Member** | escrow overlay 消失（倒數到 0 自動關閉）；底層畫面不變（waiting 或 depositing） |
| **sim-bill** | 韌體 Fail-Safe 自動退鈔：ESCROW → 🟡 REJECTING → 🟢 IDLE，投幣按鈕 enabled |

> 回到 st3（session 保留，可繼續投幣）

---

## st4. 結束兌換

### st4.0. iHub 按「結束兌換」（畫面 C 底部按鈕）

> iHub 呼叫 `completeSession('ihub_force_ended')`，等待 `.KioskSessionEnded`

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 切換畫面 F（stage-completed）：「兌換完成」、「本次成功兌換 N 枚代幣」、「系統將於 8 秒後自動返回」 | `.KioskSessionEnded` |
| **Member** | 切換畫面 3c（settling）：「兌換完成」、「本次兌換 N 代幣」、「目前餘額 N 代幣」、「X 秒後自動返回」、[立即返回主頁] | `.KioskSessionEnded` |
| **sim-bill** | 🔴 紅燈（DISABLED），投幣按鈕 disabled | SSE `disable` |

> 8 秒後回 st1

### st4.1. iHub 5 分鐘 idle timer 到期

> iHub 自動呼叫 `completeSession('ihub_timeout')`

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 切換 stage-completed：「兌換完成」、「本次成功兌換 N 枚代幣」、「系統將於 8 秒後自動返回」 | `.KioskSessionEnded` |
| **Member** | exchangeState → settling：「兌換完成」、「本次兌換 N 代幣」、「X 秒後自動返回」 | `.KioskSessionEnded` |
| **sim-bill** | 🔴 紅燈（DISABLED），投幣按鈕 disabled | SSE `disable` |

> 8 秒後回 st1

### st4.2. Member 60 秒倒數到 0 自動結算

> Member 前端倒數到 0，自動呼叫 `finishExchange('timeout')`，後端結束 session，廣播 `.KioskSessionEnded`

| 端 | 畫面 | 觸發 |
|----|------|------|
| **iHub** | 切換畫面 F（stage-completed）：「兌換完成」、「本次成功兌換 N 枚代幣」、「系統將於 8 秒後自動返回」 | `.KioskSessionEnded` |
| **Member** | 倒數到 0 → 自動切換畫面 3c（settling）：「兌換完成」、「本次兌換 N 代幣」、「X 秒後自動返回」 | 倒數到 0 |
| **sim-bill** | 🔴 紅燈（DISABLED），投幣按鈕 disabled | SSE `disable` |

> 8 秒後回 st1

### st4.x. MQTT 斷線

| 端 | 畫面 |
|----|------|
| **iHub** | 顯示連線錯誤提示 |
| **Member** | 維持當前畫面，等待重連 |
| **sim-bill** | 🔴 紅燈（DISABLED，斷線 Fail-Safe） |

---

## 狀態轉換總覽

```
st1（待機）
  │ iHub 點擊「開始兌幣」
  ▼
st1.1（QR Code 顯示中，5 分鐘倒數）
  │ Member 掃碼成功
  ▼
st2（綁定完成，等待投幣）
  iHub: 畫面 C | sim-bill: 🟢 | Member: 畫面 3a
  │
  ├─ iHub 按「結束兌換」（st4.0）──▶ st4 → st1
  │
  │ sim-bill 點擊金額
  ▼
st3（Escrow 暫存，15 秒倒數）
  iHub: 畫面 D | sim-bill: 🟡 | Member: 畫面 3d
  │
  ├─ 確認入鈔 ──▶ st3.1（畫面 C'，處理中）
  │                 ▼ .KioskSessionUpdated
  │              st3.1.1（畫面 C''，入帳成功 toast）
  │                 ▼ 3 秒後
  │              st3.1.2（畫面 E，next-step-modal；sim-bill 🔴 紅燈）
  │                 ├─ 繼續兌換（st3.1.2a）──▶ iHub 發 MQTT enable → sim-bill 🟢 → 回到 st2
  │                 └─ 離開（st3.1.2b）──▶ st4 → st1
  │
  ├─ 取消退鈔（st3.2）──▶ 回到 st2（session 保留）
  │
  └─ 15s 超時（st3.x）──▶ 回到 st2（session 保留）

st4（結束）
  st4.0 iHub 按「結束兌換」──▶ 畫面 F → st1
  st4.1 iHub idle timer 到期 ──▶ 畫面 F → st1
  st4.2 Member 60s 倒數到 0 ──▶ 畫面 F → st1
  st4.x MQTT 斷線
```

---

## 關鍵技術對照

| 動作 | 訊號 | 發送方 |
|------|------|--------|
| 掃碼成功 → 綠燈 | MQTT `kiosk/{chip_id}/cmd {"action":"enable"}` | Member |
| 投幣 → Escrow | MQTT `kiosk/{chip_id}/event {"event_type":"escrow","amount":100}` | sim-bill（透過 iHub Server proxy） |
| **確認入鈔** | `POST api.tg25.win/api/kiosk/escrow/confirm {"kiosk_id":"..."}` | **iHub（唯一裁決方）** |
| **取消入鈔** | `POST api.tg25.win/api/kiosk/escrow/reject {"kiosk_id":"..."}` | **iHub（唯一裁決方）** |
| **繼續兌換 → 綠燈** | `POST ihub.tg25.win/api/simulator/command {"action":"enable"}` → MQTT enable | **iHub `continueExchange()`** |
| **結束 session** | `POST api.tg25.win/api/kiosk/session/{session_id}/end {"reason":"ihub_manual"\|"ihub_force_ended"\|"ihub_timeout"}` → Infra bridge → `win.tg25.win/api/kiosk/session/{id}/end` | **iHub `completeSession()`** |
| 入帳完成通知 | WebSocket `.KioskSessionUpdated` on `kiosk.{node_id}` | Member |
| Session 結束通知 | WebSocket `.KioskSessionEnded` on `kiosk.{node_id}` | Member |
| 結束 → 紅燈 | MQTT `kiosk/{chip_id}/cmd {"action":"disable"}` | Member |

---

## 待實作項目（Hubie）

> 代碼位置：`iHub/src/main.js`

| # | 類型 | 位置 | 要改什麼 |
|---|------|------|---------|
| 1 | 移除 HTML | `stage-active` | 移除 `id="complete-btn"` 和 `id="force-end-btn"`，新增 `id="end-btn"`（[結束兌換]） |
| 2 | 改 JS | `bindEvents()` | 移除 `complete-btn` 和 `force-end-btn` 的 click listener，改為 `end-btn` → `completeSession('ihub_force_ended')` |
| 3 | 改 JS | `setCompleteBtnsLoading()` | 改為操作 `end-btn`，移除對 `complete-btn` 和 `force-end-btn` 的引用 |
| 4 | 改 JS | `updateMemberUI()` | 移除 `force-end-btn` 的 textContent 更新（死代碼） |
| 5 | 改 JS | `confirmEscrow()` | `$('complete-btn')?.setAttribute('disabled', true)` 和 `$('force-end-btn')` 改為 `$('end-btn')` |
| 6 | 改 JS | `continueExchange()` | `$('complete-btn')?.removeAttribute('disabled')` 和 `$('force-end-btn')` 改為 `$('end-btn')` |
| 7 | 改 JS | `confirmEscrow()` 按下後 | 隱藏 `.deposit-title` 和 `.deposit-status` |
| 8 | 改 JS | `hideDepositFeedback()` 後 | 不恢復 `.deposit-title` 和 `.deposit-status`（繼續隱藏） |
| 9 | 改 JS | `continueExchange()` 按下後 | 恢復顯示 `.deposit-title` 和 `.deposit-status` |
| 10 | 改 JS | `resetToIdle()` | 完整重置 stage-active 的所有 UI 狀態（恢復 `.deposit-title`、`.deposit-status`、清空 feedback、重置按鈕、關閉 modal），確保第二輪掃碼後畫面正常 |

**不動的部分**：
- `.KioskSessionUpdated` 監聽邏輯
- `memberBalance`/`tokensThisRound` 更新
- `triggerBurst` 動畫
- `completeSession` 函數本體
- `rejectEscrow` 邏輯
- `next-step-modal` HTML 和樣式
- `stage-completed` 畫面
- `setupEngineeringWhisper` 邏輯
- `startIdleTimer` / `resetIdleTimer` 邏輯

---

## 待實作項目（Mina）

> 代碼位置：`Member/resources/views/welcome.blade.php`

| # | 類型 | 位置 | 要改什麼 |
|---|------|------|---------|
| 1 | 移除 HTML | 畫面 3a（waiting） | 移除 `[結束兌換]` 按鈕（`@click="finishExchange('manual')"`） |
| 2 | 移除 HTML | 畫面 3b（depositing） | 移除 `[繼續投幣（重置倒數）]` 按鈕（`@click="extendExchange"`）和 `[結束兌換]` 按鈕 |
| 3 | 清理 JS | `extendExchange()` | 函數可移除（按鈕移除後為死代碼，倒數已由 `.KioskSessionUpdated` 自動重置） |

**不動的部分**：
- `finishExchange()` 函數本體（仍被 60s 倒數到 0 的 `timeout` 路徑呼叫）
- `handleBeforeUnload`（瀏覽器關閉時的 best-effort 清理，合理保留）
- `startExchangeCountdown()` 邏輯
- `cleanupExchangeResources()` 邏輯
- `setupKioskEcho()` 邏輯
- `startEscrowCountdown()` 邏輯
- `showEscrowConfirm` overlay 顯示邏輯
- `exitExchangeFlow()` 邏輯

---

## 畫面詳細規格

### iHub 畫面

#### 畫面 A：待機（stage-idle）
- 文字：「點擊螢幕 開始兌幣」、「掃碼後投入鈔票，即可自動完成兌換」
- 操作：點擊畫面任意處 → 畫面 B

#### 畫面 B：QR Code（stage-qr_ready）
- 文字：「STEP 1 · 掃碼配對帳號」、QR Code、「有效時間 300s」、「請掃描上方 QR Code」、「使用 WAW APP 掃描，連結會員帳號」
- 按鈕：[取消並返回] → 畫面 A
- 計時：5 分鐘未掃碼 → 自動回畫面 A

#### 畫面 C：等待投幣（stage-active）
- 會員卡：頭像、姓名、#ID、末 4 碼、Account Balance N Tokens
- 投幣區：bill-slot 圖示、「請投入鈔票」（`.deposit-title`）、● Awaiting Deposit...（`.deposit-status`）
- 底部：[結束兌換] → 畫面 F（`completeSession('ihub_force_ended')`）
- 浮層：畫面 D（escrow modal）疊在上面

#### 畫面 D：Escrow 確認框（escrow-modal，浮在畫面 C 上）
- 文字：「入帳確認中」、會員姓名、手機末 4 碼、投入金額、獲得代幣、計時條 15s
- 按鈕：[確認入鈔] → 畫面 C'　｜　[取消退鈔] → 畫面 C（退鈔）

#### 畫面 C'：處理中（stage-active，escrow 消失後）
- 同畫面 C，但「請投入鈔票」和「Awaiting...」隱藏
- deposit-feedback 顯示：「⏳ 處理中，請稍候...」
- 底部兩個按鈕 disabled

#### 畫面 C''：入帳成功 toast（stage-active，3 秒）
- 同畫面 C'，但 deposit-feedback 切換為「✅ +100 代幣，餘額 XXX」
- 粒子噴發動畫
- 浮層：畫面 E（next-step-modal）疊在上面



#### 畫面 F：結算（stage-completed）
- 文字：✓ 圓圈、「兌換完成」、「本次成功兌換 N 枚代幣」、「系統將於 8 秒後自動返回」
- 按鈕：[點擊提前返回] → 畫面 A
- 計時：8 秒後自動回畫面 A

---

### Member 畫面

#### 畫面 1：首頁 Dashboard（currentView = 'dashboard'）
- 餘額卡、近期交易紀錄
- FAB 按鈕：[掃碼 Scan to Play] → 畫面 2
- 右上角：[登出]

#### 畫面 2：掃碼器（currentView = 'scanner'）
- 相機畫面、「掃描機台 QR Code」
- 按鈕：[✕ 關閉] → 畫面 1
- 手動輸入 chip_id + [確認]（測試用）

#### 畫面 3a：兌換中 — 等待投幣（currentView = 'exchange'，waiting）
- 頂部警告條：「⚠️ 請勿離開頁面」
- 機台狀態卡：kiosk_id、「就緒」、「1:1」
- 掃描線動畫、「等待投幣」、面額標籤 100/500/1000
- 無操作按鈕（純顯示，等待 iHub 操作）
- 浮層：畫面 3d（escrow overlay）

#### 畫面 3b：兌換中 — 已入帳（currentView = 'exchange'，depositing）
- 頂部警告條：「⚠️ 請勿離開頁面」
- 飛入動畫「+N」、「本次累計 N 代幣」、60 秒倒數（自動重置，無需按鈕）、目前餘額
- 無操作按鈕（純顯示，等待 iHub 操作或倒數到 0 自動結算）
- 浮層：畫面 3d（escrow overlay）

#### 畫面 3c：兌換完成結算（currentView = 'exchange'，settling）
- ✓ 綠圈、「兌換完成」、「本次兌換 N 代幣」、「目前餘額 N 代幣」、「X 秒後自動返回」
- 按鈕：[立即返回主頁] → 畫面 1

#### 畫面 3d：Escrow overlay（浮在 3a 或 3b 上）
- ⏳ 旋轉動畫、「交易進行中...」、倒數 15s
- 無按鈕（純顯示，iHub 才是裁決方）

#### 畫面 4：交易明細（currentView = 'history'）
- 交易列表
- 按鈕：[← 返回] → 畫面 1

---

### sim-bill 畫面

#### 狀態 R：DISABLED（🔴 紅燈）
- 投幣按鈕 disabled

#### 狀態 G：IDLE（🟢 綠燈）
- [100] [500] [1000] 按鈕 enabled

#### 狀態 Y：ESCROW（🟡 黃燈閃爍）
- 投幣按鈕 disabled、倒數計時

#### 狀態 B：STACKING（🔵 藍燈閃爍）
- 投幣按鈕 disabled

#### 狀態 Y2：REJECTING（🟡 黃燈閃爍）
- 投幣按鈕 disabled、退鈔動畫

---

*設計者：HQ | 日期：2026-05-11 (UTC+8) | 版本：5.0.0*
*來源：iHub/src/main.js、Member/resources/views/welcome.blade.php 實際代碼查證*
