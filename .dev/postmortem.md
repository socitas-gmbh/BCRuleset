# Postmortem socitas-gmbh/BCRuleset#22

## Spec gaps found in build
- "SOCITAS comment rule" had no id; the architect could not find one. Resolved from the AL profile's socitas-rules-reviewer (Comments section: only XML docs + analyzer-required comments). A named id/source in the spec would have saved a round.
- Spec left the pins-file `revision` open; bumped 1→2 per docs/v2-aenderungen.md.
- AC7 was a check behaviour with no home; built as tools/Test-ExistingActions.ps1 + temp-repo tests, not wired into validate.yml (it would block in-place tightening).

## Notifications/questions
- None needed; no notify-and-ask event fired. M8 gate satisfied (the #23 PR was merged before the build started).

## What caught what
- Three-way review: code-vs-tests found 2 real test gaps (deleted file, BaseRef across commits) via surviving mutants; code-vs-spec and tests-vs-spec caught nothing.
- code-review (high): found tool passed on invalid BaseRef (fixed). Rejected: wire into validate.yml (blocks later in-place tightening; free choice, named in PR), one-PR-route warning concern (spec M4 decision), test rulesets not covered (nit), AC9 global "no 1.3.1" match (intentional per M7).
- security-review: nothing. Secret scan clean.
- Build lanes: done in one session (small data change), not two separate lanes; plan came from the architect agent.

## Rule proposals (draft)
- flow: have ticket-spec's check step treat an unwired new guard tool as an explicit PR note, as done here.
- app: a spec that names "the SOCITAS rule X" should carry its id or source.

## Flow-invariant audit
- Invoked: tests-first/red-green, never weaken tests, hard floor. In the way: none. Bought nothing: security-review on a data-only change.
