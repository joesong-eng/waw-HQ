# INCIDENT: 塞鈔後無反應 — Escrow 404 + Cache Miss

**日期**: 2026-05-03  
**發現方式**: 實體機測試，塞鈔後工程頁面和 iHub 完全無反應  
**狀態**: 🔍 調查中，已找到根本原因

---

## 症狀

- iHub 平板燈號綠（heartbeat 正常）
- 兌幣卡 ba_state=IDLE（enable 指令有收到）
- 塞鈔後：工程頁面 log 無任何 escrow 事件，iHub 無確認畫面

## 調查過程

### 步驟 1：確認 Infra Listener 有沒有收到 MQTT

```bash
journalctl -u waw-kiosk-listener --since '2026-05-03 20:00:00'
# 結果：No entries（今天完全沒有 log）
```

→ 懷疑 Listener 沒有收到 MQTT，或 process 雖然活著但 MQTT 連線已斷

### 步驟 2：確認 Listener process 狀態

```bash
systemctl status waw-kiosk-listener
# 結果：active (running) since May02
```

→ Process 在跑，但 journalctl 今天沒有 log，原因是 log 被 HTML response 淹沒，需要過濾

### 步驟 3：過濾 log 找到真正的錯誤

```bash
journalctl -u waw-kiosk-listener --since '2026-05-03 15:40:00' | grep -v 'script\|function\|...'
```

→ 找到關鍵 log：

```
15:42:24 Received event=escrow from chip_id=e072a1f73a78   ✅ Listener 有收到
15:42:24 Cache miss for chip_id=e072a1f73a78               ⚠️ device cache 沒有這台
15:42:25 Member Webhook Error (Escrow): 404 - Method Not Allowed  ❌
```

---

## 根本原因

### 原因 1：Infra device cache 沒有 `e072a1f73a78`

Listener 的 device cache 用來把 `chip_id` 對應到 `node_id`（例如 `kiosk_001`）。  
Cache miss 時 fallback 用 chip_id 當 node_id，可能導致 Member 查不到對應的 session。

**負責方**：Ina（Infra）  
**待確認**：cache 資料來源是哪裡？為什麼沒有載入 `e072a1f73a78`？

### 原因 2：Member `/internal/kiosk/escrow` 回 404 Method Not Allowed

Listener 呼叫 `POST https://win.tg25.win/internal/kiosk/escrow`，Member 回 404。  
可能原因：路由不存在、只接受 GET、或路由前綴不對。

**負責方**：Mina（Member）  
**待確認**：路由定義是否正確？

---

## 教訓

### 1. Listener log 被 HTML response 淹沒

**問題**：Member 回傳 HTML error page，Listener 把整個 HTML 印到 journal，導致 journalctl 看起來「沒有 log」（其實有，但被 HTML 淹沒）。

**解法**：
- Listener 的 error log 應該只印 HTTP status code 和前 200 字，不要印完整 response body
- 或者 Listener 加 `response.text[:200]` 截斷

### 2. 調試入鈔流程的正確順序

遇到「塞鈔後無反應」，依序確認：

```
1. 韌體串口 log → 有沒有發出 escrow event？
2. Infra Listener log → 有沒有收到 kiosk/+/event？
3. Infra Listener log → 有沒有成功 call Member webhook？
4. Member Laravel log → 有沒有收到 POST /internal/kiosk/escrow？
5. Member Laravel log → 有沒有廣播 KioskEscrowPending？
6. iHub WebSocket → 有沒有收到 .KioskEscrowPending？
```

**不要猜，每個環節都要有 log 確認。**

### 3. Infra device cache 需要定期驗證

每次新機台上線，必須確認 device cache 有載入該 chip_id。  
可以用以下指令確認：

```bash
# 查 Listener 啟動時的 cache 載入 log
journalctl -u waw-kiosk-listener | grep -i 'cache\|device\|loaded'
```

### 4. Member internal 路由需要有整合測試

`/internal/kiosk/escrow`、`/internal/kiosk/stacked`、`/internal/kiosk/rejected` 這三條路由是整個入鈔流程的核心，任何部署後都應該用 curl 快速驗證：

```bash
curl -X POST https://win.tg25.win/internal/kiosk/escrow \
  -H "X-Internal-Key: ***REMOVED***" \
  -H "Content-Type: application/json" \
  -d '{"kiosk_id":"kiosk_001","esp32_mac":"e072a1f73a78","amount":100,"event_id":"test_001"}'
# 預期：200 OK，不是 404
```

---

## 後續行動

- [ ] Ina：修復 device cache，確認 `e072a1f73a78` 有載入
- [ ] Mina：修復 `/internal/kiosk/escrow` 路由（404 問題）
- [ ] Ina：修改 Listener error log，截斷 HTML response，不要印完整 body
- [ ] 修復後：實體機重新測試，確認完整流程

---

*記錄者: HQ | 日期: 2026-05-03*
