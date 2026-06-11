# Memory Index

> File-based persistent memory. One fact per file, with frontmatter (`name`, `description`, `metadata.type`). This index is loaded each session; one line per memory. Detail lives in the topic files, never here.
>
> **Note (public mirror):** entries below are anonymized examples that show the pattern. The real index holds ~100 facts across `user`, `feedback`, `project`, and `reference` types.

- [User Profile](user_profile.md) — automation engineer, multi-client, CRM + workflow + chat-automation stacks
- [Proactive Preference](feedback_proactive.md) — be proactive, self-learning, ask before assuming
- [Lead With Recommendation](feedback_lead_with_recommendation.md) — at high-stakes decisions, lead with a pick + reasoning, not an unweighted menu
- [No Hardcoded Solutions](feedback_no_hardcoded_solutions.md) — never propose hardcoded dates/IDs as fixes; always find the runtime-computed mechanism
- [LLM Date Blindness](feedback_llm_date_blindness.md) — agents default to training-cutoff date; anchor the date in the prompt or compute server-side
- [Verify Committed State](feedback_invariant_verify_committed_state.md) — run tests against the committed tree, not a dirty working tree; stash first to avoid false-pass
- [Ask Before Commit](feedback_ask_before_commit.md) — every commit needs per-occurrence OK; prior approval doesn't carry forward
- [API Knowledge Base](reference_api_knowledge_base.md) — central API docs; consult before any integration
