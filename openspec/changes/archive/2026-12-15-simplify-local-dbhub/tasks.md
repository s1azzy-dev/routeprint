# Tasks

## 1. Simplify the MCP surface

- [x] 1.1 Run failing tests in spec/tooling/dbhub_configuration_spec.rb for native reads and the two-tool writer.
- [x] 1.2 Delegate reads to DBHub, use the bundled SDK, and require consent for every typed mutation. Rerun the tooling spec.
- [x] 1.3 Verify denial, limits, atomicity and recovery with make dbhub-verify.

## 2. Integrate

- [x] 2.1 Update AGENTS.md, development and security guidance and CHANGES.md. Sync local profiles and smoke test Codex.
- [x] 2.2 Pass make verify, make harness-check, strict OpenSpec validation and git diff --check.

## Verification · 2026-12-15

- Six tooling examples passed. The two new cases failed before implementation.
- make dbhub-verify passed after fixing intermittent missing endpoint mounts.
  Verified explicit consent and cancellation on both writers, stale versions,
  rollback, limits, target isolation, schema repair, rotation and revocation.
- make dbhub-sync and make dbhub-doctor passed. Codex App Server discovered
  nine tools per reader and two per writer. Repeated reads and a cancelled
  development change were verified without mutating application data.
- make verify passed with 504 RSpec examples and 20 frontend test files.
  Harness, strict OpenSpec and whitespace checks passed.
