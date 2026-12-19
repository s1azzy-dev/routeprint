## Context

The existing queue, password identity and import transactions provide the necessary boundaries.

## Goals / Non-Goals

Protect local application paths. Live proxy, SMTP, backups and infrastructure checks remain release work.

## Decisions

Generate tokens inside the worker, enqueue only an identity identifier or nil, and submit the fragment in a filtered body. Lock the digest lookup in the password transaction. Rate limit by client IP. Use bounded Net::HTTP chunks, allowlisted diagnostics and UTF-8 CSV parsing. Preserve existing source links and abort unsafe reconciliation.

## Risks / Trade-offs

Workers must run for email. Per-process limits need an edge limit across replicas. Roll back web and worker together and request a new link. Full catalog exclusions require reviewed provenance.

Known out-of-scope facilities are counted, closed rows need prior links, and local XP names carry provenance.
