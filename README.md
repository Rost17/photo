# Claude Code — multi-client automation workspace (sanitized public mirror)

This is a **sanitized public mirror** of the real Claude Code workspace I (Rostyslav Khomyak) use day to day to run automation work across several clients. The private original holds live client data, so this copy has client names, directories, and domains genericized (`ClientA`, `ClientB`, …) and all secrets and incident specifics stripped. **The structure, rules, skills, hooks, and self-learning loop are real and unedited except for those redactions.**

## What this shows

I don't paste prompts into a chat window and copy results out. Claude Code is the environment the work happens in: a terminal workspace with a layered `CLAUDE.md`, custom skills, hooks, a file-based memory, and a self-learning loop that turns repeated mistakes into hard rules.

## Layout

```
CLAUDE.md                     # root instructions: routing, core behaviors, hard rules, git/security
_workspace/
  wiki/                       # Obsidian LLM wiki: interlinked entity/concept pages (the reference layer)
  rules/                      # imported operating rules (self-learning, API standards, comms style)
  patterns/                   # the self-learning loop: mistakes.jsonl, wins.jsonl, cross-client.md
  memory/MEMORY.md            # one-line index over a file-based persistent memory (~100 facts)
.claude/
  skills/                     # custom skills (end-session, safe-clone, grill-me, voice)
  hooks/                      # session hooks (skill recommender, audit nudge, voice)
```

## How the CLAUDE.md got to its current state

It started as a routing file to keep clients isolated and grew into about a dozen sections. **Most of its rules are scar tissue, not up-front design** — they exist because I watched the model make the same mistake twice. The path is deliberate: a correction gets logged to `_workspace/patterns/mistakes.jsonl`; when a mistake repeats, it graduates into `CLAUDE.md` (or a client's own `CLAUDE.md`) as a hard rule, so the model is constrained instead of merely told. See `_workspace/patterns/README.md` for the loop, and `_workspace/rules/self-learning.md` for the promotion rules.

A few representative rules that earned their place this way:
- **Per-occurrence git approval.** Every commit and every push needs explicit OK; "push" never means "push everything." (Git Workflow section.)
- **The model never computes the current date itself.** Agents kept defaulting to their training-cutoff date and silently breaking calendar lookups, so the date is now pinned in the prompt or computed in code.
- **Thresholds flag candidates, never verdicts.** No destructive cleanup action from a line-count/age heuristic without reading the flagged item in scope first.

## The Obsidian LLM wiki (the reference layer)

`_workspace/wiki/` is a persistent, interlinked knowledge base the model generates and consumes, stored as an **Obsidian vault** so it's browsable as a graph (based on the Karpathy "LLM wiki" pattern). One page per service (`entities/`), plus cross-cutting `concepts/`, tied together by `related:` frontmatter and relative links. See `_workspace/wiki/index.md`.

Why it earns its place alongside `patterns/` and `memory/`:
- **Knowledge compounds.** Durable lessons get written back, so the next session starts from the synthesized conclusion instead of re-deriving it or re-hitting the same gotcha.
- **Consolidation over scatter.** A service's API essentials, gotchas, anti-patterns, and per-client usage live on one page, not spread across old chats.
- **The graph is the point.** A platform gotcha links to the concept that explains it; backlinks show every place a concept is used. The model follows these links like code references, pulling in exactly the adjacent context it needs.
- **Three distinct memories.** `patterns/` is the raw event log; `memory/` is atomic facts; the **wiki is the curated reference** you actually consult.
- **A human can inspect it.** Open the vault in Obsidian and see, in plain language and as a graph, what the system knows — without reading code or prompts.

## Skills vs hooks vs memory (the division of labor)

- **Skills** (`.claude/skills/`) — procedural knowledge: a repeatable method the model follows on demand (e.g. `safe-clone` quarantines and scans any external repo before it enters the workspace; `end-session` runs a retrospective and writes a handoff to disk).
- **Hooks** (`.claude/hooks/`) — deterministic automation the harness runs, not the model: a first-message skill recommender, a 30-day workspace-audit nudge, voice notifications.
- **Memory** (`_workspace/memory/`) — durable facts that survive across sessions, indexed by `MEMORY.md`.

## What's redacted

Client names → `ClientA/B/C`; real domains and CRM org/account IDs removed; the `patterns/` and `memory/` files here are anonymized samples that show the schema and the loop, not the live logs; `upwork-reply` and other personal/job-search tooling are omitted. No `.env`, keys, or credentials have ever lived in this tree.
