# ADR 0003: Import Architecture

- Status: Accepted
- Decided: 2026-07-07
- Refined: 2027-01-01
- Scope: Admin reference-import lifecycle, provenance, raw-data retention,
  idempotency, retry history, diagnostics, and source-to-domain boundaries.

## Context

Routeprint needs repeatable reference-data imports, beginning with the global
OurAirports airport catalog. The canonical `Place`/`Airport` model must not take
on provider identity, raw rows, import execution state, or source-specific
eligibility policy. The selected backend is Rails Active Job with Solid Queue. Verify runtime
configuration separately from worker startup.

Imports may later grow to additional reference datasets, but user-owned files,
flight imports, and the admin UI require separate product decisions. A
cross-cutting subsystem is needed now because a throwaway import script would
lose history, idempotency, diagnostics, and provenance from its first use.

## Decision

### Module boundary

Routeprint uses a bounded `Imports` namespace inside the Rails monolith.
Common import code owns source definitions, runs, run items, raw artifacts,
source records, snapshots, diagnostics, and lifecycle orchestration.
Source-specific code owns acquisition, parsing, normalization, eligibility, and
matching. Canonical domain writes pass through explicit `yabi` interactors;
models do not become an ETL orchestration layer.

The subsystem is intentionally not a generic mapping DSL or a separate service.
Each source remains ordinary Ruby code with source-specific tests.

### Persistence and provenance

An `ImportSource` represents one provider dataset, not a canonical domain
entity. It records stable metadata such as key, dataset, fetch mode, enabled
state, licensing/attribution, and non-secret configuration.

Each start creates an `ImportRun` with a durable effective configuration and
parser snapshot. Runs own independently processable `ImportRunItem` records,
aggregate counters, sanitized errors, and immutable terminal history. Raw input
artifacts are retained privately through the existing Active Storage boundary.

`ImportSourceRecord` persists the stable upstream identity as source, record
kind, and external UID, together with raw and normalized payloads, a checksum,
and seen/change metadata. Changed content produces an `ImportRecordSnapshot`.
Run-item error fields retain failure codes, numeric positions and exception
classes. Airline matching and normalization use import issues for internal
diagnostics. Raw messages and backtraces must stay out of these fields.
JSONB is reserved for
source-specific/import-oriented data rather than canonical searchable fields.

Domain mapping uses explicit link tables. The first is
`ImportAirportSourceLink`, which connects a source record to
`airports.place_id`, records the match strategy, and protects Routeprint's
canonical identity from provider-code changes or collisions. Generic
polymorphic domain links are not used.

### Execution, idempotency, and retry

Solid Queue jobs receive only an import-run-item ID and use a per-item
concurrency limit of one. Delivery is treated as at-least-once: duplicate
delivery or a retry must not duplicate source records, links, or domain writes.
`ClaimRunItem` locks the item while checking queued status and transitioning
to running. A dispatch failure marks the undispatched tail failed and leaves
accepted work to finish. Each item is processed as one complete pass, and a
retry starts that item from the beginning.

One source has at most one queued or running run. Item progress and errors are
durable. Parent finalization occurs after all items are terminal. A failed or
partially failed run remains immutable. The normal recovery path is to inspect
the raw stage, fix the code or source file, and start a new full run. The
optional `RetryRun` compatibility use case can still create a successor for
failed scope without mutating the predecessor. Two independent recurring tasks own completion.
The minute task aggregates only terminal items under the parent lock.
The five-minute task locks each expired item, rechecks its deadline and
checks the Solid Queue claim using the per-item concurrency key. Only an
unclaimed expired item can fail as abandoned. Later deliveries recheck
status under the same item lock. Workers must stop processing if they lose
ownership. Solid Queue owns process cleanup.

Each item follows an ordered fail-fast pipeline: complete artifact acquisition,
complete parsing, raw source-record persistence, then normalization/matching/
canonical apply, and finally full-snapshot reconciliation. Raw persistence is
committed before canonical processing. Canonical and normalized-record writes
are transactional and roll back together when that phase fails; the raw stage
remains available for diagnosis. A failed phase stops the item and records the
failure instead of continuing with later rows.

### Dirty data and reference catalog policy

Known non-fixed-wing facilities and closed rows without an existing airport
link remain in the raw stage and count as exclusions. An entirely excluded
file fails. A linked closed row updates its historical airport. For OurAirports
XP (593722), missing CLDR names use explicitly attributed Routeprint translations.

Wikidata records with stable QIDs but missing or conflicting names, malformed
designators or ambiguous unlinked names remain unresolved with diagnostics
(ADR 0009). They count as exclusions. An entirely excluded snapshot fails.
Structural errors, incomplete snapshots, persistence failures and ambiguous
airport matches still stop the item and roll back canonical changes.

Raw input and detailed diagnostics remain internal and never
belong in public, map, or ordinary Inertia response surfaces or in logs.

`ourairports_airports` is the first adapter. Its stable provider row ID is the
external identity; IATA and ICAO codes are lookup attributes only. The adapter
accepts only the ADR 0007 fixed-wing catalog scope, applies coordinates through
the existing WGS84 `geography(Point, 4326)` place boundary, and diagnoses bad
coordinates, timezones, or ambiguous matches. A full authoritative snapshot
can mark a source record missing upstream but never deletes a linked canonical
airport, including a closed historical airport.

### Deferred boundaries

Admin actions require administrator authorization. Issue resolution remains
deferred. User-owned uploads, App in the Air, travel-segment imports, region
models and credentialed sources require separate OpenSpec changes.

## Consequences

- Reference imports are observable, provenance-aware, private by default, and
  safe to retry.
- Domain tables remain provider-neutral and retain historical references even
  when an upstream source changes or removes a row.
- Solid Queue uses persisted work definitions rather than mutable runtime
  configuration or large job arguments.
- Supporting a new source requires a source adapter and explicit domain link or
  apply policy; it does not extend an unbounded generic mapper.
- The initial implementation adds operational tables and tests, but no admin UI
  or user import behavior.

## Alternatives Considered

### One Rake task or script per source

Rejected because it cannot provide persistent progress, partial recovery,
snapshot history, or a common diagnostic contract.

### Reopen a failed run in place

Rejected because it rewrites the history that operators need to inspect. A
linked successor run makes retries auditable.

### Store external IDs and raw fields on airports

Rejected because it couples the canonical airport identity to one provider and
cannot support multiple sources or changed payload history.

### Separate ETL service or a generic mapping framework

Rejected because the current scale does not justify another deployment or a
second application style, and source-specific policy must stay explicit.
