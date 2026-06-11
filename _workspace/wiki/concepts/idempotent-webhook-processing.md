---
title: Idempotent webhook processing
type: concept
created: 2026-04-15
updated: 2026-06-11
related: [make-automation-platform]
---

# Idempotent webhook processing

Cross-cutting pattern that applies to any webhook-driven flow, regardless of platform.

## The problem
Webhook delivery is **at-least-once**, not exactly-once. Senders retry on timeout or non-2xx, and the same event can arrive two or three times. A naive handler that creates a record or sends a message per delivery produces duplicates: double contacts, double emails, double charges.

## The pattern
- **Derive a dedup key** from something stable in the payload (event id, or a hash of the natural keys). Not the receive time.
- **Check-then-act against that key.** First delivery does the work and records the key; later deliveries with the same key short-circuit to a no-op.
- **Make writes upserts, not blind inserts.** For CRM contacts, prefer the upsert endpoint over create — create paths usually 400 or duplicate when the record already exists from another channel.
- **Respond 2xx fast** once the event is accepted, so the sender stops retrying; do slow work after acknowledging, or hand off to a queue.

## Why it matters here
Several client flows take inbound events from chat platforms and CRMs that all retry. The dedup key plus upsert-by-default is what keeps a retried delivery from creating a second contact or firing a second message.

## See also
- [Make (automation platform)](../entities/make-automation-platform.md) — webhook triggers and the webhook-response validation rig.
