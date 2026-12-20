## Context
Item processing commits independently of aggregation.

## Goals / Non-Goals
Keep worker ownership checks out of aggregation. No cancellation or automatic retry.

## Decisions
Use recurring jobs with idempotent row-locked transitions. Age queued items from creation and running items from start. Skip claimed items. Use the existing per-source active run constraint.

## Risks / Trade-offs
Scheduling latency delays reuse of a source. Queue backlog may expire queued work. A retained claim delays cleanup. Roll back by restoring the previous workers and schedule together.
