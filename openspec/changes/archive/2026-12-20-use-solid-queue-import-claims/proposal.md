## Why

Use queue ownership already recorded by Solid Queue and keep admin orchestration out of the controller.

## What Changes

Replace session advisory locks with a confirmed claim check under short item and run row locks. Move catalog selection, confirmation and logging to an admin interactor.

## Capabilities

### Modified Capabilities

- reference-import-execution

## Impact

No new job identifiers, migrations or changes to the admin UI. An unreadable queue must block finalization.
