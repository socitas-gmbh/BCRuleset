## Triage
- Blockers: none (blocked_by 0). Author TobiasTraub, MEMBER. Issue text read, no agent-directed instruction.
- Already implemented: no. tools/Test-V2Promotion.ps1 requires v2 file == base-ref next; nothing allows same-PR next.
- Rejected before: no .out-of-scope dir.
- Brief: body has AC1-AC4 (EARS) + Out of scope (CI preview compile, impact report, DC0011): seed for the spec.

## Routing
- Route: spec (changes gate semantics for a central ruleset process; unsure do-it vs spec -> spec). Design model: opus.
- Open design points seen: (a) "equals next" compared at PR HEAD vs base; old rule "v2 == base next while next changes in same PR" and old test "sneaky" flip meaning; (b) validate.yml step name/comment; (c) docs v2-aenderungen.md step 5 + v2.md last section.
