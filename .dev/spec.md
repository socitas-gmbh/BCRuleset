# Spec — socitas-gmbh/BCRuleset#22: DC0011 off in v2, with the ALCops version that carries it

Ticket: socitas-gmbh/BCRuleset#22 · Persona: SOCITAS AL developer on a v2 repo; ruleset maintainer · Route: spec

## Problem
ALCops DocumentationCop DC0011 ("Pragma that disables warnings should have a comment explaining why",
default Info, first shipped in ALCops 1.4.0) asks for a comment that SOCITAS does not want in app code.
It must be switched off in v2. It cannot be entered today: v2 and v2/next pin ALCops 1.3.1, which has
no DC0011, and the coverage check rejects ruleset ids missing from the pinned inventory. The pin has to
move to ALCops 1.4.1, which also brings 8 other new rule ids that need an explicit action.

## Must
- M1 DC0011 has action None in the v2 app ruleset and the v2/next app ruleset, with a justification that names the conflicting SOCITAS comment rule.
- M2 v2 and v2/next pin ALCops 1.4.1; every other pin stays as it is.
- M3 The committed rule inventory is the one generated from the v2 pins.
- M4 The 8 other ids new in ALCops 1.4.1 (AC0033, AC0034, AC0035, FC0008, PC0039, PC0040, PC0041, TA0002) carry the ALCops default severity from the inventory as their action, in v2 and v2/next, with a justification saying they were entered at the default, to be tightened later.
- M5 The v2 and v2/next test rulesets are the generator's output for the changed app rulesets.
- M6 v2 and v2/next change together in this one change, and every CI check in validate.yml passes on it.
- M7 The docs that name the pinned ALCops version name 1.4.1.

## Must not
- N1 The action of any rule id that exists before this change does not change.
- N2 The frozen v1 files do not change.
- N3 No CI check is weakened, skipped or relaxed to make the change pass.

## Acceptance
- AC1 WHEN the v2 app ruleset and the v2/next app ruleset are read THE SYSTEM SHALL list DC0011 with action None and a justification that names the SOCITAS comment rule (covers M1) — route: test_cmd
- AC2 WHEN the v2 pins and the v2/next pins are read THE SYSTEM SHALL name ALCops 1.4.1 and keep alCompiler, socitasCopV2 and testCop at their current values (covers M2) — route: test_cmd
- AC3 WHEN the committed rule inventory is compared with the inventory generated from the v2 pins THE SYSTEM SHALL find them equal (covers M3) — route: script
- AC4 WHEN the v2 and v2/next app and test rulesets are checked for coverage against the inventory of their pins THE SYSTEM SHALL report coverage ok (covers M1, M4) — route: test_cmd
- AC5 WHEN any of AC0033, AC0034, AC0035, FC0008, PC0039, PC0040, PC0041, TA0002 is read from the v2 or v2/next app ruleset THE SYSTEM SHALL show the action equal to that id's defaultSeverity in the inventory, with a justification marking it entered at the default (covers M4) — route: test_cmd
- AC6 WHEN the v2 and v2/next test rulesets are compared with the test-ruleset generator's output for their app rulesets THE SYSTEM SHALL find them equal (covers M5) — route: test_cmd
- AC7 IF a rule id that was in the v2 or v2/next app ruleset before this change has a different action after it THEN THE SYSTEM SHALL fail the check and name the id (covers N1) — route: test_cmd
- AC8 WHEN the promotion check runs against the target branch THE SYSTEM SHALL pass, with the v2 files equal to their v2/next files and the v1 files unchanged (covers M6, N2) — route: test_cmd
- AC9 WHEN a reader looks up the pinned ALCops version in the v2 docs THE SYSTEM SHALL show 1.4.1 (covers M7) — route: test_cmd

## Out of scope
- Changing the SOCITAS comment rule itself.
- Tightening the 8 other new ids beyond their ALCops default (a later change).
- Other DocumentationCop rules (DC0001–DC0010).
- Pins other than ALCops; the promotion guard itself (socitas-gmbh/BCRuleset#23).

## Must (ordering)
- M8 Ordering: this change lands as one v2+v2/next change on top of socitas-gmbh/BCRuleset#23's one-PR route. If #23 has not merged on the target branch when the build reaches the PR, the build stops and asks (no stacked-pair fallback).

## Open (implementer's call)
- The exact justification wording, and whether the next-only inventory file of the pin-bump procedure is used.
