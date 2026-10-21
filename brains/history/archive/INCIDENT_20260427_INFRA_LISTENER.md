# 事件記錄：Infra listener.py 被 Member 直接修改

> **日期**: 2026-04-27  
> **嚴重程度**: High  
> **影響範圍**: 遊戲機數據流 + 紙鈔流（MQTT 監聽核心）

---

## 事件經過

### 問題發現
Infra 在部署時發現：
```bash
cd /home/ubuntu/tg25-infra
git pull  # ❌ 失敗：本地有未提交的修改
```

### 原因
**Member 昨天直接在 Infra 伺服器上修改了 `listener.py`**，沒有：
1. 提交到 git
2. 推送到遠端
3. 通知 Infra

### 緊急處理
```bash
git reset --hard  # ⚠️ 強制丟棄本地修改
git pull
sudo systemctl restart mqtt-listener
```

---

## 影響分析

### 直接影響
- **Infra 部署流程中斷**
- **Member 的修改被強制丟棄**（可能遺失功能）
- **MQTT 監聽服務需要重啟**（短暫中斷）

### 潛在風險
`listener.py` 是 MQTT 監聽核心，負責：
1. **遊戲機數據流**：採集卡 → MQTT → 後端
2. **紙鈔流**：兌幣卡 → MQTT → 後端

**如果被改壞**：
- 遊戲機信號收不到
- 紙鈔事件收不到
- 跨專案協作，超難 debug

---

## 根本問題

### 違反的原則
1. **跨專案修改未通知**
   - Member 不應該直接改 Infra 的代碼
   - 應該發 RFI 或任務給 Infra

2. **直接在伺服器上改代碼**
   - 沒有版本控制
   - 沒有測試
   - 沒有備份

3. **沒有提交就離開**
   - 修改後沒有 commit + push
   - 導致其他人 pull 失敗

---

## 改進措施

### 立即執行

#### 1. 檢查 Member 的修改內容
```bash
# 在 Infra 伺服器上
cd /home/ubuntu/tg25-infra
git reflog  # 查看被丟棄的修改
git diff HEAD@{1}  # 看具體改了什麼
```

**如果有重要功能，需要重新實作**

#### 2. 確認服務狀態
```bash
sudo systemctl status mqtt-listener
# 檢查遊戲機和紙鈔流是否正常
```

### 長期規範

#### 規則 1：跨專案修改流程
```
Member 需要改 Infra 代碼
  ↓
發 RFI 給 Infra
  ↓
Infra 評估並實作
  ↓
Infra 測試並部署
```

#### 規則 2：禁止直接在伺服器上改代碼
- 所有修改必須在本地開發
- 測試通過後 commit + push
- 透過 git pull 部署

#### 規則 3：緊急修改的例外流程
如果真的需要在伺服器上緊急修改：
```bash
# 1. 修改前先備份
cp listener.py listener.py.backup

# 2. 修改並測試

# 3. 立即提交
git add listener.py
git commit -m "緊急修改: [說明原因]"
git push origin main

# 4. 通知相關 agent
# 發訊息到 chat bridge 或 outbox
```

---

## 待辦事項

- [ ] 檢查 Member 昨天改了什麼（git reflog）
- [ ] 確認遊戲機數據流是否正常
- [ ] 確認紙鈔流是否正常
- [ ] 更新 `brains/knowledge/proper_agent_separation.md` 加入此案例
- [ ] 通知 Member 不要再直接改 Infra 代碼

---

## 教訓

**listener.py 是核心基礎設施**：
- 遊戲機數據流依賴它
- 紙鈔流依賴它
- 改壞了會影響所有專案
- 超難 debug

**跨專案協作必須透過正式流程**：
- RFI（需求確認）
- Task（任務派發）
- 不要直接改別人的代碼

---

*記錄者: HQ | 日期: 2026-04-27*
