#Requires -Version 7.0
<#
.SYNOPSIS
  A rule id in the v2 or v2/next app ruleset at BaseRef must keep its action at HEAD (a pin bump only adds ids).
.NOTES
  Exit 0 = ok, exit 1 = every changed or removed id named on stdout. Added ids are not checked.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $BaseRef,
    [string] $RepoRoot = (Get-Location).Path
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $RepoRoot
try {
    $files = 'v2/SOCITAS.ruleset.v2.json', 'v2/next/SOCITAS.ruleset.v2.next.json'
    function Get-Actions([string] $ref, [string] $file) {
        $t = git show "${ref}:$file" 2>$null
        if ($LASTEXITCODE -ne 0) { return $null }
        $map = @{}
        foreach ($r in ((@($t) -join "`n") | ConvertFrom-Json).rules) { $map[[string]$r.id] = [string]$r.action }
        $map
    }
    $null = git rev-parse --verify --quiet "$BaseRef^{commit}"
    if ($LASTEXITCODE -ne 0) { Write-Output "BaseRef '$BaseRef' is not a commit"; exit 1 }
    $bad = [System.Collections.Generic.List[string]]::new()
    $compared = 0
    foreach ($f in $files) {
        $base = Get-Actions $BaseRef $f
        if ($null -eq $base) { continue }
        $compared++
        $head = Get-Actions 'HEAD' $f
        if ($null -eq $head) { $bad.Add("$f was deleted"); continue }
        foreach ($id in ($base.Keys | Sort-Object)) {
            if (-not $head.ContainsKey($id)) { $bad.Add("${f}: $id removed (was $($base[$id]))") }
            elseif ($head[$id] -ne $base[$id]) { $bad.Add("${f}: $id changed from $($base[$id]) to $($head[$id])") }
        }
    }
    if ($compared -eq 0) { Write-Output "none of the app rulesets exists at '$BaseRef': nothing was compared"; exit 1 }
    if ($bad.Count -gt 0) { $bad | ForEach-Object { Write-Output $_ }; exit 1 }
    Write-Output 'existing rule actions unchanged'
    exit 0
}
finally { Pop-Location }
