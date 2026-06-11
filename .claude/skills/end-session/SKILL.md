---
name: end-session
description: "End-of-session retrospective — extract wins/mistakes, give blunt user-improvement advice, verify git state, surface open loops"
allowed-tools:
  - Read
  - Write
  - Edit
  - Bash
  - Glob
  - Grep
  - AskUserQuestion
---

<objective>
Take maximum profit from a working session by running a deliberate per-session retrospective:

1. Summarize what happened
2. Propose JSONL entries for wins/mistakes (user approves per-item)
3. Propose promotions to cross-client patterns
4. Propose auto-memory updates (feedback + project memories)
5. Give the USER direct, evidence-cited advice on how to prompt/collaborate better
6. Verify git state — report uncommitted/unpushed work; NEVER auto-commit or auto-push
7. Surface open loops + optionally write a handoff breadcrumb for the next session

This is the per-session counterpart to the weekly `/retrospective`. They complement, not duplicate.
</objective>

<context>
**Session state file:** `~/.claude/state/end-session/<session_id>.json` — written by the `SessionStart` hook. Contains `{session_id, started_at, head_sha_at_start, cwd, edits_count, nudged}`. Read this first.

**Knowledge base paths** (workspace-relative — only valid when running inside the unified workspace root):

- Wins: `_workspace/patterns/wins.jsonl`
  Schema: `{date, client, task, win, pattern}`
- Mistakes: `_workspace/patterns/mistakes.jsonl`
  Schema: `{date, client, task, mistake, resolution, pattern}`
- Cross-client patterns: `_workspace/patterns/cross-client.md` (organized by domain section)
- Rules: `_workspace/rules/self-learning.md`

**Auto-memory** (any cwd):
- Index: `~/.claude/projects/-home-rost-Automation-Clients-Projects/memory/MEMORY.md`
- Memory files: same directory, one `.md` per memory, YAML frontmatter (`name`, `description`, `metadata.type`)

**Handoff breadcrumb:** `~/.claude/state/end-session/last-session-handoff.md` — overwritten each run; surfaced by `SessionStart` hook on next session if <7 days old.

**Hard rules** (from existing feedback memories, do NOT violate):
- Never auto-commit (`feedback_ask_before_commit.md`)
- Never auto-push (`feedback_never_push_without_permission.md`)
- Never `Bash echo >>` to write files — use native `Write`/`Edit` only
- "Direct + evidence-cited" tone for user-advice section — cite turn numbers, file paths, or quoted user messages
</context>

<process>

## Phase 1 — Gather session facts (silent, no user prompts yet)

1. Read session state file: `~/.claude/state/end-session/<session_id>.json`. If missing (rare — pre-hook session), fall back to: `started_at = 60 minutes ago`, `head_sha_at_start = git log --since="60 minutes ago" -n1 --format=%H~1`.

2. Run in parallel via Bash:
   - `git status --porcelain` in cwd and any nested `.git` dirs (look at top-level only — no deep recursion).
   - `git log <head_sha_at_start>..HEAD --pretty=format:'%h %s'` — commits this session.
   - `git log --branches --not --remotes --pretty=format:'%h %s %d' --max-count=20` — unpushed commits.
   - `git diff --name-only <head_sha_at_start> HEAD` — files modified this session.
   - `git diff --name-only` — currently uncommitted files.

3. Skim the conversation transcript (you already have it in context — no need to read disk):
   - **Corrections received**: user said "no", "don't", "stop", "actually", "wrong"; or user explicitly rejected your approach.
   - **Confirmations received**: user said "perfect", "exactly", "yes that's it", "good catch", or accepted without pushback an unusual choice.
   - **Pivots**: moments where tool results forced you to change approach.
   - **Friction points**: places where you asked >2 clarifying questions in a row — that's a signal the user under-specified.
   - **Tool failures**: silent fails, error retries, blocked actions.

4. Detect active client(s):
   - From cwd: `ClientA/`, `ClientB/`, `ClientC/`, or workspace-root if `_workspace/` or no client folder touched.
   - From files modified: any path with `ClientA/`, `ClientB/`, `ClientC/`, `Personal/`.

5. **Idempotency check**: if state file has `last_endsession_at` and it's <30 min ago, ask user "You just ran /end-session — run again anyway? (y/n)" via `AskUserQuestion`. Default NO.

## Phase 2 — Section 1: Session Summary (display only)

Show a concise block:

```
## Session Summary

- Duration: <X minutes>
- Client(s): <list>
- Commits this session: <N> (<list of "shorthash subject" lines>)
- Files modified: <N> (<top 5 paths>)
- Open loops detected: <count from Phase 1 step 3>
- Corrections received: <count> · Confirmations: <count>
```

No user prompt. Just print.

## Phase 3 — Section 2: Wins (propose → user approves → write)

For each confirmation/successful pattern detected, draft a JSONL row:

```json
{"date": "<YYYY-MM-DD>", "client": "<client or 'workspace'>", "task": "<concise task name>", "win": "<what worked>", "pattern": "<the reusable rule extracted>"}
```

**Quality bar:**
- Only propose if there's clear evidence (cite the turn or file).
- Skip wins that are merely "I did the task" — only wins where a *technique* worked.
- Max 5 proposals per session.

Use `AskUserQuestion` with `multiSelect:true` to show all proposed wins. User selects which to log. For approved items, **append to `_workspace/patterns/wins.jsonl`** using `Edit` (append by reading the file and adding lines) — never via `Bash echo >>`.

If running outside the workspace, skip writing and tell the user: "wins.jsonl not reachable from this cwd — paste these into the workspace yourself".

## Phase 4 — Section 3: Mistakes (same flow)

For each correction received, draft:

```json
{"date": "<YYYY-MM-DD>", "client": "<client>", "task": "<task>", "mistake": "<what I got wrong>", "resolution": "<what fixed it>", "pattern": "<reusable rule>"}
```

**Quality bar:**
- Only propose if user explicitly corrected, OR if a tool/test caught the error.
- Don't double-log: if same pattern already in `mistakes.jsonl` recently, mention "this matches existing pattern X — bump frequency only" instead of new entry.
- Max 5 proposals.

Same approval flow as Phase 3.

## Phase 5 — Section 4: Cross-Client Promotion Candidates

Per `_workspace/rules/self-learning.md`: a win applies to 2+ clients → promote to `cross-client.md`. A mistake repeats 2+ times → promote to client's CLAUDE.md as hard rule.

Scan this session's wins/mistakes against the existing `cross-client.md` and per-client CLAUDE.md files. Propose only items that demonstrably apply to ≥2 clients.

Use `AskUserQuestion` with `multiSelect:true`. For approved cross-client items, use `Edit` to add to the relevant section of `cross-client.md`. For approved hard-rule promotions, use `Edit` to add to the appropriate `<client>/.claude/CLAUDE.md`.

## Phase 6 — Section 5: Auto-Memory Updates

Two sub-types:

**a) Feedback memories** (advice for ME — Claude — about how to collaborate with this user):
- Triggered by: user corrected my collaboration style (not just a technical mistake), or confirmed an unusual non-obvious approach.
- Structure per memory protocol: lead with the rule, then `**Why:**` + `**How to apply:**`.
- Example file: `feedback_<short-slug>.md`.

**b) Project memories** (status updates for existing or new projects):
- Triggered by: phase advanced, decision locked in, blocker resolved.
- If an existing memory covers this project, propose `Edit` to update it (don't create dupes — check `MEMORY.md` first).

For each proposed memory, show: target filename + full proposed content (frontmatter + body). User approves per-memory via `AskUserQuestion`. For approved memories:
1. `Write` the memory file
2. `Edit` `MEMORY.md` to add the one-line index entry (or update existing entry if updating)

## Phase 7 — Section 6: Advice for the User (display only — NOT saved)

This is the highest-leverage section. Be direct, evidence-cited, concise. Format:

```
## How you could collaborate with me better next time

1. **<short headline>** — <observation from this session with evidence>. Next time: <specific actionable change>.
   _Evidence: <turn reference, file path, or quoted user message>_

2. ...
```

**Quality bar:**
- Cite specific evidence — turn numbers, files, or short verbatim quotes.
- Frame as actionable changes ("include X up front") not vague critique ("be more specific").
- 2–5 items max. Quality > quantity. If session was smooth, just say "Nothing significant — session was tight."
- Topics to consider: missing context up front, unclear acceptance criteria, scope creep mid-task, ambiguous client routing, redundant prompts that could've been one.

**Do NOT save this section to disk.** It's spoken advice TO the user, not memory ABOUT the user.

## Phase 8 — Section 7: Git State Check (REPORT-ONLY)

Render a table:

```
## Git State Check

### Repo: <path>

Uncommitted files:
- M  path/to/file.md
- ?? new-file.txt

Unpushed commits (ahead of origin):
- abc1234 fix: foo
- def5678 feat: bar

Suggested commands (NOT auto-run):
  git add path/to/file.md && git commit -m "..."
  git push origin <branch>
```

For each repo touched this session, show the same table.

**Filters:**
- Drop noise: `__pycache__/`, `.swp`, `node_modules/`, `.DS_Store`, `*.pyc`.
- Highlight files that look critical: `.claude/CLAUDE.md`, `_workspace/patterns/*`, `_workspace/wiki/*`, `*/.env` (the last with a security warning if uncommitted — but never display the contents).

**Hard rules:**
- Do NOT run `git add`, `git commit`, or `git push`.
- Do NOT stage anything.
- Show suggested commands as text only.

## Phase 9 — Section 8: Open Loops + Optional Breadcrumb

Compile open loops from:
- TODO/FIXME comments added in files modified this session
- Failing tests (if `pytest` or similar was run)
- Half-finished tasks (mention `wip:`, `wait-on-*`, `blocked-on-*` branches)
- User-mentioned "save for later" items
- Subagent dispatches that returned partial results

If list is empty, say "No open loops detected" and skip the breadcrumb offer.

If non-empty, render the list and ask via `AskUserQuestion` (single y/n):
> "Write these to `~/.claude/state/end-session/last-session-handoff.md` so next session surfaces them automatically?"

If yes, **overwrite** the breadcrumb file (do NOT append — only the latest handoff is kept). Format:

```markdown
# Last session handoff — <YYYY-MM-DD HH:MM>

**Active client(s):** <list>
**Branch / repo state:** <branch name>, <N uncommitted files>, <M unpushed commits>

## Open loops

1. <item> — <next concrete step> · <where to resume: file/branch/issue>
2. ...

## Quick resume

- `cd <path>`
- <one-line command to pick up>
```

## Phase 10 — Final Tally

```
## /end-session done

- Logged: <X> wins, <Y> mistakes, <Z> cross-client promotions, <W> memory updates
- Still uncommitted: <A> files across <B> repos
- Still unpushed: <C> commits across <B> repos
- Handoff breadcrumb: <"written" or "skipped">

Next: <if uncommitted/unpushed exists: "review git state above before closing"; else: "you're clean — safe to close">
```

Then update the session state file: set `last_endsession_at = now()` for idempotency check on re-run.

</process>

<runtime_note>
This skill is designed for Claude Code. It depends on:
- The SessionStart hook at `~/.claude/hooks/end-session/session-init.sh` having initialized the state file.
- Access to `AskUserQuestion`, `Write`, `Edit`, `Bash`, `Read`.

If the state file is missing, the skill degrades gracefully (uses a 60-minute fallback window). If running outside the unified workspace, JSONL writes are skipped — sections 2–5 become display-only with copy-paste blocks.

**Never call this skill from a subagent.** It's a top-level user-facing workflow.
</runtime_note>
