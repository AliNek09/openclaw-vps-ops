---
name: openclaw-vps-ops
description: Operate and troubleshoot an OpenClaw VPS over SSH and Tailscale with safe defaults. Use when the user asks to check OpenClaw health, verify OAuth/model status, restart gateway, inspect Tailscale Serve, run remote diagnostics, or apply controlled config/service changes on the OpenClaw host.
---

# OpenClaw VPS Ops

## Overview

Use this skill to run repeatable, low-risk operations on the user's OpenClaw server via SSH.
Default to diagnostics first, then apply minimal changes, then re-validate.

## Prerequisites

Before using this skill, the user must configure their environment. See [references/setup.md](references/setup.md) for full setup instructions.

Required environment variables (set in `.env` or shell):
- `OPENCLAW_SSH_HOST` — SSH host alias or `user@host`
- `OPENCLAW_SSH_PORT` — SSH port override (optional)
- `OPENCLAW_TAILSCALE_DNS` — Tailscale HTTPS URL for the dashboard (optional)
- `OPENCLAW_SHOW_SECRETS` — raw output opt-in (default `0`)
- `OPENCLAW_ALLOW_UNSAFE_REMOTE` — arbitrary `run`/`shell` opt-in (default `0`)

## Workflow

1. Run preflight and baseline status:
- `bash scripts/oc_vps.sh status`
- `bash scripts/oc_vps.sh health`
- `bash scripts/oc_vps.sh models-status atlas`

2. If a change is required, execute one scoped action:
- `bash scripts/oc_vps.sh gateway-restart`
- `bash scripts/oc_vps.sh config-snapshot`
- `bash scripts/oc_vps.sh diag gateway`

3. Re-check health and auth after changes:
- `bash scripts/oc_vps.sh status`
- `bash scripts/oc_vps.sh models-status atlas`

4. Verify backups before and after risky changes:
- `bash scripts/oc_vps.sh backup-status`
- `bash scripts/oc_vps.sh backup-run`
- `bash scripts/oc_vps.sh backup-list`

5. Report what changed and what remains.

## Command Surface

Use [`scripts/oc_vps.sh`](scripts/oc_vps.sh):

- `status`: host, gateway, models, tailscale snapshot
- `health`: system/service/gateway/dashboard health
- `models-status [agent]`: provider/auth view (default `atlas`)
- `gateway-status`: gateway runtime/config check
- `gateway-restart`: snapshot config, restart, wait, and verify gateway
- `dashboard-url`: print dashboard URL, redacted unless raw output is explicitly enabled
- `serve-status`: inspect Tailscale Serve mapping
- `security-audit`: run OpenClaw security audit
- `backup-status`: show backup setup, recent encrypted artifacts, and log tail
- `backup-run`: trigger `/usr/local/bin/openclaw-vps-backup.sh`
- `backup-list`: list encrypted backup artifacts
- `backup-pull-command`: print the restricted rsync pull command
- `backup-verify-local <file>`: decrypt and list local backup contents
- `backup-restore-dry-run <file>`: dry-run restore by listing local backup contents
- `config-snapshot`: copy `~/.openclaw/openclaw.json` to a timestamped snapshot
- `diag <ports|disk|tailscale|backup|gateway>`: run allowlisted diagnostics
- `run <cmd>`: run arbitrary remote command via SSH only when `OPENCLAW_ALLOW_UNSAFE_REMOTE=1`
- `shell`: open interactive SSH session only when `OPENCLAW_ALLOW_UNSAFE_REMOTE=1`

## Guardrails

- Use the SSH alias or host configured in `OPENCLAW_SSH_HOST`.
- Do not use root unless explicitly requested.
- Do not print or persist secrets from `.env`, tokens, or auth stores.
- Keep redaction enabled unless the operator explicitly sets `OPENCLAW_SHOW_SECRETS=1`.
- Prefer `diag`, `status`, `health`, and backup commands over arbitrary remote shell.
- For OpenAI subscription auth checks, always inspect `--agent atlas`.
- After editing `~/.openclaw/openclaw.json`, restart gateway and validate status.
- Keep gateway loopback-only and Tailscale-mediated access unless user explicitly requests external exposure.
- Keep private age identities local; never upload them to the VPS.

## Troubleshooting

- If `models status` says provider missing, re-run with `--agent atlas`.
- If OAuth login appears stuck, check stale `openclaw-models` process on port `1455`.
- If dashboard opens but cannot connect, verify `tailscale serve status` and `openclaw gateway status`.

## References

See [references/environment.md](references/environment.md) for runtime paths and canonical commands.
See [references/setup.md](references/setup.md) for first-time setup and `.env` configuration.
See [references/backup.md](references/backup.md) for encrypted backup operations.
