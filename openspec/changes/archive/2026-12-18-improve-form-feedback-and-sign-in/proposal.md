# Proposal

## Why

Sign-in failures can look like ordinary text. Members who sign in successfully
land on an empty dashboard instead of their flight map.

## What Changes

- Make form failures recognizable by shape, icon and text, even without color.
- Associate each field error with its control and keep general failures visible
  in the form while users correct their input.
- Send successful password sign-ins to the home map.

## Capabilities

### New Capabilities

- `form-feedback` defines how existing form and field errors are presented.

### Modified Capabilities

- `auth-foundation` specifies the destination after password sign-in.

## Impact

Level 2 covers auth, flight creation and editing, airline submission and admin
airport editing. Scope assumes existing validation and localized messages.
Registration redirects, signed-in visitors opening guest pages, browser-native
validation, flash delivery, search states and duplicate handling stay unchanged.

Check narrow layouts, accessibility, generic login failures and authenticated
map access. No open product questions. Existing UI and routing conventions
cover this work, so no ADR, new dependencies or data changes are needed.
