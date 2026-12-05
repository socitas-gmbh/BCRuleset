# Spec — socitas-gmbh/BCRuleset#23: a v2 change needs two PRs (next first, then promotion)

Ticket: socitas-gmbh/BCRuleset#23 · Persona: ruleset maintainer changing the productive v2 rules · Route: spec

## Problem
A change to a productive v2 file (`SOCITAS.ruleset.v2.json`, `SOCITAS.test.ruleset.v2.json`,
`SOCITAS.analyzers.v2.json`) is accepted by the promotion check only when it equals its `next` file
as it already is on the target branch. Every v2 change therefore costs two PRs (first `next`, then the
promotion), even when the maintainer does not need the preview in between.

## Must
- M1 A PR may change a v2 file and its own `next` file together: the promotion check accepts a changed
  v2 file whose content equals its `next` file in that PR.
- M2 A changed v2 file that equals its `next` file on the base branch is still accepted, also when the
  same PR changes that `next` file further (today's promotion route, unchanged).
- M3 A changed v2 file that equals its `next` file neither in the PR nor on the base branch fails the
  check, and the failure names the file.
- M4 The v2 change docs (`docs/v2-aenderungen.md`, and the v2 overview `docs/v2.md` where it describes
  the change process) describe both routes: the one-PR route and the preview-first route (propose,
  preview, impact report, promotion), and state that the one-PR route lands without a preview / impact
  report.

## Must not
- N1 A change to a v1 ruleset file (`SOCITAS.ruleset.json`, `SOCITAS.test.ruleset.json`) never passes.
- N2 Each v2 file is compared only with its own `next` file (never another pair's).
- N3 The other existing rejections stay: a deleted v2 file, or a changed v2 file whose `next` file
  exists neither in the PR nor on the base branch, fails.
- N4 Changes to `next` files alone (a proposal) keep passing.

## Acceptance
- AC1 WHEN a PR changes a v2 file and its `next` file to the same content THE SYSTEM SHALL pass the
  promotion check (covers M1) — route test_cmd
- AC2 IF a PR changes a v2 file so it differs from its `next` file both in the PR and on the base branch
  THEN THE SYSTEM SHALL fail the promotion check and name that file (covers M3) — route test_cmd
- AC3 IF a PR changes a v1 ruleset file THEN THE SYSTEM SHALL fail the promotion check (covers N1) —
  route test_cmd
- AC4 WHEN a PR changes a v2 file to its `next` file on the base branch and also changes that `next`
  file THE SYSTEM SHALL pass the promotion check (covers M2) — route test_cmd
- AC5 IF a PR changes a v2 file to the content of a different pair's `next` file THEN THE SYSTEM SHALL
  fail the promotion check (covers N2) — route test_cmd
- AC6 WHEN a reader follows the v2 change docs THE SYSTEM SHALL describe both the one-PR route and the
  preview-first route, including that the one-PR route has no preview / impact report (covers M4) —
  route test_cmd (a Pester check over `docs/v2-aenderungen.md` and `docs/v2.md`)

## Out of scope
- The CI preview compile and the impact report themselves.
- DC0011 (separate ticket).
- The separate "v1 rulesets are frozen" CI step, coverage and generator checks.

## Open (implementer's call)
- How the check is structured, its messages beyond naming the file, the CI step name/comment in
  `validate.yml`, and the doc wording and placement.
