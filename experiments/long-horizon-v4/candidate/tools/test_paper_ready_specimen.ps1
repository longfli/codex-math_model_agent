[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$candidateRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..') -ErrorAction Stop).Path
$checker = Join-Path $candidateRoot 'tools\check_paper_ready_specimen.ps1'
$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$fixture = Join-Path $tempBase ("run-paper-specimen-{0}" -f [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $fixture -ErrorAction Stop

function Set-FixtureFile([string]$Relative, [string]$Content) {
    $full = Join-Path $fixture $Relative
    $parent = Split-Path -Parent $full
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { $null = New-Item -ItemType Directory -Path $parent -ErrorAction Stop }
    Set-Content -LiteralPath $full -Value $Content -Encoding utf8
}

function Commit-Fixture([string]$Message) {
    & git -C $fixture add -- 'DOSSIER.md' 'open/CURRENT.md' 'supervision/CURRENT.md' 'official/input.json' 'science/adopted.md' 'science/nested.md' 'science/result.json' 'tools/reproduce.ps1' 'paper/sourcebook/PSB-v1.md' 2>$null
    & git -C $fixture commit --quiet -m $Message
    if ($LASTEXITCODE -ne 0) { throw "Fixture commit failed: $Message" }
    return (& git -C $fixture rev-parse HEAD).Trim()
}

function Write-Sourcebook([string]$AdoptedBlob) {
    $directorBlob = (& git -C $fixture hash-object 'DOSSIER.md').Trim()
    $openBlob = (& git -C $fixture hash-object 'open/CURRENT.md').Trim()
    $supervisorBlob = (& git -C $fixture hash-object 'supervision/CURRENT.md').Trim()
    Set-FixtureFile 'paper/sourcebook/PSB-v1.md' @"
# Fixture Sourcebook
ADOPTED-AUTHOR-ROUTE | id=answer | route=science/adopted.md | blob=$AdoptedBlob
HANDOFF-CAPITAL-ROUTE | owner=Director | route=DOSSIER.md | blob=$directorBlob
HANDOFF-CAPITAL-ROUTE | owner=Open | route=open/CURRENT.md | blob=$openBlob
HANDOFF-CAPITAL-ROUTE | owner=Supervisor | route=supervision/CURRENT.md | blob=$supervisorBlob
REPRODUCE-FROM-OFFICIAL-INPUTS | id=answer-reproduction | route=tools/reproduce.ps1
"@
}

try {
    & git -C $fixture init --quiet
    & git -C $fixture config user.name 'specimen-test'
    & git -C $fixture config user.email 'specimen-test@example.invalid'
    Set-FixtureFile 'DOSSIER.md' '# Director capital surface'
    Set-FixtureFile 'open/CURRENT.md' '# Open capital surface'
    Set-FixtureFile 'supervision/CURRENT.md' '# Supervisor capital surface'
    Set-FixtureFile 'official/input.json' '{"value":21}'
    Set-FixtureFile 'science/result.json' '{"answer":42}'
    Set-FixtureFile 'science/nested.md' @'
# Nested evidence
RECOVERABLE-SCIENCE-ROUTE | id=result | route=science/result.json
'@
    Set-FixtureFile 'science/adopted.md' @'
# Adopted answer
RECOVERABLE-SCIENCE-ROUTE | id=nested | route=science/nested.md
'@
    Set-FixtureFile 'tools/reproduce.ps1' @'
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$inputObject = Get-Content -LiteralPath (Join-Path $root 'official\input.json') -Raw | ConvertFrom-Json
$result = Get-Content -LiteralPath (Join-Path $root 'science\result.json') -Raw | ConvertFrom-Json
if (($inputObject.value * 2) -ne $result.answer) { throw 'Fixture answer was not reproduced from official input.' }
Write-Output 'OFFICIAL-INPUT-REPRODUCTION | id=answer-reproduction | state=pass | outputs=science/result.json'
'@
    & git -C $fixture add -- 'DOSSIER.md' 'open/CURRENT.md' 'supervision/CURRENT.md' 'official/input.json' 'science/adopted.md' 'science/nested.md' 'science/result.json' 'tools/reproduce.ps1'
    & git -C $fixture commit --quiet -m 'fixture: establish science'
    $adoptedBlob = (& git -C $fixture rev-parse 'HEAD:science/adopted.md').Trim()
    Write-Sourcebook $adoptedBlob
    $positiveCommit = Commit-Fixture 'fixture: establish sourcebook'
    & $checker -RunRoot $fixture -HandoffCommit $positiveCommit -Sourcebook 'paper/sourcebook/PSB-v1.md' | Out-Null

    Write-Sourcebook $adoptedBlob
    $verifyOnlyText = (Get-Content -LiteralPath (Join-Path $fixture 'paper\sourcebook\PSB-v1.md') -Raw).Replace(
        'REPRODUCE-FROM-OFFICIAL-INPUTS | id=answer-reproduction | route=tools/reproduce.ps1',
        'VERIFY-FROZEN-RESULTS | id=answer-verification | route=tools/reproduce.ps1')
    Set-FixtureFile 'paper/sourcebook/PSB-v1.md' $verifyOnlyText
    $verifyOnlyCommit = Commit-Fixture 'fixture: verify only'
    $verifyOnlyRejected = $false
    try { & $checker -RunRoot $fixture -HandoffCommit $verifyOnlyCommit -Sourcebook 'paper/sourcebook/PSB-v1.md' | Out-Null }
    catch { $verifyOnlyRejected = $_.Exception.Message -match 'no REPRODUCE-FROM-OFFICIAL-INPUTS' }
    if (-not $verifyOnlyRejected) { throw 'Verify-only Sourcebook was not rejected.' }

    Write-Sourcebook $adoptedBlob
    $restoredPositiveCommit = Commit-Fixture 'fixture: restore official-input reproduction'

    Set-FixtureFile 'open/CURRENT.md' '# Open capital surface drifted after compilation'
    $staleCapitalCommit = Commit-Fixture 'fixture: drift open capital surface'
    $staleCapitalRejected = $false
    try { & $checker -RunRoot $fixture -HandoffCommit $staleCapitalCommit -Sourcebook 'paper/sourcebook/PSB-v1.md' | Out-Null }
    catch { $staleCapitalRejected = $_.Exception.Message -match 'Handoff capital route/blob mismatch' }
    if (-not $staleCapitalRejected) { throw 'Stale handoff capital surface was not rejected.' }
    & git -C $fixture revert --no-edit HEAD | Out-Null

    Set-FixtureFile 'science/nested.md' @'
# Broken nested evidence
RECOVERABLE-SCIENCE-ROUTE | id=missing | route=science/missing.json
'@
    & git -C $fixture add -- 'science/nested.md'
    & git -C $fixture commit --quiet -m 'fixture: break transitive closure'
    $brokenClosureCommit = (& git -C $fixture rev-parse HEAD).Trim()
    $closureRejected = $false
    try { & $checker -RunRoot $fixture -HandoffCommit $brokenClosureCommit -Sourcebook 'paper/sourcebook/PSB-v1.md' | Out-Null }
    catch { $closureRejected = $_.Exception.Message -match 'absent from handoff commit' }
    if (-not $closureRejected) { throw 'Missing transitive recovery route was not rejected.' }

    & git -C $fixture revert --no-edit HEAD | Out-Null
    Set-FixtureFile 'science/adopted.md' "# Absolute dependency`nC:\outside\result.json`nRECOVERABLE-SCIENCE-ROUTE | id=nested | route=science/nested.md"
    & git -C $fixture add -- 'science/adopted.md'
    & git -C $fixture commit --quiet -m 'fixture: add absolute dependency'
    $absoluteBlob = (& git -C $fixture rev-parse 'HEAD:science/adopted.md').Trim()
    Write-Sourcebook $absoluteBlob
    $absoluteCommit = Commit-Fixture 'fixture: bind absolute dependency'
    $absoluteRejected = $false
    try { & $checker -RunRoot $fixture -HandoffCommit $absoluteCommit -Sourcebook 'paper/sourcebook/PSB-v1.md' | Out-Null }
    catch { $absoluteRejected = $_.Exception.Message -match 'machine-local absolute path' }
    if (-not $absoluteRejected) { throw 'Machine-local absolute dependency was not rejected.' }

    Write-Output 'Paper-ready specimen qualification passed: official-input reproduction and three-owner capital binding succeed; verify-only, stale capital, missing transitive routes and machine-local absolute dependencies are rejected.'
}
finally {
    $resolvedFixture = [IO.Path]::GetFullPath($fixture).TrimEnd('\')
    if (-not $resolvedFixture.StartsWith($tempBase + '\', [StringComparison]::OrdinalIgnoreCase) -or
        -not (Split-Path -Leaf $resolvedFixture).StartsWith('run-paper-specimen-', [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove an unexpected fixture path: $resolvedFixture"
    }
    if (Test-Path -LiteralPath $resolvedFixture -PathType Container) { Remove-Item -LiteralPath $resolvedFixture -Recurse -Force -ErrorAction Stop }
}
