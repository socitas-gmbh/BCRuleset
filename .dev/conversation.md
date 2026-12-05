## Routing
- Route: spec. Config change, but adding DC0011 now breaks tools/Test-RulesetCoverage.ps1 ("Ids not in the inventory"): pinned ALCops 1.3.1 has DC0001-DC0010 only; DC0011 first ships in 1.4.0 (verified: strings of ALCops.DocumentationCop.dll in nuget 1.3.2 / 1.4.0 / 1.4.1).
- Design model: opus
## Triage
- Blockers: none. Already implemented: DC0011 absent from v2/*.json, v2/next/*.json, v2/rule-inventory.json.
- Promotion guard (tools/Test-V2Promotion.ps1): v2/ files may only change to equal v2/next as of base -> next first, promote in a second PR (precedent #15/#16/#18, #19/#20/#21).
- Test ruleset next/v2 is generator output (tools/Build-TestRuleset.ps1), never hand-edited.
## Open decision for design
- How to land DC0011 given the pin: (a) bump ALCops pin to >=1.4.0 in v2/next (inventory regenerated, scope beyond the ticket), (b) add entry now and relax coverage, (c) wait for the pin bump.
## Ticket input since 2026-12-05T08:44:51Z
- 2026-12-05T08:44:52Z · TobiasTraub · field · labeled ready-for-agent
- Judge: New input → Resume the design session (0.94)
## Design findings
- DC0011 in ALCops 1.4.1 = PragmaDisableRequiresComment: "Pragma that disables warnings should have a comment explaining why" — fires only on `#pragma warning disable` with no trailing comment / comment on the line above (strings of ALCops.DocumentationCop.dll 1.4.1; absent in 1.3.1).
- SOCITAS comment rule (trto-al 18.5.0 agents/socitas-rules-reviewer.md:45) keeps "comments an analyzer rule requires" (LC0002 Commit, LC0069 empty statement) — so a DC0011 comment would be allowed; v2/next already has DC0001-DC0003 (comment-requiring) at Warning/Error. Ticket premise ("cannot both be satisfied") contested.
- ALCops 1.3.1 → 1.4.1 adds 9 ids: AC0033-35, DC0011, FC0008, PC0039-41, TA0002 (strings diff, validated against v2/rule-inventory.json).
- Repo precedent for unpinned ids: docs/v2.md:97 (SC0046-SC0052 wait for a release + pin bump); pin-bump procedure docs/v2-aenderungen.md:15-21 (next pins, next inventory, action for every new id).
- Judge: DC0011 aim → Keep DC0011 on (0.55, ASK). Asked the user (evidence above).
- **User decision:** "it gets set to non in v2 and v2next" → DC0011 action None in v2 and v2/next, as ticketed (premise challenge heard, overruled).
- Asked "Pin": user answered "issue 23 will fix it". Checked #23 body: only one-PR v2+next promotion; Out of scope "DC0011 (separate ticket)". Judge: Pin vs #23 → #22 bumps to 1.4.1 (0.6, ASK).
- **User decision (Pin vs #23):** #22 bumps ALCops to 1.4.1 in v2 and v2/next, one PR, built after #23 merges; DC0011 None; the other 8 new ids (AC0033-35, FC0008, PC0039-41, TA0002) at the ALCops default severity, to be tightened later; inventory regenerated.
- Rejected: relax coverage check; separate pin-bump ticket; next-only bump.
- Generated the 1.4.1 inventory (tools/Get-RuleInventory.ps1, alcops=1.4.1 pins in scratchpad, exit 0). New-id defaults: Info = AC0033, AC0034, DC0011, PC0041; Warning = AC0035, FC0008, PC0039, PC0040, TA0002. Also DC0009 title changes ("Events must include XML documentation comments").
- Judge: Rollout → take ALCops defaults as decided (0.87, DECIDE).
- Judge: Spec go → Go (0.85, ASK). Fixed M8 (no stacked fallback, per the user decision). **User: Go.**
## Verify (§4, sonnet)
- Fixed mechanically: AC8 route → script (promotion + v1-frozen checks run against the target, not under Pester); AC3 marked needs-network; M4/AC5 no longer name the inventory field; Open line on the next-only inventory file removed.
- Kept: AC7/AC9 test_cmd (the build writes those tests; a baseline from the target branch is the implementer's call); M8 "no stacked fallback" (user's ordering decision, not design); AC6 "generator output" (ticket AC3 + repo rule: the test ruleset is never hand-edited).
- No contradiction with invariants.
