## Agent skills

### Auto-commit

After a coding task finishes, commit locally (never push). Caveman Conventional Commits. See `.cursor/skills/auto-commit/SKILL.md`.

### Issue tracker

GitHub Issues for `theCurrentz/ShadowUI` (`gh` CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Default role names: `needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `CONTEXT.md` and `docs/adr/`. See `docs/agents/domain.md`.

### WoW API

Fetch live Forever addon rules, Battle.net Game Data API docs, and ForeverDB docs before addon Lua or game-data calls. See `.cursor/skills/wow-api/SKILL.md`.

### Secret values

Look up any secret value protected by the Blizzard API before addon Lua uses it. NEVER taint. See `.cursor/skills/secret-values/SKILL.md`.

### WoW UI inspect

Screenshot the live World of Warcraft client with Computer Use. Never click, type, or otherwise interact with the game. Ask the user to type `/reload`. See `.cursor/skills/wow-ui-inspect/SKILL.md`.
