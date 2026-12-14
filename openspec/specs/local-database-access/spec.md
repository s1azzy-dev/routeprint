# Local Database Access Specification

## Purpose

Give Routeprint agents repeatable local database access while keeping private
travel, authentication data and production systems outside that access.

## Requirements

### Requirement: Reproducible local provisioning

One documented setup command SHALL prepare, reconcile and verify the local
development and test endpoints. Ordinary setup MUST preserve application data and
keep the ordinary application and CI usable without DBHub.

#### Scenario: First use from a clean checkout

- **GIVEN** Docker Compose and the documented Routeprint prerequisites
- **WHEN** the developer runs `make dbhub-setup` on an empty local volume
- **THEN** both primary databases are prepared and diagnostics identify each target
- **AND** no interactive SQL, manual password creation or global MCP registration is required

#### Scenario: Existing data and repeated setup

- **GIVEN** an existing local volume with accounts, flights and reference imports
- **WHEN** setup runs twice or is retried after interruption
- **THEN** records, identities and existing valid credentials survive
- **AND** effective permissions match the reviewed manifest without duplicate objects

#### Scenario: Explicit disposable development rebuild

- **GIVEN** the operator selects the separate local development rebuild and the target passes identity checks
- **WHEN** the development primary is recreated
- **THEN** setup restores its schema and tool access without manual SQL
- **AND** test, both queue databases, other checkouts and shared volumes remain untouched
- **AND** neither agent SQL roles nor normal setup can trigger this reset

#### Scenario: Unexpected target or ownership

- **GIVEN** a remote endpoint, unknown cluster, mismatched database or unrelated role with a reserved name
- **WHEN** setup or an agent connection is attempted
- **THEN** the affected path stops before using or changing that target and reports a sanitized reason

#### Scenario: Schema lifecycle

- **GIVEN** an enabled checkout where a table was recreated or tests rebuilt the schema
- **WHEN** the documented preparation or verification path completes
- **THEN** the intended grants are restored or the affected endpoint stays disabled with a repair command
- **AND** new columns receive no implicit read or write access
- **AND** local grants and tooling produce no diff in tracked SQL dumps

### Requirement: Environment isolation and privacy

Each endpoint SHALL connect only to its designated primary database with a
dedicated non-owner login. The system MUST reject queue, maintenance, other
environment and production connections, even when a caller supplies overrides.

#### Scenario: Permissions hold independently of the MCP client

- **WHEN** each tool login is exercised directly against both primaries, both queues and a decoy database
- **THEN** only its designated primary accepts it
- **AND** role changes to privileged identities, schema changes, temporary objects, truncation and privilege delegation fail

#### Scenario: Private data stays out of diagnostic results

- **GIVEN** distinctive synthetic values in credentials, sessions, emails, flight history, raw imports, blobs and job arguments
- **WHEN** an agent requests those values directly, through joins, metadata, diagnostics or failures
- **THEN** no private values appear in results or tool logs
- **AND** catalog inspection still returns approved reference fields

### Requirement: Bounded inspection without routine prompts

Trusted local clients SHALL offer pre-approved read tools for SQL, metadata,
DDL, non-executing query plans and named diagnostics. Unknown tools MUST
remain unavailable. Each result SHALL identify the environment.

#### Scenario: Normal inspection

- **WHEN** an agent inspects airport columns, keys, indexes and DDL, searches a code or groups import failures
- **THEN** it receives concise results for the selected database without starting Rails or submitting a shell script
- **AND** repeating these reads requires no new approval under the supported local policy

#### Scenario: Limits and denied operations

- **WHEN** a caller requests oversized output, blocks on a lock, exceeds the time budget or attempts a write on a read endpoint
- **THEN** output is bounded or the request fails safely with no persistent changes
- **AND** a subsequent short query remains usable with the same limits

### Requirement: Controlled data changes

Every development or test mutation SHALL require explicit confirmation of
the target, typed operation, keys and scope. Writer endpoints MUST reject
SQL input and unconfirmed fixture mutations. Writes MUST preserve Rails
authorization and domain boundaries.

#### Scenario: Approved development correction

- **GIVEN** an allowed catalog correction with a preview of the target and expected row version
- **WHEN** the operator confirms the displayed change and the preview is current
- **THEN** only that correction commits and the result includes an affected count and safe identifier

#### Scenario: Rejected, stale or oversized operation

- **WHEN** approval is missing, denied or stale, parameters change, a row count exceeds the approved bound or a write fails halfway
- **THEN** the operation commits no partial changes
- **AND** no automatic retry repeats a write after an uncertain result

#### Scenario: Test fixtures and protected resources

- **WHEN** an agent inserts or updates an eligible synthetic test fixture
- **THEN** only an explicitly confirmed change within its fixture scope can commit
- **AND** deletes require confirmation even in test
- **AND** direct changes to user accounts, roles, sessions, flights, import provenance and deployment state are denied in both environments

### Requirement: Operational controls

The developer SHALL be able to check health, rotate credentials and disable
agent access without dropping databases, disturbing Rails or leaking secrets.

#### Scenario: Revocation and recovery

- **GIVEN** an active tool session
- **WHEN** the operator rotates credentials or disables access
- **THEN** old sessions and old credentials lose access, including pooled connections
- **AND** rotation restores only the approved capabilities while disabling leaves access off until explicit setup

#### Scenario: Missing dependency or unsafe configuration

- **WHEN** the database, secret, trusted policy or expected tool is unavailable
- **THEN** the affected operation fails closed with a short recovery instruction
- **AND** normal setup, development, tests and production deployment remain independent of DBHub
