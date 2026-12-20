## ADDED Requirements

### Requirement: Exclusive manual closure
Routeprint SHALL prevent manual finalization from racing worker claims and processing.

#### Scenario: Active worker
- **WHEN** a worker holds the run during a confirmed finalization request
- **THEN** the action refuses immediately without changing the run or its items

#### Scenario: Abandoned run
- **WHEN** an eligible run has no worker and finalization acquires exclusive access
- **THEN** only unfinished items fail as abandoned and existing finalization computes the outcome
- **AND** concurrent claims, delayed jobs and repeated submissions cannot overwrite completion or reopen the run
