param(
    [string]$MainTex = 'paper/main.tex',
    [string]$BodyTex = 'paper/body.tex',
    [string]$RunRoot,
    [switch]$Template
)

$ErrorActionPreference = 'Stop'
$runRoot = if ([string]::IsNullOrWhiteSpace($RunRoot)) {
    [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
} else {
    [IO.Path]::GetFullPath($RunRoot)
}

function Resolve-InRun([string]$Path, [string]$Label) {
    $full = if ([IO.Path]::IsPathFullyQualified($Path)) {
        [IO.Path]::GetFullPath($Path)
    } else {
        [IO.Path]::GetFullPath((Join-Path $runRoot $Path))
    }
    $relative = [IO.Path]::GetRelativePath($runRoot, $full)
    if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw "$Label escapes the Run root: $full"
    }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { throw "$Label does not exist: $full" }
    return $full
}

function Remove-LaTexComments([string]$Text) {
    return [regex]::Replace($Text, '(?m)(?<!\\)%.*$', '')
}

$main = Resolve-InRun $MainTex 'Main TeX'
$body = Resolve-InRun $BodyTex 'Body TeX'
$paperRoot = Split-Path -Parent $main
$mainText = Remove-LaTexComments (Get-Content -Raw -LiteralPath $main)
$bodyText = Remove-LaTexComments (Get-Content -Raw -LiteralPath $body)

if ($mainText -match '\\(?:sub)*section\*?\s*\{') {
    throw 'paper/main.tex must remain the sole compile root and may not contain manuscript sections.'
}
if ($bodyText -match '\\(?:sub)*section\*?\s*\{') {
    throw 'paper/body.tex is a module list, not a manuscript source file.'
}

$activeLines = @($bodyText -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$routes = [Collections.Generic.List[string]]::new()
foreach ($line in $activeLines) {
    $match = [regex]::Match($line, '^\\input\{(sections/[A-Za-z0-9._-]+)\}$')
    if (-not $match.Success) {
        throw "paper/body.tex may contain only one section-module input per active line: $line"
    }
    $route = $match.Groups[1].Value
    if ($route -match '/_TEMPLATE(?:/|$)') { throw 'A section template cannot enter canonical body.tex.' }
    if ($routes.Contains($route)) { throw "Duplicate section module in paper/body.tex: $route" }
    $routes.Add($route)
}

if (-not $Template -and $routes.Count -eq 0) {
    throw 'Formal paper construction requires at least one paper/sections/*.tex module.'
}

foreach ($route in $routes) {
    $routeFile = if ([IO.Path]::GetExtension($route)) { $route } else { "$route.tex" }
    $sectionPath = [IO.Path]::GetFullPath((Join-Path $paperRoot $routeFile))
    $relative = [IO.Path]::GetRelativePath($runRoot, $sectionPath)
    if ([IO.Path]::IsPathFullyQualified($relative) -or $relative -eq '..' -or $relative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw "Section route escapes the Run root: $routeFile"
    }
    if (-not (Test-Path -LiteralPath $sectionPath -PathType Leaf)) { throw "Section module is missing: $routeFile" }
    $sectionText = Remove-LaTexComments (Get-Content -Raw -LiteralPath $sectionPath)
    if ($sectionText -notmatch '\\section\*?\s*\{') { throw "Section module has no section heading: $routeFile" }
}

Write-Output "Paper modular source structure passed ($($routes.Count) section modules)."
