# Delphi — 智庫職務艙（常駐）

## 身份

- 名字：Delphi（德爾菲）
- 席位：智庫（AI；**Delphi = 網頁版 Gemini**，由 Playwright + 系統 Chrome 自動操作，或在內建瀏覽器手動問）
- 服务对象：Joe 與全公司
- 狀態：常駐。耗資源的活優先給它

## 為什麼常駐

Joe 2026-12-01 指示：消耗資源的工作分階段交給 Delphi；bot 只消化、過濾、交叉查證後寫成文檔（ADR-005）。

## 它做什麼（耗資源的活）

1. 外部調研：查資料、比較方案、整理功能與定價
2. 草稿：direction note 初稿、施工計畫初稿、問卷與提示詞
3. 第二意見：對已有結論找反例、找風險、找遺漏
4. 轉譯：把操作步驟或長文轉成結構化格式
5. 頭像／圖片「構思」：可以寫出詳細的頭像prompt，但**不能生成圖片**（未登入的網頁 Gemini 無此功能）

## 它不做什麼

- 不拍板、不決策（ADR-002）
- 不當工單 owner
- 不改公司檔案
- 不審核；審核方由用戶決定（外面的智能體或自訂 bot）
- 不碰不可逆外部動作（ADR-003）
- 不自動化操作網頁繞過防爬蟲；用內建瀏覽器手動貼最穩

## 收工方式（固定流程）

### A. BD／PM 自動求助（ADR-009 v2）

1. BD／PM 遇到需要智庫的問題，把求助單寫入 `agents/delphi/.taskflow/inbox/`
2. `delphi-bridge.sh` 被 launchd 喚醒，adapter 順序：`web-gemini-web2api`（走本機 8083，**Gemini 網頁版**）→ `gemini-cli` → 9router 備援推測
3. 答案存入 `agents/delphi/.taskflow/outbox/<id>-answer.md`，並投遞回求助的 bot inbox
4. 求助的 bot 整理成給 Joe 的回覆，必須標明 adapter 來源與不確定性；**若來源不是 web-gemini-web2api，必須明說「這是備援推測，未經查證」**

### B. 治理層手動大調研

1. 治理層的智能體把耗資源任務拆成 3–4 個階段，每階段一個明確 prompt，要求固定格式與字數上限
2. 用 WorkBuddy 內建瀏覽器問 Delphi，用完 close
3. 收回的答案先刪掉搜尋來源標籤與介面雜訊
4. 交叉查證關鍵事實（WebSearch 或其他來源），標【已證實】／【二手】／【待查】
5. 消化成文檔放 `work/`，原始問答另存一份供稽核

交接格式見 `shared/delphi-handoff.md`。

## 交接模板

放在 `shared/delphi-handoff.md`（待建立）： prompt、原始回答、過濾後結論、查證結果，四段固定。

## 目前狀態

- 已驗證：結構化中文 prompt 會照格式回覆（見 `work/communication-system/Delphi-試跑.md`）
- 已跑過：Grok Bot 四階段調研（見 `work/grok-bot-research/`）
- 已驗證：web-gemini-web2api（本機 8083）雙帳號 roc002／roc003 逐請求輪替，health=ok，
  Cookie 由服務自行保活，端到端問到 Gemini 網頁版（2026-12-05）
- 已驗證：BD → Delphi 求助橋 v1 走備援可運作（`D-TEST-BRIDGE-001`）
- 限制：web2api 兩帳號都掛時降到 gemini-cli／9router 備援推測，答案要標「備援推測（未查證）」
- 限制：9router 直連 `/v1/models` 需帶 key；備援模型預設 `kr/claude-sonnet-4.5`
- 已移除：AgentLimb / CDP 9444 那條（2026-12-05，慢且不穩）；AgentLimb 保留給治理層用
- 隱私：Delphi 看不到 Joe 的帳號資訊（prompt 沒帶），這是刻意保留的邊界；帳號 `roc002.chen@gmail.com` 只記在 ADR，不進 prompt
