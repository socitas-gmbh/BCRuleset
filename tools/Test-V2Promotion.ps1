#Requires -Version 7.0
<#
.SYNOPSIS
  Promotion guard: a changed v2 file must equal its own *.next.json, either as of the base ref (promotion) or as in this PR (one-PR change); v1 files must not change.
.NOTES
  Exit 0 = ok, exit 1 = offending files named on stdout. Next files may change freely (proposal). Each v2 file is compared only with its own next file.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $BaseRef,
    [string] $RepoRoot = (Get-Location).Path
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $RepoRoot
try {
    $pairs = [ordered]@{
        'v2/SOCITAS.ruleset.v2.json'      = 'v2/next/SOCITAS.ruleset.v2.next.json'
        'v2/SOCITAS.test.ruleset.v2.json' = 'v2/next/SOCITAS.test.ruleset.v2.next.json'
        'v2/SOCITAS.analyzers.v2.json'    = 'v2/next/SOCITAS.analyzers.v2.next.json'
        'v2/appsource/SOCITAS.ruleset.v2.json'      = 'v2/appsource/next/SOCITAS.ruleset.v2.next.json'
        'v2/appsource/SOCITAS.test.ruleset.v2.json' = 'v2/appsource/next/SOCITAS.test.ruleset.v2.next.json'
    }
    $frozen = @('SOCITAS.ruleset.json', 'SOCITAS.test.ruleset.json')

    $changed = @(git diff --name-only $BaseRef HEAD)
    if ($LASTEXITCODE -ne 0) { Write-Output "git diff against '$BaseRef' failed"; exit 1 }
    $changed = @($changed | ForEach-Object { $_.Trim() } | Where-Object { $_ })

    function Get-BaseText([string] $file) {
        $t = git show "${BaseRef}:$file" 2>$null
        if ($LASTEXITCODE -ne 0) { return $null }
        return ((@($t) -join "`n") -replace "`r`n", "`n").TrimEnd("`n")
    }

    $bad = [System.Collections.Generic.List[string]]::new()
    foreach ($f in $frozen) {
        if ($changed -contains $f) { $bad.Add("$f is frozen (v1) and must not change") }
    }
    function Get-FileText([string] $file) {
        $t = git show "HEAD:$file" 2>$null
        if ($LASTEXITCODE -ne 0) { return $null }
        return ((@($t) -join "`n") -replace "`r`n", "`n").TrimEnd("`n")
    }
    foreach ($cur in $pairs.Keys) {
        if ($changed -notcontains $cur) { continue }
        $next = $pairs[$cur]
        $nextBase = Get-BaseText $next
        $nextHead = Get-FileText $next
        $new = Get-FileText $cur
        if ($null -eq $new) { $bad.Add("$cur was deleted"); continue }
        if ($null -eq $nextBase -and $null -eq $nextHead) { $bad.Add("$cur changed but $next exists neither in this PR nor on $BaseRef"); continue }
        if ($new -ne $nextBase -and $new -ne $nextHead) { $bad.Add("$cur does not equal $next, neither as in this PR nor as of $BaseRef (change the next file in the same PR, or promote the next file first)") }
    }
    if ($bad.Count -gt 0) { $bad | ForEach-Object { Write-Output $_ }; exit 1 }
    Write-Output 'v2 promotion check ok'
    exit 0
}
finally { Pop-Location }
