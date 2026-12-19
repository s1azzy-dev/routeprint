## ADDED Requirements

### Requirement: Keep airport country references consistent

An authorized airport edit SHALL store the canonical country and its normalized code together during the country migration.

#### Scenario: Country changes
- **WHEN** an administrator specifies a known country code
- **THEN** the airport place points to that country and retains its matching code

#### Scenario: Unknown country
- **WHEN** an administrator changes the country to an unknown code
- **THEN** the country field reports an error and neither record is changed

#### Scenario: Unlinked legacy place
- **GIVEN** a place with no country link and no catalog entry for its current code
- **WHEN** an administrator edits other fields without changing the code
- **THEN** the edit remains possible without inventing a country
