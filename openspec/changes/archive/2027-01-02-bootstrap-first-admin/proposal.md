# Proposal

## Why

A visitor who knows the configured owner's address can claim the initial
admin role before the owner. Move provisioning behind operator access.

## What Changes

- **BREAKING** Remove production sign-up routes, links and email-based
  registration and role configuration. Keep ordinary local registration.
- Create the first admin interactively from an operator terminal, including
  through a Make command for the running Kamal release.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `auth-foundation` — separate member registration from first admin creation.

## Impact

Level 2, high risk. Verify input privacy, concurrent execution, rollback,
existing users and guest sign-in. Assume a trusted terminal and SSH access.
No new dependency, persistence model or ADR. No password recovery changes,
production provisioning, role editor or promotion of existing accounts.
The real host and deploy configuration are pending.
