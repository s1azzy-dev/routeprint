## ADDED Requirements

### Requirement: Protected reset delivery and consumption
Routeprint SHALL limit anonymous credential writes and keep transient reset tokens out of request URLs on the wire, queue arguments and Inertia props.

#### Scenario: Request a reset
- **WHEN** an anonymous visitor supplies a known or unknown email within the rate limit
- **THEN** the request queues work and returns generic feedback
- **AND** a matching account receives a link with the token in the fragment

#### Scenario: Concurrent submission
- **WHEN** two requests submit the same current token in the request body
- **THEN** only one changes the password and revokes sessions

#### Scenario: Excess requests
- **WHEN** a client exceeds the limit for sign-in, registration or reset
- **THEN** the application rejects the request before processing credentials
