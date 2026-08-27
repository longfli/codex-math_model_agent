[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string[]]$RequiredModule,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$OutputPath,

    [string]$PythonPath,

    [string]$ProbeScript,

    [switch]$ProbeScriptDeclaredNoSideEffects,

    [string]$RunScript,

    [string[]]$RunScriptArgument = @(),

    [switch]$AllowFallback,

    [string]$FallbackPythonPath,

    [string]$FallbackReason
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Resolve-ExistingPythonFile {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Label)
    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) { throw "$Label must name an existing file: $Path" }
    if ([IO.Path]::GetExtension($resolved) -notin '.exe', '.bat', '.cmd') { throw "$Label must be an executable Python entry point: $Path" }
    return $resolved
}

function Resolve-ExistingPythonScript {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Label)
    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) { throw "$Label must name an existing file: $Path" }
    if ([IO.Path]::GetExtension($resolved) -ne '.py') { throw "$Label must have a .py extension: $Path" }
    return $resolved
}

function Add-Candidate {
    param([System.Collections.Generic.List[string]]$Entries, [string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    try {
        $resolved = Resolve-ExistingPythonFile -Path $Path -Label 'Python candidate'
        if (-not $Entries.Contains($resolved)) { [void]$Entries.Add($resolved) }
    } catch { }
}

function Invoke-ModuleProbe {
    param([Parameter(Mandatory)][string]$Entry, [Parameter(Mandatory)][string[]]$ModuleNames)
    $encodedModules = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($ModuleNames | ConvertTo-Json -Compress -AsArray)))
    $code = @'
import base64, importlib, importlib.metadata, json, sys
modules = json.loads(base64.b64decode(sys.argv[1]).decode("utf-8"))
items = []
for name in modules:
    item = {"name": name, "available": False, "version": None, "error": None}
    try:
        module = importlib.import_module(name)
        version = getattr(module, "__version__", None)
        if version is None:
            try:
                version = importlib.metadata.version(name.split(".")[0])
            except Exception:
                pass
        item.update(available=True, version=str(version) if version is not None else None)
    except Exception as exc:
        item["error"] = f"{type(exc).__name__}: {exc}"
    items.append(item)
print(json.dumps({"entry": sys.executable, "pythonVersion": sys.version, "modules": items}, ensure_ascii=False))
'@
    $stdoutFile = [IO.Path]::GetTempFileName(); $stderrFile = [IO.Path]::GetTempFileName()
    try {
        & $Entry '-c' $code $encodedModules 1> $stdoutFile 2> $stderrFile
        $exitCode = $LASTEXITCODE
        $stdout = [IO.File]::ReadAllText($stdoutFile); $stderr = [IO.File]::ReadAllText($stderrFile)
        $result = [ordered]@{ exitCode = $exitCode; stdout = $stdout; stderr = $stderr; parsed = $null; error = $null }
        if ($exitCode -eq 0) {
            try { $result.parsed = $stdout | ConvertFrom-Json -ErrorAction Stop } catch { $result.error = "Probe output was not JSON: $($_.Exception.Message)" }
        }
        return [pscustomobject]$result
    } finally {
        Remove-Item -LiteralPath $stdoutFile -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $stderrFile -Force -ErrorAction SilentlyContinue
    }
}

function Invoke-OwnerScript {
    param([Parameter(Mandatory)][string]$Entry, [Parameter(Mandatory)][string]$Script, [string[]]$Arguments)
    $stdoutFile = [IO.Path]::GetTempFileName(); $stderrFile = [IO.Path]::GetTempFileName()
    try {
        & $Entry $Script @Arguments 1> $stdoutFile 2> $stderrFile
        return [ordered]@{ script = $Script; scriptSha256 = (Get-FileHash -LiteralPath $Script -Algorithm SHA256).Hash; arguments = @($Arguments); exitCode = $LASTEXITCODE; stdout = [IO.File]::ReadAllText($stdoutFile); stderr = [IO.File]::ReadAllText($stderrFile) }
    } finally {
        Remove-Item -LiteralPath $stdoutFile -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $stderrFile -Force -ErrorAction SilentlyContinue
    }
}

$recordedAt = [DateTimeOffset]::UtcNow.ToString('o')
$outputFull = [IO.Path]::GetFullPath($OutputPath)
$outputParent = Split-Path -Parent $outputFull
if ([string]::IsNullOrWhiteSpace($outputParent) -or -not (Test-Path -LiteralPath $outputParent -PathType Container)) { throw 'OutputPath parent directory must already exist.' }
if (Test-Path -LiteralPath $outputFull) { throw "Refusing to overwrite existing output: $outputFull" }
if ([IO.Path]::GetExtension($outputFull) -ne '.json') { throw 'OutputPath must end in .json.' }

$normalizedModules = @($RequiredModule | ForEach-Object { $_.Trim() } | Select-Object -Unique)
if ($normalizedModules.Count -eq 0 -or ($normalizedModules | Where-Object { $_ -notmatch '^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)*$' })) { throw 'RequiredModule must contain one or more Python module names.' }
if ($ProbeScript -and -not $ProbeScriptDeclaredNoSideEffects) { throw 'ProbeScript requires -ProbeScriptDeclaredNoSideEffects.' }
if ($ProbeScriptDeclaredNoSideEffects -and -not $ProbeScript) { throw 'ProbeScriptDeclaredNoSideEffects requires -ProbeScript.' }
if ($AllowFallback -and -not $FallbackPythonPath) { throw 'AllowFallback requires -FallbackPythonPath.' }
if ($FallbackPythonPath -and -not $AllowFallback) { throw 'FallbackPythonPath requires explicit -AllowFallback.' }
if ($AllowFallback -and [string]::IsNullOrWhiteSpace($FallbackReason)) { throw 'AllowFallback requires a non-empty -FallbackReason describing the scientific limitation.' }
if ($FallbackReason -and -not $AllowFallback) { throw 'FallbackReason is only valid with -AllowFallback.' }

$probePath = if ($ProbeScript) { Resolve-ExistingPythonScript -Path $ProbeScript -Label 'ProbeScript' } else { $null }
$runPath = if ($RunScript) { Resolve-ExistingPythonScript -Path $RunScript -Label 'RunScript' } else { $null }
$fallbackEntry = if ($FallbackPythonPath) { Resolve-ExistingPythonFile -Path $FallbackPythonPath -Label 'FallbackPythonPath' } else { $null }

$normalCandidates = [System.Collections.Generic.List[string]]::new()
if ($PythonPath) {
    $explicitEntry = Resolve-ExistingPythonFile -Path $PythonPath -Label 'PythonPath'
    if (-not $normalCandidates.Contains($explicitEntry)) { [void]$normalCandidates.Add($explicitEntry) }
}
foreach ($commandName in @('python', 'python3')) {
    $commands = Get-Command $commandName -CommandType Application -All -ErrorAction SilentlyContinue
    foreach ($command in $commands) { Add-Candidate -Entries $normalCandidates -Path $command.Source }
}
$pyCommand = Get-Command py -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($pyCommand) {
    try {
        $launcherOutput = & $pyCommand.Source -0p 2>$null
        foreach ($line in $launcherOutput) {
            if ($line -match '([A-Za-z]:\\.+?python(?:\.exe)?)\s*$') { Add-Candidate -Entries $normalCandidates -Path $Matches[1] }
        }
    } catch { }
}
foreach ($environmentName in @('CONDA_PREFIX', 'VIRTUAL_ENV')) {
    $prefix = [Environment]::GetEnvironmentVariable($environmentName)
    if ($prefix) { Add-Candidate -Entries $normalCandidates -Path (Join-Path $prefix 'python.exe') }
}

$attempts = [System.Collections.Generic.List[object]]::new()
$selected = $null
foreach ($entry in $normalCandidates) {
    $attempt = Invoke-ModuleProbe -Entry $entry -ModuleNames $normalizedModules
    [void]$attempts.Add([ordered]@{ entry = $entry; probe = $attempt })
    if ($attempt.parsed -and -not $attempt.error -and (@($attempt.parsed.modules | Where-Object { -not $_.available }).Count -eq 0)) { $selected = [ordered]@{ entry = $entry; probe = $attempt; fallback = $false }; break }
}

$status = $null
if ($selected) { $status = 'available' }
elseif ($AllowFallback) {
    $fallbackProbe = Invoke-ModuleProbe -Entry $fallbackEntry -ModuleNames $normalizedModules
    [void]$attempts.Add([ordered]@{ entry = $fallbackEntry; probe = $fallbackProbe; fallback = $true })
    if ($fallbackProbe.parsed -and -not $fallbackProbe.error -and (@($fallbackProbe.parsed.modules | Where-Object { -not $_.available }).Count -eq 0)) { $selected = [ordered]@{ entry = $fallbackEntry; probe = $fallbackProbe; fallback = $true }; $status = 'fallback-used' }
}
if (-not $status) {
    $parsedAttempts = @($attempts | Where-Object { $_.probe.parsed -and -not $_.probe.error })
    $status = if ($parsedAttempts.Count -gt 0) { 'unsupported' } elseif ($attempts.Count -eq 0) { 'backend-unavailable' } else { 'adapter-failed' }
}

$ownerProbe = $null; $ownerRun = $null
if ($selected -and $probePath) { $ownerProbe = Invoke-OwnerScript -Entry $selected.entry -Script $probePath -Arguments @() }
if ($selected -and $runPath) { $ownerRun = Invoke-OwnerScript -Entry $selected.entry -Script $runPath -Arguments $RunScriptArgument }

$executionStatus = if (-not $probePath -and -not $runPath) {
    'not-requested'
} elseif (-not $selected) {
    'not-run-capability-unavailable'
} else {
    $probeFailed = $ownerProbe -and $ownerProbe.exitCode -ne 0
    $runFailed = $ownerRun -and $ownerRun.exitCode -ne 0
    if ($probeFailed -and $runFailed) { 'probe-and-run-failed' }
    elseif ($probeFailed) { 'probe-failed' }
    elseif ($runFailed) { 'run-failed' }
    else { 'succeeded' }
}

$record = [ordered]@{
    schemaVersion = 2
    recordedAtUtc = $recordedAt
    status = $status
    executionStatus = $executionStatus
    requestedModules = $normalizedModules
    selected = if ($selected) { [ordered]@{ entry = $selected.entry; fallbackUsed = $selected.fallback; pythonVersion = $selected.probe.parsed.pythonVersion; modules = $selected.probe.parsed.modules; probeStdout = $selected.probe.stdout; probeStderr = $selected.probe.stderr; probeExitCode = $selected.probe.exitCode } } else { $null }
    attempts = @($attempts)
    ownerProbe = $ownerProbe
    ownerRun = $ownerRun
    fallbackReason = if ($selected -and $selected.fallback) { $FallbackReason.Trim() } else { $null }
    limitations = @('Runtime availability and process exit codes are not scientific conclusions.', 'No package installation or environment mutation was attempted.')
}
$json = $record | ConvertTo-Json -Depth 12
[IO.File]::WriteAllText($outputFull, $json, [Text.UTF8Encoding]::new($false))
Write-Output $json
if ($executionStatus -in @('probe-failed', 'run-failed', 'probe-and-run-failed')) { exit 5 }
switch ($status) {
    'available' { exit 0 }
    'fallback-used' { exit 0 }
    'unsupported' { exit 2 }
    'backend-unavailable' { exit 3 }
    'adapter-failed' { exit 4 }
    default { exit 4 }
}
