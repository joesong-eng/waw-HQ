# INCIDENT 2026-05-08 — iHub/sim-bill/工程頁面問題總結

> **日期**：2026-05-08 (UTC+8)
> **涉及**：Hubie (iHub)、Ina (Infra)、Mina (Member)

---

## 問題一：sim-bill 心跳 405 錯誤

**現象**：`https://ihub.tg25.win/sim-bill/?key=dev` 顯示「💔 心跳發送失敗」

**根本原因**：
- Hubie 在 commit `341f68f` 加了 heartbeat 功能（前端 + server/index.js 路由）
- 但沒有在 nginx 加對應的 proxy_pass
- 導致 `POST /api/simulator/heartbeat` 回傳 405

**正確結論**：
- sim-bill 是紙鈔機模擬器，不需要發平板心跳
- 平板心跳由 iHub 主頁面的 WebSocket whisper 處理
- **解法：移除 sim-bill 的 heartbeat 功能**

---

## 問題二：Hardware SP32 顯示「未知狀態」

**現象**：工程頁面 Hardware SP32 永遠顯示「未知狀態」

**根本原因**：
- Infra Listener `TOPIC_FILTER = "kiosk/+/event"`，只訂閱 event，沒有訂閱 `kiosk/+/status`
- `handle_status_update` 函數存在但永遠不會被觸發

**解法**：
1. Ina：擴展 TOPIC_FILTER 訂閱 `kiosk/+/status`，轉發所有 ba_state
2. Ina：新增 `POST /api/kiosk/hardware-status` API（sim-bill 模擬入口）
3. Mina：補上 `firmware.ba_state` 廣播邏輯
4. Hubie：sim-bill 每 60 秒發模擬韌體心跳到 Infra API

**正確鏈路**：
```
韌體/sim-bill → MQTT kiosk/{chip_id}/status
  → Infra Listener
  → Member webhook POST /internal/kiosk/status
  → WebSocket broadcast firmware.ba_state
  → 工程頁面 Hardware SP32
```

---

## 問題三：Ina 說完成但代碼未部署

**現象**：Ina 回報完成，HQ curl 測試回傳 404

**根本原因**：
- 生產環境運行的是 `/home/ubuntu/kiosk_event_listener.py`
- Ina 只 git push，沒有同步到這個路徑

**規則**：
- Infra Listener 修改必須同步 `/home/ubuntu/kiosk_event_listener.py`
- Agent 回報完成必須附 curl 結果，HQ 親自驗證才算通過

---

## 問題四：Hubie 多次加了一半的功能

**現象**：
- 加 heartbeat 沒加 nginx proxy
- 改 `Echo.join()` 沒考慮 auth 問題
- 每次「修好」都帶出新問題

**規則**：
- 新增功能前先列出所有需要改的地方（前端/後端/nginx/驗證）
- HQ 審核步驟後才動手
- 不可試錯式開發

---

## 根本原因分析（2026-05-08 補充）

### 工程頁面的初衷與執行落差

**初衷正確**：鏈路長（8+ 節點）、分散（韌體/MQTT/Infra/Member/iHub）、難找斷點，需要可視化工具。

**執行問題**：
1. Agent 沒有讀 `pubdocs/04_features/signal-flow-monitor/specs/requirements.md` 就開始實作
2. Requirement 12 AC1 明確說「不修改現有 Alpine.js 元件、API calls、WebSocket subscriptions」，但實作時動到了服役代碼
3. HQ 派任務時沒有附上設計文件路徑
4. 結果：工具本身製造了比它要解決的問題更多的麻煩

### 決策：暫停工程頁面新功能開發
- 現有已實作部分維持現狀
- 等 HQ 完成對照審核後再決定下一步
- 基礎功能（正常服役）繼續正常維護

---

## 不可再犯的規則

1. **sim-bill 只模擬投幣**，不負責任何心跳
2. **模擬器走真實鏈路**，不可繞過任何一層
3. **Agent 回報必須附驗證結果**，HQ 親自確認才通知 Boss
4. **Infra Listener 部署**必須同步 `/home/ubuntu/kiosk_event_listener.py`
5. **新功能必須完整**：前端 + 後端 + nginx + 驗證，缺一不可
6. **加功能前先寫步驟**，HQ 審核後才執行

---

*記錄者：HQ | 2026-05-08 (UTC+8)*
