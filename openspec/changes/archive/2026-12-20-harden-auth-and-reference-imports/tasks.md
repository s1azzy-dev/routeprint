## 1. Local audit fixes

- [x] 1.1 Cover and implement protected reset delivery, rate limits and single use.
- [x] 1.2 Cover and implement safe diagnostics, bounded acquisition and catalog guards.
- [x] 1.3 Review runtime, UI inventory, reuse and production configuration.
- [x] 1.4 Verify tests, coverage and build. Record outstanding external checks.

## Verification

- make verify passed with 541 Ruby examples, 96.30% overall line coverage,
  96.16% for critical directories, frontend checks and security gates.
- Disposable production image checks covered fresh seeding, queued fixture
  processing after worker restart, host filtering and synthetic fragment logs.
- Live target checks and remaining catalog rehearsal are tracked in the audit.
