## Why
A worker crash after item completion can strand a run. Manual closure requires operator intervention.

## What Changes
- Schedule independent aggregation and stale item checks.
- Remove manual closure and inline aggregation.

## Capabilities
### Modified Capabilities
- `reference-import-execution`: separate scheduled tasks.
- `admin-imports-ui`: remove manual closure.

## Impact
Solid Queue scheduler required in development and production. No schema changes.
