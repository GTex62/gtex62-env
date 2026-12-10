# gtex62-env — Project Instructions

## Two Repos — Always Separate

This project spans two git repos. Identify which owns each file before editing.
Commit and push each repo independently.

- Suite: `~/.config/conky/gtex62-env/`
- Engine: `~/.config/conky/gtex62-core/`

The engine gathers knowledge; the widget reports status. The widget only reads
files. Thresholds, event detection, ranking and Home Assistant handling belong in
core (`providers/airgradient/`), not here. The engine has no live Home Assistant
access.

## Drawing

Follow the other core suites (`gtex62-doctor`, `gtex62-osa`): theme tokens only,
no hard-coded colors, 1 px lines, no transparency, reversed text is the only
emphasis, 8px grid. The data font has no lowercase and draws nothing for
``! " # & ' ; ? @ \ ` `` — pass engine text through `upper()` in `lua/suite/env.lua`.

## Hard Rules

- Do not refactor while fixing a bug. Smallest safe change only.
- Do not rename files, dirs, or public paths unless explicitly requested.
- This repo is public: no real entity names, addresses, readings or coordinates.
- Commit with `theme.monitor_head = 0` and `layout.scale = 1.00`.
- Commit messages: follow whatever AI attribution the current session's own
  instructions specify.

## Full Project Docs

- `gtex62-core/docs/env-widget-design.md` — the widget's rules
- `gtex62-core/docs/airgradient-provider-design.md` — `status.json`,
  `history.json`, the Home Assistant export and extract
- `gtex62-core/docs/ventilation-advisor-design.md` — the advisor
