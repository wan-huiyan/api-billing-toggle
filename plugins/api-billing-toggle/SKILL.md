---
name: api-billing-toggle
description: Use when the user wants to switch Claude Code billing between API-key (Console) and subscription (Pro/Max). Toggles `apiKeyHelper` and `env.ANTHROPIC_API_KEY` in ~/.claude/settings.json on/off. Retired: the on-script writes the raw key into settings.json, so prefer the apiKeyHelper Keychain setting described inside. TRIGGER PHRASES (any of these should activate this skill): "turn API billing on", "turn API billing off", "enable API billing", "disable API billing", "switch to API key billing", "switch to API key", "switch to subscription", "switch to Claude Pro", "switch to Claude Max", "use my Anthropic API key", "use my API key for Claude Code", "stop using my API key", "billing on", "billing off", "api on", "api off", "put API key back", "restore API key billing", "remove API key billing", "bring back the API key", "use Pro account", "use subscription account", "Console billing on", "Console billing off". Also triggers on "/api-billing-on" or "/api-billing-off" if the user types those commands.
---

# API Billing Toggle

**Retired. Do not run `on.sh`:** it writes the raw API key into `~/.claude/settings.json`, twice. Never print that file, or its `apiKeyHelper` or `env` values: they may hold the key.

**To turn API billing on**, set this in `~/.claude/settings.json` and remove any `ANTHROPIC_API_KEY` from its `env` block. The command reads the key from the Keychain each time, so no file holds it:

```json
{
  "apiKeyHelper": "security find-generic-password -s 'claude-code-api-key' -a 'anthropic' -w"
}
```

**To turn it off**, or to clean up after `on.sh` wrote the key, run `"${CLAUDE_SKILL_DIR}/scripts/off.sh"`. It removes `apiKeyHelper` and `env.ANTHROPIC_API_KEY`. If `on.sh` was ever used and the settings file was shared, synced or committed, tell the user to rotate the key.

`/status` shows which credential is in use.

Switches `~/.claude/settings.json` between two states:

- **ON** — Claude Code bills against the Anthropic API key (Console).
- **OFF** — both fields are removed. Claude Code falls back to the logged-in OAuth account (Pro/Max subscription).

Claude Code reloads most settings edits without a restart. If `/status` still shows the old credential, restart it.

## One-time setup: store the key in Keychain

Ask the user to run this themselves. With `-w` last, `security` asks for the key, so it does not land in the chat or in shell history:
```bash
security add-generic-password -U -s 'claude-code-api-key' -a 'anthropic' -w
```

The `-U` flag updates the entry if it already exists.

## Rotate or replace the key

Re-run the `security add-generic-password` command above with the new key. The `apiKeyHelper` setting picks it up, so nothing else needs to change.

## Verify which mode is active

```bash
jq 'has("apiKeyHelper"), (.env | (.ANTHROPIC_API_KEY != null))' ~/.claude/settings.json
```

This prints only `true` or `false`, never the key. Both `false` means subscription billing, unless `ANTHROPIC_API_KEY` is set in your shell.
