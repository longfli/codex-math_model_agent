Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$resolver = Join-Path $PSScriptRoot 'resolve_scheduled_cutoff.ps1'
$projector = Join-Path $PSScriptRoot 'project_effective_cutoff_to_run.ps1'
$fixtureRoot = Join-Path ([IO.Path]::GetTempPath()) ('run046-cutoff-fixture-' + [guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($fixtureRoot) | Out-Null
$control = Join-Path $fixtureRoot 'CONTROL.md'
$run = Join-Path $fixtureRoot 'RUN.md'

try {
    $fixture = @'
# Fixture
- 计划 cutoff：`scheduled-cutoff; identity=cutoff-fixture-001; kind=cutoff; authority=design-control:test; effective-at=2026-08-24T17:25:27+08:00; targets=Director,Open,Supervisor; state=scheduled`
- 生效 cutoff 事件：`none`
'@
    [IO.File]::WriteAllText($control,$fixture,[Text.UTF8Encoding]::new($false))
    $runFixture = @'
# RUN fixture
- 状态：`active`
- 启动阶段：`running`
- 稳定撤权/关闭事件：`none`
'@
    [IO.File]::WriteAllText($run,$runFixture,[Text.UTF8Encoding]::new($false))
    $before = [IO.File]::ReadAllText($control)

    $early = & $resolver -ControlPath $control -NowIso '2026-08-24T09:25:26+00:00' -Materialize | ConvertFrom-Json
    if ($early.status -ne 'not-due' -or $early.materialized) { throw 'Early wake did not return not-due.' }
    if ([IO.File]::ReadAllText($control) -ne $before) { throw 'Early wake modified CONTROL.' }

    $due = & $resolver -ControlPath $control -NowIso '2026-08-24T09:25:27+00:00' -Materialize | ConvertFrom-Json
    if ($due.status -ne 'effective' -or -not $due.materialized) { throw 'Exact cross-timezone boundary did not materialize.' }
    $once = [IO.File]::ReadAllText($control)
    if ($once -notmatch 'effective-cutoff; identity=cutoff-fixture-001' -or $once -notmatch 'materialized-at=2026-08-24T09:25:27\+00:00') {
        throw 'Materialized event lacks stable identity or exact materialization time.'
    }

    $projected = & $projector -ControlPath $control -RunPath $run | ConvertFrom-Json
    if ($projected.status -ne 'projected' -or $projected.identity -ne 'cutoff-fixture-001') { throw 'Effective cutoff was not projected into RUN.' }
    $runOnce = [IO.File]::ReadAllText($run)
    if ($runOnce -notmatch '稳定撤权/关闭事件：`cutoff-fixture-001; kind=cutoff;') { throw 'RUN lacks the stable terminal event identity.' }
    $projectedAgain = & $projector -ControlPath $control -RunPath $run | ConvertFrom-Json
    if ($projectedAgain.status -ne 'already-projected' -or [IO.File]::ReadAllText($run) -ne $runOnce) { throw 'RUN cutoff projection is not idempotent.' }

    $repeat = & $resolver -ControlPath $control -NowIso '2026-08-24T09:40:00+00:00' -Materialize | ConvertFrom-Json
    if ($repeat.status -ne 'already-effective' -or $repeat.materialized) { throw 'Repeated wake was not idempotent.' }
    if ([IO.File]::ReadAllText($control) -ne $once) { throw 'Repeated wake changed effective event.' }

    $closedRun = $runFixture.Replace('- 状态：`active`','- 状态：`stopped`').Replace('- 启动阶段：`running`','- 启动阶段：`closed`')
    [IO.File]::WriteAllText($run,$closedRun,[Text.UTF8Encoding]::new($false))
    $lateProjectionRejected = $false
    try { & $projector -ControlPath $control -RunPath $run | Out-Null }
    catch { $lateProjectionRejected = $_.Exception.Message -match 'before RUN closure' }
    if (-not $lateProjectionRejected) { throw 'Run-051-style closed RUN with terminal event none was not rejected.' }

    'Scheduled cutoff resolver and stable RUN terminal projection tests passed.'
}
finally {
    if (Test-Path -LiteralPath $fixtureRoot) { Remove-Item -LiteralPath $fixtureRoot -Recurse -Force }
}
