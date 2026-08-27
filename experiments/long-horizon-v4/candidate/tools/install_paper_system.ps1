param(
    [Parameter(Mandatory = $true)]
    [string]$TargetRoot,
    [string]$Manifest = 'paper/PAPER_SYSTEM_PATHS.txt'
)

$ErrorActionPreference = 'Stop'
$sourceRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$target = [IO.Path]::GetFullPath($TargetRoot)
if ($target -eq $sourceRoot) { throw 'Paper-system target must differ from the candidate source root.' }
if (-not (Test-Path -LiteralPath $target -PathType Container)) { throw "Paper-system target does not exist: $target" }

$gitRoot = (& git -C $target rev-parse --show-toplevel 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or [IO.Path]::GetFullPath($gitRoot) -ne $target) {
    throw 'Paper-system target must be the root of an existing Git worktree.'
}
$dirty = @(& git -C $target status --porcelain=v1 --untracked-files=all)
if ($LASTEXITCODE -ne 0 -or $dirty.Count -ne 0) { throw 'Paper-system target worktree must be clean before installation.' }

$manifestPath = if ([IO.Path]::IsPathFullyQualified($Manifest)) {
    [IO.Path]::GetFullPath($Manifest)
} else {
    [IO.Path]::GetFullPath((Join-Path $sourceRoot $Manifest))
}
$manifestRelative = [IO.Path]::GetRelativePath($sourceRoot, $manifestPath)
if ([IO.Path]::IsPathFullyQualified($manifestRelative) -or $manifestRelative -eq '..' -or $manifestRelative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
    throw 'Paper-system manifest escapes the candidate source root.'
}
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Paper-system manifest does not exist: $manifestPath" }

$routes = @(
    Get-Content -LiteralPath $manifestPath |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -and -not $_.StartsWith('#') }
)
if ($routes.Count -eq 0 -or ($routes | Select-Object -Unique).Count -ne $routes.Count) {
    throw 'Paper-system manifest is empty or contains duplicate routes.'
}

foreach ($route in $routes) {
    if ([IO.Path]::IsPathFullyQualified($route) -or $route -match '(^|[\\/])\.\.([\\/]|$)') {
        throw "Paper-system manifest contains an unsafe route: $route"
    }
    $source = [IO.Path]::GetFullPath((Join-Path $sourceRoot $route))
    $destination = [IO.Path]::GetFullPath((Join-Path $target $route))
    $targetRelative = [IO.Path]::GetRelativePath($target, $destination)
    if ([IO.Path]::IsPathFullyQualified($targetRelative) -or $targetRelative -eq '..' -or $targetRelative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw "Paper-system destination escapes target: $route"
    }
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Paper-system source file is missing: $route" }
    $parent = Split-Path -Parent $destination
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    Copy-Item -LiteralPath $source -Destination $destination -Force
}

Write-Output "Installed $($routes.Count) paper-system files into $target. Scientific/specimen artifacts were not copied."
