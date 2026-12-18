# Spec Delta

## MODIFIED Requirements

### Requirement: Password Authentication
Routeprint SHALL support password registration, login, logout, and protected
page access without exposing sensitive failure details.

#### Scenario: Register with password
- **WHEN** a visitor submits valid registration credentials
- **THEN** Routeprint creates the account, creates a password identity, signs the user in, and redirects to a protected Routeprint page

#### Scenario: Reject invalid registration
- **WHEN** a visitor submits an invalid email or password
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
