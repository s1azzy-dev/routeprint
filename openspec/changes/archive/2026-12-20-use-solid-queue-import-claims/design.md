## Context

Solid Queue stores a per-item concurrency key and records a claim before executing a job. Workers and web share the primary database and use a separate queue database.

## Goals / Non-Goals

Keep the existing delay, admin guard, outcomes and retry behavior. Avoid a custom liveness protocol and unnecessary worker work.

## Decisions

Lock active items in ID order before the run, matching ClaimRunItem. Check matching claimed jobs by class and existing concurrency keys only after confirmation and TTL. A later delivery must lock and recheck the item. Let Solid Queue own stale process cleanup.

## Risks / Trade-offs

A stuck worker can retain its claim. A process that continues writing after losing its claim cannot be fenced by a queue lookup. Restore the queue before attempting closure after an outage. Rollback requires no schema migration.
