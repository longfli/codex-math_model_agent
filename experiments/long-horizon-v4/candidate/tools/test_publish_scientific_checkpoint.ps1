[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$candidateRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..') -ErrorAction Stop).Path
$publisher = Join-Path $candidateRoot 'skills\publish-scientific-checkpoint\scripts\publish_scientific_checkpoint.ps1'
if (-not (Test-Path -LiteralPath $publisher -PathType Leaf)) { throw 'Publisher script is missing.' }

$tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$fixture = Join-Path $tempBase ("run-science-checkpoint-{0}" -f [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $fixture -ErrorAction Stop

function Set-FixtureFile([string]$relative, [string]$content) {
    if ($relative -match '(?i)(^|[\\/])CANDIDATE_EXPOSITION\.md$' -and
        $content -notmatch '(?m)^CANDIDATE-RELEASE-STATUS\s*\|') {
        $content = $content.TrimEnd() + "`nMODEL-CONSTRUCTION-AUTHORITY | role=component | route=none`nCANDIDATE-RELEASE-STATUS | state=not-ready | role=component | scope=fixture-component | release=none`n"
    }
    $full = Join-Path $fixture $relative
    $parent = Split-Path -Parent $full
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        $null = New-Item -ItemType Directory -Path $parent -ErrorAction Stop
    }
    Set-Content -LiteralPath $full -Value $content -Encoding utf8
}

try {
    & git -C $fixture init --quiet
    & git -C $fixture config user.name 'checkpoint-test'
    & git -C $fixture config user.email 'checkpoint-test@example.invalid'

    Set-FixtureFile 'DOSSIER.md' 'working-solution: none'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' 'state: owner-held'
    & git -C $fixture add -- 'DOSSIER.md' 'candidate/CANDIDATE_EXPOSITION.md'
    & git -C $fixture commit --quiet -m 'fixture: establish baseline'

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: pending'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: accepted-after-disposition
- 反事实科学收益或自包含依据：without this method lineage the adopted method would lack its stated normative basis; local result route remains candidate/native-result.json.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-method | outcome=adopted-source | effect=construction | source-key=https://example.invalid/method | route=candidate/sources/method.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    Set-FixtureFile 'candidate/native-result.json' '{"answer": 42}'
    Set-FixtureFile 'candidate/sources/method.md' @'
# Method source
SOURCE-CAPSULE | source-key=https://example.invalid/method | role=method/exposition
Original: https://example.invalid/method
'@
    $publishOutput = @(& $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'candidate/CANDIDATE_EXPOSITION.md',
        'candidate/native-result.json',
        'candidate/sources/method.md'
    ) -Message 'science: publish candidate a')
    if (@($publishOutput | Where-Object { $_ -match '^SCIENTIFIC_CHECKPOINT=[0-9a-f]{40}$' }).Count -ne 1) {
        throw 'Positive publication did not return a scientific checkpoint.'
    }
    $published = @(& git -C $fixture show --pretty='' --name-only HEAD | Where-Object { $_ })
    if (@($publishOutput | Where-Object { $_ -eq 'SOURCE_ROUTES=candidate/sources/method.md' }).Count -ne 1) {
        throw 'Positive publication did not expose its recoverable source capsule route.'
    }
    $expected = @('DOSSIER.md','candidate/CANDIDATE_EXPOSITION.md','candidate/native-result.json','candidate/sources/method.md')
    if ((($published | Sort-Object) -join ';') -ne (($expected | Sort-Object) -join ';')) {
        throw "Positive publication changed unexpected paths: $($published -join ', ')"
    }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: self-contained'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: accepted-self-contained
- 反事实科学收益或自包含依据：candidate/native-result.json is the inspectable local calculation; it does not settle any external physical mechanism.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-local-math | outcome=not-triggered-self-contained | effect=none | source-key=none | route=none
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    $selfContainedOutput = @(& $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'candidate/CANDIDATE_EXPOSITION.md'
    ) -Message 'science: publish self contained disposition')
    if (@($selfContainedOutput | Where-Object { $_ -eq 'SOURCE_ROUTES=' }).Count -ne 1) {
        throw 'Self-contained publication incorrectly required a source route.'
    }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: lead-only'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: active-lead
- 反事实科学收益或自包含依据：the source changes only the next discriminator; candidate/native-result.json remains reasoning-derived.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-lead | outcome=lead-only | effect=construction | source-key=https://example.invalid/lead | route=candidate/sources/lead.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    Set-FixtureFile 'candidate/sources/lead.md' @'
# Lead source
SOURCE-CAPSULE | source-key=https://example.invalid/lead | role=lead-only
'@
    & $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'candidate/CANDIDATE_EXPOSITION.md',
        'candidate/sources/lead.md'
    ) -Message 'science: publish lead only disposition' | Out-Null

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: duplicate-capsule-disposition-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: duplicate-capsule-disposition
- 反事实科学收益或自包含依据：the owner artifact already carries the authoritative disposition.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-duplicate-capsule | outcome=lead-only | effect=construction | source-key=https://example.invalid/lead | route=candidate/sources/lead.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    Set-FixtureFile 'candidate/sources/lead.md' @'
# Lead source
SOURCE-CAPSULE | source-key=https://example.invalid/lead | role=lead-only
EXTERNAL-DEPENDENCY-DISPOSITION | id=wrong-owner | outcome=lead-only | effect=construction | source-key=https://example.invalid/lead | route=candidate/sources/lead.md
'@
    $capsuleDispositionRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md',
            'candidate/sources/lead.md'
        ) -Message 'science: reject disposition owned by capsule' | Out-Null
    }
    catch { $capsuleDispositionRejected = $_.Exception.Message -match 'Source capsule cannot own' }
    if (-not $capsuleDispositionRejected) { throw 'Source capsule carrying an authoritative disposition was not rejected.' }
    Set-FixtureFile 'candidate/sources/lead.md' @'
# Lead source
SOURCE-CAPSULE | source-key=https://example.invalid/lead | role=lead-only
'@

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: no-adopt'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: no-source-adopted
- 反事实科学收益或自包含依据：the attempted dependency did not alter the current local calculation in candidate/native-result.json.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-no-adopt | outcome=no-adopt | effect=none | source-key=none | route=none
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    & $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'candidate/CANDIDATE_EXPOSITION.md'
    ) -Message 'science: publish no adopt disposition' | Out-Null

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: invalid-model-authority'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: invalid-model-authority
- 反事实科学收益或自包含依据：candidate/native-result.json is the inspectable local calculation.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-invalid-model | outcome=not-triggered-self-contained | effect=none | source-key=none | route=none
MODEL-CONSTRUCTION-AUTHORITY | role=model | route=none
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
CANDIDATE-RELEASE-STATUS | state=ready-for-release | role=model | scope=fixture-answer | release=none
'@
    $missingModelConstructionRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject missing model construction' | Out-Null
    }
    catch { $missingModelConstructionRejected = $_.Exception.Message -match 'must route its MODEL_CONSTRUCTION' }
    if (-not $missingModelConstructionRejected) { throw 'Answer-bearing Candidate without MODEL_CONSTRUCTION.md was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: model-release'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: released-model
- 反事实科学收益或自包含依据：candidate/native-result.json is the inspectable local calculation; external physical mechanisms remain outside this fixture.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-model-local | outcome=not-triggered-self-contained | effect=none | source-key=none | route=none
MODEL-CONSTRUCTION-AUTHORITY | role=model | route=candidate/MODEL_CONSTRUCTION.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-model-construction | route=candidate/MODEL_CONSTRUCTION.md
CANDIDATE-RELEASE-STATUS | state=released | role=model | scope=fixture-answer | release=candidate/CANDIDATE_EXPOSITION.md
'@
    Set-FixtureFile 'candidate/MODEL_CONSTRUCTION.md' @'
# Model construction
## 模型作用与建成定义
fixture
## 现实对象、表示与关键假设
fixture
## 机制、推导与数学杠杆
fixture
## 求解、生成与选择过程
fixture
## 比较、验证与模型改变
fixture
## 结果、现实解释与跨问接口
fixture
OFFICIAL-INSTANCE-RESULT | output=fixture-answer | status=produced | route=candidate/native-result.json
## 技术资本与恢复路由
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-model-native-result | route=candidate/native-result.json
'@
    & $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'candidate/CANDIDATE_EXPOSITION.md',
        'candidate/MODEL_CONSTRUCTION.md'
    ) -Message 'science: publish model construction' | Out-Null

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: missing-official-result-negative'
    Set-FixtureFile 'candidate/MODEL_CONSTRUCTION.md' @'
# Model construction without official result
## 模型作用与建成定义
fixture
## 现实对象、表示与关键假设
fixture
## 机制、推导与数学杠杆
fixture
## 求解、生成与选择过程
fixture
## 比较、验证与模型改变
fixture
## 结果、现实解释与跨问接口
fixture
## 技术资本与恢复路由
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-model-native-result | route=candidate/native-result.json
'@
    $missingOfficialResultRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md',
            'candidate/MODEL_CONSTRUCTION.md'
        ) -Message 'science: reject missing official result' | Out-Null
    }
    catch { $missingOfficialResultRejected = $_.Exception.Message -match 'no OFFICIAL-INSTANCE-RESULT' }
    if (-not $missingOfficialResultRejected) { throw 'Released answer-bearing model without an official-instance result was not rejected.' }

    Set-FixtureFile 'candidate/MODEL_CONSTRUCTION.md' @'
# Model construction
## 模型作用与建成定义
fixture
## 现实对象、表示与关键假设
fixture
## 机制、推导与数学杠杆
fixture
## 求解、生成与选择过程
fixture
## 比较、验证与模型改变
fixture
## 结果、现实解释与跨问接口
fixture
OFFICIAL-INSTANCE-RESULT | output=fixture-answer | status=produced | route=candidate/native-result.json
## 技术资本与恢复路由
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-model-native-result | route=candidate/native-result.json
'@
    Set-FixtureFile 'candidate/hardcoded.py' 'RUN_ROOT = r"C:\Users\example\run"'
    $absolutePathRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md',
            'candidate/MODEL_CONSTRUCTION.md',
            'candidate/hardcoded.py'
        ) -Message 'science: reject machine absolute path' | Out-Null
    }
    catch { $absolutePathRejected = $_.Exception.Message -match 'machine-dependent absolute path' }
    if (-not $absolutePathRejected) { throw 'Published scientific code with a machine absolute path was not rejected.' }

    Set-FixtureFile 'candidate/frozen-request.md' @'
# Frozen scientific request
official-input: C:\Users\example\run\inputs\official\data.xlsx
'@
    $absoluteMarkdownPathRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md',
            'candidate/MODEL_CONSTRUCTION.md',
            'candidate/frozen-request.md'
        ) -Message 'science: reject machine absolute path in markdown' | Out-Null
    }
    catch { $absoluteMarkdownPathRejected = $_.Exception.Message -match 'machine-dependent absolute path' }
    if (-not $absoluteMarkdownPathRejected) { throw 'Published scientific Markdown with a machine absolute path was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: open-disposition'
    Set-FixtureFile 'open/direction.md' @'
# Open direction
EXTERNAL-DEPENDENCY-DISPOSITION | id=open-first-contact | outcome=no-adopt | effect=none | source-key=none | route=none
RECOVERABLE-SCIENCE-ROUTE | id=open-first-cut | route=open/native-cut.md
The source search did not carry this reasoning-derived direction.
'@
    Set-FixtureFile 'open/native-cut.md' 'reasoning-derived open cut'
    & $publisher -RunRoot $fixture -Path @(
        'DOSSIER.md',
        'open/direction.md',
        'open/native-cut.md'
    ) -Message 'science: publish open disposition' | Out-Null

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: cross-owner-missing-negative'
    Set-FixtureFile 'work/director/OPEN_DISPOSITION.md' @'
# Director Open disposition
RECOVERABLE-SCIENCE-ROUTE | id=open-missing-cut | route=open/untracked-cut.md
'@
    Set-FixtureFile 'open/untracked-cut.md' 'unpublished producer original'
    $crossOwnerMissingRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'work/director/OPEN_DISPOSITION.md'
        ) -Message 'science: reject missing cross-owner original' | Out-Null
    }
    catch { $crossOwnerMissingRejected = $_.Exception.Message -match 'worktree-only' }
    if (-not $crossOwnerMissingRejected) { throw 'Director disposition citing an unpublished cross-owner original was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: open-ambiguous-negative'
    Set-FixtureFile 'open/direction.md' @'
# Open direction without retrieval disposition
This reasoning has ambiguous retrieval provenance.
'@
    $openAmbiguousRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'open/direction.md'
        ) -Message 'science: reject ambiguous open provenance' | Out-Null
    }
    catch { $openAmbiguousRejected = $_.Exception.Message -match 'Open-owned scientific checkpoint' }
    if (-not $openAmbiguousRejected) { throw 'Open scientific artifact without retrieval disposition was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: source-mismatch-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: mismatched-source
- 反事实科学收益或自包含依据：fixture counterfactual is present so this case isolates capsule mismatch.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-mismatch | outcome=adopted-source | effect=boundary | source-key=https://example.invalid/wrong | route=candidate/sources/lead.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    $sourceMismatchRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject source capsule mismatch' | Out-Null
    }
    catch { $sourceMismatchRejected = $_.Exception.Message -match 'does not match disposition' }
    if (-not $sourceMismatchRejected) { throw 'Mismatched source capsule marker was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: ambiguous-retrieval-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: ambiguous-retrieval
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    $ambiguousRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject ambiguous retrieval origin' | Out-Null
    }
    catch { $ambiguousRejected = $_.Exception.Message -match 'EXTERNAL-DEPENDENCY-DISPOSITION' }
    if (-not $ambiguousRejected) { throw 'Candidate Exposition without a retrieval disposition was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: missing-counterfactual-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: source-without-scientific-consequence
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-empty-consequence | outcome=adopted-source | effect=boundary | source-key=https://example.invalid/method | route=candidate/sources/method.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    $counterfactualRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject missing source consequence' | Out-Null
    }
    catch { $counterfactualRejected = $_.Exception.Message -match 'counterfactual source consequence' }
    if (-not $counterfactualRejected) { throw 'Adopted source without a counterfactual scientific consequence was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: missing-route-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: invalid-recoverable-claim
- 反事实科学收益或自包含依据：fixture local calculation is intentionally left worktree-only.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-local-math | outcome=no-adopt | effect=none | source-key=none | route=none
RECOVERABLE-SCIENCE-ROUTE | id=missing-native-result | route=candidate/untracked-result.json
'@
    Set-FixtureFile 'candidate/untracked-result.json' '{"answer": 99}'
    $worktreeOnlyRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject worktree only route' | Out-Null
    }
    catch { $worktreeOnlyRejected = $_.Exception.Message -match 'worktree-only' }
    if (-not $worktreeOnlyRejected) { throw 'Worktree-only recoverable route negative fixture was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: missing-source-negative'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: invalid-source-claim
- 反事实科学收益或自包含依据：fixture adopted source is intentionally left worktree-only.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-new-source | outcome=adopted-source | effect=construction | source-key=https://example.invalid/new | route=candidate/sources/untracked-new.md
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@
    Set-FixtureFile 'candidate/sources/untracked-new.md' @'
# New source
SOURCE-CAPSULE | source-key=https://example.invalid/new | role=scientific-decisive
'@
    $sourceWorktreeOnlyRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/CANDIDATE_EXPOSITION.md'
        ) -Message 'science: reject worktree only source' | Out-Null
    }
    catch { $sourceWorktreeOnlyRejected = $_.Exception.Message -match 'Source capsule route is worktree-only' }
    if (-not $sourceWorktreeOnlyRejected) { throw 'Worktree-only adopted source capsule was not rejected.' }

    Set-FixtureFile 'DOSSIER.md' '- 首次外部接触与后续检索依赖：`adopted-source`; routes=`candidate/sources/method.md;candidate/sources/lead.md`'
    $compoundDirectorSourceRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @(
            'DOSSIER.md',
            'candidate/native-result.json'
        ) -Message 'science: reject compound director source routes' | Out-Null
    }
    catch { $compoundDirectorSourceRejected = $_.Exception.Message -match 'one formal EXTERNAL-DEPENDENCY-DISPOSITION per source' }
    if (-not $compoundDirectorSourceRejected) { throw 'Compound Director adopted-source routes were not rejected.' }

    Set-FixtureFile 'DOSSIER.md' 'working-solution: candidate-a; checkpoint: published'
    Set-FixtureFile 'candidate/CANDIDATE_EXPOSITION.md' @'
state: accepted-after-disposition
- 反事实科学收益或自包含依据：candidate/native-result.json is the inspectable local calculation and does not settle external mechanisms.
EXTERNAL-DEPENDENCY-DISPOSITION | id=candidate-a-local-math | outcome=not-triggered-self-contained | effect=none | source-key=none | route=none
RECOVERABLE-SCIENCE-ROUTE | id=candidate-a-native-result | route=candidate/native-result.json
'@

    Set-FixtureFile 'KERNEL_MANIFEST.md' 'hashes are not science'
    $manifestRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @('DOSSIER.md','KERNEL_MANIFEST.md') -Message 'science: reject manifest' | Out-Null
    }
    catch { $manifestRejected = $_.Exception.Message -match 'outside the scientific checkpoint boundary' }
    if (-not $manifestRejected) { throw 'Hash manifest negative fixture was not rejected.' }

    Set-FixtureFile 'other.md' 'pre-existing staged work'
    & git -C $fixture add -- 'other.md'
    Set-FixtureFile 'candidate/native-result-2.json' '{"answer": 43}'
    $stagedRejected = $false
    try {
        & $publisher -RunRoot $fixture -Path @('DOSSIER.md','candidate/native-result-2.json') -Message 'science: reject staged collision' | Out-Null
    }
    catch { $stagedRejected = $_.Exception.Message -match 'pre-existing staged changes' }
    if (-not $stagedRejected) { throw 'Pre-existing staged-change negative fixture was not rejected.' }

    Write-Output 'Scientific checkpoint publisher qualification passed: Candidate/Open/Director retrieval dispositions, cross-owner Director recovery routes, counterfactual consequence text, source capsules and released official-instance results are recoverable; compound Director source routes, ambiguous/missing consequence, omitted cross-owner/worktree-only science/source routes, missing official results, machine absolute paths, capsule mismatch, manifest and staged-collision fixtures rejected.'
}
finally {
    $resolvedFixture = [IO.Path]::GetFullPath($fixture).TrimEnd('\')
    if (-not $resolvedFixture.StartsWith($tempBase + '\', [StringComparison]::OrdinalIgnoreCase) -or
        -not (Split-Path -Leaf $resolvedFixture).StartsWith('run-science-checkpoint-', [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove an unexpected fixture path: $resolvedFixture"
    }
    if (Test-Path -LiteralPath $resolvedFixture -PathType Container) {
        Remove-Item -LiteralPath $resolvedFixture -Recurse -Force -ErrorAction Stop
    }
}
