## MODIFIED Requirements

### Requirement: Exclusive manual closure
Routeprint SHALL refuse manual closure while Solid Queue reports a claim for an unfinished item and serialize closure with item claims.

#### Scenario: Active worker
- **WHEN** a matching job is claimed during a confirmed finalization request
- **THEN** the action refuses without changing the run or its items

#### Scenario: Abandoned run
- **WHEN** an eligible run has no claimed job and finalization locks its items
- **THEN** only unfinished items fail as abandoned and existing finalization computes the outcome
- **AND** concurrent claims, delayed jobs and repeated submissions cannot overwrite completion or reopen the run

#### Scenario: Queue unavailable
- **WHEN** the server cannot check queue ownership
- **THEN** the import remains unchanged and the administrator receives an error
