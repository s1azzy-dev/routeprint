# admin-imports-ui Specification

## Purpose
Admin-only navigation, history, and guarded start operations for the
country, airport and airline reference imports.
## Requirements
### Requirement: Admin navigation exposes airport imports
The system SHALL expose an `Imports` section in the protected admin navigation
with an `Airports` link to the airport import history page.

#### Scenario: Administrator sees the Imports section
- **GIVEN** an authenticated administrator opens an admin page
- **WHEN** the page renders the admin navigation
- **THEN** it includes a section labelled `Imports`
- **AND THEN** that section includes an `Airports` link to the airport imports page

#### Scenario: Airport imports navigation is active
- **GIVEN** an authenticated administrator opens the airport imports page
- **WHEN** the page renders
- **THEN** the Imports/Airports navigation item is marked current

### Requirement: Administrators can inspect bounded airport import history
The system SHALL render a paginated table of persisted `ourairports_airports`
import runs, ordered with the newest run first, including source, mode,
allowlisted effective parameters, status, progress counters, and timestamps.

#### Scenario: Render airport import history
- **GIVEN** an authenticated administrator and persisted airport import runs
- **WHEN** the administrator requests the airport imports page
- **THEN** the response renders the `Admin/Imports/Airports/Index` page
- **AND THEN** the page includes the run rows and pagination props
- **AND THEN** the rows include only the safe operator-facing run fields

#### Scenario: Paginate airport import history
- **GIVEN** more airport import runs exist than one page contains
- **WHEN** the administrator requests a later page
- **THEN** the response returns only that bounded page of runs
- **AND THEN** the pagination props identify the current and adjacent pages

### Requirement: Only administrators can access airport import operations
The system SHALL require an authenticated administrator for airport import
history and start actions.

#### Scenario: Member cannot inspect imports
- **GIVEN** an authenticated non-admin member
- **WHEN** the member requests the airport imports page
- **THEN** the request is redirected to the public home page

#### Scenario: Guest cannot start an import
- **GIVEN** a visitor without an authenticated session
- **WHEN** the visitor submits the airport import start action
- **THEN** the request is redirected to sign in
- **AND THEN** no import run is created

### Requirement: Administrator can start the configured airport import
The system SHALL provide a button that starts one full
`ourairports_airports` import through the existing import orchestration, using
server-defined source parameters and the current administrator as initiator.

#### Scenario: Start an airport import
- **GIVEN** an authenticated administrator and an enabled airport import source
- **WHEN** the administrator submits the start action
- **THEN** one queued full import run is created for that source
- **AND THEN** the run records the administrator as initiator
- **AND THEN** the administrator is redirected to the airport imports page with
  a success notice

#### Scenario: Reject a start while another run is active
- **GIVEN** an authenticated administrator and an active airport import run
- **WHEN** the administrator submits the start action
- **THEN** no second run is created
- **AND THEN** the administrator is redirected to the airport imports page with
  an explanatory alert

#### Scenario: Reject a missing or disabled source
- **GIVEN** an authenticated administrator and no enabled airport import source
- **WHEN** the administrator submits the start action
- **THEN** no import run is created
- **AND THEN** the administrator is redirected to the airport imports page with
  an explanatory alert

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

### Requirement: Admin navigation exposes airline imports

The system SHALL add an `Airlines` link under the protected admin `Imports`
section and mark it current on the airline import page.

#### Scenario: Administrator sees airline imports navigation

- **WHEN** an authenticated administrator opens an admin page
- **THEN** the Imports section includes an Airlines link

#### Scenario: Airline imports navigation is active

- **WHEN** an authenticated administrator opens the airline imports page
- **THEN** the Imports/Airlines navigation item is marked current

### Requirement: Administrators can inspect bounded airline import history

The system SHALL render a newest-first paginated table of persisted
`wikidata_airlines` runs with source, mode, allowlisted effective parameters,
status, progress counters, and timestamps.

#### Scenario: Render airline import history

- **GIVEN** persisted airline import runs exist
- **WHEN** an authenticated administrator requests the airline imports page
- **THEN** a bounded page of safe run rows and pagination metadata is rendered

### Requirement: Administrator can start the configured airline import

The system SHALL allow an authenticated administrator to start one full
`wikidata_airlines` run using only server-defined source parameters and SHALL
reject a second run while the source already has queued or running work.

#### Scenario: Start an airline import

- **GIVEN** an enabled inactive airline import source
- **WHEN** an authenticated administrator submits the start action
- **THEN** one queued full run is created with that administrator as initiator

#### Scenario: Reject a concurrent airline import

- **GIVEN** an airline import run is queued or running
- **WHEN** an administrator submits another start action
- **THEN** no second run is created
- **AND THEN** an explanatory alert is returned

#### Scenario: Reject an unauthorized start

- **WHEN** a non-admin member submits the airline import start action
- **THEN** the action is denied
- **AND THEN** no import run is created

### Requirement: Admin navigation exposes country imports
The system SHALL expose a `Countries` link beside `Airports` in the protected
Imports navigation, leading to the country-catalog import history page.

#### Scenario: Administrator sees country imports navigation
- **GIVEN** an authenticated administrator opens an admin page
- **WHEN** the page renders the Imports navigation
- **THEN** it includes a `Countries` link to the country imports page

#### Scenario: Country imports navigation is active
- **GIVEN** an authenticated administrator opens the country imports page
- **WHEN** the page renders
- **THEN** the Imports/Countries navigation item is marked current

### Requirement: Administrators can inspect bounded country import history
The system SHALL render a newest-first paginated table of persisted
`country_catalog` runs. Rows SHALL expose only the
same safe operator-facing run fields as airport imports: source, mode,
allowlisted effective parameters, status, progress counters, and timestamps.

#### Scenario: Render country import history
- **GIVEN** an authenticated administrator and persisted country-source runs
- **WHEN** the administrator requests the country imports page
- **THEN** the response renders the `Admin/Imports/Countries/Index` page with
  only those source runs and safe row props

#### Scenario: Paginate country import history
- **GIVEN** more country-source runs exist than one page contains
- **WHEN** the administrator requests a later page
- **THEN** the response returns only that bounded page and its pagination props

### Requirement: Only administrators can access country import operations
The system SHALL require an authenticated administrator for country import
history and start actions.

#### Scenario: Member cannot inspect country imports
- **GIVEN** an authenticated non-admin member
- **WHEN** the member requests the country imports page
- **THEN** the request is redirected to the public home page

#### Scenario: Guest cannot start a country refresh
- **GIVEN** a visitor without an authenticated session
- **WHEN** the visitor submits the country import start action
- **THEN** the request is redirected to sign in and no import run is created

### Requirement: Administrator can start a complete country refresh
The system SHALL provide a country-import start button that starts one full
`country_catalog` run through the composite processor, using server-defined
artifact parameters and the current administrator as initiator.

#### Scenario: Start a country refresh
- **GIVEN** an authenticated administrator and an enabled country catalog source
- **WHEN** the administrator submits the country import start action
- **THEN** one queued full catalog run is created with the administrator as
  initiator and the response redirects to country imports with a success notice

#### Scenario: Reject a start with an active country source
- **GIVEN** an authenticated administrator and an active country catalog run
- **WHEN** the administrator submits the country import start action
- **THEN** no new run is created and the response redirects with an alert

#### Scenario: Reject a start with an unavailable country source
- **GIVEN** an authenticated administrator and a missing or disabled country
  catalog source
- **WHEN** the administrator submits the country import start action
- **THEN** no partial run is created and the response redirects with an alert
