# AC7 (#22) - tools/Test-ExistingActions.ps1 -BaseRef <ref> [-RepoRoot <dir>]:
# a rule id present in the v2 or v2/next app ruleset at BaseRef must have the same action at HEAD; changed or removed ids are named, exit 1.
BeforeAll {
    . (Join-Path $PSScriptRoot 'TestHelpers.ps1')
    $script:Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    $script:Tool = Join-Path $script:Root 'tools/Test-ExistingActions.ps1'
    $script:Files = @('v2/SOCITAS.ruleset.v2.json', 'v2/next/SOCITAS.ruleset.v2.next.json')
    function Invoke-G($repo, [string[]]$a) {
        $o = & git -C $repo -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false @a 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0) { throw "git $($a -join ' ') failed: $o" }
    }
    function Put-Rules($repo, $file, $rules) {
        $p = Join-Path $repo $file; [void][IO.Directory]::CreateDirectory((Split-Path -Parent $p))
        $o = [ordered]@{ name = 'x'; rules = @($rules | ForEach-Object { [ordered]@{ id = $_[0]; action = $_[1]; justification = 'j' } }) }
        [IO.File]::WriteAllText($p, ($o | ConvertTo-Json -Depth 5) + "`n")
    }
    function New-Repo {
        $repo = Join-Path $TestDrive ('repo-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory $repo | Out-Null
        Invoke-G $repo @('init', '-q', '-b', 'main')
        foreach ($f in $script:Files) { Put-Rules $repo $f @(@('AA0001', 'Warning'), @('LC0098', 'None'), @('DC0010', 'Hidden')) }
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '-m', 'base'); Invoke-G $repo @('tag', 'base')
        $repo
    }
    function Invoke-Check($repo) {
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '--allow-empty', '-m', 'change')
        Invoke-Tool -Script $script:Tool -Arguments @{ BaseRef = 'base'; RepoRoot = $repo }
    }
}

Describe 'Test-ExistingActions' {
    It 'exits 0 when nothing changed' {
        $r = Invoke-Check (New-Repo); $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 0 when only new ids are added to <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $repo = New-Repo
        Put-Rules $repo $f @(@('AA0001', 'Warning'), @('LC0098', 'None'), @('DC0010', 'Hidden'), @('DC0011', 'None'))
        $r = Invoke-Check $repo; $r.ExitCode | Should -Be 0 -Because $r.Output
    }
    It 'exits 1 and names the id when an existing action changes in <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $repo = New-Repo
        Put-Rules $repo $f @(@('AA0001', 'Info'), @('LC0098', 'None'), @('DC0010', 'Hidden'))
        $r = Invoke-Check $repo
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'AA0001'
        $r.Output | Should -Not -Match 'LC0098'
    }
    It 'exits 1 and names the id when an existing id is removed' {
        $repo = New-Repo
        Put-Rules $repo $script:Files[0] @(@('AA0001', 'Warning'), @('DC0010', 'Hidden'))
        $r = Invoke-Check $repo
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'LC0098 removed'
    }
    It 'exits 1 when a ruleset file is deleted' {
        $repo = New-Repo
        Remove-Item (Join-Path $repo $script:Files[1])
        $r = Invoke-Check $repo
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'deleted'
    }
    It 'compares against BaseRef across several commits, not just the previous one' {
        $repo = New-Repo
        Put-Rules $repo $script:Files[1] @(@('AA0001', 'Info'), @('LC0098', 'None'), @('DC0010', 'Hidden'))
        Invoke-G $repo @('add', '-A'); Invoke-G $repo @('commit', '-q', '-m', 'change action')
        Put-Rules $repo $script:Files[1] @(@('AA0001', 'Info'), @('LC0098', 'None'), @('DC0010', 'Hidden'), @('DC0011', 'None'))
        $r = Invoke-Check $repo
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'AA0001'
    }
    It 'exits 1 and names the id when an existing id is removed from v2/next' {
        $repo = New-Repo
        Put-Rules $repo $script:Files[1] @(@('AA0001', 'Warning'), @('DC0010', 'Hidden'))
        $r = Invoke-Check $repo
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'LC0098 removed'
    }
    It 'exits 1 when BaseRef is not a commit' {
        $repo = New-Repo
        Invoke-G $repo @('commit', '-q', '--allow-empty', '-m', 'x')
        $r = Invoke-Tool -Script $script:Tool -Arguments @{ BaseRef = 'nosuchref'; RepoRoot = $repo }
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'not a commit'
    }
    It 'exits 1 when no app ruleset exists at BaseRef' {
        $repo = New-Repo
        Invoke-G $repo @('rm', '-q', '-r', 'v2'); Invoke-G $repo @('commit', '-q', '-m', 'drop'); Invoke-G $repo @('tag', 'empty')
        $r = Invoke-Tool -Script $script:Tool -Arguments @{ BaseRef = 'empty'; RepoRoot = $repo }
        $r.ExitCode | Should -Be 1
        $r.Output | Should -Match 'nothing was compared'
    }
}
