# Lesson Learned: sim-bill 指令同步與死鎖問題 (2026-05-10)

## 事件摘要

**時間**：2026-05-09 00:06 ~ 2026-05-10 02:00 (UTC+8)  
**問題**：iHub 平板按「確認入帳」後，sim-bill 模擬器沒有反應，最終超時失敗  
**根本原因**：三個獨立的技術問題疊加  
**解決者**：Hubie (Antigravity Agent)  
**HQ 失誤**：只檢查表面（檔案、git commit、nginx），沒有追查執行流程和邏輯錯誤

---

## 技術問題與解決方案

### 問題 1：後端代理的致命事件覆寫 (Event Overriding)

**現象**：
- iHub 按「確認入帳」→ Member 發送 MQTT `stack` 指令
- sim-bill 前端收到指令，執行吞鈔流程，狀態轉換：ESCROW → STACKING → STACKED
- sim-bill 前端發送 `ba_state: STACKED` + `amount: 100` 到後端 `/api/simulator/bill`
- **後端錯誤地將 `ba_state: STACKED` 改成 `event: escrow` 發給 MQTT**
- Member 收到 `escrow` 事件（而非 `stacked`），認為是新的投幣，沒有入帳

**根本原因**：
`iHub/server/index.js` 的 `/api/simulator/bill` proxy 邏輯錯誤：
```javascript
// 錯誤的邏輯
if (amount) {
  event = 'escrow';  // 只要有金額就當作 escrow
} else {
  event = ba_state.toLowerCase();
}
```

**正確做法**：
```javascript
// 正確的邏輯：嚴格依賴 ba_state 決定事件類型
const stateToEvent = {
  'ESCROW': 'escrow',
  'STACKED': 'stacked',
  'REJECTED': 'rejected'
};
event = stateToEvent[ba_state] || ba_state.toLowerCase();
```

**教訓**：
- **模擬器必須與真實韌體走完全相同的鏈路**，不可有任何邏輯差異
- **事件映射必須嚴格依賴狀態值**，不可用其他欄位（如 amount）推測
- **後端 proxy 不應該「聰明」地修改前端發送的資料**

---

### 問題 2：狀態機競態條件 (Race Condition)

**現象**：
- Console 出現 `Invalid: STACKED -> STACKED` 錯誤
- 狀態機拒絕轉換，導致流程卡住

**根本原因**：
- `StateMachine` 本身有 `setTimeout` 自動推進狀態（STACKED → 1.5s → IDLE）
- SSE 事件監聽器中又手動呼叫 `transition(States.STACKED)`
- 兩個 `transition()` 同時觸發，第二個被拒絕

**正確做法**：
```javascript
// SSE 監聽器只負責觸發初始狀態，後續由 StateMachine 自動推進
if (cmd.action === 'stack') {
  await window.sm.transition(States.STACKING, 'MQTT stack command');
  // StateMachine 會自動處理：STACKING → 500ms → STACKED → 1.5s → IDLE
  // 不需要手動再呼叫 transition()
}
```

**教訓**：
- **單一狀態控制權原則**：狀態轉換只能由一個地方控制
- **StateMachine 的自動推進邏輯不可與手動 transition 混用**
- **事件監聽器只負責觸發初始狀態，後續交給狀態機**

---

### 問題 3：動態配置導致的環境污染

**現象**：
- 測試時 sim-bill 的 `chip_id` 和 `node_id` 與資料庫不一致
- 導致 MQTT 訂閱錯誤的主題，收不到指令

**根本原因**：
- sim-bill 前端有「⚙️ CONFIGURATION」面板，允許用戶修改 chip_id 和 node_id
- 用戶測試時隨意修改，導致身分與資料庫脫節
- `localStorage` 保存了錯誤的配置，重新整理後仍然錯誤

**正確做法**：
```javascript
// 移除動態配置面板，寫死測試身分
const Config = {
  chipId: 'test-esp32',      // 寫死，不可修改
  nodeId: 'kiosk_000',       // 寫死，不可修改
  mqttBroker: 'mqtt.tg25.win'
};
```

**教訓**：
- **模擬器身分必須寫死對齊資料庫**，不可讓用戶隨意修改
- **測試環境的配置必須與生產環境一致**
- **localStorage 不應該保存會影響系統行為的關鍵配置**

---

## HQ 的診斷失誤

### 錯誤 1：只檢查表面，沒有追查執行流程

**HQ 做了什麼**：
- 檢查伺服器檔案是否有版本號 ✅
- 檢查 git commit 是否最新 ✅
- 檢查 nginx 配置 ✅
- 檢查 PM2 服務狀態 ✅

**HQ 沒做什麼**：
- ❌ 沒有看 iHub Server log，確認 MQTT 指令是否發出
- ❌ 沒有看 sim-bill Console，確認前端是否收到 SSE
- ❌ 沒有看 `/api/simulator/bill` 的代碼邏輯，確認事件映射是否正確
- ❌ 沒有追查「為什麼 Member 沒有收到 stacked 事件」

**應該做的**：
1. 看 iHub Server log：`[MQTT] Received cmd: { action: 'stack' }` ✅ 有收到
2. 看 iHub Server log：`[SSE] Broadcasting to 0 client(s)` ❌ 沒有推給前端
3. 追查為什麼 SSE 沒有推給前端 → 發現 SSE 連線斷開
4. 追查為什麼 SSE 連線斷開 → 發現缺少 keep-alive
5. 修復 SSE keep-alive
6. 再測試，發現還是失敗
7. 追查「Member 為什麼沒有收到 stacked 事件」
8. 看 `/api/simulator/bill` 代碼 → 發現事件映射邏輯錯誤
9. 修復事件映射邏輯
10. 再測試，成功

**教訓**：
- **診斷問題要追查執行流程，不是檢查檔案**
- **「代碼已部署」不等於「功能正常」**
- **成功標準是「Boss 看到預期結果」，不是「伺服器檔案正確」**

---

### 錯誤 2：違反 coding-guidelines.md 原則

**違反「Think Before Coding - Don't assume」**：
- 假設 iHub 在 `129.146.0.47`，沒有先確認實際部署位置
- 假設「檔案有版本號」= 「瀏覽器看得到版本號」

**違反「Investigate Before Answering - Read code before making claims」**：
- 說「代碼已部署」，但沒有實際驗證瀏覽器能訪問到新版本
- 應該用 `curl https://ihub.tg25.win/sim-bill/ | grep v4.1.0` 確認 CDN 層面是否真的更新了

**違反「Goal-Driven Execution - Define success criteria」**：
- 成功標準應該是：「Boss 在瀏覽器看到版本號」
- 卻停在「伺服器檔案有版本號」就說完成了

**違反「Diagnose the root cause rather than making incremental patches」**：
- 一直在檢查「檔案有沒有版本號」這種表面問題
- 沒有去看「為什麼 sim-bill 收不到 MQTT 指令」這個根本問題

---

## 規則與常識

### 規則 1：模擬器必須與真實韌體走完全相同的鏈路

**定義**：
- 模擬器的目的是**模擬真實韌體的行為**，不是「方便測試」
- 模擬器的每個步驟都必須與真實韌體一致，包括：
  - MQTT 主題訂閱
  - 事件發送格式
  - 狀態轉換順序
  - 時序（timeout、延遲）

**反例**：
- sim-bill 用 WebSocket `infra.cmd` 收指令，真實韌體用 MQTT `kiosk/{chip_id}/cmd`
- sim-bill 的 `/api/simulator/bill` 用 `if (amount)` 判斷事件類型，真實韌體用 `ba_state`

**正例**：
- sim-bill 改用 MQTT 直連架構（v4），訂閱 `kiosk/test-esp32/cmd`
- sim-bill 的事件映射邏輯嚴格依賴 `ba_state`，與真實韌體一致

---

### 規則 2：單一狀態控制權原則

**定義**：
- 狀態轉換只能由一個地方控制，不可多處同時控制
- 如果 StateMachine 有自動推進邏輯，事件監聽器不可手動 transition

**反例**：
```javascript
// StateMachine 定義
transitions: {
  STACKING: {
    onEnter: () => {
      setTimeout(() => this.transition(States.STACKED), 500);
    }
  }
}

// SSE 監聽器
if (cmd.action === 'stack') {
  await sm.transition(States.STACKING);
  setTimeout(() => sm.transition(States.STACKED), 500);  // ❌ 重複控制
}
```

**正例**：
```javascript
// SSE 監聽器只負責觸發初始狀態
if (cmd.action === 'stack') {
  await sm.transition(States.STACKING);
  // StateMachine 會自動處理後續轉換
}
```

---

### 規則 3：模擬器身分必須寫死對齊資料庫

**定義**：
- 模擬器的 `chip_id` 和 `node_id` 必須寫死，不可讓用戶修改
- 這些值必須與資料庫中的測試資料一致

**反例**：
- sim-bill 有「⚙️ CONFIGURATION」面板，允許用戶修改 chip_id 和 node_id
- 用戶測試時隨意修改，導致 MQTT 訂閱錯誤的主題

**正例**：
```javascript
const Config = {
  chipId: 'test-esp32',      // 寫死，對應資料庫中的測試韌體
  nodeId: 'kiosk_000',       // 寫死，對應資料庫中的測試 Kiosk
};
```

---

### 常識 1：SSE 長連線需要 keep-alive

**問題**：
- Cloudflare 對長連線有超時（通常 100 秒）
- SSE 沒有 keep-alive 就會被 Cloudflare 切斷

**解決方案**：
```javascript
app.get('/api/simulator/events', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');
  res.setHeader('X-Accel-Buffering', 'no');  // 關閉 nginx buffering
  res.flushHeaders();

  // 每 25 秒送 keep-alive，防止 Cloudflare 切斷
  const keepAlive = setInterval(() => {
    res.write(`: keep-alive\n\n`);
  }, 25000);

  req.on('close', () => {
    clearInterval(keepAlive);
  });
});
```

**nginx 配置**：
```nginx
location /api/simulator/events {
  proxy_pass http://localhost:3000;
  proxy_buffering off;
  proxy_cache off;
  proxy_set_header Connection '';
  proxy_http_version 1.1;
}
```

---

### 常識 2：診斷問題要追查執行流程，不是檢查檔案

**錯誤做法**：
1. 檢查伺服器檔案是否有版本號
2. 檢查 git commit 是否最新
3. 檢查 nginx 配置
4. 說「代碼已部署」

**正確做法**：
1. 看 log，確認每個步驟是否執行
2. 追查「為什麼沒有執行」
3. 找到根本原因
4. 修復
5. 再測試，確認成功

**工具**：
- `journalctl -u service-name -f`：即時查看服務 log
- `tail -f /var/log/nginx/access.log`：即時查看 nginx log
- 瀏覽器 DevTools Network tab：查看 HTTP 請求
- 瀏覽器 DevTools Console：查看前端 log

---

### 常識 3：「代碼已部署」不等於「功能正常」

**部署檢查清單**：
1. ✅ Git commit 是最新的
2. ✅ 伺服器檔案內容正確
3. ✅ 服務已重啟
4. ✅ **瀏覽器能訪問到新版本**（curl 測試）
5. ✅ **功能實際運作正常**（端對端測試）

**驗證方式**：
```bash
# 1. 確認伺服器檔案
ssh server "cat /path/to/file | grep 'version'"

# 2. 確認 CDN 層面（繞過瀏覽器快取）
curl -s https://domain.com/path | grep 'version'

# 3. 確認功能運作
# 實際操作一遍完整流程，確認每個步驟都正常
```

---

### 常識 4：UI 任務完成必須附截圖

**問題**：
- Agent 說「完成了」，但沒附截圖
- HQ 必須親自打開測試網址驗證

**正確做法**：
- UI 任務完成時，**必須附上橫屏 + 直屏截圖**
- 無截圖 = 未完成任務

**來源**：Hubie 的 AI_CONTEXT.md 坑 #1

---

### 常識 5：樂觀 UI (Optimistic UI) 原則

**問題**：
- 點擊「開始」後，系統先打 API，等 API 回來才切畫面
- 網路慢時，畫面會卡住數秒，使用者以為當機

**正確做法**：
- **點擊立刻跳轉 Stage**，先顯示 Spinner/Loading 畫面
- API 請求必須在背景執行，拿到資料後再渲染內容

**來源**：Hubie 的 AI_CONTEXT.md 坑 #6

---

## 總結

### Hubie 做對的事

1. **追查執行流程**：從 iHub Server log 發現 MQTT 有收到，但 SSE 沒有推給前端
2. **診斷根本原因**：發現三個獨立的問題（事件覆寫、競態條件、配置污染）
3. **逐一修復**：每個問題都有明確的修復方案和驗證結果
4. **記錄教訓**：將經驗總結為規則，寫入 `sim_bill_pitfalls.md`

### HQ 需要改進的地方

1. **不要只檢查表面**：檔案、git commit、nginx 都正確，不代表功能正常
2. **追查執行流程**：看 log，確認每個步驟是否執行
3. **定義成功標準**：「Boss 看到預期結果」才是成功，不是「伺服器檔案正確」
4. **遵守 coding-guidelines.md**：Think Before Coding, Investigate Before Answering, Goal-Driven Execution

### 關鍵教訓

**技術層面**：
- 模擬器必須與真實韌體走完全相同的鏈路
- 單一狀態控制權原則
- 模擬器身分必須寫死對齊資料庫
- SSE 長連線需要 keep-alive

**診斷層面**：
- 診斷問題要追查執行流程，不是檢查檔案
- 「代碼已部署」不等於「功能正常」
- 成功標準是「Boss 看到預期結果」

**協作層面**：
- Agent 回報完成必須附上實際驗證結果
- HQ 必須親自驗證才算通過
- 不接受口頭回報

---

**記錄時間**：2026-05-10 02:15 (UTC+8)  
**記錄者**：HQ  
**審核者**：待 Boss 確認
