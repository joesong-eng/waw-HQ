# Steering File 模板

> 用於在各專案的 `.kiro/steering/` 目錄下創建知識管理規範

---

## 📋 部署清單

將此 steering file 複製到以下專案：

- [ ] Alliance (`~/Documents/sysWawIot/Alliance/.kiro/steering/knowledge-management.md`)
- [ ] Member (`~/Documents/sysWawIot/Member/.kiro/steering/knowledge-management.md`)
- [ ] Owner (`~/Documents/sysWawIot/wawOwner/.kiro/steering/knowledge-management.md`)
- [ ] Infra (`~/Documents/sysWawIot/tg25-infra/.kiro/steering/knowledge-management.md`)
- [ ] iHub (`~/Documents/sysWawIot/iHub/.kiro/steering/knowledge-management.md`)
- [ ] Firmware (`~/Documents/sysWawIot/Firmware/.kiro/steering/knowledge-management.md`)

---

## 📄 模板內容

複製 `HQ/.kiro/steering/knowledge-management.md` 的內容到各專案。

**注意**：
- 文件開頭必須有 `inclusion: auto`（自動載入）
- 各專案可以根據需要微調內容
- 但核心規則應保持一致

---

## 🔄 同步更新

當 HQ 的 `knowledge-management.md` 更新時：

1. 評估是否需要同步到其他專案
2. 如果需要，透過 Chat Bridge 通知各 Agent
3. 各 Agent 更新自己專案的 steering file

---

## ✅ 驗證

部署後，驗證 steering file 是否生效：

```bash
# 在各專案目錄下
ls -la .kiro/steering/knowledge-management.md

# 檢查內容
head -10 .kiro/steering/knowledge-management.md
# 應該看到 "inclusion: auto"
```

---

## 📊 效果

部署後，每個 Agent 在執行時都會自動：
- ✅ 遵守文件創建規則
- ✅ 優先更新現有文件
- ✅ 臨時文件放在 Temps/
- ✅ 知識沉澱有組織
- ✅ 不製造流浪文件

**預防勝於治療！**

---

*維護者：HQ | 最後更新：2026-05-24*
