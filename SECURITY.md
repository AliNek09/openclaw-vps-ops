# Security Policy

## Sensitive Data

Do not commit `.env`, OAuth callbacks, dashboard URLs, model tokens, auth profiles, private SSH keys, private age identities, decrypted backup archives, or production host details.

The ops script redacts likely secrets by default. Use `OPENCLAW_SHOW_SECRETS=1` only for a short, operator-approved session.

## Unsafe Remote Access

`run` and `shell` are escape hatches. They require:

```bash
OPENCLAW_ALLOW_UNSAFE_REMOTE=1
```

Prefer `status`, `health`, `diag`, `backup-*`, and `gateway-*` commands for normal operations.

## If A Secret Leaks

1. Rotate the leaked credential at the provider.
2. Rotate OpenClaw gateway auth.
3. Rotate affected OAuth/model auth profiles.
4. Rotate SSH keys or age identities if exposed.
5. Delete exposed backup artifacts and generate a new encrypted backup.
6. Review OpenClaw security audit output and VPS logs.

## Reporting

Open a private security report or contact the maintainer directly. Do not paste live secrets, tokenized dashboard URLs, OAuth callbacks, or decrypted backup contents into issues.
