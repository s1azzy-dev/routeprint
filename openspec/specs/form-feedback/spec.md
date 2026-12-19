# form-feedback Specification

## Purpose

Help people identify form submission errors and locate the controls they need to correct.

## Requirements

### Requirement: Form-wide errors remain visible

Routeprint SHALL present a general submission failure inside the form as a distinct, non-modal alert with an error icon and readable text. The message SHALL remain available without a timeout.

#### Scenario: Authentication form fails
- **GIVEN** a visitor is signing in, registering or resetting a password
- **WHEN** the server returns a general error
- **THEN** the form displays the supplied message in an alert above the fields
- **AND** a rejected sign-in does not identify which credential was wrong

#### Scenario: Retry a failed submission
- **GIVEN** a member is saving a flight or submitting a missing airline
- **WHEN** submission fails with a general error
- **THEN** an alert appears inside the relevant form and the member can retry without dismissing it

#### Scenario: No error
- **WHEN** a form opens without errors
- **THEN** no error alert or error icon appears

### Requirement: Field errors identify the affected control

Routeprint SHALL show an error icon and text next to each invalid field and expose its invalid state and associated message to assistive technology.

#### Scenario: Correct flight or airline input
- **GIVEN** a member creates or edits a flight or submits an airline
- **WHEN** the server returns a field error
- **THEN** the member can read the message by the field and hear it when focusing the control

#### Scenario: Correct airport input
- **GIVEN** an authorized administrator edits an airport
- **WHEN** the server rejects an input or selection
- **THEN** the affected control is marked invalid and described by its own visible error message

### Requirement: Display redirect feedback

The shared shell SHALL display only notice and alert messages from Inertia flash as accessible text.

#### Scenario: Redirect with feedback
- **WHEN** a redirect carries a notice or alert
- **THEN** the destination shows the notice as status or the error as an alert

#### Scenario: Internal identifiers
- **WHEN** a redirect contains only internal flash data
- **THEN** the shell shows no message for it
