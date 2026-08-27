param(
    [string]$Profile = 'competition/cumcm-2026/submission-profile.json',
    [string]$BuildManifest = 'outputs/current-build.json',
    [string]$Output = 'outputs/support-materials.zip'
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

function Resolve-InRun([string]$Path, [string]$Label, [switch]$MustExist) {
    $full = if ([IO.Path]::IsPathFullyQualified($Path)) { [IO.Path]::GetFullPath($Path) } else { [IO.Path]::GetFullPath((Join-Path $runRoot $Path)) }
    $rel = [IO.Path]::GetRelativePath($runRoot, $full)
    if ([IO.Path]::IsPathFullyQualified($rel) -or $rel -eq '..' -or $rel.StartsWith("..$([IO.Path]::DirectorySeparatorChar)")) { throw "$Label escapes Run root: $full" }
    Assert-NoReparsePath $full $Label
    if ($MustExist -and -not (Test-Path -LiteralPath $full -PathType Leaf)) { throw "$Label is missing: $full" }
    return $full
}

$currentBuildPath = Resolve-InRun $BuildManifest 'Accepted build manifest' -MustExist
$currentBuild = Get-Content -Raw -LiteralPath $currentBuildPath | ConvertFrom-Json
if ([string]$currentBuild.paperOutputMode -eq 'body-evaluation' -or $currentBuild.state -eq 'evaluated-structure') {
    throw 'Support packaging refuses a body-evaluation manifest; run competition-delivery explicitly.'
}
if ($currentBuild.schemaVersion -notin @(4,5) -or $currentBuild.state -ne 'accepted' -or -not $currentBuild.buildId -or
    ($currentBuild.schemaVersion -eq 5 -and [string]$currentBuild.paperOutputMode -ne 'competition-delivery')) {
    throw 'Support packaging requires an accepted competition-delivery double-gate current build manifest.'
}
$manifestProfile = [string]$currentBuild.submissionProfile
if ($PSBoundParameters.ContainsKey('Profile') -and $Profile.Replace('\','/') -ne $manifestProfile.Replace('\','/')) {
    throw 'Requested packaging profile differs from the profile bound into the accepted build.'
}
$profilePath = Resolve-InRun $manifestProfile 'Accepted submission profile' -MustExist
$rules = Get-Content -Raw -LiteralPath $profilePath | ConvertFrom-Json
& (Join-Path $PSScriptRoot 'check_submission.ps1') -BuildManifest $currentBuildPath
if ($LASTEXITCODE -ne 0) { throw 'Accepted submission recheck failed; support package was not created.' }
$confirmedBuild = Get-Content -Raw -LiteralPath $currentBuildPath | ConvertFrom-Json
if ($confirmedBuild.state -ne 'accepted' -or $confirmedBuild.buildId -ne $currentBuild.buildId) {
    throw 'Current build changed during packaging; support package was not created.'
}
$manifestPath = Resolve-InRun $rules.support.requiredManifest 'Support manifest' -MustExist
$outputPath = Resolve-InRun $Output 'Support package output'
$outputParent = Split-Path -Parent $outputPath
if (-not (Test-Path -LiteralPath $outputParent -PathType Container)) { New-Item -ItemType Directory -Path $outputParent | Out-Null }

$entries = @()
foreach ($line in (Get-Content -LiteralPath $manifestPath)) {
    if ($line -notmatch '^\s*-\s+\S') { continue }
    $relative = ($line -replace '^\s*-\s+','').Trim().Trim('`').Replace('\','/')
    if ($relative -match '[*?]') { throw "Manifest entries cannot use wildcards: $relative" }
    $sourcePath = if ($relative -eq ([string]$rules.support.requiredAiDetailPdf).Replace('\','/')) { [string]$currentBuild.aiUsagePdf } else { $relative }
    $entries += [pscustomobject]@{ Relative = $relative; Full = (Resolve-InRun $sourcePath 'Support file' -MustExist) }
}
if ($entries.Count -eq 0) { throw 'Support manifest contains no files.' }
if (@($entries.Relative | Group-Object | Where-Object Count -gt 1).Count -gt 0) { throw 'Support manifest contains duplicate paths.' }
if (-not ($entries.Relative -contains ([string]$rules.support.requiredAiDetailPdf).Replace('\','/'))) { throw 'Support manifest does not include the required AI detail PDF.' }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$tempPath = "$outputPath.partial-$([guid]::NewGuid().ToString('N'))"
try {
    $stream = [IO.File]::Open($tempPath, [IO.FileMode]::CreateNew)
    try {
        $archive = [IO.Compression.ZipArchive]::new($stream, [IO.Compression.ZipArchiveMode]::Create, $false)
        try {
            foreach ($entry in $entries) {
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $entry.Full, $entry.Relative, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
            }
        }
        finally { $archive.Dispose() }
    }
    finally { $stream.Dispose() }
    if ((Get-Item -LiteralPath $tempPath).Length -gt [int64]$rules.support.maxBytes) { throw 'Support archive exceeds the configured byte limit.' }
    Move-Item -LiteralPath $tempPath -Destination $outputPath -Force
}
finally {
    if (Test-Path -LiteralPath $tempPath -PathType Leaf) { Remove-Item -LiteralPath $tempPath -Force }
}

Write-Output "SUPPORT_ARCHIVE=$outputPath"
Write-Output "SUPPORT_FILE_COUNT=$($entries.Count)"
Write-Output "SOURCE_BUILD_ID=$($currentBuild.buildId)"
Write-Output 'BOUNDARY=Archive creation proves only that the accepted current build was rechecked and its listed regular files were packaged within the configured size. It does not verify support-material completeness, scientific reproducibility, real identity absence, AI-disclosure consistency, external-asset licenses, secret absence, or later competition compliance.'
