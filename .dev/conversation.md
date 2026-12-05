## Routing
- Route: spec. Config change, but adding DC0011 now breaks tools/Test-RulesetCoverage.ps1 ("Ids not in the inventory"): pinned ALCops 1.3.1 has DC0001-DC0010 only; DC0011 first ships in 1.4.0 (verified: strings of ALCops.DocumentationCop.dll in nuget 1.3.2 / 1.4.0 / 1.4.1).
- Design model: opus
## Triage
- Blockers: none. Already implemented: DC0011 absent from v2/*.json, v2/next/*.json, v2/rule-inventory.json.
- Promotion guard (tools/Test-V2Promotion.ps1): v2/ files may only change to equal v2/next as of base -> next first, promote in a second PR (precedent #15/#16/#18, #19/#20/#21).
- Test ruleset next/v2 is generator output (tools/Build-TestRuleset.ps1), never hand-edited.
## Open decision for design
- How to land DC0011 given the pin: (a) bump ALCops pin to >=1.4.0 in v2/next (inventory regenerated, scope beyond the ticket), (b) add entry now and relax coverage, (c) wait for the pin bump.
