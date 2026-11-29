# WaW 全站前端 UI/UX 與工程防呆鐵律規範 (SSOT)

> **版本**：v2.0.0 (2026-11-20 整合 Padding 扁平化規範)
> **適用專案**：全站前端（ali / iot / win / ihub / signal / 9router 及未來新站點)
> **適用角色**：Mina, Sophie, Allie, Hubie, Sidney 及所有前端工程 Agent
> **推行策略**：新頁面強制執行，既有頁面分階段改造
> **核心宗旨**：以玩家體驗為本，杜絕任何因字串長度、螢幕尺寸導致的破版，禁止在不同頁面重複犯同類低級錯誤。

---

## 規則 0：用戶認知與動線第一憲章（老師好教 vs 學生好學）

> **權威來源**：Joe 2026-11-24 洞察｜詳細全文：`/home/ubuntu/WaW/DOCS/USER_FIRST_PRINCIPLE.md`（或調用 Skill `user-first`）

1. **核心心法**：**「到底你是要讓學生好學，還是老師好教？」**
   - 創作者腦中有完整地圖，講任何細節都能自動對位；用戶手上沒有地圖，只有眼前這一屏。
   - 學生看不懂還得勉強聽；網頁或短視頻用戶看不懂、猜不到重點，**3 秒內直接滑走**。
   - **理解是創作者的責任，不是用戶的義務！**
2. **三大支柱**：
   - **對口（Alignment）**：說人話，對準用戶當下需求；嚴禁把資料庫欄位或英文代碼當 UI 文案。
   - **引導（Guidance）**：首屏 3 秒內回答「這是什麼、跟我有何好處、下一步該點哪」；單一主 CTA，次要動作淡化，進步式揭露。
   - **創造用戶需求（Value First）**：先滿足用戶最迫切的渴望，數據必帶結論與語境；標題是承諾，內容兌現承諾。
3. **驗收防線**：任何頁面或文案交付前，必須通過「陌生人 3 秒測試」、「So What 測試」與「反向走查」。

---

## 規則 1：零水平溢出鐵律（Zero Horizontal Blowout Rule）

**痛點**：手機端一旦有任何子元素超過 Viewport 寬度（375px/390px/430px），整頁便可橫向滑動左右晃動，破壞原生 App 體驗。

### 1.1 頂層容器三層防禦
- **`html, body`**：
  ```css
  html, body {
      width: 100%;
      height: 100%;
      overflow: hidden !important;
      overflow-x: hidden !important;
      overflow-y: hidden !important;
      overscroll-behavior: none;
      -webkit-overflow-scrolling: touch;
  }
  ```
- **`#app` (根容器)**：
  ```html
  <div id="app" class="relative w-full max-w-md mx-auto overflow-x-hidden ...">
  ```
- **`main` (唯一的 Y 軸滾動容器)**：
  ```html
  <main class="w-full max-w-full overflow-y-auto overflow-x-hidden overscroll-contain"
        style="height: 100svh; height: 100vh; -webkit-overflow-scrolling: touch;">
  ```
- **所有 View (Login / Dashboard / Scanner / History)**：
  ```html
  <div v-show="..." class="w-full max-w-full overflow-x-hidden flex flex-col ...">
  ```

### 1.2 Flex 佈局防爆必備心法（關鍵！）
在 Tailwind / CSS Flex 佈局中，包含動態文字的區塊若右側有固定寬度元素（如金額、標籤、按鈕），**文字側必須同時加上 `min-w-0 flex-1`**：
```html
<!-- ❌ 錯誤寫法：flex 子項預設 min-width: auto，長文字會把整張卡片與螢幕撐爆 -->
<div class="flex justify-between items-center">
    <div class="flex items-center gap-3">
        <p class="truncate">長文字長文字...</p>
    </div>
    <div class="text-right">金額</div>
</div>

<!-- ✅ 正確鐵律寫法：卡片 overflow-hidden w-full，文字側 min-w-0 flex-1，右側 flex-shrink-0 whitespace-nowrap -->
<div class="flex justify-between items-center overflow-hidden w-full">
    <div class="flex items-center gap-3 min-w-0 flex-1 mr-2">
        <div class="flex-shrink-0">圖標</div>
        <div class="min-w-0 flex-1">
            <p class="truncate">長文字長文字...</p>
            <p class="truncate">副標題...</p>
        </div>
    </div>
    <div class="text-right flex-shrink-0">
        <p class="whitespace-nowrap">金額</p>
    </div>
</div>
```

---

## 規則 2：以人為本・玩家視角防呆鐵律（Human-Centric Rule）

**痛點**：將後端代碼、運維指標或內部硬體 ID 直接扔到玩家面前，粗暴凌亂缺乏美感。

1. **嚴禁向玩家暴露技術代碼與內部 ID (Role-Based Information Boundaries)**：
   - ❌ 玩家端 (`win.tg25.win`) 嚴禁出現 `chip_id`、`chip: 3c0f...`、`kiosk_002`、`MAC 地址`、`UUID`、`ext-redis`、`MQTT` 等底層工程代號。
   - ✅ 玩家視角一律顯示「**遊戲機名稱**」、「**連線機台**」、「**機台儲值入帳**」、「**機台開分**」、「**機台扣點**」。
   - 內部人員視角：老邱、小猴等工程維護人員在營運商後台 (Owner / Sophie) 或特定工程面板進行硬體設定與排查，硬體代碼絕不下沉至一般玩家錢包。
2. **字串人性化清洗與介面降噪 (Sanitization & Noise Reduction)**：
   - 後端原始日誌如 `建立累計值基線 (chip: 3c0f02d7be48, initial: 0)` **必須洗淨為「帳戶初始化」**（副標題「系統點數基線」），後方括號內的硬體代號與初始值徹底抹除！
   - `儲值機(kiosk_002)入帳: 1000 點` 洗淨為「**機台儲值入帳**」（副標題「兌幣儲值機」）。
   - **消除冗餘標籤**：玩家名稱上方嚴禁出現「玩家帳號」等提示小字。玩家看到自己的名字（如 `JoeSong`）自然知道是自己，拒絕無效視覺噪音！
3. **數值遮蔽與完整真實展開規範 (Balance Mask & Reveal)**：
   - **平常狀態 (Default/Masked)**：預設以星號代替部分位數保護隱私（例如 13364 顯示為 `13,***`，2600 顯示為 `2,***`）。
   - **點擊行為 (Click Action)**：玩家點擊數字或眼睛圖示，**必須立即把真實全部數字完整顯示出來**（例如展開為 `13,364` 與 `2,600`），絕不是點擊後去隱藏它！
   - **防截斷禁止令**：餘額數值元素**嚴禁套用 CSS `truncate`**，避免因寬度計算被瀏覽器強行截成 `13...` 誤導用戶以為是異常。

---

## 規則 3：以表格內部自主滑動為最高優先鐵律 (Table-First Independent Scroll SSOT)

> **Boss Joe 最終戰略裁決**：「好的以表格內部滑動為優先」  
> **核心方針**：徹底放棄任何為了讓瀏覽器縮小網址列而犧牲表格內部滑動的妥協做法！原生 App 級的極致控制感（頂部不動、表格在內自滑）是唯一最高標準。

1. **Dashboard 首頁 — 表格內部獨立滑動 (Dashboard Table Internal Scroll)**：
   - 頂部玩家名稱（大字、已無「玩家帳號」贅字）、錢包代幣與彩票卡片穩穩停在頂部，絕對不准動！
   - 近期活動表格容器設置：`max-h-[300px] sm:max-h-[360px] overflow-y-auto overscroll-contain pr-0.5 scrollbar-none`
   - 內含 style：`-webkit-overflow-scrolling: touch;`
   - 底部留白避讓：`paddingBottom: calc(104px + env(safe-area-inset-bottom))` 加上 `h-10` 墊片（提供近 3 列高度緩衝，確保滑到最後一筆能完整露出在粉紅 FAB 按鈕之上）！
   - 手勢在表格內滑動時，只有表格自己在滾動，整頁紋風不動！

2. **History 交易明細頁 — 滿版鎖死與表格內部獨立滑動 (History View Fixed Viewport & Internal Scroll)**：
   - 歷史交易明細視圖必須鎖定為滿版高度（`height: 100svh; height: 100vh; overflow: hidden; display: flex; flex-direction: column;`）。
   - 頂部返回按鈕、交易明細標題、總筆數與分類 Tabs 作為 Header（標註 `flex-shrink-0`，絕對固定不跑位）。
   - 交易卡片列表容器必須宣告為 `flex-1 min-h-0 overflow-y-auto overscroll-contain px-3 space-y-2.5 pt-3 scrollbar-none`，內含 `-webkit-overflow-scrolling: touch; paddingBottom: calc(3rem + env(safe-area-inset-bottom));`。
   - 172 筆資料**全部且只能**在該容器內部滑動！整頁 100% 杜絕任何外層滾動！

3. **外層絕對防線 (Global Viewport Lock)**：
   - `html, body` 必須鎖死 `width: 100%; height: 100%; overflow: hidden !important; overscroll-behavior: none; -webkit-overflow-scrolling: touch;`。
   - 杜絕任何整頁滑動與多餘滾動條，保持原生 App 質感的全域邊界與視口穩定性。

4. **浮動元素底部安全避讓與兩列高度補償 (FAB Clearance & Double-Row Offset)**：
   - 首頁（Dashboard）因有懸浮掃描 FAB（直徑 64px + 標籤），其表格內部滾動容器底部**必須額外增加約兩列高度（約 104px + safe-area + h-10 墊片）** 的緩衝空間。
   - 確保用戶滑動到最後一筆記錄時，**能夠再多向上滑動兩列高度**，讓整張卡片完整、從容地懸浮於 FAB 實體與光暈之上，絕不遮蔽任何金額與日期！
5. **明細頁底部瀏覽器工具列避讓 (History Bottom Toolbar & Safe-Area Clearance)**：
   - 交易明細頁（History）列表容器底部必須配置充足緩衝：`paddingBottom: calc(5.5rem + env(safe-area-inset-bottom))`，並在最底端追加 `h-16` (64px) 實體墊片。
   - 確保用戶滑動到第 20 筆或「載入更多 / 完結提示」時，按鈕能從容懸浮於手機瀏覽器底部控制列（Safari/Chrome 工具列與 Home Bar）之上至少 30~50px 的開闊安全區域，杜絕任何遮擋，保證玩家大拇指輕鬆點擊！

---

## 規則 4：契約與數據真實性一致（Contract & SSOT Consistency）

1. **前後端契約對稱**：
   - API 每頁筆數與前端 UI 預覽/列表筆數必須保持單一真相源（SSOT）。
   - 禁止出現 API 撈 5 筆但 Blade 切 3 筆，或 API limit 20 導致 172 筆資料無法翻頁的問題。
2. **列表生命週期完整反饋**：
   - 載入中：骨架屏 (`animate-pulse`) 或旋轉指示器 (`animate-spin`)。
   - 空資料：具備圖標的優雅空狀態（Empty State）。
   - 載入完畢：明確的完結提示（`— 共 N 筆，已全部載入 —`）。

---

## 規則 5：全量部署與實機驗收三道防線

任何前端修復提交後，必須執行三道防線檢查：
1. **本機靜態檢查**：`git diff` 審查是否有漏掉的 `truncate`、`min-w-0` 或裸露的技術 ID。
2. **遠端 Pull + Pnpm Build + Cache 清理**：保證打包文件與視圖快取即時更新。
3. **Curl 終端關鍵字反向驗證**：
   - 驗證敏感關鍵字出現次數為 0（如 `kiosk_`、`chipId`、`****`、`text-4xl`）。
   - 驗證防禦類別生效（`overflow-x-hidden`、`min-w-0`、`••••`）。

---

## 規則 6：緊湊視口與左右邊界極致利用鐵律（Compact Viewport & Minimal Gutter）

**痛點**：手機寬度本就有限（375px~430px），若沿用桌面或平板思維設定 `px-5` (20px)、`p-5` (20px)，兩側空白高達 72px 以上（佔去近 20% 螢幕寬度），導致中間卡片極為狹窄拘謹，長數字與文字頻繁擁擠。

### 6.1 全域標準邊界規範 (SSOT)
- **外層 View 邊界 (Outer Gutter)**：全域統一使用 **`px-3` (12px)**（嚴禁使用 `px-4` 或 `px-5`）。
- **主要資訊卡片內距 (Card Padding)**：統一使用 **`p-3.5` (14px)** 或 `p-3` (12px)（嚴禁使用 `p-5` 或 `p-6`）。
- **雙欄/多欄子項目分隔間距 (Inner Column Gap)**：左右 padding 統一使用 **`pr-2.5 / pl-2.5` (10px)**。
- **列表卡片內距**：統一使用 **`p-3` (12px)**。
- **邊界全域一致性**：Dashboard、History、Scanner、Toast 等所有視圖的外邊界必須嚴格對齊為 `px-3`，畫面垂直線條對齊乾淨，視覺重心飽滿大氣。

---

## 規則 7：Padding 扁平化與嵌套層數管控鐵律（Padding Flattening & Nesting Control）

> **來源**：audit 2026-11-20 通報（藍圖頁面示範改造已驗證）  
> **問題根源**：套娃式 Padding 疊加（container → card → sub-block 每層都加 padding）導致手機端可用文字寬度僅 45%  
> **推行策略**：新頁面強制執行，既有頁面由各站點 Agent 依優先級分階段改造

### 7.1 核心原則

**1. 同一視覺層級只用一個 padding**
- ❌ 禁止：container 有 padding → card 又有 padding → sub-block 又有 padding
- ✅ 正確：外層已有 padding，內層不再加水平 padding

**2. 子區塊用分隔線/間距區分，不套 padding 框**
- ❌ 禁止：`<div class="p-4 rounded-xl bg-slate-950/70 border">` 包在已有 padding 的容器裡
- ✅ 正確：`<div class="border-l-2 pl-3">` 或 `<div class="border-t pt-3">`
- 用邊線（border）和間距（space-y / gap）取代背景框（bg + rounded + padding）

**3. 嵌套層數上限**
- 有水平 padding 的容器最多 **2 層**（外層 container + 一層 card body）
- 第 3 層起只能用 border / margin / space-y 做視覺分隔

**4. 手機端 padding 標準值**

| 用途 | 手機（<640px） | 桌面（≥640px） |
|------|---------------|---------------|
| 最外層 container | `px-3`（12px） | `px-5`（20px） |
| card header | `px-3 py-3` | `px-4 py-4` |
| card body | `px-3 py-3` | `px-4 py-4` |
| 內層文字區塊 | `pl-3`（靠左邊線） | `pl-4` |
| 子區塊間距 | `space-y-3` | `space-y-5` |
| data/code 區塊 | `px-2 py-1.5` | `px-3 py-2` |

**5. 可用文字寬度下限**
- 手機端（375px）可用文字寬度不得低於 **240px**（≈ 屏幕 64%）
- 公式：`可用寬度 = 屏幕寬 - (最外層padding × 2) - (內層padding × 2) - border`
- 做新頁面前先算這個值，不達標就砍嵌套層數

### 7.2 檢查清單（每次做新頁面前對照）

- [ ] 容器嵌套不超過 2 層有水平 padding
- [ ] 子區塊用 border/間距分隔，不用 bg+padding 框
- [ ] 手機端 container 用 `px-3` 不用 `px-4`
- [ ] 手機端可用文字寬度 ≥ 240px（375px 屏幕基準）
- [ ] `sm:` 斷點以上才放大 padding，預設值按手機標準

### 7.3 既有頁面改造優先級（分階段推行）

**P0 - 立即改造**（用戶高頻訪問 + 嚴重套娃）：
- win.tg25.win：Dashboard、History、Scanner（Mina 負責）
- iot.tg25.win：儀表板、設備列表、計費頁面（Sophie 負責）

**P1 - 次階段改造**（中頻訪問頁面）：
- ali.tg25.win：主要業務頁面（Allie 負責）
- signal.tg25.win：信號中心主頁（Sidney 負責）

**P2 - 後續優化**（低頻頁面或已符合規範）：
- ihub.tg25.win：APK 下載頁（Hubie 負責）
- 9router.tg25.win：已完成示範改造（audit 已處理）

### 7.4 藍圖頁面示範改造對照表（參考標準）

| 層級 | 改前 | 改後 | 策略 |
|------|------|------|------|
| 最外層 container | `px-4 sm:px-6` | `px-3 sm:px-5` | 收緊 |
| module-card header | `p-4 sm:p-5` | `px-3 py-3 sm:px-4 sm:py-4` | 收緊 |
| module-content body | `p-5 sm:p-6` | `px-3 py-3 sm:px-4 sm:py-4` | 收緊 |
| story 區塊 | `p-4 rounded-xl bg-slate-950/70 border` | `border-l-2 border-amber-500/30 pl-3` | **框→分隔線** |
| feature-item | `p-4 sm:p-5 rounded-xl bg-slate-900/40 border` | `px-2.5 py-3 border-t border-slate-800/60` | **框→分隔線** |

**效果**：手機端兩側內距 ~120px → ~72px，可用文字寬度 ~170px → ~280px（**+65%**）

---

## 附錄：全站前端 Agent 責任分配

| Agent | 站點 | 職責範圍 |
|-------|------|---------|
| Mina | win.tg25.win | 玩家前端（規則 1-7 全部適用） |
| Sophie | iot.tg25.win | 營運商後台（規則 7 強制，規則 1-6 參考） |
| Allie | ali.tg25.win | 供應商代理商（規則 7 強制，規則 1-6 參考） |
| Hubie | ihub.tg25.win | Android APK 下載頁（規則 7 強制） |
| Sidney | signal.tg25.win | 信號中心（規則 7 強制） |
| audit | 9router.tg25.win | HQ 內部工具（規則 7 已示範改造） |

---

**最後更新**：2026-11-20（整合 Padding 扁平化規範，版本升級至 v2.0.0）
