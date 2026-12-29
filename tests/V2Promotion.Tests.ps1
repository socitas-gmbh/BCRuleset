# AC10 (M6) - tools/Test-V2Promotion.ps1 -BaseRef <ref> [-RepoRoot <dir>]: the PR gate for non-next v2 files.
#
# Contract assumptions (beyond the task contract):
#  - The compared state is BaseRef vs HEAD (the tests commit the change, so the working tree equals HEAD).
#  - "Equals next as of BaseRef" = content of <name>.v2.json at HEAD == content of <name>.v2.next.json at BaseRef,
#    compared per pair (ruleset, test ruleset, analyzers); equal to the next file at BaseRef (promotion) OR to the next file at HEAD (one-PR change).
#  - Offending file names are printed on stdout/stderr (exit 1); exit 0 otherwise.
#  - Only the 7 governed files matter (2 v1, 3 v2, 2 v2/appsource); any other changed file is irrelevant.

BeforeAll {
    . (Join-Path $PSScriptRoot 'TestHelpers.ps1')
    $script:Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    $script:Tool = Join-Path $script:Root 'tools/Test-V2Promotion.ps1'

    $script:Pairs = @('SOCITAS.ruleset', 'SOCITAS.test.ruleset', 'SOCITAS.analyzers')
    function Invoke-G($repo, [string[]]$a) {
        $o = & git -C $repo -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false @a 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "git $($a -join ' ') failed: $o" }
    }
    function Put($repo, $name, $text) { $p = Join-Path $repo $name; [void][IO.Directory]::CreateDirectory((Split-Path -Parent $p)); [IO.File]::WriteAllText($p, "$text`n") }
    function Get-Text($repo, $name) { Get-Content -Raw (Join-Path $repo $name) }
    # Base state: v1 frozen, v2 = 'cur', next = 'proposal' (a proposal merged earlier), tagged 'base'.
    function New-Repo {
        $repo = Join-Path $TestDrive ('repo-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory $repo | Out-Null
        Invoke-G $repo @('init', '-q', '-b', 'main')
        Put $repo 'README.md' 'readme'
        Put $repo 'SOCITAS.ruleset.json' 'v1 app'
        Put $repo 'SOCITAS.test.ruleset.json' 'v1 test'
        foreach ($p in $script:Pairs) {
            Put $repo "v2/$p.v2.json" "$p current"
            Put $repo "v2/next/$p.v2.next.json" "$p proposal"
        }
        foreach ($p in 'SOCITAS.ruleset', 'SOCITAS.test.ruleset') {
            Put $repo "v2/appsource/$p.v2.json" "appsource $p current"
            Put $repo "v2/appsource/next/$p.v2.next.json" "appsource $p proposal"
        }
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '-m', 'base'); Invoke-G $repo @('tag', 'base')
        $repo
    }
    function Invoke-Gate($repo) {
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '--allow-empty', '-m', 'change')
        Invoke-Tool -Script $script:Tool -Arguments @{ BaseRef = 'base'; RepoRoot = $repo }
    }
}

Describe 'Test-V2Promotion - passes' {
    It 'exits 0 when no v1/v2 file changed' {
        $repo = New-Repo; Put $repo 'README.md' 'changed'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 when nothing changed at all' {
        $r = Invoke-Gate (New-Repo)
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 for a proposal: only *.v2.next.json changed (<p>)' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }, @{ p = 'SOCITAS.analyzers' }) {
        $repo = New-Repo; Put $repo "v2/next/$p.v2.next.json" "$p proposal 2"
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 for a promotion: <p>.v2.json now equals <p>.v2.next.json of the base' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }, @{ p = 'SOCITAS.analyzers' }) {
        $repo = New-Repo; Put $repo "v2/$p.v2.json" (Get-Text $repo "v2/next/$p.v2.next.json").TrimEnd()
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 for a promotion of all three files at once' {
        $repo = New-Repo
        foreach ($p in $script:Pairs) { Put $repo "v2/$p.v2.json" (Get-Text $repo "v2/next/$p.v2.next.json").TrimEnd() }
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 for a promotion that also proposes a new next in the same PR (compared as of BaseRef)' {
        $repo = New-Repo
        Put $repo 'v2/SOCITAS.ruleset.v2.json' (Get-Text $repo 'v2/next/SOCITAS.ruleset.v2.next.json').TrimEnd()
        Put $repo 'v2/next/SOCITAS.ruleset.v2.next.json' 'SOCITAS.ruleset proposal 3'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
}

Describe 'Test-V2Promotion - one-PR route (v2 and next change together)' {
    It 'exits 0 when <p>.v2.json and <p>.v2.next.json change to the same content (AC1)' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }, @{ p = 'SOCITAS.analyzers' }) {
        $repo = New-Repo
        Put $repo "v2/next/$p.v2.next.json" "$p new"
        Put $repo "v2/$p.v2.json" "$p new"
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 for a one-PR change of all three pairs' {
        $repo = New-Repo
        foreach ($p in $script:Pairs) { Put $repo "v2/next/$p.v2.next.json" "$p new"; Put $repo "v2/$p.v2.json" "$p new" }
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 1 when v2 equals the next of a DIFFERENT pair changed in the same PR (AC5)' {
        $repo = New-Repo
        Put $repo 'v2/next/SOCITAS.analyzers.v2.next.json' 'analyzers new'
        Put $repo 'v2/SOCITAS.ruleset.v2.json' 'analyzers new'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape('v2/SOCITAS.ruleset.v2.json'))
    }
    It 'exits 1 when a v1 change rides along with a valid one-PR change (AC3)' {
        $repo = New-Repo
        Put $repo 'v2/next/SOCITAS.ruleset.v2.next.json' 'new'
        Put $repo 'v2/SOCITAS.ruleset.v2.json' 'new'
        Put $repo 'SOCITAS.test.ruleset.json' 'v1 changed'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
    }
    It 'exits 1 naming the file when its next file exists neither in the PR nor on the base' {
        $repo = New-Repo
        Remove-Item (Join-Path $repo 'v2/next/SOCITAS.analyzers.v2.next.json')
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '-m', 'drop next'); Invoke-G $repo @('tag', '-f', 'base')
        Put $repo 'v2/SOCITAS.analyzers.v2.json' 'x'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match 'exists neither'
        $r.Output | Should -Match ([regex]::Escape('v2/SOCITAS.analyzers.v2.json'))
    }
}

Describe 'Test-V2Promotion - direct edits fail' {
    It 'exits 1 naming <f> when it is changed to something that is not the base next' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json'; p = 'SOCITAS.ruleset' },
        @{ f = 'v2/SOCITAS.test.ruleset.v2.json'; p = 'SOCITAS.test.ruleset' },
        @{ f = 'v2/SOCITAS.analyzers.v2.json'; p = 'SOCITAS.analyzers' }) {
        $repo = New-Repo; Put $repo $f 'hand edit'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape($f))
    }
    It 'exits 1 naming the file when v2 and next both changed in the PR but differ (AC2)' {
        $repo = New-Repo
        Put $repo 'v2/next/SOCITAS.ruleset.v2.next.json' 'proposal 2'
        Put $repo 'v2/SOCITAS.ruleset.v2.json' 'something else'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape('v2/SOCITAS.ruleset.v2.json'))
    }
    It 'exits 1 when v2 equals the next of a DIFFERENT pair' {
        $repo = New-Repo
        Put $repo 'v2/SOCITAS.ruleset.v2.json' (Get-Text $repo 'v2/next/SOCITAS.analyzers.v2.next.json').TrimEnd()
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
    }
    It 'exits 1 for the direct edit even when a valid promotion of another file is in the same PR, naming only the edited one' {
        $repo = New-Repo
        Put $repo 'v2/SOCITAS.analyzers.v2.json' (Get-Text $repo 'v2/next/SOCITAS.analyzers.v2.next.json').TrimEnd()
        Put $repo 'v2/SOCITAS.test.ruleset.v2.json' 'hand edit'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape('v2/SOCITAS.test.ruleset.v2.json'))
        $r.Output | Should -Not -Match ([regex]::Escape('v2/SOCITAS.analyzers.v2.json'))
    }
}

Describe 'Test-V2Promotion - v1 is frozen' {
    It 'exits 1 naming <f> when it changed' -ForEach @(
        @{ f = 'SOCITAS.ruleset.json' }, @{ f = 'SOCITAS.test.ruleset.json' }) {
        $repo = New-Repo; Put $repo $f 'v1 changed'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape($f))
    }
    It 'exits 1 when a v1 change rides along with an otherwise valid proposal' {
        $repo = New-Repo
        Put $repo 'v2/next/SOCITAS.ruleset.v2.next.json' 'proposal 2'
        Put $repo 'SOCITAS.ruleset.json' 'v1 changed'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
    }
}

# The AppSource files have their own next files under v2/appsource/next (#26).
Describe 'Test-V2Promotion - AppSource pairs' {
    It 'exits 0 for a promotion: v2/appsource/<p>.v2.json now equals its next file of the base' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }) {
        $repo = New-Repo; Put $repo "v2/appsource/$p.v2.json" (Get-Text $repo "v2/appsource/next/$p.v2.next.json").TrimEnd()
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 when v2/appsource/<p>.v2.json and its next file change to the same content' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }) {
        $repo = New-Repo
        Put $repo "v2/appsource/next/$p.v2.next.json" "$p new"
        Put $repo "v2/appsource/$p.v2.json" "$p new"
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 1 naming v2/appsource/<p>.v2.json when only that file is edited' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }) {
        $repo = New-Repo; Put $repo "v2/appsource/$p.v2.json" 'hand edit'
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape("v2/appsource/$p.v2.json"))
    }
    It 'exits 1 when v2/appsource/<p>.v2.json equals the STANDARD next file' -ForEach @(
        @{ p = 'SOCITAS.ruleset' }, @{ p = 'SOCITAS.test.ruleset' }) {
        $repo = New-Repo; Put $repo "v2/appsource/$p.v2.json" (Get-Text $repo "v2/next/$p.v2.next.json").TrimEnd()
        $r = Invoke-Gate $repo
        $r.ExitCode | Should -Be 1 -Because $r.Output
        $r.Output | Should -Match ([regex]::Escape("v2/appsource/$p.v2.json"))
    }
}
