## ADDED Requirements

### Requirement: Manual finalization in import history
The system SHALL offer administrators a confirmed finalization action for active airport and country imports after a configurable delay of two hours by default.

#### Scenario: Display a stalled run
- **WHEN** a queued run reaches the delay since creation or a running run reaches it since start
- **THEN** history offers finalization with the run ID, source and consequences without probing for workers

#### Scenario: Confirm an action
- **WHEN** the administrator confirms the action
- **THEN** the server rechecks eligibility and reports the outcome in history
- **AND** logs the administrator, run, source, timestamp and outcome

#### Scenario: Reject invalid submissions
- **WHEN** a guest, member, mismatched source, unconfirmed request or recent run is submitted
- **THEN** no import data changes
