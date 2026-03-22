#!/usr/bin/env bash
set -euo pipefail

load_env_file() {
  local env_file="$1"
  local line key value

  [[ -f "${env_file}" ]] || return 0

  # Parse dotenv-style KEY=VALUE lines as data (never source/execute file contents).
  while IFS= read -r line || [[ -n "${line}" ]]; do
    # Trim leading/trailing whitespace.
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "${line}" || "${line:0:1}" == "#" ]] && continue
    [[ "${line}" =~ ^[A-Za-z_][A-Za-z0-9_]*= ]] || continue

    key="${line%%=*}"
    value="${line#*=}"

    # Read only variables used by this script.
    case "${key}" in
      OPENCLAW_SSH_HOST|OPENCLAW_TAILSCALE_DNS)
        # Strip matching single/double wrapper quotes, if present.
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

# Load .env if present (project-local or home directory).
if [[ -f .env ]]; then
  load_env_file .env
elif [[ -f "${HOME}/.openclaw/.env" ]]; then
  load_env_file "${HOME}/.openclaw/.env"
fi

HOST_ALIAS="${OPENCLAW_SSH_HOST:-openclaw-vps}"
SSH_OPTS=(
  -o ConnectTimeout=10
  -o ServerAliveInterval=30
  -o ServerAliveCountMax=3
)

validate_host_alias() {
  local host="$1"
  if [[ ! "${host}" =~ ^[A-Za-z0-9._@:-]+$ ]]; then
    echo "Invalid OPENCLAW_SSH_HOST: ${host}" >&2
    echo "Allowed characters: letters, digits, dot, underscore, dash, colon, @." >&2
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

usage() {
  cat <<'EOF'
Usage:
  oc_vps.sh status
  oc_vps.sh models-status [agent]
  oc_vps.sh gateway-status
  oc_vps.sh gateway-restart
  oc_vps.sh dashboard-url
  oc_vps.sh serve-status
  oc_vps.sh run <remote-command>
  oc_vps.sh shell

Environment:
  OPENCLAW_SSH_HOST       SSH host alias or user@host (default: openclaw-vps)
  OPENCLAW_TAILSCALE_DNS  Tailscale HTTPS URL for dashboard (optional)
EOF
}

remote_bash() {
  local cmd="$1"
  ssh "${SSH_OPTS[@]}" "${HOST_ALIAS}" "bash -lc $(printf '%q' "${cmd}")"
}

cmd_status() {
  remote_bash "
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
"
}

cmd_models_status() {
  local agent="${1:-atlas}"
  local q_agent
  validate_agent_id "${agent}"
  q_agent="$(printf '%q' "${agent}")"
  remote_bash "~/.local/bin/openclaw models status --agent ${q_agent} --json | jq . || ~/.local/bin/openclaw models status --agent ${q_agent} --plain"
}

cmd_gateway_status() {
  remote_bash "~/.local/bin/openclaw gateway status --json | jq . || ~/.local/bin/openclaw gateway status --plain"
}

cmd_gateway_restart() {
  remote_bash "~/.local/bin/openclaw gateway restart && ~/.local/bin/openclaw gateway status --plain"
}

cmd_dashboard_url() {
  remote_bash "~/.local/bin/openclaw dashboard --no-open"
}

cmd_serve_status() {
  remote_bash "tailscale serve status"
}

cmd_run() {
  if [[ $# -eq 0 ]]; then
    echo "run requires a command" >&2
    usage
    exit 1
  fi
  local remote_cmd="$*"
  remote_bash "${remote_cmd}"
}

cmd_shell() {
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
  models-status) cmd_models_status "$@" ;;
  gateway-status) cmd_gateway_status ;;
  gateway-restart) cmd_gateway_restart ;;
  dashboard-url) cmd_dashboard_url ;;
  serve-status) cmd_serve_status ;;
  run) cmd_run "$@" ;;
  shell) cmd_shell ;;
  -h|--help|help) usage ;;
  *)
    echo "Unknown subcommand: ${subcommand}" >&2
    usage
    exit 1
    ;;
esac
