# Proposal

## Why

The single-owner launch needs a public guest map without open account creation.
Current password registration accepts any valid email and creates members.

## What Changes

- **BREAKING** Limit production sign-up to one configured address on an empty installation. Deny unset configuration, other addresses and subsequent registrations uniformly.
- Assign the initial role from the server's admin list at creation only.
- Preserve development and test defaults, guest access and existing sign-in.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `auth-foundation` — production registration eligibility, denial feedback and initial role.

## Impact

Level 2. Changes Rails configuration, registration and localized feedback.
Existing roles and password identities suffice. No ADR, schema change,
dependency or session redesign is needed. SMTP, reset availability, shared
rate limits and proxy configuration remain separate work.

Assume one fresh production installation. Verify concurrent sign-ups and
failure paths. Email matching cannot authenticate the first claimant.
Before deployment, decide how to limit the first registration to the operator.
