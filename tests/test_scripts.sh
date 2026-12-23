#!/usr/bin/env bash
# Runs on.sh and off.sh in a throwaway HOME with a stub `security` command and a
# made-up key. Nothing touches the real Keychain or your real settings.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPTS="$ROOT/plugins/api-billing-toggle/scripts"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin" "$WORK/home/.claude" "$WORK/tmp"
FAKE="FAKE-KEY-not-real-0000"
printf '#!/bin/sh\necho %s\n' "$FAKE" > "$WORK/bin/security"
chmod +x "$WORK/bin/security"
SETTINGS="$WORK/home/.claude/settings.json"
printf '{"env":{"OTHER":"1"}}\n' > "$SETTINGS"

run() { env HOME="$WORK/home" TMPDIR="$WORK/tmp" PATH="$WORK/bin:$PATH" bash "$SCRIPTS/$1"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
copies() { { grep -o "$FAKE" "$SETTINGS" || true; } | wc -l | tr -d ' '; }

on_out="$(run on.sh)"
[ "$(copies)" = 2 ] || fail "expected on.sh to write 2 copies of the key, found $(copies)"
grep -q "plain text" <<<"$on_out" || fail "on.sh does not warn that the key is stored in plain text"
grep -q "never written" <<<"$on_out" && fail "on.sh still claims the key is never written to a file"

off_out="$(run off.sh)"
[ "$(copies)" = 0 ] || fail "off.sh left a copy of the key behind"
[ -z "$(grep -rl "$FAKE" "$WORK/home" "$WORK/tmp" || true)" ] || fail "a backup or temp file still holds the key"
[ "$(jq -r '.env.OTHER' "$SETTINGS")" = 1 ] || fail "off.sh dropped an unrelated env value"

# No printed or documented verify command may dump the key.
for out in "$on_out" "$off_out"; do
  grep -qF "jq '{apiKeyHelper, env}'" <<<"$out" && fail "a script suggests a command that prints the key"
done
grep -qF "jq '{apiKeyHelper, env}' ~/.claude/settings.json" "$ROOT/plugins/api-billing-toggle/SKILL.md" \
  && fail "SKILL.md suggests a command that prints the key"

# The safe setting from the README returns the key without any file holding it.
helper="$(python3 - "$ROOT/README.md" <<'PY'
import re, sys
print(re.search(r'"apiKeyHelper": "([^"]+)"', open(sys.argv[1]).read()).group(1))
PY
)"
[ "$(PATH="$WORK/bin:$PATH" sh -c "$helper")" = "$FAKE" ] || fail "the README apiKeyHelper command does not print the key"

echo "PASS"
