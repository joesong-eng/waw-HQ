# WaW 部署說明與護欄 Runbook（`waw deploy` / `dev_tools/waw_ops.sh`）

- 適用工具：`waw`（根目錄 symlink → `dev_tools/waw_ops.sh`）與 `./dev_tools/waw_ops.sh`。
- 宣告清單：`deploy_manifest.json`（各模組 `type`、`ssh_host`、`remote_path`、`deploy_commands`、`required_env_keys`、`service`、`health_check`）。
- 本文行號以 2026-12-25 部署護欄收尾版 `dev_tools/waw_ops.sh` 為準（實際引用請以當下 `grep -n` 複核）。

---

## 1. 遠端免密 sudo（passwordless `sudo -n`）前提【必要】

所有遠端部署與檢查皆透過 `ssh -o BatchMode=yes` **非互動**執行，無法在終端輸入密碼。

1. **前提要求**：目標 VPS 上執行部署的 SSH 帳號必須在 sudoers（例如 `/etc/sudoers.d/` 下的獨立設定檔）具備 **`NOPASSWD`** 設定，且允許執行 `stat`、`grep`、`install`、`cp`、`test`、站台擁有者 `php`（artisan）與 `systemctl restart/is-active`（依各模組部署指令而定）。
2. **統一 `sudo -n` 與明確失敗退出**：
   - preflight 產生的腳本內所有 `sudo` 呼叫一律加 `-n`（`waw_ops.sh:381-433`），絕不進入互動等密碼狀態。
   - preflight 第一步先執行 `sudo -n true` 驗證免密 sudo 可用（`waw_ops.sh:381-384`）：不可用時立即於 stderr 印出明確原因「遠端免密 sudo（sudo -n）不可用：部署帳號必須在目標主機 sudoers 設定 NOPASSWD…」，並以 **exit code 19** 非零退出；`cmd_deploy` 在 `waw_ops.sh:524-528` 擷取該非零 rc 中止部署，未執行任何 `git pull` / `migrate` / `artisan`。
   - 非 preflight 的非互動 sudo 同步加 `-n`：部署腳本 `test -r`、fallback `systemctl restart`、`cmd_remote` 的 `stat` 與 owner 前置檢查、`cmd_health` 的 `systemctl is-active`（`waw_ops.sh:543,561,566-567,614,619,703`），以及 `deploy_manifest.json` 內所有 `sudo -n systemctl restart`。

---

## 2. 部署四項護欄現況（逐項對應代碼位置）

### A. Deploy 前環境設定檔 `.env` 備份（已落地）
- 位置：`build_preflight_script`（`dev_tools/waw_ops.sh:419-437`），在任何 `git pull` / `artisan` 之前經 SSH 執行（`waw_ops.sh:516-528`）。
- 行為：以 `sudo -n install -d -m 0700` 建立 `/var/backups/waw-env/<mod>`（權限 0700），再以 `sudo -n cp -p` 將 `.env` 複製為 `.env.<YYYYMMDD_HHMMSS>_<pid>.bak`；保留原擁有者與權限、檔名衝突拒絕覆寫（exit 24）、備份失敗或副本驗證失敗即非零中止（exit 25/26）。
- 邊界：工具**不會主動改寫遠端 `.env` 內容、不會產生新金鑰、不會執行 `key:generate` 或刪除設定檔**。非 Laravel 且無必填 key 的模組若無 `.env`，僅略過 `.env` 備份並繼續（`waw_ops.sh:438-440`）。

### B. 必要設定名存在性檢查——只查名不印值（已落地）
- 位置：`waw_ops.sh:401-412`。
- 行為：Laravel 預設必查 `APP_KEY`，並合併 `deploy_manifest.json` 該模組的 `required_env_keys`（名稱僅允許 `[A-Za-z_][A-Za-z0-9_]*`，見 `get_required_env_keys` `waw_ops.sh:326-350`）。用 `sudo -n grep -qE` 檢查 key 是否存在且值非空，缺失時**只印缺失的 key 名稱清單**（絕不印值），以 **exit 21** 中止。
- 擁有者解析與可讀性：`stat -c %U` 取 `.env`（無 `.env` 時取部署目錄）擁有者，拒絕空值或 `root`（exit 27，`waw_ops.sh:391-399`），並以 `sudo -n -u <owner> test -r` 確認站台擁有者本人可讀 `.env`（失敗 exit 22，`waw_ops.sh:414-417`）。這直接防堵 2026-12-24 `ali` 事故根因（以 `ubuntu` 跑 artisan 讀不到 `0600 www:www` 的 `.env`，靜默寫出空 `APP_KEY` config cache）。

### C. `php artisan` 強制站台擁有者包裝（已落地並補強）
- 單一入口：`wrap_artisan_command`（`waw_ops.sh:305-323`）。無論原本寫法是裸 `php artisan`、`sudo -u www php artisan`、`sudo -n -u www php artisan`、絕對路徑 `/usr/bin/php artisan` 或版本化 `php8.3 artisan`，一律正規化為 `sudo -n -u <owner> <php_basename> artisan`；`owner` 非法字元直接 exit 2。
- 套用範圍（不分模組是否為 Laravel，全部會過）：
  1. manifest `deploy_commands` 每一行：`waw_ops.sh:546-553`（第 550 行呼叫 `wrap_artisan_command`）。
  2. `deploy_commands` 為空時的 fallback（Laravel 分支）：`waw_ops.sh:556-558`（第 557 行同樣呼叫 `wrap_artisan_command`）。
  3. `cmd_remote` 遠端手動指令：只要指令字串含 `artisan`（`waw_ops.sh:607-621`），即解析合法站台擁有者並經 `wrap_artisan_command` 包裝，前置 `sudo -n -u <owner> test -r <.env>`；解析不到合法擁有者即 exit 1 拒絕執行。
- `config:cache` 二次保險：只要部署指令含 `config:cache`，執行後立即以站台擁有者身分跑 `php -r` 檢查 `bootstrap/cache/config.php` 的 `app.key` 為非空字串（`waw_ops.sh:565-572`），空值即 exit 31 且不印任何值。

### D. 部署後真的打 HTTP 的 health check，失敗阻斷 `DEPLOY:SUCCESS`（已落地）
- HTTP 實打：`cmd_health` 由執行部署的本機以 `curl -sS -o /dev/null -w '%{http_code}' --max-time 15 <url>` 實際發 HTTP GET（`waw_ops.sh:678`），比對 `health_check.expected_status`（`waw_ops.sh:681-689`）；狀態碼不符即標記 `fail=1`，最終 `return 1`（`waw_ops.sh:712-713`）。`type` 為 `service` / `http_and_service` 時另檢查 `systemctl is-active`（`waw_ops.sh:694-709`）。
- 阻斷順序（HTTP health 失敗必在 `DEPLOY:SUCCESS` 之前 exit 非零）：
  1. 遠端部署指令失敗：`waw_ops.sh:575-579` 先 `exit 1`（寫 `DEPLOY:FAIL`，不寫 SUCCESS）。
  2. Health check 失敗：`waw_ops.sh:582-586` `if ! cmd_health "${mod}"; then … exit 1; fi`，印「部署後健康檢查未通過，本次部署判定失敗（不寫入 DEPLOY:SUCCESS）」並寫 `[DEPLOY:HEALTH_FAIL]` 日誌後 **`exit 1`**。
  3. `DEPLOY:SUCCESS` 只有在以上全部通過後才會執行：`waw_ops.sh:588` `log "[DEPLOY:SUCCESS] …"`。

---

## 3. 日常操作

```bash
# 預覽部署計畫與包裝後指令（不連線、不執行 preflight）
waw deploy owner --dry-run

# 正式標準部署（依 manifest：preflight → 遠端部署 → health check）
waw deploy owner
waw deploy alliance
waw deploy infra
```

### 部署被阻斷時的處置與還原
- Preflight exit 19：先修正目標機部署帳號的 `sudo -n`（NOPASSWD）設定，勿繞過護欄。
- Preflight exit 21 / 22：由該站台負責 Agent 在目標主機檢查 `.env` 缺漏的 key 名或權限擁有者（僅檢查名稱與權限，回報不貼值、未經核准不得產生新 key）。因 preflight 在任何 pull/migrate/artisan 前中止，站台檔案尚未被本次部署變更。
- Health check 失敗（`DEPLOY:HEALTH_FAIL`）：程式已部署但健康檢查未過，由 HQ 交回原負責艙修正後重新部署。如需回退設定，由具目標主機權限的管理者從 `/var/backups/waw-env/<mod>/` 選取部署前備份，核對擁有者與權限後還原 `.env` 並重建快取（全程不印值）。

---

## 4. 附錄：本機全隔離驗證腳本（不連生產、不碰網路/DB/MQTT/Redis）

以下腳本將 `waw_ops.sh` 複製到 `mktemp` 沙箱，並以 `PATH` 前置的 `ssh`、`curl`、`sudo` stub 攔截所有外部呼叫：preflight 在本地假 `.env` 上真實執行（`stat`/`grep`/`cp -p`），部署指令腳本只做 `bash -n` 與未包裝 artisan 靜態阻斷檢查，HTTP health 由 `curl` stub 注入狀態碼。可在具備 `bash` 執行權限的環境整段貼上執行：

```bash
bash <<'ISO_TEST'
set -uo pipefail
ROOT="$(pwd)"
TMP="$(mktemp -d /tmp/waw_ops_iso.XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/dev_tools" "$TMP/bin" "$TMP/backups" "$TMP/remote/owner" "$TMP/remote/pynode"
cp "$ROOT/dev_tools/waw_ops.sh" "$TMP/dev_tools/waw_ops.sh"

cat > "$TMP/deploy_manifest.json" <<EOF
{
  "agents": {
    "owner": {
      "name": "TestOwner", "module": "owner", "ssh_host": "fake-ssh", "port": 22,
      "remote_path": "$TMP/remote/owner", "git_branch": "main", "type": "laravel",
      "required_env_keys": ["APP_KEY"], "service": null,
      "deploy_commands": ["echo pull-simulated", "sudo -u www php artisan config:cache"],
      "health_check": {"type": "http", "url": "http://mock.local/health", "expected_status": [200, 302]}
    },
    "pynode": {
      "name": "TestPy", "module": "pynode", "ssh_host": "fake-ssh", "port": 22,
      "remote_path": "$TMP/remote/pynode", "git_branch": "main", "type": "python",
      "service": null,
      "deploy_commands": ["echo nonlaravel", "sudo -u www php artisan nonlaravel:cmd", "php8.2 artisan foo"],
      "health_check": {"type": "http", "url": "http://mock.local/health", "expected_status": [200]}
    }
  }
}
EOF

cat > "$TMP/bin/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s' "${MOCK_HTTP_CODE:-200}"
EOF

cat > "$TMP/bin/sudo" <<'EOF'
#!/usr/bin/env bash
while [[ "${1:-}" == -* ]]; do
  case "$1" in
    -n) shift ;;
    -u) shift 2 ;;
    *) shift ;;
  esac
done
if [[ "${1:-}" == "true" ]]; then
  [[ "${MOCK_SUDO_FAIL:-0}" == "1" ]] && exit 1
  exit 0
fi
args=()
for a in "$@"; do
  a="${a/#\/var\/backups\/waw-env/${MOCK_TMP}\/backups}"
  args+=("$a")
done
if [[ "${MOCK_OWNER_UNREADABLE:-0}" == "1" && "${args[0]:-}" == "test" ]]; then
  exit 1
fi
exec "${args[@]}"
EOF

cat > "$TMP/bin/ssh" <<'EOF'
#!/usr/bin/env bash
args=("$@")
last="${args[${#args[@]}-1]}"
if [[ "$last" == *"systemctl is-active"* ]]; then
  exit 0
fi
if [[ "$last" == *"sudo -n stat -c %U"* ]]; then
  echo "mockowner"
  exit 0
fi
if [[ "$last" == "bash -se" ]]; then
  script="$(cat)"
  if [[ "$script" == *"DEPLOY_OWNER="* ]]; then
    bash -c "$script"
    exit $?
  fi
  printf '%s\n' "$script" > "${MOCK_TMP}/last_deploy_script.sh"
  bash -n "${MOCK_TMP}/last_deploy_script.sh" || exit 91
  if grep -E '(^|[;&|][[:space:]]*)([^[:space:]]*/)?php([0-9.]+)?[[:space:]]+artisan' "${MOCK_TMP}/last_deploy_script.sh" >/dev/null; then
    echo "STUB-BLOCK: found unwrapped php artisan in deploy script" >&2
    exit 92
  fi
  echo "MOCK deploy script syntax & artisan-wrap OK"
  exit 0
fi
exit 0
EOF
chmod +x "$TMP/bin/"*

export PATH="$TMP/bin:$PATH" MOCK_TMP="$TMP"
echo "=== CASE 1: 正常路徑 + 備份 + config:cache 包裝 (MOCK_HTTP_CODE=200) ==="
echo 'APP_KEY=dummy_test_value_not_a_real_key' > "$TMP/remote/owner/.env"
MOCK_HTTP_CODE=200 bash "$TMP/dev_tools/waw_ops.sh" deploy owner; echo "rc=$?"
echo "--- 備份檔數量與權限（不印內容） ---"
ls -ld "$TMP/backups/owner" && ls "$TMP/backups/owner" | wc -l

echo "=== CASE 2: 必填 key APP_KEY 缺失注入 -> preflight exit 21 阻斷 ==="
echo 'APP_NAME=demo' > "$TMP/remote/owner/.env"
MOCK_HTTP_CODE=200 bash "$TMP/dev_tools/waw_ops.sh" deploy owner; echo "rc=$?"

echo "=== CASE 3: 遠端免密 sudo 不可用注入 -> preflight exit 19 阻斷 ==="
echo 'APP_KEY=dummy_test_value_not_a_real_key' > "$TMP/remote/owner/.env"
MOCK_SUDO_FAIL=1 bash "$TMP/dev_tools/waw_ops.sh" deploy owner; echo "rc=$?"

echo "=== CASE 4: HTTP health 回 500 注入 -> 在 DEPLOY:SUCCESS 前 exit 1 ==="
: > "$TMP/.taskflow/task_flow.log"
MOCK_HTTP_CODE=500 bash "$TMP/dev_tools/waw_ops.sh" deploy owner; echo "rc=$?"
echo "--- task_flow.log 內容（應只有 DEPLOY:HEALTH_FAIL，無 DEPLOY:SUCCESS） ---"
cat "$TMP/.taskflow/task_flow.log"
if grep -q 'DEPLOY:SUCCESS' "$TMP/.taskflow/task_flow.log"; then echo "ASSERT-FAIL: DEPLOY:SUCCESS found"; else echo "ASSERT-OK: no DEPLOY:SUCCESS"; fi

echo "=== CASE 5: 非 Laravel 模組含 php artisan 亦被 wrap_artisan_command 包裝 ==="
MOCK_HTTP_CODE=200 bash "$TMP/dev_tools/waw_ops.sh" deploy pynode; echo "rc=$?"
echo "--- 非 Laravel 部署腳本中的 artisan 行 ---"
grep -n 'artisan' "$TMP/last_deploy_script.sh"

echo "=== CASE 6: cmd_remote 包裝核查（artisan 正規化為 owner 身分） ==="
MOCK_HTTP_CODE=200 bash "$TMP/dev_tools/waw_ops.sh" remote owner "php artisan optimize:clear"; echo "rc=$?"
ISO_TEST
```
