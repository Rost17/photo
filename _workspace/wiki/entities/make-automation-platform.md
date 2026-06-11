---
title: Make (automation platform)
type: entity
created: 2026-04-03
updated: 2026-06-11
related: [idempotent-webhook-processing]
---

# Make (automation platform)

No-code/low-code automation platform (scenarios = visual flows of modules connected by routes). Used as the data/integration layer behind several client automations.

## Essentials
- A **scenario** is a graph of **modules**; data flows along **routes**. Triggers can be instant (webhook) or scheduled (polling).
- **IML** (Make's expression language) handles inline transforms inside module fields.
- Webhooks have a paired **webhook-response** module for synchronous request/response rigs — useful for validating a flow end to end.

## Patterns
- For request/response testing, build a throwaway **webhook → ... → webhook-response** rig and assert on the returned payload. Fastest way to validate IML and mapping without touching the real downstream system.
- Prefer **instant (webhook) triggers** over scheduled polling for production flows that must react quickly (see [idempotent webhook processing](../concepts/idempotent-webhook-processing.md)).

## Gotchas (hard-won)
- **No `and()` / `or()` functions in IML.** Nest `if()` calls or precompute booleans into a SetVariable; the obvious logical functions don't exist.
- **Quoted IML inside a JSON body breaks the JSON.** When building a raw JSON request body, precompute the value in a SetVariable and reference it, rather than embedding a quoted IML expression in the body string.
- **`map()` filter values are type-strict and want strings.** `map(array; value; field; "85")` — the id must be quoted. Many APIs return numeric ids as strings, so an unquoted number silently fails the match and falls through to the default branch.

## Client usage
- ClientA — booking/CRM sync data layer behind an AI setter.
- ClientB — multi-scenario lead routing + CRM field writes.
