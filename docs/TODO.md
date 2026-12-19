# TODO

This is the ordered queue for known behavior and deferred architecture/tooling
work that is not implemented. It is not a specification and does not authorize
implementation by itself.

Before starting an item:

1. Confirm it still solves a current product or operational problem.
2. Create a Level 2 OpenSpec change, or Level 3 plus an ADR when a durable
   architecture decision is required.
3. Remove the item after the change is implemented and archived.

## Audit follow-up

- Fix the remaining findings in the [2026-12-19 audit plan](AUDIT_2026-12-19.md).
  Track verification and closure there.

## Private production launch

Use the [production checklist](PRODUCTION_CHECKLIST.md) for the first
owner-only deployment and recovery rehearsal. Public access remains in P2.

## P1: Flight History MVP

1. Add travel statistics to the flight map.
2. Add CSV import with preview, validation, duplicate candidates, and apply
   flow.
3. Add App in the Air import from sanitized sample export files.
4. Add CSV/JSON export.

### Flight entry and map

- Offer a return flight after saving, swapping the departure and arrival airports.
- Offer an onward flight after saving, using the arrival airport as the next departure.
- Try optional IATA labels next to airport dots where they fit alongside
  the flight counts.

### Admin recovery for stalled imports

- Add an admin-only recovery action to airport and country import history.
  Show the run ID and source. Verify that no worker is still processing the
  run and guard against concurrent claims. Elapsed time alone is insufficient.
  Require confirmation, record the administrator, run, time and outcome, and
  reuse `Imports::RecoverRun` to close unfinished items while preserving
  completed work. Test active workers, repeated requests and delayed jobs.
  The workflow must work without server console access.

### Reference imports seen in development on 2026-12-14

The local database used a one-off bootstrap. Reproduce the following cases
with small public fixtures before changing the importers. Preserve the last
working catalog on failure under [ADR 0003](adr/0003-import-architecture.md).

- Check source setup on both upgraded and fresh databases. The local database
  had separate country sources but lacked `country_catalog` despite having
  no pending migrations. Repeated setup must preserve existing source links.
- Test downloads against the [official OurAirports repository](https://github.com/davidmegginson/ourairports-data).
  Two requests to the old country URL timed out. The current downloaders
  restrict hosts and reject redirects. Verify the exact repository and file.
- Round-trip non-ASCII CSV through Active Storage, parsing and checksums.
  The country run raised `JSON::GeneratorError` on binary strings. Cover
  valid UTF-8 and invalid bytes in both country and airport parsers.
- Decide how to handle OurAirports territory `XP` (ID 593722). CLDR 49.0.0
  lacks both English and Russian names. Keep any local translations traceable.
- Test airport eligibility before applying a full file. Row 6523 (`00A`)
  is a heliport and stops normalization. Row 6541 (`00IS`) uses `closed`
  where the adapter expects `closed_airport`. Determine which closed records
  qualify for historical flights. Row 323361 (`00AA`) exposes an alphanumeric
  GPS/ident fallback that fails the four-letter ICAO model validation.
- Define airport time zone coverage and provenance. The source CSV had no
  `time_zone` column. Preserve unresolved times when a match is uncertain.
- Replay the Wikidata cases. `Q100268337` supplied the invalid ICAO value
  `KG` and stopped the run. `Q740844` (S7 Airlines) had a multilingual
  label (`mul`) but no English label in the query response. Test language
  fallback, distinct QIDs sharing a name and conflicting designators.
- Evaluate a versioned, validated catalog snapshot for offline setup. Verify
  checksums, attribution, repeatable loading, stable IDs and flight links
  across refreshes. Decide how to report exclusions before changing the
  current fail-fast policy. A partial input must never drive full reconciliation.

## P2: Launch Readiness

5. Add landing/onboarding flow.
6. Add privacy/export/delete-account copy and behavior.
7. Add authentication abuse protection/rate limiting for public auth endpoints.
8. Add mandatory email verification before public launch, email import, or
   OAuth account linking.

## P3: Post-MVP Expansion

9. Add additional flight-history imports.
10. Add trips and travel journal grouping.
11. Add email forwarding import.
12. Add OAuth login and account-linking policy only after a separate auth
    OpenSpec change.
13. Add connected accounts for Gmail, Outlook, calendar, TripIt, or similar
    integrations with encrypted external-provider token storage.
14. Add upcoming flights.
15. Evaluate external flight data API for enrichment/live status.
16. Add non-flight transport modes only after explicit product decision.
17. Evaluate PWA/mobile app after web MVP validates usage.
