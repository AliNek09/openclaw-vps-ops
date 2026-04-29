# OpenClaw VPS Environment

## Access

- SSH host is configured via `OPENCLAW_SSH_HOST` environment variable.
- SSH port override is configured via `OPENCLAW_SSH_PORT`.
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
~/.local/bin/openclaw --version
~/.local/bin/openclaw gateway status --json | jq .
~/.local/bin/openclaw gateway restart
~/.local/bin/openclaw dashboard --no-open
tailscale serve status
```

## Safety Defaults

- Output redaction is enabled unless `OPENCLAW_SHOW_SECRETS=1`.
- Arbitrary `run` and `shell` are disabled unless `OPENCLAW_ALLOW_UNSAFE_REMOTE=1`.
- Dashboard health checks use `OPENCLAW_TAILSCALE_DNS` when configured.

## Backup

- Remote encrypted artifacts: `/var/backups/openclaw/openclaw_*.tar.gz.age`
- Remote backup script: `/usr/local/bin/openclaw-vps-backup.sh`
- Local pull destination: `OPENCLAW_BACKUP_LOCAL_DIR`
- Local private age identity: `OPENCLAW_BACKUP_AGE_IDENTITY`
