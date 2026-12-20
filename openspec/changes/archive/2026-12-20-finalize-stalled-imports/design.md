## Context

Claim locks end before the processor runs. Age does not prove a worker has stopped.

## Goals / Non-Goals

Allow safe manual closure and normal restart. Avoid leases, polling, automatic recovery and new tables.

## Decisions

Measure queued age from creation and running age from start, falling back to creation. Use a shared PostgreSQL session advisory lock per run across claim, processing and completion on the worker connection. Try an exclusive transaction lock before taking the run row lock on submission. Late workers wait until commit and recheck item state. Reuse RecoverRun and FinalizeRun. Restrict confirmed posts to administrator sessions and configured catalog sources. Log actor, run, source, timestamp and outcome.

## Risks / Trade-offs

Use direct PostgreSQL sessions. Drain old workers before enabling the action during rollout. Roll back the action before reverting workers. The check proves participation in this lock protocol, not queue age or process health.
