## Triage
- Blockers: none (blocked_by 0). Author TobiasTraub, MEMBER. Issue text read, no agent-directed instruction.
- Already implemented: no. tools/Test-V2Promotion.ps1 requires v2 file == base-ref next; nothing allows same-PR next.
- Rejected before: no .out-of-scope dir.
- Brief: body has AC1-AC4 (EARS) + Out of scope (CI preview compile, impact report, DC0011): seed for the spec.

## Routing
- Route: spec (changes gate semantics for a central ruleset process; unsure do-it vs spec -> spec). Design model: opus.
- Open design points seen: (a) "equals next" compared at PR HEAD vs base; old rule "v2 == base next while next changes in same PR" and old test "sneaky" flip meaning; (b) validate.yml step name/comment; (c) docs v2-aenderungen.md step 5 + v2.md last section.

## Ticket input since 2026-12-05T08:44:52Z
- 2026-12-05T08:44:54Z · TobiasTraub · field · labeled ready-for-agent
- Judge: Ticket input → Resume (0.95)

## Design
- No `.ai/invariants.md` in the repo: running with the SOCITAS defaults (templates/invariants.md) only.
- Fact: all three v2 files currently equal their next files byte for byte (diff -q, 2026-12-05).
- Fact: tools/Test-V2Promotion.ps1 compares v2@HEAD with next@BaseRef; tests/V2Promotion.Tests.ps1 has "promotion that also proposes a new next in the same PR" (pass) and "sneaky" v2==next both changed in PR (fail) — the latter flips under AC1.
- Q Next compare (judge ASK, pick Accept either 0.72) → user: **Accept either**. A changed v2 file passes when it equals its next file at the PR head OR on the base branch; fails only when it equals neither. AC2 reworded accordingly; existing "promote + new proposal" case stays green, the "sneaky" case becomes a pass.
- Ambiguity pass: actors clear (any PR) · data scope clear (the three v2/next pairs, v1 pair) · boundaries: deleted v2 / missing next keep failing (existing behaviour, preserve) · errors: offending file named (AC2) · interaction: v1 frozen step and generator/coverage steps unchanged · upgrade: none. No further questions.
- Docs: v2-aenderungen.md + v2.md stay German (existing docs language); the one-PR route must say it lands without preview/impact report.
- Spec go (judge ASK, pick Go 0.92) → user: **Go**. Spec frozen 2026-12-05.
- Verify (§4, Sonnet): no violations. Handoff: acceptance.json AC1-AC6, ac_hash 6412c32fc83782fa.
