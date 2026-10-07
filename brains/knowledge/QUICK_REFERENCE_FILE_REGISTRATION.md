# 文件註冊快速參考

> 一頁速查，快速了解文件註冊系統

---

## ✅ 正確流程（3 步驟）

```bash
# 1️⃣ 先註冊（編輯 DOCUMENT_INDEX.md）
vim brains/knowledge/DOCUMENT_INDEX.md
# 在對應章節添加：| `NEW_FILE.md` | 說明 |

# 2️⃣ 創建文件
vim brains/knowledge/01_agent_governance/NEW_FILE.md
# Kiro Hook 會確認已註冊 ✅

# 3️⃣ 提交（兩個文件一起提交）
git add brains/knowledge/DOCUMENT_INDEX.md
git add brains/knowledge/01_agent_governance/NEW_FILE.md
git commit -m "docs: add NEW_FILE"
# Git Hook 會檢查並允許提交 ✅
```

---

## ❌ 錯誤流程

```bash
# ❌ 直接創建文件（未先註冊）
touch brains/knowledge/NEW_FILE.md
git add brains/knowledge/NEW_FILE.md
git commit -m "add file"

# 結果：❌ 提交被阻止：發現流浪文件
```

---

## 🛡️ 三層保護

| 層級 | 觸發時機 | 行為 | 強度 |
|------|---------|------|------|
| **Kiro Hook** | 創建文件時 | 即時提醒 | 🟡 提醒 |
| **Git Hook** | git commit 時 | 阻止提交 | 🔴 強制 |
| **清理腳本** | 手動執行 | 移動/刪除 | 🟠 清理 |

---

## 🔧 常用指令

```bash
# 檢查流浪文件
./scripts/check_orphaned_files.sh

# 測試 Git Hook
touch brains/knowledge/test.md
git add brains/knowledge/test.md
git commit -m "test"  # 應該被阻止
rm brains/knowledge/test.md

# 緊急繞過（僅緊急情況！）
git commit --no-verify -m "emergency"
```

---

## 📝 例外文件（不需註冊）

- `DOCUMENT_INDEX.md`
- `README.md`
- `NEURAL_LINKS_PROGRESS.md`
- `FILE_REGISTRATION_SYSTEM.md`
- `Temps/` 目錄下的所有文件

---

## 🆘 故障排除

```bash
# Hook 沒執行？
chmod +x .git/hooks/pre-commit
chmod +x scripts/check_orphaned_files.sh

# 檢查 Hook 是否存在
ls -la .git/hooks/pre-commit
```

---

## 📚 詳細文件

完整說明請查看：`FILE_REGISTRATION_SYSTEM.md`

---

*快速參考 | 版本：1.0 | 2026-05-24*
