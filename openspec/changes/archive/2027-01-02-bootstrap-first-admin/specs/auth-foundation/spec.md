## MODIFIED Requirements

### Requirement: Account Identity
Routeprint SHALL persist account-level identity separately from authentication
methods and SHALL normalize account email addresses before validation.

#### Scenario: Register account identity
- **WHEN** a visitor registers in development or test with a valid email, locale, password, and matching password confirmation
- **THEN** Routeprint creates a user with a normalized unique primary email
- **AND** the user is active with the member role

#### Scenario: Reject duplicate account email
- **GIVEN** an account already exists for an email address
- **WHEN** a visitor registers with the same email using different casing or whitespace
- **THEN** Routeprint rejects the registration without creating a second user

#### Scenario: Suspend account
- **GIVEN** a user has suspended status
- **WHEN** Routeprint evaluates account status
- **THEN** the user is treated as suspended and not active for authentication

### Requirement: Password Authentication
Routeprint SHALL support password registration in development and test,
login, logout, and protected page access without exposing sensitive failure details.

#### Scenario: Register with password
- **WHEN** a visitor submits valid registration credentials in development or test
- **THEN** Routeprint creates the account, creates a password identity, signs the user in, and redirects to a protected Routeprint page

#### Scenario: Reject invalid registration
- **WHEN** a visitor submits an invalid email or password under open registration
- **THEN** Routeprint keeps the visitor anonymous and returns validation errors without creating an account

#### Scenario: Sign in with password
- **GIVEN** an active user has a password identity
- **WHEN** the visitor submits valid login credentials
- **THEN** Routeprint signs the user in and creates a fresh user session
- **AND** redirects the user to the home map at `/`

#### Scenario: Reject invalid login
- **WHEN** a visitor submits an unknown email or incorrect password
- **THEN** Routeprint rejects the login with a generic credentials error

#### Scenario: Reject suspended login
- **GIVEN** a user has suspended status
- **WHEN** the user submits otherwise valid login credentials
- **THEN** Routeprint rejects the login with the same generic credentials error used for invalid login

#### Scenario: Sign out
- **GIVEN** a user is signed in
- **WHEN** the user signs out
- **THEN** Routeprint revokes the current user session and clears the user-session cookie

#### Scenario: Protect dashboard
- **WHEN** an anonymous visitor requests the dashboard
- **THEN** Routeprint redirects the visitor to sign in

#### Scenario: Access dashboard
- **GIVEN** a user is signed in
- **WHEN** the user requests the dashboard
- **THEN** Routeprint renders the dashboard for that user without exposing session tokens in Inertia props

## REMOVED Requirements

### Requirement: Single-owner production registration
**Reason**: An email match cannot establish operator identity.
**Migration**: Remove both email settings and use the interactive task only on empty installations. Existing roles remain unchanged.

## ADDED Requirements

### Requirement: Closed production registration
Production SHALL have no public sign-up endpoints or sign-up invitation.
Public registration where enabled SHALL create only members.

#### Scenario: Visitor in production
- **WHEN** a guest opens sign-in or sends GET or POST to /sign_up
- **THEN** sign-in offers no registration link and both sign-up methods return 404 even with legacy email settings
- **AND** existing accounts can still sign in

#### Scenario: Local registration
- **GIVEN** development or test
- **WHEN** a visitor signs up with valid credentials and a submitted admin role
- **THEN** the new account is a member

### Requirement: First administrator provisioning
Only an operator with an interactive terminal SHALL be able to bootstrap
the first administrator through the task. Inputs SHALL be hidden and
excluded from command arguments, environment, logs and diagnostic output.

#### Scenario: Empty installation
- **GIVEN** no users exist
- **WHEN** an operator enters a valid email and matching valid passwords
- **THEN** one active admin and a password identity are created atomically
- **AND** the admin can authenticate and no session is issued by the task

#### Scenario: Existing or concurrent account
- **WHEN** a user already exists or two operators race to initialize the installation
- **THEN** only the first creation can succeed and existing accounts and credentials are unchanged

#### Scenario: Invalid or unavailable input
- **WHEN** input is invalid, interrupted, or supplied without an interactive terminal
- **THEN** the task exits unsuccessfully without creating an account or printing credentials

#### Scenario: Remote execution
- **WHEN** the operator invokes make production-admin-create
- **THEN** Kamal runs the fixed interactive task in the current release using the operator terminal
- **AND** no credentials are passed as command options
