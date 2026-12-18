## ADDED Requirements

### Requirement: Members record flights over the interactive map

The home map SHALL offer authorized members a compact, opaque, initially expanded flight form on the left on desktop and at the bottom on small screens. The map SHALL remain interactive outside the panel.

#### Scenario: Preserve draft

- **GIVEN** a member has partially entered a flight
- **WHEN** they collapse the panel, move the map and reopen the panel
- **THEN** the same values and selections remain available

#### Scenario: Guest visits

- **WHEN** a guest visits home
- **THEN** no creation form or private routes are exposed

#### Scenario: Refresh the map after saving

- **GIVEN** a member saves a valid flight
- **WHEN** the server confirms the operation
- **THEN** the existing map updates the route or pair count without a page reload
- **AND** a drawable route outside the unobstructed view is brought into view while a visible route leaves the camera unchanged
- **AND** the panel reports success and remains open with an empty independent form

#### Scenario: Invalid submission

- **GIVEN** the member submits invalid values or a possible duplicate
- **WHEN** the server returns errors or a confirmation request
- **THEN** the map remains in place and the panel retains the draft and request identity without adding a route

## MODIFIED Requirements

### Requirement: Personal route data is scoped to the owner

The home map SHALL receive a compact overview of the signed-in owner's complete
flight history, grouped by unordered pairs of airport place identities.

#### Scenario: Owner has flights in both directions

- **GIVEN** the owner has flights between the same airports in both directions
- **WHEN** the home map loads
- **THEN** the owner sees one logical route and one aggregate count label per world copy wherever collision handling permits
- **AND** the response includes only a stable route ID, airport coordinates, and count per pair

#### Scenario: Guest or member has no routes

- **GIVEN** other users have recorded flights
- **WHEN** a guest or a signed-in member without flights visits the home page
- **THEN** the map shows the basemap with an empty route payload
- **AND** only an authorized member sees the flight entry panel

#### Scenario: Another account has flights

- **WHEN** a signed-in member, including an administrator, visits the home map
- **THEN** other accounts' flights and counts are absent from the response
