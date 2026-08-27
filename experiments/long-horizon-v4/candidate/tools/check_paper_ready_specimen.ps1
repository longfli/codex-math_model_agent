[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string]$RunRoot,
    [Parameter(Mandatory = $true)] [ValidatePattern('^[0-9a-fA-F]{40}$')] [string]$HandoffCommit,
    [Parameter(Mandatory = $true)] [string]$Sourcebook
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path -LiteralPath $RunRoot -ErrorAction Stop).Path.TrimEnd('\', '/')
$gitRoot = (& git -C $root rev-parse --show-toplevel 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($gitRoot)) { throw 'Run root is not a Git worktree.' }
$resolvedGitRoot = (Resolve-Path -LiteralPath $gitRoot -ErrorAction Stop).Path.TrimEnd('\', '/')
if (-not $root.Equals($resolvedGitRoot, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'RunRoot must be the Git worktree root.' }
$commit = (& git -C $root rev-parse "$HandoffCommit`^{commit}" 2>&1 | Out-String).Trim()
if ($LASTEXITCODE -ne 0 -or $commit -notmatch '^[0-9a-f]{40}$') { throw 'HandoffCommit is not readable.' }

function Normalize-RunRelative([string]$Path, [string]$Label) {
    $relative = $Path.Trim().Replace('\', '/').TrimStart(@('.', '/'))
    if ([string]::IsNullOrWhiteSpace($relative) -or [IO.Path]::IsPathFullyQualified($relative) -or
        $relative -match '(^|/)\.\.(/|$)' -or $relative -match '(^|/)\.git(/|$)') {
        throw "$Label is not a safe Run-relative path: $Path"
    }
    return $relative
}

function Get-CommitText([string]$Relative, [string]$Label) {
    $text = (& git -C $root show "$commit`:$Relative" 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0) { throw "$Label is absent from handoff commit: $Relative" }
    return $text
}

$sourcebookRelative = Normalize-RunRelative $Sourcebook 'Sourcebook'
$sourcebookText = Get-CommitText $sourcebookRelative 'Sourcebook'
$authorMatches = [regex]::Matches($sourcebookText, '(?m)^ADOPTED-AUTHOR-ROUTE\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*\|\s*blob=([0-9a-fA-F]{40})\s*$')
if ($authorMatches.Count -eq 0) { throw 'Sourcebook has no ADOPTED-AUTHOR-ROUTE.' }

$capitalMatches = [regex]::Matches($sourcebookText, '(?m)^HANDOFF-CAPITAL-ROUTE\s*\|\s*owner=(Director|Open|Supervisor)\s*\|\s*route=([^|\r\n]+?)\s*\|\s*blob=([0-9a-fA-F]{40})\s*$')
if ($capitalMatches.Count -ne 3) { throw 'Sourcebook must bind exactly three HANDOFF-CAPITAL-ROUTE entries.' }
$expectedCapitalRoutes = @{
    Director = 'DOSSIER.md'
    Open = 'open/CURRENT.md'
    Supervisor = 'supervision/CURRENT.md'
}
$capitalOwners = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

$closure = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
$queue = [System.Collections.Generic.Queue[string]]::new()
$queue.Enqueue($sourcebookRelative)
foreach ($match in $authorMatches) {
    $route = Normalize-RunRelative $match.Groups[2].Value 'Adopted author route'
    $blob = (& git -C $root rev-parse "$commit`:$route" 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $blob -ne $match.Groups[3].Value.ToLowerInvariant()) { throw "Adopted author route/blob mismatch: $route" }
    $queue.Enqueue($route)
}
foreach ($match in $capitalMatches) {
    $owner = $match.Groups[1].Value
    if (-not $capitalOwners.Add($owner)) { throw "Duplicate handoff capital owner: $owner" }
    $route = Normalize-RunRelative $match.Groups[2].Value 'Handoff capital route'
    if ($route -ne $expectedCapitalRoutes[$owner]) { throw "Handoff capital route is not the owner current surface: $owner -> $route" }
    $blob = (& git -C $root rev-parse "$commit`:$route" 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or $blob -ne $match.Groups[3].Value.ToLowerInvariant()) { throw "Handoff capital route/blob mismatch: $route" }
}

while ($queue.Count -gt 0) {
    $relative = $queue.Dequeue()
    if (-not $closure.Add($relative)) { continue }
    & git -C $root cat-file -e "$commit`:$relative" 2>$null
    if ($LASTEXITCODE -ne 0) { throw "Closure route is absent from handoff commit: $relative" }
    if ($relative -notmatch '(?i)\.(md|txt|py|ps1|r|jl|m|json|toml|ya?ml|csv|tex)$') { continue }
    $text = Get-CommitText $relative 'Closure object'
    if ($text -match '(?i)(?<![A-Za-z0-9_])[A-Za-z]:[\\/]') { throw "Closure object contains a machine-local absolute path: $relative" }
    if ($relative -match '(?i)\.(md|txt)$') {
        foreach ($match in [regex]::Matches($text, '(?m)^RECOVERABLE-SCIENCE-ROUTE\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?)\s*$')) {
            $queue.Enqueue((Normalize-RunRelative $match.Groups[2].Value 'Transitive recoverable route'))
        }
    }
}

$reproductionMatches = [regex]::Matches($sourcebookText, '(?m)^REPRODUCE-FROM-OFFICIAL-INPUTS\s*\|\s*id=([^|\r\n]+?)\s*\|\s*route=([^|\r\n]+?\.ps1)\s*$')
if ($reproductionMatches.Count -eq 0) { throw 'Sourcebook has no REPRODUCE-FROM-OFFICIAL-INPUTS entry.' }
$reproductionEntries = [System.Collections.Generic.List[object]]::new()
$reproductionIds = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
foreach ($match in $reproductionMatches) {
    $id = $match.Groups[1].Value.Trim()
    if ([string]::IsNullOrWhiteSpace($id) -or -not $reproductionIds.Add($id)) { throw "Duplicate or empty reproduction id: $id" }
    $route = Normalize-RunRelative $match.Groups[2].Value 'Official-input reproduction entry'
    $null = Get-CommitText $route 'Official-input reproduction entry'
    $reproductionEntries.Add([pscustomobject]@{ Id = $id; Route = $route })
}

$tempParent = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\', '/')
$tempWorktree = Join-Path $tempParent ('run-specimen-' + [IO.Path]::GetRandomFileName())
$resolvedCandidate = [IO.Path]::GetFullPath($tempWorktree)
if (-not $resolvedCandidate.StartsWith($tempParent + [IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'Temporary worktree escaped the system temporary directory.' }
$worktreeAdded = $false
try {
    & git -C $root worktree add --detach $resolvedCandidate $commit
    if ($LASTEXITCODE -ne 0) { throw 'Unable to create isolated specimen checkout.' }
    $worktreeAdded = $true
    foreach ($reproduction in $reproductionEntries) {
        $entry = Join-Path $resolvedCandidate ($reproduction.Route.Replace('/', [IO.Path]::DirectorySeparatorChar))
        $entryOutput = @(& pwsh -NoLogo -NoProfile -File $entry)
        if ($LASTEXITCODE -ne 0) { throw "Official-input reproduction failed: $($reproduction.Route)" }
        $escapedId = [regex]::Escape($reproduction.Id)
        $marker = @($entryOutput | Where-Object { $_ -match "^OFFICIAL-INPUT-REPRODUCTION\s*\|\s*id=$escapedId\s*\|\s*state=pass\s*\|\s*outputs=\S.+$" })
        if ($marker.Count -ne 1) { throw "Official-input reproduction did not emit the required pass marker: $($reproduction.Id)" }
    }
    $dirty = @(& git -C $resolvedCandidate status --porcelain=v1 --untracked-files=all)
    if ($LASTEXITCODE -ne 0) { throw 'Unable to inspect isolated specimen checkout.' }
    if ($dirty.Count -gt 0) { throw "Specimen rebuild is not deterministic/clean: $($dirty -join ', ')" }
}
finally {
    if ($worktreeAdded -and (Test-Path -LiteralPath $resolvedCandidate -PathType Container)) {
        $resolvedForRemoval = (Resolve-Path -LiteralPath $resolvedCandidate -ErrorAction Stop).Path
        if (-not $resolvedForRemoval.StartsWith($tempParent + [IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'Refusing to remove a temporary worktree outside the system temporary directory.' }
        & git -C $root worktree remove --force $resolvedForRemoval
        if ($LASTEXITCODE -ne 0) { throw "Unable to remove isolated specimen checkout: $resolvedForRemoval" }
    }
}

Write-Output "SPECIMEN_COMMIT=$commit"
Write-Output "SOURCEBOOK=$sourcebookRelative"
Write-Output "CLOSURE_FILES=$($closure.Count)"
Write-Output "OFFICIAL_INPUT_REPRODUCTIONS=$($reproductionEntries.Count)"
Write-Output 'BOUNDARY=Transitive route, location independence and deterministic official-input reproduction were executed; scientific correctness and modeling quality remain content judgments.'
