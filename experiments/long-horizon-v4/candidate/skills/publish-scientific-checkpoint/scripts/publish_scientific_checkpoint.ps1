[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RunRoot,

    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string[]]$Path,

    [Parameter(Mandatory = $true)]
    [ValidatePattern('^science:\s+\S')]
    [string]$Message
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$root = (Resolve-Path -LiteralPath $RunRoot -ErrorAction Stop).Path.TrimEnd('\', '/')
$gitRoot = (& git -C $root rev-parse --show-toplevel 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitRoot)) {
    throw "Run root is not a Git worktree: $root"
}
$resolvedGitRoot = (Resolve-Path -LiteralPath $gitRoot -ErrorAction Stop).Path.TrimEnd('\', '/')
if (-not $root.Equals($resolvedGitRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Run root must be the Git worktree root. RunRoot=$root GitRoot=$resolvedGitRoot"
}

$existingStaged = @(& git -C $root diff --cached --name-only -- 2>&1)
if ($LASTEXITCODE -ne 0) { throw 'Unable to inspect the existing Git index.' }
if ($existingStaged.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($existingStaged -join ''))) {
    throw "Refusing to publish over pre-existing staged changes: $($existingStaged -join ', ')"
}

$normalized = [System.Collections.Generic.List[string]]::new()
foreach ($candidate in $Path) {
    if ([string]::IsNullOrWhiteSpace($candidate) -or [IO.Path]::IsPathFullyQualified($candidate)) {
        throw "Every publication path must be a non-empty Run-relative path: $candidate"
    }
    $relative = $candidate.Replace('\', '/').TrimStart(@('.', '/'))
    if ($relative -match '(^|/)\.\.(/|$)' -or $relative -match '(^|/)(\.git|__pycache__|paper|outputs|support)(/|$)' -or
        $relative -match '(?i)(^|/)(KERNEL_MANIFEST|COMPLETION_AUDIT|[^/]*WORKBOOK[^/]*)(\.[^/]*)?$' -or
        $relative -match '(?i)\.(aux|log|tmp|pyc)$') {
        throw "Path is outside the scientific checkpoint boundary: $relative"
    }
    $full = Join-Path $root ($relative.Replace('/', [IO.Path]::DirectorySeparatorChar))
    $item = Get-Item -LiteralPath $full -ErrorAction Stop
    if (-not $item.PSIsContainer) {
        $resolved = $item.FullName
    } else {
        throw "Publication paths must name explicit files, not directories: $relative"
    }
    if (-not ($resolved.Equals($root, [System.StringComparison]::OrdinalIgnoreCase) -or
        $resolved.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase))) {
        throw "Publication path escapes the Run root: $relative"
    }
    if (-not $normalized.Contains($relative)) { $normalized.Add($relative) }
}

if ($normalized.Count -lt 2) {
    throw 'A scientific checkpoint must bind at least one owner/disposition surface and one decisive natural original.'
}

function Resolve-ScientificLeafRoute([string]$route, [string]$label) {
    $relative = $route.Trim().Replace('\', '/').TrimStart(@('.', '/'))
    if ([string]::IsNullOrWhiteSpace($relative) -or [IO.Path]::IsPathFullyQualified($relative) -or
        $relative -match '(^|/)\.\.(/|$)' -or
        $relative -match '(^|/)(\.git|__pycache__|paper|outputs|support)(/|$)' -or
        $relative -match '(?i)\.(aux|log|tmp|pyc)$') {
        throw "$label is not a safe scientific leaf path: $relative"
    }
    $full = Join-Path $root ($relative.Replace('/', [IO.Path]::DirectorySeparatorChar))
    $item = Get-Item -LiteralPath $full -ErrorAction Stop
    if ($item.PSIsContainer) { throw "$label must name a file, not a directory: $relative" }
    return $relative
}

function Assert-PublishedOrStable([string]$relative, [string]$label) {
    if ($relative -notin $normalized) {
        & git -C $root ls-files --error-unmatch -- $relative *> $null
        if ($LASTEXITCODE -ne 0) {
            throw "$label is worktree-only; include it explicitly in this checkpoint: $relative"
        }
        & git -C $root diff --quiet -- $relative
        if ($LASTEXITCODE -ne 0) {
            throw "$label has unpublished worktree drift; include it explicitly in this checkpoint: $relative"
        }
    }
}

function Assert-NoMachineAbsoluteDependency([string]$relative, [string]$label) {
    if ($relative -notmatch '(?i)\.(ps1|psm1|py|r|jl|m|json|ya?ml|toml|md|txt|csv|tsv)$') { return }
    $full = Join-Path $root ($relative.Replace('/', [IO.Path]::DirectorySeparatorChar))
    $text = Get-Content -LiteralPath $full -Raw -ErrorAction Stop
    if ($text -match '(?m)(?:^|[\s"''=(])(?:[A-Za-z]:\\|\\\\[^\\\s]+\\)') {
        throw "$label contains a machine-dependent absolute path: $relative"
    }
}

$sourceRoutes = [System.Collections.Generic.List[string]]::new()
$dispositionIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$releasedModelConstructionRoutes = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$openOwnerArtifactSeen = $false
$openDispositionCount = 0
foreach ($markdownRelative in @($normalized | Where-Object { $_ -match '(?i)\.md$' })) {
    $markdownFull = Join-Path $root ($markdownRelative.Replace('/', [IO.Path]::DirectorySeparatorChar))
    $markdownText = Get-Content -LiteralPath $markdownFull -Raw
    if ($markdownRelative -ieq 'DOSSIER.md' -and
        $markdownText -match '(?im)^-\s*首次外部接触与后续检索依赖：.*(?:adopted-source|lead-only).*\broutes?\s*=') {
        throw 'Director external dependencies must use one formal EXTERNAL-DEPENDENCY-DISPOSITION per source; compound routes text is not publishable.'
    }
    $dispositionMatches = [regex]::Matches(
        $markdownText,
        '(?m)^EXTERNAL-DEPENDENCY-DISPOSITION\s*\|\s*id=([^|\r\n]+?)\s*\|\s*outcome=([^|\r\n]+?)\s*\|\s*effect=([^|\r\n]+?)\s*\|\s*source-key=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*$'
    )
    if ($markdownRelative -match '(?i)(^|/)CANDIDATE_EXPOSITION\.md$' -and $dispositionMatches.Count -eq 0) {
        throw "Candidate Exposition in a scientific checkpoint must declare an EXTERNAL-DEPENDENCY-DISPOSITION: $markdownRelative"
    }
    if ($markdownRelative -match '(?i)(^|/)CANDIDATE_EXPOSITION\.md$' -and
        $markdownText -notmatch '(?m)^- 反事实科学收益或自包含依据：\S') {
        throw "Candidate Exposition in a scientific checkpoint must state a counterfactual source consequence or inspectable self-contained basis: $markdownRelative"
    }
    if ($markdownRelative -match '(?i)(^|/)CANDIDATE_EXPOSITION\.md$') {
        $releaseMatches = [regex]::Matches(
            $markdownText,
            '(?m)^CANDIDATE-RELEASE-STATUS\s*\|\s*state=(not-ready|ready-for-release|released)\s*\|\s*role=(component|model|undecided)\s*\|\s*scope=([^|\r\n]+?)\s*\|\s*release=([^|\r\n]+?)\s*$'
        )
        $modelMatches = [regex]::Matches(
            $markdownText,
            '(?m)^MODEL-CONSTRUCTION-AUTHORITY\s*\|\s*role=(component|model|undecided)\s*\|\s*route=([^|\r\n]+?)\s*$'
        )
        if ($releaseMatches.Count -ne 1 -or $modelMatches.Count -ne 1) {
            throw "Candidate Exposition must declare one release role and one model-construction authority: $markdownRelative"
        }
        $releaseState = $releaseMatches[0].Groups[1].Value.Trim().ToLowerInvariant()
        $releaseRole = $releaseMatches[0].Groups[2].Value.Trim().ToLowerInvariant()
        $constructionRole = $modelMatches[0].Groups[1].Value.Trim().ToLowerInvariant()
        $constructionRoute = $modelMatches[0].Groups[2].Value.Trim()
        if ($releaseRole -ne $constructionRole) {
            throw "Candidate release role and model-construction role disagree: $markdownRelative"
        }
        if ($releaseState -eq 'released' -and $releaseRole -eq 'undecided') {
            throw "A released Candidate cannot retain role=undecided: $markdownRelative"
        }
        if ($releaseRole -eq 'model') {
            if ($constructionRoute -notmatch '(?i)(^|/)MODEL_CONSTRUCTION\.md$') {
                throw "An answer-bearing Candidate must route its MODEL_CONSTRUCTION.md: $markdownRelative"
            }
            if ($markdownText -notmatch "(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|\s*id=[^|\r\n]+\s*\|\s*route=$([regex]::Escape($constructionRoute))\s*$") {
                throw "An answer-bearing Candidate must publish MODEL_CONSTRUCTION.md as a recoverable route: $markdownRelative"
            }
            if ($releaseState -eq 'released') { $null = $releasedModelConstructionRoutes.Add($constructionRoute.Replace('\', '/')) }
        }
        elseif ($constructionRoute -ne 'none') {
            throw "Only role=model may declare a MODEL_CONSTRUCTION.md authority route: $markdownRelative"
        }
    }
    if ($markdownRelative -match '(?i)^open/' -and
        $markdownRelative -notmatch '(?i)^open/(delegates|sources)/' -and
        $markdownText -notmatch '(?m)^SOURCE-CAPSULE\s*\|') {
        $openOwnerArtifactSeen = $true
        $openDispositionCount += $dispositionMatches.Count
    }
    foreach ($match in $dispositionMatches) {
        $dispositionId = $match.Groups[1].Value.Trim()
        $outcome = $match.Groups[2].Value.Trim().ToLowerInvariant()
        $effect = $match.Groups[3].Value.Trim().ToLowerInvariant()
        $sourceKey = $match.Groups[4].Value.Trim()
        $routeValue = $match.Groups[5].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($dispositionId) -or -not $dispositionIds.Add($dispositionId)) {
            throw "EXTERNAL-DEPENDENCY-DISPOSITION id must be non-empty and unique within the checkpoint: $dispositionId"
        }
        if ($outcome -notin @('adopted-source','lead-only','no-adopt','not-triggered-self-contained')) {
            throw "Unknown external-dependency outcome: $outcome"
        }
        if ($effect -notin @('construction','boundary','mixed','none')) {
            throw "Unknown external-dependency effect: $effect"
        }

        $usesSource = $outcome -in @('adopted-source','lead-only')
        if (-not $usesSource) {
            if ($effect -ne 'none' -or $sourceKey -ne 'none' -or $routeValue -ne 'none') {
                throw "$outcome must use effect=none, source-key=none and route=none."
            }
            continue
        }
        if ($effect -eq 'none') { throw "$outcome must declare a construction, boundary or mixed effect." }
        if ([string]::IsNullOrWhiteSpace($sourceKey) -or $sourceKey -eq 'none') {
            throw "$outcome requires a stable source-key."
        }

        $sourceRoute = Resolve-ScientificLeafRoute $routeValue 'Source capsule route'
        Assert-PublishedOrStable $sourceRoute 'Source capsule route'
        $capsuleFull = Join-Path $root ($sourceRoute.Replace('/', [IO.Path]::DirectorySeparatorChar))
        $capsuleText = Get-Content -LiteralPath $capsuleFull -Raw
        $capsuleMatches = [regex]::Matches(
            $capsuleText,
            '(?m)^SOURCE-CAPSULE\s*\|\s*source-key=([^|\r\n]+?)\s*\|\s*role=([^|\r\n]+?)\s*$'
        )
        if ($capsuleText -match '(?m)^EXTERNAL-DEPENDENCY-DISPOSITION\s*\|') {
            throw "Source capsule cannot own an EXTERNAL-DEPENDENCY-DISPOSITION; keep the authoritative disposition in the owner artifact: $sourceRoute"
        }
        $capsuleRole = if ($capsuleMatches.Count -eq 1) { $capsuleMatches[0].Groups[2].Value.Trim().ToLowerInvariant() } else { '' }
        $roleValid = if ($outcome -eq 'adopted-source') {
            $capsuleRole -in @('scientific-decisive','method/exposition')
        } else {
            $capsuleRole -eq 'lead-only'
        }
        if ($capsuleMatches.Count -ne 1 -or
            $capsuleMatches[0].Groups[1].Value.Trim() -ne $sourceKey -or -not $roleValid) {
            throw "Source capsule marker does not match disposition source-key/outcome: $sourceRoute"
        }
        if (-not $sourceRoutes.Contains($sourceRoute)) { $sourceRoutes.Add($sourceRoute) }
    }
}
if ($openOwnerArtifactSeen -and $openDispositionCount -eq 0) {
    throw 'An Open-owned scientific checkpoint must carry an EXTERNAL-DEPENDENCY-DISPOSITION in the published Open owner artifacts.'
}

$recoverableRoutes = [System.Collections.Generic.List[string]]::new()
$recoverableIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$recoverableMarkdownQueue = [System.Collections.Generic.Queue[string]]::new()
$recoverableMarkdownSeen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($markdownRelative in @($normalized | Where-Object { $_ -match '(?i)\.md$' })) {
    $recoverableMarkdownQueue.Enqueue($markdownRelative)
}
while ($recoverableMarkdownQueue.Count -gt 0) {
    $markdownRelative = $recoverableMarkdownQueue.Dequeue()
    if (-not $recoverableMarkdownSeen.Add($markdownRelative)) { continue }
    $markdownFull = Join-Path $root ($markdownRelative.Replace('/', [IO.Path]::DirectorySeparatorChar))
    $markdownText = Get-Content -LiteralPath $markdownFull -Raw
    $routeMatches = [regex]::Matches(
        $markdownText,
        '(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*$'
    )
    if ($markdownRelative -match '(?i)(^|/)MODEL_CONSTRUCTION\.md$') {
        foreach ($requiredHeading in @('## 模型作用与建成定义','## 现实对象、表示与关键假设','## 机制、推导与数学杠杆','## 求解、生成与选择过程','## 比较、验证与模型改变','## 结果、现实解释与跨问接口','## 技术资本与恢复路由')) {
            if ($markdownText -notmatch [regex]::Escape($requiredHeading)) {
                throw "Model Construction missing required technical section '$requiredHeading': $markdownRelative"
            }
        }
        if ($routeMatches.Count -eq 0) {
            throw "Model Construction must route at least one decisive technical original: $markdownRelative"
        }
        if ($releasedModelConstructionRoutes.Contains($markdownRelative)) {
            $officialResultMatches = [regex]::Matches(
                $markdownText,
                '(?m)^OFFICIAL-INSTANCE-RESULT\s*\|\s*output=([^|\r\n]+?)\s*\|\s*status=(produced|conditional-produced|exceptionally-undetermined)\s*\|\s*route=([^|\r\n]+?)\s*$'
            )
            if ($officialResultMatches.Count -eq 0) {
                throw "Released answer-bearing Model Construction has no OFFICIAL-INSTANCE-RESULT: $markdownRelative"
            }
            foreach ($officialMatch in $officialResultMatches) {
                $officialRoute = $officialMatch.Groups[3].Value.Trim().Replace('\', '/').TrimStart(@('.', '/'))
                if ($markdownText -notmatch "(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|\s*id=[^|\r\n]+\s*\|\s*route=$([regex]::Escape($officialRoute))\s*$") {
                    throw "OFFICIAL-INSTANCE-RESULT must also be a RECOVERABLE-SCIENCE-ROUTE: $officialRoute"
                }
            }
        }
    }
    if ($markdownRelative -match '(?i)(^|/)CANDIDATE_EXPOSITION\.md$' -and $routeMatches.Count -eq 0) {
        throw "Candidate Exposition in a scientific checkpoint must declare at least one RECOVERABLE-SCIENCE-ROUTE: $markdownRelative"
    }
    foreach ($match in $routeMatches) {
        $routeId = $match.Groups[1].Value.Trim()
        $route = $match.Groups[2].Value.Trim().Replace('\', '/').TrimStart(@('.', '/'))
        if ([string]::IsNullOrWhiteSpace($routeId) -or -not $recoverableIds.Add($routeId)) {
            throw "RECOVERABLE-SCIENCE-ROUTE id must be non-empty and unique within the checkpoint: $routeId"
        }
        $route = Resolve-ScientificLeafRoute $route 'RECOVERABLE-SCIENCE-ROUTE'
        Assert-PublishedOrStable $route 'Recoverable route'
        Assert-NoMachineAbsoluteDependency $route 'Recoverable scientific dependency'
        if (-not $recoverableRoutes.Contains($route)) { $recoverableRoutes.Add($route) }
        if ($route -match '(?i)\.md$') { $recoverableMarkdownQueue.Enqueue($route) }
    }
}

foreach ($relative in $normalized) {
    Assert-NoMachineAbsoluteDependency $relative 'Published scientific file'
}

foreach ($relative in $normalized) {
    & git -C $root add -- $relative
    if ($LASTEXITCODE -ne 0) { throw "Unable to stage explicit scientific path: $relative" }
}

$staged = @(& git -C $root diff --cached --name-only -- 2>&1)
if ($LASTEXITCODE -ne 0 -or $staged.Count -eq 0) { throw 'No scientific change was staged.' }
$unexpected = @($staged | Where-Object { $_ -notin $normalized })
if ($unexpected.Count -gt 0) { throw "Unexpected staged paths detected: $($unexpected -join ', ')" }

foreach ($route in $recoverableRoutes) {
    & git -C $root ls-files --error-unmatch -- $route *> $null
    if ($LASTEXITCODE -ne 0) { throw "Declared recoverable route is absent from the checkpoint index: $route" }
    & git -C $root diff --quiet -- $route
    if ($LASTEXITCODE -ne 0) { throw "Declared recoverable route still has unstaged drift: $route" }
}
foreach ($route in $sourceRoutes) {
    & git -C $root ls-files --error-unmatch -- $route *> $null
    if ($LASTEXITCODE -ne 0) { throw "Source capsule route is absent from the checkpoint index: $route" }
    & git -C $root diff --quiet -- $route
    if ($LASTEXITCODE -ne 0) { throw "Source capsule route still has unstaged drift: $route" }
}

& git -C $root diff --cached --check
if ($LASTEXITCODE -ne 0) { throw 'Staged scientific checkpoint failed git diff --check.' }

& git -C $root commit -m $Message
if ($LASTEXITCODE -ne 0) { throw 'Scientific checkpoint commit failed; staged paths remain visible for inspection.' }

$commit = (& git -C $root rev-parse HEAD 2>&1 | Out-String).Trim()
Write-Output "SCIENTIFIC_CHECKPOINT=$commit"
Write-Output "PATHS=$($normalized -join ';')"
Write-Output "RECOVERABLE_ROUTES=$($recoverableRoutes -join ';')"
Write-Output "SOURCE_ROUTES=$($sourceRoutes -join ';')"
Write-Output 'BOUNDARY=Publication and recovery only; scientific correctness and sufficiency remain content judgments.'
