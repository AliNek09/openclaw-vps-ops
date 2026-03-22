# OpenClaw VPS Environment

## Access

- SSH host is configured via `OPENCLAW_SSH_HOST` environment variable.
- Default alias: `openclaw-vps` (set up in `~/.ssh/config`).
- Root access should be used only when explicitly requested.

## OpenClaw Runtime

- Binary: `~/.local/bin/openclaw`
- Config: `~/.openclaw/openclaw.json`
- Env: `~/.openclaw/.env`
- Gateway service: `openclaw-gateway.service` (user systemd)
- Gateway bind strategy: loopback (`127.0.0.1:18789`) + Tailscale Serve

## Access Path for UI

- Tailscale DNS: configured via `OPENCLAW_TAILSCALE_DNS` environment variable.
- Tailscale IP: available via `tailscale ip -4` on the VPS.

## Auth and Models

- OpenAI subscription path in OpenClaw: `openai-codex/*` via OAuth
- Agent with working OAuth profile: `atlas`
- Canonical auth check:

```bash
~/.local/bin/openclaw models status --agent atlas --json | jq .
```

## Canonical Ops Commands

```bash
~/.local/bin/openclaw gateway status --json | jq .
~/.local/bin/openclaw gateway restart
~/.local/bin/openclaw dashboard --no-open
tailscale serve status
```
