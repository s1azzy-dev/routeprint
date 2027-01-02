# Tasks

## 1. Registration

- [x] 1.1 Prove production route denial, hidden sign-up UI and local member behavior with failing tests.
- [x] 1.2 Remove legacy settings and restrict routing, then verify request and component tests.

## 2. Provisioning

- [x] 2.1 Test atomic first-admin creation, failure, repeat and races with real storage and hidden terminal input.
- [x] 2.2 Implement the interactor, interactive task and Make command. Check the command without a deployment.

## 3. Delivery

- [x] 3.1 Update deployment guidance, README, TODO and CHANGES.md.
- [x] 3.2 Verify scenarios, run make verify and harness-check, sync baseline, validate strictly and archive.

## Evidence

- Production HTTP probe verified sign-in and denied both sign-up verbs with legacy settings present. Component tests covered the hidden prompt.
- PostgreSQL tests covered competing operators, rollback and sign-in. Pseudoterminal tests covered hidden input, interruption and repeat execution. Piped input was refused.
- Make dry run and local guards verified. The real SSH and Kamal run needs a configured VPS and remains in the launch checklist.
- `make verify` passed with 546 Ruby examples and 74 frontend tests. Strict OpenSpec validation, baseline merge comparison and harness checks passed.
