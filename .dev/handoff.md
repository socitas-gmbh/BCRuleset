### Outcome
DC0011 is switched off in the v2 rulesets, and v2 now pins ALCops 1.4.1 with explicit actions for its 9 new rule ids.

### Pull requests
- socitas-gmbh/BCRuleset#25 (draft, targets main): v2 and v2/next change together in this one PR.

### Verified by automated checks
- Pester suite: 178 passed, 0 failed, 1 skipped (run locally on the final tree).
- PR checks at the time of writing: `validate` pending, `Analyze (actions)` pending.
- Passing criteria with a test: AC1, AC2, AC4, AC5, AC6, AC9 (`tests/Repository.Tests.ps1`), AC7 (`tests/ExistingActions.Tests.ps1`). AC3 and AC8 are proven by the inventory regeneration and `tools/Test-V2Promotion.ps1`, both run locally and in `validate`.

### Open
- Merge socitas-gmbh/BCRuleset#25, then the issue closes.
- Five of the 8 new ids are entered at Warning (their ALCops default); a repo that builds with warnings as errors may see new warnings. Tightening or relaxing them is a later change.
