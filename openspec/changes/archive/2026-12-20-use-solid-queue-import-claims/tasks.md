## 1. Simplify finalization

- [x] 1.1 Test actual claim lifecycle and queue failure, replace advisory locks with ordered row locks and a claim check.
- [x] 1.2 Move confirmation, scoping and audit into the admin interactor and verify HTTP boundaries.
- [x] 1.3 Update operations guidance and verify the change.

Verified with `make verify` (559 RSpec examples and 72 frontend tests passed).
