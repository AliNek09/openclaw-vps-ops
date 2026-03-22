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

# Optional: Tailscale HTTPS URL for the dashboard
OPENCLAW_TAILSCALE_DNS=https://your-machine.your-tailnet.ts.net/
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
```

## 4. Tailscale (Optional)

If your VPS uses Tailscale Serve for the dashboard:

1. Install Tailscale on your local machine
2. Join the same tailnet as your VPS
3. Access the dashboard at your `OPENCLAW_TAILSCALE_DNS` URL

## Security Notes

- Never commit `.env` files to version control.
- Use SSH keys, not passwords.
- The skill script never stores or logs credentials.
- Gateway should stay loopback-only with Tailscale-mediated external access.
