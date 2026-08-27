param(
    [switch]$Template,
    [string]$ControlPath,
    [string]$ExpectedSourcebook,
    [string]$ExpectedSourcebookCommit,
    [string]$ExpectedPrewrite,
    [string]$ExpectedPrewriteCommit,
    [string]$ExpectedScientificCut,
    [string]$ExpectedScientificFreezeCommit,
    [ValidateSet('body-evaluation','competition-delivery')]
    [string]$ExpectedPaperOutputMode
)

$ErrorActionPreference = 'Stop'
$runRoot = Split-Path -Parent $PSScriptRoot

function Read-Text([string]$relativePath) {
    $path = Join-Path $runRoot $relativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Missing required Run file: $relativePath"
    }
    return Get-Content -LiteralPath $path -Raw
}

function Get-Field([string]$text, [string]$label, [string]$owner = 'RUN') {
    $match = [regex]::Match($text, "(?m)^- $([regex]::Escape($label))：([^\r\n]+)\r?$")
    if (-not $match.Success) { throw "Missing $owner field: $label" }
    $value = $match.Groups[1].Value.Trim()
    $quoted = [regex]::Match($value, '^`(?<body>.*)`[。.]?$')
    if ($quoted.Success) { return $quoted.Groups['body'].Value }
    return $value.Trim('`')
}

function Get-UniqueMarkerFields([string]$text, [string]$marker, [string]$owner) {
    $matches = [regex]::Matches($text, "(?m)^$([regex]::Escape($marker))\s*\|[^\r\n]+\r?$")
    if ($matches.Count -ne 1) { throw "$owner must contain exactly one $marker marker." }
    $fields = @{}
    $parts = @($matches[0].Value -split '\s*\|\s*')
    foreach ($part in $parts[1..($parts.Count - 1)]) {
        $pair = @($part -split '=', 2)
        if ($pair.Count -ne 2 -or [string]::IsNullOrWhiteSpace($pair[0]) -or $fields.ContainsKey($pair[0])) {
            throw "$owner has an invalid $marker field: $part"
        }
        $fields[$pair[0].Trim()] = $pair[1].Trim()
    }
    return $fields
}

function Resolve-RunRelativeFile([string]$relativePath, [string]$label) {
    if ([string]::IsNullOrWhiteSpace($relativePath) -or [IO.Path]::IsPathFullyQualified($relativePath)) {
        throw "$label must be a Run-relative file path."
    }
    $full = [IO.Path]::GetFullPath((Join-Path $runRoot $relativePath))
    $relative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($runRoot), $full)
    if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw "$label escapes the Run root: $relativePath"
    }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { throw "$label does not exist: $relativePath" }
    return $full
}

function Resolve-GitCommit([string]$Commit, [string]$Label) {
    if ($Commit -notmatch '^[0-9a-fA-F]{40}$') { throw "$Label must be a full 40-hex Git commit." }
    $resolved = (& git -C $runRoot rev-parse "$Commit`^{commit}" 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $resolved -notmatch '^[0-9a-f]{40}$') { throw "$Label is not a readable Git commit: $Commit" }
    return $resolved
}

function Get-GitBlob([string]$Commit, [string]$Path, [string]$Label) {
    $gitRootForBlob = (& git -C $runRoot rev-parse --show-toplevel 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $gitRootForBlob) { throw 'Run root is not inside a Git worktree.' }
    $gitRelative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($gitRootForBlob), [IO.Path]::GetFullPath($Path)).Replace('\','/')
    if ($gitRelative -eq '..' -or $gitRelative.StartsWith('../')) { throw "$Label is outside the Git worktree." }
    $blob = (& git -C $gitRootForBlob rev-parse "$Commit`:$gitRelative" 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $blob -notmatch '^[0-9a-f]{40}$') { throw "$Label is absent from commit $Commit`: $gitRelative" }
    return $blob
}

function Get-GitText([string]$Commit, [string]$Path, [string]$Label) {
    $gitRootForText = (& git -C $runRoot rev-parse --show-toplevel 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $gitRootForText) { throw 'Run root is not inside a Git worktree.' }
    $gitRelative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($gitRootForText), [IO.Path]::GetFullPath($Path)).Replace('\','/')
    if ($gitRelative -eq '..' -or $gitRelative.StartsWith('../')) { throw "$Label is outside the Git worktree." }
    $lines = @(& git -C $gitRootForText show "$Commit`:$gitRelative" 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "$Label is absent from commit $Commit`: $gitRelative" }
    return $lines -join "`n"
}

function Assert-GateConsumedRoutes([string]$Text, [string]$Owner) {
    $prefixCount = [regex]::Matches($Text, '(?m)^GATE-CONSUMED-ROUTE\b[^\r\n]*$').Count
    $matches = [regex]::Matches($Text, '(?m)^GATE-CONSUMED-ROUTE\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*\|\s*basis=([0-9a-fA-F]{40})\s*$')
    if ($prefixCount -ne $matches.Count) { throw "$Owner contains a malformed GATE-CONSUMED-ROUTE marker." }
    $ids = @{}
    foreach ($match in $matches) {
        $id = $match.Groups[1].Value.Trim()
        $route = $match.Groups[2].Value.Trim().Replace('\','/')
        $basis = Resolve-GitCommit $match.Groups[3].Value.Trim() "$Owner gate-consumed basis"
        if ([string]::IsNullOrWhiteSpace($id) -or $ids.ContainsKey($id) -or [IO.Path]::IsPathFullyQualified($route) -or $route -eq '..' -or $route.StartsWith('../')) {
            throw "$Owner contains an invalid or duplicate gate-consumed identity/path: $id"
        }
        $ids[$id] = $true
        $full = [IO.Path]::GetFullPath((Join-Path $runRoot $route))
        $relative = [IO.Path]::GetRelativePath([IO.Path]::GetFullPath($runRoot), $full)
        if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
            throw "$Owner gate-consumed route escapes the Run root: $route"
        }
        [void](Get-GitBlob $basis $full "$Owner gate-consumed route $id")
    }
}

function Get-AdoptedAuthorRoutes([string]$Text, [string]$Owner, [switch]$AllowNone) {
    $prefixCount = [regex]::Matches($Text, '(?m)^ADOPTED-AUTHOR-ROUTE\b[^\r\n]*$').Count
    $matches = [regex]::Matches($Text, '(?m)^ADOPTED-AUTHOR-ROUTE\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*\|\s*blob=([0-9a-fA-F]{40})\s*$')
    if ($prefixCount -ne $matches.Count) { throw "$Owner contains a malformed ADOPTED-AUTHOR-ROUTE marker." }
    if (-not $AllowNone -and $matches.Count -eq 0) { throw "$Owner must declare at least one author-bearing adopted route." }
    $routes = @{}
    foreach ($match in $matches) {
        $id = $match.Groups[1].Value.Trim()
        $route = $match.Groups[2].Value.Trim().Replace('\','/')
        $blob = $match.Groups[3].Value.ToLowerInvariant()
        if ([string]::IsNullOrWhiteSpace($id) -or [IO.Path]::IsPathFullyQualified($route) -or $route -eq '..' -or $route.StartsWith('../') -or $routes.ContainsKey($id)) {
            throw "$Owner contains an invalid or duplicate adopted-route identity: $id"
        }
        $routes[$id] = [ordered]@{ route = $route; blob = $blob }
    }
    return $routes
}

function Test-AdoptedAuthorRoutePair([string]$SolutionText, [string]$SourcebookText) {
    try {
        $solutionRoutes = Get-AdoptedAuthorRoutes $SolutionText 'fixture Solution Exposition'
        $sourcebookRoutes = Get-AdoptedAuthorRoutes $SourcebookText 'fixture Sourcebook'
        if ($solutionRoutes.Count -ne $sourcebookRoutes.Count) { return $false }
        foreach ($id in $solutionRoutes.Keys) {
            if (-not $sourcebookRoutes.ContainsKey($id) -or
                $solutionRoutes[$id].route -ne $sourcebookRoutes[$id].route -or
                $solutionRoutes[$id].blob -ne $sourcebookRoutes[$id].blob) { return $false }
        }
        return $true
    }
    catch { return $false }
}

$required = @(
    'AGENTS.md','STARTUP.md','LIFECYCLE_EVENTS.md','RESEARCH_DIRECTOR.md',
    'SCIENTIFIC_CONTRIBUTION_CONTRACT.md','SCIENTIFIC_EVENT_OWNERSHIP.md',
    'OPEN_RESEARCH_LEAD.md','RESEARCH_SUPERVISOR.md','STEWARD.md','PAPER_PHASE.md',
    'RUN.md','DOSSIER.md','open\CURRENT.md','supervision\CURRENT.md','TRACE.md','OBSERVER.md',
    'contributions\_TEMPLATE\CANDIDATE_EXPOSITION.md','contributions\_TEMPLATE\MODEL_CONSTRUCTION.md','work\director\_TEMPLATE\SOLUTION_EXPOSITION.md',
    'paper\PREWRITE.md','paper\prewrite\_TEMPLATE\PREWRITE.md','paper\sourcebook\_TEMPLATE\PAPER_SOURCEBOOK.md','paper\CURRENT.md','paper\figures\CURRENT.md',
    'paper\editorial\_TEMPLATE\MANUSCRIPT_BLUEPRINT.md','paper\chapter-drafts\_TEMPLATE\CONTENTS.md','paper\chapter-drafts\_TEMPLATE\CHAPTER_DRAFT.md','paper\contributions\_TEMPLATE\REQUEST.md','paper\contributions\_TEMPLATE\RESULT.md',
    'paper\experiments\_TEMPLATE\BOUNDARY.md',
    'paper\figures\_TEMPLATE\FIGURE.md','paper\sections\_TEMPLATE\SECTION.tex','paper\main.tex','paper\abstract.tex',
    'paper\body.tex','paper\disclosure.tex','paper\references.bib','paper\PAPER_SYSTEM_PATHS.txt',
    'support\ai-usage.tex','support\FILELIST.md',
    'tools\read_frozen_artifact.ps1','tools\check_paper_structure.ps1','tools\check_paper_ready_specimen.ps1','tools\test_paper_ready_specimen.ps1','tools\install_paper_system.ps1','tools\test_publish_scientific_checkpoint.ps1',
    'tools\resolve_scheduled_cutoff.ps1','tools\test_resolve_scheduled_cutoff.ps1',
    'competition\cumcm-2026\submission-profile.json','competition\cumcm-2026\GENRE_PROFILE.md',
    'skills\understand-and-synthesize-modeling-direction\SKILL.md',
    'skills\run-science-campaign\SKILL.md','skills\invent-modeling-representation\SKILL.md',
    'skills\publish-scientific-checkpoint\SKILL.md','skills\publish-scientific-checkpoint\scripts\publish_scientific_checkpoint.ps1',
    'skills\compose-contest-abstract\SKILL.md','skills\compose-contest-abstract\references\abstract-construction.md'
)
foreach ($name in $required) { [void](Read-Text $name) }

$agentsText = Read-Text 'AGENTS.md'
$startupText = Read-Text 'STARTUP.md'
$lifecycleText = Read-Text 'LIFECYCLE_EVENTS.md'
$directorText = Read-Text 'RESEARCH_DIRECTOR.md'
$openRoleText = Read-Text 'OPEN_RESEARCH_LEAD.md'
$supervisorRoleText = Read-Text 'RESEARCH_SUPERVISOR.md'
$runText = Read-Text 'RUN.md'
$dossierText = Read-Text 'DOSSIER.md'
$openText = Read-Text 'open\CURRENT.md'
$supervisorText = Read-Text 'supervision\CURRENT.md'
$stewardText = Read-Text 'STEWARD.md'
$cutoffResolverText = Read-Text 'tools\resolve_scheduled_cutoff.ps1'
$campaignSkillText = Read-Text 'skills\run-science-campaign\SKILL.md'
$publishCheckpointSkillText = Read-Text 'skills\publish-scientific-checkpoint\SKILL.md'
$contributionContractText = Read-Text 'SCIENTIFIC_CONTRIBUTION_CONTRACT.md'
$eventOwnershipText = Read-Text 'SCIENTIFIC_EVENT_OWNERSHIP.md'
$paperPhaseText = Read-Text 'PAPER_PHASE.md'
$candidateExpositionTemplate = Read-Text 'contributions\_TEMPLATE\CANDIDATE_EXPOSITION.md'
$modelConstructionTemplate = Read-Text 'contributions\_TEMPLATE\MODEL_CONSTRUCTION.md'
$contributionRequestTemplate = Read-Text 'contributions\_TEMPLATE\REQUEST.md'
$contributionResultTemplate = Read-Text 'contributions\_TEMPLATE\RESULT.md'
$solutionExpositionTemplate = Read-Text 'work\director\_TEMPLATE\SOLUTION_EXPOSITION.md'
$sourcebookTemplate = Read-Text 'paper\sourcebook\_TEMPLATE\PAPER_SOURCEBOOK.md'
$manuscriptBlueprintTemplate = Read-Text 'paper\editorial\_TEMPLATE\MANUSCRIPT_BLUEPRINT.md'
$paperExperimentBoundaryTemplate = Read-Text 'paper\experiments\_TEMPLATE\BOUNDARY.md'
$paperContributionRequestTemplate = Read-Text 'paper\contributions\_TEMPLATE\REQUEST.md'
$judgeProfileText = Read-Text '.codex\agents\judge-reader.toml'
$scienceAuditorProfileText = Read-Text '.codex\agents\scientific-fidelity-auditor.toml'

foreach ($requiredRoute in @('SCIENTIFIC_CONTRIBUTION_CONTRACT.md','SCIENTIFIC_EVENT_OWNERSHIP.md')) {
    if ($agentsText -notmatch [regex]::Escape($requiredRoute)) { throw "AGENTS.md lacks science coordination route: $requiredRoute" }
    if ($directorText -notmatch [regex]::Escape($requiredRoute)) { throw "RESEARCH_DIRECTOR.md lacks science coordination route: $requiredRoute" }
}
foreach ($requiredHeading in @('## 一条所有权边','## 父级派发责任','## 贡献者的耐久原件','## 短返回','## 父级吸收与资本晋升')) {
    if ($contributionContractText -notmatch [regex]::Escape($requiredHeading)) { throw "Scientific contribution contract missing heading: $requiredHeading" }
}
foreach ($requiredHeading in @('## 共同发布规则','## 触发所有权表','## 长时恢复与兜底')) {
    if ($eventOwnershipText -notmatch [regex]::Escape($requiredHeading)) { throw "Scientific event ownership missing heading: $requiredHeading" }
}

foreach ($requiredHeading in @('## 当前建模主张（modeling thesis，恢复先读）','## 当前科学作用与建设权威','## 当前构造与答案接口','## 当前决定性变化与外部依赖','## 当前建设问题与下一判别（恢复先读）')) {
    if ($candidateExpositionTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "Candidate exposition template missing heading: $requiredHeading"
    }
}
foreach ($requiredHeading in @('## 模型作用与建成定义','## 现实对象、表示与关键假设','## 机制、推导与数学杠杆','## 求解、生成与选择过程','## 比较、验证与模型改变','## 结果、现实解释与跨问接口','## 技术资本与恢复路由')) {
    if ($modelConstructionTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "Model Construction template missing heading: $requiredHeading"
    }
}
foreach ($requiredHeading in @('## 整题方案的科学基础','## 整体现实—数学结构','## 原题—模型拓扑与跨问接口','## 可执行整题答案','## 有效边界与重开依据')) {
    if ($solutionExpositionTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "Solution exposition template missing heading: $requiredHeading"
    }
}
foreach ($requiredHeading in @('## 全题建设主线','## 逐问建设材料','## 图表与页面原生材料','## 来源与引用谱系','## 复建入口与材料闭包','## 采用对象的作者路由')) {
    if ($sourcebookTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "PAPER_SOURCEBOOK template missing heading: $requiredHeading"
    }
}
if ($solutionExpositionTemplate -notmatch 'ADOPTED-AUTHOR-ROUTE' -or $sourcebookTemplate -notmatch 'ADOPTED-AUTHOR-ROUTE') {
    throw 'Solution Exposition and PAPER_SOURCEBOOK templates must expose the adopted author-route interface.'
}
if ($candidateExpositionTemplate -notmatch 'CANDIDATE-RELEASE-STATUS' -or
    $candidateExpositionTemplate -notmatch 'MODEL-CONSTRUCTION-AUTHORITY' -or
    $modelConstructionTemplate -notmatch 'OFFICIAL-INSTANCE-RESULT' -or
    $solutionExpositionTemplate -notmatch 'ANSWER-BEARING-AUTHORITY' -or
    $dossierText -notmatch 'ANSWER-OBLIGATION') {
    throw 'Candidate and Solution Exposition templates must expose scoped answer-bearing authority.'
}
if ($solutionExpositionTemplate -notmatch 'kind=model-release' -or
    $solutionExpositionTemplate -match 'whole-solution-synthesis|scoped-release') {
    throw 'Solution Exposition must route every answer-bearing path through a Model Release as a necessary scientific carrier; legacy synthesis/scoped authority is forbidden.'
}
if ($agentsText -notmatch '答案生成闭包' -or
    $candidateExpositionTemplate -notmatch '答案生成闭包' -or
    $modelConstructionTemplate -notmatch '合理替代' -or
    $solutionExpositionTemplate -notmatch '实际生成器' -or
    $dossierText -notmatch 'science-authority=(not-cleared|cleared)' -or
    $directorText -notmatch 'sufficiency proposal' -or
    $directorText -notmatch 'RUN明确' -or
    $supervisorRoleText -notmatch '实际生成器' -or
    $supervisorRoleText -notmatch '答案改变型选择' -or
    $paperPhaseText -notmatch 'RUN明确授权' -or
    $paperPhaseText -notmatch '不能作为science gate') {
    throw 'Runtime surfaces must preserve answer-generation closure, independent sufficiency adjudication, and separately authorized paper preflight.'
}
if ($directorText -notmatch '同一identity/route' -or
    $supervisorRoleText -notmatch '原位更新该文件' -or
    $eventOwnershipText -notmatch '不建立后继Gate' -or
    $dossierText -notmatch '(?m)^- 当前 science authority：`science-authority=not-cleared`') {
    throw 'Runtime surfaces must preserve one stable ordinary science-gate identity/artifact and one dedicated science-authority projection.'
}
if ($sourcebookTemplate -notmatch 'HANDOFF-CAPITAL-ROUTE' -or
    $supervisorRoleText -notmatch 'GATE-CONSUMED-ROUTE' -or
    $paperPhaseText -notmatch '文件型答案对象') {
    throw 'Paper-ready handoff must bind three owner capital surfaces, basis-local gate evidence and official file answer objects.'
}
if ($candidateExpositionTemplate -notmatch 'RECOVERABLE-SCIENCE-ROUTE' -or
    $publishCheckpointSkillText -notmatch 'RECOVERABLE-SCIENCE-ROUTE') {
    throw 'Candidate Exposition and scientific checkpoint publication must share the recoverable-route interface.'
}
if ($contributionRequestTemplate -notmatch 'Run-relative route' -or
    $modelConstructionTemplate -notmatch '只有上述正式行构成跨 checkout 的恢复权威' -or
    $modelConstructionTemplate -notmatch '可移植的运行要求与重跑命令' -or
    $publishCheckpointSkillText -notmatch 'workstation-absolute') {
    throw 'Scientific publication surfaces must keep portable Run-relative recovery authority distinct from runtime absolute paths and prose-only diagnostics.'
}
foreach ($requiredHeading in @('## 已发布权威部分','## 当前 owner-held 建设边界','## 成熟 Candidate Release 状态')) {
    if ($candidateExpositionTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "Candidate Exposition does not separate published authority from its current owner-held frontier: $requiredHeading"
    }
}
if ($candidateExpositionTemplate -notmatch 'EXTERNAL-DEPENDENCY-DISPOSITION' -or
    $candidateExpositionTemplate -notmatch 'effect=<construction\|boundary\|mixed\|none>' -or
    $publishCheckpointSkillText -notmatch 'SOURCE-CAPSULE') {
    throw 'Candidate Exposition and scientific checkpoint publication must share the retrieval-disposition/source-capsule interface.'
}
if ($sourcebookTemplate -notmatch 'REPRODUCE-FROM-OFFICIAL-INPUTS' -or
    $paperPhaseText -notmatch 'check_paper_ready_specimen\.ps1') {
    throw 'PAPER_SOURCEBOOK and handoff must share the isolated official-input reproduction interface.'
}
foreach ($sourcebookIdentityField in @('frozen Solution Exposition path','frozen Solution Exposition blob')) {
    if ($sourcebookTemplate -notmatch [regex]::Escape($sourcebookIdentityField)) { throw "PAPER_SOURCEBOOK template lacks identity field: $sourcebookIdentityField" }
}
foreach ($requiredHeading in @('## 整题关系与论证起点','## 章节建设单元','## 载体与取舍','## Visual 与普通表图协同','## 逐章建设与实现边界','## 全篇合成准备')) {
    if ($manuscriptBlueprintTemplate -notmatch [regex]::Escape($requiredHeading)) {
        throw "MANUSCRIPT_BLUEPRINT template missing heading: $requiredHeading"
    }
}
$paperCurrentText = Read-Text 'paper\CURRENT.md'
foreach ($paperRecoveryBoundary in @('当前宏阶段','进入本阶段的自然制品路径与Git提交','paper/sections/*.tex','paper/body.tex')) {
    if ($paperCurrentText -notmatch [regex]::Escape($paperRecoveryBoundary)) { throw "Paper CURRENT lacks durable production recovery boundary: $paperRecoveryBoundary" }
}
& (Join-Path $runRoot 'tools\check_paper_structure.ps1') -Template
foreach ($retiredEditorialPath in @('paper\editorial\_TEMPLATE\EDITORIAL_BRIEF.md','paper\editorial\_TEMPLATE\ARGUMENT_MAP.md')) {
    if (Test-Path -LiteralPath (Join-Path $runRoot $retiredEditorialPath)) { throw "Retired editorial template remains active: $retiredEditorialPath" }
}
foreach ($field in @('specimen commit','paper-system source commit','paper-system install commit','禁止读取W01/W02/W03','禁止读取同题范文')) {
    if ($paperExperimentBoundaryTemplate -notmatch [regex]::Escape($field)) { throw "Paper experiment boundary template lacks: $field" }
}
foreach ($requiredPaperBoundary in @('paper-material-preflight','preflight-basis-commit','PAPER_SOURCEBOOK','MANUSCRIPT_BLUEPRINT','paper/chapter-drafts','abstract-construction','Judge Reader','Scientific Fidelity Auditor')) {
    if ($paperPhaseText -notmatch [regex]::Escape($requiredPaperBoundary)) { throw "PAPER_PHASE missing redesigned boundary: $requiredPaperBoundary" }
}
if ($paperPhaseText -match 'Paper Integrator.*(?:science-start|科学T0).*参与' -or $paperPhaseText -match 'Paper Integrator.*创建.*science Campaign') {
    throw 'Paper Integrator must not enter the scientific T0/Campaign lifecycle.'
}
if ($paperPhaseText -notmatch 'W04.*禁止读取W03' -or $paperPhaseText -notmatch '(?:禁止|不得)[^\r\n]*同题范文') { throw 'W04/author input isolation is not explicit.' }
foreach ($blindProfile in @($judgeProfileText)) {
    foreach ($forbiddenInput in @('Sourcebook','PREWRITE','Blueprint','同题范文')) {
        if ($blindProfile -notmatch "禁止|不得" -or $blindProfile -notmatch [regex]::Escape($forbiddenInput)) { throw "A reader-side blind profile does not forbid $forbiddenInput." }
    }
}
foreach ($abstractBoundary in @('abstract-construction','ABSTRACT_WORKSHEET.md','当前/旧摘要','Sourcebook','PREWRITE','同题范文')) {
    if ($paperContributionRequestTemplate -notmatch [regex]::Escape($abstractBoundary)) { throw "Paper contribution template lacks abstract boundary: $abstractBoundary" }
}
if ($scienceAuditorProfileText -notmatch '不得读取Genre Auditor或Judge报告' -or $scienceAuditorProfileText -notmatch '不得用科学忠实性.*评委侧缺陷') { throw 'Scientific Fidelity Auditor input/authority isolation is incomplete.' }

function Test-AttemptQualifiedBlockedPolicy([string]$text) {
    return $text -match 'three consecutive Goal turns' -and
        $text -match 'new safe actual attempt' -and
        $text -match 'new independent external failure observation' -and
        $text -match 'Automatic continuation.*count as zero' -and
        $text -match 'Campaign-contract/event-production gap' -and
        $text -notmatch '(?i)the same failure after three consecutive Goal turns is sufficient for blocked, even without a new actual attempt or observation'
}

function ConvertTo-ExplicitOffsetTime([string]$raw, [string]$label) {
    $value = [DateTimeOffset]::MinValue
    if (-not [DateTimeOffset]::TryParseExact($raw,'yyyy-MM-ddTHH:mm:sszzz',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$value)) {
        throw "Invalid explicit-offset time for $label`: $raw"
    }
    return $value
}

function Assert-StartReleaseTimeProjection(
    [string[]]$runRaw,
    [string[]]$controlRaw,
    [bool]$preStart
) {
    if ($runRaw.Count -ne 4 -or $controlRaw.Count -ne 3) {
        throw 'Start-release projection requires four RUN times and three CONTROL times.'
    }
    if ($preStart) {
        if (@($runRaw + $controlRaw | Where-Object { $_ -ne 'not-started' }).Count -ne 0) {
            throw 'Pre-science RUN and CONTROL must keep every start-release time not-started.'
        }
        return
    }

    $runTimes = @()
    for ($i=0; $i -lt $runRaw.Count; $i++) {
        $runTimes += ConvertTo-ExplicitOffsetTime $runRaw[$i] "RUN start-release[$i]"
    }
    $controlTimes = @()
    for ($i=0; $i -lt $controlRaw.Count; $i++) {
        $controlTimes += ConvertTo-ExplicitOffsetTime $controlRaw[$i] "CONTROL start-release[$i]"
    }

    $t0 = $runTimes[0]
    $expectedRun = @($t0,$t0.AddHours(48),$t0.AddHours(70),$t0.AddHours(72))
    $expectedControl = @($t0,$t0.AddHours(3),$t0.AddHours(8))
    for ($i=0; $i -lt $expectedRun.Count; $i++) {
        if ($runTimes[$i] -ne $expectedRun[$i] -or $runTimes[$i].Offset -ne $t0.Offset) {
            throw "RUN start-release time[$i] is not the exact T0/+48h/+70h/+72h projection with one explicit offset."
        }
    }
    for ($i=0; $i -lt $expectedControl.Count; $i++) {
        if ($controlTimes[$i] -ne $expectedControl[$i] -or $controlTimes[$i].Offset -ne $t0.Offset) {
            throw "CONTROL start-release time[$i] is not the exact shared T0/+3h/+8h projection with one explicit offset."
        }
    }
}

function Test-StartReleaseFixtureRejected([string[]]$runRaw, [string[]]$controlRaw) {
    try {
        Assert-StartReleaseTimeProjection $runRaw $controlRaw $false
        return $false
    }
    catch {
        return $true
    }
}

function Test-ObjectScopedCheckpointPolicy([string]$text) {
    return $text -match 'named-object checkpoint' -and
        $text -match 'object/candidate/audit input' -and
        $text -match 'scope correction' -and
        $text -match '全局.*idle' -and
        $text -notmatch '(?i)a peer checkpoint may require open and supervisor to stop all frontier work and idle globally until reply'
}

function Test-GateEvidenceAdmissibilityPolicy(
    [string]$director,
    [string]$open,
    [string]$supervisor,
    [string]$campaign,
    [string]$paper
) {
    $combined = @($director,$open,$supervisor,$campaign,$paper) -join "`n"
    return $director -match '不得把receiver.*science-inert.*no-delta' -and
        $open -match '内容级 scope correction' -and
        $open -match '当前确无可辩护动作.*不得为证明独立' -and
        $supervisor -match '运行时长、owner静默或论文准备关闭' -and
        $supervisor -match '无科学\s+delta\s+时立即退出，不发送 `no issue`' -and
        $campaign -match 'ordinary science gate must not use peer-induced global quiescence' -and
        $campaign -match 'Do not manufacture activity' -and
        $paper -match 'ordinary gate还必须审no-delta/readiness的因果来源' -and
        $paper -match '必须`returned`' -and
        $combined -notmatch '(?i)an ordinary peer global hold may make open science-inert, and hold-maintained may be used as no-delta evidence to clear the science gate'
}

function Test-TerminalFirstPolicy([string]$text) {
    $terminal = $text.IndexOf('## terminal-first 入口优先级',[StringComparison]::Ordinal)
    $payload = $text.IndexOf('## 合法原生科学消息',[StringComparison]::Ordinal)
    return $terminal -ge 0 -and $payload -gt $terminal -and
        $text -match 'terminal-campaign-fault' -and
        $text -match 'update_goal\(status=blocked\)' -and
        $text -match '停止普通科学' -and
        $text -notmatch '(?i)if terminal-campaign-fault already exists, first read the incoming payload and then check current'
}

function Test-CanonicalResumePolicy([string]$text) {
    return $text -match 'scientific-root' -and
        $text -match 'projectless.*host-root' -and
        $text -match 'RESEARCH_DIRECTOR\.md.*DOSSIER\.md' -and
        $text -match 'OPEN_RESEARCH_LEAD\.md.*open/CURRENT\.md' -and
        $text -match 'Supervisor不得收到campaign-resume' -and
        $text -match 'skills/run-science-campaign/SKILL\.md'
}

function Test-InitializerCanonicalRootPolicy([string]$text) {
    return $text -match 'SCIENTIFIC_ROOT=\$destinationFull' -and
        $text -match 'STEWARD=\$destinationFull\\STEWARD\.md' -and
        $text -match 'derive every resume role/CURRENT/Skill route only from SCIENTIFIC_ROOT' -and
        $text -match 'never from a projectless host root' -and
        $text -notmatch '(?im)\bHOST_ROOT\s*=' -and
        $text -notmatch '(?i)Join-Path\s+\$\w*host\w*\s+[^\r\n]*(?:RESEARCH_|CURRENT|run-science-campaign)'
}

function Test-InitializerStartReleasePolicy([string]$text) {
    return $text -match 'single DateTimeOffset T0' -and
        $text -match 'RUN T0/\+48h/\+70h/\+72h' -and
        $text -match 'CONTROL T0/\+3h/\+8h' -and
        $text -match 'check_run\.ps1 -ControlPath <absolute external CONTROL path>' -and
        $text -match 'only PASS may release the first science-start' -and
        $text -match 'startup-handoff-pending/no-op until matching STARTUP-ABSORB' -and
        $text -match 'record each product result in CONTROL' -and
        $text -match 'owner-first post-T0 external-stop before global closed' -and
        $text -match 'bootstrap-abort, never inferred by heartbeat'
}

function Test-StartupAuthorityHandoffPolicy(
    [string]$startup,
    [string]$steward,
    [string]$lifecycle,
    [string]$initializer
) {
    $combined = "$startup`n$steward`n$lifecycle`n$initializer"
    return $startup -match 'STARTUP-ABSORB' -and
        $startup -match 'heartbeat.*no-op' -and
        $startup -match '所有已授权owner.*external-stop.*Goal终态.*关闭heartbeat' -and
        $steward -match 'startup-handoff-pending' -and
        $steward -match '不得读取owner暂态推断故障' -and
        $steward -match 'external-stop-in-progress.*全部已授权owner.*删除heartbeat.*stopped/closed' -and
        $lifecycle -match 'startup-handoff-pending' -and
        $lifecycle -match '禁止从RUN running.*推断故障' -and
        $lifecycle -match '任一start/T0后.*post-T0 external-stop' -and
        $initializer -match 'do not infer bootstrap failure' -and
        $initializer -match 'STARTUP-ABSORB' -and
        $combined -notmatch '(?is)before\s+(?:matching\s+)?STARTUP-ABSORB.{0,240}(?:infer|推断).{0,80}(?:bootstrap failure|bootstrap-abort)' -and
        $combined -notmatch '(?is)(?:任一start/T0后|after any start).{0,240}(?:先|first).{0,100}(?:关闭heartbeat|global closed).{0,160}(?:owner|回执|ack)'
}

if ($agentsText -notmatch '(?m)^- Director：.*`RESEARCH_DIRECTOR\.md`.*`RUN\.md`.*`DOSSIER\.md`') {
    throw 'AGENTS.md must route Director recovery through RESEARCH_DIRECTOR.md, RUN.md, and DOSSIER.md.'
}
if ($agentsText -notmatch [regex]::Escape('LIFECYCLE_EVENTS.md')) { throw 'AGENTS.md must route lifecycle events.' }
if ($agentsText -notmatch [regex]::Escape('skills/run-science-campaign/SKILL.md')) { throw 'AGENTS.md must route top-level science Campaign Goal events.' }
if ($agentsText -notmatch [regex]::Escape('skills/invent-modeling-representation/SKILL.md') -or
    (Read-Text 'OPEN_RESEARCH_LEAD.md') -notmatch [regex]::Escape('skills/invent-modeling-representation/SKILL.md')) {
    throw 'Candidate must route the modeling-representation invention Skill from shared and Open recovery entries.'
}

function Get-SemicolonFields([string]$value, [string]$prefix, [string]$owner) {
    $parts = @($value -split '\s*;\s*')
    if ($parts.Count -lt 2 -or $parts[0] -ne $prefix) { throw "$owner has invalid prefix: $prefix" }
    $fields = @{}
    foreach ($part in $parts[1..($parts.Count - 1)]) {
        $pair = @($part -split '=', 2)
        if ($pair.Count -ne 2 -or [string]::IsNullOrWhiteSpace($pair[0]) -or $fields.ContainsKey($pair[0])) {
            throw "$owner has an invalid or duplicate field: $part"
        }
        $fields[$pair[0].Trim()] = $pair[1].Trim()
    }
    return $fields
}

function Get-ScienceAuthority([string]$text, [string]$owner = 'DOSSIER.md') {
    $value = Get-Field $text '当前 science authority' $owner
    $match = [regex]::Match($value, '^science-authority=(not-cleared|cleared)$')
    if (-not $match.Success) { throw "$owner has an invalid current science-authority projection: $value" }
    $allLiterals = [regex]::Matches($text, 'science-authority=(not-cleared|cleared)')
    if ($allLiterals.Count -ne 1) { throw "$owner must project exactly one current science-authority state in its dedicated field." }
    return $match.Groups[1].Value
}

function Assert-ScienceGateProjection([array]$records, [string]$dossier, [string]$authority) {
    if ($records.Count -gt 1) {
        throw 'A Run may project only one current SCIENTIFIC-FREEZE-GATE artifact; returned reviews must update the same identity and route in place.'
    }
    if ($records.Count -eq 0) {
        if ($authority -eq 'cleared') { throw 'science-authority=cleared requires one current SCIENTIFIC-FREEZE-GATE artifact.' }
        return
    }
    $record = $records[0]
    foreach ($name in @('id','state')) {
        if (-not $record.Fields.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($record.Fields[$name])) {
            throw "$($record.Route) lacks SCIENTIFIC-FREEZE-GATE field: $name"
        }
    }
    if ($record.Fields.state -notin @('returned','cleared')) { throw "$($record.Route) has an invalid SCIENTIFIC-FREEZE-GATE state." }
    if (-not $dossier.Contains($record.Route)) { throw 'DOSSIER.md must reference the one current SCIENTIFIC-FREEZE-GATE artifact route.' }
    if ($authority -eq 'cleared' -and $record.Fields.state -ne 'cleared') { throw 'science-authority=cleared disagrees with the current SCIENTIFIC-FREEZE-GATE state.' }
    if ($authority -eq 'not-cleared' -and $record.Fields.state -eq 'cleared') { throw 'A cleared current SCIENTIFIC-FREEZE-GATE requires the dedicated science-authority projection to migrate to cleared.' }
}

function Test-ScienceGateProjectionRejected([array]$records, [string]$dossier, [string]$authority) {
    try {
        Assert-ScienceGateProjection $records $dossier $authority
        return $false
    }
    catch { return $true }
}
function Get-StableTerminalEventIdentity([string]$value) {
    $parts = @($value -split '\s*;\s*')
    $identity = $parts[0].Trim()
    if ([string]::IsNullOrWhiteSpace($identity) -or $identity -match '=') {
        throw 'Stable terminal event lacks a valid leading identity.'
    }
    if ($parts.Count -gt 1) {
        $seen = @{}
        foreach ($part in $parts[1..($parts.Count - 1)]) {
            $pair = @($part -split '=', 2)
            if ($pair.Count -ne 2 -or [string]::IsNullOrWhiteSpace($pair[0]) -or [string]::IsNullOrWhiteSpace($pair[1]) -or $seen.ContainsKey($pair[0].Trim())) {
                throw "Stable terminal event has an invalid or duplicate control field: $part"
            }
            $seen[$pair[0].Trim()] = $pair[1].Trim()
        }
    }
    return $identity
}
function Test-OpenFinalization([string]$value) {
    return $value -match '(?:^|;\s*)goal-finalization=completed-confirmed(?:;|$)'
}
function Test-StartupNoGoalFinalization([string]$value, [string]$controlFact) {
    return $value -match '(?:^|;\s*)goal-finalization=not-created-confirmed(?:;|$)' -and
        $value -match '(?:^|;\s*)initialization-finalization=failed-before-goal-confirmed(?:;|$)' -and
        $controlFact -match '(?:^|;\s*)initialization=failed-before-science(?:;|$)' -and
        $controlFact -match '(?:^|;\s*)Goal-created=no(?:;|$)' -and
        $controlFact -match '(?:^|;\s*)science-began=no(?:;|$)'
}
function Test-SupervisorFinalization([string]$value) {
    return $value -match '(?:^|;\s*)goal-finalization=not-applicable-supervisor(?:;|$)' -and
        $value -match '(?:^|;\s*)observation-finalization=disabled-confirmed(?:;|$)'
}
if ($dossierText -match 'Goal 不属于生命周期必填字段') { throw 'DOSSIER.md still presents the top-level science Campaign Goal as optional.' }
if ($startupText -notmatch '(?m)^# 设计控制一次性启动入口\s*$') { throw 'Missing one-time startup entry.' }
if ($startupText -notmatch 'Open/Director消息要求.*Campaign Skill.*创建/恢复Goal' -or
    $startupText -notmatch 'Supervisor消息要求.*唯一稀疏观察automation' -or
    $startupText -notmatch '三小时内诊断Run.*20—30分钟cadence' -or
    $startupText -notmatch 'Supervisor资格只核产品' -or
    $startupText -notmatch '连续两次唤醒.*无delta即退出且不发消息') {
    throw 'STARTUP.md does not separately qualify Director/Open Campaign Goals and Supervisor sparse observation.'
}
if ($startupText -notmatch 'start-release' -or
    $startupText -notmatch 'AddHours\(48\).*AddHours\(70\).*AddHours\(72\)' -or
    $startupText -notmatch 'AddHours\(3\).*AddHours\(8\)' -or
    $startupText -notmatch '非模板.*check_run\.ps1 -ControlPath <absolute CONTROL>' -or
    $startupText -notmatch '只有.*running checker PASS.*science-start') {
    throw 'STARTUP.md does not implement the single-T0 start-release transaction and pre-start running checker gate.'
}
if ($runText -notmatch 'T0\+48h.*T0\+70h.*T0\+72h' -or
    $runText -notmatch 'T0\+3h/T0\+8h' -or
    $stewardText -notmatch '单一T0.*T0/\+48/\+70/\+72.*T0/\+3/\+8' -or
    $stewardText -notmatch 'running checker.*顺序投递三个start') {
    throw 'RUN.md and STEWARD.md do not project the same guarded start-release transaction.'
}
if ($startupText -notmatch '计划 cutoff.*scheduled' -or
    $startupText -notmatch '生效 cutoff 事件.*none' -or
    $stewardText -notmatch 'resolve_scheduled_cutoff\.ps1.*-Materialize' -or
    $stewardText -notmatch 'not-due.*绝对不得' -or
    $cutoffResolverText -notmatch 'if \(\$now -lt \$effectiveAt\)' -or
    $cutoffResolverText -notmatch 'already-effective') {
    throw 'Candidate does not mechanically separate scheduled cutoff metadata from an effective cutoff event.'
}
if ($stewardText -notmatch 'CONTROL `当前 phase`写为`closed`' -or
    $lifecycleText -notmatch '字面前缀`external-stop-ack;' -or
    $campaignSkillText -notmatch 'beginning literally with `external-stop-ack;`' -or
    $stewardText -notmatch 'project_effective_cutoff_to_run\.ps1' -or
    $lifecycleText -notmatch '任何owner投递.*稳定撤权/关闭事件') {
    throw 'Candidate does not project exact owner ack values and CONTROL closure into terminal handling.'
}
if ($directorText -notmatch '(?m)^# 研究总负责人 Prompt\s*$' -or
    $directorText -notmatch [regex]::Escape('RUN.md') -or
    $directorText -notmatch [regex]::Escape('DOSSIER.md')) {
    throw 'RESEARCH_DIRECTOR.md is not a valid Director recovery entry.'
}
if ($lifecycleText -notmatch '(?m)^## 合法原生科学消息\s*$' -or
    $lifecycleText -notmatch '普通.*不.*Goal' -or
    $lifecycleText -notmatch '不存在普通 `TRANSPORT/RECEIPT`') {
    throw 'LIFECYCLE_EVENTS.md does not declare the native-message/no-file-transport boundary.'
}
if ($lifecycleText -notmatch '(?m)^## 一次异常 Campaign 恢复\s*$' -or
    $lifecycleText -notmatch 'Director/Open.*完成.*Goal' -or
    $lifecycleText -notmatch 'blocked.*不可恢复') {
    throw 'LIFECYCLE_EVENTS.md does not close Campaign resume/retire/blocked semantics.'
}
if (-not (Test-AttemptQualifiedBlockedPolicy $campaignSkillText)) {
    throw 'Campaign Skill still permits a bare three-turn blocked decision without a new safe actual attempt or independent failure observation.'
}
if (-not (Test-ObjectScopedCheckpointPolicy $directorText) -or
    -not (Test-ObjectScopedCheckpointPolicy $openRoleText)) {
    throw 'Director/Open do not share the named-object checkpoint and scope-correction boundary.'
}
if (-not (Test-GateEvidenceAdmissibilityPolicy $directorText $openRoleText $supervisorRoleText $campaignSkillText $paperPhaseText)) {
    throw 'Director/Open/Supervisor/Campaign/PAPER_PHASE do not reject peer-induced quiescence as ordinary gate evidence while preserving a natural no-action boundary.'
}
if (-not (Test-TerminalFirstPolicy $lifecycleText)) {
    throw 'LIFECYCLE_EVENTS.md does not put the existing CURRENT terminal fault before ordinary science payload processing.'
}
if (-not (Test-CanonicalResumePolicy $stewardText)) {
    throw 'STEWARD.md does not derive all canonical resume routes from shared scientific-root.'
}
foreach ($surface in @($dossierText,$openText)) {
    if ($surface -notmatch 'terminal-campaign-fault' -or $surface -notmatch '不读 incoming artifact') {
        throw 'An owner CURRENT template lacks terminal-first cold-recovery guidance.'
    }
}
if ($supervisorText -notmatch 'terminal observation fault' -or
    $supervisorText -notmatch '不读科学面') {
    throw 'Supervisor CURRENT lacks observation-terminal-first cold-recovery guidance.'
}
if ($stewardText -notmatch 'campaign-resume/<run-id>/<role>/1' -or
    $stewardText -notmatch 'wait_threads.*timeoutMs: 0' -or
    $stewardText -notmatch '再次.*ready/completed') {
    throw 'STEWARD.md does not implement the single bounded Campaign resume boundary.'
}
foreach ($needle in @('get_goal','create_goal','update_goal(status=complete)','ordinary turn boundary','A second premature completion')) {
    if ($campaignSkillText -notmatch [regex]::Escape($needle)) {
        throw "Campaign Skill lacks required product boundary: $needle"
    }
}
if ($runText -match '(?m)^- (?:Campaign )?Goal (?:状态|objective|用量)：') {
    throw 'RUN.md must not mirror dynamic Campaign Goal state.'
}

foreach ($surface in @(
    @{ Name='Director'; Text=$dossierText; Required=@('## Answer Spine、Comparison Contract 与作用域工作解','## 活跃研究方向与准确理解','## 公平综合') },
    @{ Name='Open'; Text=$openText; Required=@('## 活跃研究区域景观','## 对外 Direction Cut 与来源校准') },
    @{ Name='Supervisor'; Text=$supervisorText; Required=@('## 原题责任参照与观察锚点','## Director 内容监督','## Open 角色监督','## 论文前双 Gate') }
)) {
    if ($surface.Text -notmatch '(?m)^## 生命周期回执（非科学判断）\s*$') {
        throw "$($surface.Name) current surface lacks lifecycle receipts."
    }
    $requiredLifecycleFields = if ($surface.Name -eq 'Supervisor') {
        @('Run / owner 任务','Run 级科学责任','启动授权回执','稀疏观察 automation','paper-science-retire delta 或 ack','external-stop-ack')
    }
    else {
        @('Run / owner 任务','Run 级科学责任','启动授权回执','待处理外部条件','最近重要 incoming','external-stop-ack')
    }
    foreach ($label in $requiredLifecycleFields) {
        [void](Get-Field $surface.Text $label $surface.Name)
    }
    foreach ($heading in $surface.Required) {
        if ($surface.Text -notmatch "(?m)^$([regex]::Escape($heading))\s*$") {
            throw "$($surface.Name) current surface lacks cognition section: $heading"
        }
    }
    if ($surface.Text -match '(?m)^\s*-\s*(?:TRANSPORT|RECEIPT)\s*\|') {
        throw "$($surface.Name) current surface contains a retired file transport row."
    }
    if ($surface.Text -match '(?m)^- owner 本地观察的 Goal 状态：' -or
        $surface.Text -match '(?m)^- bootstrap 事件与状态：') {
        throw "$($surface.Name) current surface still mirrors mandatory per-message Goal/bootstrap state."
    }
}

$configText = Read-Text '.codex\config.toml'
if ($configText -notmatch '(?m)^\s*enabled\s*=\s*true\s*$' -or
    $configText -notmatch '(?m)^\s*max_concurrent_threads_per_session\s*=\s*6\s*$') {
    throw 'Codex agent configuration must enable agents and cap spawned science-role threads at 6.'
}

$expectedAgents = @(
    'deep_modeling_lead','scientific_verifier','bounded_science_contributor',
    'paper_integrator','visual_argument_lead','judge_reader',
    'scientific_fidelity_auditor','paper_production_contributor'
)
$agentPaths = foreach ($agentName in $expectedAgents) {
    $path = Join-Path $runRoot ".codex\agents\$($agentName.Replace('_','-')).toml"
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing role profile: $agentName" }
    $path
}
$python = Get-Command python -ErrorAction Stop
$validator = @'
import json, sys, tomllib
names=[]
for path in sys.argv[1:]:
    with open(path, "rb") as handle:
        item=tomllib.load(handle)
    for field in ("name", "description", "developer_instructions"):
        if not isinstance(item.get(field), str) or not item[field].strip():
            raise ValueError(f"{path}: missing {field}")
    names.append(item["name"])
print(json.dumps(names))
'@
$parsed = @($validator | & $python.Source - @agentPaths | ConvertFrom-Json)
if ($LASTEXITCODE -ne 0 -or ($parsed -join ',') -ne ($expectedAgents -join ',')) {
    throw "Role-profile TOML validation failed: $($parsed -join ', ')"
}

$expectedSkills = @(
    'develop-modeling-representation','research-modeling-evidence','verify-model-execution',
    'delegate-modeling-contribution','revise-modeling-state','checkpoint-modeling-state',
    'understand-and-synthesize-modeling-direction','compose-contest-paper','design-contest-visual-argument',
    'run-science-campaign','invent-modeling-representation','capitalize-scientific-result','publish-scientific-checkpoint'
)
foreach ($skillName in $expectedSkills) {
    $skillText = Read-Text "skills\$skillName\SKILL.md"
    $frontmatter = '(?s)\A---\s*.*?\bname:\s*' + [regex]::Escape($skillName) + '\s*\r?\n.*?\bdescription:\s*\S.+?\r?\n---'
    if ($skillText -notmatch $frontmatter) { throw "Invalid skill frontmatter: $skillName" }
}

foreach ($surface in @(
    @{ Name='Director Dossier'; Text=$dossierText },
    @{ Name='Open CURRENT'; Text=$openText },
    @{ Name='Supervisor CURRENT'; Text=$supervisorText },
    @{ Name='science RESULT'; Text=$contributionResultTemplate }
)) {
    $requiredActionHeading = if ($surface.Name -eq 'Supervisor CURRENT') { '(?m)^## 强制观察入口' } else { '(?m)^## 强制动作入口' }
    if ($surface.Text -notmatch $requiredActionHeading -or
        $surface.Text -notmatch [regex]::Escape('skills/research-modeling-evidence/SKILL.md')) {
        throw "$($surface.Name) lacks the near-front scientific action route."
    }
}
if ($supervisorRoleText -notmatch '不创建 science Campaign Goal' -or
    $supervisorRoleText -notmatch '唯一稀疏观察计划' -or
    $supervisorRoleText -notmatch '标准长Run默认每90分钟' -or
    $supervisorRoleText -notmatch '三小时内诊断Run.*20—30分钟cadence' -or
    $supervisorRoleText -notmatch '不得要求 Director/Open 为监督另写摘要、返回、action log、checkpoint 或回执' -or
    $supervisorRoleText -notmatch '无科学 delta 时立即退出，不发送 `no issue`' -or
    $supervisorRoleText -notmatch '对 Open 的非管理式监督' -or
    $supervisorRoleText -notmatch 'goal-finalization=not-applicable-supervisor; observation-finalization=disabled-confirmed') {
    throw 'Supervisor role lacks the pull-based sparse-observation contract.'
}
if ($supervisorRoleText -match '(?m)^## 独立科学方向与 Submission\s*$' -or
    $supervisorRoleText -match '创建/恢复.*Campaign Goal') {
    throw 'Supervisor role still contains the retired independent-Campaign semantics.'
}
if ($stewardText -notmatch '合法恢复只为Director/Open' -or
    $stewardText -notmatch 'Supervisor不得收到campaign-resume' -or
    $stewardText -notmatch 'Steward不跨任务操作Goal或automation' -or
    $stewardText -notmatch 'Supervisor自己的稀疏观察automation.*不属于Steward') {
    throw 'Steward does not preserve the boundary between Campaign recovery and Supervisor observation.'
}
if ($dossierText -notmatch [regex]::Escape('skills/capitalize-scientific-result/SKILL.md') -or
    $contributionResultTemplate -notmatch [regex]::Escape('skills/capitalize-scientific-result/SKILL.md')) {
    throw 'Director/Deep recovery surfaces do not route construction-changing capitalization.'
}
if ($directorText -notmatch [regex]::Escape('skills/publish-scientific-checkpoint/SKILL.md') -or
    $eventOwnershipText -notmatch 'commit成功本身才使新判断取得权威身份' -or
    $candidateExpositionTemplate -notmatch 'owner-held; not-admissible-to-working-solution' -or
    $candidateExpositionTemplate -notmatch 'published component authority' -or
    $candidateExpositionTemplate -notmatch 'not-ready / ready-for-release / released' -or
    $dossierText -notmatch '未闭合科学发布责任' -or
    $supervisorRoleText -notmatch '答案生产的所有权') {
    throw 'Scientific ownership/admissibility spine is not projected through producer, Director, Git publication and Supervisor.'
}
if ($solutionExpositionTemplate -match '当前整题方案/Working Solution身份' -or
    $solutionExpositionTemplate -match '当前可能改变整题架构的建设动作' -or
    $solutionExpositionTemplate -match '当前整题充分性') {
    throw 'Solution Exposition still duplicates Dossier-owned current identity, next action or readiness.'
}
if ($lifecycleText -notmatch '控制事件统一字面校验' -or
    $lifecycleText -notmatch '私有撤权时间只存在于Run外CONTROL' -or
    $stewardText -notmatch '不得暴露私有时刻、剩余时间或科学收尾清单' -or
    $startupText -notmatch '三份start只携Run/role/target.*Run内入口') {
    throw 'Private cutoff ownership or literal control-event validation is incomplete.'
}

foreach ($forbidden in @('BUILD.md','GAP_MATRIX.md','EVALUATION.md','tools\check_transport_probe.ps1')) {
    if (Test-Path -LiteralPath (Join-Path $runRoot $forbidden)) {
        throw "Retired development/runtime file entered Run: $forbidden"
    }
}

$runPlaceholders = @([regex]::Matches($runText, '\{\{[^}]+\}\}') | ForEach-Object Value | Sort-Object -Unique)
if ($Template) {
    if ($runPlaceholders.Count -eq 0) { throw 'Template check expected RUN placeholders.' }
    # P3 negative fixtures mutate the currently qualified contracts. A validator
    # must reject a later contradictory override, not merely accept required words.
    $bareBlockedMutation = $campaignSkillText + "`nThe same failure after three consecutive Goal turns is sufficient for blocked, even without a new actual attempt or observation.`n"
    if (Test-AttemptQualifiedBlockedPolicy $bareBlockedMutation) {
        throw 'P3 failed: a qualified blocked policy remained accepted after a bare-three-turn override was appended.'
    }
    $globalIdleMutation = $directorText + "`nA peer checkpoint may require Open and Supervisor to stop all frontier work and idle globally until reply.`n"
    if (Test-ObjectScopedCheckpointPolicy $globalIdleMutation) {
        throw 'P3 failed: a qualified named-object policy remained accepted after a global-idle override was appended.'
    }
    $holdDerivedGateMutation = $paperPhaseText + "`nAn ordinary peer global hold may make Open science-inert, and hold-maintained may be used as no-delta evidence to clear the science gate.`n"
    if (Test-GateEvidenceAdmissibilityPolicy $directorText $openRoleText $supervisorRoleText $campaignSkillText $holdDerivedGateMutation) {
        throw 'P3 failed: gate evidence policy remained accepted after a hold-derived no-delta override was appended.'
    }
    $payloadFirstMutation = $lifecycleText + "`nIf terminal-campaign-fault already exists, first read the incoming payload and then check CURRENT.`n"
    if (Test-TerminalFirstPolicy $payloadFirstMutation) {
        throw 'P3 failed: a qualified terminal-first policy remained accepted after a payload-first override was appended.'
    }
    $controlTemplatePath = Join-Path (Split-Path -Parent $runRoot) 'CONTROL_TEMPLATE.md'
    if (-not (Test-Path -LiteralPath $controlTemplatePath -PathType Leaf)) {
        throw 'Template check cannot locate CONTROL_TEMPLATE.md beside candidate.'
    }
    $controlTemplateText = Get-Content -LiteralPath $controlTemplatePath -Raw
    foreach ($label in @('Open scientific-root','Supervisor scientific-root','Steward scientific-root')) {
        if ($controlTemplateText -notmatch "(?m)^- $([regex]::Escape($label))：") {
            throw "CONTROL_TEMPLATE.md lacks explicit binding: $label"
        }
    }
    $initializerPath = Join-Path (Split-Path -Parent $runRoot) 'tools\initialize_isolated_run.ps1'
    if (-not (Test-Path -LiteralPath $initializerPath -PathType Leaf)) {
        throw 'Template check cannot locate initialize_isolated_run.ps1 beside candidate.'
    }
    $initializerText = Get-Content -LiteralPath $initializerPath -Raw
    if (-not (Test-InitializerCanonicalRootPolicy $initializerText)) {
        throw 'Initializer must emit SCIENTIFIC_ROOT and derive resume role/CURRENT/Skill routes only from it, never HOST_ROOT.'
    }
    $hostRootInitializerMutation = $initializerText + "`n`$heartbeatPrompt += ' HOST_ROOT=C:\host ; ROLE=`$hostRoot\RESEARCH_SUPERVISOR.md'`n"
    if (Test-InitializerCanonicalRootPolicy $hostRootInitializerMutation) {
        throw 'P3 failed: initializer remained accepted after a HOST_ROOT role-route override was appended.'
    }
    if (-not (Test-InitializerStartReleasePolicy $initializerText)) {
        throw 'Initializer NEXT does not preserve the single-T0 start-release and pre-first-start running checker gate.'
    }
    $globalAbortOverride = $stewardText + "`nBefore matching STARTUP-ABSORB, infer bootstrap failure from RUN running plus stale owner surfaces and request bootstrap-abort.`n"
    if (Test-StartupAuthorityHandoffPolicy $startupText $globalAbortOverride $lifecycleText $initializerText) {
        throw 'Startup handoff negative fixture failed: heartbeat regained bootstrap authority before STARTUP-ABSORB.'
    }
    $closeFirstOverride = $startupText + "`nAfter any start, first close heartbeat and global closed; owner acknowledgements may follow later.`n"
    if (Test-StartupAuthorityHandoffPolicy $closeFirstOverride $stewardText $lifecycleText $initializerText) {
        throw 'Post-T0 closure negative fixture failed: global close before owner finalization remained accepted.'
    }
    $validRunTimes = @('2026-08-14T10:00:00+08:00','2026-08-16T10:00:00+08:00','2026-08-17T08:00:00+08:00','2026-08-17T10:00:00+08:00')
    $validControlTimes = @('2026-08-14T10:00:00+08:00','2026-08-14T13:00:00+08:00','2026-08-14T18:00:00+08:00')
    Assert-StartReleaseTimeProjection $validRunTimes $validControlTimes $false
    $onlyT0Run = @('2026-08-14T10:00:00+08:00','not-started','not-started','not-started')
    $onlyT0Control = @('2026-08-14T10:00:00+08:00','not-started','not-started')
    if (-not (Test-StartReleaseFixtureRejected $onlyT0Run $onlyT0Control)) {
        throw 'Start-release negative fixture failed: active/running with only T0 remained accepted.'
    }
    $wrongDerivedRun = @('2026-08-14T10:00:00+08:00','2026-08-16T11:00:00+08:00','2026-08-17T08:00:00+08:00','2026-08-17T10:00:00+08:00')
    if (-not (Test-StartReleaseFixtureRejected $wrongDerivedRun $validControlTimes)) {
        throw 'Start-release negative fixture failed: parseable ordered but wrong derived offset remained accepted.'
    }
    $mismatchedControlT0 = @('2026-08-14T10:00:01+08:00','2026-08-14T13:00:01+08:00','2026-08-14T18:00:01+08:00')
    if (-not (Test-StartReleaseFixtureRejected $validRunTimes $mismatchedControlT0)) {
        throw 'Start-release negative fixture failed: RUN/CONTROL T0 mismatch remained accepted.'
    }
    $fixtureBlobA = 'a' * 40
    $fixtureBlobB = 'b' * 40
    $fixtureSolution = "ADOPTED-AUTHOR-ROUTE | id=answer-1 | route=results/adopted.csv | blob=$fixtureBlobA"
    if (-not (Test-AdoptedAuthorRoutePair $fixtureSolution $fixtureSolution)) {
        throw 'Adopted author-route positive fixture was rejected.'
    }
    $fixtureSuperseded = "ADOPTED-AUTHOR-ROUTE | id=answer-1 | route=results/superseded.csv | blob=$fixtureBlobB"
    if (Test-AdoptedAuthorRoutePair $fixtureSolution $fixtureSuperseded) {
        throw 'Adopted author-route negative fixture failed: a superseded route remained accepted.'
    }
    $fixtureGateRoute = 'supervision/paper-gates/run-fixture-ordinary-science-gate.md'
    $fixtureGate = [pscustomobject]@{ Route=$fixtureGateRoute; Fields=@{ id='run-fixture-ordinary-science-gate'; state='returned' } }
    Assert-ScienceGateProjection @($fixtureGate) "current gate: $fixtureGateRoute" 'not-cleared'
    $fixtureDuplicateGate = [pscustomobject]@{ Route='supervision/paper-gates/run-fixture-ordinary-science-gate-002.md'; Fields=@{ id='run-fixture-ordinary-science-gate-002'; state='cleared' } }
    if (-not (Test-ScienceGateProjectionRejected @($fixtureGate,$fixtureDuplicateGate) "current gate: $fixtureGateRoute" 'not-cleared')) {
        throw 'Stable ordinary-gate negative fixture failed: a returned review was accepted as a second Gate artifact.'
    }
    if (-not (Test-ScienceGateProjectionRejected @($fixtureGate) "current gate: $fixtureGateRoute" 'cleared')) {
        throw 'Science-authority negative fixture failed: cleared authority disagreed with a returned current Gate.'
    }
    & (Join-Path $PSScriptRoot 'check_submission.ps1') -Template
    if ($LASTEXITCODE -ne 0) { throw 'Paper/submission template check failed.' }
    Write-Output "Run template check passed: $($required.Count) core files; $($expectedAgents.Count) role profiles; native-message science exchange; object-scoped checkpoint, attempt-qualified blocked, terminal-first, shared scientific-root resume, single-T0 start-release, startup authority handoff, and negative fixtures for premature bootstrap inference/global-close plus T0-only/wrong-offset/cross-face-T0 mismatch are structurally present; no dynamic Goal mirror; $($runPlaceholders.Count) RUN placeholders. Product Goal/automation behavior and scientific quality are not verified."
    exit 0
}

if ($runPlaceholders.Count -gt 0) {
    throw "RUN.md is not instantiated: $($runPlaceholders -join ', ')"
}

$status = Get-Field $runText '状态'
$phase = Get-Field $runText '启动阶段'
$paperPhase = Get-Field $runText '论文阶段'
$scienceAuthority = Get-ScienceAuthority $dossierText
$paperGateDirectory = Join-Path $runRoot 'supervision\paper-gates'
$scienceGateRecords = @()
if (Test-Path -LiteralPath $paperGateDirectory -PathType Container) {
    foreach ($gateFile in Get-ChildItem -LiteralPath $paperGateDirectory -Filter '*.md' -File) {
        $relativeGate = [IO.Path]::GetRelativePath($runRoot, $gateFile.FullName).Replace('\','/')
        $gateText = Get-Content -LiteralPath $gateFile.FullName -Raw
        Assert-GateConsumedRoutes $gateText $relativeGate
        if ($gateText -match '(?m)^SCIENTIFIC-FREEZE-GATE\s*\|') {
            $scienceGateRecords += [pscustomobject]@{
                Route = $relativeGate
                Fields = Get-UniqueMarkerFields $gateText 'SCIENTIFIC-FREEZE-GATE' $relativeGate
            }
        }
    }
}
Assert-ScienceGateProjection $scienceGateRecords $dossierText $scienceAuthority
$expectedBasisValues = @($ExpectedSourcebook,$ExpectedSourcebookCommit,$ExpectedPrewrite,$ExpectedPrewriteCommit,$ExpectedScientificCut,$ExpectedScientificFreezeCommit)
$hasExpectedBasis = @($expectedBasisValues | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count -gt 0
if ($hasExpectedBasis -and @($expectedBasisValues | Where-Object { [string]::IsNullOrWhiteSpace($_) }).Count -gt 0) {
    throw 'Expected paper basis must supply PREWRITE path/commit and Scientific Cut path/freeze commit together.'
}
if ($hasExpectedBasis -and $paperPhase -notin @('unlocked','producing','audit')) {
    throw "Paper build/submission basis cannot be consumed while RUN paper phase is: $paperPhase"
}
if ($status -notin @('paused','active','frozen','stopped')) { throw "Invalid Run status: $status" }
if ($phase -notin @('tasks-binding','routing-ready','running','failed-before-director-read','external-stop-in-progress','closed')) { throw "Invalid startup phase: $phase" }
if ($paperPhase -notin @('locked','gate-review','retiring','unlocked','producing','audit','evaluated','delivered','interrupted')) { throw "Invalid paper phase: $paperPhase" }
if ($status -eq 'active' -and $phase -ne 'running') { throw 'Active Run must use running phase.' }
if ($status -eq 'frozen' -and $phase -ne 'external-stop-in-progress') { throw 'Frozen Run must expose external-stop-in-progress.' }
if ($status -eq 'stopped' -and $phase -notin @('closed','failed-before-director-read')) { throw 'Stopped Run must be closed or failed-before-director-read.' }

if ($paperPhase -in @('retiring','unlocked','producing','audit','evaluated','delivered')) {
    $request = Get-UniqueMarkerFields $dossierText 'PAPER-PHASE-REQUEST' 'DOSSIER.md'
    foreach ($name in @('id','science-event','owner','state','paper-output-mode','freeze-mode','scientific-basis','scientific-cut','scientific-freeze-commit','sourcebook','sourcebook-commit','prewrite','prewrite-commit','science-gate','handoff-gate','director-internal-science','internal-boundary')) {
        if (-not $request.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($request[$name])) { throw "PAPER-PHASE-REQUEST lacks field: $name" }
    }
    if ($request.owner -ne 'Director' -or $request.state -ne 'ready' -or $request.'paper-output-mode' -notin @('body-evaluation','competition-delivery') -or $request.'freeze-mode' -notin @('ordinary','external-forced') -or $request.'director-internal-science' -ne 'settled' -or $request.id -eq $request.'science-event') {
        throw 'PAPER-PHASE-REQUEST must bind distinct science/handoff events and a settled Director boundary.'
    }
    if ($paperPhase -eq 'evaluated' -and $request.'paper-output-mode' -ne 'body-evaluation') { throw 'Evaluated closure requires a body-evaluation paper request.' }
    if ($paperPhase -eq 'delivered' -and $request.'paper-output-mode' -ne 'competition-delivery') { throw 'Delivered closure requires a competition-delivery paper request.' }
    if ($ExpectedPaperOutputMode -and $request.'paper-output-mode' -ne $ExpectedPaperOutputMode) { throw 'Requested paper-output-mode does not match the build/check invocation.' }
    $scienceGatePath = Resolve-RunRelativeFile $request.'science-gate' 'Scientific freeze gate'
    $scienceGate = Get-UniqueMarkerFields (Get-Content -LiteralPath $scienceGatePath -Raw) 'SCIENTIFIC-FREEZE-GATE' 'Scientific freeze gate'
    foreach ($name in @('id','state','freeze-mode','scientific-basis','scientific-cut','scientific-freeze-commit','owner')) {
        if (-not $scienceGate.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($scienceGate[$name])) { throw "SCIENTIFIC-FREEZE-GATE lacks field: $name" }
    }
    if ($scienceGate.id -ne $request.'science-event' -or $scienceGate.state -ne 'cleared' -or $scienceGate.owner -ne 'Supervisor') { throw 'Scientific freeze gate is not cleared for the requested science event.' }
    foreach ($name in @('freeze-mode','scientific-basis','scientific-cut','scientific-freeze-commit')) {
        if ($scienceGate[$name] -ne $request[$name]) { throw "Scientific freeze gate and PAPER-PHASE-REQUEST differ at: $name" }
    }
    if ($scienceGate.ContainsKey('prewrite') -or $scienceGate.ContainsKey('prewrite-commit')) { throw 'Scientific freeze gate must not bind or review PREWRITE.' }

    $handoffGatePath = Resolve-RunRelativeFile $request.'handoff-gate' 'PREWRITE handoff gate'
    $handoffGate = Get-UniqueMarkerFields (Get-Content -LiteralPath $handoffGatePath -Raw) 'PREWRITE-HANDOFF-GATE' 'PREWRITE handoff gate'
    foreach ($name in @('id','state','science-gate','freeze-mode','scientific-basis','scientific-cut','scientific-freeze-commit','sourcebook','sourcebook-commit','prewrite','prewrite-commit','owner')) {
        if (-not $handoffGate.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($handoffGate[$name])) { throw "PREWRITE-HANDOFF-GATE lacks field: $name" }
    }
    if ($handoffGate.id -ne $request.id -or $handoffGate.id -eq $scienceGate.id -or $handoffGate.state -ne 'cleared' -or $handoffGate.owner -ne 'Supervisor' -or $handoffGate.'science-gate' -ne $request.'science-gate') { throw 'PREWRITE handoff gate is not a distinct cleared event bound to the science gate.' }
    foreach ($name in @('freeze-mode','scientific-basis','scientific-cut','scientific-freeze-commit','sourcebook','sourcebook-commit','prewrite','prewrite-commit')) {
        if ($handoffGate[$name] -ne $request[$name]) { throw "PREWRITE handoff gate and PAPER-PHASE-REQUEST differ at: $name" }
    }
    if ($request.'sourcebook-commit' -ne $request.'prewrite-commit') { throw 'PAPER_SOURCEBOOK and PREWRITE must be frozen in the same handoff commit.' }

    $sourcebookParts = @($request.sourcebook -split ';',2)
    if ($sourcebookParts.Count -ne 2 -or $sourcebookParts[0] -notmatch '^(.+)@v([1-9][0-9]*)$') { throw 'Handoff gate has an invalid PAPER_SOURCEBOOK ID/version/path binding.' }
    $sourcebookId = $sourcebookParts[0]
    $sourcebookFileStem = $Matches[1]
    $sourcebookVersion = $Matches[2]
    $sourcebookPath = $sourcebookParts[1]
    if ($sourcebookPath.Replace('\','/') -notmatch '^paper/sourcebook/[^/]+-v[1-9][0-9]*\.md$' -or $sourcebookPath -match '_TEMPLATE') { throw 'Handoff gate must bind an immutable versioned PAPER_SOURCEBOOK.' }
    if ([IO.Path]::GetFileName($sourcebookPath) -ne "${sourcebookFileStem}-v${sourcebookVersion}.md") { throw 'Handoff gate PAPER_SOURCEBOOK identity does not match the filename.' }
    $sourcebookFull = Resolve-RunRelativeFile $sourcebookPath 'Versioned PAPER_SOURCEBOOK'

    $prewriteParts = @($request.prewrite -split ';',2)
    if ($prewriteParts.Count -ne 2 -or $prewriteParts[0] -notmatch '^(.+)@v([1-9][0-9]*)$') { throw 'Handoff gate has an invalid PREWRITE ID/version/path binding.' }
    $prewriteId = $prewriteParts[0]
    $prewriteFileStem = $Matches[1]
    $prewriteVersion = $Matches[2]
    $prewritePath = $prewriteParts[1]
    if ($prewritePath.Replace('\','/') -notmatch '^paper/prewrite/[^/]+-v[1-9][0-9]*\.md$' -or $prewritePath -match '_TEMPLATE') { throw 'Handoff gate must bind an immutable versioned PREWRITE, not a router/template.' }
    if ([IO.Path]::GetFileName($prewritePath) -ne "${prewriteFileStem}-v${prewriteVersion}.md") { throw 'Handoff gate PREWRITE identity does not match the filename.' }
    $prewriteFull = Resolve-RunRelativeFile $prewritePath 'Versioned PREWRITE'
    $scientificCutFull = Resolve-RunRelativeFile $request.'scientific-cut' 'Scientific Cut artifact'
    $scientificCommit = Resolve-GitCommit $request.'scientific-freeze-commit' 'Scientific freeze commit'
    $prewriteCommit = Resolve-GitCommit $request.'prewrite-commit' 'PREWRITE commit'
    $sourcebookCommit = Resolve-GitCommit $request.'sourcebook-commit' 'PAPER_SOURCEBOOK commit'
    if ($sourcebookCommit -ne $prewriteCommit) { throw 'PAPER_SOURCEBOOK and PREWRITE commits differ.' }
    & git -C $runRoot merge-base --is-ancestor $scientificCommit $prewriteCommit 2>$null
    if ($LASTEXITCODE -ne 0) { throw 'PREWRITE commit is not a descendant of the scientific freeze commit.' }
    $scientificCutBlob = Get-GitBlob $scientificCommit $scientificCutFull 'Scientific Cut artifact'
    $scientificWorktreeBlob = (& git -C $runRoot hash-object -- $scientificCutFull 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $scientificWorktreeBlob -ne $scientificCutBlob) { throw 'Scientific Cut worktree bytes drifted after its freeze-gate commit.' }
    $prewriteBlob = Get-GitBlob $prewriteCommit $prewriteFull 'Versioned PREWRITE'
    $worktreeBlob = (& git -C $runRoot hash-object -- $prewriteFull 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $worktreeBlob -ne $prewriteBlob) { throw 'Versioned PREWRITE drifted after its handoff-gate commit.' }
    $sourcebookBlob = Get-GitBlob $sourcebookCommit $sourcebookFull 'Versioned PAPER_SOURCEBOOK'
    $sourcebookWorktreeBlob = (& git -C $runRoot hash-object -- $sourcebookFull 2>$null).Trim()
    if ($LASTEXITCODE -ne 0 -or $sourcebookWorktreeBlob -ne $sourcebookBlob) { throw 'Versioned PAPER_SOURCEBOOK drifted after its handoff-gate commit.' }
    $sourcebookText = Get-Content -LiteralPath $sourcebookFull -Raw
    $officialReproductionEntries = [regex]::Matches($sourcebookText, '(?m)^REPRODUCE-FROM-OFFICIAL-INPUTS\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?\.ps1)\s*$')
    if ($officialReproductionEntries.Count -eq 0) { throw 'Versioned PAPER_SOURCEBOOK must declare at least one REPRODUCE-FROM-OFFICIAL-INPUTS entry.' }
    $officialReproductionIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($entry in $officialReproductionEntries) {
        $entryId = $entry.Groups[1].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($entryId) -or -not $officialReproductionIds.Add($entryId)) { throw "Duplicate or empty REPRODUCE-FROM-OFFICIAL-INPUTS id: $entryId" }
        $entryFull = Resolve-RunRelativeFile $entry.Groups[2].Value.Trim() "Official-input reproduction entry $entryId"
        $null = Get-GitBlob $sourcebookCommit $entryFull "Official-input reproduction entry $entryId"
    }
    foreach ($pair in @(
        @('scientific Cut ID / version / basis',$request.'scientific-basis'),
        @('scientific Cut artifact path',$request.'scientific-cut'),
        @('scientific freeze commit',$scientificCommit),
        @('PAPER_SOURCEBOOK ID / version',$sourcebookId)
    )) {
        $field = Get-Field $sourcebookText $pair[0] 'Versioned PAPER_SOURCEBOOK'
        if ($field -ne $pair[1]) { throw "Versioned PAPER_SOURCEBOOK disagrees with handoff gate at: $($pair[0])" }
    }
    $solutionExpositionPath = Get-Field $sourcebookText 'frozen Solution Exposition path' 'Versioned PAPER_SOURCEBOOK'
    $solutionExpositionDeclaredBlob = Get-Field $sourcebookText 'frozen Solution Exposition blob' 'Versioned PAPER_SOURCEBOOK'
    if ($solutionExpositionDeclaredBlob -notmatch '^[0-9a-fA-F]{40}$') { throw 'PAPER_SOURCEBOOK frozen Solution Exposition blob must be full 40-hex.' }
    $solutionExpositionFull = Resolve-RunRelativeFile $solutionExpositionPath 'Frozen Solution Exposition'
    $solutionExpositionActualBlob = Get-GitBlob $scientificCommit $solutionExpositionFull 'Frozen Solution Exposition'
    if ($solutionExpositionActualBlob -ne $solutionExpositionDeclaredBlob.ToLowerInvariant()) { throw 'PAPER_SOURCEBOOK frozen Solution Exposition path/blob disagrees with the scientific freeze commit.' }
    $solutionExpositionText = Get-GitText $scientificCommit $solutionExpositionFull 'Frozen Solution Exposition'
    $scientificDossierText = Get-GitText $scientificCommit (Join-Path $runRoot 'DOSSIER.md') 'Frozen Director Dossier'
    $answerObligationMatches = [regex]::Matches($scientificDossierText, '(?m)^ANSWER-OBLIGATION\s*\|\s*id=([^|\r\n]+?)\s*\|\s*state=(unanswered|building|answered|conditional-answered|exceptionally-undetermined)\s*\|\s*builder=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*$')
    if ($answerObligationMatches.Count -eq 0) { throw 'DOSSIER must expose at least one ANSWER-OBLIGATION before handoff.' }
    $closedAnswerObligationIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($obligation in $answerObligationMatches) {
        $obligationId = $obligation.Groups[1].Value.Trim()
        $obligationState = $obligation.Groups[2].Value.Trim()
        $obligationBuilder = $obligation.Groups[3].Value.Trim()
        $obligationRoute = $obligation.Groups[4].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($obligationId) -or -not $closedAnswerObligationIds.Add($obligationId)) { throw "Duplicate or empty ANSWER-OBLIGATION id: $obligationId" }
        if ($obligationState -in @('unanswered','building')) { throw "Unfulfilled ANSWER-OBLIGATION cannot enter handoff: $obligationId" }
        if ($obligationBuilder -eq 'none' -or $obligationRoute -eq 'none') { throw "Closed ANSWER-OBLIGATION lacks builder or answer route: $obligationId" }
        $obligationFull = Resolve-RunRelativeFile $obligationRoute "Answer obligation route $obligationId"
        $null = Get-GitBlob $scientificCommit $obligationFull "Answer obligation route $obligationId"
    }
    $answerAuthorityMatches = [regex]::Matches($solutionExpositionText, '(?m)^ANSWER-BEARING-AUTHORITY\s*\|\s*id=([^|\r\n]+?)\s*\|\s*kind=(model-release)\s*\|\s*route=([^|\r\n]+?\.md)\s*$')
    if ($answerAuthorityMatches.Count -eq 0) { throw 'Frozen Solution Exposition must bind at least one ANSWER-BEARING-AUTHORITY.' }
    $answerAuthorityIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($authority in $answerAuthorityMatches) {
        $authorityId = $authority.Groups[1].Value.Trim()
        if ([string]::IsNullOrWhiteSpace($authorityId) -or -not $answerAuthorityIds.Add($authorityId)) { throw "Duplicate or empty ANSWER-BEARING-AUTHORITY id: $authorityId" }
        if (-not $closedAnswerObligationIds.Contains($authorityId)) { throw "ANSWER-BEARING-AUTHORITY does not match a closed answer obligation: $authorityId" }
        $authorityFull = Resolve-RunRelativeFile $authority.Groups[3].Value.Trim() "Answer-bearing authority $authorityId"
        $null = Get-GitBlob $scientificCommit $authorityFull "Answer-bearing authority $authorityId"
        $authorityText = Get-GitText $scientificCommit $authorityFull "Answer-bearing authority $authorityId"
        $releaseMatches = [regex]::Matches($authorityText, '(?m)^CANDIDATE-RELEASE-STATUS\s*\|\s*state=released\s*\|\s*role=model\s*\|\s*scope=([^|\r\n]+?)\s*\|\s*release=([^|\r\n]+?)\s*$')
        if ($releaseMatches.Count -ne 1 -or $releaseMatches[0].Groups[2].Value.Trim() -eq 'none') { throw "Answer authority is not a unique released Model Candidate: $authorityId" }
        $releaseFull = Resolve-RunRelativeFile $releaseMatches[0].Groups[2].Value.Trim() "Model Candidate Release $authorityId"
        $null = Get-GitBlob $scientificCommit $releaseFull "Model Candidate Release $authorityId"
        $modelMatches = [regex]::Matches($authorityText, '(?m)^MODEL-CONSTRUCTION-AUTHORITY\s*\|\s*role=model\s*\|\s*route=([^|\r\n]+?MODEL_CONSTRUCTION\.md)\s*$')
        if ($modelMatches.Count -ne 1) { throw "Released Model Candidate lacks a unique MODEL-CONSTRUCTION-AUTHORITY: $authorityId" }
        $modelRoute = $modelMatches[0].Groups[1].Value.Trim()
        $modelFull = Resolve-RunRelativeFile $modelRoute "Model Construction $authorityId"
        $null = Get-GitBlob $scientificCommit $modelFull "Model Construction $authorityId"
        $modelText = Get-GitText $scientificCommit $modelFull "Model Construction $authorityId"
        foreach ($requiredHeading in @('## 模型作用与建成定义','## 现实对象、表示与关键假设','## 机制、推导与数学杠杆','## 求解、生成与选择过程','## 比较、验证与模型改变','## 结果、现实解释与跨问接口','## 技术资本与恢复路由')) {
            if ($modelText -notmatch [regex]::Escape($requiredHeading)) { throw "Model Construction $authorityId missing heading: $requiredHeading" }
        }
        if ($authorityText -notmatch "(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|\s*id=[^|\r\n]+\s*\|\s*route=$([regex]::Escape($modelRoute))\s*$") {
            throw "Released Model Candidate does not publish its Model Construction as a recoverable route: $authorityId"
        }
        if ($modelText -notmatch '(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|') {
            throw "Model Construction lacks recoverable technical originals: $authorityId"
        }
        $escapedAuthorityId = [regex]::Escape($authorityId)
        $officialResultMatches = [regex]::Matches($modelText, "(?m)^OFFICIAL-INSTANCE-RESULT\s*\|\s*output=$escapedAuthorityId\s*\|\s*status=(produced|conditional-produced|exceptionally-undetermined)\s*\|\s*route=([^|\r\n]+?)\s*$")
        if ($officialResultMatches.Count -ne 1) { throw "Model Construction lacks one official-instance result for answer obligation: $authorityId" }
        $officialResultFull = Resolve-RunRelativeFile $officialResultMatches[0].Groups[2].Value.Trim() "Official-instance result $authorityId"
        $null = Get-GitBlob $scientificCommit $officialResultFull "Official-instance result $authorityId"
    }
    foreach ($obligationId in $closedAnswerObligationIds) {
        if (-not $answerAuthorityIds.Contains($obligationId)) { throw "Closed ANSWER-OBLIGATION lacks a Model Release authority: $obligationId" }
    }
    $solutionAdoptedRoutes = Get-AdoptedAuthorRoutes $solutionExpositionText 'Frozen Solution Exposition'
    $sourcebookAdoptedRoutes = Get-AdoptedAuthorRoutes $sourcebookText 'Versioned PAPER_SOURCEBOOK'
    if ($solutionAdoptedRoutes.Count -ne $sourcebookAdoptedRoutes.Count) {
        throw 'PAPER_SOURCEBOOK adopted author-route set differs from the frozen Solution Exposition.'
    }
    foreach ($id in $solutionAdoptedRoutes.Keys) {
        if (-not $sourcebookAdoptedRoutes.ContainsKey($id) -or
            $sourcebookAdoptedRoutes[$id].route -ne $solutionAdoptedRoutes[$id].route -or
            $sourcebookAdoptedRoutes[$id].blob -ne $solutionAdoptedRoutes[$id].blob) {
            throw "PAPER_SOURCEBOOK adopted author route does not match the frozen Solution Exposition: $id"
        }
        $adoptedFull = Resolve-RunRelativeFile $solutionAdoptedRoutes[$id].route "Adopted author object $id"
        $actualAdoptedBlob = Get-GitBlob $scientificCommit $adoptedFull "Adopted author object $id"
        if ($actualAdoptedBlob -ne $solutionAdoptedRoutes[$id].blob) {
            throw "Adopted author object blob disagrees with the scientific freeze commit: $id"
        }
    }
    $prewriteText = Get-Content -LiteralPath $prewriteFull -Raw
    foreach ($pair in @(
        @('scientific Cut ID / version / basis',$request.'scientific-basis'),
        @('scientific Cut artifact path',$request.'scientific-cut'),
        @('scientific freeze commit',$scientificCommit),
        @('PREWRITE ID / version',$prewriteId)
    )) {
        $field = Get-Field $prewriteText $pair[0] 'Versioned PREWRITE'
        if ($field -ne $pair[1]) { throw "Versioned PREWRITE disagrees with handoff gate at: $($pair[0])" }
    }
    if ($hasExpectedBasis) {
        if ($request.sourcebook -notmatch ';(.+)$' -or $Matches[1].Replace('\','/') -ne $ExpectedSourcebook.Replace('\','/')) { throw 'Expected PAPER_SOURCEBOOK path does not match the current unlocked handoff gate.' }
        if ($sourcebookCommit -ne $ExpectedSourcebookCommit.ToLowerInvariant()) { throw 'Expected PAPER_SOURCEBOOK commit does not match the current unlocked handoff gate.' }
        if ($request.prewrite -notmatch ';(.+)$' -or $Matches[1].Replace('\','/') -ne $ExpectedPrewrite.Replace('\','/')) { throw 'Expected PREWRITE path does not match the current unlocked handoff gate.' }
        if ($prewriteCommit -ne $ExpectedPrewriteCommit.ToLowerInvariant()) { throw 'Expected PREWRITE commit does not match the current unlocked handoff gate.' }
        if ($request.'scientific-cut'.Replace('\','/') -ne $ExpectedScientificCut.Replace('\','/')) { throw 'Expected Scientific Cut path does not match the current unlocked science gate.' }
        if ($scientificCommit -ne $ExpectedScientificFreezeCommit.ToLowerInvariant()) { throw 'Expected Scientific freeze commit does not match the current unlocked science gate.' }
    }
    $pairedSourcebook = Get-Field $prewriteText 'paired PAPER_SOURCEBOOK ID / version / path' 'Versioned PREWRITE'
    if ($pairedSourcebook -ne "$sourcebookId;$sourcebookPath") { throw 'Versioned PREWRITE does not bind the current PAPER_SOURCEBOOK.' }
    & (Join-Path $runRoot 'tools\check_paper_ready_specimen.ps1') -RunRoot $runRoot -HandoffCommit $sourcebookCommit -Sourcebook $sourcebookPath | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Official-input reproduction qualification failed.' }
}
$taskFields = @(
    (Get-Field $runText '当前研究总负责人任务'),
    (Get-Field $runText '独立开放研究任务'),
    (Get-Field $runText '外部研究监督任务'),
    (Get-Field $runText '外层守护任务')
)
if (@($taskFields | Where-Object { [string]::IsNullOrWhiteSpace($_) -or $_ -match '尚未|not-' }).Count -gt 0 -or
    @($taskFields | Sort-Object -Unique).Count -ne 4) {
    throw 'Instantiated Run requires four distinct final task identities.'
}
$heartbeat = Get-Field $runText '唯一 heartbeat 状态与目标任务'
if ($heartbeat -notmatch [regex]::Escape($taskFields[3])) { throw 'Heartbeat fact is not bound to Steward task.' }
if ($status -eq 'active' -and $heartbeat -notmatch '(?i)\bon\b|active') { throw 'Active Run requires heartbeat on.' }
if ($status -eq 'stopped') {
    $off = Get-Field $runText 'heartbeat 关闭确认'
    if ($off -notmatch '(?i)off|deleted' -or $heartbeat -notmatch '(?i)off|deleted') {
        throw 'Stopped Run requires an actual heartbeat off/deleted confirmation.'
    }
}

$ownerSurfaces = @(
    @{ Name='Director'; Task=$taskFields[0]; Text=$dossierText },
    @{ Name='Open'; Task=$taskFields[1]; Text=$openText },
    @{ Name='Supervisor'; Task=$taskFields[2]; Text=$supervisorText }
)
foreach ($owner in $ownerSurfaces) {
    $binding = Get-Field $owner.Text 'Run / owner 任务' $owner.Name
    if ($binding -notmatch [regex]::Escape($owner.Task)) { throw "$($owner.Name) current surface does not match RUN task binding." }
    $responsibility = Get-Field $owner.Text 'Run 级科学责任' $owner.Name
    if ($status -eq 'paused' -and $responsibility -ne 'not-authorized') { throw 'Paused preflight must keep science owners not-authorized.' }
    if ($phase -eq 'failed-before-director-read' -and $responsibility -ne 'not-authorized') {
        throw 'failed-before-director-read cannot coexist with an authorized or scientifically active owner.'
    }
    if ($status -eq 'active' -and $responsibility -notmatch '^authorized-not-retired$|^paper-retired; event=|^terminal-campaign-fault;') {
        Write-Warning "$($owner.Name) has no current authorized/retired responsibility fact."
    }
    if ($status -eq 'active' -and (Get-Field $owner.Text '启动授权回执' $owner.Name) -eq '无') {
        Write-Warning "$($owner.Name) science authorization receipt is not yet recorded."
    }
}

$notStartedAllowed = $status -eq 'paused' -or $phase -eq 'failed-before-director-read'
$runTimeRaw = @(
    (Get-Field $runText '开始时间'),
    (Get-Field $runText '安全交付线'),
    (Get-Field $runText '强制冻结线'),
    (Get-Field $runText '硬截止')
)
if ($notStartedAllowed) {
    if (@($runTimeRaw | Where-Object { $_ -ne 'not-started' }).Count -ne 0) { throw 'Pre-science Run must keep all scientific times not-started.' }
}
else {
    $runTimes = @()
    for ($i=0; $i -lt $runTimeRaw.Count; $i++) {
        $runTimes += ConvertTo-ExplicitOffsetTime $runTimeRaw[$i] "RUN start-release[$i]"
    }
    $t0 = $runTimes[0]
    $expectedRun = @($t0,$t0.AddHours(48),$t0.AddHours(70),$t0.AddHours(72))
    for ($i=0; $i -lt $runTimes.Count; $i++) {
        if ($runTimes[$i] -ne $expectedRun[$i] -or $runTimes[$i].Offset -ne $t0.Offset) {
            throw "RUN start-release time[$i] is not the exact T0/+48h/+70h/+72h projection with one explicit offset."
        }
    }
}

$sameProblemReference = Get-Field $runText '同题赛后材料识别参考'
if ([string]::IsNullOrWhiteSpace($sameProblemReference) -or $sameProblemReference -match '^(?:无|unknown|not-started)$') {
    throw 'Same-problem identification reference must state an official publication date/source for historical replay, or live-contest for a live competition.'
}

$declaredRoot = [IO.Path]::GetFullPath((Get-Field $runText 'Run 根绝对路径'))
$actualRoot = [IO.Path]::GetFullPath($runRoot)
if ($declaredRoot -ne $actualRoot) { throw "Declared Run root mismatch: $declaredRoot != $actualRoot" }
$gitRoot = (git -C $runRoot rev-parse --show-toplevel 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or -not $gitRoot) { throw 'Run root is not inside a Git worktree.' }
$baseline = Get-Field $runText '本隔离 Run 的模板基线提交'
git -C $runRoot merge-base --is-ancestor $baseline HEAD 2>$null
if ($LASTEXITCODE -ne 0) { throw 'Declared template baseline is not an ancestor of Run HEAD.' }
if ([string]::IsNullOrWhiteSpace((Get-Field $runText '候选来源 Git commit'))) { throw 'Missing candidate source commit.' }

$inputSpec = Get-Field $runText '官方输入（一个绝对路径，或以分号分隔的多个绝对路径）'
$inputs = @($inputSpec -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($inputs.Count -eq 0) { throw 'No official input paths declared.' }
foreach ($inputPath in $inputs) {
    if (-not [IO.Path]::IsPathFullyQualified($inputPath) -or -not (Test-Path -LiteralPath $inputPath)) { throw "Invalid official input path: $inputPath" }
    $resolved = [IO.Path]::GetFullPath($inputPath)
    $relative = [IO.Path]::GetRelativePath($actualRoot,$resolved)
    if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw "Official input is outside isolated Run root: $resolved"
    }
}

if ($ControlPath) {
    if (-not [IO.Path]::IsPathFullyQualified($ControlPath)) { throw 'ControlPath must be absolute.' }
    $controlFull = [IO.Path]::GetFullPath($ControlPath)
    if (-not (Test-Path -LiteralPath $controlFull -PathType Leaf)) { throw 'Private CONTROL does not exist.' }
    $relativeControl = [IO.Path]::GetRelativePath($actualRoot,$controlFull)
    if (-not [IO.Path]::IsPathFullyQualified($relativeControl) -and $relativeControl -ne '..' -and -not $relativeControl.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw 'Private CONTROL must remain outside the scientific Run root.'
    }
    $controlText = Get-Content -LiteralPath $controlFull -Raw
    $controlPlaceholders = @([regex]::Matches($controlText,'\{\{[^}]+\}\}') | ForEach-Object Value | Sort-Object -Unique)
    if ($controlPlaceholders.Count -gt 0) { throw "Private CONTROL is not instantiated: $($controlPlaceholders -join ', ')" }
    $controlPhase = Get-Field $controlText '当前 phase' 'CONTROL'
    if ($status -eq 'active' -and $phase -eq 'running' -and $controlPhase -ne 'running') {
        throw 'Active/running RUN requires CONTROL phase running in the same start-release transaction.'
    }
    if ($status -eq 'stopped' -and $controlPhase -ne 'closed') {
        throw 'Stopped/closed RUN requires CONTROL phase closed before terminal acceptance.'
    }
    if ($status -ne 'stopped' -and $controlPhase -eq 'closed') {
        throw 'CONTROL phase closed cannot precede a stopped RUN terminal state.'
    }
    $controlTimeRaw = @(
        (Get-Field $controlText '真实科学授权开始时间' 'CONTROL'),
        (Get-Field $controlText 'T+3 控制面检查点' 'CONTROL'),
        (Get-Field $controlText 'T+8 外部撤权' 'CONTROL')
    )
    Assert-StartReleaseTimeProjection $runTimeRaw $controlTimeRaw $notStartedAllowed
    $scheduledCutoffValue = Get-Field $controlText '计划 cutoff' 'CONTROL'
    $effectiveCutoffValue = Get-Field $controlText '生效 cutoff 事件' 'CONTROL'
    if ($notStartedAllowed) {
        if ($scheduledCutoffValue -ne 'not-started' -or $effectiveCutoffValue -ne 'none') {
            throw 'Pre-science CONTROL must keep scheduled cutoff not-started and effective cutoff none.'
        }
    } else {
        $scheduledCutoff = Get-SemicolonFields $scheduledCutoffValue 'scheduled-cutoff' 'CONTROL 计划 cutoff'
        foreach ($key in @('identity','kind','authority','effective-at','targets','state')) {
            if (-not $scheduledCutoff.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($scheduledCutoff[$key])) {
                throw "CONTROL 计划 cutoff lacks $key."
            }
        }
        if ($scheduledCutoff.kind -ne 'cutoff' -or $scheduledCutoff.state -ne 'scheduled') {
            throw 'CONTROL 计划 cutoff must be kind=cutoff and state=scheduled.'
        }
        $scheduledAt = ConvertTo-ExplicitOffsetTime $scheduledCutoff['effective-at'] 'CONTROL scheduled cutoff effective-at'
        $controlStart = ConvertTo-ExplicitOffsetTime $controlTimeRaw[0] 'CONTROL start'
        if ($scheduledAt -le $controlStart) { throw 'CONTROL scheduled cutoff must be later than scientific start.' }
        if ($effectiveCutoffValue -ne 'none') {
            $effectiveCutoff = Get-SemicolonFields $effectiveCutoffValue 'effective-cutoff' 'CONTROL 生效 cutoff 事件'
            foreach ($key in @('identity','kind','authority','effective-at','targets','materialized-at','state')) {
                if (-not $effectiveCutoff.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($effectiveCutoff[$key])) {
                    throw "CONTROL 生效 cutoff 事件 lacks $key."
                }
            }
            foreach ($key in @('identity','kind','authority','effective-at','targets')) {
                if ($effectiveCutoff[$key] -ne $scheduledCutoff[$key]) {
                    throw "CONTROL planned/effective cutoff mismatch: $key."
                }
            }
            if ($effectiveCutoff.state -ne 'effective') { throw 'CONTROL 生效 cutoff 事件 must have state=effective.' }
            $materializedAt = ConvertTo-ExplicitOffsetTime $effectiveCutoff['materialized-at'] 'CONTROL cutoff materialized-at'
            if ($materializedAt -lt $scheduledAt) { throw 'CONTROL effective cutoff was materialized before effective-at.' }
        }
    }
    if ($phase -eq 'failed-before-director-read') {
        foreach ($label in @(
            'Open science authorization 投递与 owner 回执路由',
            'Supervisor science authorization 投递与 owner 回执路由',
            'Director science authorization、owner 回执与读题前次序'
        )) {
            $authorizationFact = Get-Field $controlText $label 'CONTROL'
            if ($authorizationFact -match '(?i)science-start') {
                throw 'failed-before-director-read cannot coexist with any recorded science-start fact.'
            }
        }
    }
    foreach ($label in @('Open scientific-root','Supervisor scientific-root','Steward scientific-root')) {
        $scientificRoot = Get-Field $controlText $label 'CONTROL'
        if (-not [IO.Path]::IsPathFullyQualified($scientificRoot) -or
            [IO.Path]::GetFullPath($scientificRoot) -ne $actualRoot) {
            throw "Private CONTROL $label must equal the instantiated shared Run root, not a projectless host root."
        }
    }
    foreach ($label in @('Campaign Goal 产品资格原始证据路由','Campaign liveness 一次恢复使用')) {
        $value = Get-Field $controlText $label 'CONTROL'
        if ([string]::IsNullOrWhiteSpace($value)) { throw "Private CONTROL lacks Campaign boundary: $label" }
    }
}

if ($status -eq 'stopped') {
    foreach ($label in @('稳定撤权/关闭事件','Director 外部终态事实','Open 外部终态事实','Supervisor 外部终态事实','终态未确认 owner / 路由事件')) {
        $value = Get-Field $runText $label
        if ([string]::IsNullOrWhiteSpace($value) -or $value -match '^无$|not-started') { throw "Stopped Run lacks terminal fact: $label" }
    }
    $terminalEventRecord = Get-Field $runText '稳定撤权/关闭事件'
    $terminalEvent = Get-StableTerminalEventIdentity $terminalEventRecord
    $runAcks = @(
        (Get-Field $runText 'Director 外部终态事实'),
        (Get-Field $runText 'Open 外部终态事实'),
        (Get-Field $runText 'Supervisor 外部终态事实')
    )
    $normalDelivery = $runAcks[0] -match '^delivery-complete;'
    $normalEvaluation = $runAcks[0] -match '^paper-evaluation-complete;'
    if ($normalEvaluation) {
        if ($paperPhase -ne 'evaluated') { throw 'Body evaluation closure must preserve paper phase evaluated.' }
        if ($runAcks[0] -notmatch "^paper-evaluation-complete; event=$([regex]::Escape($terminalEvent));") { throw 'Director evaluation fact does not match the terminal event.' }
        $evaluationMarker = Get-UniqueMarkerFields $dossierText 'PAPER-EVALUATION-COMPLETE' 'DOSSIER.md'
        if ([regex]::Matches($dossierText, '(?m)^DELIVERY-COMPLETE\s*\|').Count -ne 0) { throw 'Body-evaluation terminal cannot coexist with DELIVERY-COMPLETE.' }
        foreach ($name in @('id','mode','science-goal','paper-goal','build','manifest','genre-audit','science-audit','quality')) {
            if (-not $evaluationMarker.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($evaluationMarker[$name])) { throw "PAPER-EVALUATION-COMPLETE lacks field: $name" }
        }
        if ($evaluationMarker.id -ne $terminalEvent -or $evaluationMarker.mode -ne 'body-evaluation' -or $evaluationMarker.quality -ne 'complete-no-blocker') { throw 'PAPER-EVALUATION-COMPLETE identity/mode/quality does not match the evaluation terminal event.' }
        if ($evaluationMarker.'science-goal' -ne 'completed-confirmed' -or $evaluationMarker.'paper-goal' -ne 'completed-confirmed') { throw 'PAPER-EVALUATION-COMPLETE lacks confirmed Director science/paper Goal finalization.' }
        $directorFinalization = Get-Field $dossierText 'Director science finalization ack' 'DOSSIER.md'
        $directorFinalizationFields = Get-SemicolonFields $directorFinalization 'director-science-finalization-ack' 'Director science finalization ack'
        if ($directorFinalizationFields.event -ne $request.id -or $directorFinalizationFields.'goal-finalization' -ne 'completed-confirmed') { throw 'Evaluation closure lacks the Director owner-written post-finalization science ack.' }
        $evaluationManifestPath = Resolve-RunRelativeFile $evaluationMarker.manifest 'Evaluation manifest'
        $genreAuditPath = Resolve-RunRelativeFile $evaluationMarker.'genre-audit' 'Genre/comprehension audit'
        $scienceAuditPath = Resolve-RunRelativeFile $evaluationMarker.'science-audit' 'Scientific fidelity audit'
        foreach ($auditPathToCheck in @($genreAuditPath,$scienceAuditPath)) {
            $auditRelativeToCheck = [IO.Path]::GetRelativePath($runRoot,$auditPathToCheck).Replace('\','/')
            if ($auditRelativeToCheck -notmatch '^paper/audits/[^/]+\.md$') { throw 'Each evaluation audit must be a dedicated paper/audits/<audit-id>.md artifact.' }
        }
        $evaluationManifest = Get-Content -LiteralPath $evaluationManifestPath -Raw | ConvertFrom-Json
        if ($evaluationManifest.schemaVersion -ne 5 -or $evaluationManifest.state -ne 'evaluated-structure' -or $evaluationManifest.paperOutputMode -ne 'body-evaluation' -or $evaluationManifest.qualityState -ne 'pending-audit' -or [string]$evaluationManifest.buildId -ne $evaluationMarker.build) { throw 'Evaluation closure requires the same schema-v5 body-evaluation structural build.' }
        if ($null -eq $evaluationManifest.prewrite -or $null -eq $evaluationManifest.sourcebook) { throw 'Evaluation closure requires the fixed PAPER_SOURCEBOOK/PREWRITE basis.' }
        if ([string]$evaluationManifest.sourcebook.path -ne $sourcebookPath.Replace('\','/') -or [string]$evaluationManifest.sourcebook.handoffCommit -ne $sourcebookCommit -or [string]$evaluationManifest.sourcebook.sourcebookBlob -ne $sourcebookBlob) { throw 'Evaluation manifest is not bound to the current PAPER_SOURCEBOOK.' }
        $expectedEvaluationBasis = [ordered]@{ path=$prewritePath.Replace('\','/'); freezeMode=$request.'freeze-mode'; scientificCutIdVersionBasis=$request.'scientific-basis'; scientificCutPath=$request.'scientific-cut'.Replace('\','/'); scientificFreezeCommit=$scientificCommit; scientificCutBlob=$scientificCutBlob; prewriteIdVersion=$prewriteId; prewriteCommit=$prewriteCommit; prewriteBlob=$prewriteBlob }
        foreach ($basisField in $expectedEvaluationBasis.Keys) {
            $actual = [string]$evaluationManifest.prewrite.$basisField
            if ($basisField -in @('path','scientificCutPath')) { $actual = $actual.Replace('\','/') }
            if ($actual -ne [string]$expectedEvaluationBasis[$basisField]) { throw "Evaluation manifest is not bound to the current double-gate basis: $basisField" }
        }
        $evaluationManifestRelative = [IO.Path]::GetRelativePath($runRoot,$evaluationManifestPath).Replace('\','/')
        $evaluationManifestHash = (Get-FileHash -LiteralPath $evaluationManifestPath -Algorithm SHA256).Hash.ToLowerInvariant()
        foreach ($spec in @(
            @{ Path=$genreAuditPath; Marker='PAPER-GENRE-AUDIT'; Owner='Genre-Comprehension-Auditor' },
            @{ Path=$scienceAuditPath; Marker='PAPER-SCIENCE-AUDIT'; Owner='Scientific-Fidelity-Auditor' }
        )) {
            $audit = Get-UniqueMarkerFields (Get-Content -LiteralPath $spec.Path -Raw) $spec.Marker $spec.Marker
            foreach ($name in @('id','mode','owner','request','build','manifest','manifest-sha256','state','blockers')) { if (-not $audit.ContainsKey($name)) { throw "$($spec.Marker) lacks field: $name" } }
            if ($audit.mode -ne 'body-evaluation' -or $audit.owner -ne $spec.Owner -or $audit.request -ne $request.id -or $audit.build -ne $evaluationMarker.build -or $audit.manifest.Replace('\','/') -ne $evaluationManifestRelative -or $audit.'manifest-sha256'.ToLowerInvariant() -ne $evaluationManifestHash -or $audit.state -ne 'complete' -or $audit.blockers -ne 'none') { throw "$($spec.Marker) is not independently bound to the current request and immutable body manifest." }
        }
        if ($runAcks[1] -notmatch '^paper-retire-confirmed;' -or -not (Test-OpenFinalization $runAcks[1])) {
            throw 'Evaluation closure must reuse the prior Open Goal-finalized paper-retire fact.'
        }
        if ($runAcks[2] -notmatch '^paper-retire-confirmed;' -or -not (Test-SupervisorFinalization $runAcks[2])) {
            throw 'Evaluation closure must reuse the prior Supervisor observation-disabled paper-retire fact.'
        }
    }
    elseif ($normalDelivery) {
        if ($paperPhase -ne 'delivered') { throw 'Normal delivery closure must preserve paper phase delivered.' }
        if ($runAcks[0] -notmatch "^delivery-complete; event=$([regex]::Escape($terminalEvent));") {
            throw 'Director normal delivery fact does not match the terminal event.'
        }
        $deliveryMarker = Get-UniqueMarkerFields $dossierText 'DELIVERY-COMPLETE' 'DOSSIER.md'
        foreach ($name in @('id','state','science-goal','paper-goal','build','manifest','genre-audit','science-audit','support','support-sha256','delivery')) {
            if (-not $deliveryMarker.ContainsKey($name) -or [string]::IsNullOrWhiteSpace($deliveryMarker[$name])) {
                throw "DELIVERY-COMPLETE lacks field: $name"
            }
        }
        if ($deliveryMarker.id -ne $terminalEvent -or $deliveryMarker.state -ne 'ready-to-close') {
            throw 'DELIVERY-COMPLETE identity/state does not match the normal terminal event.'
        }
        if ($deliveryMarker.'science-goal' -ne 'completed-confirmed' -or $deliveryMarker.'paper-goal' -ne 'completed-confirmed') {
            throw 'DELIVERY-COMPLETE lacks confirmed Director science/paper Goal finalization.'
        }
        $directorFinalization = Get-Field $dossierText 'Director science finalization ack' 'DOSSIER.md'
        $directorFinalizationFields = Get-SemicolonFields $directorFinalization 'director-science-finalization-ack' 'Director science finalization ack'
        if ($directorFinalizationFields.event -ne $request.id -or $directorFinalizationFields.'goal-finalization' -ne 'completed-confirmed') {
            throw 'Normal delivery closure lacks the Director owner-written post-finalization science ack.'
        }
        $manifestPath = Resolve-RunRelativeFile $deliveryMarker.manifest 'Accepted manifest'
        $genreAuditPath = Resolve-RunRelativeFile $deliveryMarker.'genre-audit' 'Final genre/comprehension audit'
        $scienceAuditPath = Resolve-RunRelativeFile $deliveryMarker.'science-audit' 'Final scientific fidelity audit'
        $supportPath = Resolve-RunRelativeFile $deliveryMarker.support 'Support package'
        $deliveryPath = Resolve-RunRelativeFile $deliveryMarker.delivery 'Delivery manifest'
        $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
        if ($manifest.schemaVersion -notin @(4,5) -or $manifest.state -ne 'accepted' -or [string]::IsNullOrWhiteSpace([string]$manifest.buildId) -or
            ($manifest.schemaVersion -eq 5 -and [string]$manifest.paperOutputMode -ne 'competition-delivery')) {
            throw 'Normal delivery closure requires an accepted competition-delivery manifest with buildId; body-evaluation can never close delivered.'
        }
        if ($null -eq $manifest.prewrite -or $null -eq $manifest.sourcebook) { throw 'Normal delivery closure requires the accepted PAPER_SOURCEBOOK/PREWRITE basis.' }
        if ([string]$manifest.sourcebook.path -ne $sourcebookPath.Replace('\','/') -or [string]$manifest.sourcebook.handoffCommit -ne $sourcebookCommit -or [string]$manifest.sourcebook.sourcebookBlob -ne $sourcebookBlob) { throw 'Accepted manifest is not bound to the current PAPER_SOURCEBOOK.' }
        $expectedManifestBasis = [ordered]@{
            path = $prewritePath.Replace('\','/')
            freezeMode = $request.'freeze-mode'
            scientificCutIdVersionBasis = $request.'scientific-basis'
            scientificCutPath = $request.'scientific-cut'.Replace('\','/')
            scientificFreezeCommit = $scientificCommit
            scientificCutBlob = $scientificCutBlob
            prewriteIdVersion = $prewriteId
            prewriteCommit = $prewriteCommit
            prewriteBlob = $prewriteBlob
        }
        foreach ($basisField in $expectedManifestBasis.Keys) {
            $actual = [string]$manifest.prewrite.$basisField
            if ($basisField -in @('path','scientificCutPath')) { $actual = $actual.Replace('\','/') }
            if ($actual -ne [string]$expectedManifestBasis[$basisField]) {
                throw "Accepted manifest is not bound to the current double-gate basis: $basisField"
            }
        }
        if ($deliveryMarker.build -ne [string]$manifest.buildId) {
            throw 'DELIVERY-COMPLETE build does not match the accepted manifest.'
        }
        $supportHash = (Get-FileHash -LiteralPath $supportPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($deliveryMarker.'support-sha256'.ToLowerInvariant() -ne $supportHash) {
            throw 'DELIVERY-COMPLETE support SHA256 does not match the support package.'
        }
        $deliveryText = Get-Content -LiteralPath $deliveryPath -Raw
        if ($deliveryText -notmatch [regex]::Escape([string]$manifest.buildId) -or $deliveryText -notmatch [regex]::Escape($supportHash)) {
            throw 'Delivery manifest does not bind the accepted build and support SHA256.'
        }
        foreach ($spec in @(
            @{ Path=$genreAuditPath; Marker='PAPER-GENRE-AUDIT'; Owner='Genre-Comprehension-Auditor' },
            @{ Path=$scienceAuditPath; Marker='PAPER-SCIENCE-AUDIT'; Owner='Scientific-Fidelity-Auditor' }
        )) {
            $auditFields = Get-UniqueMarkerFields (Get-Content -LiteralPath $spec.Path -Raw) $spec.Marker $spec.Marker
            foreach ($name in @('owner','build','state','blockers')) { if (-not $auditFields.ContainsKey($name)) { throw "$($spec.Marker) lacks field: $name" } }
            if ($auditFields.owner -ne $spec.Owner -or $auditFields.build -ne [string]$manifest.buildId -or $auditFields.state -ne 'complete' -or $auditFields.blockers -ne 'none') { throw "$($spec.Marker) is not complete/no-blocker for the accepted build." }
        }
        if ($runAcks[1] -notmatch '^paper-retire-confirmed;' -or -not (Test-OpenFinalization $runAcks[1])) {
            throw 'Normal delivery closure must reuse the prior Open Goal-finalized paper-retire fact.'
        }
        if ($runAcks[2] -notmatch '^paper-retire-confirmed;' -or -not (Test-SupervisorFinalization $runAcks[2])) {
            throw 'Normal delivery closure must reuse the prior Supervisor observation-disabled paper-retire fact.'
        }
    }
    for ($i=0; $i -lt $ownerSurfaces.Count; $i++) {
        $runAck = $runAcks[$i]
        if ($runAck -notmatch [regex]::Escape($terminalEvent)) {
            throw "$($ownerSurfaces[$i].Name) terminal fact does not reference the stable terminal event."
        }
        $ownerAck = Get-Field $ownerSurfaces[$i].Text 'external-stop-ack' $ownerSurfaces[$i].Name
        if (-not $normalDelivery -and -not $normalEvaluation) {
            if ($runAck -notmatch '^external-stop-ack;' -or $ownerAck -notmatch '^external-stop-ack;') {
                throw "$($ownerSurfaces[$i].Name) cutoff terminal fact and owner field must both begin with the literal external-stop-ack prefix."
            }
        }
        if ($runAck -match '^external-stop-ack;' -and $runAck -ne $ownerAck) {
            throw "$($ownerSurfaces[$i].Name) RUN terminal ack does not equal the owner-written ack."
        }
        if ($runAck -match '^external-stop-ack;') {
            $externalFields = Get-SemicolonFields $runAck 'external-stop-ack' "$($ownerSurfaces[$i].Name) external-stop ack"
            $startupControlFact = if ($i -eq 0) {
                if ($controlText) { Get-Field $controlText 'Director science authorization、owner 回执与读题前次序' 'CONTROL' } else { '' }
            } elseif ($i -eq 1) {
                if ($controlText) { Get-Field $controlText 'Open science authorization 投递与 owner 回执路由' 'CONTROL' } else { '' }
            } else { '' }
            $validFinalization = if ($i -eq 2) {
                Test-SupervisorFinalization $runAck
            } else {
                (Test-OpenFinalization $runAck) -or (Test-StartupNoGoalFinalization $runAck $startupControlFact)
            }
            if ($externalFields.event -ne $terminalEvent -or -not $validFinalization) {
                throw "$($ownerSurfaces[$i].Name) external-stop ack lacks the current cutoff identity or its required finalization confirmation."
            }
        }
        if ($i -gt 0 -and $runAck -match '^paper-retire-confirmed;') {
            $retireField = Get-Field $ownerSurfaces[$i].Text 'paper-science-retire delta 或 ack' $ownerSurfaces[$i].Name
            if ($retireField -notmatch '^paper-science-retire-ack;') {
                throw "$($ownerSurfaces[$i].Name) paper-retire terminal reference lacks an owner-written retire ack."
            }
            if ($normalDelivery -or $normalEvaluation) {
                $retireEventMatch = [regex]::Match($runAck, '(?:^|;\s*)retire-event=([^;]+)')
                if (-not $retireEventMatch.Success) { throw "$($ownerSurfaces[$i].Name) normal delivery fact lacks retire-event." }
                $retireEvent = $retireEventMatch.Groups[1].Value.Trim()
                if ($retireField -notmatch "^paper-science-retire-ack; event=$([regex]::Escape($retireEvent));") {
                    throw "$($ownerSurfaces[$i].Name) normal delivery fact does not match its owner-written retire event."
                }
                $validRetireFinalization = if ($i -eq 2) { Test-SupervisorFinalization $retireField } else { Test-OpenFinalization $retireField }
                if (-not $validRetireFinalization) {
                    throw "$($ownerSurfaces[$i].Name) owner-written retire ack lacks its required finalization confirmation."
                }
                $responsibility = Get-Field $ownerSurfaces[$i].Text 'Run 级科学责任' $ownerSurfaces[$i].Name
                if ($responsibility -ne "paper-retired; event=$retireEvent") {
                    throw "$($ownerSurfaces[$i].Name) normal delivery fact is not bound to the current retired responsibility."
                }
            }
        }
    }
}

Write-Output "Run structural boundary check passed: status=$status; identity/routes, owner surfaces, authorization boundary, Campaign lifecycle text, times, isolation, Git ancestry, and optional external CONTROL verified. No ordinary transport parser or dynamic Goal mirror is present. This does not prove create/get/update_goal, automatic continuation, follow-up steering, resume delivery, role adherence, scientific validity, or paper quality."
