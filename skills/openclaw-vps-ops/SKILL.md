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
- `OPENCLAW_SSH_HOST` — SSH host alias or `user@host -p port`
- `OPENCLAW_TAILSCALE_DNS` — Tailscale HTTPS URL for the dashboard (optional)

## Workflow

1. Run preflight and baseline status:
- `bash scripts/oc_vps.sh status`
- `bash scripts/oc_vps.sh models-status atlas`

2. If a change is required, execute one scoped action:
- `bash scripts/oc_vps.sh gateway-restart`
- `bash scripts/oc_vps.sh run '<remote command>'`

3. Re-check health and auth after changes:
- `bash scripts/oc_vps.sh status`
- `bash scripts/oc_vps.sh models-status atlas`

4. Report what changed and what remains.

## Command Surface

Use [`scripts/oc_vps.sh`](scripts/oc_vps.sh):

- `status`: host, gateway, models, tailscale snapshot
- `models-status [agent]`: provider/auth view (default `atlas`)
- `gateway-status`: gateway runtime/config check
- `gateway-restart`: restart and verify gateway
- `dashboard-url`: print tokenized dashboard URL
- `serve-status`: inspect Tailscale Serve mapping
- `run <cmd>`: run arbitrary remote command via SSH
- `shell`: open interactive SSH session

## Guardrails

- Use the SSH alias or host configured in `OPENCLAW_SSH_HOST`.
- Do not use root unless explicitly requested.
- Do not print or persist secrets from `.env`, tokens, or auth stores.
- For OpenAI subscription auth checks, always inspect `--agent atlas`.
- After editing `~/.openclaw/openclaw.json`, restart gateway and validate status.
- Keep gateway loopback-only and Tailscale-mediated access unless user explicitly requests external exposure.

## Troubleshooting

- If `models status` says provider missing, re-run with `--agent atlas`.
- If OAuth login appears stuck, check stale `openclaw-models` process on port `1455`.
- If dashboard opens but cannot connect, verify `tailscale serve status` and `openclaw gateway status`.

## References

See [references/environment.md](references/environment.md) for runtime paths and canonical commands.
See [references/setup.md](references/setup.md) for first-time setup and `.env` configuration.
