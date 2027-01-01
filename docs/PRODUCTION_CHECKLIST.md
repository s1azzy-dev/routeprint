# Routeprint production launch checklist

First launch is for one owner on a private domain. Use one VPS, Docker,
Kamal 2 and GitHub Actions. Keep Compose for development. Release from
`main` by commit SHA, with manual promotion and no required release tags.

Work through sections 1–3 before the first deployment. Rehearse sections
4–5 with disposable records before entering personal travel history.
Check each item after verification. Record the deployed SHA, image digest,
CI run and recovery test date in the deployment history. Keep secrets out.

## Starting point

Local checks on 2026-12-14 used a temporary database and a dummy Rails key.
They establish a baseline only. Repeat the checks on the target architecture.

- [x] Built the production [Dockerfile](../Dockerfile) from a clean Git snapshot.
- [x] Booted Rails with PostgreSQL 18/PostGIS 3.6 and prepared empty databases.
- [x] Received HTTP 200 on `/up` and `/`. The airport catalog was empty.

## 1. Prepare the application

- [x] Configure [production Active Job](../config/environments/production.rb) for Solid Queue.
- [ ] Verify the actual adapter in the release image. Confirm that web and
  workers share the same Solid Queue database and [scheduled import maintenance](DEVELOPMENT.md#import-workers)
  skips claimed items and closes completed runs.
- [ ] Run one dedicated `bin/jobs` role from the web image. Keep
  `SOLID_QUEUE_IN_PUMA=false`. Verify the queue database, scheduler, job
  concurrency and connection pools. Stop the worker, enqueue a test import,
  restart web and worker, then verify the job completes once.
- [x] Booted the local production image with only primary and queue databases
  on disposable PostGIS. Verified Solid Queue and a fixture job after restart.
- [ ] Set `APP_HOST` to the domain. Production uses HTTPS. Configure allowed
  hosts, proxy TLS handling, HTTPS redirects and secure cookies. Keep CSRF
  protection enabled. Verify the internal health probe still receives 200.
- [ ] Define how the owner signs up and obtains admin access privately.
  Restrict the entire site to the owner before exposing the domain, including
  registration GET and POST, sign-in, password reset and admin routes.
- [ ] Set `MAIL_FROM`, `SMTP_ADDRESS`, `SMTP_PORT` (default 587) and the
  SMTP credentials `SMTP_USERNAME` and `SMTP_PASSWORD` for STARTTLS. Test a real
  HTTPS reset link and single use. If mail is deferred for private use,
  disable the unavailable flow and test a documented owner recovery procedure.
- [ ] Check Rails, Thruster, proxy, worker and CI logs with synthetic requests.
  Exclude credentials, cookies, reset links, signed blob URLs, private flight
  data and raw imports, including sensitive values in paths and query strings.

## 2. Prepare the VPS and Kamal

- [ ] Provision a maintained x86_64 Linux VPS with Docker and a stable IP.
  Start around 2 vCPU, 4 GB RAM and 60 GB SSD. Measure headroom during
  catalog imports and while two web versions overlap.
- [ ] Configure SSH keys, host key verification, restricted deploy access,
  security updates and a firewall. Publish only the intended HTTP/HTTPS
  entrypoints and restricted SSH. Verify database and app ports stay private.
- [ ] Point DNS at the server. Check IPv6 if publishing AAAA. Configure
  [kamal-proxy](https://kamal-deploy.org/docs/configuration/proxy/) for the
  domain, automatic TLS, port 80 on Thruster and the `/up` probe.
- [ ] Add `config/deploy.yml` for the pinned Kamal version. Define the GHCR
  image, target architecture, SSH host, web and worker roles, volumes,
  restart policies, log rotation and retention of rollback images.
- [ ] Configure PostgreSQL/PostGIS as a private [Kamal accessory](https://kamal-deploy.org/docs/configuration/accessories/).
  Pin the compatible image and persist `/var/lib/postgresql` for PostgreSQL 18.
  Provision database ownership and extensions separately from runtime access.
  Verify web and worker reconnect after a database restart.
- [ ] Mount persistent storage at `/rails/storage` for both roles. Check
  permissions for the image's non-root user and read a file across redeploys.
- [ ] Define the secret sources for Rails, SSH, GHCR, database, backups and
  mail. Protect local Kamal secret files in Git and the build context.
  Supply `RAILS_MASTER_KEY` and `ROUTEPRINT_DATABASE_PASSWORD` securely at
  runtime. Verify the production boot fails safely if required secrets are missing.

## 3. Build once and deploy manually

- [ ] Restore green [CI](../.github/workflows/ci.yml). Recheck the
  [libvips installation failure](https://github.com/s1azzy-dev/routeprint/actions/runs/49263281891).
  Require all [project checks](QUALITY_SECURITY.md#ci-and-merge-gates) for
  the exact commit before promotion.
- [ ] After a green push to `main`, build one linux/amd64 production image.
  Smoke-test that image against disposable PostGIS, including migrations,
  Vite assets and the worker. Publish to private GHCR with the full Git SHA
  and record the digest. Preserve the previous working image.
- [ ] Add a [manual workflow](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow)
  in `.github/workflows/deploy.yml`. Default to the latest eligible build
  on `main`. Allow an older verified SHA. Reject untrusted refs, failed or
  missing CI, missing images and digest mismatches before reaching the VPS.
- [ ] Limit production credentials to trusted deployment jobs. Grant the
  server read-only registry access. Serialize production deploys and
  rollbacks without interrupting an active release.
- [ ] Run [Kamal deploy](https://kamal-deploy.org/docs/commands/deploy/)
  over SSH with `--skip-push --version=<SHA>`. Verify web and worker use
  the recorded image. Record the result in GitHub deployment history.
- [ ] Test migration timing. The [entrypoint](../bin/docker-entrypoint) runs
  `db:prepare` on web start only. Ensure the schema is ready before new jobs
  run and stays compatible with the previous web and worker during rollout.

## 4. Rehearse the first deployment

- [ ] Bootstrap a fresh host with Kamal using the verified image. Verify
  HTTPS, certificate trust, HTTP redirects, correct host handling and no
  direct access around the private access restriction.
- [ ] Create the owner account and verify sign-in, sign-out, session
  persistence and recovery. Confirm a guest cannot register or read history
  and a regular member cannot use admin tools.
- [ ] Verify a fresh schema load registers enabled import sources for
  `country_catalog`, `ourairports_airports` and `wikidata_airlines`.
  Fresh primary databases run seeds during preparation. For an existing
  installation run `bin/rails db:seed` in the release container. Existing
  source IDs and operator settings are preserved.
- [ ] In Admin → Imports, start Countries, Airports and Airlines in order.
  Wait for each run to finish. Verify provider connectivity, completed runs,
  applied and excluded totals, quarantine diagnostics and catalog searches.
  Keep workers running until long imports finish.
- [ ] On the real domain, create, edit and delete a synthetic flight.
  Verify history, OpenFreeMap tiles, route geometry and counts in a browser.
  Check isolation with a second disposable account.
- [ ] Deploy another verified build. Confirm a failed web health check
  leaves the previous version serving. Rehearse [rollback](https://kamal-deploy.org/docs/commands/rollback/)
  for web and worker. Verify data survives. Plan database recovery separately.

## 5. Prove recovery before entering real data

- [ ] Schedule daily encrypted off-host backups of the primary database,
  queue state and Active Storage. Coordinate the snapshots, define retention
  and acceptable data loss, and keep recovery keys accessible off the VPS.
- [ ] Restore to an isolated clean environment with compatible PostGIS.
  Verify sign-in, a known flight, its map, a stored file and queue consistency.
  Prevent replay of external side effects. Record restore time and steps.
- [ ] Reboot the VPS and verify proxy, web, worker, database and volumes
  recover automatically. Test the procedure to move to a replacement VPS
  and switch DNS.
- [ ] Monitor external HTTPS availability, application errors, worker
  failures and backlog, disk, memory, certificate expiry and backup freshness.
  Send a test alert to the owner. Verify log rotation and disk usage.

## Before opening public access

Keep the site private until the [launch backlog](TODO.md#p2-launch-readiness)
and [security baseline](QUALITY_SECURITY.md#security-baseline) are addressed.

- [ ] Require email verification, working email recovery and abuse protection
  for registration, sign-in, password reset and public write endpoints.
- [ ] Complete onboarding, privacy information, export and account deletion.
- [ ] Recheck guest, owner, other member and admin access across history,
  map payloads, imports and files before lifting the private access restriction.
