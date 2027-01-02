# Single-owner production launch

See the [production roadmap](PRODUCTION_PLAN.md) for long-term operational
requirements, monitoring options and work beyond the first release.

One owner, one x86_64 Linux VPS, Docker, Kamal 2, PostgreSQL/PostGIS and
GitHub Actions. Keep Compose for development. Promote a verified commit from
`main` manually. Guests see an empty map. Registration accepts one configured address.

**Current stage · 2027-01-01** — planning, no VPS required. [CI for dc352f7](https://github.com/s1azzy-dev/routeprint/actions/runs/53131212083)
passed all five jobs. The [audit](AUDIT_2026-12-19.md) records earlier
production image smoke tests and catalog replays. The repository currently
has [CI](../.github/workflows/ci.yml), a [Dockerfile](../Dockerfile) and
[production settings](../config/environments/production.rb). Deployment
configuration, release automation and a tested recovery procedure are pending.

Work through 1–5 before renting a server. Each section is a separate work
package. Use the [development workflow](DEVELOPMENT.md) for implementation.
Get approval for access changes, services and publication before using them.
Check items only after verification. Keep sanitized evidence with the PR or
deployment, including SHA, image digest, test date, result and recovery time.
Keep credentials, private records and provider payloads out of evidence.

## 1. Launch decisions and open questions

### Agreed scope

- Target a single Ubuntu or Debian VPS. Choose the provider and a Routeprint
  domain later. Start with Cloudflare Free for DNS only. Budget for
  RUB 1,000–2,000 per month including the domain, VPS, backups and monitoring.
  Confirm the total before purchasing anything.
- Run PostgreSQL/PostGIS in a separate Kamal-managed container on the same
  VPS as web and worker. Keep both databases on persistent storage.
- After CI passes on `main`, automatically build, test and publish the image
  to private GHCR. Deploy only by manual dispatch from GitHub Actions.
- Keep the last five successfully deployed images selectable for rollback.
  Allow up to five minutes of planned downtime for migrations when needed.
- Keep logs locally on the VPS with Docker-managed rotation and size limits.
  No external log collector is planned for launch.
- Use GitHub Actions Secrets for deployment and keep independent recovery
  copies in Bitwarden. No Bitwarden access is required by the workflows.
- Serve an empty public map. Never include the owner's routes, counts,
  airports, files or history in guest responses, including Inertia props.
- Use the normal public sign-up form. Accept only the normalized email in
  server-side `REGISTRATION_EMAIL`. Missing or blank configuration closes
  registration. For all other addresses and already registered accounts,
  return the same localized error (“Регистрация сейчас закрыта” in Russian).
  Keep configured addresses out of public responses. Defer application mail.
- Assign the admin role automatically at registration when the accepted
  normalized email is in the comma-separated server-side `ADMIN_EMAILS` list.
  Otherwise create a member. This list grants no permission to register.
- Defer password recovery to SMTP rollout. No custom reset command or
  offline recovery feature for this release.
- Use UptimeRobot and Healthchecks.io for email alerts independently of Rails.
- Allow up to 24 hours of data loss (RPO). Restore service within 24 hours
  of total host loss (RTO), including replacement provisioning and DNS.
  Back up both PostgreSQL databases. Exclude raw reference files only after
  the [restore rehearsal](#5-prove-recovery-and-prepare-operations-locally)
  passes with empty storage. Future user uploads require a separate policy.

### Decisions and tests before exposure

- [ ] Resolve the first-registration risk before launch. [Registration](../app/controllers/registrations_controller.rb)
  immediately starts a session. Without mailbox verification, anyone who
  registers the configured admin address first gains admin access, including
  catalog edits and imports. A generic error cannot prevent this. Proposed
  mitigation: temporarily restrict sign-up GET and POST to the owner's IP
  at the proxy, register via the normal form, then close registration.
  Repeat on any fresh installation. If the address is unexpectedly taken,
  stop launch, revoke access and investigate changes before proceeding.
- [x] [Request tests](../spec/requests/production_registration_spec.rb)
  cover production eligibility, normalized roles, ignored client roles,
  concurrent requests and localized HTTP 422 responses. An existing user,
  including a suspended one, closes registration even if settings change.
  Role changes in config do not change stored privileges on sign-in.
  [Boot coverage](../spec/configs/application_config_spec.rb) checks that
  production loads both settings. Development and test keep open sign-up.
- [ ] Before first sign-up verify the owner is in both settings. A blank
  admin list creates a member. An eligible address with invalid credentials
  receives validation feedback, so do not rely on the email being secret.
  Clear `REGISTRATION_EMAIL` and restart web after sign-up to keep it
  closed even if the last account is removed. Before rolling back to a
  build without these checks, block registration at the proxy.
- [ ] Disable password reset links, routes and delivery while application
  mail is off. Keep audit 04 open.
- [ ] With DNS only, verify TLS at Kamal and test client IP handling and
  abuse limits across processes before exposing sign-in or registration.
  Test direct access to the origin and ensure caches cannot serve one
  user's authenticated responses to another visitor.
- [ ] Test both monitoring services and review outbound data.
  [UptimeRobot](https://uptimerobot.com/pricing/) checks the public HTTPS
  site externally. Local checks report only success or failure to
  [Healthchecks.io](https://healthchecks.io/pricing/) for host resources,
  database connectivity, queue progress, application errors and backup age.
  Keep ping URLs secret. Send no logs, emails of users or request payloads.
  Verify alerts for failures, missed reports and recovery with Rails mail off.
- [ ] Confirm the off-host destination, retention and key custody in section 5
  before connecting any external storage.

### Twelve-Factor review

Static review of `dc352f7` against [The Twelve-Factor App](https://12factor.net/).
The checks below distinguish current code from deployment work still to test.

| Factor | Current evidence and remaining work |
| --- | --- |
| I. Codebase | One Git repository supplies web, worker and administrative tasks. Trace each deployment to its commit. |
| II. Dependencies | Bundler and npm lockfiles and the [Dockerfile](../Dockerfile) declare dependencies. Verify a clean build without host tools or caches. |
| III. Config | [Settings](../config/initializers/01_settings.rb) read deployment values from the environment. Check for unsafe defaults and build-time coupling to credentials. |
| IV. Backing services | Database and mail endpoints are configurable. Verify a replacement database can be selected without rebuilding. |
| V. Build, release, run | Build assets once. Use the selected release image and runtime configuration for database preparation before web serves traffic. Record configuration revisions with image digests. |
| VI. Processes | Sessions persist in PostgreSQL. Local import files require a shared host volume. [Credential limits](../app/controllers/concerns/authentication.rb) live in process memory and reset on restart. |
| VII. Port binding | Thruster serves HTTP on port 80 with Puma behind it. Verify proxy routing with the release image. |
| VIII. Concurrency | [Development](../docker-compose.yml) separates web and jobs. Verify independent restarts, connection budgets and scheduler behavior with overlapping releases. |
| IX. Disposability | Exercise both graceful shutdown and sudden termination during an import. |
| X. Dev/prod parity | Development and CI use PostgreSQL 18/PostGIS 3.6. Development and production configure Solid Queue. Rehearse the production image with real workers. |
| XI. Logs | [Production Rails](../config/environments/production.rb) writes tagged events to stdout. Verify every process and Docker rotation below. |
| XII. Admin processes | The web entrypoint invokes Rails database preparation as a separate command. Run manual seeds and maintenance with the same release image and configuration. |

The shared volume is a deliberate single-host constraint. Revisit storage
before splitting web and workers across hosts. Test that rate limits survive
process replacement and apply across concurrent web processes before exposure.

## 2. Prepare the runtime without a VPS

- [ ] Add a configuration template with placeholders and a preflight check.
  Match [settings](../config/initializers/01_settings.rb), [databases](../config/database.yml)
  and [mail sender](../app/mailers/application_mailer.rb). Fail before
  promotion on missing required values or development defaults. Test with
  disposable credentials and verify negative cases without printing values.

| Scope | Inputs to verify |
| --- | --- |
| Web and worker | Production Rails environment, `RAILS_MASTER_KEY`, `APP_HOST`, HTTPS URLs, `SOLID_QUEUE_IN_PUMA=false`, `ACTIVE_STORAGE_SERVICE=local` |
| Registration | Server-only `REGISTRATION_EMAIL` and `ADMIN_EMAILS`. Keep both out of Inertia props, assets and logs. |
| Database | Private `DB_HOST`, `DB_PORT`, `DB_USER`, distinct `DB_NAME` and `DB_QUEUE_NAME`, `ROUTEPRINT_DATABASE_PASSWORD` |
| Capacity | `RAILS_MAX_THREADS`, `JOB_CONCURRENCY`, `DB_POOL`, `DB_MAX_CONNECTIONS`, `IMPORT_ITEM_TTL_MINUTES`, `RAILS_LOG_LEVEL` |
| Future application mail only | `MAIL_FROM`, `SMTP_ADDRESS`, `SMTP_PORT` (default 587), `SMTP_USERNAME`, `SMTP_PASSWORD`, STARTTLS |
| Operations | SSH identity and pinned host key, GHCR publish and pull credentials, database bootstrap access, backup keys and alert credentials, each confined to its role |

- [ ] Inventory secrets by purpose and rotation date without recording values.
  Scope production SSH, registry pull and runtime secrets to the deployment
  job. Keep build and test jobs free of production secrets. Store recovery
  copies in Bitwarden and update them on rotation. Rehearse restoring the
  deployment configuration with dummy secrets and no access to the old VPS.
- [ ] Protect local Kamal secrets in Git and the Docker context before
  creating them. Test exclusions with dummy files. Document rotation and
  recovery of credentials. Verify image layers and CI output contain none.
- [ ] Add `config/deploy.yml` for Kamal from [Gemfile.lock](../Gemfile.lock).
  Render it with dummy inputs. Define GHCR image, linux/amd64, SSH target,
  [proxy](https://kamal-deploy.org/docs/configuration/proxy/) TLS, Thruster
  port 80, internal `/up`, web and dedicated `bin/jobs` roles from the same
  image, restart policies, bounded logs and retained rollback images.
- [ ] Follow [factor XI](https://12factor.net/logs). Stream application events
  promptly to stdout and diagnostics to stderr. Keep log files and rotation
  outside the application. Configure the Docker
  [local driver](https://docs.docker.com/engine/logging/configure/) with
  explicit size and file limits. Check [Kamal logging overrides](https://kamal-deploy.org/docs/configuration/logging/)
  and verify effective settings on web, jobs, proxy and database containers.
  Exercise rotation with synthetic events, check disk usage across retained
  containers and confirm logs are readable during an incident. Capture
  sanitized failure evidence before removing containers. Local logs can
  disappear with the container or host.
- [ ] Configure a private [database accessory](https://kamal-deploy.org/docs/configuration/accessories/).
  Pin a compatible PostgreSQL 18/PostGIS 3.6 image and persist
  `/var/lib/postgresql`. Provision both databases, ownership and extensions
  from [primary](../db/structure.sql) and [queue](../db/queue_structure.sql)
  schemas with separate bootstrap privileges. Test preparation with the
  actual release permissions. Never give the application superuser access.
- [ ] Mount persistent `/rails/storage` for both roles. Verify the non-root
  user can write a file and read it from the other role after replacement.
  Document volume names, ownership and capacity. Reference files still need
  persistent local storage across routine deployments.

## 3. Rehearse the release locally

Use an isolated Docker network, disposable databases and volumes, synthetic
accounts and a production build from a clean checkout. Keep development
data separate. Provide a repeatable Make target and a cleanup procedure
scoped to the rehearsal. Record any architecture differences from the VPS.

- [ ] Keep [web entrypoint](../bin/docker-entrypoint) preparation. Test
  empty boot, upgrade and restart with the selected image. Its
  [`db:prepare`](https://guides.rubyonrails.org/active_record_migrations.html)
  runs before Thruster and Rails. Check both databases, seed behavior and
  that a restart with an up-to-date schema applies no migrations. Inject
  a failure and confirm the new web never serves and new jobs cannot start.
- [ ] Rehearse both rollout paths below. Include scheduler and worker
  restarts in the test. Verify the new worker waits for successful web
  preparation even if the host restarts during deployment.
- [ ] Check Vite assets, HTTPS redirects, allowed hosts, secure cookies,
  CSRF and internal health. Exercise sign-in, admin access and a flight
  round trip. Inspect Rails, Thruster, proxy, job and CI logs for leaks
  using synthetic markers in headers, paths, queries and form bodies.
  Include reset links, signed file URLs, cookies, flights and imports.
- [ ] Verify the Solid Queue adapter, shared queue database, connection
  budget under overlapping releases, [scheduler](../config/recurring.yml)
  and [import maintenance](DEVELOPMENT.md#import-workers). Stop the worker,
  enqueue a fixture, restart web and worker and confirm one application of
  the job. Check claimed items survive cleanup and finished runs finalize.
  Restart PostgreSQL and verify both roles reconnect.
- [ ] Send SIGTERM during a request and an active import. Verify draining,
  bounded shutdown and safe completion or recovery. Repeat with an abrupt
  worker stop. Check for abandoned claims and duplicate catalog writes.
- [ ] Run the catalog sequence in section 6 using fixtures, then replay
  representative inputs twice. Check stable links, exclusions, quarantine,
  worker heartbeats, queue age, peak memory, disk growth and duration.
  Measure space for two releases, imports and backup staging before sizing
  the host. Treat previous [rehearsal totals](AUDIT_2026-12-19.md) as examples.

### Migration compatibility

Classify the complete change from the deployed SHA to the target SHA.
Check old web and worker code against intermediate and final schemas,
new code against queued job payloads, and locks against the downtime budget.

- **Compatible rollout.** Start the new web image with the previous release
  running. [Kamal](https://kamal-deploy.org/docs/commands/deploy/) switches
  traffic after readiness. Verify both schemas and application health
  before starting the new worker. Test that the old release still works
  if preparation or readiness fails after some migrations have committed.
- **Incompatible rollout.** Prefer splitting the change across compatible
  releases. Otherwise verify a recovery point, enter maintenance, drain
  requests and jobs, stop old web, workers and scheduler, then start the
  new web image with the same entrypoint. Verify schema and application,
  start the new worker and reopen traffic. Time the whole interruption.
  Split the change if rehearsal exceeds five minutes. For example, before
  [removing the country code](../db/migrate/20261230110000_require_place_country.rb),
  refresh countries and resolve missing or conflicting links on the old release.

On failure inspect both database versions before retrying. A container
rollback does not undo committed migrations. If the old release is
incompatible, keep maintenance active and follow the rehearsed forward fix
or recovery plan. Never automatically reverse migrations on a failed probe.

## 4. Prepare release and rollback automation

- [ ] Require all [CI checks](QUALITY_SECURITY.md#ci-and-merge-gates) on the
  exact push to `main`. Automatically build once, smoke-test the image,
  then publish to private GHCR tagged by full SHA. Record the digest,
  non-secret configuration revision and schema compatibility per release.
  Protect the last five successful production images in GHCR from cleanup
  even when newer builds are published. Test locally with a disposable registry
  or fixture metadata before enabling publication. Verify that pull requests
  cannot publish and that publication never triggers production deployment.
- [ ] Add a [manual workflow](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow)
  in `.github/workflows/deploy.yml`. Default to the latest eligible build.
  Offer manual selection of retained releases by SHA for rollback. Verify
  config and schema compatibility first. Test rejection of untrusted refs, absent or
  failed CI, missing images and digest mismatches before SSH or secret use.
- [ ] Restrict production secrets to protected deployment jobs and grant the
  host read-only registry access. Serialize deploys and rollbacks without
  cancelling an active release. Dry-run selection and failure handling with
  no production credentials or live target.
- [ ] Document first bootstrap, subsequent [deploy](https://kamal-deploy.org/docs/commands/deploy/)
  with `--skip-push --version=<SHA>`, migration ordering and
  [rollback](https://kamal-deploy.org/docs/commands/rollback/) of both roles.
  Simulate a failed readiness check and a worker failure. Stop promotion on
  a digest mismatch or unhealthy role. If the previous build cannot read
  the new schema, stop writes and follow the separate recovery procedure.

## 5. Prove recovery and prepare operations locally

### Reference file lifecycle

- [ ] Before implementing cleanup, update [ADR 0003](adr/0003-import-architecture.md)
  and the affected import specs through OpenSpec. Limit cleanup to local
  reference import attachments. Keep files for 7 days after success and
  30 days after failure or partial failure. Never expire queued or running
  imports. Test boundary dates, repeated cleanup and concurrent processing.
- [ ] Preserve artifact metadata, checksums, source records, snapshots,
  links and diagnostics. Expire attachments safely without removing shared
  files. Exact replay of lost or expired input is unavailable. A new provider
  download can differ from the original.

### Backup and restore rehearsal

Proposed defaults: a systemd timer every 12 hours, PostgreSQL custom-format
dumps and an encrypted restic repository. Test with separate local storage
before considering Cloudflare R2. Keep 7 daily, 4 weekly and 3 monthly
recovery points. Measure storage and restore time before committing to a plan.

- [ ] Drain writes and pause workers and schedulers for a consistent pair
  of primary and queue dumps. Resume safely even on failure. Record release,
  database and schema versions, timestamps and checksums. Report success to
  Healthchecks.io only after both dumps are stored and verified. Test a
  failed upload, a corrupt dump and a missed run. Alert and retry before
  the last usable recovery point reaches 24 hours.
- [ ] Verify access to the restic password and recovery credentials in
  Bitwarden without the VPS or GitHub Actions. Keep recovery-only credentials
  out of routine jobs. Test that compromised routine backup credentials
  cannot erase all recovery points. Test pruning separately.
- [ ] Restore both databases into an isolated compatible PostGIS installation
  with empty Active Storage. Keep workers and outbound requests disabled.
  Reconcile missing reference attachments so no database link claims a
  missing file is readable. Never apply this cleanup to other attachments.
- [ ] Rehearse an interrupted import. Reconcile stale claims and queued jobs,
  finalize completed work and fail interrupted items missing input without
  publishing partial data. Start a fresh import from fixtures. Verify no
  duplicate effects, blocked sources or changes to historical flight links.
- [ ] Verify sign-in, a known flight, map, catalog search and import history
  without provider access. Resume workers and check new imports can store
  and read files. Record recovery steps, elapsed time and actual data loss.
  Until these checks pass, include reference files in the recovery set.

### Monitoring

- [ ] Prepare checks for HTTPS and TLS expiry, application errors, database
  health, worker heartbeat, failed and delayed jobs, disk, memory and last
  successful backup. Include a check for a host that stops reporting.
  Define thresholds, owner actions and recovery signals.
  Simulate a dead worker and stale backup. Check alerts contain no user data.

**Ready to provision** when sections 1–5 have evidence, the release can be
selected without a live target, and an isolated restore meets both recovery
targets. Record any checks that depend on real infrastructure below.

## 6. Provision and rehearse on the VPS

- [ ] Size a maintained Linux host from measurements. Initial estimate is
  2 vCPU, 4 GB RAM and 60 GB SSD. Configure Docker, updates, SSH keys,
  verified host key, restricted deploy access and firewall before DNS.
  Check exposed ports externally over IPv4 and any enabled IPv6. Only
  intended HTTP/HTTPS and restricted SSH should be reachable.
- [ ] Configure DNS, TLS and the proxy after local exposure checks pass.
  Verify both image digests and record the deployment in GitHub. Test
  redirects, host handling, certificate trust and internal health.
- [ ] Use the agreed first-registration procedure. Register through the
  form and verify automatic admin assignment. Verify sign-in, sign-out,
  session persistence and log redaction. Confirm reset endpoints are unavailable and no mail is queued.
- [ ] From an external network test the empty map, direct origin, client IP handling and limits.
  Verify registration cannot create another account, including by direct
  POST. Guests cannot read history or files. Members cannot access admin tools.
- [ ] Confirm [seeds](../db/seeds.rb) registered `country_catalog`,
  `ourairports_airports` and `wikidata_airlines`. On an existing installation
  run `bin/rails db:seed` in the release container and verify preserved IDs
  and operator settings. In Admin → Imports run Countries, Airports, then
  Airlines. Wait for each to finish. Verify provider access, totals, search,
  quarantine diagnostics and sustained worker health.
- [ ] Create, edit and delete a synthetic flight in a browser. Check history,
  OpenFreeMap tiles, geometry, counts and isolation from a second test user.
  Verify unknown airport time zones remain unresolved.
- [ ] Deploy a compatible verified build. Prove failed readiness leaves the
  prior web serving. Roll back both roles and check data, storage and queue state.
  Reboot the VPS and verify all services and volumes recover.
- [ ] Enable off-host backups. Restore one to a clean environment using the
  independent keys. Rehearse replacement-host recovery and DNS cutover.
  Test real alert delivery, log rotation and resource headroom during imports.

**Ready for personal data** only after section 6 passes. Record evidence for
[audit 07](AUDIT_2026-12-19.md). Keep registration closed. On failure, pause
writes and imports, preserve recovery points and repeat the failed checks.

## 7. Operate the single-owner installation

- [ ] After each release verify both digests, health, queue progress, map
  and storage. Review alerts and backup status daily. Check capacity,
  patches, image retention and failed imports weekly.
- [ ] Repeat isolated restores monthly and after storage or database changes.
  Review access and rotate exposed credentials immediately. For a suspected
  leak restrict access, preserve sanitized evidence and verify containment
  before reopening. Record incidents and the last successful restore.

## Before opening registration

Keep registration closed until the [launch backlog](TODO.md#p2-launch-readiness)
and [security baseline](QUALITY_SECURITY.md#security-baseline) are addressed.

- [ ] Verify shared abuse limits across web processes and trusted proxy IPs
  on the deployed recovery flow. Record evidence for audit 04. Require email
  verification, working recovery and abuse protection for registration,
  sign-in, password reset and public write endpoints.
- [ ] Complete onboarding, privacy information, export and account deletion.
- [ ] Recheck guest, owner, other member and admin access across history,
  map payloads, imports and files before enabling more accounts.
