# Kiosk v3 分步工程實作規格書 (Step-by-Step Implementation Spec)

**文件路徑**：`brains/knowledge/05_business_flows/kiosk_v3/KIOSK_V3_STEP_BY_STEP_IMPLEMENTATION_SPEC.md`  
**版本**：v3.0.0-PROD  
**適用工單派發**：Mina (Member)、Hubie (iHub)、Ina (Infra)、Fio (Firmware)  
**最高鐵律**：
1. **嚴禁修改現行 v2 生產代碼**（`welcome-v2.blade.php` 等保持 100% 凍結）。
2. **APK 現場免重裝**（保持既有 `screen_mac` 綁定，以專屬視圖與事件分支驅動）。
3. **無彈窗、大字累加、手機主控、事件驅動**。

---

## 模組劃分與責任矩陣

```
┌────────────────────────────────────────────────────────────────────────┐
│ Phase 1：iHub 平板純看板改造 (Hubie)                                     │
│ └─ 拔除 next-step-modal 彈窗 ── 建立大字動態看板 ── 綁定 total_deposited   │
├────────────────────────────────────────────────────────────────────────┤
│ Phase 2：Member 手機控制器與後端安全補強 (Mina)                           │
│ └─ 建立 v3 獨立視圖 ── 實作【完成兌換】主控按鈕 ── 修復 end_reason 截斷報錯 │
├────────────────────────────────────────────────────────────────────────┤
│ Phase 3：兌幣卡韌體就緒驗證 (Fio) ＆ Infra 路由守護 (Ina)                 │
│ └─ 驗證 STACKED 後維持 IDLE 綠燈 ── 維持 MQTT QoS 1 雙向轉發             │
├────────────────────────────────────────────────────────────────────────┤
│ Phase 4：現場實機老邱環境端到端驗收 (HQ)                                  │
│ └─ 100 ➔ 500 ➔ 1000 連續塞鈔驗證 ── 手機點擊完成 ── 零報錯離場驗收      │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 【Phase 1】iHub 平板前端：純動態看板改造 (Hubie 實施)

**專案路徑**：`PROJECT/iHub`  
**目標**：徹底消除遮蔽螢幕的阻斷式彈窗，實現隨塞隨跳、零阻礙的大字視覺反饋。

### 步驟 1.1：徹底註銷並拔除 `next-step-modal`
1. **檔案**：`src/main.js`
2. **具體動作**：
   - 定位第 703~706 行：
     ```javascript
     // ❌ 原有代碼 (刪除或註銷)：
     setTimeout(() => {
         hideDepositFeedback();
         showNextStepModal(tokensThisRound, memberBalance);
     }, 3000);
     ```
   - 改為**純動態反饋**：
     ```javascript
     // ✅ v3 規範實作：
     setTimeout(() => {
         hideDepositFeedback();
         // 保持在 stage-active 待機塞鈔狀態，絕不彈出 modal！
         document.querySelector('.deposit-title')?.classList.remove('hidden');
         document.querySelector('.deposit-status')?.classList.remove('hidden');
     }, 2000);
     ```
   - 確保 `showNextStepModal()` 函數主體被完全廢止，永遠不再將 `modal.style.display` 設為 `flex`。

### 步驟 1.2：改造中央大字即時累加面板 (Real-time Accumulator)
1. **檔案**：`index.html` (§stage-active) ＆ `src/main.js`
2. **具體動作**：
   - 在 `stage-active` 的中央核心區域，強化累計總額顯示結構：
     ```html
     <!-- v3 中央累計容器 -->
     <div id="v3-accumulated-box" class="flex flex-col items-center justify-center my-6">
         <span class="text-sm font-medium text-neutral-400 tracking-wider">本次累計存入</span>
         <div class="text-5xl md:text-6xl font-black text-amber-400 tracking-tight my-1">
             NT$ <span id="v3-total-deposited">0</span>
         </div>
         <div id="v3-total-tokens" class="text-xl font-bold text-emerald-400">
             +0 代幣
         </div>
     </div>
     ```
   - 在 `main.js` 監聽 `.KioskSessionUpdated` 事件處（約第 692 行）：
     ```javascript
     // 直接對齊後端權威真值 (SSOT)
     const totalDeposited = e.total_deposited || 0;
     const tokensThisRound = e.tokens_credited || 0;
     memberBalance = e.member_balance;

     // 即時刷新中央超大字
     const elTotal = $('v3-total-deposited');
     if (elTotal) elTotal.textContent = Number(totalDeposited).toLocaleString();

     const elTokens = $('v3-total-tokens');
     if (elTokens) elTokens.textContent = `+${Number(totalDeposited * 10).toLocaleString()} 代幣`; // 依場地匯率

     // 觸發入帳光暈跳動動畫 (保留 triggerBurst)
     triggerBurst(tokensThisRound);
     ```

### 步驟 1.3：移除平板上的主動結束按鈕
1. **檔案**：`index.html` ＆ `src/main.js`
2. **具體動作**：
   - 隱藏或移除 `stage-active` 底部的 `end-btn`（結束兌換按鈕）。
   - 平板畫面加上提示小字：`🟢 請投入紙鈔（兌換完成請於手機點擊結束）`。
   - 保留 `stage-completed` 結算畫面，僅在收到 `.KioskSessionEnded` 事件時展示 3 秒，隨後乾淨返回 `stage-idle`。

---

## 【Phase 2】Member 玩家端：獨立視圖與手機主控 (Mina 實施)

**專案路徑**：`PROJECT/Member`  
**目標**：為玩家手機打造沉浸式主控台，掌握唯一結束權限，修補後端日誌異常。

### 步驟 2.1：建立 v3 獨立視圖（零污染現有 v2）
1. **檔案**：
   - 新增 `resources/views/welcome-v3.blade.php`
   - 新增 `resources/js/welcome-v3.js`
   - 在 `routes/web.php` 註冊獨立專屬路由：
     ```php
     Route::get('/v3', fn() => view('welcome-v3'));
     Route::get('/kiosk/v3', fn() => view('welcome-v3'));
     ```
2. **具體動作**：
   - 複製基礎骨架，確保完全符合 `GLOBAL_UI_STANDARDS.md`（無純黑背景、支援 iOS 頂底部避讓安全區）。
   - 頁面進入 `exchange` 視圖時，呈現簡潔現代的 Cyberpunk 儀表板。

### 步驟 2.2：實作手機主控台 UI 與【完成兌換】按鈕
1. **檔案**：`resources/views/welcome-v3.blade.php` ＆ `welcome-v3.js`
2. **具體動作**：
   - **大字顯示區**：
     - 機台名稱（如 `KIOSK-02`）與換算比例（`1 TWD = 10 代幣`）。
     - 本次已存入金額：`NT$ {{ totalDeposited }}`。
     - 已獲得代幣：`+{{ totalTokens }} 代幣`。
     - 當前個人錢包最新即時餘額。
   - **唯一控制按鈕**：
     - 底部常駐大按鈕：【完成兌換並結算】（綠色漸層醒目按鈕）。
     - 點擊後發送請求：
       ```javascript
       async function finishExchange() {
           if (isProcessing) return;
           isProcessing = true;
           try {
               await apiFetch(`/api/kiosk/session/${sessionId}/end`, {
                   method: 'POST',
                   body: JSON.stringify({ reason: 'manual' }) // 統一傳入合法 manual
               });
               showSuccessToast('兌幣已完成！已存入您的錢包');
               currentView.value = 'dashboard';
               fetchBalance();
           } catch (e) {
               showErrorToast('結束會話失敗，請稍後重試');
           } finally {
               isProcessing = false;
           }
       }
       ```

### 步驟 2.3：動態反灰互鎖防抽拉 (Escrow Interlock)
1. **檔案**：`welcome-v3.js`
2. **具體動作**：
   - 監聽 Reverb 廣播：
     - 當收到 `kiosk.{kioskId}` 的 `KioskEscrowPending`（鈔票剛吸入口子暫存中）：
       - 將【完成兌換並結算】按鈕設為 **Disabled（反灰）**，提示文字顯示 `🟡 鈔票讀取中，請勿抽拉...`。
     - 當收到 `KioskSessionUpdated`（鈔票入箱入帳成功）：
       - 更新 `totalDeposited = e.total_deposited`。
       - 將按鈕恢復為 **Enabled（可點擊）**。

### 步驟 2.4：後端資料庫欄位防呆（修復 SQL 1265 報錯）
1. **檔案**：`app/Models/KioskSession.php` ＆ `app/Http/Controllers/Api/KioskController.php`
2. **具體動作**：
   - 在 `KioskSession::terminate($status, $endReason)` 內部加上正規化對齊：
     ```php
     // 防禦 SQL 1265 Data truncated for column 'end_reason'
     $validReasons = ['manual', 'timeout', 'ended', 'tablet_refresh', 'system'];
     $normalizedReason = in_array($endReason, $validReasons) ? $endReason : 'manual';
     
     $this->update([
         'status'     => $status,
         'ended_at'   => now(),
         'end_reason' => $normalizedReason,
     ]);
     ```

---

## 【Phase 3】硬體與基礎設施驗證 (Fio ＆ Ina 實施)

### 步驟 3.1：硬體狀態機維持 IDLE 驗證 (Fio)
1. **檔案**：`PROJECT/IOTkiosk_v0/src/modules/bill_acceptor.c`
2. **驗證項目**：
   - 檢查 `ba_handle_result()` 處理 `BA_CMD_STACKED` 時：
     - 確認 `s_state` 在更新 lifetime 後確實置為 `BA_STATE_IDLE`。
     - 確認在此狀態下，若紙鈔機 UART 再次送來 `0x81 (BA_CMD_BILL_VALID)`，`ba_process_byte` 能 100% 正常進入 `ba_handle_escrow()`，不會被誤擋或拋棄。

### 步驟 3.2：Infra 事件監聽與轉發保證 (Ina)
1. **伺服器路徑**：`infra` (`/home/ubuntu/kiosk_event_listener.py`)
2. **驗證項目**：
   - 確認 `load_device_cache()` 正確快取 `kiosks` 表的 `3c0f02d42720 ↔ kiosk_002`。
   - 確認 `escrow` 與 `stacked` 事件轉發至 `https://win.tg25.win/internal/kiosk/*` 時，HTTP 200 回應耗時在 150ms 以內。

---

## 【Phase 4】驗收指標與測試步驟 (Acceptance Procedure)

### 實機測試流程（老邱機台 `kiosk_002`）：
1. **待機與綁定**：
   - 平板畫面清晰展示 QR 碼，紙鈔機維持 🔴 紅燈。
   - 老邱使用手機掃描機台 QR 碼，紙鈔機瞬間啟動馬達變 🟢 綠燈。
   - 平板切換為「老邱 歡迎光臨」，中央顯示「本次累計存入：NT$ 0」。
   - 手機同步進入主控台，【完成兌換】按鈕就緒。
2. **連續塞鈔測試（核心驗收項）**：
   - **塞入第 1 張 100 元**：
     - 紙鈔吸入，平板與手機顯示「讀取中...」，按鈕暫時反灰。
     - 入箱瞬間，平板中央大字蹦出 `NT$ 100`（伴隨粒子動畫），手機同步更新為 `NT$ 100`。
     - **關鍵檢驗點**：**平板絕對不跳出【繼續/離開】彈窗！紙鈔機維持 🟢 綠燈！**
   - **緊接著塞入第 2 張 500 元**：
     - 紙鈔順暢吸入，無任何卡頓或拒收。
     - 入箱瞬間，平板大字平滑滾動跳增為 `NT$ 600`（+6,000 代幣），手機同步跳增為 `NT$ 600`。
   - **再塞入第 3 張 1000 元**：
     - 平板與手機大字流暢跳轉為 `NT$ 1,600`（+16,000 代幣）。
3. **完成結算測試**：
   - 老邱在手機上點擊【完成兌換並結算】。
   - 機台紙鈔機在 1 秒內滅燈變 🔴 紅燈。
   - 平板跳出大綠勾「兌換完成！感謝光臨（本次存入 NT$ 1,600）」，3 秒後自動切回待機 QR 碼。
   - 手機顯示成功訊息，平滑回到首頁大廳，錢包總餘額增加 16,000 代幣。
4. **日誌零報錯驗收**：
   - 檢查 `yd177` 的 `/www/wwwroot/win.tg25.win/storage/logs/laravel.log`。
   - 整個儲值與結束流程中，**無任何 `Data truncated for column 'end_reason'` 報錯**，無任何 500 錯誤。
