# Design

## Context

Home/Show already updates MapLibre sources on prop changes (ADR 0010). Flights/Form currently owns the full entry flow.

## Goals / Non-Goals

Support rapid sequential creation, including complete schedules and both carriers. Keep editing separate. Exclude prefilling another journey, statistics and changes to flight rules.

## Decisions

- Share fields and inline comboboxes between the panel and edit page. Use installed UI controls with an asynchronous listbox so focus stays in the input. Cancel superseded work and guard against late responses.
- Keep existing authenticated endpoints, bounded results and parameter escaping. Rank airport codes before names and preserve airline review and date semantics.
- Post via Inertia with preserved state and URL. Render Home/Show on invalid creation and redirect successful creation home. Reuse Flights::Create and FormPresenter. Key the form by its request identity, keeping it through warnings and retries. Avoid optimistic inserts that might diverge from owner-scoped aggregates.
- Retain the mounted map. Fit only unseen new geometry with panel padding. No change to ADR 0010 geometry or persistence. No new ADR needed.

## Risks / Trade-offs

- Lookup frequency increases. Debounce, limit and check indexed code prefixes. Keep catalogs server-side except existing form options.
- Preserve Pundit checks, guest isolation, CSRF and no-store responses. Restrict duplicates to owned records. Use existing request diagnostics, without logging entered values.
- Test mobile keyboard, within-panel scroll, focus, double submission and repeated routes.

## Migration Plan

Deploy code and assets together. Revert together for rollback. No data migration or new services.

## Open Questions

None.
