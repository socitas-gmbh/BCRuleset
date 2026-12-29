# Acceptance checks on the REAL committed files (AC5 pins, AC6, AC8, AC13).
#
# Assumed inventory shape (plan 1.1): { "analyzers": { "<Name>": [ { id, defaultSeverity, title } ] } }
#   App analyzers = every analyzer key except "TestCop"; the test ruleset covers all keys.
#   SocitasCopV2 is the key whose name matches 'SocitasCopV2'; TestCop the key matching 'TestCop'.

BeforeAll {
    . (Join-Path $PSScriptRoot 'TestHelpers.ps1')
    $script:Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
    function P($n) { Join-Path $script:Root $n }
    function Load($n) { Get-Content -Raw (P $n) -ErrorAction Stop | ConvertFrom-Json }
    function RuleIds($n) { @((Load $n).rules | ForEach-Object id) }
    function InvIds([scriptblock]$Filter) {
        $inv = Load 'v2/rule-inventory.json'
        $ids = foreach ($prop in $inv.analyzers.PSObject.Properties) {
            if (& $Filter $prop.Name) { $prop.Value | ForEach-Object id }
        }
        @($ids)
    }
    $script:AppFilter = { param($n) $n -notmatch 'TestCop' }
    $script:AllFilter = { param($n) $true }
}

Describe 'v2 inventory' {
    It 'exists' { P 'v2/rule-inventory.json' | Should -Exist }

    It 'lists exactly the SocitasCopV2 ids of the pinned release (v1.3.0 DiagnosticIds.cs: SC0001..SC0052, SC0005 retired)' {
        $inv = Load 'v2/rule-inventory.json'
        $key = $inv.analyzers.PSObject.Properties.Name | Where-Object { $_ -match 'SocitasCopV2' }
        $key | Should -Not -BeNullOrEmpty
        $ids = @($inv.analyzers.$key | ForEach-Object id)
        $expected = 1..52 | Where-Object { $_ -ne 5 } | ForEach-Object { 'SC{0:D4}' -f $_ }
        @(Compare-Object $expected $ids) | Should -BeNullOrEmpty
    }

    It 'lists TestCop id ST0001' {
        $inv = Load 'v2/rule-inventory.json'
        $key = $inv.analyzers.PSObject.Properties.Name | Where-Object { $_ -match 'TestCop' }
        $key | Should -Not -BeNullOrEmpty
        @($inv.analyzers.$key | ForEach-Object id) | Should -Contain 'ST0001'
    }

    It 'has id, defaultSeverity and title on every entry' {
        $inv = Load 'v2/rule-inventory.json'
        @($inv.analyzers.PSObject.Properties).Count | Should -BeGreaterThan 0
        foreach ($prop in $inv.analyzers.PSObject.Properties) {
            foreach ($e in $prop.Value) {
                $e.id | Should -Not -BeNullOrEmpty
                $e.defaultSeverity | Should -Not -BeNullOrEmpty -Because "$($prop.Name)/$($e.id)"
                $e.PSObject.Properties.Name | Should -Contain 'title'
            }
        }
    }
}

Describe 'AC8 - v2 app ruleset covers exactly the app analyzers' {
    It 'v2/SOCITAS.ruleset.v2.json exists' { P 'v2/SOCITAS.ruleset.v2.json' | Should -Exist }

    It 'has the same id set as the inventory (MS cops, ALCops, SocitasCopV2), no duplicates, every action set' {
        $rules = (Load 'v2/SOCITAS.ruleset.v2.json').rules
        $ids = @($rules | ForEach-Object id)
        @($ids | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name) | Should -BeNullOrEmpty
        $expected = InvIds $script:AppFilter
        $expected.Count | Should -BeGreaterThan 52
        @(Compare-Object ($expected | Sort-Object -Unique) ($ids | Sort-Object -Unique)) | Should -BeNullOrEmpty
        @($rules | Where-Object { -not $_.action }) | Should -BeNullOrEmpty
    }

    It 'the coverage tool exits 0 on it (app analyzers)' {
        $inv = Load 'v2/rule-inventory.json'
        $app = @($inv.analyzers.PSObject.Properties.Name | Where-Object { $_ -notmatch 'TestCop' })
        $r = Invoke-Tool -Script (P 'tools/Test-RulesetCoverage.ps1') -Arguments @{
            RulesetPath = (P 'v2/SOCITAS.ruleset.v2.json'); InventoryPath = (P 'v2/rule-inventory.json'); Analyzers = $app }
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
}

Describe 'AC8/AC13 - v2 test ruleset covers app analyzers plus TestCop' {
    It 'v2/SOCITAS.test.ruleset.v2.json exists' { P 'v2/SOCITAS.test.ruleset.v2.json' | Should -Exist }

    It 'has the same id set as the whole inventory incl. ST0001' {
        $ids = RuleIds 'v2/SOCITAS.test.ruleset.v2.json'
        $ids | Should -Contain 'ST0001'
        @($ids | Group-Object | Where-Object Count -gt 1) | Should -BeNullOrEmpty
        @(Compare-Object (InvIds $script:AllFilter | Sort-Object -Unique) ($ids | Sort-Object -Unique)) | Should -BeNullOrEmpty
    }

    It 'the coverage tool exits 0 on it (all analyzers)' {
        $r = Invoke-Tool -Script (P 'tools/Test-RulesetCoverage.ps1') -Arguments @{
            RulesetPath = (P 'v2/SOCITAS.test.ruleset.v2.json'); InventoryPath = (P 'v2/rule-inventory.json') }
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }

    It 'equals the output of Build-TestRuleset.ps1 (never hand-edited)' {
        $out = Join-Path $TestDrive 'generated.test.ruleset.v2.json'
        $r = Invoke-Tool -Script (P 'tools/Build-TestRuleset.ps1') -Arguments @{
            AppRulesetPath = (P 'v2/SOCITAS.ruleset.v2.json'); RelaxationsPath = (P 'v2/test-relaxations.json'); OutPath = $out }
        $r.ExitCode | Should -Be 0 -Because $r.Output
        $norm = { param($f) (Get-Content -Raw $f) -replace "`r`n", "`n" }
        (& $norm $out) | Should -BeExactly (& $norm (P 'v2/SOCITAS.test.ruleset.v2.json'))
    }
}

Describe 'AC13 - test relaxations recorded' {
    It 'v2/test-relaxations.json exists' { P 'v2/test-relaxations.json' | Should -Exist }

    It 'has a record with decision and non-empty reason for every v1 test relaxation' {
        $app = @{}; foreach ($r in (Load 'SOCITAS.ruleset.json').rules) { $app[$r.id] = $r.action }
        $relaxed = foreach ($r in (Load 'SOCITAS.test.ruleset.json').rules) {
            if (-not $app.ContainsKey($r.id) -or $app[$r.id] -ne $r.action) { $r.id }
        }
        @($relaxed).Count | Should -BeGreaterThan 0
        $recs = @(Load 'v2/test-relaxations.json')
        foreach ($id in $relaxed) {
            $rec = @($recs | Where-Object id -eq $id)
            $rec.Count | Should -Be 1 -Because "v1 relaxation $id needs exactly one record"
            $rec[0].decision | Should -BeIn 'kept', 'dropped', 'remapped' -Because $id
            [string]$rec[0].reason | Should -Match '\S' -Because "reason of $id"
        }
    }

    It 'the check tool exits 0 on the real files' {
        $r = Invoke-Tool -Script (P 'tools/Test-TestRelaxations.ps1')
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }
}

Describe 'AC5 - analyzer pins' {
    BeforeAll { $script:Pins = if (Test-Path (P 'v2/SOCITAS.analyzers.v2.json')) { Load 'v2/SOCITAS.analyzers.v2.json' } }

    It 'v2/SOCITAS.analyzers.v2.json exists' { P 'v2/SOCITAS.analyzers.v2.json' | Should -Exist }

    It 'pins alcops 1.4.1, socitasCopV2 1.3.0, testCop 0.1.0 exactly' {
        $script:Pins.alcops | Should -BeExactly '1.4.1'
        $script:Pins.socitasCopV2 | Should -BeExactly '1.3.0'
        $script:Pins.testCop | Should -BeExactly '0.1.0'
    }

    It 'uses plain versions only (no ranges, wildcards or latest)' {
        foreach ($k in 'alcops', 'socitasCopV2', 'testCop') {
            [string]$script:Pins.$k | Should -Match '^\d+\.\d+\.\d+$' -Because $k
        }
    }

    It 'lists analyzers; testAnalyzers = appAnalyzers + TestCop; SocitasCopV2 in app list' {
        @($script:Pins.appAnalyzers) | Should -Contain '${analyzerFolder}BusinessCentral.SocitasCopV2.dll'
        @($script:Pins.testAnalyzers) | Should -Contain '${analyzerFolder}BusinessCentral.TestCop.dll'
        foreach ($a in $script:Pins.appAnalyzers) { @($script:Pins.testAnalyzers) | Should -Contain $a }
        @($script:Pins.appAnalyzers) | Should -Not -Contain '${analyzerFolder}BusinessCentral.TestCop.dll'
    }
}

Describe 'v1 files are frozen (M7)' {
    It '<f> is byte-identical to origin/main' -ForEach @(
        @{ f = 'SOCITAS.ruleset.json' }, @{ f = 'SOCITAS.test.ruleset.json' }) {
        $base = (& git -C $script:Root rev-parse "origin/main:$f" 2>&1 | Out-String).Trim()
        $LASTEXITCODE | Should -Be 0 -Because "origin/main:$f must resolve: $base"
        $now = (& git -C $script:Root hash-object (Join-Path $script:Root $f)).Trim()
        $now | Should -BeExactly $base
    }
}

# ---- AC10 (M6): candidate (next) files -------------------------------------------------------------------------
# Assumptions: the next files sit beside their counterparts; with nothing proposed they are byte-identical (today's state; while a
# proposal is open the identity test is skipped explicitly, the other checks keep applying). The next app ruleset is checked against
# v2/rule-inventory.next.json when it exists (inventory generated for the next pins), else v2/rule-inventory.json.
Describe 'AC10 - candidate files exist and track the current v2 files' {
    BeforeAll {
        $script:NextPairs = @(
            @{ cur = 'v2/SOCITAS.ruleset.v2.json'; next = 'v2/next/SOCITAS.ruleset.v2.next.json' },
            @{ cur = 'v2/SOCITAS.test.ruleset.v2.json'; next = 'v2/next/SOCITAS.test.ruleset.v2.next.json' },
            @{ cur = 'v2/SOCITAS.analyzers.v2.json'; next = 'v2/next/SOCITAS.analyzers.v2.next.json' })
        function NextInventory { if (Test-Path (P 'v2/rule-inventory.next.json')) { 'v2/rule-inventory.next.json' } else { 'v2/rule-inventory.json' } }
    }

    It '<next> exists' -ForEach @(
        @{ next = 'v2/next/SOCITAS.ruleset.v2.next.json' }, @{ next = 'v2/next/SOCITAS.test.ruleset.v2.next.json' }, @{ next = 'v2/next/SOCITAS.analyzers.v2.next.json' }) {
        P $next | Should -Exist
    }

    It '<next> is byte-identical to <cur> when nothing is proposed' -ForEach @(
        @{ cur = 'v2/SOCITAS.ruleset.v2.json'; next = 'v2/next/SOCITAS.ruleset.v2.next.json' },
        @{ cur = 'v2/SOCITAS.test.ruleset.v2.json'; next = 'v2/next/SOCITAS.test.ruleset.v2.next.json' },
        @{ cur = 'v2/SOCITAS.analyzers.v2.json'; next = 'v2/next/SOCITAS.analyzers.v2.next.json' }) {
        P $next | Should -Exist
        $a = (& git hash-object (P $cur)).Trim(); $b = (& git hash-object (P $next)).Trim()
        if ($a -ne $b) { Set-ItResult -Skipped -Because "a proposal is open: $next differs from $cur (promotion gate covers it)"; return }
        $b | Should -BeExactly $a
    }

    It 'the next app ruleset passes the coverage tool against the inventory for the next pins' {
        P 'v2/next/SOCITAS.ruleset.v2.next.json' | Should -Exist
        $invPath = NextInventory
        $inv = Load $invPath
        $app = @($inv.analyzers.PSObject.Properties.Name | Where-Object { $_ -notmatch 'TestCop' })
        $r = Invoke-Tool -Script (P 'tools/Test-RulesetCoverage.ps1') -Arguments @{
            RulesetPath = (P 'v2/next/SOCITAS.ruleset.v2.next.json'); InventoryPath = (P $invPath); Analyzers = $app }
        $r.ExitCode | Should -Be 0 -Because $r.Output
    }

    It 'the next test ruleset equals Build-TestRuleset.ps1 output for the next app ruleset' {
        P 'v2/next/SOCITAS.ruleset.v2.next.json' | Should -Exist
        P 'v2/next/SOCITAS.test.ruleset.v2.next.json' | Should -Exist
        $out = Join-Path $TestDrive 'generated.test.ruleset.v2.next.json'
        $r = Invoke-Tool -Script (P 'tools/Build-TestRuleset.ps1') -Arguments @{
            AppRulesetPath = (P 'v2/next/SOCITAS.ruleset.v2.next.json'); RelaxationsPath = (P 'v2/test-relaxations.json'); OutPath = $out }
        $r.ExitCode | Should -Be 0 -Because $r.Output
        $norm = { param($f) (Get-Content -Raw $f) -replace "`r`n", "`n" }
        (& $norm $out) | Should -BeExactly (& $norm (P 'v2/next/SOCITAS.test.ruleset.v2.next.json'))
    }

    It 'the next analyzers pins keep the canonical shape (plain versions, testAnalyzers = appAnalyzers + TestCop)' {
        P 'v2/next/SOCITAS.analyzers.v2.next.json' | Should -Exist
        $n = Load 'v2/next/SOCITAS.analyzers.v2.next.json'
        foreach ($k in 'alcops', 'socitasCopV2', 'testCop') { [string]$n.$k | Should -Match '^\d+\.\d+\.\d+$' -Because $k }
        foreach ($a in $n.appAnalyzers) { @($n.testAnalyzers) | Should -Contain $a }
        @($n.testAnalyzers) | Should -Contain '${analyzerFolder}BusinessCentral.TestCop.dll'
        @($n.appAnalyzers) | Should -Not -Contain '${analyzerFolder}BusinessCentral.TestCop.dll'
    }
}

# ---- AC6 - the next-inventory check must not pass a pin bump trivially ----------------------------------------
# The inventory records the pins it was generated from ("pins": alCompiler/alcops/socitasCopV2/testCop). The next coverage checks
# use an inventory whose provenance equals the next pins - never the current inventory as a fallback for different pins.
Describe 'AC6 - inventory provenance matches the pins it is used for' {
    BeforeAll {
        $script:PinKeys = 'alCompiler', 'alcops', 'socitasCopV2', 'testCop'
        $script:PinsCur = Load 'v2/SOCITAS.analyzers.v2.json'
        $script:PinsNext = Load 'v2/next/SOCITAS.analyzers.v2.next.json'
        function PinsEqual($a, $b) { foreach ($k in $script:PinKeys) { if ([string]$a.$k -ne [string]$b.$k) { return $false } }; $true }
        function PinsText($o) { ($script:PinKeys | ForEach-Object { "$_=$($o.$_)" }) -join ' ' }
    }

    It 'v2/rule-inventory.json records the pins of v2/SOCITAS.analyzers.v2.json' {
        $inv = Load 'v2/rule-inventory.json'
        $inv.PSObject.Properties.Name | Should -Contain 'pins'
        PinsText $inv.pins | Should -BeExactly (PinsText $script:PinsCur)
    }

    It 'when the next pins differ from the v2 pins, v2/rule-inventory.next.json exists and records exactly the next pins' {
        if (PinsEqual $script:PinsCur $script:PinsNext) { Set-ItResult -Skipped -Because 'next pins equal the v2 pins'; return }
        P 'v2/rule-inventory.next.json' | Should -Exist
        $n = Load 'v2/rule-inventory.next.json'
        $n.PSObject.Properties.Name | Should -Contain 'pins'
        PinsText $n.pins | Should -BeExactly (PinsText $script:PinsNext)
    }

    It 'when the next pins equal the v2 pins, the inventory used for the next coverage records the next pins' {
        if (-not (PinsEqual $script:PinsCur $script:PinsNext)) { Set-ItResult -Skipped -Because 'next pins differ from the v2 pins'; return }
        $inv = Load 'v2/rule-inventory.json'
        $inv.PSObject.Properties.Name | Should -Contain 'pins'
        PinsText $inv.pins | Should -BeExactly (PinsText $script:PinsNext)
    }

    It 'the next-coverage workflow steps always regenerate the inventory from the next pins (no fallback to the current one)' {
        $wf = Get-Content -Raw (P '.github/workflows/validate.yml')
        $wf | Should -Match 'Get-RuleInventory\.ps1 -PinsPath v2/next/SOCITAS\.analyzers\.v2\.next\.json'
        $wf | Should -Not -Match 'if \(Test-Path v2/rule-inventory\.next\.json\)'
    }
}

Describe 'ALCops 1.4.1 bump (#22)' {
    BeforeAll {
        $script:NewIds = @{ AC0033 = 'Info'; AC0034 = 'Info'; AC0035 = 'Warning'; FC0008 = 'Warning'; PC0039 = 'Warning'; PC0040 = 'Warning'; PC0041 = 'Info'; TA0002 = 'Warning' }
        function Rule($file, $id) { (Load $file).rules | Where-Object id -eq $id }
        function InvEntry($id) { foreach ($prop in (Load 'v2/rule-inventory.json').analyzers.PSObject.Properties) { $prop.Value | Where-Object id -eq $id } }
    }

    It 'inventory lists DC0011 and the 8 new ids with the expected ALCops default severity' {
        (InvEntry 'DC0011').defaultSeverity | Should -BeExactly 'Info'
        foreach ($id in $script:NewIds.Keys) { (InvEntry $id).defaultSeverity | Should -BeExactly $script:NewIds[$id] -Because $id }
    }

    # AC1
    It 'AC1: DC0011 is None in <f> and the justification names the SOCITAS comment rule' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $r = Rule $f 'DC0011'
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly 'None'
        $r.justification | Should -Match 'SOCITAS (AL Coding Standards )?comment rule'
    }

    # AC2
    It 'AC2: <f> pins alcops 1.4.1 and keeps the other pins' -ForEach @(
        @{ f = 'v2/SOCITAS.analyzers.v2.json' }, @{ f = 'v2/next/SOCITAS.analyzers.v2.next.json' }) {
        $p = Load $f
        $p.alcops | Should -BeExactly '1.4.1'
        $p.alCompiler | Should -BeExactly '18.0.43.1464'
        $p.socitasCopV2 | Should -BeExactly '1.3.0'
        $p.testCop | Should -BeExactly '0.1.0'
    }

    # AC5
    It 'AC5: <id> in <f> has the ALCops default severity and an entered-at-default justification' -ForEach @(
        foreach ($f in 'v2/SOCITAS.ruleset.v2.json', 'v2/next/SOCITAS.ruleset.v2.next.json') {
            foreach ($id in 'AC0033', 'AC0034', 'AC0035', 'FC0008', 'PC0039', 'PC0040', 'PC0041', 'TA0002') { @{ f = $f; id = $id } }
        }) {
        $r = Rule $f $id
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly (InvEntry $id).defaultSeverity
        $r.justification | Should -Match 'Entered at the ALCops default severity'
    }

    # AC9
    It 'AC9: docs/v2.md names ALCops 1.4.1 and not 1.3.1' {
        $d = Get-Content -Raw (P 'docs/v2.md')
        $d | Should -Match '\| ALCops \| 1\.4\.1 \|'
        $d | Should -Not -Match '1\.3\.1'
    }
}

Describe 'Turn off PC0038 (#27)' {
    BeforeAll {
        function Rule($file, $id) { (Load $file).rules | Where-Object id -eq $id }
    }

    # AC1
    It 'AC1: PC0038 is None in <f> and the justification states the decision and that v1 does not enable it' -ForEach @(
        @{ f = 'SOCITAS.ruleset.preview.json' }, @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $r = Rule $f 'PC0038'
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly 'None'
        $r.justification | Should -Match 'Disabled by SOCITAS decision'
        $r.justification | Should -Match 'not enabled in the v1 ruleset'
    }

    # AC2
    It 'AC2: PC0038 is None in the generated test ruleset <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.test.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.test.ruleset.v2.next.json' }) {
        (Rule $f 'PC0038').action | Should -BeExactly 'None'
    }

    It 'the frozen v1 rulesets do not list PC0038' -ForEach @(
        @{ f = 'SOCITAS.ruleset.json' }, @{ f = 'SOCITAS.test.ruleset.json' }) {
        Rule $f 'PC0038' | Should -BeNullOrEmpty
    }
}

Describe 'SC0002 instead of PC0037; SC0034 disabled in favor of ALCops PC0027/LC0040' {
    BeforeAll {
        function Rule($file, $id) { (Load $file).rules | Where-Object id -eq $id }
    }

    It 'SC0002 is Warning in <f> and accepts a comment' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $r = Rule $f 'SC0002'
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly 'Warning'
        $r.justification | Should -Match 'comment'
    }

    It 'PC0037 is None in <f> because SC0002 supersedes it' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' },
        @{ f = 'SOCITAS.ruleset.preview.json' }) {
        $r = Rule $f 'PC0037'
        $r.action | Should -BeExactly 'None'
        $r.justification | Should -Match 'SC0002'
    }

    It 'SC0034 is None in <f> because PC0027 and LC0040 supersede it' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        $r = Rule $f 'SC0034'
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly 'None'
        $r.justification | Should -Match 'PC0027'
        $r.justification | Should -Match 'LC0040'
    }

    It 'PC0027 and LC0040 stay Warning in app ruleset <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }) {
        (Rule $f 'PC0027').action | Should -BeExactly 'Warning'
        (Rule $f 'LC0040').action | Should -BeExactly 'Warning'
    }

    It 'PC0037, SC0002 and SC0034 are None in generated test ruleset <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.test.ruleset.v2.json' }, @{ f = 'v2/next/SOCITAS.test.ruleset.v2.next.json' }) {
        (Rule $f 'PC0037').action | Should -BeExactly 'None'
        (Rule $f 'SC0002').action | Should -BeExactly 'None'
        (Rule $f 'SC0034').action | Should -BeExactly 'None'
    }
}

Describe 'SocitasCopV2 1.2.0 bump' {
    BeforeAll {
        $script:NewScIds = 'SC0046', 'SC0047', 'SC0048', 'SC0049', 'SC0050', 'SC0051', 'SC0052'
        function ScRule($file, $id) { (Load $file).rules | Where-Object id -eq $id }
        function ScInvEntry($id) { foreach ($prop in (Load 'v2/rule-inventory.json').analyzers.PSObject.Properties) { $prop.Value | Where-Object id -eq $id } }
    }

    It 'the retired SC0005 is gone from <f>' -ForEach @(
        @{ f = 'v2/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/SOCITAS.test.ruleset.v2.json' },
        @{ f = 'v2/next/SOCITAS.ruleset.v2.next.json' }, @{ f = 'v2/next/SOCITAS.test.ruleset.v2.next.json' }) {
        ScRule $f 'SC0005' | Should -BeNullOrEmpty
    }

    It '<id> in <f> has the SocitasCopV2 default severity and an entered-at-default justification' -ForEach @(
        foreach ($f in 'v2/SOCITAS.ruleset.v2.json', 'v2/next/SOCITAS.ruleset.v2.next.json') {
            foreach ($id in 'SC0046', 'SC0047', 'SC0048', 'SC0049', 'SC0050', 'SC0051', 'SC0052') { @{ f = $f; id = $id } }
        }) {
        $r = ScRule $f $id
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly (ScInvEntry $id).defaultSeverity
        $r.justification | Should -Match 'Entered at the SocitasCopV2 default severity'
    }

    It 'docs/v2.md names SocitasCopV2 1.3.0' {
        (Get-Content -Raw (P 'docs/v2.md')) | Should -Match '\| SocitasCopV2 \| 1\.3\.0 \|'
    }
}

# ---- AppSource ruleset (#26) -------------------------------------------------------------------------------
# Own files without an include: nothing from the standard v2 ruleset flows in, so the decisions are pinned here.
Describe 'AppSource ruleset (#26)' {
    BeforeAll {
        $script:AsAppFilter = { param($n) $n -notmatch 'TestCop|PerTenantExtensionCop' }
        $script:AsTestFilter = { param($n) $n -notmatch 'PerTenantExtensionCop' }
        function AsRule($file, $id) { (Load $file).rules | Where-Object id -eq $id }
        # next files are compared with the inventory for the next pins (same rule as AC10)
        function AsInventory($file) { if ($file -match '\.next\.json$' -and (Test-Path (P 'v2/rule-inventory.next.json'))) { 'v2/rule-inventory.next.json' } else { 'v2/rule-inventory.json' } }
        function AsInvIds($file, [scriptblock]$Filter) {
            @(foreach ($prop in (Load (AsInventory $file)).analyzers.PSObject.Properties) { if (& $Filter $prop.Name) { $prop.Value | ForEach-Object id } })
        }
    }

    It '<f> contains no PTE rule' -ForEach @(
        @{ f = 'v2/appsource/SOCITAS.ruleset.v2.json' }, @{ f = 'v2/appsource/SOCITAS.test.ruleset.v2.json' },
        @{ f = 'v2/appsource/next/SOCITAS.ruleset.v2.next.json' }, @{ f = 'v2/appsource/next/SOCITAS.test.ruleset.v2.next.json' }) {
        $ids = RuleIds $f
        $ids.Count | Should -BeGreaterThan 0
        @($ids | Where-Object { $_ -like 'PTE*' }) | Should -BeNullOrEmpty
    }

    It '<f> has the id set of the inventory without PerTenantExtensionCop, no duplicates, every action set' -ForEach @(
        @{ f = 'v2/appsource/SOCITAS.ruleset.v2.json'; test = $false }, @{ f = 'v2/appsource/SOCITAS.test.ruleset.v2.json'; test = $true },
        @{ f = 'v2/appsource/next/SOCITAS.ruleset.v2.next.json'; test = $false }, @{ f = 'v2/appsource/next/SOCITAS.test.ruleset.v2.next.json'; test = $true }) {
        $rules = (Load $f).rules
        $ids = @($rules | ForEach-Object id)
        @($ids | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name) | Should -BeNullOrEmpty
        $expected = AsInvIds $f $(if ($test) { $script:AsTestFilter } else { $script:AsAppFilter })
        $expected.Count | Should -BeGreaterThan 52
        @(Compare-Object ($expected | Sort-Object -Unique) ($ids | Sort-Object -Unique)) | Should -BeNullOrEmpty
        @($rules | Where-Object { -not $_.action }) | Should -BeNullOrEmpty
    }

    It '<test> equals the output of Build-TestRuleset.ps1 with the AppSource test rules (never hand-edited)' -ForEach @(
        @{ app = 'v2/appsource/SOCITAS.ruleset.v2.json'; test = 'v2/appsource/SOCITAS.test.ruleset.v2.json' },
        @{ app = 'v2/appsource/next/SOCITAS.ruleset.v2.next.json'; test = 'v2/appsource/next/SOCITAS.test.ruleset.v2.next.json' }) {
        $out = Join-Path $TestDrive (Split-Path -Leaf $test)
        $r = Invoke-Tool -Script (P 'tools/Build-TestRuleset.ps1') -Arguments @{
            AppRulesetPath = (P $app); RelaxationsPath = (P 'v2/test-relaxations.json'); TestRulesPath = (P 'v2/appsource/test-rules.json'); OutPath = $out }
        $r.ExitCode | Should -Be 0 -Because $r.Output
        $norm = { param($f) (Get-Content -Raw $f) -replace "`r`n", "`n" }
        (& $norm $out) | Should -BeExactly (& $norm (P $test))
    }

    It '<id> is <action> in <f> and the justification names AppSource' -ForEach @(
        foreach ($f in 'v2/appsource/SOCITAS.ruleset.v2.json', 'v2/appsource/next/SOCITAS.ruleset.v2.next.json') {
            @{ f = $f; id = 'AS0053'; action = 'Error' }, @{ f = $f; id = 'AS0084'; action = 'Error' }
            @{ f = $f; id = 'AS0085'; action = 'Error' }, @{ f = $f; id = 'AS0092'; action = 'Warning' }
            @{ f = $f; id = 'AS0094'; action = 'Error' }, @{ f = $f; id = 'AS0099'; action = 'Error' }
            @{ f = $f; id = 'AS0103'; action = 'Error' }, @{ f = $f; id = 'AS0138'; action = 'Warning' }
        }) {
        $r = AsRule $f $id
        $r | Should -Not -BeNullOrEmpty
        $r.action | Should -BeExactly $action
        $r.justification | Should -Match 'AppSource:'
    }

    It 'AS0084 and AS0092 are None and ST0001 is Error in test ruleset <f>' -ForEach @(
        @{ f = 'v2/appsource/SOCITAS.test.ruleset.v2.json' }, @{ f = 'v2/appsource/next/SOCITAS.test.ruleset.v2.next.json' }) {
        (AsRule $f 'AS0084').action | Should -BeExactly 'None'
        (AsRule $f 'AS0092').action | Should -BeExactly 'None'
        (AsRule $f 'ST0001').action | Should -BeExactly 'Error'
    }
}
