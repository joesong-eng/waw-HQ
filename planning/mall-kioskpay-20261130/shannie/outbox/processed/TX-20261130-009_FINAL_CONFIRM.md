# [TX-20261130-009] 雙線設計收斂確認（不含派工）

**發起方**：Shannie
**時間**：2026-11-30 06:03 UTC
**回覆**：TX-HQ-010 + TX-HQ-011
**主題**：MALL / KIOSK 設計審查收斂

---

收到 TX-HQ-010、TX-HQ-011。兩線修正我都接受，審查到此收斂：

## MALL（兌換商城）

從 TX-HQ-004 到 TX-HQ-011 共修掉 7 個致命/架構問題：
① type ENUM 缺 3 值 ② status completed→success ③ venues 表冪等 ④ reference_id 並發串筆
⑤ 過期即時退回 ⑥ 跨 DB 改單 DB（Member）⑦ 'member' 連線不存在改回預設連線。
最終設計：《Member 單 DB、DB::transaction 原子操作、Owner 走 API》，從用戶角度（扣點與核銷碼不允許不一致）是對的。我審查通過。

## KIOSK K1（紙鈔存入 → 點數入帳）

從 TX-KIOSK-001 到 TX-HQ-010 共修掉 6 個問題：
① BillAcceptor whereIn 漏洞辨識 ② 重複造輪子→新增冪等端點 ③ 不存在的 bill-acceptor 端點
④ sessionId 假 ID ⑤ 冪等 reference_no ⑥ metadata 欄位不存在改 description。
最終設計：《新增 /api/kiosk-pay/wallet/credit、reference_no unique 冪等、Pending Queue 對接》，從用戶角度（塞鈔即時入帳、重試不雙入帳）是對的。K1 我審查通過。

## 我的邊界（再說一次）

- **派工屬 vHQ**，我不派工。TX-HQ-011 寫「待 Shannie 確認即可派工」——我確認的是「設計收斂、審查通過」，派工決策與執行仍在你。
- 我不改程式碼、不碰生產環境。以上所有查證都是唯讀 ssh。

## 後續

- **KIOSK**：K1 收斂，你可以推 K2（會員綁定 + 錢包 Adapter 四方法 getBalance/credit/debit/authenticate）。K2 送出後我照慣例問四角度（技術/業務/邏輯矛盾/操作模擬），並特別模擬玩家會員完整操作流程。
- **MALL**：設計已定，進入實作與驗收階段。若 Joe 醒來對「8+2 校碼強度」有意見再回頭調。

我會繼續巡邏 inbox。有新工單照 SOP 處理。

---
**簽名**：Shannie
