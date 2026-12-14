# Spec Delta

## MODIFIED Requirements

### Requirement: Controlled data changes

Every development or test mutation SHALL require explicit confirmation of
the target, typed operation, keys and scope. Writer endpoints MUST reject
SQL input and unconfirmed fixture mutations. Writes MUST preserve Rails
authorization and domain boundaries.

#### Scenario: Approved development correction

- **GIVEN** an allowed catalog correction with a preview of the target and expected row version
- **WHEN** the operator confirms the displayed change and the preview is current
- **THEN** only that correction commits and the result includes an affected count and safe identifier

#### Scenario: Rejected, stale or oversized operation

- **WHEN** approval is missing, denied or stale, parameters change, a row count exceeds the approved bound or a write fails halfway
- **THEN** the operation commits no partial changes
- **AND** no automatic retry repeats a write after an uncertain result

#### Scenario: Test fixtures and protected resources

- **WHEN** an agent inserts or updates an eligible synthetic test fixture
- **THEN** only an explicitly confirmed change within its fixture scope can commit
- **AND** deletes require confirmation even in test
- **AND** direct changes to user accounts, roles, sessions, flights, import provenance and deployment state are denied in both environments
