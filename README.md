# Routeprint

<a href="https://github.com/s1azzy-dev/routeprint/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/s1azzy-dev/routeprint/actions/workflows/ci.yml/badge.svg?branch=main" height="28"></a>
<img alt="Coverage" src="https://img.shields.io/badge/Coverage-SimpleCov-0ea5e9?style=for-the-badge" height="28">

Routeprint is a Rails/PostGIS monolith for personal travel history and travel
maps, starting with flight history.

MVP direction:

```text
Import your flight history, see every route on your personal map, keep your
travel data under your control.
```

## Documentation Map

| Need | Read |
| --- | --- |
| Context loading by task area | [`docs/CONTEXT_MAP.md`](docs/CONTEXT_MAP.md) |
| Agent workflow, commands, permissions, verification | [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md) |
| Product scope, architecture, domain, database, PostGIS | [`docs/FOUNDATIONS.md`](docs/FOUNDATIONS.md) |
| Test design and review | [Testing](docs/TESTING.md) |
| Security, coverage and CI gates | [`docs/QUALITY_SECURITY.md`](docs/QUALITY_SECURITY.md) |
| Bootstrap completion plan and evidence | [`docs/INITIALIZATION_PLAN.md`](docs/INITIALIZATION_PLAN.md) |
| Current feature specifications and active changes | [`openspec/`](openspec/) |
| Prioritized unimplemented work | [`docs/TODO.md`](docs/TODO.md) |
| Audit findings and remediation | [2026-12-19 audit](docs/AUDIT_2026-12-19.md) |
| Production operations and observability roadmap | [`docs/PRODUCTION_PLAN.md`](docs/PRODUCTION_PLAN.md) |
| Single-owner deployment and launch readiness | [`docs/PRODUCTION_CHECKLIST.md`](docs/PRODUCTION_CHECKLIST.md) |
| Architecture decisions | [`docs/adr/README.md`](docs/adr/README.md) |
| Frontend design workflow | [`docs/frontend/DESIGN_GUIDE.md`](docs/frontend/DESIGN_GUIDE.md) |
| Change history | [`CHANGES.md`](CHANGES.md) |

## Local Bootstrap

Prefer the Makefile workflow documented in
[`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md).

```bash
make setup
make doctor
make agent-verify-fast
```

Optional local database inspection for Codex uses `make dbhub-setup` on
the host, then a fresh trusted Routeprint thread. See [access, recovery
and destructive rebuild scope](docs/DEVELOPMENT.md).

Useful local targets:

- `make up` - start local containers in the foreground
- `make down` - stop local containers
- `make logs` - view web container logs
- `make bash` - shell into the web container
- `make shell` - open Rails console in the web container
- `make rubocop-check` - check Ruby style without changing files
- `make rubocop-fix` - explicitly autocorrect Ruby style
- `make test` - build test assets and run RSpec
- `make frontend-test` - run Vitest with coverage
- `make security` - run bundler-audit and Brakeman
- `make frontend-check` - run frontend format, lint, typecheck, test, and build checks
- `make frontend-verify` - run all frontend quality and build gates, including audit
- `make harness-check` - check agent paths, skills, Make targets, links, and verification rules
- `make agent-verify-fast` - run the compact agent verification loop
- `make verify` - run the full local verification gate

Default host ports:

- Rails: `http://localhost:3001`
- Vite dev server: `http://localhost:3038`
- PostgreSQL/PostGIS: `localhost:5433`

## Current Runtime Foundation

See [Gemfile.lock](Gemfile.lock) and [package-lock.json](package-lock.json) for
exact dependency versions. The current stack and features are listed below.

- Rails 8.1.4.1
- Ruby 4.0.10 with RubyGems/Bundler 4.1.2
- Node 26.15.0 LTS with npm 12.2.3
- PostgreSQL 18.6 with PostGIS 3.6.4 (the same image digest in Compose and CI)
- Optional DBHub 2.2.0 for local Codex reads and confirmed place-name changes
- Inertia Rails
- React 19.3.1
- TypeScript 6.0.3
- Vite 8.4.6
- Tailwind 4.3.5
- shadcn/ui primitives
- RSpec, SimpleCov, RuboCop
- Vitest 5.1.2 and React Testing Library
- Brakeman and bundler-audit
- OpenSpec 2.5.0
- Debian 13 (Trixie) application containers, Docker Compose and devcontainer support
- Authentication, sessions, registration, sign-in/sign-out, and password reset
- Production registration requires an empty user table and a match with
  `REGISTRATION_EMAIL`. A blank value closes registration. Matching
  `ADMIN_EMAILS` grants admin at signup only. Protect the
  [first registration](docs/PRODUCTION_CHECKLIST.md) before exposing the site.
- Successful sign-in opens the home map at `/`
- Persistent form alerts and field errors with icons and accessible descriptions
- Protected dashboard
- Private manual flight history: date-only or optional local schedule entry,
  bounded airport lookup, airline selection, duplicate confirmation, and
  owner-only detail/edit/delete pages at `/flights`
- Place and airport reference foundation with PostGIS points and localized names
- Admin-only airport catalog with pagination, editing, and safe deletion
- Canonical airport territories with English and Russian names and a versioned
  Natural Earth boundary asset keyed by country code
- Global airline search, pending submissions, historical codes and a protected
  unknown carrier for flights without a marketing airline
- Admin-only airline moderation and airport, country and airline import histories with guarded start actions
- Solid Queue for background jobs in development and production
- MapLibre home map with an OpenFreeMap vector basemap, private great-circle
  routes from flight history, and counts for repeated airport pairs

Users can record flights on the home map and edit their history at `/flights`.
Flight-history imports, travel statistics, export and broader admin features
remain planned.

## Spec-Driven Changes

Every repository task starts with the Fast Path in
[`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md). Clear Level 0–1 work stays on the
short route; use the routed SDD/OpenSpec skills when level, risk, scope, or
handoff is unclear.

| Level | Typical work | Artifacts |
| --- | --- | --- |
| 0 | Documentation, process, comments, formatting, harness-only maintenance | No OpenSpec or ADR; edit the source of truth and run the docs/style gate |
| 1 | Copy, visual polish, narrow bug or contract-preserving refactor | No OpenSpec or ADR; use the normal project loop |
| 2 | Meaningful feature, interacting mechanisms, or uncertain behavior | OpenSpec proposal, specs, design, and tasks |
| 3 | Level 2 plus a durable cross-cutting architecture decision | Level 2 plus a focused ADR |

Level 2 and 3 flow:

```text
explore -> confirm -> propose -> review -> apply -> verify -> archive
```

Use `$openspec-update-change` to revise an existing change's plan and reconcile
its artifacts before resuming apply. Use a new change when the goal changes or
the additional work can ship independently. Review the requirement diff with
`bin/openspec show <change> --diff` before implementation.

OpenSpec records current observable behavior and pending behavior changes. ADRs
record durable technology choices, system boundaries, execution and persistence
models, and design-system foundations. The ADR index lives in
[`docs/adr/README.md`](docs/adr/README.md). Future work that has not become a
change lives in [`docs/TODO.md`](docs/TODO.md).

New or changed behavior uses the Level 2 or 3 delta flow. RSpec, project
skills, permissions, and Make verification remain implementation proof.

```bash
bin/openspec list
bin/openspec list --specs
make openspec-validate
make openspec-update
make openspec-generate
```

`make openspec-update` previews upstream skill changes. `make openspec-generate`
writes upstream skills to a temporary directory for review. Follow
[`OpenSpec skill maintenance`](docs/DEVELOPMENT.md)
to refresh references while preserving Routeprint's compact wrappers.

## First Product Slices

The MVP starts with manual flight entry and the home map.

```text
manual flights and map (implemented) -> statistics -> CSV import -> App in the Air import -> export -> public launch
```

`docs/TODO.md` is the queue, not acceptance criteria. Each business slice should
start from the SDD gate and use OpenSpec/ADR when required.

## Notes

- The app is configured for PostgreSQL/PostGIS from the start.
- Local Docker and CI use `postgis/postgis`, based on the official `postgres`
  image with PostGIS extensions installed.
- For PostgreSQL 18, the container volume path is `/var/lib/postgresql`, not the
  older `/var/lib/postgresql/data`.
- MVP behavior remains flight-only even though the persistence model may later
  support broader `travel_segments.transport_mode` values.
