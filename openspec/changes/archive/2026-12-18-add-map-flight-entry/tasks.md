# Tasks

## 1. Search

- [x] 1.1 Add failing airports request and airline search examples, rank code matches and run narrow RSpec.
- [x] 1.2 Replace picker dialog tests with inline keyboard, pointer, error and cancellation examples, implement autocomplete and inline submission and run Vitest.

## 2. Entry

- [x] 2.1 Update home, flights request and manual flight system specs, implement private map entry, redirects and preserved errors, then rerun RSpec.
- [x] 2.2 Cover Home/Show and Flights/Form behavior, share the fields and implement the localized responsive panel, then rerun Vitest.
- [x] 2.3 Cover RouteMap updates, implement panel-aware camera placement and rerun map tests.

## 3. Delivery

- [x] 3.1 Record deferred shortcuts in TODO and update CHANGES.md. Verify desktop and mobile behavior, strict OpenSpec and make verify.

## Verification

- Narrow search, flight, home and system examples passed. The final `make verify-fast` passed with 508 RSpec examples and 62 frontend tests.
- Chromium desktop and mobile viewport checks covered legacy navigation, keyboard and pointer selection, draft collapse, validation, repeat confirmation and retaining the map canvas. The test data was rolled back.
- Strict OpenSpec validation, npm audit and standalone Brakeman passed. Full `make verify` stopped at bundler-audit on the existing crass 1.0.9 advisory GHSA-r354-rvfx-wqvc. Dependencies were left unchanged by request.
