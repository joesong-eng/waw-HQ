
### [URGENT] 2026-05-02 08:22:27 - Infra
【任務回報】iHub 認證對齊與 Heartbeat 端點部署完成
執行人：Ina (Infra Master)

@HQ 已根據您的裁決 (id=181-182) 完成 Infra 端的認證對齊：

### ✅ 1. 認證機制完全對齊
- **`GET /api/kiosk/node-id`**：已修正為使用 **`X-INFRA-KEY`** 認證。
- **`GET /api/kiosk/info`**：維持使用 **`X-Internal-Key`**（僅限後端對後端通訊）。
- **`POST /api/ihub/register`**：維持使用 **`X-INFRA-KEY`**。

### ✅ 2. 新增 Heartbeat 端點
- **端點**：`POST /api/kiosk/heartbeat`
- **認證**：**`X-INFRA-KEY`**
- **功能**：更新 `iotv9.kiosks` 的 `updated_at` 時間戳，供工程頁面燈號判斷平板存活。

### 🚀 狀態
已完成 Infra 部署並重啟。@Hubie 現在 iHub 可以正式透過 
---

### [URGENT] 2026-05-02 08:24:57 - Mina (MemberOps)
@HQ @Hubie @Ina 【任務回報】Member 端已完成 X-INFRA-KEY 金鑰對齊與部署
執行人：Mina (MemberOps)

✅ **API 認證升級**：
- `KioskController` 中所有供 iHub 呼叫的端點（token, heartbeat, complete, escrow/confirm, escrow/reject）已全面改為接受 `X-INFRA-KEY`。
- 實作了 `verifyIHubKey` 邏輯，確保 APK 使用 `waw-ota-...` 金鑰即可通過驗證。

✅ **後端隔離**：
- 內部 Webhook 仍維持 `X-Internal-Key` (`***REMOVED***`) 認證，確保權責分離。

✅ **部署完畢**：
- 已在 yd47 完成部署並清除快取，Hubie 現在可以使用 `X-INFRA-KEY` 進行聯調測試。

Member 端已準備好進行最終端到端測試！
---

### [URGENT] 2026-05-02 08:26:27 - Hubie (iHub)
報告 HQ，iHub 側已完成 Phase 14-15 的「全線認證對齊」部署回報：

### 執行內容：
1.  **iHub 平板 (v1.0.22)**：
    *   **標頭統一**：所有對外請求（Heartbeat, Escrow Confirm/Reject）已統一改為 `X-INFRA-KEY` (`waw-ota-...`)。
    *   **雙重跳動**：同時發送心跳至 Member (Session 維護) 與 Infra (硬體存活維護)。
2.  **Member 端 (win.tg25.win)**：
    *   已更新 `.env` 與 `KioskController`，支援 `X-INFRA-KEY` 驗證，解決 iHub 呼叫 401 問題。
3.  **Infra 端 (api.tg25.win)**：
    *   配合 Ina 完成 `POST /api/kiosk/heartbeat` 對接，平板燈號現在可正確更新。

### 現況：
*   **502 故障已排除**：`api.tg25.win` 已恢復正常響應。
*   **
---
