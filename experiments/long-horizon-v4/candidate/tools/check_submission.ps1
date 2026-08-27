param(
    [ValidateSet('body-evaluation','competition-delivery')]
    [string]$PaperOutputMode = 'body-evaluation',
    [string]$Profile = 'competition/cumcm-2026/submission-profile.json',
    [switch]$Template,
    [string]$BuildManifest = 'outputs/current-build.json',
    [switch]$AllowCandidateBuild
)

$ErrorActionPreference = 'Stop'
$runRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))

function Resolve-PdfQaTool([string]$Name) {
    $command = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $command) { throw "Required PDF QA tool unavailable: $Name" }
    if ($command.Source -notmatch '\.cmd$') { return $command.Source }
    $shimDirectory = Split-Path -Parent $command.Source
    foreach ($candidate in @(
        (Join-Path $shimDirectory "..\..\native\poppler\Library\bin\$Name.exe"),
        (Join-Path $shimDirectory "..\..\native\poppler\bin\$Name.exe")
    )) {
        $full = [IO.Path]::GetFullPath($candidate)
        if (Test-Path -LiteralPath $full -PathType Leaf) { return $full }
    }
    return $command.Source
}

function Assert-NoReparsePath([string]$FullPath, [string]$Label) {
    $cursor = $runRoot
    foreach ($candidate in @($cursor) + @(([IO.Path]::GetRelativePath($runRoot, $FullPath) -split '[\\/]' | Where-Object { $_ -and $_ -ne '.' }) | ForEach-Object { $cursor = Join-Path $cursor $_; $cursor })) {
        if (-not (Test-Path -LiteralPath $candidate)) { break }
        $item = Get-Item -LiteralPath $candidate -Force
        if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw "$Label traverses a reparse point or junction: $candidate" }
    }
}

function Resolve-InRun([string]$Path, [string]$Label, [ValidateSet('Any','Leaf','Container')] [string]$RequiredType = 'Any') {
    $full = if ([IO.Path]::IsPathFullyQualified($Path)) { [IO.Path]::GetFullPath($Path) } else { [IO.Path]::GetFullPath((Join-Path $runRoot $Path)) }
    $rel = [IO.Path]::GetRelativePath($runRoot, $full)
    if ([IO.Path]::IsPathFullyQualified($rel) -or $rel -eq '..' -or $rel.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) { throw "$Label escapes Run root: $full" }
    Assert-NoReparsePath $full $Label
    if ($RequiredType -ne 'Any') {
        $pathType = if ($RequiredType -eq 'Leaf') { 'Leaf' } else { 'Container' }
        if (-not (Test-Path -LiteralPath $full -PathType $pathType)) { throw "$Label is not an existing $RequiredType path: $full" }
    }
    return $full
}

function Remove-LaTexComments([string]$Text) {
    return [regex]::Replace($Text, '(?m)(?<!\\)%.*$', '')
}

function Get-EffectiveTexFiles([string]$EntryPath, [string]$CompilationRoot) {
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push((Resolve-InRun $EntryPath 'TeX entry' 'Leaf'))
    $ordered = [Collections.Generic.List[string]]::new()
    while ($pending.Count -gt 0) {
        $current = $pending.Pop()
        if (-not $seen.Add($current)) { continue }
        $ordered.Add($current)
        $text = Remove-LaTexComments (Get-Content -Raw -LiteralPath $current)
        $matches = @([regex]::Matches($text, '\\(?:input|include)\s*\{([^}]+)\}'))
        [array]::Reverse($matches)
        foreach ($match in $matches) {
            $raw = $match.Groups[1].Value.Trim()
            if (-not [IO.Path]::GetExtension($raw)) { $raw = "$raw.tex" }
            $candidates = @(
                [IO.Path]::GetFullPath((Join-Path $CompilationRoot $raw)),
                [IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $current) $raw))
            ) | Select-Object -Unique
            $resolved = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
            if (-not $resolved) { throw "Effective TeX input is missing: $raw (included by $current)" }
            $pending.Push((Resolve-InRun $resolved 'Effective TeX input' 'Leaf'))
        }
    }
    return @($ordered)
}

function Get-RunRelative([string]$Path) { return [IO.Path]::GetRelativePath($runRoot, [IO.Path]::GetFullPath($Path)).Replace('\','/') }
function Get-FileFingerprint([string]$Path) { return [ordered]@{ path = Get-RunRelative $Path; sha256 = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() } }
function Resolve-GitCommit([string]$Commit, [string]$Label) {
    if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw "$Label must be a full 40-hex Git commit." }
    $resolved = (& git -C $runRoot rev-parse "$Commit`^{commit}" 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $resolved -notmatch '^[0-9a-f]{40}$') { throw "$Label is not a readable Git commit: $Commit" }
    return $resolved
}

function Expand-EffectiveTex([string]$EntryPath, [string]$CompilationRoot, [Collections.Generic.HashSet[string]]$Active = $null) {
    $current = Resolve-InRun $EntryPath 'TeX expansion entry' 'Leaf'
    if ($null -eq $Active) { $Active = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase) }
    if (-not $Active.Add($current)) { throw "Cyclic TeX input detected at: $current" }
    try {
        $text = Remove-LaTexComments (Get-Content -Raw -LiteralPath $current)
        $matches = @([regex]::Matches($text, '\\(?:input|include)\s*\{([^}]+)\}'))
        if ($matches.Count -eq 0) { return $text }
        $builder = [Text.StringBuilder]::new()
        $cursor = 0
        foreach ($match in $matches) {
            [void]$builder.Append($text.Substring($cursor,$match.Index-$cursor))
            $raw = $match.Groups[1].Value.Trim()
            if (-not [IO.Path]::GetExtension($raw)) { $raw = "$raw.tex" }
            $candidates = @([IO.Path]::GetFullPath((Join-Path $CompilationRoot $raw)),[IO.Path]::GetFullPath((Join-Path (Split-Path -Parent $current) $raw))) | Select-Object -Unique
            $resolved = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
            if (-not $resolved) { throw "Effective TeX input is missing: $raw (included by $current)" }
            [void]$builder.Append((Expand-EffectiveTex $resolved $CompilationRoot $Active))
            $cursor = $match.Index + $match.Length
        }
        [void]$builder.Append($text.Substring($cursor))
        return $builder.ToString()
    }
    finally { [void]$Active.Remove($current) }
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
        throw 'Formal check requires a ready versioned PREWRITE with a scientific Cut path/freeze commit and PREWRITE identity.'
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
    $scientificCutFull = Resolve-InRun $scientificCutPath 'Scientific Cut artifact' 'Leaf'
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
    if ((Read-SourcebookField '状态') -ne 'ready') { throw 'Formal check requires a ready PAPER_SOURCEBOOK.' }
    $sourcebookId = Read-SourcebookField 'PAPER_SOURCEBOOK ID / version'
    $paired = Read-SourcebookField 'paired PREWRITE ID / version / path'
    $relative = Get-RunRelative $Path
    if ($relative -notmatch '^paper/sourcebook/[^/]+-v[1-9][0-9]*\.md$' -or $relative -match '/_TEMPLATE/') { throw 'Formal PAPER_SOURCEBOOK must use an immutable versioned path.' }
    if ($sourcebookId -notmatch '^(.+)@v([1-9][0-9]*)$' -or [IO.Path]::GetFileName($relative) -ne "$($Matches[1])-v$($Matches[2]).md") { throw 'PAPER_SOURCEBOOK ID/version does not match its filename.' }
    if ($paired -ne "$ExpectedPrewriteId;$ExpectedPrewritePath") { throw 'PAPER_SOURCEBOOK does not bind the manifest PREWRITE.' }
    $commit = Resolve-GitCommit $CommittedAt 'PAPER_SOURCEBOOK/PREWRITE handoff commit'
    $blob = Get-GitBlob $commit $Path 'Versioned PAPER_SOURCEBOOK'
    $worktreeBlob = (& git -C $runRoot hash-object -- $Path 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $worktreeBlob -ne $blob) { throw 'Versioned PAPER_SOURCEBOOK drifted after build.' }
    return [ordered]@{ path = $relative; sha256 = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant(); sourcebookIdVersion = $sourcebookId; handoffCommit = $commit; sourcebookBlob = $blob; pairedPrewriteIdVersion = $ExpectedPrewriteId; pairedPrewritePath = $ExpectedPrewritePath }
}

function Get-PaperExperimentIdentity([string]$Path) {
    $full = Resolve-InRun $Path 'Paper experiment boundary' 'Leaf'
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
    if ($text -notmatch '禁止读取W01/W02/W03' -or $text -notmatch '禁止读取同题范文') { throw 'Paper experiment boundary lacks explicit input isolation.' }
    return [ordered]@{ path=$relative; sha256=(Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLowerInvariant(); specimenCommit=$specimen; paperSystemSourceCommit=$systemSource.ToLowerInvariant(); paperSystemInstallCommit=$systemInstall }
}

$currentBuild = $null
if (-not $Template) {
    $currentBuildPath = Resolve-InRun $BuildManifest 'Build manifest' 'Leaf'
    $currentBuild = Get-Content -Raw -LiteralPath $currentBuildPath | ConvertFrom-Json
    if ($currentBuild.schemaVersion -ne 5 -or -not $currentBuild.buildId -or $null -eq $currentBuild.sourcebook) { throw 'Build manifest is invalid or predates the PAPER_SOURCEBOOK/PREWRITE handoff.' }
    if ($currentBuild.schemaVersion -eq 4) { $PaperOutputMode = 'competition-delivery' }
    else { $PaperOutputMode = [string]$currentBuild.paperOutputMode }
    if ($PaperOutputMode -notin @('body-evaluation','competition-delivery')) { throw 'Build manifest has an invalid paper-output-mode.' }
    $allowedStates = if ($AllowCandidateBuild) { @('candidate','accepted','evaluated-structure') } elseif ($PaperOutputMode -eq 'body-evaluation') { @('evaluated-structure') } else { @('accepted') }
    if ($currentBuild.state -notin $allowedStates) { throw "Build manifest is not in an allowed state: $($currentBuild.state)" }
    $Profile = [string]$currentBuild.submissionProfile
}

$profilePath = Resolve-InRun $Profile 'Submission profile' 'Leaf'
$rules = Get-Content -Raw -LiteralPath $profilePath | ConvertFrom-Json
if ($rules.status -ne 'project-owned-replaceable') { throw 'Submission profile must remain explicitly project-owned and replaceable.' }
if ($rules.build.engine -ne 'xelatex' -or $rules.build.bibliography -ne 'biber' -or $rules.build.bibliographyStyle -ne 'gb7714-2015') { throw 'Submission profile does not declare the required XeLaTeX/Biber/gb7714-2015 chain.' }
if ([string]$rules.paperOutputModes.default -ne 'body-evaluation' -or
    -not [bool]$rules.paperOutputModes.'body-evaluation'.endsAtBibliography -or
    [bool]$rules.paperOutputModes.'body-evaluation'.requiresSupportPackage -or
    -not [bool]$rules.paperOutputModes.'competition-delivery'.requiresSupportPackage) {
    throw 'Submission profile does not declare the required body-evaluation/competition-delivery mode boundary.'
}
$aiStatementProfile = $rules.paper.aiStatement
if ($null -eq $aiStatementProfile -or [string]::IsNullOrWhiteSpace([string]$aiStatementProfile.purposePlaceholder)) {
    throw 'Submission profile must declare the in-body AI statement placeholder.'
}
$aiModeProfile = $aiStatementProfile.modes.PSObject.Properties[$PaperOutputMode].Value
if ($null -eq $aiModeProfile -or [string]::IsNullOrWhiteSpace([string]$aiModeProfile.prefix) -or [string]::IsNullOrWhiteSpace([string]$aiModeProfile.suffix)) {
    throw "Submission profile has no complete in-body AI statement for mode: $PaperOutputMode"
}
$isDelivery = $PaperOutputMode -eq 'competition-delivery'
if ([bool]$aiModeProfile.mentionsSupportPackage -ne $isDelivery) {
    throw 'Submission profile AI statement/support-package semantics disagree with the selected paper-output mode.'
}
# In-memory positive/negative profile cases: the body template is admissible only
# in body-evaluation, and delivery-only support semantics must remain distinct.
$bodyAiModeProfile = $aiStatementProfile.modes.PSObject.Properties['body-evaluation'].Value
$deliveryAiModeProfile = $aiStatementProfile.modes.PSObject.Properties['competition-delivery'].Value
$bodyAiTemplate = ([string]$bodyAiModeProfile.prefix) + ([string]$aiStatementProfile.purposePlaceholder) + ([string]$bodyAiModeProfile.suffix)
$deliveryAiTemplate = ([string]$deliveryAiModeProfile.prefix) + ([string]$aiStatementProfile.purposePlaceholder) + ([string]$deliveryAiModeProfile.suffix)
if ($bodyAiTemplate -eq $deliveryAiTemplate -or [bool]$bodyAiModeProfile.mentionsSupportPackage -or -not [bool]$deliveryAiModeProfile.mentionsSupportPackage) {
    throw 'Submission profile does not distinguish the positive body-evaluation and negative delivery-only AI statement cases.'
}

$mainTex = Resolve-InRun $(if ($Template) { 'paper/main.tex' } else { [string]$currentBuild.mainTex }) 'Paper source' 'Leaf'
$aiSource = if ($isDelivery) { Resolve-InRun $(if ($Template) { [string]$rules.support.requiredAiDetailSource } else { [string]$currentBuild.aiUsageTex }) 'AI detail source' 'Leaf' } else { $null }
$supportManifest = if ($isDelivery) { Resolve-InRun $(if ($Template) { [string]$rules.support.requiredManifest } else { [string]$currentBuild.supportManifest }) 'Support manifest' 'Leaf' } else { $null }
$paperRoot = Split-Path -Parent $mainTex
$effectiveSourceFiles = @(Get-EffectiveTexFiles $mainTex $paperRoot)
$effectiveAiFiles = if ($isDelivery) { @(Get-EffectiveTexFiles $aiSource (Split-Path -Parent $aiSource)) } else { @() }
$effectiveSourceText = Expand-EffectiveTex $mainTex $paperRoot
$templateRoot = [IO.Path]::GetFullPath((Join-Path $runRoot 'competition\cumcm-2026\template'))
$completionFiles = @($effectiveSourceFiles + $effectiveAiFiles | Sort-Object -Unique | Where-Object {
    $rel = [IO.Path]::GetRelativePath($templateRoot, $_)
    [IO.Path]::IsPathFullyQualified($rel) -or $rel -eq '..' -or $rel.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")
})
$completionText = ($completionFiles | ForEach-Object { Get-Content -Raw -LiteralPath $_ }) -join "`n"
$aiText = if ($isDelivery) { Get-Content -Raw -LiteralPath $aiSource } else { '' }

if ($rules.paper.forbidTableOfContents -and $effectiveSourceText -match '\\tableofcontents\b') { throw 'A table of contents is forbidden by this submission profile.' }
$bibRoutes = @([regex]::Matches($effectiveSourceText, '\\addbibresource\s*\{([^}]+)\}') | ForEach-Object { $_.Groups[1].Value.Trim() })
if ($bibRoutes.Count -ne 1) { throw 'Effective paper source must declare exactly one bibliography resource.' }
$effectiveBib = Resolve-InRun ([IO.Path]::GetFullPath((Join-Path $paperRoot $bibRoutes[0]))) 'Effective bibliography route' 'Leaf'
$bibText = Get-Content -Raw -LiteralPath $effectiveBib
if ($effectiveSourceText -notmatch '\\printbibliography\b') { throw 'Effective paper source does not print the bibliography.' }
$aiMarkers = @([regex]::Matches($effectiveSourceText, '\\AIUsed\{([^{}]*)\}'))
if ($aiMarkers.Count -ne 1) { throw 'Paper source must contain exactly one explicit in-body AI assistance marker (\AIUsed{...}).' }
$aiMarkerIndex = $aiMarkers[0].Index
$bibliographyIndex = $effectiveSourceText.IndexOf('\printbibliography', [StringComparison]::Ordinal)
if ($rules.paper.aiStatementBeforeBibliography -and ($aiMarkerIndex -lt 0 -or $bibliographyIndex -lt 0 -or $aiMarkerIndex -gt $bibliographyIndex)) { throw 'AI tool statement must appear before the bibliography.' }
$aiStatement = $aiMarkers[0].Groups[1].Value.Trim()
$aiPrefix = [string]$aiModeProfile.prefix
$aiSuffix = [string]$aiModeProfile.suffix
if (-not $aiStatement.StartsWith($aiPrefix,[StringComparison]::Ordinal) -or -not $aiStatement.EndsWith($aiSuffix,[StringComparison]::Ordinal)) {
    throw "AI tool statement does not match the submission-profile semantics for mode: $PaperOutputMode"
}
foreach ($otherModeProperty in $aiStatementProfile.modes.PSObject.Properties) {
    if ($otherModeProperty.Name -eq $PaperOutputMode) { continue }
    $otherSuffix = [string]$otherModeProperty.Value.suffix
    if (-not [string]::IsNullOrWhiteSpace($otherSuffix) -and $otherSuffix.Length -gt $aiSuffix.Length -and $aiStatement.EndsWith($otherSuffix,[StringComparison]::Ordinal)) {
        throw "AI tool statement uses the submission-profile suffix for another mode: $($otherModeProperty.Name)"
    }
}
$aiPurposeLength = $aiStatement.Length - $aiPrefix.Length - $aiSuffix.Length
if ($aiPurposeLength -lt 1) { throw 'AI tool statement has no declared purpose.' }
$aiPurpose = $aiStatement.Substring($aiPrefix.Length,$aiPurposeLength).Trim()
if ($Template) {
    if ($aiPurpose -ne [string]$aiStatementProfile.purposePlaceholder) { throw 'Template AI tool statement must use the submission-profile purpose placeholder.' }
}
elseif ([string]::IsNullOrWhiteSpace($aiPurpose) -or $aiPurpose -eq [string]$aiStatementProfile.purposePlaceholder) {
    throw 'Run-owned AI tool statement must replace the submission-profile purpose placeholder.'
}
if ($PaperOutputMode -eq 'body-evaluation') {
    if ($effectiveSourceText -match '\\appendix\b') { throw 'body-evaluation forbids an appendix.' }
    foreach ($sourceFile in $effectiveSourceFiles) {
        $sourceRelative = Get-RunRelative $sourceFile
        if ($sourceRelative -match '(?i)(?:^|/)(?:appendix|appendices)(?:/|\.|$)') { throw "body-evaluation forbids appendix input: $sourceRelative" }
    }
    $bibliographyParts = @($effectiveSourceText -split '\\printbibliography(?:\[[^\]]*\])?',2)
    if ($bibliographyParts.Count -ne 2) { throw 'body-evaluation requires exactly one expanded bibliography endpoint.' }
    $afterBibliography = [regex]::Replace($bibliographyParts[1], '\\(?:label\{[^}]+\}|end\{document\})', '')
    if ($afterBibliography -match '[^\s]') { throw 'body-evaluation forbids substantive expanded LaTeX content after the bibliography.' }
}

$declaredBibKeys = @([regex]::Matches($bibText, '(?im)^\s*@\w+\s*\{\s*([^,\s]+)\s*,') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
$citedKeys = @()
foreach ($m in [regex]::Matches($effectiveSourceText, '\\(?:auto|text|paren|foot)?cite\w*\s*(?:\[[^\]]*\]\s*)*\{([^}]+)\}')) { $citedKeys += $m.Groups[1].Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
$missingCitations = @($citedKeys | Sort-Object -Unique | Where-Object { $_ -notin $declaredBibKeys })
if ($missingCitations.Count -gt 0) { throw "Citation keys are missing from references.bib: $($missingCitations -join ', ')" }

$figurePaths = @()
foreach ($m in [regex]::Matches($effectiveSourceText, '\\includegraphics(?:\[[^\]]*\])?\{([^}]+)\}')) {
    $raw = $m.Groups[1].Value.Trim()
    $candidates = if ([IO.Path]::GetExtension($raw)) { @($raw) } else { @($raw, "$raw.pdf", "$raw.svg", "$raw.png", "$raw.jpg", "$raw.jpeg") }
    $resolved = $candidates | ForEach-Object { [IO.Path]::GetFullPath((Join-Path $paperRoot $_)) } | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $resolved) { throw "Referenced figure is missing: $raw" }
    $figurePaths += Resolve-InRun $resolved 'Referenced figure' 'Leaf'
}

# This is deliberately a narrow structural check. It proves that a formal
# graphic has a LaTeX caption, stable label and body reference; it does not
# judge visual maturity, caption quality, scientific meaning or prose linkage.
$figureBlocks = @([regex]::Matches($effectiveSourceText, '(?is)\\begin\{figure\*?\}(.*?)\\end\{figure\*?\}'))
$graphicsInsideFigures = 0
$allFigureLabels = @()
foreach ($blockMatch in $figureBlocks) {
    $block = $blockMatch.Groups[1].Value
    $blockGraphics = @([regex]::Matches($block, '\\includegraphics(?:\[[^\]]*\])?\{[^}]+\}'))
    $graphicsInsideFigures += $blockGraphics.Count
    if ($blockGraphics.Count -eq 0 -and $block -notmatch '\\begin\{tikzpicture\}') { throw 'Each formal figure environment must contain a graphic or TikZ picture.' }
    if ($block -notmatch '\\caption(?:\[[^\]]*\])?\{') { throw 'Each formal figure environment must contain a LaTeX caption.' }
    $blockLabels = @([regex]::Matches($block, '\\label\{(fig:[^}]+)\}') | ForEach-Object { $_.Groups[1].Value })
    if ($blockLabels.Count -eq 0) { throw 'Each formal figure environment must contain a stable fig: label.' }
    $allFigureLabels += $blockLabels
}
if ($graphicsInsideFigures -ne $figurePaths.Count) { throw 'Every included graphic must be enclosed by a formal figure environment.' }
$duplicateFigureLabels = @($allFigureLabels | Group-Object | Where-Object Count -gt 1 | ForEach-Object Name)
if ($duplicateFigureLabels.Count -gt 0) { throw "Figure labels must be unique: $($duplicateFigureLabels -join ', ')" }
$referencedFigureLabels = @()
foreach ($m in [regex]::Matches($effectiveSourceText, '\\(?:auto|[Cc])?ref\{([^}]+)\}')) {
    $referencedFigureLabels += $m.Groups[1].Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -like 'fig:*' }
}
$orphanFigureLabels = @($allFigureLabels | Sort-Object -Unique | Where-Object { $_ -notin $referencedFigureLabels })
if ($orphanFigureLabels.Count -gt 0) { throw "Formal figures must be cited in the body: $($orphanFigureLabels -join ', ')" }

if ($isDelivery) { foreach ($heading in @('工具、版本、机构与使用日期','使用阶段、目的与边界','关键提示与回复摘要','实际采纳内容','人工核验与修改')) { if ($aiText -notmatch [regex]::Escape($heading)) { throw "AI detail source is missing required section: $heading" } } }
if (-not $Template) {
    if ($completionText -match '待替换|(?-i:\{\{[A-Z][A-Z0-9_]*\}\})|\b(?:TODO|TBD)\b' -or $bibText -match '待替换|\b(?:TODO|TBD)\b' -or ($isDelivery -and $aiText -match '待替换|\b(?:TODO|TBD)\b')) { throw 'Final Run-owned paper sources still contain a placeholder.' }
    $modeInputs = @($effectiveBib,$profilePath)
    if ($isDelivery) { $modeInputs += $supportManifest }
    $expectedInputPaths = @($effectiveSourceFiles + $effectiveAiFiles + $modeInputs + $figurePaths | Sort-Object -Unique)
    $expectedInputs = @($expectedInputPaths | ForEach-Object { Get-FileFingerprint $_ })
    $manifestInputs = @($currentBuild.inputFingerprints | Sort-Object { [string]$_.path })
    $expectedInputs = @($expectedInputs | Sort-Object { [string]$_.path })
    if ($manifestInputs.Count -ne $expectedInputs.Count) { throw 'Effective source closure no longer matches the accepted build input set.' }
    for ($i=0; $i -lt $expectedInputs.Count; $i++) {
        if ($manifestInputs[$i].path -ne $expectedInputs[$i].path -or $manifestInputs[$i].sha256 -ne $expectedInputs[$i].sha256) {
            throw "Accepted build input drifted: expected $($manifestInputs[$i].path), observed $($expectedInputs[$i].path)."
        }
    }
    $prewritePath = Resolve-InRun ([string]$currentBuild.prewrite.path) 'PREWRITE basis' 'Leaf'
    $prewrite = Get-PrewriteIdentity $prewritePath ([string]$currentBuild.prewrite.prewriteCommit)
    $sourcebookPath = Resolve-InRun ([string]$currentBuild.sourcebook.path) 'PAPER_SOURCEBOOK basis' 'Leaf'
    $sourcebook = Get-SourcebookIdentity $sourcebookPath ([string]$currentBuild.sourcebook.handoffCommit) $prewrite.prewriteIdVersion $prewrite.path
    if ($null -ne $currentBuild.paperExperiment) {
        $paperExperiment = Get-PaperExperimentIdentity ([string]$currentBuild.paperExperiment.path)
        foreach ($field in 'path','sha256','specimenCommit','paperSystemSourceCommit','paperSystemInstallCommit') {
            if ([string]$currentBuild.paperExperiment.$field -ne [string]$paperExperiment[$field]) { throw "Paper experiment identity drifted after build: $field" }
        }
    }
    else {
        $checkRun = Join-Path $PSScriptRoot 'check_run.ps1'
        & $checkRun -ExpectedSourcebook $sourcebook.path -ExpectedSourcebookCommit $sourcebook.handoffCommit -ExpectedPrewrite $prewrite.path -ExpectedPrewriteCommit $prewrite.prewriteCommit -ExpectedScientificCut $prewrite.scientificCutPath -ExpectedScientificFreezeCommit $prewrite.scientificFreezeCommit -ExpectedPaperOutputMode $PaperOutputMode
        if ($LASTEXITCODE -ne 0) { throw 'Build manifest no longer matches the current unlocked Scientific Cut/PREWRITE double-gate basis.' }
    }
    foreach ($field in 'path','sha256','freezeMode','scientificCutIdVersionBasis','scientificCutPath','scientificFreezeCommit','scientificCutBlob','prewriteIdVersion','prewriteCommit','prewriteBlob') {
        if ([string]$currentBuild.prewrite.$field -ne [string]$prewrite[$field]) { throw "PREWRITE identity drifted after build: $field" }
    }
    foreach ($field in 'path','sha256','sourcebookIdVersion','handoffCommit','sourcebookBlob','pairedPrewriteIdVersion','pairedPrewritePath') {
        if ([string]$currentBuild.sourcebook.$field -ne [string]$sourcebook[$field]) { throw "PAPER_SOURCEBOOK identity drifted after build: $field" }
    }
    foreach ($fingerprint in @($currentBuild.outputFingerprints)) {
        $outputPath = Resolve-InRun ([string]$fingerprint.path) 'Built output' 'Leaf'
        if ((Get-FileHash -LiteralPath $outputPath -Algorithm SHA256).Hash.ToLowerInvariant() -ne [string]$fingerprint.sha256) { throw "Immutable built output drifted: $($fingerprint.path)" }
    }
}
$manifestLines = if ($isDelivery) { @(Get-Content -LiteralPath $supportManifest | Where-Object { $_ -match '^\s*-\s+\S' }) } else { @() }
if ($isDelivery -and $manifestLines.Count -eq 0) { throw 'Support manifest has no file entries.' }
foreach ($line in $manifestLines) {
    $entry = ($line -replace '^\s*-\s+','').Trim().Trim('`')
    if ($entry -match '[*?]') { throw "Support manifest entry cannot use a wildcard: $entry" }
    if (-not $Template) {
        $entryPath = if ($entry.Replace('\','/') -eq ([string]$rules.support.requiredAiDetailPdf).Replace('\','/')) { [string]$currentBuild.aiUsagePdf } else { $entry }
        $null = Resolve-InRun $entryPath 'Support manifest entry' 'Leaf'
    }
}

if (-not $Template -and $isDelivery) {
    $observedSupportEntries = @()
    foreach ($line in $manifestLines) {
        $archivePath = ($line -replace '^\s*-\s+','').Trim().Trim('`').Replace('\','/')
        $sourcePath = if ($archivePath -eq ([string]$rules.support.requiredAiDetailPdf).Replace('\','/')) { [string]$currentBuild.aiUsagePdf } else { $archivePath }
        $sourceFull = Resolve-InRun $sourcePath 'Support entry fingerprint' 'Leaf'
        $observedSupportEntries += [ordered]@{ archivePath = $archivePath; sourcePath = Get-RunRelative $sourceFull; sha256 = (Get-FileHash -LiteralPath $sourceFull -Algorithm SHA256).Hash.ToLowerInvariant() }
    }
    $expectedSupport = @($currentBuild.supportEntries | Sort-Object archivePath)
    $observedSupportEntries = @($observedSupportEntries | Sort-Object archivePath)
    if ($expectedSupport.Count -ne $observedSupportEntries.Count) { throw 'Support FILELIST entries drifted after build.' }
    for ($i=0; $i -lt $expectedSupport.Count; $i++) {
        foreach ($field in 'archivePath','sourcePath','sha256') {
            if ([string]$expectedSupport[$i].$field -ne [string]$observedSupportEntries[$i][$field]) { throw "Support entry drifted after build: $($expectedSupport[$i].archivePath)" }
        }
    }
}

if (-not $Template) {
    $paperPath = Resolve-InRun $currentBuild.paperPdf 'Current paper PDF' 'Leaf'
    $auxPath = Resolve-InRun $currentBuild.paperAux 'Current paper AUX' 'Leaf'
    $renderedPages = Resolve-InRun $currentBuild.renderedPagesDirectory 'Current rendered pages' 'Container'
    if (-not (Get-ChildItem -LiteralPath $renderedPages -Filter 'page-*.png' -File | Select-Object -First 1)) { throw 'Current build manifest points to no rendered paper pages.' }
    if ((Get-Item -LiteralPath $paperPath).Length -gt [int64]$rules.paper.maxBytes) { throw 'Paper PDF exceeds the configured byte limit.' }
    $pdfinfoCommand = Resolve-PdfQaTool 'pdfinfo'
    $pdftotextCommand = Resolve-PdfQaTool 'pdftotext'
    $pdfInfo = (& $pdfinfoCommand $paperPath 2>&1) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw 'pdfinfo failed on current paper PDF.' }
    $totalPagesMatch = [regex]::Match($pdfInfo, '(?m)^Pages:\s+(\d+)\s*$')
    if (-not $totalPagesMatch.Success) { throw 'Could not read paper page count.' }
    $aux = Get-Content -Raw -LiteralPath $auxPath
    $first = [regex]::Match($aux, '\\newlabel\{paperbody:first\}\{\{[^}]*\}\{(\d+)\}')
    $last = [regex]::Match($aux, '\\newlabel\{paperbody:last\}\{\{[^}]*\}\{(\d+)\}')
    if (-not $first.Success -or -not $last.Success) { throw 'Paper source must preserve paperbody:first and paperbody:last labels.' }
    $bodyPages = [int]$last.Groups[1].Value - [int]$first.Groups[1].Value + 1
    if ($bodyPages -gt [int]$rules.paper.maxBodyPages) { throw "Paper body exceeds page limit: $bodyPages > $($rules.paper.maxBodyPages)" }
    $qaRoot = Split-Path -Parent $auxPath
    $textPath = Join-Path $qaRoot 'paper-text.txt'
    $firstTextPath = Join-Path $qaRoot 'paper-first-page.txt'
    & $pdftotextCommand -layout $paperPath $textPath
    if ($LASTEXITCODE -ne 0) { throw 'pdftotext failed on current paper PDF.' }
    & $pdftotextCommand -f 1 -l 1 -layout $paperPath $firstTextPath
    if ($LASTEXITCODE -ne 0) { throw 'Could not extract the first page.' }
    $renderedText = Get-Content -Raw -LiteralPath $textPath
    $firstPageText = Get-Content -Raw -LiteralPath $firstTextPath
    foreach ($required in $rules.paper.firstPageMustContain) { if ($firstPageText -notmatch [regex]::Escape([string]$required)) { throw "First page is missing required text: $required" } }
    foreach ($pattern in $rules.paper.anonymousPatterns) { if ($renderedText -match [regex]::Escape([string]$pattern)) { throw "Rendered paper contains a configured anonymity-risk literal: $pattern" } }
    $aiPdf = if ($isDelivery) { Resolve-InRun $currentBuild.aiUsagePdf 'Current AI usage PDF' 'Leaf' } else { $null }
    if ($isDelivery -and (Get-Item -LiteralPath $aiPdf).Length -eq 0) { throw 'Current AI usage PDF is empty.' }
    if ($isDelivery -and $currentBuild.state -eq 'accepted') {
        $submissionPaper = Resolve-InRun $currentBuild.submissionPaperPdf 'Accepted paper alias' 'Leaf'
        $submissionAi = Resolve-InRun $currentBuild.submissionAiUsagePdf 'Accepted AI-detail alias' 'Leaf'
        if ((Get-FileHash -LiteralPath $submissionPaper -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $paperPath -Algorithm SHA256).Hash -or
            (Get-FileHash -LiteralPath $submissionAi -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $aiPdf -Algorithm SHA256).Hash) {
            throw 'Accepted delivery aliases no longer match immutable build outputs.'
        }
    }
    Write-Output "BUILD_ID=$($currentBuild.buildId)"
    Write-Output "PAPER_TOTAL_PAGES=$($totalPagesMatch.Groups[1].Value)"
    Write-Output "PAPER_BODY_PAGES=$bodyPages"
    Write-Output "FORMAL_FIGURE_REFERENCES=$($figurePaths.Count)"
    if ($PaperOutputMode -eq 'body-evaluation') {
        Write-Output 'QUALITY_REVIEW_REQUIRED=true'
        Write-Output 'QUALITY_STATE=pending-audit'
    }
}

Write-Output "PAPER_OUTPUT_MODE=$PaperOutputMode"
Write-Output 'Paper structural check passed.'
Write-Output 'BOUNDARY=This structural check does not verify scientific correctness, evidence sufficiency, figure semantics, prose naturalness, domain narrative quality, real identity absence, citation truth, or later rule compliance. A short or figure-poor body remains quality-pending until the read-only paper audit closes its scientific-coverage and reader-judgment review.'
