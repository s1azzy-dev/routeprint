## Why

Prevent reset link disclosure and duplicate consumption. Keep unsafe provider data out of diagnostics and protect existing reference catalogs during refreshes.

## What Changes

Queue reset delivery, replace token paths with fragments, limit anonymous writes and serialize consumption. Bound HTTP reads, validate source data and reduce unused runtime surface.

## Capabilities

### Modified Capabilities

- auth-foundation
- reference-import-execution

## Impact

Existing reset links expire operationally on rollout. Deploy web and worker together. No admin recovery or remote rollout.

Count excluded facilities and supply attributed XP fallback names.
