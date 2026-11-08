#requires -Version 7.4
[CmdletBinding()]
param(
    [string]$GodotPath,
    [ValidateRange(0,4096)][double]$ExpectedWriteGiB = 2,
    [ValidateRange(0, 60)][int]$StartupProbeSeconds = 0,
    [ValidateSet('opengl3', 'opengl3_angle')][string]$RenderingDriver = 'opengl3',
    [switch]$SynchronousFallback
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# This optional entry inherits the real Main scene and changes only warehouse feedback.
# It supplies no test script,
# game configuration, saved match, seed, or command-line automation.
$projectRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force -ErrorAction Stop
$storage = Get-SpaceSyndicateStorage -ProjectPath $projectRoot -ExpectedWriteGiB $ExpectedWriteGiB

function New-GuardedDirectory {
    param([Parameter(Mandatory)][string]$Path)
    $checked = Assert-SpaceSyndicateOutputPath $Path
    if ((Test-Path -LiteralPath $checked) -and
        -not (Test-Path -LiteralPath $checked -PathType Container)) {
        throw "Playtest destination is not a directory: $checked"
    }
    [IO.Directory]::CreateDirectory($checked) | Out-Null
    Assert-SpaceSyndicateOutputPath $checked
}

# Saves/preferences persist in this dedicated local profile across launches.
# This optional entry reuses earned local-playtest chapter progress.
# Practice does not record chapter completion. Each run has distinct logs/temp.
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$profileRoot = New-GuardedDirectory (Join-Path $storage.Profile 'local-playtest')
$roamingPath = New-GuardedDirectory (Join-Path $profileRoot 'roaming')
$localPath = New-GuardedDirectory (Join-Path $profileRoot 'local')
$tempPath = New-GuardedDirectory (Join-Path $storage.Temp ('warehouse-practice\' + $runId))
$evidencePath = New-GuardedDirectory (Join-Path $storage.Evidence ('warehouse-practice\' + $runId))
$logPath = Assert-SpaceSyndicateOutputPath (Join-Path $evidencePath 'godot.log')
$manifestPath = Assert-SpaceSyndicateOutputPath (Join-Path $evidencePath 'launch.json')

function Get-Godot47GuiPath {
    param([string]$ExplicitPath)
    $candidates = [Collections.Generic.List[string]]::new()
    if ($ExplicitPath) {
        $candidates.Add($ExplicitPath)
    } else {
        foreach ($value in @($env:GODOT_47_EXE, $env:GODOT_LATEST_EXE, $env:GODOT_EXE)) {
            if ($value) { $candidates.Add($value) }
        }
        foreach ($commandName in @('godot4', 'godot')) {
            $command = Get-Command $commandName -CommandType Application -ErrorAction SilentlyContinue
            if ($command) { $candidates.Add($command.Source) }
        }
        # Search only Godot installation locations, never unrelated user folders.
        $packageRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages'
        if (Test-Path -LiteralPath $packageRoot -PathType Container) {
            foreach ($package in (Get-ChildItem -LiteralPath $packageRoot -Directory -Filter 'GodotEngine.GodotEngine_*')) {
                foreach ($file in (Get-ChildItem -LiteralPath $package.FullName -File -Filter 'Godot_v4.7*_win64.exe')) {
                    $candidates.Add($file.FullName)
                }
            }
        }
        foreach ($engineRoot in @((Join-Path $projectRoot 'tools\godot-4.7'), (Join-Path $env:LOCALAPPDATA 'Programs\Godot'))) {
            if (Test-Path -LiteralPath $engineRoot -PathType Container) {
                foreach ($file in (Get-ChildItem -LiteralPath $engineRoot -File -Filter 'Godot_v4.7*_win64.exe')) {
                    $candidates.Add($file.FullName)
                }
            }
        }
    }
    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if (-not [IO.Path]::IsPathFullyQualified($candidate)) { continue }
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
        $leaf = [IO.Path]::GetFileName($candidate)
        # Use the same named 4.7 GUI binary as the current validation environment.
        # A console executable, shell shim, or another engine version is rejected.
        if ($leaf -notmatch '^Godot_v4\.7(?:[-.].*)?_win64\.exe$') { continue }
        return (Resolve-Path -LiteralPath $candidate -ErrorAction Stop).Path
    }
    throw 'Godot 4.7 GUI executable was not found. Supply -GodotPath with an absolute Godot_v4.7*_win64.exe path. No game was started.'
}

$enginePath = Get-Godot47GuiPath $GodotPath
# Start-Process joins arguments on Windows. These paths cannot contain a quote;
# explicit quoting preserves spaces without invoking another command shell.
if ($projectRoot.Contains('"') -or $logPath.Contains('"')) { throw 'Unexpected quote in playtest path.' }
$arguments = @('--path', ('"' + $projectRoot + '"'), '--log-file', ('"' + $logPath + '"'),
    '--rendering-method', 'gl_compatibility', '--rendering-driver', $RenderingDriver,
    'res://scenes/candidates/V076WarehouseFeedbackMain.tscn')
# Candidate execution paths preserve the rules and are process-local.
# -SynchronousFallback is a reversible diagnostic fallback, not a game mode.
$candidateValue = if ($SynchronousFallback) { '0' } else { '1' }
$executionFlags = [ordered]@{
    SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER = $candidateValue
    SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING = $candidateValue
    SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING = $candidateValue
    V076_PARALLEL_PUBLIC_LANES_EXPERIMENT = $candidateValue
    SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING = $candidateValue
    V076_SCREEN_PROJECTION_STEPS = $candidateValue
    V076_MILITARY_CLAIM_SCOPED_WITHDRAWAL = $candidateValue
    V076_MILITARY_PROJECTION_CONTINUATION = $candidateValue
    SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE = '0'
    V076_MAP_MOTION_CPU_PROFILE = '0'
    # Qualified execution candidates; all preserve the existing gameplay rules.
    V076_KERNEL_COMPLETE_SUCCESS_VALIDATION = '1'
    V076_CARD_DETAIL_OWNED_CLOSE_PREFILTER = '1'
    V076_NATIVE_REGISTRATION_REUSE = '1'
    V076_MONSTER_MODE_SAME_CALL_STATE_READ = '1'
    # Slower or unqualified experiments stay explicitly off.
    V076_PLANET_STATIC_GEOMETRY_MEMO = '0'
    V076_MONSTER_SINGLE_CARD_PREBIND_BATCH = '0'
    V076_KERNEL_COMMAND_HASH_CHAIN_REUSE = '0'
    V076_NATIVE_PREPARE_LOCAL_READS = '0'
    V076_NATIVE_PREPARE_LOCAL_FULL_HASH = '0'
    V076_BOUNDED_PUBLIC_RAIL_RENDER = '0'
    V076_SINGLE_EMBEDDED_PLANET_PAYLOAD = '0'
    V076_STATIC_DISTRICT_NODE_REUSE = '0'
    # Planet substeps remain off: current 106/107 comparison did not qualify fluency.
    V076_PLANET_BOUNDED_UI_REFRESH = '0'
    V076_EXPANDED_PLAYFIELD_LAYOUT = '0'
}
$childEnvironment = @{
    APPDATA = $roamingPath
    LOCALAPPDATA = $localPath
    TEMP = $tempPath
    TMP = $tempPath
    NPM_CONFIG_CACHE = Join-Path $storage.Cache 'npm'
    PIP_CACHE_DIR = Join-Path $storage.Cache 'pip'
    UV_CACHE_DIR = Join-Path $storage.Cache 'uv'
}
foreach ($flagName in $executionFlags.Keys) { $childEnvironment[$flagName] = $executionFlags[$flagName] }
$launchRecord = [ordered]@{
    execution_flags = $executionFlags
    synchronous_fallback = [bool]$SynchronousFallback
    candidate_smoothness_accepted = $false
    entry = 'scenes/candidates/V076WarehouseFeedbackMain.tscn'
    project = $projectRoot
    engine = $enginePath
    renderer = "gl_compatibility/$RenderingDriver"
    log = $logPath
    profile = $profileRoot
    temp = $tempPath
    fallback_to_c = $false
    started_utc = [DateTime]::UtcNow.ToString('o')
    process_id = $null
    startup_probe_seconds = $StartupProbeSeconds
    state = 'starting'
}
$launchRecord | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
$game = Start-Process -FilePath $enginePath -WorkingDirectory $projectRoot -ArgumentList $arguments `
    -WindowStyle Normal -PassThru -Environment $childEnvironment
$launchRecord.process_id = $game.Id
$launchRecord.state = 'started'
$launchRecord | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
Write-Output "Space Syndicate Warehouse Practice started. PID: $($game.Id)"
Write-Output "Game log: $logPath"
Write-Output "Persistent playtest profile: $profileRoot"
Write-Output "Launch record: $manifestPath"

if ($StartupProbeSeconds -gt 0) {
    # Observe only the returned process. Leave a running game/editor untouched.
    $exited = $game.WaitForExit($StartupProbeSeconds * 1000)
    $game.Refresh()
    if ($exited) {
        $launchRecord.state = 'exited_during_startup_probe'
        $launchRecord.exit_code = $game.ExitCode
    } else {
        $launchRecord.state = 'running_after_startup_probe'
    }
    $launchRecord | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
    Write-Output "Startup observation: $($launchRecord.state)"
    if (Test-Path -LiteralPath $logPath -PathType Leaf) {
        Get-Content -LiteralPath $logPath -Tail 60 -Encoding utf8 | Write-Output
    }
    if ($exited -and $game.ExitCode -ne 0) {
        throw "The game exited during startup with code $($game.ExitCode). Inspect $logPath"
    }
}
