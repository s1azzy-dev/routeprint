# Design

## Context

Retain ADR 0011 and the local limits in docs/QUALITY_SECURITY.md.

## Goals / Non-Goals

Delegate read execution and MCP transport to the pinned image.
Preserve column grants, isolated networks, credential handling and recovery.

## Decisions

Configure DBHub native execute_sql and explain_sql and declarative named
queries. Keep a narrow filter for SELECT syntax, metadata, result size,
audit and privilege drift. Raw DBHub alone cannot enforce those policies.
Use the bundled MCP SDK for transport and form requests. Only typed
preview_changes and apply_changes reach the writer. Use parameterized
place-name DML, read versions and the existing RSpec lock for test writes.

## Risks / Trade-offs

Losing automatic fixture writes is intentional. Reject missing approval,
conflicts and partial batches, and never retry uncertain commits. Preserve
PostGIS plans and keep literals out of logs. No new ADR or migrations.

## Migration Plan

Verify on an isolated stack, then sync and reopen Codex. Restore the
previous tooling and sync to roll back. No credential rotation needed.
