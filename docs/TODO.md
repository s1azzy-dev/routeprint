# TODO

This is the ordered queue for known behavior and deferred architecture/tooling
work that is not implemented. It is not a specification and does not authorize
implementation by itself.

Before starting an item:

1. Confirm it still solves a current product or operational problem.
2. Create a Level 2 OpenSpec change, or Level 3 plus an ADR when a durable
   architecture decision is required.
3. Remove the item after the change is implemented and archived.

## Next · Single-owner production launch

Track observability and later reliability work in the [production roadmap](PRODUCTION_PLAN.md).
Follow the [launch checklist](PRODUCTION_CHECKLIST.md) in order. Prepare and
rehearse locally first. Provision a VPS only after the local checks pass.
Use disposable records until recovery is proven. The [audit](AUDIT_2026-12-19.md)
tracks closure evidence for deployment (07) and password recovery (04).
Rehearse first-admin provisioning over SSH, disable password reset while application
mail is off and verify the empty guest map. Check IP handling and shared
limits on exposed actions before guest access. Defer general registration to P2.
Implement reference file retention and restore checks from section 5
before relying on database-only backups.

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

The country and airline changes are archived. Use live providers for the
private rehearsal. Revisit the items below if a target check fails or the
owner needs local flight times. Check historical links before reusing an
existing database. A fresh installation has no legacy links to split.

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
7. Extend shared limits to newly enabled endpoints and recheck proxy trust.
8. Add mandatory email verification before open registration, email import, or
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
