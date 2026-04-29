# Backup Operations

## Remote Backups

`openclaw-vps-bootstrap` installs `/usr/local/bin/openclaw-vps-backup.sh` on the VPS. This ops skill can trigger and inspect that backup setup:

```bash
bash scripts/oc_vps.sh backup-status
bash scripts/oc_vps.sh backup-run
bash scripts/oc_vps.sh backup-list
```

Remote backup artifacts live at:

```text
/var/backups/openclaw/openclaw_*.tar.gz.age
```

The backup is expected to be age-encrypted before it is written to disk.

## Pulling Backups

Print the pull command:

```bash
bash scripts/oc_vps.sh backup-pull-command
```

This assumes the VPS has a restricted `backup-pull` user whose authorized key is forced to `rsync --server --sender`.

## Local Verification

Set the local private age identity:

```bash
OPENCLAW_BACKUP_AGE_IDENTITY=~/.age/openclaw-vps.key
```

Then verify an artifact without extracting:

```bash
bash scripts/oc_vps.sh backup-verify-local ~/Backups/openclaw-vps/openclaw_YYYYMMDD_HHMMSS.tar.gz.age
```

Run a restore dry-run:

```bash
bash scripts/oc_vps.sh backup-restore-dry-run ~/Backups/openclaw-vps/openclaw_YYYYMMDD_HHMMSS.tar.gz.age
```

Never commit decrypted backup contents or private age identity files.
