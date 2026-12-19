## ADDED Requirements

### Requirement: Render import history across lifecycle states

Admin airport and country histories SHALL display localized pending timestamps, failure and issue counts and only allowlisted text parameters.

#### Scenario: Read pending and failed imports
- **GIVEN** an administrator viewing airport or country runs
- **WHEN** a row has no finish time, failed items or issues
- **THEN** the table shows the relevant localized labels without a render error

#### Scenario: Display a country parser snapshot
- **WHEN** the administrator views a composite country refresh
- **THEN** its known parser versions render as text and unrelated parameters remain hidden

#### Scenario: Restricted history
- **WHEN** a guest or non-admin opens either history
- **THEN** no import data is returned
