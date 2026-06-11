---
title: Wiki Index
type: index
created: 2026-04-01
updated: 2026-06-11
related: []
---

# Knowledge Wiki — master catalog

An LLM-generated, LLM-consumed knowledge base for the workspace. A persistent, interlinked set of markdown files, stored as an **Obsidian vault** so the whole thing is browsable as a graph. Based on the Karpathy "LLM wiki" pattern. **Read this index first** at the start of any task that touches a known service.

> **Note (public mirror):** the entity/concept pages here are anonymized demonstrators built from public platform knowledge. Client-usage sections use `ClientA/B/C`. The real vault has ~8 entity pages and ~4 concept pages.

## Why a wiki, and not just chat history or flat notes

- **Knowledge compounds instead of evaporating.** Every session that learns something durable writes it back here, so the next session starts from the synthesized conclusion instead of re-deriving it or re-hitting the same gotcha.
- **Consolidation beats scatter.** One page per service collects API essentials, working patterns, anti-patterns, gotchas, and per-client usage in one place — instead of being spread across dozens of old conversations I can't search.
- **The graph is the point.** In Obsidian, `related:` frontmatter and in-body links become edges. A gotcha on one platform links to the cross-cutting concept that explains it; backlinks show everywhere a concept is used. The model follows these links the way it follows code references — pulling in exactly the adjacent context it needs.
- **It separates three kinds of memory.** `patterns/` is the raw event log (what happened). `memory/` is atomic facts (one fact per file). The **wiki is the synthesized reference layer** — curated, readable, the thing you actually consult.
- **A human can inspect it.** Open the vault in Obsidian and you can see, in plain language and as a graph, what the system "knows" — no need to read code or prompts to audit it.

## Structure

- **Entity pages** (`entities/`) — one page per service/platform. API essentials, patterns, anti-patterns, gotchas, client usage.
- **Concept pages** (`concepts/`) — cross-cutting knowledge that spans multiple services.
- **Synthesis pages** (`synthesis/`) — filed answers from complex one-off analyses worth keeping.
- **Log** (`log.md`) — chronological record of what was added/changed and why.

## Catalog

### Entities
- [Make (automation platform)](entities/make-automation-platform.md) — scenario building, IML gotchas, webhook validation

### Concepts
- [Idempotent webhook processing](concepts/idempotent-webhook-processing.md) — dedup keys, at-least-once delivery, safe retries

## Conventions
- YAML frontmatter on every page: `title`, `type`, `created`, `updated`, `related` (list of related page slugs — these draw the graph edges).
- Relative markdown links in the body (portable; also render in Obsidian).
- **No client secrets in any wiki page.**
