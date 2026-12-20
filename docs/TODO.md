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

- Move `XP_NAMES` from `Imports::Countries::ApplyCatalog` to
  `config/imports/country_name_overrides.yml`. Match both the territory code
  (`XP`) and OurAirports ID (`593722`). Use a local name only when CLDR lacks
  that locale and retain Routeprint attribution for each fallback.
- Rehearse all three full imports in an isolated environment. Verify the
  [official mirror](https://github.com/davidmegginson/ourairports-data),
  CLDR and Wikidata availability. Check invalid designators (Q100268337),
  ambiguous names and code conflicts with reviewed source evidence. Keep
  fail-fast handling of ambiguous matches and malformed evidence.
- Evaluate a versioned offline snapshot with checksums, attribution, stable
  provider IDs, complete membership and repeatable loading. A smaller
  successor is rejected, but equal counts alone cannot prove completeness.
  Verify existing flight links survive refresh before accepting a snapshot.
- Evaluate time zone coverage with traceable provenance. Preserve unknown
  values when a safe match cannot be established.

## P2: Launch Readiness

5. Add landing/onboarding flow.
6. Add privacy/export/delete-account copy and behavior.
7. Enforce shared abuse limits across web processes and verify trusted proxy addresses before public launch.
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
