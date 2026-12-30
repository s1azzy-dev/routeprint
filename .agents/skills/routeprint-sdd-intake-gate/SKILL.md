---
name: routeprint-sdd-intake-gate
description: Use only when Routeprint task level, risk, scope, or handoff is unclear; clear Level 0-1 work stays on the Fast Path.
---

# Routeprint SDD Intake Gate

Use this router only when the Fast Path in `docs/DEVELOPMENT.md` cannot safely
classify the task. It does not implement work or replace project docs.

Do not invoke for clear Level 0-1 work.

## Load

If not already loaded:

1. Read `AGENTS.md`.
2. Read the `Fast Path` heading and classification rules in
   `docs/DEVELOPMENT.md`.
3. Read only the relevant row in `docs/CONTEXT_MAP.md`.
4. For Level 2–3 uncertainty, inspect active OpenSpec changes and the required
   capability or domain artifacts.

Reuse current evidence unless files, branch, dependencies or requested proof changed.

## Classify

Use the Fast Path levels and the Task Packet in `docs/DEVELOPMENT.md`.
Keep Level 0–1 internal. For Level 2–3, emit the full packet.
Name the observable change and the defect a new test would catch.
For unchanged behavior, select existing checks. Consult `docs/TESTING.md`
when deciding whether coverage is missing.

Ask only about material product, security, data, schema or architecture risks.
Keep SDD or OpenSpec opt-outs scoped to the current request.

## Route

- Level 0: edit the owning source and run `git diff --check`.
- Level 1: follow the Fast Path and its selected gate.
- Level 2: explore and confirm direction before `$openspec-propose`, then use
  `$openspec-apply-change` and `$openspec-verify-change`.
- Level 3: follow Level 2 and promote only the confirmed architecture decision
  to an ADR.
- Add a domain skill only when the context map routes one; do not layer generic
  planning or delivery skills onto ordinary Routeprint work.

If implementation disproves an assumption, use `$openspec-update-change` to
reconcile planning artifacts. Obtain approval for changed architecture, and use
a new change when intent changes or added work can ship independently.

## Approval

Apply the approval stops in `docs/DEVELOPMENT.md` and hard stops in `AGENTS.md`.

## Finish

Run the selected proof, check whether `CHANGES.md` is required, and report
changed files, checks, blockers, and skipped work. Never claim heuristic
inspection as mechanical proof.
