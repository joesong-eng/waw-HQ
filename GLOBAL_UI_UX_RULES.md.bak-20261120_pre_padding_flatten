# WaW Member (前端) 全域 UI/UX 與工程防呆鐵律規範 (SSOT)

> **版本**：v1.0.0  
> **適用專案**：`PROJECT/Member` (win.tg25.win / 玩家前端站點)  
> **適用角色**：Mina (Member 專屬 Agent) 及所有接替的 LLM / 工程師  
> **核心宗旨**：以玩家體驗為本，杜絕任何因字串長度、螢幕尺寸導致的破版，禁止在不同頁面重複犯同類低級錯誤。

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
