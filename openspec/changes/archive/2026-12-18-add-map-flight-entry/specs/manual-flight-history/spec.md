## ADDED Requirements

### Requirement: Inline airport and airline selection

All four selectors SHALL automatically offer inline results after two characters and a 200–250 ms pause, with no search button or dialog. Airport code prefixes SHALL match and exact codes SHALL be prioritized. Airline matches SHALL respect review status and flight date.

#### Scenario: Select a reference

- **GIVEN** a member is entering or editing a flight
- **WHEN** they type a name or code
- **THEN** they can select by pointer or arrows and Enter, dismiss with Escape or clear the choice
- **AND** changing the text invalidates the previous selection

#### Scenario: Search feedback and retry

- **WHEN** a query is pending, fails or has no matches
- **THEN** the field identifies its state and lets the user search again
- **AND** late responses never replace newer results
- **AND** an absent carrier can be submitted inline with explicit confirmation

## MODIFIED Requirements

### Requirement: Forms expose accessible bilingual behavior

The system SHALL provide labeled controls, translated ru/en feedback and field errors, pending submission state, preserved invalid input, and an Additional details section for arrival date, arrival time and optional operator. Responses SHALL exclude unnecessary account data, raw imports, and policy internals.

#### Scenario: Complete the minimal form

- **WHEN** the user selects airports and a departure date with keyboard-accessible controls
- **THEN** save creates the flight on the map and the pending action is disabled during submission

#### Scenario: New and edit navigation

- **GIVEN** an authenticated member
- **WHEN** they choose to add a flight from history or open the legacy creation URL
- **THEN** the home panel opens and existing flights remain editable on the dedicated edit page

#### Scenario: Correct a form error or unresolved time

- **WHEN** validation fails or supplied local time cannot resolve
- **THEN** input and selected references remain visible on failure
- **AND** translated errors or warnings appear with the relevant field or schedule
