# Self-Learning System

## On Every Task Completion

After completing a significant task, evaluate:

1. **Did the user correct me?** → Log to `_workspace/patterns/mistakes.jsonl`
2. **Did something work especially well?** → Log to `_workspace/patterns/wins.jsonl`
3. **Is this pattern reusable across clients?** → Add to `_workspace/patterns/cross-client.md`

### Mistake Log Format (`mistakes.jsonl`)
```json
{"date": "2026-03-30", "client": "ClientA", "task": "API call to CRM", "mistake": "Used wrong API version header", "resolution": "Pin the per-resource version the endpoint requires", "pattern": "Always check the CRM's API version requirements per resource"}
```

### Win Log Format (`wins.jsonl`)
```json
{"date": "2026-03-30", "client": "ClientB", "task": "Chat bot setup", "win": "Used webhook instead of polling", "pattern": "Webhooks are more reliable for production bots"}
```

### Pattern Promotion Rules
- If a mistake repeats **2+ times** → promote to the relevant client's CLAUDE.md as a hard rule
- If a win applies to **2+ clients** → promote to `cross-client.md`
- Run `/retrospective` weekly to analyze accumulated patterns

### Hard Rule — Verify before recommending from threshold heuristics
A mechanical threshold (line count, file age, duplicate count, "looks unused", "looks orphaned") flags **candidates**, never verdicts. Before recommending deletion, archival, or any destructive action from a threshold-driven scan, **read the flagged item in scope** and confirm the finding against context. Origin: a workspace audit once flagged load-bearing configs + KB doc pairs as deletion wins from threshold alone; inspection showed both were still in use. Applies to: any audit/cleanup workflow, the `workspace-audit` skill (baked in as its safety rule #1), `/retrospective` Memory Hygiene, dead-code scans, dependency pruning, "stale file" sweeps.

---

## Knowledge Wiki

The workspace maintains an LLM-generated knowledge wiki at `_workspace/wiki/` — a persistent, interlinked collection of markdown files. Based on the Karpathy LLM Wiki pattern.

### Structure
- **Entity pages** (`wiki/entities/`) — One page per service. Consolidates API essentials, patterns, anti-patterns, gotchas, client usage.
- **Concept pages** (`wiki/concepts/`) — Cross-cutting knowledge synthesis.
- **Synthesis pages** (`wiki/synthesis/`) — Filed answers from complex analyses.
- **Index** (`wiki/index.md`) — Master catalog. Read first.
- **Log** (`wiki/log.md`) — Chronological record.

### Operations

**Ingest** — When learning significant new knowledge:
1. Update the relevant entity/concept page(s)
2. Update `wiki/index.md` if new page created
3. Append to `wiki/log.md`
4. Continue logging to patterns as before

**Query-to-wiki** — Complex analysis valuable beyond this conversation → offer to file to `wiki/synthesis/`

**Lint** — During `/retrospective`, check for contradictions, stale claims, missing pages, knowledge gaps.

### Conventions
- YAML frontmatter: `title`, `type`, `created`, `updated`, `related`
- Relative markdown links (not Obsidian wikilinks)
- No client secrets in wiki pages
