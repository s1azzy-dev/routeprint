# Proposal

## Why

Routine database questions currently require ad hoc Rails scripts running
with the local PostgreSQL superuser. Routeprint needs repeatable, limited
agent access to local development and test data with explicit write controls.

## What Changes

- Make one opt-in setup command provision and verify local DBHub access on
  both existing volumes and clean checkouts. Preserve records by default.
  Allow a separate, explicit rebuild of the disposable development primary.
- Offer bounded SQL reads, schema inspection, query plans and named diagnostics.
  Separate approved reads from writes by environment and operation.
- Keep secrets, private travel history and raw imports outside tool results.
  Require explicit review of development writes and every deletion.
- Provide drift detection, credential rotation and a reversible disable path.

## Capabilities

### New Capabilities

- `local-database-access` covers the developer and agent access contract.

### Modified Capabilities

None. The existing bootstrap and Rails application contracts remain in place.

## Impact

Level 3, high risk. [ADR 0011](../../../../docs/adr/0011-local-agent-database-access.md)
records the durable boundary between PostgreSQL, local tooling and Codex.
Changes touch Compose, Make, PostgreSQL access rules, DBHub configuration,
agent permissions and tooling tests. DBHub is a local development dependency.
No production service, public API, application migrations, new Rails gems,
business data repair or replacement of application authorization is in scope.

Assume Docker Compose, a trusted checkout and the existing Rails/PostGIS
stack. Confirm image platform support, actual MCP tool names, approval
behavior, local role persistence after schema rebuilds and safe failure on
a mismatched target during implementation. A failed safety check must keep
the affected access disabled. This proposal authorizes no live provisioning.
