#!/usr/bin/env bash
set -euo pipefail

trim_spaces() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

load_env_file() {
  local env_file="$1"
  local line key value

  [[ -f "${env_file}" ]] || return 0

  # Parse dotenv-style KEY=VALUE lines as data (never source/execute file contents).
  while IFS= read -r line || [[ -n "${line}" ]]; do
    line="$(trim_spaces "${line}")"
    [[ -z "${line}" || "${line:0:1}" == "#" ]] && continue
    [[ "${line}" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] || continue

    key="${line%%=*}"
    value="${line#*=}"

    case "${key}" in
      OPENCLAW_SSH_HOST|OPENCLAW_SSH_PORT|OPENCLAW_TAILSCALE_DNS|OPENCLAW_SHOW_SECRETS|OPENCLAW_ALLOW_UNSAFE_REMOTE|OPENCLAW_BACKUP_LOCAL_DIR|OPENCLAW_BACKUP_AGE_IDENTITY)
        if [[ "${value}" =~ ^\".*\"$ ]]; then
          value="${value:1:${#value}-2}"
        elif [[ "${value}" =~ ^\'.*\'$ ]]; then
          value="${value:1:${#value}-2}"
        fi
        printf -v "${key}" "%s" "${value}"
        export "${key}"
        ;;
    esac
  done < "${env_file}"
}

if [[ -f .env ]]; then
  load_env_file .env
elif [[ -f "${HOME}/.openclaw/.env" ]]; then
  load_env_file "${HOME}/.openclaw/.env"
fi

HOST_ALIAS="${OPENCLAW_SSH_HOST:-openclaw-vps}"
SSH_PORT="${OPENCLAW_SSH_PORT:-}"
TAILSCALE_DNS="${OPENCLAW_TAILSCALE_DNS:-}"
SHOW_SECRETS="${OPENCLAW_SHOW_SECRETS:-0}"
ALLOW_UNSAFE_REMOTE="${OPENCLAW_ALLOW_UNSAFE_REMOTE:-0}"
BACKUP_LOCAL_DIR="${OPENCLAW_BACKUP_LOCAL_DIR:-${HOME}/Backups/openclaw-vps}"
BACKUP_AGE_IDENTITY="${OPENCLAW_BACKUP_AGE_IDENTITY:-}"

SSH_OPTS=(
  -o ConnectTimeout=10
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=3
)
if [[ -n "${SSH_PORT}" ]]; then
  SSH_OPTS+=(-p "${SSH_PORT}")
fi

validate_host_alias() {
  local host="$1"
  if [[ ! "${host}" =~ ^[A-Za-z0-9._@:-]+$ ]]; then
    echo "Invalid OPENCLAW_SSH_HOST: ${host}" >&2
    echo "Use an SSH config alias or user@host. Put ports in OPENCLAW_SSH_PORT." >&2
    exit 2
  fi
}

validate_port() {
  local value="$1"
  if [[ -n "${value}" && ! "${value}" =~ ^[0-9]+$ ]]; then
    echo "OPENCLAW_SSH_PORT must be numeric: ${value}" >&2
    exit 2
  fi
}

validate_flag01() {
  local value="$1"
  local name="$2"
  if [[ "${value}" != "0" && "${value}" != "1" ]]; then
    echo "${name} must be 0 or 1: ${value}" >&2
    exit 2
  fi
}

validate_agent_id() {
  local agent="$1"
  if [[ ! "${agent}" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "Invalid agent id: ${agent}" >&2
    echo "Allowed characters: letters, digits, dot, underscore, dash." >&2
    exit 2
  fi
}

validate_host_alias "${HOST_ALIAS}"
validate_port "${SSH_PORT}"
validate_flag01 "${SHOW_SECRETS}" "OPENCLAW_SHOW_SECRETS"
validate_flag01 "${ALLOW_UNSAFE_REMOTE}" "OPENCLAW_ALLOW_UNSAFE_REMOTE"

usage() {
  cat <<'EOF'
Usage:
  oc_vps.sh status
  oc_vps.sh health
  oc_vps.sh models-status [agent]
  oc_vps.sh gateway-status
  oc_vps.sh gateway-restart
  oc_vps.sh dashboard-url
  oc_vps.sh serve-status
  oc_vps.sh security-audit
  oc_vps.sh backup-status
  oc_vps.sh backup-run
  oc_vps.sh backup-list
  oc_vps.sh backup-pull-command
  oc_vps.sh backup-verify-local <encrypted-backup.age>
  oc_vps.sh backup-restore-dry-run <encrypted-backup.age>
  oc_vps.sh config-snapshot
  oc_vps.sh diag <ports|disk|tailscale|backup|gateway>
  oc_vps.sh run <remote-command>
  oc_vps.sh shell

Environment:
  OPENCLAW_SSH_HOST             SSH host alias or user@host (default: openclaw-vps)
  OPENCLAW_SSH_PORT             SSH port override (optional)
  OPENCLAW_TAILSCALE_DNS        Tailscale HTTPS URL for dashboard health checks (optional)
  OPENCLAW_SHOW_SECRETS         Print raw sensitive output (0|1, default: 0)
  OPENCLAW_ALLOW_UNSAFE_REMOTE  Allow run/shell escape hatches (0|1, default: 0)
  OPENCLAW_BACKUP_LOCAL_DIR     Local directory for pulled backups (default: ~/Backups/openclaw-vps)
  OPENCLAW_BACKUP_AGE_IDENTITY  Local age private identity for backup verification
EOF
}

redact_stream() {
  if [[ "${SHOW_SECRETS}" == "1" ]]; then
    cat
    return 0
  fi

  sed -E \
    -e 's#(token|password|secret|api[_-]?key|authorization|auth[_-]?profiles?|dashboard[^[:space:]]*)(=|:)[^[:space:]]+#\1\2[REDACTED]#Ig' \
    -e 's#(https?://[^[:space:]]*[?&](token|code|auth|key|secret)=)[^[:space:]]+#\1[REDACTED]#Ig' \
    -e 's#(Bearer )[A-Za-z0-9._~+/-]+=*#\1[REDACTED]#Ig' \
    -e 's#(OPENCLAW_[A-Z0-9_]*=)[^[:space:]]+#\1[REDACTED]#g'
}

remote_bash() {
  local cmd="$1"
  ssh "${SSH_OPTS[@]}" "${HOST_ALIAS}" "bash -lc $(printf '%q' "${cmd}")"
}

safe_remote_bash() {
  local cmd="$1"
  remote_bash "${cmd}" | redact_stream
}

require_unsafe_remote() {
  local command_name="$1"
  if [[ "${ALLOW_UNSAFE_REMOTE}" != "1" ]]; then
    cat >&2 <<EOF
${command_name} is disabled by default.
Set OPENCLAW_ALLOW_UNSAFE_REMOTE=1 only for an explicit, operator-approved session.
Prefer diag/status/backup commands for routine operations.
EOF
    exit 2
  fi
}

quote_remote() {
  printf '%q' "$1"
}

cmd_status() {
  safe_remote_bash "
set -euo pipefail
echo '== host =='
whoami
hostname
date -Is
echo
echo '== openclaw =='
~/.local/bin/openclaw --version || true
echo
echo '== gateway status =='
~/.local/bin/openclaw gateway status --plain || true
echo
echo '== models auth (atlas) =='
~/.local/bin/openclaw models status --agent atlas --plain || true
echo
echo '== tailscale =='
tailscale ip -4 || true
tailscale status --self || true
echo
echo '== backup =='
test -x /usr/local/bin/openclaw-vps-backup.sh && echo 'backup script: installed' || echo 'backup script: missing'
ls -1 /var/backups/openclaw/openclaw_*.tar.gz.age 2>/dev/null | tail -5 || true
"
}

cmd_health() {
  local dashboard_check="echo 'dashboard: OPENCLAW_TAILSCALE_DNS not configured'"
  if [[ -n "${TAILSCALE_DNS}" ]]; then
    dashboard_check="curl -fsSIL --max-time 10 $(quote_remote "${TAILSCALE_DNS}") >/dev/null && echo 'dashboard: reachable via OPENCLAW_TAILSCALE_DNS' || echo 'dashboard: not reachable via OPENCLAW_TAILSCALE_DNS'"
  fi
  safe_remote_bash "
set -euo pipefail
echo '== system health =='
echo '-- disk --'; df -h / | tail -1
echo '-- memory --'; free -h | head -2
echo '-- load --'; uptime
echo
echo '== service health =='
(systemctl is-active ssh || systemctl is-active sshd || true)
systemctl is-active fail2ban 2>/dev/null || true
systemctl is-active tailscaled 2>/dev/null || true
echo
echo '== gateway health =='
~/.local/bin/openclaw gateway status --plain || true
echo
echo '== dashboard health =='
${dashboard_check}
"
}

cmd_models_status() {
  local agent="${1:-atlas}"
  local q_agent
  validate_agent_id "${agent}"
  q_agent="$(quote_remote "${agent}")"
  safe_remote_bash "
set -euo pipefail
if command -v jq >/dev/null 2>&1; then
  ~/.local/bin/openclaw models status --agent ${q_agent} --json | jq .
else
  ~/.local/bin/openclaw models status --agent ${q_agent} --plain
fi
"
}

cmd_gateway_status() {
  safe_remote_bash "
set -euo pipefail
if command -v jq >/dev/null 2>&1; then
  ~/.local/bin/openclaw gateway status --json | jq .
else
  ~/.local/bin/openclaw gateway status --plain
fi
"
}

cmd_config_snapshot() {
  safe_remote_bash "
set -euo pipefail
mkdir -p ~/.openclaw/backups
SNAP=~/.openclaw/backups/openclaw-json-\$(date -u +%Y%m%d_%H%M%S).json
cp ~/.openclaw/openclaw.json \"\${SNAP}\"
chmod 600 \"\${SNAP}\"
echo \"config snapshot: \${SNAP}\"
"
}

cmd_gateway_restart() {
  safe_remote_bash "
set -euo pipefail
mkdir -p ~/.openclaw/backups
SNAP=~/.openclaw/backups/pre-gateway-restart-\$(date -u +%Y%m%d_%H%M%S).json
cp ~/.openclaw/openclaw.json \"\${SNAP}\"
chmod 600 \"\${SNAP}\"
echo \"snapshot: \${SNAP}\"
if ~/.local/bin/openclaw config validate >/dev/null 2>&1; then
  echo 'config validate: ok'
else
  echo 'config validate: unavailable or failed; continuing with gateway status precheck'
fi
~/.local/bin/openclaw gateway status --plain || true
~/.local/bin/openclaw gateway restart
for _ in 1 2 3 4 5; do
  if ~/.local/bin/openclaw gateway status --plain; then
    exit 0
  fi
  sleep 2
done
echo 'gateway did not report healthy after restart' >&2
exit 1
"
}

cmd_dashboard_url() {
  safe_remote_bash "~/.local/bin/openclaw dashboard --no-open"
}

cmd_serve_status() {
  local dashboard_check="echo 'OPENCLAW_TAILSCALE_DNS not configured'"
  if [[ -n "${TAILSCALE_DNS}" ]]; then
    dashboard_check="curl -fsSIL --max-time 10 $(quote_remote "${TAILSCALE_DNS}") >/dev/null && echo 'dashboard: reachable' || echo 'dashboard: not reachable'"
  fi
  safe_remote_bash "
set -euo pipefail
tailscale serve status
echo
echo '== dashboard health =='
${dashboard_check}
"
}

cmd_security_audit() {
  safe_remote_bash "
set -euo pipefail
~/.local/bin/openclaw security audit --deep || ~/.local/bin/openclaw security audit
"
}

cmd_backup_status() {
  safe_remote_bash "
set -euo pipefail
echo '== backup config =='
test -r /etc/openclaw-vps-bootstrap/backup.pub && echo 'age recipient: configured' || echo 'age recipient: missing'
test -x /usr/local/bin/openclaw-vps-backup.sh && echo 'backup script: installed' || echo 'backup script: missing'
test -f /etc/cron.d/openclaw-vps-backup && echo 'backup cron: installed' || echo 'backup cron: missing'
echo
echo '== backup artifacts =='
ls -lh /var/backups/openclaw/openclaw_*.tar.gz.age 2>/dev/null | tail -10 || echo 'no encrypted backups found'
echo
echo '== backup log =='
tail -20 /var/log/openclaw-vps-backup.log 2>/dev/null || echo 'no backup log found'
"
}

cmd_backup_run() {
  safe_remote_bash "
set -euo pipefail
if [[ ! -x /usr/local/bin/openclaw-vps-backup.sh ]]; then
  echo 'backup script missing; run bootstrap backup-setup first' >&2
  exit 2
fi
if sudo -n true >/dev/null 2>&1; then
  sudo /usr/local/bin/openclaw-vps-backup.sh
else
  /usr/local/bin/openclaw-vps-backup.sh
fi
"
}

cmd_backup_list() {
  safe_remote_bash "ls -lh /var/backups/openclaw/openclaw_*.tar.gz.age 2>/dev/null | tail -20 || echo 'no encrypted backups found'"
}

cmd_backup_pull_command() {
  mkdir -p "${BACKUP_LOCAL_DIR}"
  local port_arg=""
  if [[ -n "${SSH_PORT}" ]]; then
    port_arg="-p ${SSH_PORT}"
  fi
  cat <<EOF
rsync -avzP -e "ssh ${port_arg}" backup-pull@${HOST_ALIAS}:/var/backups/openclaw/ ${BACKUP_LOCAL_DIR}/
EOF
}

require_age_identity() {
  if [[ -z "${BACKUP_AGE_IDENTITY}" ]]; then
    echo "OPENCLAW_BACKUP_AGE_IDENTITY is required for local backup verification." >&2
    exit 2
  fi
  if [[ ! -r "${BACKUP_AGE_IDENTITY}" ]]; then
    echo "OPENCLAW_BACKUP_AGE_IDENTITY is not readable: ${BACKUP_AGE_IDENTITY}" >&2
    exit 2
  fi
}

cmd_backup_verify_local() {
  local backup_file="${1:-}"
  [[ -n "${backup_file}" ]] || { echo "backup-verify-local requires a backup file" >&2; exit 2; }
  [[ -r "${backup_file}" ]] || { echo "backup file is not readable: ${backup_file}" >&2; exit 2; }
  require_age_identity
  age -d -i "${BACKUP_AGE_IDENTITY}" "${backup_file}" | tar tzf -
}

cmd_backup_restore_dry_run() {
  local backup_file="${1:-}"
  [[ -n "${backup_file}" ]] || { echo "backup-restore-dry-run requires a backup file" >&2; exit 2; }
  [[ -r "${backup_file}" ]] || { echo "backup file is not readable: ${backup_file}" >&2; exit 2; }
  require_age_identity
  echo "Dry-run only: listing encrypted archive contents without extracting."
  age -d -i "${BACKUP_AGE_IDENTITY}" "${backup_file}" | tar tzf -
}

cmd_diag() {
  local name="${1:-}"
  case "${name}" in
    ports)
      safe_remote_bash "ss -tlnp"
      ;;
    disk)
      safe_remote_bash "df -h / /var/backups 2>/dev/null || df -h /"
      ;;
    tailscale)
      safe_remote_bash "tailscale status --self && tailscale serve status || true"
      ;;
    backup)
      cmd_backup_status
      ;;
    gateway)
      cmd_gateway_status
      ;;
    *)
      echo "diag requires one of: ports, disk, tailscale, backup, gateway" >&2
      exit 2
      ;;
  esac
}

cmd_run() {
  require_unsafe_remote "run"
  if [[ $# -eq 0 ]]; then
    echo "run requires a command" >&2
    usage
    exit 1
  fi
  local remote_cmd="$*"
  safe_remote_bash "${remote_cmd}"
}

cmd_shell() {
  require_unsafe_remote "shell"
  ssh "${SSH_OPTS[@]}" -tt "${HOST_ALIAS}"
}

if [[ $# -eq 0 ]]; then
  usage
  exit 1
fi

subcommand="$1"
shift || true

case "${subcommand}" in
  status) cmd_status ;;
  health) cmd_health ;;
  models-status) cmd_models_status "$@" ;;
  gateway-status) cmd_gateway_status ;;
  gateway-restart) cmd_gateway_restart ;;
  dashboard-url) cmd_dashboard_url ;;
  serve-status) cmd_serve_status ;;
  security-audit) cmd_security_audit ;;
  backup-status) cmd_backup_status ;;
  backup-run) cmd_backup_run ;;
  backup-list) cmd_backup_list ;;
  backup-pull-command) cmd_backup_pull_command ;;
  backup-verify-local) cmd_backup_verify_local "$@" ;;
  backup-restore-dry-run) cmd_backup_restore_dry_run "$@" ;;
  config-snapshot) cmd_config_snapshot ;;
  diag) cmd_diag "$@" ;;
  run) cmd_run "$@" ;;
  shell) cmd_shell ;;
  -h|--help|help) usage ;;
  *)
    echo "Unknown subcommand: ${subcommand}" >&2
    usage
    exit 1
    ;;
esac
