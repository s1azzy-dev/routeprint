# Changes

## 2027-01-02

- Replaced production email-based sign-up with `make production-admin-create`
  for the first administrator. Production no longer routes sign-up. Local
  registration creates members. Existing accounts keep their roles.

## 2027-01-01

- Added a [production operations roadmap](docs/PRODUCTION_PLAN.md) covering
  observability, reliability targets, incident response and phased adoption.
- Initially limited production sign-up to a configured email address.
  Replaced by operator provisioning on 2027-01-02.
- Recorded catalog rehearsal evidence in the audit and prioritized single-owner
  launch preparation in TODO. Split the [production plan](docs/PRODUCTION_CHECKLIST.md)
  into local preparation, VPS acceptance and ongoing operations. Documented
  proposed reference file retention and database-only restore checks.
- Reviewed the launch plan against the Twelve-Factor App and recorded
  rollback retention, the migration downtime budget and Docker log rotation.
- Accepted ADRs 0008 and 0009 for country and airline catalogs. Quarantine
  Wikidata rows with invalid evidence or ambiguous names, preserve linked
  identities and reject overlapping pages before publication. Reordered
  Wikidata evidence no longer creates redundant snapshots.
- Keep distinct OurAirports source IDs separate when airport codes collide.
  Existing links remain unchanged.
- Assign the import run ID directly during staging and normalization to avoid
  scanning a growing Rails association for every persisted source record.

## 2026-12-30

- Require a canonical country for each place. The migration backfills known
  codes and aborts on unresolved or conflicting links. Refresh countries before
  migrating and stop old writers during the cutover.
- Generate verified Natural Earth boundaries and configure attributed country
  name fallbacks by membership ID.

- Added administrator review of pending airlines, atomic flight relinking and
  protected Wikidata import history and launch controls. A moderation interactor
  routes corrections and final decisions. Both handlers recheck pending status
  under lock and report stale decisions as invalid review status.
- Clarified review rules for validation, policy boundaries and focused RSpec
  examples. The harness flags policy references in admin interactors.

- Run flight history journeys in Chromium with `make e2e` and full RSpec.
  Require local `make dbhub-verify` for DBHub or access policy changes.
  CI retains static policy checks through `make harness-check`.

- Strengthened regression coverage for flight ownership, password recovery,
  import dispatch and retries, catalog rollback and map updates.

- Centralized [test design and review](docs/TESTING.md). Apply TDD only
  when observable behavior changes.

- Removed duplicate configuration and documentation assertions. Check
  runtime version alignment in the harness and exercise filtering, queue
  selection, persistence constraints and active import selection directly.

- Updated 22 Ruby gems, seven direct npm packages and ruby/setup-ruby
  to v1.353.0. OpenSpec 2.5.0 no longer needs the project override for
  cross-spawn. TypeScript stays at 6.0.3 because typescript-eslint 8.79.0
  requires TypeScript below 6.1.

## 2026-12-20

- Scheduled import aggregation every minute and stale item checks every
  five minutes. Unclaimed items expire after two hours by default. See
  [Import workers](docs/DEVELOPMENT.md#import-workers).
- Queued password recovery, moved tokens to URL fragments, serialized reset
  consumption and limited authentication writes. Request a new reset link
  after upgrade. Production requires a running worker and configured mail.
- Bounded provider downloads, sanitized item failures, added repeatable source
  setup and protected catalog refreshes. Count excluded facilities separately,
  preserve linked closed airports and attribute local XP translations.
- Enforced production HTTPS, host checks, CSP and loopback development ports.
  Removed unused runtime dependencies and introduced a separate 95% aggregate
  critical Ruby coverage check. See the [audit](docs/AUDIT_2026-12-19.md).

## 2026-12-19

- Removed the unused Codex evaluation suite, runners, graders and skill
  trigger examples. CI still checks project paths, skills and workflow rules.
- Recorded the [audit and remediation plan](docs/AUDIT_2026-12-19.md).
- Fixed airport and country import history for pending and failed runs,
  retained country refresh totals and displayed redirect notices and alerts.
- Kept airport country links consistent with edited codes.
- Enabled Solid Queue in development and production, serialized item claims,
  and handled dispatch failures. The recovery interactor remains internal.
  Admin access was deferred to audit item 03a.
- Updated 13 gems including Kamal 2.13.0, net-ssh 8.3.0, Pagy 43.8.10,
  and Thruster 0.1.29. The new net-ssh release now pulls in openssl 4.1.0.
- Updated Inertia React and Vite integrations to 3.12.0, MapLibre GL to
  6.23.0, Radix UI to 1.9.1, and Vite to 8.4.4. Refreshed icons, animation
  styles, React types, formatting and lint tooling.

## 2026-12-18

- Successful sign-in now opens the home map.
- Form errors now include icons and persistent alerts. Screen readers can
  read field errors when users focus the affected control.
- Added collapsible flight entry on the home map with inline airport and airline
  suggestions, duplicate confirmation, a brief success notification and route
  updates after saving. Editing uses the same fields. The old new-flight URL
  now opens the map.
- Added airport code prefix lookup and prioritized exact code matches in
  airport and airline searches.

## 2026-12-15

- Fixed the admin airport edit page crashing when loading field labels.
- Marked airports on the home map with one dot per visible location,
  even when several flight routes share an endpoint.
- Limited DBHub integration CI to changes affecting local tooling, Docker
  or database setup. Configuration checks still run with RSpec.
- Moved local read diagnostics to DBHub and client transport to the bundled
  MCP SDK. Both writers now require a typed preview and confirmation,
  including test fixtures. Run `make dbhub-sync` after upgrading.
- Added opt-in local DBHub profiles for Codex with isolated PostgreSQL roles,
  bounded reads, reviewed place-name changes and disposable verification.
  Bound the host database port to loopback.

## 2026-12-14

- Added a private production launch checklist covering Kamal, manual releases
  from main, background jobs, initial imports, rollback and backup recovery.
- Updated actions/setup-node to 7.2.0 in the specifications, frontend, and
  Rails test jobs to reduce GitHub API requests for the Node manifest.
- Upgraded ESLint to 10.17.0. Removed the unused React plugin and switched
  JSX accessibility checks to the HTML Academy fork. Enabled React Hooks
  checks alongside typed linting and accessibility rules.
- Read carousel navigation state from Embla and unsubscribe from both
  selection and reinitialization events on unmount.
- Updated Ruby to 4.0.10 across local tooling, containers, and CI. Updated
  Brakeman, Addressable, msgpack, net-ssh, Puma, Rack, websocket-driver, and
  websocket-extensions to resolve the Ruby security checks.
- Updated all compatible gems, including inertia_rails 3.24.0 and yabi 0.3.0.
  Aligned RubyGems and Bundler at 4.1.2, Node at 26.15.0 LTS, and npm at 12.2.3.
- Updated OpenSpec to 2.0.0 and refreshed the seven workflow references.
  Later versions pull in a vulnerable tar release through skills.
- Refreshed frontend dependencies, including Vite, Tailwind, MapLibre, and
  Vitest. Overrode OpenSpec 2.0.0's pinned cross-spawn with 7.1.2 to clear
  the npm audit findings. TypeScript 7 remains outside the supported peer
  range of typescript-eslint.
- Documented the proposed local DBHub access model and recorded sign-in,
  flight entry, map and catalog import issues observed in development.

## 2026-11-12

- Show private flight routes on the home map with great-circle arcs, a count
  for repeated airport pairs, and a fitted overview. Routes cross the
  antimeridian across world copies and leave gaps beyond the Mercator limits.

## 2026-11-09

- Updated OpenSpec to 1.16.0 and refreshed workflow references while retaining
  compact Routeprint skills. Added the update-change workflow to reconcile
  planning artifacts, requirement-diff review, and guidance on revising versus
  splitting changes.
- Made OpenSpec skill updates preview-only and added isolated upstream
  generation for review. Require successful baseline synchronization and
  validation before normal change archival.

## 2026-11-06

- Removed RTK from development images and agent tooling. Make targets now run
  the underlying commands directly.

- Resolved the Ruby advisory findings with Rails 8.1.4.1, Addressable 2.9.2,
  Loofah 2.25.3, Nokogiri 1.19.7, and rails-html-sanitizer 1.7.2.
- Updated the Inertia frontend packages, Tailwind, Vite and its React plugin,
  Vitest and its coverage provider, jsdom, and Lucide. TypeScript 7 remains
  outside the typescript-eslint peer range, and ESLint 10 remains outside the
  eslint-plugin-react and eslint-plugin-jsx-a11y peer ranges.

## 2026-10-31

- Kept flight models focused on persistence: manual-entry business validation
  and normalization belong to the interactor boundary. Extracted page props and
  reference/history queries from the flight controller without changing its UI
  contract, and clarified this ownership rule in Foundations.

- Added private manual flight history with date-only entry, bounded airport
  search, airline selection, create/detail/edit/delete pages, and owner policies.
- Preserved airport-local schedule evidence and conservative DST resolution;
  unknown times stay absent and unresolved supplied times remain saveable.
- Added deliberate duplicate confirmation, database-backed creation replay
  protection, protected catalog references, and flight-side carrier relinking
  for future moderation integration.
- Enabled keyboard search/selection in airport and airline pickers, filtered
  private flight parameters from request logs, and bounded display queries with
  preloaded localized reference data.
- Updated Rack from 3.2.7 to 3.2.8 after the final security gate identified the
  newly published Rack advisories; no other locked dependency changed.

## 2026-10-29

- Refreshed all resolvable gem/npm dependencies and both lockfiles, including
  Rails 8.1.4, Ruby 4.0.9, RubyGems/Bundler 4.0.23, Node 26.13.0 LTS,
  npm 12.2.1, React 19.3.1, Vite 8.3.5, Vitest 5.0.5, and yabi 0.2.0.
- Aligned Docker, devcontainer, CI, runtime pins, and configuration specs;
  application containers now use Debian 13, development uses RTK 1.1.0, and
  the devcontainer pins Codex CLI 0.165.0. All containers use PostgreSQL 18 clients.
  PostgreSQL 18.6/PostGIS 3.6.4 uses one immutable image digest in Compose and
  CI. A migration upgrades installed PostGIS SQL extensions; downgrading requires
  a database backup restore.
- Migrated MapLibre to 6.16.0 ESM imports and a Vite-managed worker asset, and
  updated the country import default/examples to CLDR 49.0.0.
- Updated OpenSpec to 1.15.0, its supported skills delivery profile, and generated
  workflow references while retaining compact Routeprint wrappers. Replaced two
  archived capability Purpose placeholders required by the new strict validator.
- Connected Solid Queue worker records to the existing separate queue database,
  fixing worker startup against the primary database.
- Included libvips and RTK in the devcontainer so Rails boots with its declared
  image adapter and the documented agent targets are available.
- Retained TypeScript 6.0.3 and ESLint 9.39.5 because current upstream plugin
  peers do not support TypeScript 7/ESLint 10. Transitive diff-lcs 2, marcel 2,
  net-ssh 8, and prism 2 remain blocked by RSpec, Rails, Kamal, and
  Minitest/RuboCop constraints. The latest shadcn still depends on deepmerge
  affected by low-severity GHSA-gcqx-w48m-w2h4; no current fixed release exists.

## 2026-08-08

- Added authenticated bounded airline lookup by normalized name and public
  designator, with historical date ranking and an allowlisted localized picker
  payload for approved and visibly pending catalog records.
- Added explicit authenticated pending-airline submission with exact candidate
  reuse, submitter audit, code inference, and a bilingual reusable picker form.

## 2026-08-07

- Added the bounded, paginated Wikidata airline import pipeline with frozen
  query/fixture provenance, QID-backed identity, private raw pages, fail-fast
  canonical apply, ambiguity diagnostics, snapshots, and full-run reconciliation.
- Restored Active Storage Vips initialization after the Rails 8.1.3.1 security
  update by declaring the Ruby adapter and installing libvips in development
  and CI environments.

## 2026-08-02

- Refreshed compatible Bundler and npm dependencies, including Rails 8.1.3.1,
  and applied the non-breaking npm audit fixes. `@vitejs/plugin-react` remains
  deferred pending a compatible Rolldown/Babel peer graph; major npm upgrades
  remain separate migrations.
- Added the airline catalog persistence foundation: provider-neutral airline
  identities, non-global historical designators, submission/import provenance,
  lifecycle integrity, and an idempotent protected `unknown_airline` record.

## 2026-07-27

- Refreshed compatible Bundler and npm dependencies. `@vitejs/plugin-react`
  6.0.4 remains deferred because its optional Rolldown Babel peer requires
  Babel 8; major npm upgrades remain subject to their migration paths.

## 2026-07-18

- Refreshed compatible Bundler and npm dependencies. ESLint 10 and TypeScript
  7 remain deferred because their major upgrades require peer-graph review.

## 2026-07-16

- Added the airport-territory country catalog: canonical countries and localized
  English/Russian names, import provenance links, staged place association, and
  audited legacy-code backfill support.
- Added a composite admin country refresh: one catalog run captures the
  OurAirports membership CSV plus pinned CLDR locale artifacts, applies only
  after the complete package succeeds, and retains provider-level provenance.
- Added Admin Imports/Countries with the same protected run-history and start
  workflow as airport imports; airport writes now resolve canonical countries.

## 2026-07-15

- Restricted approval-free `rtk proxy` passthrough to the same allow-listed
  non-agent Routeprint Make checks as `rtk make`; arbitrary proxy commands and
  `rtk proxy make agent-*` do not bypass policy.
- Clarified the command policy: use `make agent-*` directly, reserve `rtk make`
  for allow-listed non-agent checks, and use `rtk proxy make` only for the same
  already-approved targets when full output is required.
- Moved OurAirports source configuration into typed application settings with an
  ENV override for the source URL; the admin controller now passes only the
  current initiator to the source-specific start interactor.

- Added the protected admin Imports/Airports workspace with paginated
  OurAirports run history, sanitized parameters and statuses, progress counters,
  translated feedback, and a guarded full-import start action.

## 2026-07-14

- Documented direct Bash `git`/`gh` usage and prohibited token transfer into
  Python or repository environment variables.
- Routed agent frontend formatter fixes through the explicit Make target
  `agent-frontend-format-fix`, with raw `prettier --write` commands prohibited.
- Added an admin-only airport catalog workspace with pagination, editing,
  deletion safeguards, and Wild Waters-inspired navigation.

## 2026-07-13

- Added a shared Routeprint header to every Inertia page with a branded icon,
  sign-in action for guests, and an authenticated account dropdown containing
  sign-out.

## 2026-07-12

- Fixed Docker Vite HMR port discovery so the React frontend connects through
  the published `3038` port instead of the container-only `3036` port.
- Added the first MapLibre home map shell: a full-viewport RouteMap component
  on `/` using the same OpenFreeMap vector style as the proven Wildwaters map,
  with a React reset-view control and focused lifecycle tests. User flight data
  and visited-country overlays remain deferred; the basemap remains
  replaceable.
- Added Routeprint permission governance: stable Make allow targets, trimmed
  shell environment inheritance, dependency-approval grading, external-content
  policy, and a read-only reviewer profile.
- Added positive/negative trigger cases for Routeprint skills and shortened the
  SDD intake skill so clear Level 0–1 work stays on the Fast Path.
- Prefer compact `make agent-*` commands in agent-facing workflow guidance,
  while retaining ordinary Make targets for canonical final and CI proof.
- Added adaptive SDD routing: clear Level 0–1 work stays on the Fast Path,
  while intake and spec-driven skills activate for uncertainty, risk, Level 2–3
  scope, or compaction handoff; archive checks now cover context ownership and
  obsolete skill/rule cleanup.
- Added a compact context-engineering path, level-specific intake packets, and
  mechanical agent-harness checks wired into Make and CI; domain skills now keep
  only their workflow-specific guidance.
- Hardened the Codex eval harness after real runs: bounded ephemeral execution,
  untracked-file-aware grading, structured command exit evidence, workflow and
  behavior checks, human review records, smoke profiles, and source-stable
  experiment hashes now prevent false-positive and runaway benchmark results.
- Added a repository-specific Codex eval harness with 12 registered cases,
  disposable-worktree JSONL runs, mechanical safety/workflow graders, human
  rubrics, experiment metrics, and Markdown reporting; raw runs remain under
  ignored temporary paths.
- Added weekly Dependabot npm updates with minor/patch grouping; major updates
  remain separate for Context7 or official migration-guide review.
- Moved the project Codex allow-rule from raw Docker RSpec commands to stable
  Make verification targets; raw Docker commands remain outside the allowlist.
- Completed `make outdated`: it now aggregates strict Bundler and npm freshness
  checks, runs both checks before returning, and reports a failing status when
  any dependency is outdated.
- Updated all compatible Bundler and npm dependencies. ESLint 10, TypeScript 7,
  and `@vitejs/plugin-react` 6.0.3 remain deferred because the current peer
  graph does not support them without incompatible overrides.

## 2026-07-11

- Separated RuboCop checking from explicit autocorrection: verification gates
  are now non-mutating, while `rubocop-fix` and `agent-rubocop-fix` perform
  autocorrection intentionally.
- Centralized frontend, Ruby, and RSpec verification in reusable Make targets;
  the regular and RTK-backed fast gates now share the same stage boundaries.
- Synchronized the roadmap with the implemented auth, password-reset,
  protected-dashboard, and airport-reference foundations; future OpenSpec
  archives now require the matching CHANGES, README, and TODO updates in one PR.

## 2026-07-10

- Defined the accepted admin reference-import subsystem architecture: durable
  source/run/item history, raw-artifact and source-record provenance, immutable
  retries, structured item failures, Solid Queue execution, and explicit
  source-to-airport mapping; user imports and admin UI remain separate work.
- Implemented the import foundation, durable item orchestration, private raw
  artifacts, source-record snapshots, structured item errors, and the first
  OurAirports airport adapter with conservative matching, WGS84 persistence,
  and full-snapshot missing-upstream reconciliation.
- Added the `csv` runtime gem required by Ruby 4 for provider CSV parsing.
- Simplified item execution: Solid Queue now limits one job per run item,
  claim is a queued-to-running status transition, and cancellation/lease
  orchestration is removed from this slice.
- Removed checkpoint persistence and resume semantics; retries now reprocess a
  complete item from the beginning.
- Reworked source processing into ordered acquire/parse/raw-persist/apply
  phases: raw rows commit first, canonical apply is transactional, and phase
  failures stop the item instead of continuing row-by-row. The normal recovery
  path is a new full run; the old row-issue interactor is no longer active.
- Added explicit input contracts to all application interactors and concise
  YARD documentation for interactors and public helper methods.
- Routed nested interactor calls through injected `option` dependencies so
  adapter and artifact orchestration remain replaceable in tests and runtime.
- Refined import orchestration interactors to use explicit monadic pipelines,
  narrow exception boundaries, and atomic claim/finalization flows without
  splitting already-simple use cases into unnecessary helpers.
- Promoted the import-refactor feedback into the Routeprint harness: explicit
  fail-fast interactor pipelines, orchestration-first `call`, real contracts,
  YARD, injected collaborators, complexity limits, realistic pipeline tests,
  and mechanical convention checks are now durable project rules.
- Fixed GitHub Actions PostGIS initialization so Rails loads `structure.sql` into a clean test database.
- Added the fixed-wing airport reference foundation with PostGIS points,
  localized `place_names` fallbacks, timezone verification metadata, optional
  IATA/ICAO lookup codes, and retained closed records for historical travel.
- Kept domain vocabularies, code formats, and timezone workflow rules in the
  application layer instead of encoding them as database `CHECK` constraints.
- Added ADR 0006 defining Routeprint's dual representation of airport-local
  schedule times and UTC instants, IANA timezone snapshots, conservative DST
  resolution, duration semantics, future-flight recalculation, historical
  provenance, and privacy boundaries.

## 2026-07-09

- Strengthened the frontend architecture and UI-kit guidance from the Wild
  Waters frontend workflow: Rails/Inertia boundaries, component ownership,
  shadcn-first composition, Routeprint wrapper layering, and frontend quality
  gates are now explicit in ADRs and the design guide.
- Added password reset request and consume flows with digest-backed reset
  tokens, generic reset responses, reset mailer templates, password-policy
  enforcement, all-session revocation after reset, and minimal Inertia reset
  pages.
- Hardened the auth foundation boundary so `UserIdentity` metadata rejects
  external token-like fields, security docs capture session cookie and token
  storage rules, and TODO tracks deferred rate limiting, email verification,
  OAuth, and connected accounts.

## 2026-07-08

- Added typed runtime configuration loading through `BootConfig` and
  `ApplicationConfig`, then routed database, Puma, Action Cable, mailer URL,
  storage, logging, CI, and queue settings through the config objects.
- Added password registration, sign-in, sign-out, signed user-session cookie
  handling, current-session resume, last-seen throttling, suspended-user
  rejection, and a minimal protected dashboard for the auth foundation.
- Added the first authentication foundation implementation slice: account,
  identity, and user-session schema; core auth models; token digest helpers;
  password policy validation; email normalization; factories; and model/lib
  specs.
- Switched Rails schema dumps to SQL format and generated `db/structure.sql`
  plus `db/queue_structure.sql`.

## 2026-07-07

- Bootstrapped Routeprint from a fresh Rails scaffold.
- Started adapting the Wild Waters harness for Routeprint.
- Added initial Routeprint documentation, ADRs, PostGIS migration, and empty
  Inertia React shell.
- Expanded README and harness documentation from the Wild Waters control plane,
  adapted Routeprint source maps, security guidance, frontend design workflow,
  and project-local skills links.
- Added compact-output tooling regression coverage, Routeprint frontend test
  helpers, and a fuller map/geospatial ADR.
- Added ADR metadata headers, a linked ADR index, and README SDD Level 0-3
  guidance.
- Added project skill-routing guidance, compact OpenSpec skill adapters,
  lazy-loaded OpenSpec workflow references, and tooling regression coverage for
  the Routeprint agent harness.
- Added a compact `make agent-state` workspace snapshot and mechanical checks
  for sensitive logging filters and secret-like examples.
- Added the generated OpenSpec command delivery config under
  `config/openspec/config.json`.
- Started the authentication foundation change with ADR 0005 and OpenSpec
  artifacts for staged Wildwaters auth transfer.
# 2026-07-14

- Added an admin-only airport catalog workspace with pagination, editing, deletion safeguards, and Wild Waters-inspired navigation.
