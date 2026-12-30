# Testing

Use when designing, changing or reviewing tests. Start with the defect
and the observable outcome that would expose it.

## Choose the boundary

Prefer focused integration tests. Add scenarios or layers only for distinct risks.

| Risk | Direct evidence |
| --- | --- |
| Persistence, queries, rollback | Query PostgreSQL/PostGIS for expected rows and verify exclusions |
| Dispatch, retries | Trigger the use case and check Solid Queue readiness, arguments and job count |
| HTTP and authorization | Send a request, verify the response and confirm protected data stayed private and unchanged |
| UI | Interact through accessible controls and assert visible results |
| Critical journeys across layers | Use browser E2E when JavaScript or browser behavior matters |
| Algorithms and edge cases | Use focused unit tests with independent expected values |

Use real application collaborators. Simulate external I/O, nondeterminism
or hard-to-trigger failures at the narrowest boundary. Use injected doubles
only for contractual ordering, fail-fast or error propagation. Critical imports
need a real fixture through parsing, matching, persistence and domain apply.

## Write the scenario

For RSpec policies and interactors, name the operation with `subject`, define
inputs with `let`, and put required setup in the narrowest `before` or `let!`.
Use `context` for different actors, states and failure conditions. Keep each
`it` focused on one action and its related outcomes. A second independent
action or a new actor usually starts a separate example.

Make relevant inputs explicit. Arrange, act once, then assert related outcomes
together. Repeat the action to prove idempotency. Keep setup local and
avoid hidden factory defaults or shared hooks that determine the result.
For denials and failures check what stayed unchanged.

Skip assertions on source text, private methods, internal call sequences,
SQL spelling, package versions, copied constants, configuration literals
or framework behavior. Exceptions need an explicit technical contract and
a concrete risk. Use linters, audits, builds or the harness for static checks.
Never add tests solely for a quota.

## Review

1. What defect does this catch?
2. Would the test fail if the required effect disappeared?
3. Would an equivalent refactor keep it green?
4. Can we observe the result more directly?
5. What risk does existing coverage miss?
