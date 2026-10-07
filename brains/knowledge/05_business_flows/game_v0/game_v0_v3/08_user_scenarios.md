# 用戶情境演示（小明視角）

> **版本**: 3.0.0 | **日期**: 2026-05-15 | **維護者**: HQ

---

## 前置條件

| 項目 | 值 |
|------|---|
| 小明 member_id | 2，代幣 100，彩票 0 |
| 小李 member_id | 3 |
| chip_id | i767e3ieju7wncy2（模擬器） |
| node_id | device_001 |
| 參數 | 1代幣=1分=1彩票（全部 1:1） |
| 開分選項 | [10, 50, 100, 200] |
| QR Code | `https://win.tg25.win/m/play?node_id=device_001` |

---

## 情境 1：正常遊戲流程

**步驟 1：掃碼**

小明掃描 QR Code → POST /api/device/bind { node_id: "device_001" }

Member 確認：無 active session、ESP32 alive → 建立 session → 呼叫 Infra start-session → ESP32 啟動 120 秒計時器

手機顯示合約條款，小明點擊 [同意並開始]，進入遊戲畫面：
```
街機A | device_001
代幣：100  彩票：0
[10分] [50分] [100分] [200分]
[洗分] [結束]
```

---

**步驟 2：開分 100 分**

小明點擊 [100分] → POST /api/device/credit { display_amount: 100 }

Member 扣代幣 100 → 呼叫 Infra trigger-pulse { count: 100 } → ESP32 觸發 PIN_OUT1 100 次 → 機台上分 100 分

手機顯示：代幣 100 → 0，「開分成功！機台已上分 100 分」

---

**步驟 3：遊戲中**

小明持續按遊戲按鍵 → GPIO IN4 觸發 → ESP32 重置 120 秒計時器（不發 MQTT）

效果：可以玩任意長時間，只要持續按鍵

---

**步驟 4：洗分（剩 80 分）**

小明點擊 [洗分] → POST /api/device/settle → Infra 發 settle_credit → ESP32 觸發 PIN_OUT2 → 機台退分 80 脈衝 → ESP32 上報 credit_out { amount: 80 }

Infra 轉發 Member → delta = 80 - 0 = 80 → 彩票入帳 80 → WebSocket 推送

手機顯示：彩票 0 → 80，「洗分成功！本次獲得 80 張彩票」

---

**步驟 5：結束**

小明點擊 [結束] → POST /api/device/unbind → session status=ended → Infra 發 stop_session → ESP32 停止計時器

手機顯示：「遊戲結束，開分 100 代幣，洗分 80 彩票」

---

## 情境 2：Session 超時（120 秒無活動）

小明開分 100 分，玩到剩 50 分，忘記洗分離開

120 秒無 GPIO 活動 → ESP32 發 session_timeout → Infra 轉發 Member → session status=timeout

手機顯示（如果還開著）：「Session 已超時，系統已自動結束遊戲」

機台上的 50 分進入空窗期

---

## 情境 3：空窗期撿便宜（小李掃碼）

小明 timeout 後，機台上還有 50 分

小李掃碼 → 無 active session → 建立新 session（member_id=3）

小李點擊 [洗分] → ESP32 採集 credit_out { amount: 50 } → Member 找到 active session（小李）→ 彩票入小李帳戶 50 張

**業務決策**：接受（類比真實街機）

---

## 情境 4：ESP32 離線，小明再掃碼

小明有 active session，ESP32 斷線

小明再掃碼 → Member 查到有 active session（自己）→ 查 Infra：alive=false → 回傳 503

手機顯示：「機台未連線，請確認機台電源後重新掃描」[重新掃描] [結束遊戲]

後續：ESP32 恢復 → 重新掃碼 → 回傳現有 session；10 分鐘無心跳 → 自動 timeout

---

## 情境 5：ESP32 斷線（LWT 即時通知）

ESP32 斷電 → MQTT Broker 發布 LWT offline → Infra 轉發 Member → 立刻強制 timeout

效果：機台立刻釋放，不需要等 10 分鐘

---

## 情境 6：診斷心跳（背景運作）

ESP32 每 5 分鐘發送診斷心跳 → Infra 更新 Owner DB last_seen_at + 轉發 Member → Member 更新 last_heartbeat_at

效果：Member 排程知道 ESP32 還活著，不會誤判超時

---

## 情境 7：孤兒分數

小明 timeout，無人掃碼，有人按機台物理洗分鍵

ESP32 採集 credit_out → Member 查無 active session → 寫入 device_orphan_logs → 彩票不入帳

**業務決策**：記錄但不補償

---

## 情境 8：重複掃碼（存活期）

小明有 active session，手機沒電充電後再掃碼

Member 查到有 active session（自己）→ ESP32 alive → 回傳現有 session

手機顯示：[繼續開分] [洗分] [結束]（允許重新打開頁面）

---

## 情境 9：會員已在用其他機台

小明正在用 device_002，去掃 device_001

Member 查到小明有 active session（device_002）→ 回傳 409

手機顯示：「您已在使用街機B，請先結束後再掃碼」[前往當前機台] [強制結束]

---

## 情境 10：機台使用中（其他玩家）

小李正在用 device_001，小明去掃

Member 查到 device_001 有 active session（小李）→ 回傳 409

手機顯示：「此機台使用中，請移步其他機台」

---

*制定者：HQ | 版本：3.0.0 | 日期：2026-05-15*
