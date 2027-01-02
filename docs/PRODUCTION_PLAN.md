# Production operations and observability plan

This roadmap covers the first single-owner deployment through wider use.
The [launch checklist](PRODUCTION_CHECKLIST.md) owns launch decisions,
execution order and verification evidence. This document keeps longer-term
requirements and proposed work visible. A named tool or candidate threshold
does not imply approval, installation or a release gate.

## 1. Requirements

| Area | What the operator must be able to do |
| --- | --- |
| Delivery | Trace a running release to reviewed code and passing checks. Promote a tested build manually and recover from a failed release. |
| Configuration and secrets | Change settings without rebuilding. Limit access, rotate credentials and regain access after losing the server. |
| Runtime | Start, drain, stop and replace web and background processes independently. Handle interruptions without losing or duplicating work. |
| Availability | Detect a failed host from outside it. Distinguish a live process, a service ready for traffic and a working user journey. |
| Error tracking | Find new and recurring browser, server and worker errors, affected releases and actionable stack traces. |
| Logs | Reconstruct a request or job across processes. Bound disk use and keep private information out of diagnostics. |
| Metrics | See traffic, latency, errors and resource saturation over time. Compare releases and distinguish a quiet system from a broken collector. |
| Application performance and tracing | Identify time spent in the browser, web tier, database, job queue and external dependencies. |
| Database | Detect connection exhaustion, lock contention, slow queries, failed maintenance, excessive growth and dangerous schema changes. |
| Background work | Detect missing workers or schedulers, delayed jobs, failed deliveries, retries and stalled imports. |
| Product correctness | Detect stale or incomplete catalogs, broken map rendering, bad search results and failed flight saves even when HTTP requests succeed. |
| Infrastructure and cost | Track host and container capacity, certificate expiry, storage growth, network use and projected monthly spend. |
| Security and audit | Detect suspicious access, review privileged changes and restrict operational tools. Patch dependencies, images and hosts. |
| Data lifecycle | Define ownership, retention, access and deletion rules for operational data, imports, uploads and recovery copies. |
| Backup and disaster recovery | Recover on a replacement host using independently held credentials. Prove data integrity and measure time and data lost. |
| Reliability and incidents | Agree on measurable objectives, deliver actionable alerts, rehearse recovery and record lessons from incidents. |

### Constraints and proposed objectives

**Agreed limits.** One operator, one server, public empty guest map and
restricted registration. Aim for RUB 1,000 per month with a RUB 2,000 ceiling
including the domain, hosting, storage and monitoring. Allow up to five
minutes of planned migration downtime. Maximum data loss (RPO) and time to
restore service after host loss (RTO) are each 24 hours.

**Candidate service indicators and objectives.** Collect a baseline before
adopting these targets. Use rolling 30-day windows, show sample counts and
report missing measurements separately. Count planned downtime in the guest
availability measure. A 24-hour disaster recovery can breach the proposed
availability objective. Revisit that trade-off before promising availability.

| Indicator | Starting target | Measurement |
| --- | --- | --- |
| Guest availability | ≥ 99.5% | Successful external HTTPS probes of the home page divided by valid probes. About 3h36m downtime per 30 days at uniform sampling. |
| Backend request latency | p95 < 500 ms | Successful dynamic requests, excluding probes and static assets. Track failed request latency separately. |
| Airport search | p95 < 200 ms | Server response time for airport searches. |
| Map data | p95 < 1 s | Server time to build and return map data. Measure browser rendering and tile delivery separately. |
| Storage headroom | > 20% free | Track free bytes and projected time to exhaustion during imports, backups and overlapping releases. |

Low traffic can hide outages and make percentiles unstable. Use scheduled
checks and absolute failure counts alongside rates. Record a baseline during
a full catalog import and during ordinary interactive use.

## 2. Technology choices

### Agreed direction for launch

- **Runtime.** One Ubuntu or Debian VPS. Docker and Kamal manage web,
  Solid Queue and a private PostgreSQL/PostGIS container. Start with
  Cloudflare DNS only. Keep production settings in the environment, deploy
  secrets in GitHub Actions Secrets and recovery copies in Bitwarden.
- **Delivery.** CI on main builds and tests one image for private GHCR.
  Promote manually by SHA and verify the digest. Keep five successful
  production releases. Use the selected image's web entrypoint for
  `db:prepare`. Check schema and queued job compatibility before rollback.
  Rehearse both paths in the [launch checklist](PRODUCTION_CHECKLIST.md).
- **Logs.** Rails already emits request-tagged events to stdout. Route
  web, worker, proxy and database streams through Docker. Try the local
  driver with 20 MB × 5 files per container, measure total disk use and
  verify rotation. Preserve sanitized incident evidence before replacement.
- **Error tracking.** Use Better Stack Cloud Free with the Sentry SDKs
  for Rails, Solid Queue and React. Target RUB 0/month for monitoring.
  Validate the integration in P0. Sentry Cloud Developer is the fallback.
- **External checks.** UptimeRobot probes the public site independently
  of the VPS. Healthchecks.io expects periodic success signals from host,
  database, worker and backup checks. Use email alerts even while Rails
  mail is disabled. Test silence, explicit failure and recovery. Consider
  replacing UptimeRobot with Better Stack HTTPS checks only after verifying
  equivalent coverage and updating the launch checklist. Retain independent
  Healthchecks.io signals if error ingestion stops.

### Candidates for evaluation

| Need | Candidate | Decision criteria |
| --- | --- | --- |
| Backup automation | systemd timer, pg_dump, restic and off-host Cloudflare R2 | Measure dump size, backup duration and recovery on an empty host. Confirm encrypted retention and protection against deletion. |
| Historical metrics | Prometheus, Node Exporter, cAdvisor, PostgreSQL exporter and application instrumentation | Resource overhead on one VPS, bounded label counts, private endpoints and useful history. |
| Dashboards and alerts | Grafana and Alertmanager | Diagnose incidents from a small set of dashboards. Group repeated notifications and retain an external outage check. |
| Centralized logs | Loki with a compatible collector | Repeated incidents need cross-container search or longer retention. Local storage alone cannot survive host loss. |
| Tracing and APM | OpenTelemetry with Tempo or an approved APM provider | Slow requests or jobs remain unexplained by metrics and logs. Compare sampling overhead, privacy and cost before adoption. |

## 3. Instrumentation plan

### Error and log context

Use structured events with time, severity, environment, release SHA,
process role, operation, result and duration. Correlate request, job and
import run IDs in restricted logs where needed. Use route templates,
bounded status classes and provider names for metric labels. Never label
metrics with user IDs, raw paths, search terms or per-request identifiers.

### Better Stack Cloud and Sentry SDKs

Use `sentry-ruby` and `sentry-rails` in web and worker processes and
`@sentry/react` in the Inertia entrypoint. Configure Better Stack ingestion
separately for browser and server so noisy clients can be isolated. Tag
events with environment, process role and the same Git SHA across all three.
Use opaque request IDs to correlate first-party browser failures with
restricted server logs. Keep development and test traffic out of production.

Upload matching source maps privately with `@sentry/vite-plugin` from the
same build that produces the promoted image. Use the Better Stack upload
endpoint and a scoped build secret. Keep tokens out of Vite client variables,
image layers and build logs. Only the browser ingestion DSN may be public.
Remove maps from served assets and verify a rolled-back release still maps
to its original TSX source. Document how to rotate the browser DSN with
the chosen asset configuration.

[Import processing](../app/interactors/imports/process_run_item.rb) catches
processor exceptions and records a domain failure. Automatic exception
capture can miss these. Report unexpected handled failures once with
sanitized context. Count expected validation failures and quarantines
separately so bad provider rows do not generate an exception storm.
For retrying jobs, count attempts locally and report the terminal failure
once. Check for duplicates between manual reporting and automatic capture.

Follow the [security baseline](QUALITY_SECURITY.md). Exclude email addresses,
credentials, cookies, tokens, signed file links, booking references, precise
routes, form bodies, raw SQL values and provider payloads from telemetry.
Disable session replay and automatic personal context. Allowlist outbound
fields before sending. Check exception messages, breadcrumbs, URLs, headers,
Inertia props, search terms, coordinates and job arguments for leaks.
Test redaction with synthetic markers in logs, events, traces and alerts.
Keep dashboards, exporters and metrics endpoints private.

### Free plan limits and fallback

Use the [Better Stack pricing page](https://betterstack.com/pricing) as a
planning baseline. The free plan lists 100,000 exceptions per month,
10 monitors and heartbeats combined, 3 GB each for logs and traces with
three days of retention, and 30 GB for metrics. Verify error retention
separately. Check limits again after any trial ends. Keep paid upgrades
and automatic overages off.

Start with errors only. Limit repeated events before transmission while
preserving first occurrences. Track filtered, dropped and rejected counts
locally. Review consumption weekly and after deployments or bulk imports.
If quota runs low, suppress noisy sources first and preserve server and
worker coverage. Keep delivery asynchronous with bounded queues and timeouts.
Provider failure must leave requests, jobs and local diagnostics working.

If Better Stack cannot meet the P0 checks, rehearse the same tests with
[Sentry Cloud Developer](https://sentry.io/pricing/) (5,000 errors/month).
Switch ingestion DSNs, build upload settings and alert rules. Verify the
deployed browser configuration and matching maps before retiring the old
destination. Treat issue history and grouping as provider-specific.
If neither service passes, keep external reporting off and verify local
error counts and independent Healthchecks.io failure alerts.

### Dashboards and checks

| View | Signals to collect |
| --- | --- |
| Web and browser | Requests per second, p50/p95/p99 duration, 4xx and 5xx, SQL time and query count per request, Puma thread pool, Ruby memory and GC time, frontend errors and map render time. |
| Database | Primary and queue database sizes, largest tables, connection use, long transactions, slow query fingerprints, locks, deadlocks, cache hit ratio, autovacuum activity and WAL growth. |
| Jobs | Ready depth, oldest ready age, delayed and failed jobs, retries, runtime, scheduler ticks, worker heartbeat and stale claims. Check progress as well as process liveness. |
| Catalogs | Duration, last successful refresh per source, processed, applied, excluded and quarantined totals, unexpected changes in canonical counts and link integrity. |
| Flight experience | Save failures, airport lookup latency, geometry generation time, map payload duration, missing tiles and external provider failures. |
| Host and costs | CPU, memory, swap, disk and inode usage, I/O latency, network transfer, OOM events, container restarts, certificate lifetime, registry size, telemetry volume and monthly spend. |
| Recovery | Age, size and duration of the last verified backup, failed uploads, integrity checks, last successful restore, measured RPO and RTO. |

Example: an airport refresh reports success but the catalog shrinks by 20%.
Compare source counts, exclusions and links with the previous successful
run. Investigate the difference before accepting the refresh. Calibrate
anomaly thresholds by source. Never treat equal row counts as proof of quality.

### Alerts and response

| Severity | Examples | Response |
| --- | --- | --- |
| Critical | Site or database unavailable, imminent disk exhaustion, recovery point older than 24 hours, suspected data exposure | Email the owner immediately with impact, start time, release and recovery steps. Confirm receipt and containment. |
| Warning | Rising queue age, repeated exceptions, latency regression, shrinking disk margin, missed backup, certificate nearing expiry | Investigate before the next failure. Retry backups while there is still time within the RPO. |
| Informational | Deploy completed, catalog refreshed, service recovered | Record in history. Send a recovery notice for an active incident. |

Assign each alert a condition, duration, owner, next action and clear signal.
Group related failures and test delivery from outside the host. Bound
maintenance silences and check they expire. Avoid duplicate notifications
from exception tracking, metrics and external probes.

## 4. Delivery sequence

The stages describe recommended timing. The [launch checklist](PRODUCTION_CHECKLIST.md)
remains the source of release gates. Review cost, security and service approval
before adding integrations. Record evidence with each change.

### P0 · Before the first single-owner release

- [ ] Establish external HTTPS checks, local readiness checks and independent
  heartbeats. The [Rails up route](../config/routes.rb) checks boot. Also
  verify database queries, worker progress and the actual guest page.
- [ ] Verify Better Stack Free from the target VPS and browser network.
  Prefer an EU region. Record actual storage location, retention, deletion
  controls, quota reset and exhaustion behavior, and cost without a trial.
- [ ] Inspect synthetic payloads locally before enabling delivery. Trigger
  a Rails exception, failed Solid Queue job, handled import exception,
  React render error and unhandled promise rejection. Verify redaction,
  release SHA, readable stack frames and private source maps.
- [ ] Repeat a failure, resolve it and reproduce it in a later release.
  Verify grouping and owner email for both a new issue and a regression
  with Rails mail disabled. Check that retries do not flood the inbox.
- [ ] Simulate an unreachable endpoint and rate limiting. Confirm bounded
  delivery, local visibility of lost events and independent alerts.
  Record sanitized results and the selected destination or fallback.
- [ ] Rehearse log rotation, graceful shutdown, failed deployment, compatible
  rollback, interrupted import and loss of the host. Demonstrate alerts for
  a stopped worker and a failed or missing backup.
- [ ] Test encrypted dumps of both databases every 12 hours with retries.
  Evaluate 7 daily, 4 weekly and 3 monthly recovery points. Exclude raw
  reference files only after the empty-storage restore rehearsal passes.
- [ ] Write short recovery instructions and test them without the original
  server. Record the actual resource budget and cost baseline.

### P1 · After launch and representative usage

- [ ] Evaluate Better Stack metrics before running Prometheus and Grafana
  on the VPS. Collect host, database, web, worker and product metrics. Start with
  short retention and measure overhead before expanding. Compare before
  and after a release and a full import.
- [ ] Add dashboards and alert rules for the actionable signals above.
  Simulate a backlog and a missing exporter. Verify alerts and recovery.
- [ ] Review the proposed objectives against observed traffic and costs.
  Decide whether to resize the VPS or move monitoring off-host.

### P2 · Before opening registration

- [ ] Define service objectives and incident escalation. Add a scheduled
  Playwright journey using isolated synthetic data for sign-in, flight
  creation, map visibility and cleanup. Keep the guest map empty.
- [ ] Monitor suspicious sign-ins, throttling and privileged operations.
  Audit role changes, catalog edits and import decisions with restricted
  actor, action, target, time and outcome records. Test access and retention.
- [ ] Review shared abuse limits, proxy trust, mail and account recovery,
  access isolation, deletion and backup retention with the public launch gates.

### P3 · When diagnosis or scale requires it

- [ ] Trial selective sanitized log forwarding and 5% trace sampling in
  Better Stack across browser, web, database and jobs. Verify propagation
  only to trusted endpoints and measure volume. Keep error capture independent
  of trace sampling. Demonstrate a real diagnostic improvement before
  retaining another service. Measure latency and storage overhead.
- [ ] Revisit storage shared between hosts, database isolation, redundant
  capacity and off-host monitoring if one server cannot meet the objectives.

## 5. Operating routine and incident preparation

- **Every release:** record SHA, digest, configuration revision, migration
  path and rollback compatibility. Compare errors, latency and job progress.
- **Daily:** review availability, pending incidents, queue health and backups.
- **Weekly:** review security and dependency updates, disk growth, slow queries,
  catalog anomalies, image retention and upcoming certificate renewals.
- **Monthly and after storage changes:** restore in isolation, test alerts
  and recovery access, check spending and revise capacity estimates.
- **Data lifecycle:** define retention and deletion by data class for logs,
  metrics, traces, error reports, audit records, imports, completed jobs,
  expired sessions, backups and future uploads. Verify deletion and restore
  behavior. Keep recovery credentials separate from routine write access.

Prepare runbooks for downtime, disk exhaustion, database startup failure,
a stalled import, a bad deployment, lost credentials, data exposure and full
host replacement. Each should include symptoms, safe diagnostic checks,
containment, recovery, verification and escalation. After an incident record
the timeline, impact, root cause or remaining uncertainty, and follow-up
actions with an owner and a verification date.

## References

- [Twelve-Factor App](https://12factor.net/) and the repository's [deployment review](PRODUCTION_CHECKLIST.md).
- [Google SRE on monitoring](https://sre.google/sre-book/monitoring-distributed-systems/) and [service objectives](https://sre.google/sre-book/service-level-objectives/).
- [Sentry for Rails](https://docs.sentry.io/platforms/ruby/guides/rails/), [React](https://docs.sentry.io/platforms/javascript/guides/react/) and [sensitive data](https://docs.sentry.io/platforms/ruby/guides/rails/data-management/sensitive-data/).
- [Better Stack Sentry SDK integration](https://betterstack.com/docs/errors/collecting-errors/sentry-sdk/) and [private source map uploads](https://betterstack.com/docs/errors/collecting-errors/upload-source-maps/).
- [Prometheus](https://prometheus.io/docs/introduction/overview/) and [Alertmanager](https://prometheus.io/docs/alerting/latest/alertmanager/).
