# LESSON: iHub 改了 src 沒有 build

**日期**：2026-05-11  
**問題**：Hubie 改 `src/main.js` 說「已部署」，但瀏覽器行為沒變  
**原因**：iHub 是 Vite 專案，瀏覽器跑 `dist/`，不是 `src/`。改 src 沒 build，dist 還是舊的

---

## 核心規則

**iHub 部署必須**：
```bash
ssh yd47 "cd /www/wwwroot/ihub.tg25.win && \
git pull && npm install && npm run build"
```

**驗證必須**：
```bash
ssh yd47 "ls -la /www/wwwroot/ihub.tg25.win/dist/assets/*.js"
```
時間戳必須是最新的，才算部署完成。

**HQ 驗收**：不接受口頭回報，必須附 `dist/` 時間戳。
