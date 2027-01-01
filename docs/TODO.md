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

### Reference imports

- Find a reliable source for airport IANA time zones. Track provenance and
  leave the zone unknown when a safe match cannot be established.
- Define how to review and resolve quarantined Wikidata airlines with missing
  labels, ambiguous names or invalid designators. Reprocess corrected QIDs
  without merging distinct carriers.
- Address remaining import gaps. Decide per field when to accept incomplete
  records or ignore an invalid value with a diagnostic. For example, assess
  whether a missing airline country can remain optional for all use cases.
- Audit older installations for airports linked to multiple OurAirports IDs.
  Review historical flight references before splitting any existing links.
- Evaluate a versioned offline snapshot with checksums, attribution, stable
  provider IDs, complete membership and repeatable loading. A smaller
  successor is rejected, but equal counts alone cannot prove completeness.
  Verify existing flight links survive refresh before accepting a snapshot.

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
