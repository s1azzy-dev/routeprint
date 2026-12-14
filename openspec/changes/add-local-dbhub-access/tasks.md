# Tasks

Start with [scope](proposal.md), [design](design.md), [acceptance scenarios](specs/local-database-access/spec.md)
and [proposed ADR 0011](../../../docs/adr/0011-local-agent-database-access.md).
Use the Routeprint apply workflow in a separate implementation session.
Run each new failing case before its minimal fix, then rerun the same case.
If a technical finding changes the agreed behavior, update the plan before
continuing. The current development data is disposable. Ordinary setup
must still be safe to repeat.

### Implementation handoff

| Item | State |
| --- | --- |
| Task and type | Portable DBHub integration for local PostgreSQL, infrastructure and security |
| SDD and change | Level 3, `add-local-dbhub-access`, proposed ADR 0011 |
| Behavior and risk | New tooling and database permissions, high risk, no product behavior change |
| Authorization | Direction confirmed. This session covers planning only. Start implementation on explicit request. |
| Context | Normal. Context Map rows for tooling, permissions, database and security. |
| Already reviewed | Development, Quality and Security, Foundations, bootstrap spec, Compose, Makefile, Rails DB settings, SQL dumps, Codex project rules and config |
| Reuse | Recheck Git state and effective local permissions. Skip unrelated feature specs and avoid reading real records. |
| Verification | Red tests required. Start at 1.2, finish with 5.4. No live setup or runtime tests during planning. |
| Done | Repeatable setup, verified isolation and approval matrix, recovery rehearsal, green gates and reviewed documentation |

## 1. Prove the boundary on a disposable stack

- [ ] 1.1 Read the current Compose files, Make targets, Rails database and test setup, Codex config and effective approval rules. Record the access matrix and current bypass paths without logging secrets.
- [ ] 1.2 Add failing cases to `spec/tooling/dbhub_configuration_spec.rb` for dev-only scope, deterministic image, no production references, loopback DB binding, isolated STDIO and no secret in tracked files or image context. Run `make agent-rspec SPEC=spec/tooling/dbhub_configuration_spec.rb`.
- [ ] 1.3 Add the minimum Compose overlay and launcher under `ops/dbhub/`. Verify the pinned manifest on supported platforms, non-root operation and protocol-only stdout. Rerun 1.2.
- [ ] 1.4 Build `make dbhub-verify` around a uniquely named, isolated Compose project with disposable volumes, no shared host ports, a decoy DB and synthetic data. Reject collisions and clean up only resources created by this run. Verify MCP initialization, tool discovery and shutdown on the real pinned image.

## 2. Automate provisioning and recovery

- [ ] 2.1 Write failing integration cases for fresh setup, an existing populated volume, repeat runs, concurrent setup, wrong project, remote context, conflicting roles and interrupted setup. Run the new verification target.
- [ ] 2.2 Implement `make dbhub-setup` with preflight, local schema preparation, project-specific secrets, serialization, versioned grants and role-specific connection rules. Provision the four identities with writers disabled until phase 4. Rerun 2.1.
- [ ] 2.3 Prove the connection and privilege matrix directly with each login before relying on MCP. Cover both queues, maintenance DBs, decoy, cross-environment access, inherited grants, TEMP, DDL, role switches and privileged functions. Correct least-privilege gaps and rerun.
- [ ] 2.4 Fail on schema and permission drift, then implement `make dbhub-doctor`, `make dbhub-sync` and opted-in repair after Rails schema preparation. Recreate test tables, rerun setup and verify grants, clean SQL dumps and no access to new columns.
- [ ] 2.5 Test credential loss, old open sessions, failed rotation and disable/re-enable. Implement `make dbhub-rotate` and `make dbhub-disable`. Verify old credentials and live sessions are revoked while app access survives.
- [ ] 2.6 Test the separate operator-only `make dbhub-rebuild-dev` on a disposable stack. Fail on the wrong target or pending work. Verify normal setup never invokes it and test, queues and volumes survive.

## 3. Deliver independently useful read access

- [ ] 3.1 Add failing cases for schema inspection, DDL source labels, PostGIS EXPLAIN, aggregate diagnostics, column limits and sensitive data canaries. Include request errors, logs, result size, multi-statement input and pool reuse.
- [ ] 3.2 Implement the reviewed read grants, DBHub tool templates and bounded named queries from the design. Prove the 100-row, byte, 5-second statement and 1-second lock limits in `make dbhub-verify`.
- [ ] 3.3 Add project-scoped Codex STDIO entries with exact discovered tool names, explicit allowlists and prompt-by-default policy. Verify repeated approved reads on a fresh trusted thread, missing secrets, unavailable Docker and reconnect.
- [ ] 3.4 Review `.codex/rules/`, broad user-level approvals, Docker, direct SQL and Rails fallback paths. Test that routine inspection cannot invoke privileged setup. Document residual operator permissions and any global rule changes requiring the owner.

## 4. Add controlled writes

- [ ] 4.1 Add failing transaction and MCP tests for stale previews, changed parameters, extra rows, denied approval, protected tables, duplicate execution and interrupted commits.
- [ ] 4.2 Implement reviewed development corrections and bounded test fixture insert/update tools. Bind updates to exact row versions. Require confirmation for all dev writes and every deletion. Rerun 4.1 with direct and MCP clients.
- [ ] 4.3 Prove approved ad hoc SQL via a restricted single-use transaction, with preview, affected-row checks and rollback. Block schema changes and general automatic DML. Keep unverified paths disabled.
- [ ] 4.4 Enable writer endpoints separately. Confirm actual Codex approval prompts with a synthetic record, verify cancellation leaves it untouched and check that logs contain only safe operation metadata.

## 5. Verify the complete developer experience

- [ ] 5.1 Run the lifecycle from a clean checkout and a populated disposable volume. Repeat from another path, verify a database restart and rehearse rollback. Confirm no dependency on a global MCP installation or private config copied from another machine.
- [ ] 5.2 Add isolated verification to CI with synthetic credentials. Verify the ordinary Rails stack, devcontainer, tests and production build still work without enabling DBHub.
- [ ] 5.3 Document setup, trust, permissions, troubleshooting, reset impact and rollback in README, Development, Context Map and Quality and Security. Update CHANGES, resolve the TODO link before archive and mark the ADR accepted only after adoption.
- [ ] 5.4 Run `make dbhub-verify`, the tooling spec, `make harness-check`, `make security`, `make verify`, `bin/openspec validate --all --strict` and `git diff --check`. Record outcomes and outstanding platform limitations.

## Workflow follow-up

Verify against the delta, synchronize the baseline and archive only after
implementation and review. Keep the active proposal until then.
