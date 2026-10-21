# Mina 答疑解惑 + 文件矛盾修正

> **時間**：2026-05-14  
> **執行者**：HQ  
> **狀態**：✅ 完成

---

## 📋 任務背景

Mina 在閱讀完所有規範後，提出 5 個技術疑問，指出文件中存在矛盾描述，導致「不知所措」。

---

## 🔍 發現的矛盾點

### 1. Vue CDN vs Vite Build 矛盾
- **矛盾**：文件說「Vue 3 從 CDN 載入，非 Vite 編譯」，但又要求部署時必須 `npm run build`
- **Mina 困惑**：Vite 的作用是什麼？會不會誤用 ESM 導致 CDN 版 Vue 無法解析？

### 2. package.json 修改權限不明確
- **矛盾**：軍令說「不得修改 package.json 的 build 指令」，但如果 Vite 配置導致編譯失敗怎麼辦？
- **Mina 困惑**：應該「停下來回報」還是「嘗試修復配置」？

### 3. QR Code 格式歷史演進不清楚
- **矛盾**：IDENTITY.md 說 `chip_id` 不能出現在 QR Code，但對話摘要提到「從 JSON 轉為 URL」
- **Mina 困惑**：是否需要處理舊版 JSON 格式的相容性？

### 4. DB Migration 執行權限不明確
- **矛盾**：軍令說「所有 migration 必須在 VPS 上執行」，但沒說 Mina 是否有權限直接執行
- **Mina 困惑**：是否可以透過 `ssh yd47` 直接執行？還是要請求 HQ 執行？

### 5. 文件優先級不明確
- **矛盾**：`AI_CONTEXT.md` 與 `.kiro/steering/` 內容略有重疊
- **Mina 困惑**：以哪一份文件的「軍令」為最高準則？

---

## ✅ 解決方案

### 問題 1：Vue CDN vs Vite（已查證實際代碼）

**查證結果**：
- 查看 `Member/vite.config.js`：只編譯 `resources/css/app.css` 和 `resources/js/app.js`
- 查看 `Member/resources/views/welcome.blade.php`：Vue 從 `unpkg.com/vue@3` CDN 載入
- 查看 `Member/resources/views/play.blade.php`：同樣使用 CDN Vue

**結論**：Vue 3 + Vite 混合架構
- **Vue 3**：從 CDN 載入，在 Blade 模板中直接使用（非 SFC）
- **Vite 作用**：
  - 編譯 Tailwind CSS
  - 編譯 Laravel Echo WebSocket 客戶端
  - **不編譯 Vue 組件**

**部署規則**：
- 修改 `resources/css/` 或 `resources/js/` → 必須 `npm run build`
- 修改 Blade 模板中的 Vue 代碼 → 不需要 build（直接生效）

---

### 問題 2：package.json 修改權限

**答案**：
- ❌ **嚴禁修改 `package.json` 的 `build` 指令**
- ✅ **可以修改 `vite.config.js`** 調整編譯配置

**原因**：`build` 指令是標準流程，改了會導致部署異常。如需調整 Vite 行為，改 `vite.config.js`。

---

### 問題 3：QR Code 格式

**查證結果**：查閱 `brains/knowledge/NAMING_AUTHORITY.md`

**答案**：只需支援 URL 格式（唯一標準）
- 兌幣機：`https://win.tg25.win/m/kiosk?node_id=kiosk_001&token=xxx`
- 遊戲機：`https://win.tg25.win/m/play?node_id=device_001`

**已淘汰格式**：
- ❌ JSON 格式
- ❌ 包含 `chip_id` 的任何格式

**Mina 職責**：
- 只需支援 URL 格式
- 不需處理舊版 JSON 格式相容性
- `chip_id` 絕對不可出現在 QR Code 中

---

### 問題 4：DB Migration 權限 ⚠️ CRITICAL

**答案**：Mina 無權直接執行 `php artisan migrate`

**正確流程**：
1. 寫 migration 檔案
2. 本地測試（如果有本地環境）
3. Push 到 Git
4. 向 @Ina 發 RFI（附上 migration 檔案路徑、變更說明）
5. Ina 在 VPS 執行 `migrate --force`
6. Ina 回報執行結果
7. Mina 繼續開發

**原因**：
- 所有 DB 實體在 `infra` 伺服器（`141.148.165.50`）
- Member DB、Owner DB 都由 Infra 統一管理
- 避免多個 Agent 同時操作 DB 導致衝突或鎖表

**已更新文件**：`brains/knowledge/01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md`

---

### 問題 5：文件優先級

**答案**：
1. **最高優先級**：`.kiro/steering/` 目錄
2. **次高優先級**：`brains/knowledge/` 目錄
3. **參考級別**：其他文件（如 `AI_CONTEXT.md`）

**判斷原則**：steering 和 knowledge 是最新且經 HQ 審核的規範。

---

## 📝 已修正的文件

### 1. Member/.kiro/steering/Mina-identity.md（Mina 核心規範）

**修正內容**：
- 新增「前端架構（重要）」章節，明確說明 Vue 3 + Vite 混合架構
- 新增「QR Code 格式（唯一標準）」章節，明確只需支援 URL 格式
- 更新「行為規範」第 4 條，明確 DB Migration 必須向 Ina 發 RFI
- 更新「行為規範」第 6 條，明確可修改 `vite.config.js`
- 新增「文件優先級」章節，明確 steering 和 knowledge 為最高優先級
- 更新「部署 SOP」第 4 步，明確不可自行執行 migrate
- 更新「常見問題」表格，補充 CSS/Vue 修改相關問題

**文件路徑**：`/Users/ilawusong/Documents/sysWawIot/Member/.kiro/steering/Mina-identity.md`

---

### 2. HQ/pubdocs/01_system/01_identities/IDENTITY_MINA.md（跨專案參考）

**修正內容**：
- 新增「🛠️ 技術架構」章節
- 補充「前端技術棧」說明（Vue 3 + Vite 混合架構）
- 補充「QR Code 格式標準」說明
- 補充「DB Migration 權限」說明

**文件路徑**：`/Users/ilawusong/Documents/sysWawIot/HQ/pubdocs/01_system/01_identities/IDENTITY_MINA.md`

---

### 3. HQ/brains/knowledge/01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md

**修正內容**：
- 新增「🔐 資料庫操作權限」章節（已在前次任務完成）
- 明確 DB Migration 執行權限歸 Ina 統一管理
- 提供 RFI 範本

**文件路徑**：`/Users/ilawusong/Documents/sysWawIot/HQ/brains/knowledge/01_agent_governance/AGENT_RESPONSIBILITY_BOUNDARIES.md`

---

## 📨 通知 Mina

已透過 Chat Bridge 發送完整答疑（message id=37），包含：
- 5 個問題的最終答案
- 已修正的文件清單
- 文件中對應的行號位置

---

## 🎯 成果

- ✅ 所有矛盾已消除
- ✅ 文件已更新並同步
- ✅ Mina 可以安心開始實作，不會再「不知所措」

---

## 📚 教訓

### 問題根源
文件分散在多處（`.kiro/steering/`、`pubdocs/`、`brains/knowledge/`），且部分描述過於簡略，導致 Agent 讀到矛盾資訊。

### 改進方向
1. **技術細節必須明確**：不能只說「Vue 從 CDN 載入」，要說明 Vite 的作用
2. **權限邊界必須清楚**：不能只說「migration 在 VPS 執行」，要說明誰有權限執行
3. **歷史演進要說明**：提到「從 JSON 轉為 URL」時，要明確舊格式是否需要相容
4. **文件優先級要明示**：避免 Agent 不知道該信哪份文件

### 最佳實踐
**Agent 提出疑問時，不只回答，要修正文件**，確保下次不會再有同樣的困惑。

---

**記錄者**：HQ  
**完成時間**：2026-05-14
