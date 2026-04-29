#!/usr/bin/env bash
# Eval suite for openclaw-vps-ops skill
# Tests structural validity, script behavior, and security posture
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0
FAIL=0
TOTAL=0

pass() { PASS=$((PASS+1)); TOTAL=$((TOTAL+1)); echo "  PASS: $1"; }
fail() { FAIL=$((FAIL+1)); TOTAL=$((TOTAL+1)); echo "  FAIL: $1"; }

echo "=== openclaw-vps-ops Eval Suite ==="
echo "Skill dir: ${SKILL_DIR}"
echo

# --- 1. Structure tests ---
echo "-- Structure --"

[[ -f "${SKILL_DIR}/SKILL.md" ]] && pass "SKILL.md exists" || fail "SKILL.md missing"
[[ -f "${SKILL_DIR}/scripts/oc_vps.sh" ]] && pass "oc_vps.sh exists" || fail "oc_vps.sh missing"
[[ -f "${SKILL_DIR}/references/environment.md" ]] && pass "environment.md exists" || fail "environment.md missing"
[[ -x "${SKILL_DIR}/scripts/oc_vps.sh" || -r "${SKILL_DIR}/scripts/oc_vps.sh" ]] && pass "oc_vps.sh is readable" || fail "oc_vps.sh not readable"

# --- 2. Frontmatter tests ---
echo
echo "-- Frontmatter --"

head -1 "${SKILL_DIR}/SKILL.md" | grep -q '^---$' && pass "Frontmatter starts with ---" || fail "Frontmatter missing opening ---"

# Check required fields
grep -q '^name:' "${SKILL_DIR}/SKILL.md" && pass "name field present" || fail "name field missing"
grep -q '^description:' "${SKILL_DIR}/SKILL.md" && pass "description field present" || fail "description field missing"

# Name is kebab-case
NAME=$(grep '^name:' "${SKILL_DIR}/SKILL.md" | sed 's/name: *//')
if echo "${NAME}" | grep -qP '^[a-z0-9-]+$'; then
  pass "name is kebab-case: ${NAME}"
else
  fail "name not kebab-case: ${NAME}"
fi

# Description mentions trigger scenarios
DESC=$(sed -n '/^description:/,/^---$/p' "${SKILL_DIR}/SKILL.md" | head -1)
echo "${DESC}" | grep -qi 'openclaw\|vps\|ssh' && pass "description has relevant triggers" || fail "description lacks trigger keywords"

# --- 3. Script behavior tests ---
echo
echo "-- Script behavior --"

# Help/usage output
USAGE_OUT=$(bash "${SKILL_DIR}/scripts/oc_vps.sh" --help 2>&1 || true)
echo "${USAGE_OUT}" | grep -q 'Usage' && pass "oc_vps.sh --help shows usage" || fail "oc_vps.sh --help missing usage text"

# All subcommands listed
for cmd in status health models-status gateway-status gateway-restart dashboard-url serve-status security-audit backup-status backup-run backup-list backup-pull-command backup-verify-local backup-restore-dry-run config-snapshot diag run shell; do
  echo "${USAGE_OUT}" | grep -q "${cmd}" && pass "subcommand '${cmd}' in usage" || fail "subcommand '${cmd}' missing from usage"
done

# No-arg exits nonzero
bash "${SKILL_DIR}/scripts/oc_vps.sh" >/dev/null 2>&1 && fail "no-arg should exit nonzero" || pass "no-arg exits nonzero"

# Unknown subcommand exits nonzero
bash "${SKILL_DIR}/scripts/oc_vps.sh" nonexistent-cmd >/dev/null 2>&1 && fail "unknown cmd should exit nonzero" || pass "unknown cmd exits nonzero"

# OPENCLAW_SSH_HOST env var is used
grep -q 'OPENCLAW_SSH_HOST' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script reads OPENCLAW_SSH_HOST env var" || fail "script missing OPENCLAW_SSH_HOST"
grep -q 'OPENCLAW_SSH_PORT' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script reads OPENCLAW_SSH_PORT env var" || fail "script missing OPENCLAW_SSH_PORT"
grep -q 'OPENCLAW_ALLOW_UNSAFE_REMOTE' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script has unsafe remote opt-in" || fail "script missing unsafe remote opt-in"
grep -q 'OPENCLAW_SHOW_SECRETS' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script has raw secret output opt-in" || fail "script missing raw secret output opt-in"

# .env must be parsed safely (not sourced as shell code)
if rg -n 'source[[:space:]]+\\.env|source[[:space:]]+"\\$\\{HOME\\}/\\.openclaw/\\.env"' "${SKILL_DIR}/scripts/oc_vps.sh" >/dev/null 2>&1; then
  fail "script sources .env directly (unsafe)"
else
  pass "script does not source .env directly"
fi

# models-status agent input should be validated
grep -q 'validate_agent_id' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "agent id validation present" || fail "agent id validation missing"

# --- 4. Security / no-secrets tests ---
echo
echo "-- Security --"

# Check that SKILL.md and scripts don't contain hardcoded IPs or passwords
for f in "${SKILL_DIR}/SKILL.md" "${SKILL_DIR}/scripts/oc_vps.sh"; do
  if grep -qP '\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}' "${f}"; then
    fail "$(basename "${f}") contains hardcoded IP address"
  else
    pass "$(basename "${f}") has no hardcoded IPs"
  fi
done

# Guardrails mention not leaking secrets
grep -q 'Do not print or persist secrets' "${SKILL_DIR}/SKILL.md" && pass "guardrails mention secret protection" || fail "guardrails missing secret protection"
grep -q 'redact_stream' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script has output redaction helper" || fail "script missing output redaction"
grep -q 'backup-restore-dry-run' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script supports backup restore dry-run" || fail "script missing backup restore dry-run"
grep -q 'OPENCLAW_TAILSCALE_DNS' "${SKILL_DIR}/scripts/oc_vps.sh" && grep -q 'dashboard health' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "tailscale DNS is used for dashboard health" || fail "tailscale DNS is not used for dashboard health"
grep -q 'OPENCLAW_BACKUP_AGE_IDENTITY' "${SKILL_DIR}/scripts/oc_vps.sh" && pass "script supports local age identity" || fail "script missing local age identity"

if grep -q 'cmd_run()' "${SKILL_DIR}/scripts/oc_vps.sh" && grep -q 'ALLOW_UNSAFE_REMOTE' "${SKILL_DIR}/scripts/oc_vps.sh"; then
  pass "run command is guarded by unsafe opt-in"
else
  fail "run command is not guarded by unsafe opt-in"
fi

# --- 5. Cross-reference tests ---
echo
echo "-- Cross-references --"

# SKILL.md references environment.md
grep -q 'references/environment.md' "${SKILL_DIR}/SKILL.md" && pass "SKILL.md links to environment.md" || fail "SKILL.md missing link to environment.md"

# SKILL.md references oc_vps.sh
grep -q 'scripts/oc_vps.sh' "${SKILL_DIR}/SKILL.md" && pass "SKILL.md links to oc_vps.sh" || fail "SKILL.md missing link to oc_vps.sh"

# --- 6. SKILL.md body quality ---
echo
echo "-- Content quality --"

# Has workflow section
grep -q '## Workflow' "${SKILL_DIR}/SKILL.md" && pass "has Workflow section" || fail "missing Workflow section"

# Has guardrails
grep -q '## Guardrails' "${SKILL_DIR}/SKILL.md" && pass "has Guardrails section" || fail "missing Guardrails section"

# Has troubleshooting
grep -q '## Troubleshooting' "${SKILL_DIR}/SKILL.md" && pass "has Troubleshooting section" || fail "missing Troubleshooting section"

# Has command surface
grep -q '## Command Surface' "${SKILL_DIR}/SKILL.md" && pass "has Command Surface section" || fail "missing Command Surface section"

# --- Summary ---
echo
echo "=== Results: ${PASS}/${TOTAL} passed, ${FAIL} failed ==="
[[ ${FAIL} -eq 0 ]] && echo "ALL TESTS PASSED" || echo "SOME TESTS FAILED"
exit ${FAIL}
