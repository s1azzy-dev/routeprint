# ADR 0011: Local agent database access

- Status: Accepted
- Decided: 2026-12-15
- Scope: Access by development tools to local PostgreSQL data and metadata.

## Context

The local Rails stack uses a privileged database login for setup and
development. Handing that identity to a conversational tool exposes every
local database and makes ordinary inspection as powerful as administration.
Query results can become model input even when the server runs locally.

## Decision

Use DBHub as a local, on-demand MCP adapter over STDIO. Keep its lifecycle
independent from the deployed application. PostgreSQL enforces database and
object privileges for separate reader and writer identities in development
and test. An explicit local provisioning path owns their lifecycle. Agent
connections never receive the provisioning identity.

Client approvals narrow the available operations further. Routine reads use
reviewed projections. Development changes and deletion require explicit
consent. Application-owned business actions continue through Rails policies
and interactors. Schema changes stay in migrations.

## Alternatives

Make and the existing Rails console remain useful for operators. Routine
inspection through that path couples data access to broad process privileges.
A bespoke MCP server would require us to maintain discovery, transport and
query handling. DBHub lets the project own the access policy independently
of those mechanics.

## Consequences

The database permission boundary survives a change of MCP client. Approval
dialogs are client-specific. Local Docker administrators and processes with
access to the application credentials remain trusted. Restricting those
alternate paths is necessary before claiming isolation of the whole agent.
Production, private raw records and queue payloads stay outside this boundary.
