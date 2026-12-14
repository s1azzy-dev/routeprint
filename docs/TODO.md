# TODO

This is the ordered queue for known behavior and deferred architecture/tooling
work that is not implemented. It is not a specification and does not authorize
implementation by itself.

Before starting an item:

1. Confirm it still solves a current product or operational problem.
2. Create a Level 2 OpenSpec change, or Level 3 plus an ADR when a durable
   architecture decision is required.
3. Remove the item after the change is implemented and archived.

## Private production launch

Use the [production checklist](PRODUCTION_CHECKLIST.md) for the first
owner-only deployment and recovery rehearsal. Public access remains in P2.

## P1: Flight History MVP

2. Add travel statistics to the flight map.
3. Add CSV import with preview, validation, duplicate candidates, and apply
   flow.
4. Add App in the Air import from sanitized sample export files.
5. Add CSV/JSON export.

### Local database access

- Implement the [DBHub rollout plan](../openspec/changes/add-local-dbhub-access/tasks.md)
  for repeatable local development and test access. Start with restricted
  reads, then enable controlled writes after verifying isolation.

### Form feedback and sign-in

- Make validation errors stand out across forms. Review shadcn/ui guidance
  for field errors and form-level alerts, including when a toast or dialog
  is appropriate. Check the sign-in failure case where plain black text is
  easy to miss. Make errors identifiable without relying on color alone.
- After successful sign-in, redirect to the home map (`/`) instead of the
  empty dashboard (`/dashboard`). Cover the redirect with a request spec.

### Flight entry and map

- Make flight picker dialogs opaque so the underlying page cannot obscure
  their contents. Explore inline autocomplete for departure and arrival
  airports. Let users type directly into each field and select a result
  by keyboard or touch without opening a dialog or pressing a search button.
- Mark both ends of each route with airport dots. Show one dot per airport
  shared by multiple routes and preserve the current route line styling.
  Try optional IATA labels where they fit alongside the flight counts.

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

6. Add landing/onboarding flow.
7. Add privacy/export/delete-account copy and behavior.
8. Add authentication abuse protection/rate limiting for public auth endpoints.
9. Add mandatory email verification before public launch, email import, or
   OAuth account linking.

## P3: Post-MVP Expansion

11. Add additional flight-history imports.
12. Add trips and travel journal grouping.
13. Add email forwarding import.
14. Add OAuth login and account-linking policy only after a separate auth
    OpenSpec change.
15. Add connected accounts for Gmail, Outlook, calendar, TripIt, or similar
    integrations with encrypted external-provider token storage.
16. Add upcoming flights.
17. Evaluate external flight data API for enrichment/live status.
18. Add non-flight transport modes only after explicit product decision.
19. Evaluate PWA/mobile app after web MVP validates usage.
