## Context

ADR 0003 specifies Solid Queue. Admin navigation and policy checks remain
in the controllers. The active country change retains legacy codes.

## Goals / Non-Goals

Close audit 01–03 without a new ADR, schema, geospatial changes or a general
queue framework. No automatic retries of external provider work.

## Decisions

- A common history presenter supplies paginated copy and rows for the shared
  React table. Flatten known parser versions server-side. Read native Inertia
  flash in the shell to avoid persisting identifiers in shared props.
- Resolve country codes in the admin write transaction. Allow an unchanged
  unlinked legacy code while the catalog is empty. Keep source links intact.
- Use the existing queue database and ID-only jobs. Lock the item before
  checking its status. On enqueue failure close only remaining queued items.
  Reuse finalization for operator recovery of a specific abandoned run.

## Risks / Trade-offs

A time limit could interrupt a healthy long import. Operators must quiesce
workers before manual recovery, record the run ID and start a fresh import
after reviewing failures. Keep terminal history, expose safe error codes and
preserve existing authorization. Drain the queue before rolling back web and
worker together. No data backfill or destructive cleanup.
