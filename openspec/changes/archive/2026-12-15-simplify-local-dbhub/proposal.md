# Proposal

## Why

Level 2. Reduce duplicated MCP code and give every local write the same consent rules.

## What Changes

Use DBHub tools for reads. Replace SQL-shaped write requests and automatic
test mutations with parameterized, explicitly confirmed place-name changes.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- local-database-access — require confirmation even for synthetic test changes.

## Impact

Keep ADR 0011, the pinned image, roles and credential lifecycle. No Rails
schema, production or dependency changes. Assume a trusted local client
with forms. Verify privacy, drift, timeout, denied consent and atomic rollback.
No unresolved choices.
