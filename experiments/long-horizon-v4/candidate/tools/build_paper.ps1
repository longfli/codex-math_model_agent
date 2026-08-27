param(
    [ValidateSet('body-evaluation','competition-delivery')]
    [string]$PaperOutputMode = 'body-evaluation',
    [string]$MainTex = 'paper/main.tex',
    [string]$AiUsageTex = 'support/ai-usage.tex',
    [string]$Profile = 'competition/cumcm-2026/submission-profile.json',
    [string]$Sourcebook,
    [string]$Prewrite,
    [string]$PrewriteCommit,
    [string]$PaperExperimentBoundary,
    [switch]$SkipSubmissionCheck
)

$ErrorActionPreference = 'Stop'
$runRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))

function Assert-NoReparsePath([string]$FullPath, [string]$Label) {
    $cursor = $runRoot
    $rootItem = Get-Item -LiteralPath $cursor -Force
    if (($rootItem.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "$Label uses a reparse-point Run root: $cursor" }
    $relative = [IO.Path]::GetRelativePath($runRoot, $FullPath)
    foreach ($part in @($relative -split '[\\/]' | Where-Object { $_ -and $_ -ne '.' })) {
        $cursor = Join-Path $cursor $part
        if (-not (Test-Path -LiteralPath $cursor)) { break }
        $item = Get-Item -LiteralPath $cursor -Force
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "$Label traverses a reparse point or junction: $cursor" }
    }
}

function Resolve-RunPath([string]$Path, [string]$Label, [ValidateSet('Any','Leaf','Container')] [string]$RequiredType = 'Any') {
    $full = if ([IO.Path]::IsPathFullyQualified($Path)) { [IO.Path]::GetFullPath($Path) } else { [IO.Path]::GetFullPath((Join-Path $runRoot $Path)) }
    $relative = [IO.Path]::GetRelativePath($runRoot, $full)
    if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) { throw "$Label escapes the Run root: $full" }
    Assert-NoReparsePath $full $Label
    if ($RequiredType -ne 'Any') {
        $pathType = if ($RequiredType -eq 'Leaf') { 'Leaf' } else { 'Container' }
        if (-not (Test-Path -LiteralPath $full -PathType $pathType)) { throw "$Label is not an existing $RequiredType path: $full" }
    }
    return $full
}

function Get-RunRelative([string]$Path) { return [IO.Path]::GetRelativePath($runRoot, [IO.Path]::GetFullPath($Path)).Replace('\','/') }
function Remove-LaTexComments([string]$Text) { return [regex]::Replace($Text, '(?m)(?<!\\)%.*$', '') }
function Get-EffectiveTexFiles([string]$EntryPath) {
    $compilationRoot = Split-Path -Parent $EntryPath
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($EntryPath)
    while ($pending.Count -gt 0) {
        $current = $pending.Pop()
        if (-not $seen.Add($current)) { continue }
        $text = Remove-LaTexComments (Get-Content -Raw -LiteralPath $current)
        foreach ($match in [regex]::Matches($text, '\\(?:input|include)\s*\{([^}]+)\}')) {
            $raw = $match.Groups[1].Value.Trim()
            if (-not [IO.Path]::GetExtension($raw)) { $raw = "$raw.tex" }
            $candidates = @(
                [IO.Path]::GetFullPath((Join-Path $compilationRoot $raw)),
                [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $current) $raw))
            ) | Select-Object -Unique
            $resolved = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
            if (-not $resolved) { throw "Effective TeX input is missing: $raw (included by $current)" }
            $pending.Push((Resolve-RunPath $resolved 'Effective TeX input' 'Leaf'))
        }
    }
    return @($seen | Sort-Object)
}
function Get-FileFingerprint([string]$Path) {
    return [ordered]@{ path = Get-RunRelative $Path; sha256 = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }
}
function Resolve-GitCommit([string]$Commit, [string]$Label) {
    if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw "$Label must be a full 40-hex Git commit." }
    $resolved = (& git -C $runRoot rev-parse "$Commit`^{commit}" 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $resolved -notmatch '^[0-9a-f]{40}$') { throw "$Label is not a readable Git commit: $Commit" }
    return $resolved
}
function Get-GitBlob([string]$Commit, [string]$Path, [string]$Label) {
    $gitRoot = (& git -C $runRoot rev-parse --show-toplevel 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $gitRoot) { throw 'Run root is not inside a Git worktree.' }
    $gitRelative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($gitRoot), [IO.Path]::GetFullPath($Path)).Replace('\','/')
    if ($gitRelative -eq '..' -or $gitRelative.StartsWith('../')) { throw "$Label is outside the Git worktree." }
    $blob = (& git -C $gitRoot rev-parse "$Commit`:$gitRelative" 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}$') { throw "$Label is absent from commit $Commit`: $gitRelative" }
    return $blob
}
function Get-PrewriteIdentity([string]$Path, [string]$CommittedAt) {
    $text = Get-Content -Raw -LiteralPath $Path
    function Read-PrewriteField([string]$Label) {
        $match = [regex]::Match($text, "(?m)^-\s*" + [regex]::Escape($Label) + "：\s*(.+?)\s*$")
        if (-not $match.Success) { throw "PREWRITE is missing identity field: $Label" }
        return $match.Groups[1].Value.Trim().Trim('`')
    }
    $status = Read-PrewriteField '状态'
    $freezeMode = (Read-PrewriteField 'freeze mode').Split('.')[0].Trim()
    $scientificCut = Read-PrewriteField 'scientific Cut ID / version / basis'
    $scientificCutPath = Read-PrewriteField 'scientific Cut artifact path'
    $scientificFreezeCommit = Resolve-GitCommit (Read-PrewriteField 'scientific freeze commit') 'Scientific freeze commit'
    $prewriteId = Read-PrewriteField 'PREWRITE ID / version'
    if ($status -ne 'ready' -or $freezeMode -notin @('ordinary','external-forced') -or
        $scientificCut -match '^(?:尚无|无|待填写)' -or $scientificCutPath -match '^(?:尚无|无|待填写)' -or $prewriteId -match '^(?:尚无|无|待填写)') {
        throw 'Formal build requires a ready versioned PREWRITE with a scientific Cut path/freeze commit and PREWRITE identity.'
    }
    $relative = Get-RunRelative $Path
    if ($relative -notmatch '^paper/prewrite/[^/]+-v[1-9][0-9]*\.md$' -or $relative -match '/_TEMPLATE/') { throw 'Formal PREWRITE must use paper/prewrite/<PREWRITE-ID>-vN.md, not a router or template.' }
    if ($prewriteId -notmatch '^(.+)@v([1-9][0-9]*)$' -or [IO.Path]::GetFileName($relative) -ne "$($Matches[1])-v$($Matches[2]).md") { throw 'PREWRITE ID/version does not match its immutable versioned filename.' }
    $prewriteCommitFull = Resolve-GitCommit $CommittedAt 'PREWRITE commit'
    & git -C $runRoot merge-base --is-ancestor $scientificFreezeCommit $prewriteCommitFull 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'PREWRITE commit is not a descendant of the scientific freeze commit.' }
    $prewriteBlob = Get-GitBlob $prewriteCommitFull $Path 'Versioned PREWRITE'
    $worktreeBlob = (& git -C $runRoot hash-object -- $Path 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $worktreeBlob -ne $prewriteBlob) { throw 'Versioned PREWRITE worktree bytes drifted from the gate-bound PREWRITE commit.' }
    $scientificCutFull = Resolve-RunPath $scientificCutPath 'Scientific Cut artifact' 'Leaf'
    $scientificCutBlob = Get-GitBlob $scientificFreezeCommit $scientificCutFull 'Scientific Cut artifact'
    $scientificWorktreeBlob = (& git -C $runRoot hash-object -- $scientificCutFull 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $scientificWorktreeBlob -ne $scientificCutBlob) { throw 'Scientific Cut worktree bytes drifted from the science-gate freeze commit.' }
    return [ordered]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant(); freezeMode = $freezeMode; scientificCutIdVersionBasis = $scientificCut; scientificCutPath = Get-RunRelative $scientificCutFull; scientificFreezeCommit = $scientificFreezeCommit; scientificCutBlob = $scientificCutBlob; prewriteIdVersion = $prewriteId; prewriteCommit = $prewriteCommitFull; prewriteBlob = $prewriteBlob }
}

function Get-SourcebookIdentity([string]$Path, [string]$CommittedAt, [string]$ExpectedPrewriteId, [string]$ExpectedPrewritePath) {
    $text = Get-Content -Raw -LiteralPath $Path
    function Read-SourcebookField([string]$Label) {
        $match = [regex]::Match($text, "(?m)^-\s*" + [regex]::Escape($Label) + "：\s*(.+?)\s*$")
        if (-not $match.Success) { throw "PAPER_SOURCEBOOK is missing identity field: $Label" }
        return $match.Groups[1].Value.Trim().Trim('`')
    }
    $status = Read-SourcebookField '状态'
    $sourcebookId = Read-SourcebookField 'PAPER_SOURCEBOOK ID / version'
    $paired = Read-SourcebookField 'paired PREWRITE ID / version / path'
    if ($status -ne 'ready') { throw 'Formal build requires a ready PAPER_SOURCEBOOK.' }
    $relative = Get-RunRelative $Path
    if ($relative -notmatch '^paper/sourcebook/[^/]+-v[1-9][0-9]*\.md$' -or $relative -match '/_TEMPLATE/') { throw 'Formal PAPER_SOURCEBOOK must use paper/sourcebook/<SOURCEBOOK-ID>-vN.md.' }
    if ($sourcebookId -notmatch '^(.+)@v([1-9][0-9]*)$' -or [IO.Path]::GetFileName($relative) -ne "$($Matches[1])-v$($Matches[2]).md") { throw 'PAPER_SOURCEBOOK ID/version does not match its immutable filename.' }
    if ($paired -ne "$ExpectedPrewriteId;$ExpectedPrewritePath") { throw 'PAPER_SOURCEBOOK does not bind the supplied PREWRITE.' }
    $commit = Resolve-GitCommit $CommittedAt 'PAPER_SOURCEBOOK/PREWRITE handoff commit'
    $blob = Get-GitBlob $commit $Path 'Versioned PAPER_SOURCEBOOK'
    $worktreeBlob = (& git -C $runRoot hash-object -- $Path 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $worktreeBlob -ne $blob) { throw 'Versioned PAPER_SOURCEBOOK drifted from the handoff commit.' }
    return [ordered]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant(); sourcebookIdVersion = $sourcebookId; handoffCommit = $commit; sourcebookBlob = $blob; pairedPrewriteIdVersion = $ExpectedPrewriteId; pairedPrewritePath = $ExpectedPrewritePath }
}

function Get-PaperExperimentIdentity([string]$Path) {
    $full = Resolve-RunPath $Path 'Paper experiment boundary' 'Leaf'
    $relative = Get-RunRelative $full
    if ($relative -notmatch '^work/system-experiments/[^/]+/BOUNDARY\.md$') { throw 'Paper experiment boundary must use work/system-experiments/<id>/BOUNDARY.md.' }
    $text = Get-Content -Raw -LiteralPath $full
    function Read-ExperimentField([string]$Label) {
        $m = [regex]::Match($text,"(?m)^-\s*" + [regex]::Escape($Label) + "：\s*(.+?)\s*$")
        if (-not $m.Success) { throw "Paper experiment boundary lacks field: $Label" }
        return $m.Groups[1].Value.Trim().Trim([char]96)
    }
    $specimen = Resolve-GitCommit (Read-ExperimentField 'specimen commit') 'Specimen commit'
    $systemSource = Read-ExperimentField 'paper-system source commit'
    if ($systemSource -notmatch '^[0-9a-fA-F]{40}$') { throw 'Paper-system source commit must be full 40-hex.' }
    $systemInstall = Resolve-GitCommit (Read-ExperimentField 'paper-system install commit') 'Paper-system install commit'
    foreach ($commit in @($specimen,$systemInstall)) {
        & git -C $runRoot merge-base --is-ancestor $commit HEAD 2>$null
        if ($LASTEXITCODE -ne 0) { throw 'Paper experiment commit identity is not an ancestor of current HEAD.' }
    }
    if ($text -notmatch '禁止读取W01/W02/W03' -or $text -notmatch '禁止读取同题范文') { throw 'Paper experiment boundary lacks explicit old-attempt/same-problem input isolation.' }
    return [ordered]@{ path=$relative; sha256=(Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLowerInvariant(); specimenCommit=$specimen; paperSystemSourceCommit=$systemSource.ToLowerInvariant(); paperSystemInstallCommit=$systemInstall }
}

function Resolve-PaperTool([string]$Name) {
    $command = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $command) { throw "Required paper tool is unavailable: $Name" }
    if ($Name -ne 'pdftoppm' -or $command.Source -notmatch '\.cmd$') { return $command.Source }

    # Some Codex desktop restarts leave the public pdftoppm.cmd shim pointing at
    # the old poppler\bin layout while the bundled executable lives in
    # poppler\Library\bin. Prefer the real executable when that exact sibling
    # runtime layout is present; this does not search or install another tool.
    $shimDirectory = Split-Path -Parent $command.Source
    foreach ($candidate in @(
        (Join-Path $shimDirectory '..\..\native\poppler\Library\bin\pdftoppm.exe'),
        (Join-Path $shimDirectory '..\..\native\poppler\bin\pdftoppm.exe')
    )) {
        $full = [IO.Path]::GetFullPath($candidate)
        if (Test-Path -LiteralPath $full -PathType Leaf) { return $full }
    }
    return $command.Source
}

$xelatexCommand = Resolve-PaperTool 'xelatex'
$biberCommand = Resolve-PaperTool 'biber'
$pdftoppmCommand = Resolve-PaperTool 'pdftoppm'

$mainFull = Resolve-RunPath $MainTex 'MainTex' 'Leaf'
$bodyFull = Resolve-RunPath 'paper/body.tex' 'BodyTex' 'Leaf'
$paperStructureCheck = Join-Path $PSScriptRoot 'check_paper_structure.ps1'
& $paperStructureCheck -MainTex (Get-RunRelative $mainFull) -BodyTex (Get-RunRelative $bodyFull)
$profileFull = Resolve-RunPath $Profile 'Submission profile' 'Leaf'
$rules = Get-Content -Raw -LiteralPath $profileFull | ConvertFrom-Json
if ([string]$rules.paperOutputModes.default -ne 'body-evaluation' -or
    -not [bool]$rules.paperOutputModes.'body-evaluation'.endsAtBibliography -or
    [bool]$rules.paperOutputModes.'body-evaluation'.requiresSupportPackage -or
    -not [bool]$rules.paperOutputModes.'competition-delivery'.requiresSupportPackage) {
    throw 'Submission profile does not declare the required body-evaluation/competition-delivery mode boundary.'
}
$isDelivery = $PaperOutputMode -eq 'competition-delivery'
$aiFull = if ($isDelivery) { Resolve-RunPath $AiUsageTex 'AiUsageTex' 'Leaf' } else { $null }
$supportManifestFull = if ($isDelivery) { Resolve-RunPath ([string]$rules.support.requiredManifest) 'Support manifest' 'Leaf' } else { $null }
if ([string]::IsNullOrWhiteSpace($Sourcebook) -or [string]::IsNullOrWhiteSpace($Prewrite) -or [string]::IsNullOrWhiteSpace($PrewriteCommit)) { throw 'Formal build requires explicit -Sourcebook, -Prewrite and their shared -PrewriteCommit.' }
$prewriteFull = Resolve-RunPath $Prewrite 'Versioned PREWRITE' 'Leaf'
$prewriteIdentity = Get-PrewriteIdentity $prewriteFull $PrewriteCommit
$sourcebookFull = Resolve-RunPath $Sourcebook 'Versioned PAPER_SOURCEBOOK' 'Leaf'
$sourcebookIdentity = Get-SourcebookIdentity $sourcebookFull $PrewriteCommit $prewriteIdentity.prewriteIdVersion $prewriteIdentity.path
$paperExperimentIdentity = if ($PaperExperimentBoundary) { Get-PaperExperimentIdentity $PaperExperimentBoundary } else { $null }
if ($null -eq $paperExperimentIdentity) {
    $checkRun = Join-Path $PSScriptRoot 'check_run.ps1'
    & $checkRun -ExpectedSourcebook $sourcebookIdentity.path -ExpectedSourcebookCommit $sourcebookIdentity.handoffCommit -ExpectedPrewrite $prewriteIdentity.path -ExpectedPrewriteCommit $prewriteIdentity.prewriteCommit -ExpectedScientificCut $prewriteIdentity.scientificCutPath -ExpectedScientificFreezeCommit $prewriteIdentity.scientificFreezeCommit -ExpectedPaperOutputMode $PaperOutputMode
    if ($LASTEXITCODE -ne 0) { throw 'Current RUN is not unlocked for the supplied Scientific Cut/PREWRITE double-gate basis.' }
}
$outputs = Resolve-RunPath 'outputs' 'Outputs directory'
if (-not (Test-Path -LiteralPath $outputs -PathType Container)) { New-Item -ItemType Directory -Path $outputs | Out-Null }
$buildId = "$(Get-Date -Format 'yyyyMMddTHHmmssfff')-$([guid]::NewGuid().ToString('N'))"
$buildRoot = Resolve-RunPath ("outputs/builds/{0}" -f $buildId) 'Unique build directory'
$paperBuild = Join-Path $buildRoot 'paper'
$renderRoot = Join-Path $buildRoot 'rendered-pages'
$buildDirectories = @($buildRoot,$paperBuild,$renderRoot)
if ($isDelivery) { $aiBuild = Join-Path $buildRoot 'ai-usage'; $buildDirectories += $aiBuild }
foreach ($dir in $buildDirectories) { New-Item -ItemType Directory -Path $dir | Out-Null }

function Invoke-Checked([string]$Command, [string[]]$Arguments, [string]$Failure) {
    $commandOutput = @(& $Command @Arguments 2>&1)
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        $commandOutput | Select-Object -Last 80 | ForEach-Object { Write-Host $_ }
        throw "$Failure (exit $exitCode)"
    }
}

function Build-XeLatexDocument([string]$Source, [string]$BuildDirectory, [bool]$UseBiber) {
    $sourceDirectory = Split-Path -Parent $Source
    $sourceName = Split-Path -Leaf $Source
    $jobName = [IO.Path]::GetFileNameWithoutExtension($sourceName)
    Push-Location $sourceDirectory
    try {
        $latexArgs = @('-interaction=nonstopmode','-halt-on-error','-file-line-error',"-output-directory=$BuildDirectory",$sourceName)
        Invoke-Checked $xelatexCommand $latexArgs "XeLaTeX first pass failed for $sourceName"
        if ($UseBiber) { Invoke-Checked $biberCommand @((Join-Path $BuildDirectory $jobName)) "Biber failed for $sourceName" }
        Invoke-Checked $xelatexCommand $latexArgs "XeLaTeX second pass failed for $sourceName"
        Invoke-Checked $xelatexCommand $latexArgs "XeLaTeX final pass failed for $sourceName"
    }
    finally { Pop-Location }
    $pdf = Join-Path $BuildDirectory "$jobName.pdf"
    if (-not (Test-Path -LiteralPath $pdf -PathType Leaf)) { throw "Expected PDF was not generated: $pdf" }
    return $pdf
}

$paperPdfBuilt = Build-XeLatexDocument $mainFull $paperBuild $true
$aiPdfBuilt = if ($isDelivery) { Build-XeLatexDocument $aiFull $aiBuild $false } else { $null }
$paperJobName = [IO.Path]::GetFileNameWithoutExtension($mainFull)
$paperPdf = Join-Path $outputs 'paper.pdf'
$aiPdf = Join-Path $outputs 'AI工具使用详情.pdf'

$pagePrefix = Join-Path $renderRoot 'page'
Invoke-Checked $pdftoppmCommand @('-png','-r','160',$paperPdfBuilt,$pagePrefix) 'Poppler page rendering failed'

$paperClosure = @(Get-EffectiveTexFiles $mainFull)
$aiClosure = if ($isDelivery) { @(Get-EffectiveTexFiles $aiFull) } else { @() }
$effectivePaperText = ($paperClosure | ForEach-Object { Remove-LaTexComments (Get-Content -Raw -LiteralPath $_) }) -join "`n"
$bibRoutes = @([regex]::Matches($effectivePaperText, '\\addbibresource\s*\{([^}]+)\}') | ForEach-Object { $_.Groups[1].Value.Trim() })
if ($bibRoutes.Count -ne 1) { throw 'Effective paper source must declare exactly one bibliography resource.' }
$bibFull = Resolve-RunPath ([IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $mainFull) $bibRoutes[0]))) 'Effective bibliography' 'Leaf'
$figurePaths = @()
foreach ($match in [regex]::Matches($effectivePaperText, '\\includegraphics(?:\[[^\]]*\])?\{([^}]+)\}')) {
    $raw = $match.Groups[1].Value.Trim()
    $candidates = if ([IO.Path]::GetExtension($raw)) { @($raw) } else { @($raw,"$raw.pdf","$raw.svg","$raw.png","$raw.jpg","$raw.jpeg") }
    $resolved = $candidates | ForEach-Object { [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $mainFull) $_)) } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $resolved) { throw "Referenced figure is missing: $raw" }
    $figurePaths += Resolve-RunPath $resolved 'Referenced figure' 'Leaf'
}
$modeInputs = @($bibFull,$profileFull)
if ($isDelivery) { $modeInputs += $supportManifestFull }
$inputPaths = @($paperClosure + $aiClosure + $modeInputs + $figurePaths | Sort-Object -Unique)
$inputFingerprints = @($inputPaths | ForEach-Object { Get-FileFingerprint $_ })
$supportEntries = @()
foreach ($line in $(if ($isDelivery) { Get-Content -LiteralPath $supportManifestFull } else { @() })) {
    if ($line -notmatch '^\s*-\s+\S') { continue }
    $archivePath = ($line -replace '^\s*-\s+','').Trim().Trim('`').Replace('\','/')
    if ($archivePath -match '[*?]') { throw "Support manifest entry cannot use a wildcard: $archivePath" }
    $sourceFull = if ($archivePath -eq ([string]$rules.support.requiredAiDetailPdf).Replace('\','/')) { $aiPdfBuilt } else { Resolve-RunPath $archivePath 'Support entry' 'Leaf' }
    $supportEntries += [ordered]@{ archivePath = $archivePath; sourcePath = Get-RunRelative $sourceFull; sha256 = (Get-FileHash -LiteralPath $sourceFull -Algorithm SHA256).Hash.ToLowerInvariant() }
}
$candidateManifest = [ordered]@{
    schemaVersion = 5
    state = 'candidate'
    paperOutputMode = $PaperOutputMode
    buildId = $buildId
    createdAt = (Get-Date).ToString('o')
    mainTex = Get-RunRelative $mainFull
    submissionProfile = Get-RunRelative $profileFull
    sourcebook = $sourcebookIdentity
    prewrite = $prewriteIdentity
    paperExperiment = $paperExperimentIdentity
    inputFingerprints = $inputFingerprints
    supportEntries = $supportEntries
    outputFingerprints = @((Get-FileFingerprint $paperPdfBuilt))
    buildRoot = Get-RunRelative $buildRoot
    paperBuildDirectory = Get-RunRelative $paperBuild
    paperAux = Get-RunRelative (Join-Path $paperBuild "$paperJobName.aux")
    paperPdf = Get-RunRelative $paperPdfBuilt
    renderedPagesDirectory = Get-RunRelative $renderRoot
}
if ($isDelivery) {
    $candidateManifest['aiUsageTex'] = Get-RunRelative $aiFull
    $candidateManifest['supportManifest'] = Get-RunRelative $supportManifestFull
    $candidateManifest['aiUsagePdf'] = Get-RunRelative $aiPdfBuilt
    $candidateManifest['submissionPaperPdf'] = Get-RunRelative $paperPdfBuilt
    $candidateManifest['submissionAiUsagePdf'] = Get-RunRelative $aiPdfBuilt
    $candidateManifest['outputFingerprints'] += Get-FileFingerprint $aiPdfBuilt
}
$candidateManifestPath = Join-Path $buildRoot 'candidate-build.json'
$candidateManifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $candidateManifestPath -Encoding utf8

if ($SkipSubmissionCheck) {
    Write-Output "BUILD_ID=$buildId"
    Write-Output "BUILD_STATE=candidate"
    Write-Output "BUILD_MANIFEST=$candidateManifestPath"
    Write-Output "PAPER_PDF=$paperPdfBuilt"
    if ($isDelivery) { Write-Output "AI_USAGE_PDF=$aiPdfBuilt" }
    Write-Output "RENDERED_PAGES=$renderRoot"
    Write-Output 'BOUNDARY=The unvalidated candidate was not promoted and cannot be consumed by packaging.'
    return
}

& (Join-Path $PSScriptRoot 'check_submission.ps1') -BuildManifest $candidateManifestPath -AllowCandidateBuild
if ($LASTEXITCODE -ne 0) { throw 'Submission check failed; the candidate build was not promoted.' }

if (-not $isDelivery) {
    $evaluationManifestPath = Join-Path $outputs 'current-evaluation.json'
    $evaluationPdf = Join-Path $outputs 'paper-evaluation.pdf'
    $evaluationMarker = Join-Path $outputs 'PAPER-EVALUATION-BUILD.md'
    $manifestTemp = Join-Path $outputs ("current-evaluation.{0}.tmp" -f $buildId)
    $paperStage = Join-Path $outputs ("paper-evaluation.{0}.tmp" -f $buildId)
    $markerTemp = Join-Path $outputs ("paper-evaluation-marker.{0}.tmp" -f $buildId)
    Copy-Item -LiteralPath $paperPdfBuilt -Destination $paperStage
    $evaluationManifest = [ordered]@{}
    foreach ($key in $candidateManifest.Keys) { $evaluationManifest[$key] = $candidateManifest[$key] }
    $evaluationManifest.state = 'evaluated-structure'
    $evaluationManifest.evaluatedAt = (Get-Date).ToString('o')
    $evaluationManifest.evaluationPaperPdf = Get-RunRelative $evaluationPdf
    $evaluationManifest.qualityState = 'pending-audit'
    $evaluationManifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestTemp -Encoding utf8
    @(
        "PAPER-EVALUATION-BUILD | state=evaluated-structure | quality-state=pending-audit | mode=body-evaluation | build=$buildId | manifest=outputs/current-evaluation.json | paper=outputs/paper-evaluation.pdf"
        'terminal-effect: none'
        'completion-authority: none'
        'boundary: This marker closes only the body-evaluation build/check pass. It is not accepted delivery, scientific-quality approval, or competition submission authority.'
    ) | Set-Content -LiteralPath $markerTemp -Encoding utf8
    try {
        Move-Item -LiteralPath $paperStage -Destination $evaluationPdf -Force
        Move-Item -LiteralPath $manifestTemp -Destination $evaluationManifestPath -Force
        Move-Item -LiteralPath $markerTemp -Destination $evaluationMarker -Force
    }
    finally {
        foreach ($stale in $paperStage,$manifestTemp,$markerTemp) { if (Test-Path -LiteralPath $stale -PathType Leaf) { Remove-Item -LiteralPath $stale -Force } }
    }
    Write-Output "BUILD_ID=$buildId"
    Write-Output 'BUILD_STATE=evaluated-structure'
    Write-Output 'PAPER_OUTPUT_MODE=body-evaluation'
    Write-Output "BUILD_MANIFEST=$evaluationManifestPath"
    Write-Output "PAPER_PDF=$evaluationPdf"
    Write-Output "EVALUATION_BUILD_MARKER=$evaluationMarker"
    Write-Output "RENDERED_PAGES=$renderRoot"
    Write-Output 'BOUNDARY=Evaluation closes only compilation, rendering, body-only and configured structural checks. Quality remains pending the paper audit; this cannot be packaged or consumed as delivery.'
    return
}

# Stable delivery aliases are written only after candidate validation.  The accepted
# manifest is the commit point and continues to route immutable files in buildRoot.
$paperStage = Join-Path $outputs ("paper.{0}.tmp" -f $buildId)
$aiStage = Join-Path $outputs ("ai-usage.{0}.tmp" -f $buildId)
$manifestPath = Join-Path $outputs 'current-build.json'
$manifestTemp = Join-Path $outputs ("current-build.{0}.tmp" -f $buildId)
Copy-Item -LiteralPath $paperPdfBuilt -Destination $paperStage
Copy-Item -LiteralPath $aiPdfBuilt -Destination $aiStage
$acceptedManifest = [ordered]@{}
foreach ($key in $candidateManifest.Keys) { $acceptedManifest[$key] = $candidateManifest[$key] }
$acceptedManifest.state = 'accepted'
$acceptedManifest.acceptedAt = (Get-Date).ToString('o')
$acceptedManifest.submissionPaperPdf = Get-RunRelative $paperPdf
$acceptedManifest.submissionAiUsagePdf = Get-RunRelative $aiPdf
$acceptedManifest | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestTemp -Encoding utf8
try {
    Move-Item -LiteralPath $paperStage -Destination $paperPdf -Force
    Move-Item -LiteralPath $aiStage -Destination $aiPdf -Force
    Move-Item -LiteralPath $manifestTemp -Destination $manifestPath -Force
}
finally {
    foreach ($stale in $paperStage,$aiStage,$manifestTemp) {
        if (Test-Path -LiteralPath $stale -PathType Leaf) { Remove-Item -LiteralPath $stale -Force }
    }
}

Write-Output "BUILD_ID=$buildId"
Write-Output 'BUILD_STATE=accepted'
Write-Output 'PAPER_OUTPUT_MODE=competition-delivery'
Write-Output "BUILD_MANIFEST=$manifestPath"
Write-Output "PAPER_PDF=$paperPdf"
Write-Output "AI_USAGE_PDF=$aiPdf"
Write-Output "RENDERED_PAGES=$renderRoot"
Write-Output 'BOUNDARY=Acceptance means only that compilation, rendering and configured structural checks passed. The current manifest is the authority; stable PDF aliases are delivery conveniences. Scientific correctness, claim support, visual semantics, prose quality, semantic identity safety, disclosure completeness and later rule compliance still require review.'
