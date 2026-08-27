[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ControlPath,
    [string]$NowIso,
    [switch]$Materialize
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-ExactField([string]$Text, [string]$Label) {
    $pattern = '(?m)^- ' + [regex]::Escape($Label) + '：`([^`]+)`\s*$'
    $matches = [regex]::Matches($Text, $pattern)
    if ($matches.Count -ne 1) { throw "CONTROL must contain exactly one $Label field." }
    return $matches[0].Groups[1].Value.Trim()
}

function Parse-SemicolonObject([string]$Value, [string]$Prefix, [string]$Owner) {
    $parts = @($Value -split '\s*;\s*')
    if ($parts.Count -lt 2 -or $parts[0] -ne $Prefix) { throw "$Owner must begin with $Prefix." }
    $fields = @{}
    foreach ($part in $parts[1..($parts.Count - 1)]) {
        $pair = @($part -split '=', 2)
        if ($pair.Count -ne 2 -or [string]::IsNullOrWhiteSpace($pair[0]) -or [string]::IsNullOrWhiteSpace($pair[1])) {
            throw "$Owner contains an invalid field: $part"
        }
        $key = $pair[0].Trim()
        if ($fields.ContainsKey($key)) { throw "$Owner contains a duplicate field: $key" }
        $fields[$key] = $pair[1].Trim()
    }
    return $fields
}

function Parse-ExplicitTime([string]$Value, [string]$Owner) {
    $parsed = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParseExact(
        $Value,
        'yyyy-MM-ddTHH:mm:sszzz',
        [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None,
        [ref]$parsed
    )) { throw "$Owner requires yyyy-MM-ddTHH:mm:sszzz: $Value" }
    return $parsed
}

$fullControlPath = [IO.Path]::GetFullPath($ControlPath)
if (-not (Test-Path -LiteralPath $fullControlPath -PathType Leaf)) { throw "CONTROL does not exist: $fullControlPath" }
$text = [IO.File]::ReadAllText($fullControlPath)
$scheduledValue = Get-ExactField $text '计划 cutoff'
$effectiveValue = Get-ExactField $text '生效 cutoff 事件'

if ($scheduledValue -in @('none','not-started')) {
    [pscustomobject]@{ status='unscheduled'; materialized=$false; identity=$null } | ConvertTo-Json -Compress
    exit 0
}

$scheduled = Parse-SemicolonObject $scheduledValue 'scheduled-cutoff' '计划 cutoff'
foreach ($key in @('identity','kind','authority','effective-at','targets','state')) {
    if (-not $scheduled.ContainsKey($key)) { throw "计划 cutoff lacks $key." }
}
if ($scheduled.kind -ne 'cutoff' -or $scheduled.state -ne 'scheduled') { throw '计划 cutoff must be kind=cutoff and state=scheduled.' }
$effectiveAt = Parse-ExplicitTime $scheduled['effective-at'] '计划 cutoff effective-at'

$now = if ([string]::IsNullOrWhiteSpace($NowIso)) {
    [DateTimeOffset]::UtcNow
} else {
    Parse-ExplicitTime $NowIso 'NowIso'
}

if ($effectiveValue -ne 'none') {
    $effective = Parse-SemicolonObject $effectiveValue 'effective-cutoff' '生效 cutoff 事件'
    foreach ($key in @('identity','kind','authority','effective-at','targets','materialized-at','state')) {
        if (-not $effective.ContainsKey($key)) { throw "生效 cutoff 事件 lacks $key." }
    }
    foreach ($key in @('identity','kind','authority','effective-at','targets')) {
        if ($effective[$key] -ne $scheduled[$key]) { throw "计划与生效 cutoff 的 $key 不一致。" }
    }
    if ($effective.state -ne 'effective') { throw '生效 cutoff 事件 must have state=effective.' }
    $materializedAt = Parse-ExplicitTime $effective['materialized-at'] '生效 cutoff materialized-at'
    if ($materializedAt -lt $effectiveAt) { throw '生效 cutoff 事件早于计划 effective-at。' }
    [pscustomobject]@{ status='already-effective'; materialized=$false; identity=$effective.identity; effectiveAt=$effectiveAt.ToString('o') } | ConvertTo-Json -Compress
    exit 0
}

if ($now -lt $effectiveAt) {
    [pscustomobject]@{ status='not-due'; materialized=$false; identity=$scheduled.identity; effectiveAt=$effectiveAt.ToString('o') } | ConvertTo-Json -Compress
    exit 0
}

if (-not $Materialize) {
    [pscustomobject]@{ status='due'; materialized=$false; identity=$scheduled.identity; effectiveAt=$effectiveAt.ToString('o') } | ConvertTo-Json -Compress
    exit 0
}

$materializedAtText = $now.ToString('yyyy-MM-ddTHH:mm:sszzz',[Globalization.CultureInfo]::InvariantCulture)
$newValue = 'effective-cutoff; identity={0}; kind=cutoff; authority={1}; effective-at={2}; targets={3}; materialized-at={4}; state=effective' -f `
    $scheduled.identity,$scheduled.authority,$scheduled['effective-at'],$scheduled.targets,$materializedAtText
$replacement = '- 生效 cutoff 事件：`' + $newValue + '`'
$pattern = '(?m)^- ' + [regex]::Escape('生效 cutoff 事件') + '：`none`\s*$'
$updated = [regex]::Replace($text,$pattern,[System.Text.RegularExpressions.MatchEvaluator]{ param($m) $replacement })
if ($updated -eq $text) { throw 'Failed to atomically replace the none effective-cutoff field.' }
[IO.File]::WriteAllText($fullControlPath,$updated,[Text.UTF8Encoding]::new($false))

[pscustomobject]@{ status='effective'; materialized=$true; identity=$scheduled.identity; effectiveAt=$effectiveAt.ToString('o'); materializedAt=$now.ToString('o') } | ConvertTo-Json -Compress
