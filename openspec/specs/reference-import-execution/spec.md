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

### Requirement: Bounded acquisition and safe failures
Reference imports SHALL limit response bytes during reading, preserve UTF-8 data and retain only safe failure metadata.

#### Scenario: Oversized response
- **WHEN** a chunk exceeds the remaining budget
- **THEN** processing stops before capturing the artifact

#### Scenario: Unsafe provider data
- **WHEN** a processor fails with provider text or an exception
- **THEN** run item diagnostics omit raw messages and backtraces and preserve safe codes and numeric positions

#### Scenario: Invalid source
- **WHEN** a CSV has invalid encoding or an incomplete refresh is detected
- **THEN** the existing catalog is preserved without missing-record reconciliation

### Requirement: Explicit catalog exceptions
Routeprint SHALL count known excluded facilities separately and preserve source attribution for local XP names.

#### Scenario: Mixed facilities
- **WHEN** a snapshot contains heliports, seaplane bases, balloonports or unlinked closed rows
- **THEN** those rows stay outside canonical apply and are counted separately
- **AND** only a prior source link permits a closed airport update

#### Scenario: Local XP names
- **WHEN** OurAirports lists XP as 593722 and a required CLDR translation is absent
- **THEN** the local translation retains its Routeprint provenance
- **AND** other missing translations and ambiguous matches still fail the refresh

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
