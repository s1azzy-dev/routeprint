# Design

## Context

Replace the single-owner sign-up path in `auth-foundation` following
`docs/PRODUCTION_CHECKLIST.md`. An address allowlist exposes an unverified
admin signup to the internet.

## Goals / Non-Goals

Close production registration at routing time. Preserve ordinary local
members, existing accounts, sessions and reset behavior. Keep the bootstrap
available only to operators. No schema changes or new service, hence no ADR.

## Decisions

- Draw registration only in development and test. Derive the Inertia link
  from route availability. Hide the entire prompt when the URL is absent.
- Compose the existing member registration interactor inside a first-admin
  transaction. Serialize the empty-table check and insertion against concurrent
  writers. Only grant the role to the newly returned user. This avoids a
  role parameter in public input and avoids inheriting validation internals.
- Keep terminal input and fixed messages in Rake. Require an interactive
  terminal and suppress echo for all fields. Use a local Make target for a
  fixed Kamal interactive command against the running primary container.
  Avoid credentials in command strings, environment and output.

## Risks / Trade-offs

A trusted terminal and host are prerequisites. Verify rejection, interruption,
concurrent calls and rollback with synthetic data. Test a production boot
without a live host and defer the real SSH rehearsal until provisioning.
Remove legacy settings before reverting to a build that reads them. Block
sign-up at the proxy before rolling back to any open-registration build.
