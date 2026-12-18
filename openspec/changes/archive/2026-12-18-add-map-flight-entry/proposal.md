# Proposal

## Why

Recording multiple flights requires leaving the map and opening separate search dialogs for each airport and carrier. Keep the map usable throughout entry.

## What Changes

- Move new flight entry to a collapsible home panel and redirect the legacy new URL.
- Offer automatic inline lookup on creation and editing.
- Refresh the signed-in owner's map after saving and prepare an empty form.
- Defer both return and onward flight shortcuts.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `manual-flight-history` covers inline selection and the new save destination.
- `home-map-shell` covers panel layout, camera and route refresh.

## Impact

Rails flight and home responses, picker queries, React forms, MapLibre camera, translations and tests. Existing database, policies and dependencies remain in place.
