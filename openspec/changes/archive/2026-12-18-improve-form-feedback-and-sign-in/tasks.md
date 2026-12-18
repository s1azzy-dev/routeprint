# Tasks

## 1. Successful sign-in

- [x] 1.1 Extend the password sign-in request example to check the destination and authenticated map. Confirm it fails with `make agent-rspec SPEC=spec/requests/authentication_spec.rb`.
- [x] 1.2 Change the success redirect, record it in CHANGES.md and rerun the request spec including failure paths.

## 2. General errors

- [x] 2.1 Add failing component assertions in Auth/SignIn, Auth/SignUp, PasswordResets/Edit, Flights/Form and AirlinePicker for distinct alerts and the clean state. Run focused Vitest in the web container.
- [x] 2.2 Define the theme color and compose shared alerts for authentication, flight and airline submission. Rerun those component tests and check failed sign-in visually in a browser.

## 3. Field errors

- [x] 3.1 Cover icons, invalid states and accessible descriptions in Flights/Form, AirlinePicker and Admin/Airports/Edit. Confirm missing feedback with focused Vitest.
- [x] 3.2 Use shared inline errors, link messages and remove conflicting flight styles. Rerun the component tests and record the feedback change in CHANGES.md.

## 4. Integration

- [x] 4.1 Run `make verify` including frontend build, request and security checks, `bin/openspec validate --all --strict` and `git diff --check`. Check the generated destructive styles.

## Verification results

- The sign-in request and the form feedback tests failed before the fixes.
  The final suite passed 509 RSpec examples and 67 frontend tests. The browser
  showed a bordered, tinted error with an icon at 320px. The production CSS
  included the destructive text, background and invalid border utilities.
- `make verify` failed at bundler-audit on the existing crass 1.0.9 advisory
  GHSA-r354-rvfx-wqvc. The owner accepted this blocker for archive only and
  requested no dependency changes. Brakeman passed separately with no warnings.

## Workflow follow-up

- Review and archive the verified change, remove the completed section from docs/TODO.md, and validate the resulting baseline.
