## MODIFIED Requirements

### Requirement: Durable reference import lifecycle

Routeprint SHALL dispatch persisted item identifiers through Solid Queue in development and production, process each queued item once and retain terminal results.

#### Scenario: Dispatch fails
- **GIVEN** a new or retry run with queued items
- **WHEN** the queue rejects a job
- **THEN** the caller receives a failure and undispatched queued items are marked failed so the run can finish

#### Scenario: Duplicate delivery
- **WHEN** multiple workers receive the same queued item
- **THEN** only one claims it and subsequent deliveries skip processing

#### Scenario: Complete a country refresh
- **WHEN** country and translation records are applied
- **THEN** processed totals are preserved on the item and final run

#### Scenario: Scheduled aggregation
- **WHEN** the minute task sees an active run with all items succeeded or failed
- **THEN** it alone finalizes the run without changing items
- **AND** active items prevent finalization regardless of age

#### Scenario: Recover an interrupted run
- **WHEN** the five-minute task finds an unclaimed queued or running item past its own TTL (default 120 minutes)
- **THEN** it fails only that item as abandoned under lock without changing the run
- **AND** a claimed item or unavailable queue prevents that item from being failed
- **AND** late deliveries and repeated sweeps preserve completed work

## REMOVED Requirements

### Requirement: Exclusive manual closure
**Reason**: Replaced by scheduled processing.
**Migration**: Enable recurring tasks.
