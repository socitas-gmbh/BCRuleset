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
