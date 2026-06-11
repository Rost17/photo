# Patterns — the self-learning loop

This directory is the workspace's memory of what worked and what didn't. It's the mechanism behind the "Self-Learning" core behavior in `CLAUDE.md`.

## Files

- `mistakes.jsonl` — one JSON object per line. Logged whenever the user corrects me or something fails. Schema: `{date, client, task, mistake, resolution, pattern}`.
- `wins.jsonl` — one JSON object per line. Logged when an approach works especially well. Schema: `{date, client, task, win, pattern}`.
- `cross-client.md` — patterns confirmed across 2+ clients, promoted from the logs above.
- `anti-patterns.md` — recurring traps to avoid.

## The loop

1. After a significant task, I evaluate against the three questions in `rules/self-learning.md`.
2. A correction → `mistakes.jsonl`. A strong result → `wins.jsonl`.
3. **Promotion:** a mistake that repeats 2+ times graduates into the relevant client's `CLAUDE.md` as a hard rule, so the model stops being told and starts being constrained. A win that applies to 2+ clients graduates into `cross-client.md`.
4. `/retrospective` reads the accumulated logs weekly, lints the wiki, and surfaces promotion candidates.

This is how a CLAUDE.md rule earns its place: it almost always starts as a logged mistake here, not as up-front design.

> **Note (public mirror):** the sample entries below are anonymized (`ClientA/B/C`) and carry only the generic engineering lesson, never client-confidential detail.
