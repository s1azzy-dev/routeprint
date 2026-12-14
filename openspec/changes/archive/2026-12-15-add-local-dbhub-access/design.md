# Design

## Context

The 2026-12-14 read-only audit found PostgreSQL 18.6, one login (`postgres`,
superuser), four Routeprint databases allowing PUBLIC CONNECT, 29 base
tables in development's public schema and no RLS there. Compose publishes
5433 on all interfaces. Rails development and tests share the cluster. The
developer confirmed the current dev data is disposable. Treat all records
as private regardless. Recheck the target before rollout.

Use [Development](../../../../docs/DEVELOPMENT.md), [Quality and Security](../../../../docs/QUALITY_SECURITY.md)
and [ADR 0011](../../../../docs/adr/0011-local-agent-database-access.md). No
active catalog change owns this integration.

## Goals / Non-Goals

A fresh checkout should need one explicit local setup, then ordinary reads
through Codex without ad hoc Rails scripts. A repeatable setup must also
work on a populated volume. Keep normal Rails work, test runs, other MCP
clients and production independent. Managed client policies may require
extra prompts. Never relax them to pass a smoke test.

## Decisions

### Operator interface

| Proposed command | Contract |
| --- | --- |
| `make dbhub-setup` | Opt in, prepare local schemas, provision credentials and roles, verify, then enable approved tools |
| `make dbhub-doctor` | Read-only checks of target, policy, permissions, versions, tool names and freshness, with a repair hint |
| `make dbhub-sync` | Reapply the manifest after schema changes for an already enabled installation |
| `make dbhub-verify` | Exercise both direct SQL and MCP in an isolated disposable Compose project |
| `make dbhub-rotate` | Explicitly replace tool credentials and invalidate old sessions |
| `make dbhub-disable` | Stop tool processes, disable logins, terminate their sessions and remove local activation |
| `make dbhub-rebuild-dev` | Explicit operator-only fallback for recreating the disposable development primary and reconciling its access |

Setup is the only activation path. Doctor must be safe while disabled.
No SQL, arbitrary shell, DSN, Compose file or environment override arguments
on routinely approved targets. Keep setup, sync, rotation and disable under
operator control. Re-running setup should need no manual SQL.

### Runtime and portability

- Use the existing Compose database and a dedicated local Compose overlay
  for DBHub. Limit the base DB port to loopback, retaining host port 5433.
  Check existing devcontainer and host clients. Attach DBHub to an internal
  DB network with no published ports or external route. Keep Rails egress
  for reference downloads. Do not mount Docker socket, checkout or home.
- Pin a reviewed DBHub release (evaluate 2.2.0) by verified image digest.
  Verify amd64 and arm64 manifests or document a tested emulation fallback.
  Use a non-root process, minimal filesystem, dropped capabilities, no
  privilege escalation and bounded memory. Check startup without telemetry,
  Web UI or external downloads. Bind secrets and config read-only.
- Register project-scoped local STDIO launchers for dev read, test read,
  dev write and test write. Use one fixed source and one credential per
  process. Start on demand with `docker compose run --rm -T --no-deps`.
  No setup, image pull, database creation or automatic fallback at MCP startup.
  Keep stdout protocol-only. Resolve paths from the project, support spaces
  and independent checkouts, and test reconnect after container replacement.
- Provide project config in `.codex/config.toml` plus a portable launcher
  template for other clients. Keep the servers optional. When disabled,
  return a short setup hint on use without disrupting ordinary sessions.
  Verify actual tool discovery on a fresh trusted Codex thread. Never edit
  the user's global policy automatically.

### Provisioning and drift

1. Preflight the local Docker context, effective Compose project, service,
   volume and DB identities. Derive the target from this checkout. Reject
   remote contexts, overrides, unrelated volumes, unexpected ownership,
   production profiles and unsafe paths before privileged work. First
   enrollment records local project and cluster identity outside Git.
2. Start the intended DB, wait for health, then prepare development and
   test (including Rails queue schemas) via existing container commands.
   Ordinary setup never resets or reseeds. Record prior authentication
   settings and shared ACLs for rollback, even on a disposable volume.
3. Use a short-lived provisioning job and versioned SQL under
   `ops/dbhub/`. Keep its administrative connection private to setup.
   Serialize reconciliation. Use per-database transactions, stop on errors,
   and keep agent logins disabled until all checks pass. On partial failure
   report the failed step, close sessions and allow an idempotent retry.
   An init-only script misses existing Docker volumes.
4. Maintain four dedicated non-owner logins. Scope their HBA entries by
   role, database and client network with SCRAM and explicit rejection for
   every other target and connection path. Check order before existing
   broad rules, preserve other clients and test reload and restart. PUBLIC
   CONNECT and TEMP defaults require effective privilege checks. Revoke
   PUBLIC TEMP on opted-in primaries only after recording prior ACLs and
   preserving intended application privileges. Check PUBLIC schema CREATE,
   routines, memberships and default grants. Never give these logins
   privileged group memberships or object ownership.
5. Assign explicit column grants from a reviewed manifest. Revoke stale
   grants on managed roles. Do not grant whole schemas, future tables or
   future columns. Fail on unexpected ownership, dangerous drift or removed
   required columns. Avoid new application schema objects. Read DDL through
   the checked-in dumps and bounded live catalog metadata. Verify Rails
   dumps stay byte-clean. If local views become necessary, resolve dump and
   restore isolation before adding them.
6. On opted-in checkouts, hook successful preparation, migrations and test
   schema rebuilds to reconciliation or a guarded repair step. Account for
   `db:prepare` in Make, Compose and `maintain_test_schema!` in RSpec.
   When schema versions or privileges drift, block affected tools until
   sync succeeds. Keep privileged jobs separate from web and test processes.
   Do not run reconciliation concurrently with an active test suite.

For the optional rebuild, show the selected database and impact first.
Quiesce development clients and check for outstanding jobs that reference
the old data. Refuse an inconsistent rebuild. Recreate only the verified
development primary through database-specific Rails tasks and reapply its
manifest. Preserve queues, test and volumes. Never use a cluster-wide reset.
Account creation and catalog imports remain separate from DBHub setup.

### Read and write contract

| Login | Allowed surface | Client approval |
| --- | --- | --- |
| `agent_dev_ro` | Restricted SELECT, metadata, diagnostics and plain EXPLAIN in `routeprint_development` | Pre-approve verified reads |
| `agent_test_ro` | Equivalent reads in `routeprint_test` | Pre-approve verified reads |
| `agent_dev_rw` | Reviewed reference-data DML in development | Prompt per change |
| `agent_test_rw` | Scoped synthetic fixture DML in test | Auto only for named fixture insert/update, prompt for delete and ad hoc DML |

- Start reads with explicit public fields for countries, names, airports,
  places, approved catalog carriers and codes. Restrict mixed-visibility
  tables through safe projections or omit them until isolation is proven.
  For imports allow run IDs, source keys, statuses, counts, timestamps,
  stages and error codes. Exclude free text, URLs, arguments, payloads and
  initiator identity. Exclude private and auth tables entirely. Use safe
  aggregate diagnostics only where the underlying grants permit them.
- Expose `search_objects`, read-only `execute_sql`, plain `explain_sql`
  and parameterized diagnostics for catalog counts, airport/airline lookup,
  missing zones, import status and grouped failures. Obtain table DDL from
  `db/structure.sql` and `db/queue_structure.sql` without DB login. For
  live differences report columns, types, keys, constraints and index
  definitions with a source label. Omit sensitive defaults and comments.
- Enforce read-only transactions and least privilege together. Limit results
  to 100 rows per tool, bound bytes as well as tokens, set a 5 s statement
  budget, 1 s lock budget and idle transaction limits. Check client timeouts,
  pool reuse, metadata tools, large single values, multi-statement input,
  EXPLAIN ANALYZE, side effects and PostGIS queries on the pinned version.
  If built-ins cannot enforce a limit, expose a constrained alternative.
- Start writes with explicit column grants and typed, single-row operations
  for local place-name corrections and synthetic test place names. Check
  locale, nonblank names, uniqueness, known foreign keys and fixture identity.
  Keep protected application workflows in Rails. No write permission on
  users, flights, roles, secrets, source links or import records.
- Preview target database, operation, keys, expected versions, counts
  and sanitized changes. Bind approval to these exact inputs. Use atomic
  conditional DML with expected versions, unique keys and safe RETURNING.
  Require a fresh preview on conflict. For ad hoc or multi-row SQL, use
  an explicitly reviewed one-shot transaction through a restricted runner
  with parameter binding, statement restrictions, affected-row checks and
  rollback before commit on mismatch. Default to one row, require explicit
  scope for batches. Never expose a general auto-approved writer or assume
  a result limit caps affected rows. Never blindly retry uncertain commits.
- Keep automatic test writes isolated from Rails fixtures and active RSpec
  runs. Use an owned synthetic fixture namespace with a verifiable predicate.
  If separation cannot be enforced, leave automation off until it can.
  Do not auto-approve a general test SQL tool capable of DELETE.

### Secrets, approvals and audit

- Generate separate random credentials on first setup. Store in a private,
  project-specific state directory outside the checkout with owner-only
  permissions. Use per-service Compose secret mounts and protected runtime
  config. Never print secrets in argv, tracked TOML, Compose rendering,
  logs, errors or CI. Avoid inline passwords in logged SQL. Handle missing
  secrets through explicit recovery or rotation. Do not silently regenerate.
- Configure Codex with an explicit tool allowlist and default `prompt`.
  Override only verified read tools and bounded synthetic test operations
  with `approve`. Confirm actual names and argument visibility using MCP
  discovery. Hide unsupported built-ins. Block writes if approval or
  preview cannot be enforced. Settings for one client do not bind others.
- Review broad Make and Docker permissions, mutable wrappers, Rails runner,
  direct SQL, database admin paths and secret file access. Project rules
  cannot establish a sandbox against someone controlling Docker. Require
  explicit approval for alternate privileged paths. Identify global rules
  needing owner action and report residual exposure. Keep privileged code
  and policy outside unreviewed agent edits where feasible.
- Treat SQL output as untrusted model input. Keep a bounded local audit of
  environment, tool, time, outcome, duration and row count. Exclude query
  text, literals, parameters, result bodies and sensitive errors. Verify
  server-side logs and request traces with synthetic canaries.

## Risks / Trade-offs

DBHub handles SQL and schema discovery without starting Rails. A Make-only
client needs more shell approvals for varied queries. A custom MCP server
adds protocol and maintenance work. Use a small guard around a specific
operation only where the pinned release lacks a required control.

A restricted login reduces accidents and exposure through DBHub. It cannot
confine an agent that also has unrestricted shell, admin credentials or
Docker control. Application role separation beyond this local integration
needs separate review. Never copy production data into an agent-readable DB.

## Migration Plan

Ship read-only capability first, verify direct negative tests and Codex
behavior, then enable the writer profiles separately. Run the full lifecycle
in a disposable project before trying a populated checkout. Keep CI tests
on synthetic data. On rollback disable logins, terminate only matching
sessions, stop launchers and restore managed HBA and ACL changes from the
recorded baseline after checking for intervening edits. Remove local secrets
only after successful revocation. Keep application volumes and data intact.

## References

[DBHub tools](https://dbhub.ai/tools/custom-tools) ·
[DBHub read restrictions](https://dbhub.ai/config/read-only-mode) ·
[Codex MCP permissions](https://learn.chatgpt.com/docs/extend/mcp) ·
[PostgreSQL privileges](https://www.postgresql.org/docs/18/ddl-priv.html) ·
[HBA matching](https://www.postgresql.org/docs/18/auth-pg-hba-conf.html) ·
[Compose secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
