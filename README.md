# openclaw-vps-ops

Agent skill for operating and troubleshooting an [OpenClaw](https://github.com/open-webui/open-webui) VPS over SSH and Tailscale.

## Quick Install

```bash
npx skills add YOUR_GITHUB_USER/openclaw-vps-ops
```

This installs the skill for all detected AI agents (Claude Code, Cursor, Copilot, etc.).

### Install for a specific agent

```bash
npx skills add YOUR_GITHUB_USER/openclaw-vps-ops --agent claude
```

### Global install

```bash
npx skills add YOUR_GITHUB_USER/openclaw-vps-ops -g
```

## Setup

1. **Configure SSH** — Add your VPS to `~/.ssh/config`:

```
Host openclaw-vps
    HostName YOUR_VPS_IP
    Port YOUR_SSH_PORT
    User YOUR_SSH_USER
    IdentityFile ~/.ssh/your_key
```

2. **Set environment variables** — Copy `.env.example` to `.env` and fill in your values:

```bash
cp .env.example .env
```

Or create `~/.openclaw/.env` with:

```bash
OPENCLAW_SSH_HOST=openclaw-vps
OPENCLAW_TAILSCALE_DNS=https://your-machine.your-tailnet.ts.net/
```

3. **Verify** — Test the connection:

```bash
ssh openclaw-vps "echo ok"
```

## What It Does

Provides safe, repeatable SSH operations for your OpenClaw server:

| Command | Description |
|---------|-------------|
| `status` | Full health snapshot (host, gateway, models, tailscale) |
| `models-status [agent]` | Provider/auth status (default: `atlas`) |
| `gateway-status` | Gateway runtime and config check |
| `gateway-restart` | Restart gateway and verify |
| `dashboard-url` | Print tokenized dashboard URL |
| `serve-status` | Inspect Tailscale Serve mapping |
| `run <cmd>` | Run arbitrary remote command |
| `shell` | Open interactive SSH session |

## Security

- Never stores or logs credentials
- Gateway stays loopback-only by default
- Tailscale-mediated access for external exposure
- `.env` files are gitignored

## License

MIT
