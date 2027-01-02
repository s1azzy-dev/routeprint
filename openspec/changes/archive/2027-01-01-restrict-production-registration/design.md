# Design

## Context

[Launch plan](../../../../docs/PRODUCTION_CHECKLIST.md) and
[auth contract](../../../specs/auth-foundation/spec.md) govern this change.
The form posts to RegistrationsController. Auth::RegisterUser persists the
account and identity together. The controller issues a session on success.

## Goals / Non-Goals

**Goals** — one production signup, generic closed response, server-derived
initial role. Preserve validation for the eligible address and current
non-production registration. Keep the existing role checks on admin routes.

**Non-Goals** — mailbox verification, password recovery, changes to existing
roles, guest data, infrastructure or database schema. No ADR is required.

## Decisions

- Load production settings once via ApplicationConfig. Use EmailNormalizer
  on the candidate, single REGISTRATION_EMAIL and comma-separated ADMIN_EMAILS
  entries. Ignore empty entries. Never match two absent values. No wildcards.
- Check eligibility before credential validation, including direct POSTs with
  missing password fields. Use the same server policy at the account creation
  boundary. A hidden form alone would leave direct requests unguarded.
- Keep the existing transaction. Recheck account existence inside it. Serialize
  first-account creation across processes using a transaction-scoped PostgreSQL
  lock with a stable key shared by all production sign-ups. The unique email
  index alone covers identical addresses but misses overlapping deployments
  with different settings. Check eligibility again after acquiring the lock.
  Do not hold it during session issuance. Keep normal sign-in unaffected.
- Map closed registration to the existing localized form error with HTTP 422.
  Keep CSRF, authenticated redirects and throttling. Never trust submitted
  roles or send configuration through Inertia. Keep the existing feedback
  for an eligible address with invalid credentials.

## Risks / Trade-offs

An email match proves no mailbox ownership. Before exposing production,
resolve first-signup protection in the launch plan. Test with synthetic
addresses and inspect responses and logs for server-only values. Close
registration at the edge before reverting to a build with open registration.
Changing settings cannot revoke stored admin privileges. Verify persisted
roles independently during rollback.
