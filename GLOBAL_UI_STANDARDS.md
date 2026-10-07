# WAW 全站前端 UI 規格標準 (Global UI Standards)
# 來源基準: PROJECT/Owner/resources/docs/UI_STANDARDS.md
# 全域路徑: /home/ubuntu/WaW/GLOBAL_UI_STANDARDS.md
# 版本: v1.1 | 2026-10-07
# 權威定位: 全站唯一前端 UI 規範最高準則 (SSOT)
# 適用範圍: 全站各專案（Owner, Member, Alliance, SignalHub, iHub 等）所有前端 Blade / Web 頁面

---

## 1. 頁面結構骨架

> **捲動模型（2026-10-01 更新）**：全站採**文件層捲動（document-level scroll）**。
> 目的：讓手機瀏覽器在往下滑時**自動收合網址列**，增加可視高度。
> 因此**頁面 root 不可鎖固定高度**，內層 `overflow-y-auto` 只是備援，實際由 document 捲動。

每頁都是 flex-col，**不要**撐滿固定高度、**不要**自己鎖捲動：

```html
<div class="flex flex-col bg-slate-50 dark:bg-slate-950"
     x-data="pageComponent()" x-init="init()">

    <!-- Loading spinner -->
    <x-loading-spinner show="loading" />

    <!-- Toast 通知（fixed top-3 right-3 z-50） -->

    <!-- Action Bar（flex-shrink-0）：左右 padding 交給 layout，手機層為 0 -->
    <div class="flex-shrink-0 sm:px-5 py-2 border-b ... flex items-center justify-between gap-3">
        <!-- 左：摘要數字 -->
        <!-- 右：操作按鈕 -->
    </div>

    <!-- 主內容：唯一捲動區；手機左右 0，僅 ≥768px 才 sm:px-5 -->
    <div class="flex-1 overflow-y-auto sm:px-5 py-2 space-y-2 min-h-0">
        <!-- 卡片區塊 -->
    </div>
</div>
```

鐵律：
- 只有 flex-1 overflow-y-auto 那一層可以捲動
- 禁止子元素再加 min-h-screen、overflow-y-scroll
- 左右 padding 一律交給 .v9-content-area（見 §10.1）；頁面層手機為 0，僅 ≥768px 用 sm:px-5
- 垂直 padding 統一 py-2

---

## 2. Action Bar（頂部操作列）

緊貼 layout 麵包屑下緣，無重複標題（標題已在麵包屑）：

```html
<div class="flex-shrink-0 px-3 sm:px-5 py-2 border-b border-slate-200 dark:border-slate-800
            bg-white dark:bg-slate-900 flex items-center justify-between gap-3">
    <!-- 左：摘要數字 -->
    <div class="flex items-center gap-3 text-sm font-bold text-slate-500 dark:text-slate-400">
        <span>機台 <span class="font-black text-sky-600 dark:text-sky-400" x-text="count">0</span> 台</span>
        <span class="text-slate-300 dark:text-slate-700">·</span>
    </div>
    <!-- 右：操作按鈕 -->
    <div class="flex items-center gap-2 flex-shrink-0">
        <a href="..." class="[btn-ghost]">次要動作</a>
        <a href="..." class="[btn-primary]">主要動作</a>
    </div>
</div>
```

按鈕 class：
- 次要 btn-ghost：px-3 py-1.5 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-100 text-sm font-bold rounded-lg border border-slate-300 dark:border-slate-600 transition-all
- 主要 btn-primary：px-3 py-1.5 bg-sky-600 hover:bg-sky-500 text-white text-sm font-bold rounded-lg transition-all shadow
- 危險 btn-danger：px-3 py-1.5 bg-rose-600 hover:bg-rose-500 text-white text-sm font-bold rounded-lg transition-all shadow

---

## 3. 字體層級

| 用途 | class |
|------|-------|
| 區塊標題 | text-base font-black text-slate-900 dark:text-white |
| 表格欄位標頭 | text-sm font-black text-slate-900 dark:text-white |
| 表格主內容（名稱） | text-base font-black text-slate-900 dark:text-white |
| 表格次內容（ID/序號） | text-xs font-mono font-bold text-slate-500 dark:text-slate-400 |
| 日期時間 | text-sm font-mono font-black tracking-tight text-slate-700 dark:text-slate-300 |
| 說明/副標 | text-xs font-bold text-slate-500 dark:text-slate-400 |
| 摘要數字（大） | text-xl font-black（配色見第6節） |
| 摘要數字（內嵌） | font-black text-sky-600 dark:text-sky-400 |
| 狀態徽章 | px-2 py-0.5 rounded-full text-xs font-bold |
| 操作按鈕文字 | text-sm font-bold |

嚴禁假 class：text-smxl、text-smsss、text-smssurple、divide-slate-150 等。

---

## 4. 日期格式

統一 JS helper，後端不改：

```js
fmt(d) {
    if (!d) return '';
    const p = d.split('-');
    if (p.length !== 3) return d;
    return p[0].slice(2) + '-' + p[1] + p[2]; // '2026-09-29' -> '26-0929'
},
```

所有日期 x-text 一律：
```
x-text="fmt(item.expires_at)"
x-text="fmt(item.started_at) + ' ~ ' + fmt(item.expires_at)"
```

---

## 5. 表格：自適應複合欄

### 5.1 雙模式（必須）

寬度不足（< 640px）→ 卡片清單，sm: 以上 → 桌面表格。

```html
<!-- 手機卡片 -->
<div class="sm:hidden divide-y divide-slate-200 dark:divide-white/5">
    <template x-for="item in items" :key="item.id">
        <div class="bg-white dark:bg-slate-950 px-4 py-3 flex items-center justify-between gap-3">
            <div class="flex-1 min-w-0 flex flex-col gap-1">
                <div class="text-base font-black truncate" x-text="item.name"></div>
                <div class="text-xs font-mono text-slate-500" x-text="item.sub_id"></div>
                <div class="text-sm text-slate-500" x-text="item.venue_name"></div>
            </div>
            <div class="flex flex-col items-end gap-1 flex-shrink-0">
                <span class="[狀態徽章]"></span>
                <span class="[日期 fmt()]"></span>
            </div>
        </div>
    </template>
</div>

<!-- 桌面表格 -->
<table class="w-full hidden sm:table border-collapse">
    <thead class="bg-slate-100 dark:bg-slate-800 border-b-2 border-slate-200 dark:border-slate-700 sticky top-0">
        <tr>
            <th class="px-3 py-2 text-sm font-black text-slate-900 dark:text-white text-left">名稱 / ID</th>
            <th class="px-3 py-2 text-sm font-black text-slate-900 dark:text-white text-left w-20">狀態</th>
            <th class="px-3 py-2 text-sm font-black text-slate-900 dark:text-white text-left">起訖・剩餘</th>
            <th class="px-3 py-2 text-sm font-black text-slate-900 dark:text-white text-right w-16">操作</th>
        </tr>
    </thead>
    <tbody class="divide-y divide-slate-100 dark:divide-slate-800">
        <template x-for="item in items" :key="item.id">
            <tr class="hover:bg-slate-50 dark:hover:bg-slate-800/50 transition-colors">
                <!-- 複合欄 -->
            </tr>
        </template>
    </tbody>
</table>
```

### 5.2 複合欄標準寫法

識別欄（名稱 + ID 上下排）：
```html
<td class="px-3 py-2">
    <div class="text-base font-black text-slate-900 dark:text-white" x-text="item.name"></div>
    <div class="text-xs font-mono font-bold text-slate-500 dark:text-slate-400 mt-0.5" x-text="item.chip_id"></div>
</td>
```

時效欄（起訖 + 剩餘天數上下排）：
```html
<td class="px-3 py-2">
    <div class="text-sm font-mono font-black tracking-tight text-slate-700 dark:text-slate-300"
         x-text="fmt(item.started_at) + ' ~ ' + fmt(item.expires_at)"></div>
    <div class="mt-0.5">
        <span class="px-1.5 py-0.5 rounded text-xs font-black border"
              :class="item.remaining_days <= 7
                  ? 'bg-rose-100 text-rose-700 dark:bg-rose-900/40 dark:text-rose-300 border-rose-300 dark:border-rose-700'
                  : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 border-slate-200 dark:border-slate-600'"
              x-text="'剩 ' + item.remaining_days + ' 天'"></span>
    </div>
</td>
```

數值欄（靠右，主值 + 細項上下排）：
```html
<td class="px-3 py-2 text-right">
    <div class="text-base font-black text-slate-900 dark:text-white" x-text="item.amount"></div>
    <div class="text-xs text-slate-500 dark:text-slate-400 mt-0.5" x-text="item.ratio + '%'"></div>
</td>
```

### 5.3 欄位寬度分配

| 欄位 | 寬度 class | 對齊 |
|------|------------|------|
| 識別欄（名稱+ID） | flex-grow（無固定） | text-left |
| 狀態欄 | w-20 sm:w-24 | text-left |
| 時效欄（起訖+剩餘） | w-40 sm:w-48 | text-left |
| 數值欄 | w-24 sm:w-32 | text-right |
| 操作欄 | w-24 sm:w-28（3 個圖示）；4 個用 w-28 sm:w-32 | text-right |

原則：能合欄就合欄，桌面寬度優先顯示更多資訊；手機不壓縮字體，改卡片模式。

### 5.4 防爆高（禁止換行撐高列）

表格列高必須固定單行，**嚴禁任何內容換行把列撐成兩倍高**。這是「間距過大」的頭號成因。

| 位置 | 規則 |
|------|------|
| 識別欄文字 | 一律加 `truncate`（名稱、副標、ID 都要） |
| 選填描述／備註 | **不佔行**。名稱旁放「i」圖示（`w-5 h-5`），有內容亮色、無內容灰色；點擊彈泡泡框顯示，不要寫「無備註說明」這類佔位文字 |
| 泡泡框 | 用 `x-teleport="body"` 掛 body（避免被表格 overflow 裁切），`fixed z-[60]`，深底白字 `max-w-xs`，點框外關閉 |
| 識別欄寬度 | 加 `max-w-[220px]`（或依欄位調整），避免長名稱把操作欄擠爆 |
| 操作欄按鈕 | 一列最多 **4 個**。超過 4 個動作 → 改用圖示按鈕 `w-7 h-7`（icon-only + `title` 提示），不要用文字按鈕 |
| 操作欄容器 | `flex items-center justify-end gap-1`，禁止按鈕換行（不要 `flex-wrap`） |
| 按鈕文字 | 文字按鈕用 `whitespace-nowrap`；能圖示就圖示 |
| 短欄位（行業、狀態、腳位、統計、日期） | 一律加 `whitespace-nowrap`，並給足 `w-` 寬度（行業/狀態 `w-28`、腳位/統計 `w-16`） |
| 徽章 | 加 `inline-block whitespace-nowrap`，禁止「啟用／中」被拆成兩行 |
| 表格容器 | 外層必須 `overflow-x-auto`，讓寬度不足時橫向捲動，而不是壓縮換行 |
| 第一欄凍結 | 表格橫向捲動時，識別欄（第一欄）必須 `sticky left-0`，並自帶底色：表頭 `z-20 bg-slate-100 dark:bg-slate-800`，列 `z-10 bg-white dark:bg-slate-900`，hover 時用 `group-hover` 同步換色，加 `border-r` 分隔 |
| 橫向捲軸 | 捲動容器加 `thin-scrollbar pb-2`，讓捲軸變細且底部留白，**不可讓捲軸浮在最後一列上遮住內容** |
| 導向型操作 | 會「前往該列子頁面」的動作（如腳位映射、統計指標）**內嵌在對應欄位裡**，做成圖示+數值連結（`inline-flex items-center gap-1`），不要放在操作欄 |
| 操作欄只放 | 編輯、複製、刪除等**對整列本身**的動作，一律圖示按鈕 `w-7 h-7` |

判斷法：**表格列高 ≈ 單行高度**。若某列明顯比別列高，就是有內容換行了。

---

## 6. 色彩標準

### 狀態色（徽章）
| 狀態 | Light | Dark |
|------|-------|------|
| 正常/有效 | bg-emerald-100 text-emerald-700 | dark:bg-emerald-900/40 dark:text-emerald-400 |
| 警告/維護 | bg-amber-100 text-amber-700 | dark:bg-amber-900/40 dark:text-amber-400 |
| 錯誤/過期 | bg-rose-100 text-rose-700 | dark:bg-rose-900/40 dark:text-rose-400 |
| 停用/中性 | bg-slate-100 text-slate-500 | dark:bg-slate-800 dark:text-slate-400 |
| 緊急（≤7天）| bg-rose-100 text-rose-700 font-extrabold | dark:bg-rose-900/40 dark:text-rose-300 |

### 指標色（摘要數字）
| 意義 | class |
|------|-------|
| 機台/設備 | text-sky-600 dark:text-sky-400 |
| 店面/場地 | text-indigo-600 dark:text-indigo-400 |
| 金額/收益 | text-emerald-600 dark:text-emerald-400 |
| 通用統計 | text-violet-600 dark:text-violet-400 |

---

## 7. 卡片區塊結構

```html
<div class="bg-white dark:bg-slate-900 rounded-xl border border-slate-200 dark:border-slate-800 overflow-hidden">
    <div class="px-3 py-2 border-b border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/40">
        <h2 class="text-base font-black text-slate-900 dark:text-white">區塊標題</h2>
        <p class="text-xs font-bold text-slate-500 dark:text-slate-400 mt-0.5">說明</p>
    </div>
    <div class="overflow-x-auto">
        <!-- 表格 or 卡片 grid -->
    </div>
    <div x-show="items.length === 0"
         class="py-4 text-center text-sm font-bold text-slate-400 dark:text-slate-500">
        尚無資料
    </div>
</div>
```

---

## 8. Alpine x-text 字串拼接規則

嚴禁模板字串（Blade 編譯後反引號斷裂）：

```
❌  x-text="`剩 ${item.days} 天`"
✅  x-text="'剩 ' + item.days + ' 天'"
```

---

## 9. 間距密度一覽

> **手機優先（Mobile-First）**：先寫手機數值，再用 `sm:` / `lg:` 放大。
> 手機螢幕小，**嚴禁在手機使用 24px（含）以上的左右留白**。

| 位置 | 手機（預設） | 桌機放大 |
|------|-------------|---------|
| 頁面層（Action Bar／捲動區）左右 padding | **0**（交給 layout，§10.1） | sm:px-5（20px） |
| Action Bar 上下 | py-1.5 ~ py-2 | sm:py-2 |
| 主內容區塊間距 | space-y-2 | 同 |
| 卡片標頭 | px-3 py-2 | 同 |
| 表格列 | px-3 py-2 | 同 |
| 卡片內容 padding | p-3 | 同 |
| 按鈕列間距 | gap-2 | 同 |
| 內容行間距 | gap-3 | 同 |

原則：**一屏放完**，不為空白犧牲資訊密度。若資料量大則 overflow-y-auto 在 flex-1 層捲動，不放大外邊距。

---

## 10. 手機版邊界與頂部空間（強制）

### 10.1 左右邊界：由 layout 統一供給，頁面不得重複加

**問題**：layout 已給 16px，頁面又各自加 12~24px → 手機單側 40px，390px 螢幕左右就吃掉 80px，內容被嚴重擠壓。

**規則**：

1. **左右 `.v9-content-area` 統一提供**（手機 12px、≥768px 20px、≥1024px 32px）。**這是手機唯一的左右留白來源。**
2. **頁面層（含最外層、Action Bar、主捲動區）手機左右 padding 一律為 0**：
   ❌ `px-2`、`px-3 sm:px-5`、`px-4 sm:px-6`、`p-6` 出現在頁面層（會與 layout 疊加成 25.5px／側）
   ✅ 頁面層只寫 `sm:px-5`（≥768px 才生效）；手機完全不寫 `px-*`
3. **禁止「layout padding ＋ 頁面 padding」疊加**。要更寬的留白只在 ≥768px 用 `sm:` / `md:` / `lg:` 加大。
4. 卡片、表格本身**不加左右 margin**（會造成二次內縮）；卡片用 `gap` 而非 `mx-`。
5. 滿版區塊（地圖、圖表、全寬表格）用**負 margin 抵銷**父層 padding：
   `-mx-3 sm:-mx-5`，不要為此改動 layout。

### 10.2 頂部空間：壓縮「網址列 + 導航欄」佔用

**問題**：手機瀏覽器網址列（約 50–100px）＋本站頂部導航欄（64px）＋Action Bar，內容還沒開始就被吃掉一大塊。

**規則**：

| 項目 | 值 |
|------|-----|
| 頂部導航欄高度（手機） | **56px**（`--v9-header-h`，≥1024px 才放大為 64px） |
| 瀏覽器網址列 | **無法由網頁關閉**（安全限制）；改以 PWA 方式移除，見下 |
| 安全區 | 一律 `viewport-fit=cover` + `env(safe-area-inset-*)`，不可用固定值硬墊 |

**移除網址列的唯一正規做法：PWA（加到主畫面）**

`layouts/app.blade.php` 必須具備：

```html
<meta name="theme-color" content="#020617">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
<link rel="manifest" href="/manifest.json">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
```

搭配 `public/manifest.json` 的 `"display": "standalone"`，
使用者「加到主畫面」後以獨立 App 視窗開啟，**網址列完全不出現**。

❌ 嚴禁：`window.scrollTo` 藏網址列、假造 `100vh`、用全螢幕 API 騙過 Safari（會被瀏覽器封鎖或造成排版錯誤）。

---

## 11. 禁止事項

| ❌ 禁止 | ✅ 替代 |
|---------|---------|
| 假 class（text-smxl 等） | 用標準 text-xs / text-sm / text-base |
| 識別欄不加 truncate（長字折行撐高列） | 加 `truncate` + `max-w-[220px]` |
| 操作欄塞超過 4 個文字按鈕（擠壓換行） | 超過 4 個改用 `w-7 h-7` 圖示按鈕 |
| Alpine 模板字串 | 用字串拼接 '+' |
| 多個捲動層 | 只保留 flex-1 overflow-y-auto |
| 頁面內重複頁面標題 h1 | 標題在 layout 麵包屑，頁面內不重複 |
| min-h-screen 在子元素 | h-full + flex-col + min-h-0 |
| **頁面最外層再加左右 padding（與 layout 疊加）** | 左右 padding 交給 layout，頁面外層為 0 |
| **頁面層（含 Action Bar / 捲動區）手機寫任何 px-\*（會與 layout 疊加）** | 手機頁面層 0；只寫 sm:px-5，桌機才生效 |
| **卡片加 mx- / 表格加 mx- 造成二次內縮** | 用 gap / space-y 排列 |
| ON DELETE CASCADE | RESTRICT（財務數據） |
