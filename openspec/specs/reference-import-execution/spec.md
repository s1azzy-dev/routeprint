# reference-import-execution Specification

## Purpose

Keep reference imports recoverable across dispatch failures, duplicate delivery and worker restarts.

## Requirements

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

#### Scenario: Recover an interrupted run
- **GIVEN** workers have stopped and the operator has confirmed an abandoned active run
- **WHEN** the internal recovery interactor receives the run identifier
- **THEN** unfinished items fail, completed items remain intact and the source can start a fresh run
- **AND** repeated recovery or delayed delivery cannot reopen the finished run
