ticket: socitas-gmbh/BCRuleset#23
label: BCRuleset-23
default_branch: main
stack: powershell
build_cmd: none
test_cmd: pwsh -NoProfile -Command "Import-Module Pester -MinimumVersion 5.0; Invoke-Pester -Path ./tests -CI -Output Detailed"
lint_cmd: none
baseline: green Pester 135 passed, 0 failed, 1 skipped
ac_proof: test_cmd
docs_path: GitHub/socitas-gmbh/BCRuleset/issue-23
ticket_seen: 2026-12-05T08:44:54Z
route: spec
design_model: opus
phase: spec-approved
last_step: handoff
spec_approved: yes
worktree: /home/trto/so-vm/BCRuleset--23-v2-direct-change-with-next
tags: ruleset
state_active_move: error-label-create
ac_hash: 6412c32fc83782fa
