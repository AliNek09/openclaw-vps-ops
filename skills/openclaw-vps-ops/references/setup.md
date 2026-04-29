# Setup Guide

## 1. SSH Configuration

Add your OpenClaw VPS to `~/.ssh/config`:

```
Host openclaw-vps
    HostName YOUR_VPS_IP
    Port YOUR_SSH_PORT
    User YOUR_SSH_USER
    IdentityFile ~/.ssh/your_key
```

## 2. Environment Variables

Create a `.env` file in your project root or at `~/.openclaw/.env`:

```bash
# Required: SSH host alias (must match ~/.ssh/config or be user@host)
OPENCLAW_SSH_HOST=openclaw-vps
OPENCLAW_SSH_PORT=5614

# Optional: Tailscale HTTPS URL for the dashboard
OPENCLAW_TAILSCALE_DNS=https://your-machine.your-tailnet.ts.net/

# Safety defaults
OPENCLAW_SHOW_SECRETS=0
OPENCLAW_ALLOW_UNSAFE_REMOTE=0

# Local encrypted backup verification
# Optional absolute paths; dotenv is parsed as data, not sourced.
# OPENCLAW_BACKUP_LOCAL_DIR=/home/YOUR_LOCAL_USER/Backups/openclaw-vps
# OPENCLAW_BACKUP_AGE_IDENTITY=/home/YOUR_LOCAL_USER/.age/openclaw-vps.key
```

Alternatively, export them in your shell profile:

```bash
export OPENCLAW_SSH_HOST=openclaw-vps
export OPENCLAW_TAILSCALE_DNS=https://your-machine.your-tailnet.ts.net/
```

## 3. Verify Connection

```bash
# Test SSH connectivity
ssh openclaw-vps "echo ok"

# Test skill script
bash scripts/oc_vps.sh status
bash scripts/oc_vps.sh health
```

## 4. Tailscale (Optional)

If your VPS uses Tailscale Serve for the dashboard:

1. Install Tailscale on your local machine
2. Join the same tailnet as your VPS
3. Access the dashboard at your `OPENCLAW_TAILSCALE_DNS` URL

## Security Notes

- Never commit `.env` files to version control.
- Use SSH keys, not passwords.
- The skill script redacts likely secrets by default.
- Use `OPENCLAW_SHOW_SECRETS=1` only when the operator explicitly needs raw output.
- Use `OPENCLAW_ALLOW_UNSAFE_REMOTE=1` only for explicit arbitrary `run`/`shell` sessions.
- Gateway should stay loopback-only with Tailscale-mediated external access.
- Keep private age identities local.
