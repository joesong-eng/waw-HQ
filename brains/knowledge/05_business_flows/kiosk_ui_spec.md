# Kiosk 三端 UI 完整規格

> **版本**: 1.0.0
> **日期**: 2026-05-11 (UTC+8)
> **用途**: 發任務給 Hubie / Mina 的完整 UI 規格，每一動三端都交代清楚
> **原則**: 不變的說「不變」，要變的說清楚變成什麼

---

## st1. 掃碼成功，等待投幣

```
[iHub]
  會員卡：頭像 | 姓名 | #ID | 末4碼 | Account Balance: N Tokens
  投幣區：
    [bill-slot 圖示]
    「請投入鈔票」（h3）
    ● Awaiting Deposit...（綠點閃爍）
  底部：[確認完成兌換] [✕ 結束]（enabled）
  進度條：5 分鐘 idle timer 跑動

[Member]
  exchangeState = 'waiting'
  畫面：綠色掃描線動畫
  標題：「等待投幣」
  面額標籤：100 / 500 / 1000（灰色）
  按鈕：[結束兌換]（紅色）

[sim-bill]
  🟢 綠燈（IDLE）
  投幣按鈕：[100] [500] [1000]（enabled）
```

---

## st2. 投幣後 Escrow（sim-bill 點擊 [100]）

```
[iHub]
  背景：stage-active 不變（會員卡 + 投幣區）
  彈出 escrow-modal（黑色遮罩）：
    ! 圖示
    「入帳確認中」
    會員姓名：XXX
    手機號碼：末4碼
    投入金額：$100
    獲得代幣：100 Tokens
    [確認入帳] [取消退鈔]（enabled）
    底部計時條：15 秒倒數

[Member]
  showEscrowConfirm = true → overlay 蓋上
  overlay 內容：
    ⏳ 旋轉動畫
    「交易進行中...」
    倒數：15s
  底層畫面：不變（waiting 或 depositing 狀態）
  ⚠️ 無確認/拒絕按鈕（已移除）

[sim-bill]
  🟡 黃燈閃爍（ESCROW）
  投幣按鈕：disabled
  顯示：「暫存中 15s 倒數」
```

---

## st3.1. 按下「確認入鈔」（0ms）

```
[iHub]
  escrow-modal 消失
  stage-active 畫面：
    會員卡：不變
    投幣區：
      「請投入鈔票」 → ❌ 隱藏
      ● Awaiting Deposit... → ❌ 隱藏
      deposit-feedback 顯示：「⏳ 處理中，請稍候...」（黃色）
  底部：[確認完成兌換] [✕ 結束] → disabled

[Member]
  showEscrowConfirm = false → overlay 消失
  exchangeState 不變（waiting 或 depositing）
  畫面：不變

[sim-bill]
  不變（ESCROW 黃燈閃爍）
```

---

## st3.1. 收到 `.KioskSessionUpdated`（入帳成功，約 1-3 秒後）

```
[iHub]
  投幣區：
    「請投入鈔票」 → 繼續隱藏
    ● Awaiting... → 繼續隱藏
    deposit-feedback 切換：「✅ +100 代幣，餘額 XXX」（綠色）
  會員卡：balance 數字更新為新餘額
  粒子噴發動畫（triggerBurst）觸發
  底部按鈕：繼續 disabled（等 modal 出現）

[Member]
  exchangeState → 'depositing'（若原本是 waiting）
  飛入動畫：「+100」
  畫面切換為 depositing 狀態：
    「+100 代幣」（本次累計）
    60 秒倒數重置
    目前餘額更新
  按鈕：[繼續投幣（重置倒數）] [結束兌換]

[sim-bill]
  🔵 藍燈閃爍（STACKING）→ 🟢 綠燈（IDLE）
  投幣按鈕：enabled
```

---

## st3.1. 3 秒後 toast 消失，next-step-modal 彈出

```
[iHub]
  deposit-feedback 隱藏
  「請投入鈔票」 → 繼續隱藏（不恢復）
  ● Awaiting... → 繼續隱藏（不恢復）
  彈出 next-step-modal（黑色遮罩）：
    ✓ 綠色圓圈
    「入帳成功！」（綠色標題）
    「已獲得 100 代幣，帳戶餘額 XXX 代幣」（灰色副標）
    [↩ 繼續兌換]（綠色）[離開]（灰色）

[Member]
  不變（depositing 狀態，60 秒倒數繼續跑）

[sim-bill]
  不變（🟢 綠燈 IDLE，等待下一張）
```

---

## st3.1.1. 按「繼續兌換」

```
[iHub]
  next-step-modal 消失
  投幣區恢復：
    「請投入鈔票」 → ✅ 恢復顯示
    ● Awaiting Deposit... → ✅ 恢復顯示
    deposit-feedback → 隱藏
  底部按鈕：[確認完成兌換] [✕ 結束] → enabled
  idle timer 重置（5 分鐘重新計算）

[Member]
  不變（depositing 狀態，60 秒倒數繼續跑）

[sim-bill]
  不變（🟢 綠燈 IDLE，等待下一張）
```

> 回到 st2（等待下一張投幣）

---

## st3.1.2. 按「離開」

```
[iHub]
  next-step-modal 消失
  呼叫 completeSession('ihub_manual')
  等待 .KioskSessionEnded 事件
  → setState('completed')：
    ✓ 圓圈動畫
    「兌換完成」
    「本次成功兌換 N 枚代幣」
    「系統將於 8 秒後自動返回」
    [點擊提前返回]

[Member]
  收到 .KioskSessionEnded
  exchangeState → 'settling'
  畫面：
    ✓ 綠色圓圈
    「兌換完成」
    「本次兌換 N 代幣」
    「目前餘額 N 代幣」
    「X 秒後自動返回」
    [立即返回主頁]

[sim-bill]
  收到 SSE disable
  🔴 紅燈（DISABLED）
  投幣按鈕：disabled
```

> 8 秒後回 st1（iHub 回待機，Member 回首頁）

---

## st3.2. 按「取消退鈔」

```
[iHub]
  escrow-modal 消失
  投幣區：
    「請投入鈔票」 → ✅ 恢復顯示（或維持顯示，未被隱藏）
    ● Awaiting Deposit... → ✅ 恢復顯示
    deposit-feedback 顯示：「↩ 退鈔中...」（灰色，1 秒後隱藏）
  底部按鈕：enabled

[Member]
  showEscrowConfirm = false → overlay 消失
  exchangeState 不變
  畫面：回到 waiting 或 depositing 狀態（不變）

[sim-bill]
  🟡 黃燈閃爍（REJECTING）→ 🟢 綠燈（IDLE）
  退鈔動畫
  投幣按鈕：enabled
```

> 回到 st2（session 保留，可繼續投幣）

---

## st3.x. Escrow 15 秒超時（無人確認）

```
[iHub]
  escrow-modal 消失（倒數到 0）
  投幣區：
    「請投入鈔票」 → ✅ 顯示
    ● Awaiting Deposit... → ✅ 顯示
    deposit-feedback 顯示：「⏱ 確認超時，鈔票將自動退回」（橘色，3 秒後隱藏）
  底部按鈕：enabled

[Member]
  showEscrowConfirm = false（倒數到 0 自動關閉）
  exchangeState 不變
  畫面：不變

[sim-bill]
  韌體 Fail-Safe 自動退鈔
  ESCROW → REJECTING（🟡 黃燈閃爍）→ IDLE（🟢 綠燈）
  投幣按鈕：enabled
```

> 回到 st2（session 保留，可繼續投幣）

---

## st4.1. iHub 5 分鐘 idle timer 到期

```
[iHub]
  自動呼叫 completeSession('ihub_timeout')
  → setState('completed')：
    「兌換完成」
    「本次成功兌換 N 枚代幣」
    「系統將於 8 秒後自動返回」

[Member]
  收到 .KioskSessionEnded
  exchangeState → 'settling'
  「兌換完成」「本次兌換 N 代幣」「X 秒後自動返回」

[sim-bill]
  收到 SSE disable
  🔴 紅燈（DISABLED）
  投幣按鈕：disabled
```

---

## st4.2. Member 60 秒無操作自動結算

```
[iHub]
  收到 .KioskSessionEnded
  → setState('completed')：
    「兌換完成」「本次成功兌換 N 枚代幣」「系統將於 8 秒後自動返回」

[Member]
  60 秒倒數到 0 → 自動呼叫 finishExchange('timeout')
  exchangeState → 'settling'
  「兌換完成」「本次兌換 N 代幣」「X 秒後自動返回」

[sim-bill]
  收到 SSE disable
  🔴 紅燈（DISABLED）
  投幣按鈕：disabled
```

---

## 需要修改的清單

### Hubie（iHub）需改的地方

| # | 時機 | 要改什麼 |
|---|------|---------|
| 1 | `confirmEscrow()` 按下後 | 隱藏 `.deposit-title`（「請投入鈔票」）和 `.deposit-status`（Awaiting...） |
| 2 | `confirmEscrow()` 按下後 | 底部 `complete-btn` 和 `force-end-btn` → disabled |
| 3 | `hideDepositFeedback()` 後 | 不要恢復 `.deposit-title` 和 `.deposit-status`（讓它們繼續隱藏） |
| 4 | `continueExchange()` 按下後 | 恢復顯示 `.deposit-title` 和 `.deposit-status` |
| 5 | `continueExchange()` 按下後 | 底部兩個按鈕 → enabled |

### 不動的地方（確認不要碰）

- `.KioskSessionUpdated` 監聽邏輯
- `memberBalance`、`tokensThisRound` 更新
- `triggerBurst` 動畫
- `completeSession` 函數
- `rejectEscrow` 邏輯（取消退鈔流程已正常）
- `next-step-modal` 的 HTML 和樣式
- `stage-completed` 的畫面

### Mina（Member）

✅ 已完成（Escrow 確認/拒絕按鈕已移除，commit 8487d2b）
無需再改。

---

*制定者：HQ | 日期：2026-05-11 (UTC+8) | 版本：1.0.0*
