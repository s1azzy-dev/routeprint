## Why

Level 2. The December audit reproduced broken import history and identified
inconsistent airport country edits and stranded background work.

## What Changes

- Render the supported admin import states, saved totals and redirect feedback.
- Resolve country edits atomically during the existing country transition.
- Use the existing durable worker and provide explicit operator recovery.

## Capabilities

### New Capabilities

- `reference-import-execution` — durable dispatch, claims, totals and recovery.

### Modified Capabilities

- `admin-imports-ui` — safe airport and country history rows.
- `admin-airport-management` — consistent country edits.
- `form-feedback` — accessible redirect messages.

## Impact

Rails, Inertia and worker configuration. Verify concurrent delivery, rollback,
privacy and both locales. Assumes the existing queue database and bin/jobs.
No new services, auth changes, bulk repairs, provider changes or automatic
timeouts. ADR 0003 already selects Solid Queue. No new ADR or open decisions.
