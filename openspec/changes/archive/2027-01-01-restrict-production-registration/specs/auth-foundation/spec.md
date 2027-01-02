## MODIFIED Requirements

### Requirement: Account Identity
Routeprint SHALL persist account-level identity separately from authentication
methods and SHALL normalize account email addresses before validation.

#### Scenario: Register account identity
- **WHEN** an eligible visitor registers with a valid email, locale, password, and matching password confirmation
- **THEN** Routeprint creates a user with a normalized unique primary email
- **AND** the user is active with the member role unless the production admin rule applies

#### Scenario: Reject duplicate account email
- **GIVEN** an account already exists for an email address
- **WHEN** a visitor registers with the same email using different casing or whitespace
- **THEN** Routeprint rejects the registration without creating a second user

#### Scenario: Suspend account
- **GIVEN** a user has suspended status
- **WHEN** Routeprint evaluates account status
- **THEN** the user is treated as suspended and not active for authentication

### Requirement: Password Authentication
Routeprint SHALL support password registration, login, logout, and protected
page access without exposing sensitive failure details.

#### Scenario: Register with password
- **WHEN** an eligible visitor submits valid registration credentials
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

## ADDED Requirements

### Requirement: Single-owner production registration
Production SHALL accept registration only on an empty installation for the
single configured address after trimming surrounding whitespace and ignoring
case. Only an accepted address listed in ADMIN_EMAILS SHALL receive admin
at registration. Settings SHALL NOT alter existing roles or enable admin
assignment outside production.

#### Scenario: First registration as administrator
- **GIVEN** production has no users and REGISTRATION_EMAIL matches an entry in the comma-separated admin list
- **WHEN** a visitor submits valid credentials for that address with different case and surrounding spaces
- **THEN** the new account is an active admin with a password identity and a session

#### Scenario: Initial member
- **GIVEN** the eligible production address is absent from the admin list or the list is blank
- **WHEN** a visitor submits valid credentials and requests an admin role
- **THEN** the account is a member without admin access

#### Scenario: Closed registration
- **GIVEN** the allowed address is missing or blank, the address differs even if listed as an admin, or any account exists including a suspended account
- **WHEN** a guest posts the signup form directly, with valid or invalid password fields
- **THEN** the response is HTTP 422 with the same localized closed message, “Регистрация сейчас закрыта” in Russian
- **AND** no account, identity or session is created and the server configuration is never included in page props

#### Scenario: Eligible invalid password
- **GIVEN** the production address is eligible
- **WHEN** the password fails validation
- **THEN** the visitor receives validation feedback and remains anonymous without consuming the signup opportunity

#### Scenario: Concurrent submissions
- **GIVEN** an empty production installation
- **WHEN** two eligible signup requests race
- **THEN** only one creates an account, identity and session and the other receives the closed response

#### Scenario: Configuration changes
- **GIVEN** an account already exists and registration or admin addresses change
- **WHEN** the existing user signs in with valid credentials
- **THEN** their role stays unchanged and a second registration remains closed

#### Scenario: Development and test defaults
- **GIVEN** normal development or test settings
- **WHEN** another visitor registers a distinct valid account
- **THEN** registration succeeds with the member role
