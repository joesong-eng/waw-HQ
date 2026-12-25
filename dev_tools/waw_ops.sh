#!/usr/bin/env bash
# ==============================================================================
# WaW 開發與運維智慧中樞 (WaW Ops v2.1)
# 整合宣告式部署、Taskflow 派工、Redis 通知與精準健康檢查
# ==============================================================================
set -eo pipefail

REAL_SCRIPT="$(readlink -f "$0" 2>/dev/null || realpath "$0" 2>/dev/null || echo "$0")"
DEV_TOOLS_DIR="$(cd -P "$(dirname "${REAL_SCRIPT}")" && pwd)"
ROOT_DIR="$(cd -P "${DEV_TOOLS_DIR}/.." && pwd)"
TASKFLOW_DIR="${ROOT_DIR}/.taskflow"
MANIFEST_FILE="${ROOT_DIR}/deploy_manifest.json"
LOG_FILE="${TASKFLOW_DIR}/task_flow.log"

mkdir -p "${TASKFLOW_DIR}"

log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
    echo "${msg}" >> "${LOG_FILE}"
}

# Agent 代稱標準化映射
agent_to_module() {
    local name="$(echo "$1" | tr '[:upper:]' '[:lower:]')"
    case "${name}" in
        sophie|owner) echo "owner";;
        mina|member) echo "member";;
        ina|infra) echo "infra";;
        allie|alliance) echo "alliance";;
        hubie|ihub) echo "ihub";;
        fio|kiosk|iotkiosk_v0) echo "fio";;
        coli|waws3|iotwaws3) echo "coli";;
        sing|signalhub|signal) echo "signalhub";;
        nova|novacore) echo "nova";;
        kiddy|kioskpay) echo "kiddy";;
        shannie) echo "shannie";;
        nana|vnana|mnana) echo "nana";;
        hq|vhq|mhq) echo "hq";;
        *) echo "${name}";;
    esac
}

# Module 到 Agent 顯示名稱映射
module_to_display_name() {
    case "$1" in
        owner) echo "Sophie";;
        member) echo "Mina";;
        infra) echo "Ina";;
        alliance) echo "Allie";;
        ihub) echo "Hubie";;
        fio) echo "Fio";;
        coli) echo "Coli";;
        signalhub) echo "Sing";;
        nova) echo "Nova";;
        kiddy) echo "Kiddy";;
        shannie) echo "Shannie";;
        nana) echo "Nana";;
        hq) echo "HQ";;
        *) echo "$1";;
    esac
}

# 讀取 manifest 中的 Agent 屬性
get_agent_manifest_field() {
    local mod="$1"
    local field="$2"
    python3 -c "
import json, sys
try:
    with open('${MANIFEST_FILE}', 'r') as f:
        data = json.load(f)
    agent = data.get('agents', {}).get('${mod}', {})
    val = agent.get('${field}', '')
    if isinstance(val, (list, dict)):
        print(json.dumps(val))
    elif val is None:
        print('')
    else:
        print(val)
except Exception:
    print('')
"
}

print_help() {
    cat << HELP
================================================================================
  WaW 開發與運維總控工具 (WaW Ops v2.1)
================================================================================
用法:
  ./dev_tools/waw_ops.sh <command> [arguments...]

核心指令:
  status                        檢視所有 Agent 信箱狀態 (Inbox/Outbox)
  task <agent> <id> "<desc>"    標準派發任務至指定 Agent 信箱 (觸發 Redis 通知)
  task <agent> <id> --file <f>  以既有 Markdown 檔案進行派工
  report <agent> [lines]        查看指定 Agent 最新回報內容 (預設 40 行)
  deploy <agent> [--dry-run]    依據 manifest 執行遠端精緻化標準部署（需遠端免密 sudo -n，見 docs/DEPLOY_RUNBOOK.md）
  remote <agent> "<cmd>"        在指定 Agent 的遠端目錄執行 SSH 指令
  health [agent]                執行宣告式健康檢查 (HTTP/Service)
  close <agent|hq> <key>        將指定 Agent 或 HQ 已結案工單歸檔
  test [agent]                  執行派工系統全流程一鍵自我診斷測試
  log [lines]                   檢視最近派工日誌 (預設 25 行)
================================================================================
HELP
}

cmd_status() {
    echo "================================================================================"
    echo " 📊 WaW 體系任務流與信箱即時狀態 (.taskflow)"
    echo "================================================================================"
    local hq_agents=("hq")
    local project_agents=("owner" "member" "infra" "alliance" "ihub" "signalhub" "fio" "coli" "nova" "kiddy")
    local support_agents=("nana" "shannie")
    
    printf "%-12s | %-12s | %-6s | %-6s | %s\n" "模組/代號" "Agent" "Inbox" "Outbox" "最新回報"
    echo "-------------+--------+--------+------------------------------------------------"
    
    echo " 🎖️ 指揮中樞 (Command Center)"
    for agent in "${hq_agents[@]}"; do
        local display_name=$(module_to_display_name "${agent}")
        local in_count=0
        local out_count=0
        if [ -d "${TASKFLOW_DIR}/${agent}/inbox" ]; then
            in_count=$(find "${TASKFLOW_DIR}/${agent}/inbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        if [ -d "${TASKFLOW_DIR}/${agent}/outbox" ]; then
            out_count=$(find "${TASKFLOW_DIR}/${agent}/outbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        local latest_str="-"
        if [ "${out_count}" -gt 0 ]; then
            local latest_out=$(ls -t "${TASKFLOW_DIR}/${agent}/outbox"/*.md 2>/dev/null | head -n 1)
            if [ -n "${latest_out}" ]; then
                latest_str="$(basename "${latest_out}")"
            fi
        fi
        printf "%-12s | %-12s | %-6s | %-6s | %s\n" "${agent}" "${display_name}" "${in_count}" "${out_count}" "${latest_str}"
    done

    echo ""
    echo " 📦 專案工程團隊 (Engineering Agents)"
    for agent in "${project_agents[@]}"; do
        local display_name=$(module_to_display_name "${agent}")
        local in_count=0
        local out_count=0
        if [ -d "${TASKFLOW_DIR}/${agent}/inbox" ]; then
            in_count=$(find "${TASKFLOW_DIR}/${agent}/inbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        if [ -d "${TASKFLOW_DIR}/${agent}/outbox" ]; then
            out_count=$(find "${TASKFLOW_DIR}/${agent}/outbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        
        local latest_str="-"
        if [ "${out_count}" -gt 0 ]; then
            local latest_out=$(ls -t "${TASKFLOW_DIR}/${agent}/outbox"/*.md 2>/dev/null | head -n 1)
            if [ -n "${latest_out}" ]; then
                latest_str="$(basename "${latest_out}")"
            fi
        fi
        printf "%-12s | %-12s | %-6s | %-6s | %s\n" "${agent}" "${display_name}" "${in_count}" "${out_count}" "${latest_str}"
    done
    
    echo ""
    echo " 🤝 平台運維與策略支援 (Platform & Strategy Support)"
    for agent in "${support_agents[@]}"; do
        local display_name=$(module_to_display_name "${agent}")
        local in_count=0
        local out_count=0
        if [ -d "${TASKFLOW_DIR}/${agent}/inbox" ]; then
            in_count=$(find "${TASKFLOW_DIR}/${agent}/inbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        if [ -d "${TASKFLOW_DIR}/${agent}/outbox" ]; then
            out_count=$(find "${TASKFLOW_DIR}/${agent}/outbox" -name "*.md" 2>/dev/null | wc -l | tr -d ' ')
        fi
        
        local latest_str="-"
        if [ "${out_count}" -gt 0 ]; then
            local latest_out=$(ls -t "${TASKFLOW_DIR}/${agent}/outbox"/*.md 2>/dev/null | head -n 1)
            if [ -n "${latest_out}" ]; then
                latest_str="$(basename "${latest_out}")"
            fi
        fi
        printf "%-12s | %-12s | %-6s | %-6s | %s\n" "${agent}" "${display_name}" "${in_count}" "${out_count}" "${latest_str}"
    done
    echo "================================================================================"
}

cmd_task() {
    local target="$1"
    local task_id="$2"
    local desc="$3"
    local priority="${4:-normal}"

    if [ -z "${target}" ] || [ -z "${task_id}" ] || [ -z "${desc}" ]; then
        echo "❌ 參數不足！"
        echo "  用法: ./dev_tools/waw_ops.sh task <agent> <task_id> \"<描述>\" [priority]"
        echo "  或:   ./dev_tools/waw_ops.sh task <agent> <task_id> --file <路徑> [priority]"
        exit 1
    fi

    local mod=$(agent_to_module "${target}")
    local inbox_dir="${TASKFLOW_DIR}/${mod}/inbox"
    mkdir -p "${inbox_dir}"

    local timestamp=$(date +%Y%m%d_%H%M%S)
    local task_file="${inbox_dir}/${timestamp}_${task_id}.md"

    if [ "${desc}" = "--file" ]; then
        local src_file="$4"
        priority="${5:-normal}"
        if [ ! -f "${src_file}" ]; then
            echo "❌ 找不到指定工單檔案: ${src_file}"
            exit 1
        fi
        cp "${src_file}" "${task_file}"
        log "[DISPATCH:FILE] ${target} (${mod}) -> ${task_file}"
    else
        cat > "${task_file}" <<MARKDOWN
# 任務：${task_id}

**派發時間**：$(date '+%Y-%m-%d %H:%M')  
**優先級**：${priority}  
**負責人**：${target} (${mod})

---

## 📋 任務內容

${desc}

---

## 📝 標準回報格式（嚴格遵守鐵證法則，缺原生輸出直接駁回）

\`\`\`markdown
# 任務回報：${task_id}

**完成時間**：$(date '+%Y-%m-%d %H:%M')  
**執行者**：${target}

## 1. 執行結果摘要
- 核心修改與處理概述

## 2. 驗收鐵證（必填！嚴禁口頭宣稱）
- **Git 變更**：\`git status -s\` 或 \`git diff --stat\` 輸出
- **執行/測試/日誌**：真實命令最後 5~10 行截斷輸出（如 syntax check, build, ping 或報錯原句）

## 3. 驗收確認
- [x] 鐵證日誌已附上（無輸出視為未完成）
- [x] 功能已驗證 / 若遇阻礙已如實貼上報錯原句

## 4. 結論
✅ 完成 / ❌ 遇到問題
\`\`\`

---
**派發者**：HQ (bessie202)
MARKDOWN
        log "[DISPATCH] ${target} (${mod}) -> ${task_file} (prio: ${priority})"
    fi

    echo "✅ [已派發工單] ${task_id} → ${mod}"
    echo "📄 工單路徑: ${task_file}"

    # 觸發 Redis 通知 (含容錯機制)
    if [ -f "${DEV_TOOLS_DIR}/taskflow_notify.sh" ]; then
        bash "${DEV_TOOLS_DIR}/taskflow_notify.sh" dispatch "${mod}" "${task_id}" || true
    fi

    echo "💡 提示：任務已入信箱並發出喚醒事件。依據 HQ 規範，請結束回合靜候 Agent 完成通知。"
}

cmd_report() {
    local target="$1"
    local lines="${2:-40}"
    if [ -z "${target}" ]; then
        echo "❌ 請指定 Agent，例如: ./dev_tools/waw_ops.sh report sophie"; exit 1
    fi
    local mod=$(agent_to_module "${target}")
    local outbox_dir="${TASKFLOW_DIR}/${mod}/outbox"

    local latest=$(ls -t "${outbox_dir}"/*.md 2>/dev/null | head -n 1 || true)
    if [ -z "${latest}" ] || [ ! -f "${latest}" ]; then
        echo "⚠️ Agent ${target} (${mod}) 尚無回報檔案。"
        exit 0
    fi

    echo "================================================================================"
    echo "📄 ${target} (${mod}) 最新回報: $(basename "${latest}")"
    echo "================================================================================"
    head -n "${lines}" "${latest}"
    local total_lines=$(wc -l < "${latest}")
    if [ "${total_lines}" -gt "${lines}" ]; then
        echo ""
        echo "--- [已截斷：顯示前 ${lines}/${total_lines} 行，完整閱讀請用 cat ${latest}] ---"
    fi
}

# 安全單引號包裝（用於組裝遠端 bash 腳本字面）
shq() {
    python3 -c 'import shlex, sys; print(shlex.quote(sys.argv[1]))' "$1"
}

# 將指令中的 php artisan（含裸指令、絕對路徑、帶 -n 或 -u 的 sudo 包裝）一律正規化為 sudo -n -u <owner> 執行
wrap_artisan_command() {
    local command="$1"
    local owner="$2"
    python3 - "${command}" "${owner}" <<'PY'
import os
import re
import sys

cmd, owner = sys.argv[1], sys.argv[2]
if not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", owner):
    sys.stderr.write("❌ wrap_artisan_command: 非法的擁有者帳號\n")
    sys.exit(2)
pattern = re.compile(
    r"(?:\bsudo(?:\s+(?:-n|-H|-E|-k|-i|-s|-u\s+\S+|--user(?:=\S+|\s+\S+)))+)?\s*"
    r"(?P<php>(?:/[^\s;&|]+/)?php(?:[0-9.]+)?)\s+artisan\b"
)
print(pattern.sub(lambda m: f"sudo -n -u {owner} {os.path.basename(m.group('php'))} artisan", cmd))
PY
}

# 從 manifest 取得合併後的必填環境設定名稱（laravel 預設含 APP_KEY，只處理名稱）
get_required_env_keys() {
    local mod="$1"
    local b_type="$2"
    local raw_keys
    raw_keys=$(get_agent_manifest_field "${mod}" "required_env_keys")
    python3 - "${b_type}" "${raw_keys}" <<'PY'
import json
import re
import sys

b_type, raw = sys.argv[1], sys.argv[2]
keys = ["APP_KEY"] if b_type == "laravel" else []
try:
    extra = json.loads(raw) if raw else []
except json.JSONDecodeError:
    extra = []
if isinstance(extra, list):
    keys.extend(k for k in extra if isinstance(k, str))
seen = []
for k in keys:
    if re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", k) and k not in seen:
        seen.append(k)
print(" ".join(seen))
PY
}

# 產生部署前遠端護欄腳本：擁有者解析 -> 必填 key 名存在性（不印值）-> 擁有者可讀性 -> 保留權限/擁有者備份
# stdout 最後一行輸出 DEPLOY_OWNER=<帳號>，其餘訊息走 stderr（不含任何設定值）
build_preflight_script() {
    local mod="$1"
    local b_type="$2"
    local remote_path="$3"
    local env_file="$4"
    local required_keys="$5"
    local q_remote q_env q_mod q_btype
    q_remote=$(shq "${remote_path}")
    q_env=$(shq "${env_file}")
    q_mod=$(shq "${mod}")
    q_btype=$(shq "${b_type}")

    local key_array="()"
    local k
    for k in ${required_keys}; do
        key_array="${key_array%)} $(shq "${k}") )"
    done

    cat <<EOF
set -u
ENV_FILE=${q_env}
REMOTE_DIR=${q_remote}
MOD=${q_mod}
B_TYPE=${q_btype}
REQ_KEYS=${key_array}

# 非互動 SSH 無法輸入密碼：preflight 所有 sudo 一律加 -n，並先統一確認免密 sudo 可用
if ! sudo -n true 2>/dev/null; then
    echo "❌ [Preflight] 遠端免密 sudo（sudo -n）不可用：部署帳號必須在目標主機 sudoers 設定 NOPASSWD，非互動部署無法輸入密碼，拒絕繼續" >&2
    exit 19
fi

if ! sudo -n test -f "\${ENV_FILE}"; then
    if [ "\${B_TYPE}" = "laravel" ] || [ "\${#REQ_KEYS[@]}" -gt 0 ]; then
        echo "❌ [Preflight] 找不到必要環境設定檔: \${ENV_FILE}" >&2
        exit 20
    fi
    OWNER="\$(sudo -n stat -c %U "\${REMOTE_DIR}" 2>/dev/null || true)"
else
    OWNER="\$(sudo -n stat -c %U "\${ENV_FILE}" 2>/dev/null || true)"
fi

if [ -z "\${OWNER}" ] || [ "\${OWNER}" = "root" ] || ! [[ "\${OWNER}" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*\$ ]]; then
    echo "❌ [Preflight] 無法解析合法的站台擁有者（非空且非 root）" >&2
    exit 27
fi

if sudo -n test -f "\${ENV_FILE}"; then
    MISSING=""
    for KEY_NAME in "\${REQ_KEYS[@]}"; do
        if ! sudo -n grep -qE "^[[:space:]]*\${KEY_NAME}=[[:space:]]*[^[:space:]'\\"]" "\${ENV_FILE}" \\
            && ! sudo -n grep -qE "^[[:space:]]*\${KEY_NAME}=[[:space:]]*(\\"[^\\"]+\\"|'[^']+')" "\${ENV_FILE}"; then
            MISSING="\${MISSING} \${KEY_NAME}"
        fi
    done
    if [ -n "\${MISSING}" ]; then
        echo "❌ [Preflight] 環境設定缺少必填項目或值為空（僅列名稱，不顯示值）:\${MISSING}" >&2
        exit 21
    fi

    if ! sudo -n -u "\${OWNER}" test -r "\${ENV_FILE}"; then
        echo "❌ [Preflight] 站台擁有者 \${OWNER} 無法讀取環境設定檔（拒絕繼續部署）" >&2
        exit 22
    fi

    BACKUP_DIR="/var/backups/waw-env/\${MOD}"
    if ! sudo -n install -d -m 0700 "\${BACKUP_DIR}"; then
        echo "❌ [Preflight] 無法建立受限備份目錄 \${BACKUP_DIR}" >&2
        exit 23
    fi
    BACKUP_FILE="\${BACKUP_DIR}/.env.\$(date +%Y%m%d_%H%M%S)_\$\$.bak"
    if sudo -n test -e "\${BACKUP_FILE}"; then
        echo "❌ [Preflight] 備份檔名衝突，拒絕覆寫既有備份" >&2
        exit 24
    fi
    if ! sudo -n cp -p "\${ENV_FILE}" "\${BACKUP_FILE}"; then
        echo "❌ [Preflight] 環境設定檔備份失敗，中止部署" >&2
        exit 25
    fi
    if ! sudo -n test -f "\${BACKUP_FILE}"; then
        echo "❌ [Preflight] 備份副本驗證失敗，中止部署" >&2
        exit 26
    fi
    echo "✅ [Preflight] 環境設定檔已備份至受限目錄（保留原擁有者與權限，未輸出內容）" >&2
else
    echo "ℹ️ [Preflight] 非 Laravel 且無必填 key，略過環境設定檔備份" >&2
fi

echo "DEPLOY_OWNER=\${OWNER}"
EOF
}

cmd_deploy() {
    local target="$1"
    local flag="$2"
    if [ -z "${target}" ]; then
        echo "❌ 請指定 Agent，例如: ./dev_tools/waw_ops.sh deploy sophie [--dry-run]"; exit 1
    fi
    local mod=$(agent_to_module "${target}")

    local ssh_host=$(get_agent_manifest_field "${mod}" "ssh_host")
    local remote_path=$(get_agent_manifest_field "${mod}" "remote_path")
    local b_type=$(get_agent_manifest_field "${mod}" "type")
    local service=$(get_agent_manifest_field "${mod}" "service")
    local deploy_commands=$(get_agent_manifest_field "${mod}" "deploy_commands")
    local env_file="${remote_path}/.env"
    local required_keys
    required_keys=$(get_required_env_keys "${mod}" "${b_type}")

    if [ -z "${ssh_host}" ]; then
        if [ "${b_type}" = "firmware" ]; then
            echo "ℹ️ Agent ${target} (${mod}) 為硬體/韌體專案，不適用 VPS SSH 自動化部署。"
            exit 0
        fi
        echo "❌ 在 deploy_manifest.json 中找不到 ${mod} 的 ssh_host 設定。"; exit 1
    fi

    # 先以原始指令檢查是否含 config:cache（包裝前後皆可辨識）
    local raw_list
    raw_list=$(python3 - "${deploy_commands}" <<'PY'
import json, sys
try:
    cmds = json.loads(sys.argv[1])
except (IndexError, json.JSONDecodeError):
    cmds = []
for c in cmds if isinstance(cmds, list) else []:
    if isinstance(c, str) and c:
        print(c)
PY
)

    local preflight_script
    preflight_script=$(build_preflight_script "${mod}" "${b_type}" "${remote_path}" "${env_file}" "${required_keys}")

    echo "🚀 [WaW Precision Deploy] 開始部署: ${target} (${mod})"
    echo "   目標主機: ${ssh_host}"
    echo "   遠端路徑: ${remote_path}"
    echo "   專案架構: ${b_type}"
    [ -n "${service}" ] && echo "   守護服務: ${service}"
    echo "   環境設定檔: ${env_file}（必填名稱檢查: ${required_keys:-無}）"

    if [ "${flag}" = "--dry-run" ]; then
        echo "   [計畫 1/3] Preflight：解析擁有者(stat)、必填 key 名檢查(grep -q)、擁有者可讀性、sudo cp -p 至 /var/backups/waw-env/${mod}/"
        local preview_cmd
        while IFS= read -r preview_cmd; do
            [ -z "${preview_cmd}" ] && continue
            echo "   [計畫 2/3] 部署指令預覽: $(wrap_artisan_command "${preview_cmd}" "resolved_owner")"
        done <<< "${raw_list}"
        if [ -z "${raw_list}" ]; then
            echo "   [計畫 2/3] 部署指令預覽(fallback): git pull --ff-only origin main"
            if [ "${b_type}" = "laravel" ]; then
                echo "   [計畫 2/3] 部署指令預覽(fallback): $(wrap_artisan_command "php artisan config:cache" "resolved_owner")"
            fi
            if [ -n "${service}" ] && [ "${service}" != "none" ]; then
                echo "   [計畫 2/3] 部署指令預覽(fallback): sudo -n systemctl restart ${service}"
            fi
        fi
        echo "   [計畫 3/3] 部署後 Health Check：本機 curl HTTP GET（依 manifest expected_status）+ 必要時 systemctl is-active，任一失敗即非 0"
        echo "🔍 [--dry-run 模式] 僅預檢指令，未連線執行。"
        exit 0
    fi

    # A/B/D：在任何 pull/migrate/artisan 之前執行遠端備份與設定名檢查
    echo "🛡️ [Preflight] 執行遠端環境設定備份與必要設定名檢查..."
    local preflight_out preflight_rc
    set +e
    preflight_out=$(ssh -o BatchMode=yes -o ConnectTimeout=10 "${ssh_host}" 'bash -se' <<< "${preflight_script}" 2>&1)
    preflight_rc=$?
    set -e
    [ -n "${preflight_out}" ] && echo "${preflight_out}"
    if [ "${preflight_rc}" -ne 0 ]; then
        echo "❌ Preflight 護欄阻斷部署（exit ${preflight_rc}），未執行任何 pull/migrate/artisan。"
        log "[DEPLOY:ABORT] ${target} (${mod}) preflight rc=${preflight_rc}"
        exit "${preflight_rc}"
    fi

    local owner_user
    owner_user=$(printf '%s\n' "${preflight_out}" | grep '^DEPLOY_OWNER=' | tail -n 1 | cut -d= -f2-)
    if [ -z "${owner_user}" ] || [ "${owner_user}" = "root" ] || ! [[ "${owner_user}" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]; then
        echo "❌ 無法確認站台擁有者帳號，拒絕執行部署。"
        exit 1
    fi

    # D：組裝部署腳本，所有 php artisan 強制 sudo -n -u <owner>，且執行前驗證可讀 .env
    local q_env q_remote
    q_env=$(shq "${env_file}")
    q_remote=$(shq "${remote_path}")
    local deploy_script
    deploy_script="set -e"$'\n'"cd ${q_remote}"$'\n'
    deploy_script+="sudo -n -u ${owner_user} test -r ${q_env}"$'\n'
    local has_config_cache=0
    local cmd_line
    if [ -n "${raw_list}" ]; then
        while IFS= read -r cmd_line; do
            [ -z "${cmd_line}" ] && continue
            local wrapped
            wrapped=$(wrap_artisan_command "${cmd_line}" "${owner_user}")
            case "${cmd_line}" in *config:cache*) has_config_cache=1 ;; esac
            deploy_script+="${wrapped}"$'\n'
        done <<< "${raw_list}"
    else
        deploy_script+="git pull --ff-only origin main"$'\n'
        if [ "${b_type}" = "laravel" ]; then
            deploy_script+="$(wrap_artisan_command "php artisan config:cache" "${owner_user}")"$'\n'
            has_config_cache=1
        fi
        if [ -n "${service}" ] && [ "${service}" != "none" ]; then
            deploy_script+="sudo -n systemctl restart ${service}"$'\n'
        fi
    fi

    if [ "${has_config_cache}" = "1" ]; then
        deploy_script+="sudo -n -u ${owner_user} test -r ${q_env}"$'\n'
        deploy_script+="if ! (cd ${q_remote} && sudo -n -u ${owner_user} php -r '\$c = include \"bootstrap/cache/config.php\"; exit (isset(\$c[\"app\"][\"key\"]) && is_string(\$c[\"app\"][\"key\"]) && \$c[\"app\"][\"key\"] !== \"\") ? 0 : 1;'); then"$'\n'
        deploy_script+="  echo '❌ config:cache 後 cached app.key 為空或不存在，部署失敗（未輸出任何值）' >&2"$'\n'
        deploy_script+="  exit 31"$'\n'
        deploy_script+="fi"$'\n'
        deploy_script+="echo '✅ config:cache 後 cached app.key 非空驗證通過（未輸出值）'"$'\n'
    fi

    echo "📡 連線執行部署指令（站台擁有者: ${owner_user}）..."
    if ! ssh -o BatchMode=yes -o ConnectTimeout=10 "${ssh_host}" 'bash -se' <<< "${deploy_script}"; then
        echo "❌ 遠端部署指令執行失敗，部署中止（不寫入 DEPLOY:SUCCESS）。"
        log "[DEPLOY:FAIL] ${target} (${mod}) remote command failed"
        exit 1
    fi

    # C：必須健康檢查通過後才允許宣告部署成功
    if ! cmd_health "${mod}"; then
        echo "❌ 部署後健康檢查未通過，本次部署判定失敗（不寫入 DEPLOY:SUCCESS）。"
        log "[DEPLOY:HEALTH_FAIL] ${target} (${mod}) on ${ssh_host}:${remote_path}"
        exit 1
    fi

    log "[DEPLOY:SUCCESS] ${target} (${mod}) on ${ssh_host}:${remote_path}"
    echo "✅ ${target} (${mod}) 部署完成！"
}

cmd_remote() {
    local target="$1"
    local command="$2"
    if [ -z "${target}" ] || [ -z "${command}" ]; then
        echo "❌ 參數不足！用法: ./dev_tools/waw_ops.sh remote <agent> \"<指令>\""; exit 1
    fi
    local mod=$(agent_to_module "${target}")
    local ssh_host=$(get_agent_manifest_field "${mod}" "ssh_host")
    local remote_path=$(get_agent_manifest_field "${mod}" "remote_path")

    if [ -z "${ssh_host}" ]; then
        echo "❌ Agent ${target} (${mod}) 無遠端伺服器配置。"; exit 1
    fi

    # 若透過 remote 執行 php artisan（不分 Laravel / 非 Laravel 模組），同樣強制解析站台擁有者並經 wrap_artisan_command 包裝
    case "${command}" in
        *artisan*)
            local b_type env_file owner_user q_remote_env q_remote_dir
            b_type=$(get_agent_manifest_field "${mod}" "type")
            env_file="${remote_path}/.env"
            q_remote_env=$(shq "${env_file}")
            q_remote_dir=$(shq "${remote_path}")
            owner_user=$(ssh -o BatchMode=yes "${ssh_host}" "sudo -n stat -c %U ${q_remote_env} 2>/dev/null || sudo -n stat -c %U ${q_remote_dir}" 2>/dev/null | tr -d '[:space:]')
            if [ -z "${owner_user}" ] || [ "${owner_user}" = "root" ] || ! [[ "${owner_user}" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]]; then
                echo "❌ 無法解析合法站台擁有者（或遠端免密 sudo 不可用），拒絕執行 artisan 指令。"; exit 1
            fi
            command=$(wrap_artisan_command "${command}" "${owner_user}") || exit 1
            command="sudo -n -u ${owner_user} test -r ${q_remote_env} && ${command}"
            ;;
    esac

    echo "📡 [SSH ${ssh_host}] (${remote_path}) 執行: ${command}"
    ssh -o BatchMode=yes "${ssh_host}" "cd ${remote_path} && ${command}"
}

cmd_health() {
    local target="$1"
    if [ -z "${target}" ]; then
        echo "🩺 [健康檢查] 請指定 Agent，例如: ./dev_tools/waw_ops.sh health mina"
        return 1
    fi
    local mod=$(agent_to_module "${target}")
    local ssh_host=$(get_agent_manifest_field "${mod}" "ssh_host")
    local service=$(get_agent_manifest_field "${mod}" "service")
    local hc_json
    hc_json=$(get_agent_manifest_field "${mod}" "health_check")

    local hc_info
    hc_info=$(python3 - "${hc_json}" <<'PY'
import json, sys
try:
    hc = json.loads(sys.argv[1]) if sys.argv[1] else {}
except json.JSONDecodeError:
    hc = {}
if not isinstance(hc, dict):
    hc = {}
hc_type = hc.get("type") or ""
url = hc.get("url") or ""
svc = hc.get("service") or ""
exp = hc.get("expected_status", 200)
if isinstance(exp, list):
    exp_str = " ".join(str(x) for x in exp)
else:
    exp_str = str(exp)
print(hc_type)
print(url)
print(svc)
print(exp_str)
PY
)
    local hc_type hc_url hc_service exp_status
    hc_type=$(sed -n '1p' <<< "${hc_info}")
    hc_url=$(sed -n '2p' <<< "${hc_info}")
    hc_service=$(sed -n '3p' <<< "${hc_info}")
    exp_status=$(sed -n '4p' <<< "${hc_info}")

    local fail=0
    echo "🩺 [健康檢查] 檢查 Agent: ${target} (${mod})"

    # 實際發 HTTP GET：由執行 waw_ops.sh 的本機以 curl 直連 health_check.url（不跟隨轉址）
    if [ "${hc_type}" = "http" ] || [ "${hc_type}" = "http_and_service" ]; then
        if [ -z "${hc_url}" ]; then
            echo "🔴 HTTP health check 失敗：manifest 未設定 health_check.url"
            fail=1
        else
            local http_code
            http_code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 15 "${hc_url}" 2>/dev/null || true)
            [ -z "${http_code}" ] && http_code="000"
            local ok=0 es
            for es in ${exp_status}; do
                [ "${http_code}" = "${es}" ] && ok=1
            done
            if [ "${ok}" -ne 1 ]; then
                echo "🔴 HTTP health check 失敗：GET ${hc_url} 實得狀態碼=${http_code}，預期=${exp_status}（不符即阻斷）"
                fail=1
            else
                echo "🟢 HTTP GET ${hc_url} -> ${http_code}（符合預期 ${exp_status}）"
            fi
        fi
    fi

    local svc_to_check="${hc_service:-${service}}"
    if [ "${hc_type}" = "service" ] || [ "${hc_type}" = "http_and_service" ] || { [ -z "${hc_type}" ] && [ -n "${service}" ] && [ "${service}" != "none" ]; }; then
        if [ -z "${svc_to_check}" ] || [ "${svc_to_check}" = "none" ] || [ -z "${ssh_host}" ]; then
            echo "🔴 Service health check 失敗：缺少有效 service 或 ssh_host"
            fail=1
        elif ! [[ "${svc_to_check}" =~ ^[a-zA-Z0-9@_.:-]+$ ]]; then
            echo "🔴 Service health check 失敗：service 名稱不合法"
            fail=1
        else
            printf "  - 守護服務 [%s]: " "${svc_to_check}"
            if ssh -o BatchMode=yes -o ConnectTimeout=5 "${ssh_host}" "sudo -n systemctl is-active ${svc_to_check}" >/dev/null 2>&1; then
                echo "🟢 Active (運行中)"
            else
                echo "🔴 Inactive 或無法探測（服務檢查失敗，回傳非 0）"
                fail=1
            fi
        fi
    fi

    if [ "${fail}" -ne 0 ]; then
        return 1
    fi
    return 0
}

cmd_test() {
    local target="${1:-owner}"
    local mod=$(agent_to_module "${target}")
    local test_id="TASK_SELF_TEST_$(date +%Y%m%d_%H%M%S)"
    echo "🧪 [開始派工系統自我診斷測試] Target: ${target} (${mod})"
    echo "--------------------------------------------------------------------------------"
    
    echo "1️⃣ [測試派工] 發布任務: ${test_id}"
    cmd_task "${mod}" "${test_id}" "派工自我診斷測試任務" "normal" >/dev/null
    local inbox_file=$(ls -t "${TASKFLOW_DIR}/${mod}/inbox/"*"${test_id}"* 2>/dev/null | head -n 1)
    if [ -n "${inbox_file}" ] && [ -f "${inbox_file}" ]; then
        echo "   ✅ 成功生成工單: $(basename "${inbox_file}")"
    else
        echo "   ❌ 工單寫入失敗！"; exit 1
    fi

    echo "2️⃣ [測試回報] 模擬 ${target} 完工交卷"
    local tmp_report="/tmp/${test_id}_REPORT.md"
    cat << REPORT > "${tmp_report}"
# 任務回報：${test_id}
**完成時間**：$(date '+%Y-%m-%d %H:%M')
**執行者**：${target}
## 執行結果
- 自我診斷測試完成
## 結論
✅ 完成
REPORT
    "${DEV_TOOLS_DIR}/agent_report_to_hq_v2.sh" "${mod}" "${tmp_report}" >/dev/null
    rm -f "${tmp_report}"
    local outbox_file=$(ls -t "${TASKFLOW_DIR}/${mod}/outbox/"*"${test_id}"* 2>/dev/null | head -n 1)
    if [ -n "${outbox_file}" ] && [ -f "${outbox_file}" ]; then
        echo "   ✅ 成功送達回報: $(basename "${outbox_file}")"
    else
        echo "   ❌ 回報送達失敗！"; exit 1
    fi

    echo "3️⃣ [測試審核] 讀取回報內容"
    local report_header=$(head -n 1 "${outbox_file}")
    echo "   ✅ 成功讀取回報標題: ${report_header}"

    echo "4️⃣ [測試歸檔] 執行結案歸檔"
    cmd_close "${mod}" "${test_id}" >/dev/null
    if [ ! -f "${inbox_file}" ] && [ ! -f "${outbox_file}" ]; then
        echo "   ✅ 信箱已清空乾淨，工單與回報成功歸檔"
    else
        echo "   ❌ 歸檔後殘留檔案！"; exit 1
    fi

    echo "--------------------------------------------------------------------------------"
    echo "🎉 [診斷結果] 派工系統全生命週期測試 100% 通過！"
}

cmd_close() {
    local target="$1"
    local pattern="$2"
    if [ -z "${target}" ] || [ -z "${pattern}" ]; then
        echo "❌ 參數不足！用法: ./dev_tools/waw_ops.sh close <agent|hq> <關鍵字/ID>"; exit 1
    fi

    local mod
    if [ "${target}" = "hq" ]; then
        mod="hq"
    else
        mod=$(agent_to_module "${target}")
    fi

    local ym=$(date +%Y%m)
    local archive_dir="${TASKFLOW_DIR}/archive/${mod}/${ym}"
    mkdir -p "${archive_dir}"

    local matched=()
    for dir in "${TASKFLOW_DIR}/${mod}/inbox" "${TASKFLOW_DIR}/${mod}/outbox"; do
        if [ -d "${dir}" ]; then
            while IFS= read -r file; do
                [ -n "${file}" ] && [ -f "${file}" ] && matched+=("${file}")
            done < <(find "${dir}" -type f -name "*${pattern}*.md" 2>/dev/null)
        fi
    done

    if [ ${#matched[@]} -eq 0 ]; then
        echo "⚠️ 找不到包含 '${pattern}' 的工單檔案。"
        exit 1
    fi

    echo "📦 找到 ${#matched[@]} 個檔案，正在歸檔至 ${archive_dir}/"
    for src in "${matched[@]}"; do
        local fname=$(basename "${src}")
        mv "${src}" "${archive_dir}/${fname}"
        echo "  ✅ 歸檔: ${fname}"
        log "[CLOSED] ${mod} -> ${archive_dir}/${fname}"
    done
    echo "🎉 結案歸檔完成！"
}

case "$1" in
    status) cmd_status ;;
    task) shift; cmd_task "$@" ;;
    report) cmd_report "$2" "$3" ;;
    deploy) cmd_deploy "$2" "$3" ;;
    remote) cmd_remote "$2" "$3" ;;
    health) cmd_health "$2" ;;
    close) cmd_close "$2" "$3" ;;
    test) cmd_test "$2" ;;
    log) tail -n "${2:-25}" "${LOG_FILE}" ;;
    *) print_help ;;
esac
