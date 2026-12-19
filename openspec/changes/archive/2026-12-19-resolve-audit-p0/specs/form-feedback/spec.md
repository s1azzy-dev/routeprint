## ADDED Requirements

### Requirement: Display redirect feedback

The shared shell SHALL display only notice and alert messages from Inertia flash as accessible text.

#### Scenario: Redirect with feedback
- **WHEN** a redirect carries a notice or alert
- **THEN** the destination shows the notice as status or the error as an alert

#### Scenario: Internal identifiers
- **WHEN** a redirect contains only internal flash data
- **THEN** the shell shows no message for it
