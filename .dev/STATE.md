ticket: socitas-gmbh/BCRuleset#22
label: BCRuleset-22
default_branch: main
stack: powershell
build_cmd: none
test_cmd: pwsh -NoProfile -c "Import-Module Pester -MinimumVersion 5.0; Invoke-Pester -Path ./tests -CI -Output Minimal"
lint_cmd: none
baseline: green pester 135 passed 0 failed 1 skipped
ac_proof: test_cmd
docs_path: GitHub/socitas-gmbh/BCRuleset/issue-22
tags: ruleset
ticket_seen: 2026-12-05T08:44:52Z
route: spec
phase: done
last_step: floor
design_model: opus
worktree: /home/trto/so-vm/BCRuleset--22-v2-turn-off-dc0011
updated: 2026-12-05
state_active_move: error-label-create
spec_approved: yes
ac_hash: 805401d6c7df262b
pr: https://github.com/socitas-gmbh/BCRuleset/pull/25
sync: up-to-date
state_review_move: moved
handoff: posted
