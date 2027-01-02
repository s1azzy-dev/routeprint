# Tasks

## 1. Prove the boundary

- [x] 1.1 Add failing request coverage for normalized admin and member registration, role injection, absent configuration, wrong email, duplicates, suspended accounts and invalid passwords. Check localized errors, private props, cookies and persisted counts.
- [x] 1.2 Exercise concurrent registration on independent connections. Verify a single success, a closed response and no duplicate identity or session.
- [x] 1.3 Cover unchanged sign-in roles after config changes and open non-production registration. Reuse existing request and admin access checks.

## 2. Implement and verify

- [x] 2.1 Configure eligibility and initial roles. Enforce the transaction boundary and localized denial. Run registration and authentication specs.
- [x] 2.2 Update CHANGES.md and the deployment checklist with observed behavior and unresolved launch gates.
- [x] 2.3 Verify scenarios, run make agent-verify-fast, make security and strict OpenSpec validation. Sync the baseline and archive after verification.

## Verification

- Registration request, configuration boot and interactor checks passed. The concurrent request test observed one session and one closed response.
- `make agent-verify-fast` passed with 549 RSpec examples and 73 frontend tests. `make security` and `make harness-check` passed.
- Strict validation passed. The baseline contains both modified requirements and all seven new scenarios. A second merge yielded no differences.
- First-signup access protection is a deployment gate. No production deployment was performed.
