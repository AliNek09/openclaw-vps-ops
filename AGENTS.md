# Agent Skills Repository

This repository contains agent skills installable via `npx skills add`.

## Skills

- **openclaw-vps-ops** — Operate and troubleshoot an OpenClaw VPS over SSH and Tailscale.

## Installation

```bash
npx skills add AliNek09/openclaw-vps-ops
```

## Script Conventions

- Scripts use `#!/bin/bash` and `set -e`
- Status messages go to stderr
- Machine-readable output (JSON) goes to stdout
- Environment variables are loaded from `.env` if present
