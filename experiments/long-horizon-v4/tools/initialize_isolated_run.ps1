param(
    [Parameter(Mandatory = $true)]
    [string]$Destination,

    [Parameter(Mandatory = $true)]
    [string[]]$OfficialInputPaths,

    [Parameter(Mandatory = $true)]
    [string]$CandidateSourceLabel,

    [string]$CandidateRoot = (Join-Path $PSScriptRoot '..\candidate'),

    [string]$ControlDestination,

    [switch]$ExistingProjectlessRoot
)

$ErrorActionPreference = 'Stop'

$candidate = (Resolve-Path -LiteralPath $CandidateRoot).Path
$sourceRepo = (git -C $candidate rev-parse --show-toplevel 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or -not $sourceRepo) {
    throw 'CandidateRoot is not inside a Git repository.'
}

$sourceCommit = (git -C $sourceRepo rev-parse HEAD).Trim()
$candidateRelative = [IO.Path]::GetRelativePath($sourceRepo, $candidate)
$candidateGitPath = $candidateRelative.Replace('\', '/')
$candidateStatus = @(git -C $sourceRepo status --porcelain -- $candidateRelative)
if ($candidateStatus.Count -gt 0) {
    throw "Candidate subtree must be clean before isolation: $($candidateStatus -join '; ')"
}

$destinationFull = [IO.Path]::GetFullPath($Destination)
$destinationExists = Test-Path -LiteralPath $destinationFull
if ($ExistingProjectlessRoot) {
    if (-not $destinationExists -or -not (Test-Path -LiteralPath $destinationFull -PathType Container)) {
        throw "ExistingProjectlessRoot requires an existing directory: $destinationFull"
    }
    $destinationItem = Get-Item -LiteralPath $destinationFull -Force
    if ($destinationItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Existing projectless root itself cannot be a reparse point: $destinationFull"
    }
    $existingEntries = @(Get-ChildItem -LiteralPath $destinationFull -Force)
    $existingNames = @($existingEntries | ForEach-Object Name | Sort-Object)
    if ($existingNames.Count -ne 2 -or $existingNames[0] -ne 'outputs' -or $existingNames[1] -ne 'work') {
        throw 'Existing projectless root must contain exactly the two product-created host directories: outputs and work.'
    }
    foreach ($entry in $existingEntries) {
        if (-not $entry.PSIsContainer -or ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Existing projectless root entry must be a normal directory: $($entry.FullName)"
        }
        if (@(Get-ChildItem -LiteralPath $entry.FullName -Force).Count -gt 0) {
            throw "Existing projectless root host directory is not empty: $($entry.FullName)"
        }
    }
    $existingGitRoot = (git -C $destinationFull rev-parse --show-toplevel 2>$null)
    if ($LASTEXITCODE -eq 0 -and $existingGitRoot) {
        throw "Existing projectless root is already inside a Git worktree: $existingGitRoot"
    }
}
elseif ($destinationExists) {
    throw "Destination already exists: $destinationFull"
}

$controlDestinationFull = $null
$controlTemplateText = $null
if ($ControlDestination) {
    if (-not [IO.Path]::IsPathFullyQualified($ControlDestination)) {
        throw "ControlDestination is not absolute: $ControlDestination"
    }
    $controlDestinationFull = [IO.Path]::GetFullPath($ControlDestination)
    if (Test-Path -LiteralPath $controlDestinationFull) {
        throw "ControlDestination already exists: $controlDestinationFull"
    }
    $relativeControl = [IO.Path]::GetRelativePath($destinationFull, $controlDestinationFull)
    if (-not [IO.Path]::IsPathFullyQualified($relativeControl) -and
        $relativeControl -ne '..' -and
        -not $relativeControl.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw 'ControlDestination must remain outside the isolated scientific Run root.'
    }
    $controlTemplateRelative = 'experiments/long-horizon-v4/CONTROL_TEMPLATE.md'
    git -C $sourceRepo cat-file -e "$sourceCommit`:$controlTemplateRelative" 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Private control template is not tracked in source commit: $sourceCommit`:$controlTemplateRelative"
    }
    $controlTemplateText = @(git -C $sourceRepo show "$sourceCommit`:$controlTemplateRelative") -join "`n"
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($controlTemplateText)) {
        throw 'Failed to read the private control template from the fixed source commit.'
    }
}

$inputItems = foreach ($inputPath in $OfficialInputPaths) {
    if (-not [IO.Path]::IsPathFullyQualified($inputPath)) {
        throw "Official input path is not absolute: $inputPath"
    }
    Get-Item -LiteralPath $inputPath -ErrorAction Stop
}
if (@($inputItems).Count -eq 0) {
    throw 'At least one official input path is required.'
}

$archivePath = Join-Path ([IO.Path]::GetTempPath()) ("math-model-candidate-$([guid]::NewGuid().ToString('N')).zip")
try {
    git -C $sourceRepo cat-file -e "$sourceCommit`:$candidateGitPath" 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "Candidate subtree does not exist in source commit: $sourceCommit`:$candidateGitPath"
    }
    git -C $sourceRepo archive --format=zip --output=$archivePath "$sourceCommit`:$candidateGitPath"
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $archivePath -PathType Leaf)) {
        throw 'Failed to export the tracked candidate subtree from the source commit.'
    }
    if (-not $destinationExists) {
        New-Item -ItemType Directory -Path $destinationFull | Out-Null
    }
    Expand-Archive -LiteralPath $archivePath -DestinationPath $destinationFull
}
finally {
    if (Test-Path -LiteralPath $archivePath) {
        Remove-Item -LiteralPath $archivePath -Force -ErrorAction Stop
    }
}

$reparseItems = @(Get-ChildItem -LiteralPath $destinationFull -Recurse -Force | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint })
if ($reparseItems.Count -gt 0) {
    throw "Reparse point is not allowed in isolated candidate export: $($reparseItems[0].FullName)"
}

foreach ($forbidden in @('BUILD.md', 'GAP_MATRIX.md', 'EVALUATION.md', 'reviews')) {
    if (Test-Path -LiteralPath (Join-Path $destinationFull $forbidden)) {
        throw "Development or evaluation material entered isolated Run: $forbidden"
    }
}

# Preserve the project-owned master under competition/ and create ordinary
# editable Run work copies. Paper roles must never write back to the master.
$masterRoot = Join-Path $destinationFull 'competition\cumcm-2026\template'
foreach ($relativeMaster in @(
    'paper\main.tex',
    'paper\abstract.tex',
    'paper\body.tex',
    'paper\disclosure.tex',
    'paper\references.bib',
    'support\ai-usage.tex',
    'support\FILELIST.md'
)) {
    $masterPath = Join-Path $masterRoot $relativeMaster
    if (-not (Test-Path -LiteralPath $masterPath -PathType Leaf)) {
        throw "Missing project-owned paper master asset: $relativeMaster"
    }
    $workPath = Join-Path $destinationFull $relativeMaster
    $workParent = Split-Path -Parent $workPath
    if (-not (Test-Path -LiteralPath $workParent -PathType Container)) {
        New-Item -ItemType Directory -Path $workParent | Out-Null
    }
    Copy-Item -LiteralPath $masterPath -Destination $workPath -Force
}
$officialFormatAsset = Join-Path $destinationFull 'competition\cumcm-2026\official\format2025.doc'
if (-not (Test-Path -LiteralPath $officialFormatAsset -PathType Leaf)) {
    throw 'Missing retained official 2025 Word format asset.'
}
(Get-Item -LiteralPath $officialFormatAsset -Force).IsReadOnly = $true

git -C $destinationFull init --initial-branch=main | Out-Null
git -C $destinationFull config user.name 'Run Initializer'
git -C $destinationFull config user.email 'run-initializer@invalid.local'
$excludePath = Join-Path $destinationFull '.git\info\exclude'
$excludeText = @'
# Run-local reproducible dependencies and temporary outputs; not research memory.
/outputs/
node_modules/
__pycache__/
*.py[cod]
.cache/
.pytest_cache/
render-cache/
.render-cache/
*.tmp
*.partial
*.part
'@
[IO.File]::WriteAllText($excludePath, $excludeText + "`n", (New-Object Text.UTF8Encoding($false)))
$baselinePaths = @('.codex', 'AGENTS.md', 'STARTUP.md', 'DOSSIER.md', 'LIFECYCLE_EVENTS.md', 'OBSERVER.md', 'OPEN_RESEARCH_LEAD.md', 'PAPER_PHASE.md', 'RESEARCH_DIRECTOR.md', 'RESEARCH_SUPERVISOR.md', 'RUN.md', 'SCIENTIFIC_CONTRIBUTION_CONTRACT.md', 'SCIENTIFIC_EVENT_OWNERSHIP.md', 'STEWARD.md', 'TRACE.md', 'competition', 'contributions', 'open', 'paper', 'support', 'supervision', 'modules', 'skills', 'tools')
git -C $destinationFull add -- $baselinePaths
git -C $destinationFull commit -m 'baseline: import isolated modeling candidate' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Failed to create isolated template baseline.' }
$baselineCommit = (git -C $destinationFull rev-parse HEAD).Trim()

$runPath = Join-Path $destinationFull 'RUN.md'
$runText = [IO.File]::ReadAllText($runPath)
$runText = $runText.Replace('{{CANDIDATE_SOURCE}}', $CandidateSourceLabel)
$runText = $runText.Replace('{{CANDIDATE_SOURCE_COMMIT}}', $sourceCommit)
$runText = $runText.Replace('{{RUN_TEMPLATE_BASELINE_COMMIT}}', $baselineCommit)
[IO.File]::WriteAllText($runPath, $runText, (New-Object Text.UTF8Encoding($false)))

$officialRoot = Join-Path $destinationFull 'inputs\official'
New-Item -ItemType Directory -Path $officialRoot | Out-Null
foreach ($inputItem in $inputItems) {
    $target = Join-Path $officialRoot $inputItem.Name
    if (Test-Path -LiteralPath $target) {
        throw "Official input name collision: $target"
    }
    Copy-Item -LiteralPath $inputItem.FullName -Destination $target -Recurse
}

git -C $destinationFull add -- 'RUN.md' 'inputs'
git -C $destinationFull commit -m 'initialize: record candidate provenance and official inputs' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Failed to commit candidate provenance and official inputs.' }
$importCommit = (git -C $destinationFull rev-parse HEAD).Trim()

if ($controlDestinationFull) {
    $controlParent = Split-Path -Parent $controlDestinationFull
    if (-not (Test-Path -LiteralPath $controlParent -PathType Container)) {
        New-Item -ItemType Directory -Path $controlParent | Out-Null
    }
    [IO.File]::WriteAllText($controlDestinationFull, $controlTemplateText + "`n", (New-Object Text.UTF8Encoding($false)))
}

Write-Output "DESTINATION=$destinationFull"
Write-Output "CANDIDATE_SOURCE_COMMIT=$sourceCommit"
Write-Output "RUN_TEMPLATE_BASELINE_COMMIT=$baselineCommit"
Write-Output "IMPORT_COMMIT=$importCommit"
Write-Output "PROJECTLESS_ROOT_MODE=$($ExistingProjectlessRoot.IsPresent)"
Write-Output 'PREFLIGHT_REQUIRED=Invoke tools/check_run.ps1 -ControlPath <absolute external CONTROL path>; record that exact command, path, and pass. Omitting -ControlPath is not a valid preflight.'
Write-Output "RUN_LOCAL_EXCLUDES=$excludePath"
if ($controlDestinationFull) {
    Write-Output "PRIVATE_CONTROL=$controlDestinationFull"
}
$heartbeatPrompt = "Run lifecycle and bounded Campaign-liveness heartbeat. CONTROL=$controlDestinationFull ; SCIENTIFIC_ROOT=$destinationFull ; STEWARD=$destinationFull\STEWARD.md . Read CONTROL and STEWARD each wake and derive every resume role/CURRENT/Skill route only from SCIENTIFIC_ROOT, never from a projectless host root. Before matching STARTUP-ABSORB is recorded after all three science-start successes, return startup-handoff-pending only: do not infer bootstrap failure, write RUN/CONTROL, contact owners, or delete this automation. After handoff, perform only the lifecycle or one-time campaign-resume action authorized there. Inspect only product thread status for liveness; never read scientific artifacts, turn content, Goal content, or ordinary science-message state."
Write-Output 'HEARTBEAT_PROMPT_BEGIN'
Write-Output $heartbeatPrompt
Write-Output 'HEARTBEAT_PROMPT_END'
Write-Output "NEXT=Follow $destinationFull\STARTUP.md. Require and route the dedicated no-science Campaign Goal product qualification; instantiate RUN/CONTROL and pass paused preflight; create the unique heartbeat and product-view its target/full Prompt, but keep every heartbeat wake startup-handoff-pending/no-op until matching STARTUP-ABSORB; send literal science-authorized control events to Open, Supervisor, and Director and locate all three idle-return acks; execute one start-release from a single DateTimeOffset T0, writing RUN T0/+48h/+70h/+72h and CONTROL T0/+3h/+8h plus active/running; immediately run the non-template $destinationFull\tools\check_run.ps1 -ControlPath <absolute external CONTROL path> and record its raw result; only PASS may release the first science-start. A pre-first-start FAIL must be explicitly published by design control as bootstrap-abort, never inferred by heartbeat or fill-and-continue. After PASS send science-start with $destinationFull\skills\run-science-campaign\SKILL.md to Open, Supervisor, and Director in order, record each product result in CONTROL, Director last; then send existing STARTUP-ABSORB to Steward and wait for success before yielding startup control. Any start/T0 failure after first start uses owner-first post-T0 external-stop before global closed. Do not treat checker output as Goal product evidence or scientific evidence."
