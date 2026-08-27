[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ControlPath,
    [Parameter(Mandatory = $true)]
    [string]$RunPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-ExactField([string]$Text, [string]$Label, [string]$Owner) {
    $pattern = '(?m)^- ' + [regex]::Escape($Label) + '：`([^`]+)`\s*$'
    $matches = [regex]::Matches($Text, $pattern)
    if ($matches.Count -ne 1) { throw "$Owner must contain exactly one $Label field." }
    return $matches[0].Groups[1].Value.Trim()
}

function Parse-SemicolonObject([string]$Value, [string]$Prefix) {
    $parts = @($Value -split '\s*;\s*')
    if ($parts.Count -lt 2 -or $parts[0] -ne $Prefix) { throw "Effective cutoff must begin with $Prefix." }
    $fields = @{}
    foreach ($part in $parts[1..($parts.Count - 1)]) {
        $pair = @($part -split '=', 2)
        if ($pair.Count -ne 2 -or [string]::IsNullOrWhiteSpace($pair[0]) -or [string]::IsNullOrWhiteSpace($pair[1])) {
            throw "Effective cutoff contains an invalid field: $part"
        }
        $key = $pair[0].Trim()
        if ($fields.ContainsKey($key)) { throw "Effective cutoff contains a duplicate field: $key" }
        $fields[$key] = $pair[1].Trim()
    }
    return $fields
}

$fullControlPath = [IO.Path]::GetFullPath($ControlPath)
$fullRunPath = [IO.Path]::GetFullPath($RunPath)
foreach ($path in @($fullControlPath,$fullRunPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Required control file does not exist: $path" }
}

$controlText = [IO.File]::ReadAllText($fullControlPath)
$runText = [IO.File]::ReadAllText($fullRunPath)
$effectiveValue = Get-ExactField $controlText '生效 cutoff 事件' 'CONTROL'
if ($effectiveValue -eq 'none') { throw 'CONTROL has no effective cutoff to project.' }
$effective = Parse-SemicolonObject $effectiveValue 'effective-cutoff'
foreach ($key in @('identity','kind','authority','effective-at','targets','materialized-at','state')) {
    if (-not $effective.ContainsKey($key)) { throw "Effective cutoff lacks $key." }
}
if ($effective.kind -ne 'cutoff' -or $effective.state -ne 'effective') { throw 'Only an effective kind=cutoff event may be projected.' }

$status = Get-ExactField $runText '状态' 'RUN'
$phase = Get-ExactField $runText '启动阶段' 'RUN'
if ($status -notin @('active','frozen') -or $phase -notin @('running','external-stop-in-progress')) {
    throw "Stable cutoff projection must occur before RUN closure: status=$status; phase=$phase"
}

$current = Get-ExactField $runText '稳定撤权/关闭事件' 'RUN'
$newValue = '{0}; kind=cutoff; authority={1}; effective-at={2}; targets={3}; materialized-at={4}; state=effective' -f `
    $effective.identity,$effective.authority,$effective['effective-at'],$effective.targets,$effective['materialized-at']
if ($current -eq $newValue) {
    [pscustomobject]@{ status='already-projected'; identity=$effective.identity } | ConvertTo-Json -Compress
    exit 0
}
if ($current -notin @('none','not-started')) { throw "RUN already binds a different stable terminal event: $current" }

$pattern = '(?m)^- ' + [regex]::Escape('稳定撤权/关闭事件') + '：`(?:none|not-started)`\s*$'
$replacement = '- 稳定撤权/关闭事件：`' + $newValue + '`'
$updated = [regex]::Replace($runText,$pattern,[System.Text.RegularExpressions.MatchEvaluator]{ param($m) $replacement })
if ($updated -eq $runText) { throw 'Failed to replace the RUN stable terminal event field.' }
[IO.File]::WriteAllText($fullRunPath,$updated,[Text.UTF8Encoding]::new($false))

[pscustomobject]@{ status='projected'; identity=$effective.identity } | ConvertTo-Json -Compress
