# openclaw-vps-ops

Agent skill for day-2 operations of a private [OpenClaw](https://docs.openclaw.ai/) VPS over SSH and Tailscale.

This skill is meant to be your **safe operational wrapper** around common OpenClaw server tasks:
- check health
- verify model auth per-agent
- inspect Tailscale Serve status
- restart gateway in a controlled way

It reduces copy/paste mistakes during production operations and gives your AI agent a predictable command surface.

## Why This Skill Exists

Operating OpenClaw on a VPS usually involves repetitive commands across:
- gateway lifecycle
- OAuth/model checks
- remote access via Tailscale
- SSH troubleshooting

Without a skill, agents often run ad-hoc shell commands that are hard to audit and easy to get wrong.  
`openclaw-vps-ops` standardizes these operations into explicit subcommands with safer defaults.

## Scope

### What it is
- An ops skill for **existing** OpenClaw VPS deployments
- A thin, script-based interface for repeatable remote diagnostics/actions
- A foundation you can extend for your own runbooks

### What it is not
- Not an installer for OpenClaw from scratch
- Not a full infrastructure-as-code replacement
- Not a public internet exposure tool (assumes loopback gateway + Tailscale/SSH path)

## Quick Install

Install for all detected agents:

```bash
npx skills add AliNek09/openclaw-vps-ops
```

Install for a specific agent:

```bash
npx skills add AliNek09/openclaw-vps-ops --agent claude
```

Global install:

```bash
npx skills add AliNek09/openclaw-vps-ops -g
```

## Setup

1. Configure SSH (`~/.ssh/config`)

```sshconfig
Host openclaw-vps
    HostName YOUR_VPS_IP
    Port YOUR_SSH_PORT
    User YOUR_SSH_USER
    IdentityFile ~/.ssh/your_key
```

2. Configure environment (project `.env` or `~/.openclaw/.env`)

```bash
OPENCLAW_SSH_HOST=openclaw-vps
OPENCLAW_TAILSCALE_DNS=https://your-machine.your-tailnet.ts.net/
```

3. Verify SSH connectivity

```bash
ssh openclaw-vps "echo ok"
```

4. Run baseline health snapshot

```bash
bash skills/openclaw-vps-ops/scripts/oc_vps.sh status
```

## Command Reference

| Command | Purpose | Typical use |
|---|---|---|
| `status` | Full snapshot (host, gateway, models, tailscale) | First check during incidents |
| `models-status [agent]` | Provider/auth status for one agent (default `atlas`) | Verify OAuth/API auth per agent |
| `gateway-status` | Gateway runtime/config state | Confirm daemon health |
| `gateway-restart` | Restart gateway and show status | Apply config changes safely |
| `dashboard-url` | Print tokenized dashboard URL | Quick access to current dashboard link |
| `serve-status` | Show Tailscale Serve mapping | Debug external access path |
| `run <cmd>` | Execute custom remote command | Controlled one-off diagnostics |
| `shell` | Open interactive SSH session | Manual deep debugging |

## Security Model

This skill is designed with operational safety in mind:

- Parses `.env` as data (does not `source` and execute arbitrary shell code)
- Reads only known env keys (`OPENCLAW_SSH_HOST`, `OPENCLAW_TAILSCALE_DNS`)
- Validates host and agent identifiers before constructing remote commands
- Keeps gateway access loopback-first by default (`127.0.0.1:18789`)
- Assumes external access goes through Tailscale Serve or SSH tunnel
- Does not intentionally print/store secrets from auth stores or `.env`

Operational recommendations:
- use SSH keys only
- keep root login disabled for day-to-day operations
- avoid exposing OpenClaw gateway directly to public internet

## Typical Workflows

### 1) Health triage

```bash
bash skills/openclaw-vps-ops/scripts/oc_vps.sh status
bash skills/openclaw-vps-ops/scripts/oc_vps.sh gateway-status
```

### 2) OAuth/model auth verification

```bash
bash skills/openclaw-vps-ops/scripts/oc_vps.sh models-status atlas
```

### 3) Config update rollout

```bash
bash skills/openclaw-vps-ops/scripts/oc_vps.sh run "~/.local/bin/openclaw config validate"
bash skills/openclaw-vps-ops/scripts/oc_vps.sh gateway-restart
bash skills/openclaw-vps-ops/scripts/oc_vps.sh status
```

### 4) Dashboard access debugging

```bash
bash skills/openclaw-vps-ops/scripts/oc_vps.sh serve-status
bash skills/openclaw-vps-ops/scripts/oc_vps.sh dashboard-url
```

## Troubleshooting

- `Could not resolve hostname openclaw-vps`:
  - verify `~/.ssh/config` entry and `OPENCLAW_SSH_HOST`
- `Permission denied (publickey)`:
  - check SSH key path and permissions
- Dashboard opens but chat does not connect:
  - check `serve-status` and `gateway-status`
- Model shows missing auth:
  - run `models-status <agent-id>` for the exact agent profile in use

## Development

Run local eval suite:

```bash
bash skills/openclaw-vps-ops/eval/test_skill.sh
```

The eval checks:
- structure and frontmatter
- command surface and exit behavior
- security guardrails (including no direct `.env` sourcing)

## Repository Hygiene

- `.env` and `.env.local` are ignored by git
- Do not commit real tokens, callback URLs, private keys, or production host details
- If a secret is leaked, rotate it first, then rewrite history if needed

## License

MIT
