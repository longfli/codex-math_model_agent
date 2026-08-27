param(
    [Parameter(Mandatory=$true)][string]$Commit,
    [Parameter(Mandatory=$true)][string]$ArtifactPath,
    [switch]$AsText,
    [string]$ExportPath
)

$ErrorActionPreference = 'Stop'
$runRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))

if ($AsText -eq -not [string]::IsNullOrWhiteSpace($ExportPath)) {
    throw 'Choose exactly one output mode: -AsText or -ExportPath.'
}

$resolvedCommit = (& git -C $runRoot rev-parse --verify "$Commit^{commit}" 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or $resolvedCommit -notmatch '^[0-9a-f]{40}$') {
    throw 'Frozen artifact commit is not a readable full Git commit.'
}

$normalizedRoute = $ArtifactPath.Replace('\','/')
if ([IO.Path]::IsPathFullyQualified($ArtifactPath) -or [string]::IsNullOrWhiteSpace($normalizedRoute) -or
    $normalizedRoute -match '(^|/)\.\.(/|$)|(^|/)\.git(/|$)' -or $normalizedRoute.StartsWith('/')) {
    throw 'Frozen artifact path must be a safe Run-relative route outside .git.'
}
$resolvedRoute = [IO.Path]::GetFullPath((Join-Path $runRoot $normalizedRoute))
$relativeRoute = [IO.Path]::GetRelativePath($runRoot, $resolvedRoute).Replace('\','/')
if ([IO.Path]::IsPathFullyQualified($relativeRoute) -or $relativeRoute -eq '..' -or $relativeRoute.StartsWith('../')) {
    throw 'Frozen artifact path escaped the Run root.'
}

$objectSpec = "${resolvedCommit}:$relativeRoute"
$blobType = (& git -C $runRoot cat-file -t $objectSpec 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or $blobType -ne 'blob') {
    throw "Frozen artifact is not a readable blob at the requested commit: $relativeRoute"
}

function Copy-GitBlob([string]$Destination) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = 'git'
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($argument in @('-C',$runRoot,'cat-file','blob',$objectSpec)) { [void]$start.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    if (-not $process.Start()) { throw 'Unable to start Git frozen-blob reader.' }
    try {
        $stream = [IO.File]::Open($Destination,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,[IO.FileShare]::None)
        try { $process.StandardOutput.BaseStream.CopyTo($stream) } finally { $stream.Dispose() }
        $errorText = $process.StandardError.ReadToEnd()
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) { throw "Unable to read frozen artifact blob: $errorText" }
    }
    finally {
        $process.Dispose()
    }
}

$temporary = Join-Path ([IO.Path]::GetTempPath()) ("frozen-artifact-{0}.tmp" -f [guid]::NewGuid().ToString('N'))
try {
    Copy-GitBlob $temporary
    if ($AsText) {
        $strictUtf8 = [Text.UTF8Encoding]::new($false,$true)
        Write-Output ([IO.File]::ReadAllText($temporary,$strictUtf8))
        return
    }

    $resolvedExport = [IO.Path]::GetFullPath((Join-Path $runRoot $ExportPath))
    $outputsRoot = [IO.Path]::GetFullPath((Join-Path $runRoot 'outputs'))
    $exportRelative = [IO.Path]::GetRelativePath($outputsRoot,$resolvedExport)
    if ([IO.Path]::IsPathFullyQualified($exportRelative) -or $exportRelative -eq '..' -or $exportRelative.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) {
        throw 'Binary frozen artifacts may only be exported beneath outputs/.'
    }
    if (Test-Path -LiteralPath $resolvedExport) { throw 'Frozen artifact export already exists; choose a new path.' }
    $exportParent = Split-Path -Parent $resolvedExport
    if (-not (Test-Path -LiteralPath $exportParent)) { New-Item -ItemType Directory -Path $exportParent -Force | Out-Null }
    for ($cursor = Get-Item -LiteralPath $exportParent -Force; $null -ne $cursor; $cursor = $cursor.Parent) {
        if (($cursor.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'Frozen artifact export path contains a reparse point.' }
        if ($cursor.FullName -eq $outputsRoot) { break }
    }
    Move-Item -LiteralPath $temporary -Destination $resolvedExport
    (Get-Item -LiteralPath $resolvedExport -Force).IsReadOnly = $true
    Write-Output $resolvedExport
}
finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
}
