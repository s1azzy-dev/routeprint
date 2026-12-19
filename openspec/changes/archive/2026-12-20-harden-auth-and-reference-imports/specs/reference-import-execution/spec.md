## ADDED Requirements

### Requirement: Bounded acquisition and safe failures
Reference imports SHALL limit response bytes during reading, preserve UTF-8 data and retain only safe failure metadata.

#### Scenario: Oversized response
- **WHEN** a chunk exceeds the remaining budget
- **THEN** processing stops before capturing the artifact

#### Scenario: Unsafe provider data
- **WHEN** a processor fails with provider text or an exception
- **THEN** run item diagnostics omit raw messages and backtraces and preserve safe codes and numeric positions

#### Scenario: Invalid source
- **WHEN** a CSV has invalid encoding or an incomplete refresh is detected
- **THEN** the existing catalog is preserved without missing-record reconciliation

### Requirement: Explicit catalog exceptions
Routeprint SHALL count known excluded facilities separately and preserve source attribution for local XP names.

#### Scenario: Mixed facilities
- **WHEN** a snapshot contains heliports, seaplane bases, balloonports or unlinked closed rows
- **THEN** those rows stay outside canonical apply and are counted separately
- **AND** only a prior source link permits a closed airport update

#### Scenario: Local XP names
- **WHEN** OurAirports lists XP as 593722 and a required CLDR translation is absent
- **THEN** the local translation retains its Routeprint provenance
- **AND** other missing translations and ambiguous matches still fail the refresh
