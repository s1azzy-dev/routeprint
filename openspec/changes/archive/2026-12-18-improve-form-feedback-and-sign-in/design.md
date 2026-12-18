# Design

## Context

The shadcn theme lacks the destructive color used by error styles. Sign-in
renders a field message above the form controls, registration supplies custom
markup and the flight form overrides error colors locally.

## Goals / Non-Goals

Reuse the form values, translations, validation and response contracts already
owned by each screen. Keep the existing submission and retry flows. ADR 0004
and the frontend design guide cover composition, so no new ADR is needed.

## Decisions

- Define a high-contrast destructive color in the existing light theme.
  Compose the installed [FieldError](https://ui.shadcn.com/docs/components/radix/field)
  and [Alert](https://ui.shadcn.com/docs/components/radix/alert) in small Routeprint
  components. Use a decorative Lucide error icon with visible text. Give general
  alerts a border and tinted surface. Remove conflicting flight overrides.
- Keep field messages adjacent to their controls. Use `data-invalid` on Field,
  `aria-invalid` and `aria-describedby` on the focusable control. Preserve the
  flight pickers' existing IDs and distinguish nested airline submission errors.
- [Toasts](https://ui.shadcn.com/docs/components/radix/sonner) suit brief save
  confirmations but can expire while users correct a form.
  [Alert dialogs](https://ui.shadcn.com/docs/components/radix/alert-dialog)
  interrupt editing and suit decisions such as deletion. Keep validation inline.
- Change only the successful POST in SessionsController to redirect to
  `root_path`. A shared redirect change would also affect existing sessions.
  Follow the redirect in RSpec and assert that the home map sees the session.

## Risks / Trade-offs

- A missing theme utility can escape component tests. Check a failed sign-in
  in a browser and inspect the production build.
- Extra icons can crowd narrow controls. Allow wrapping and keep the icon
  out of the accessible name. Test text, select and checkbox descriptions.
- A login error could reveal account status. Preserve the generic message
  and check wrong credentials and suspended accounts.

## Migration Plan

Deploy or revert the UI and redirect together. No schema, authorization,
query, background job, telemetry or session changes are needed.
