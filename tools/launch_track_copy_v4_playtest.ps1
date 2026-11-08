#requires -Version 7.4
[CmdletBinding()]
param(
    [string]$GodotPath,
    [ValidateRange(0,4096)][double]$ExpectedWriteGiB = 2,
    [ValidateRange(0, 60)][int]$StartupProbeSeconds = 0,
    [ValidateSet('opengl3', 'opengl3_angle')][string]$RenderingDriver = 'opengl3',
    [switch]$SynchronousFallback,
    [ValidateSet('hub', 'standard', 'economic_save', 'warehouse_practice', 'combat_feedback')][string]$Route = 'hub',
    [ValidateSet('Normal', 'Hidden')][string]$WindowMode = 'Normal',
    [ValidateSet('1600x960', '1280x800')][string]$WindowSize = '1600x960',
    [string]$ValidationProfilesRoot = '',
    [string]$ReturnTicket = '',
    [ValidateSet('0','1')][string]$TrackCopyReuse = '1',
    # Explicit diagnostic opt-in; the isolated Hub passes it to its child process.
    [ValidateSet('0','1')][string]$DiagnosticBoundaryProfile = $(if ($env:V076_DIAGNOSTIC_BOUNDARY_PROFILE -eq '1') { '1' } else { '0' }),
    [switch]$WaitForExit
)

Set-StrictMode -Version Latest
# User-approved isolated QA only. Ordinary candidate activation remains HOLD.
if (-not $ValidationProfilesRoot) {
    throw 'Track Copy V4 remains HOLD for normal play. Only an explicit isolated E validation profile may run this unqualified candidate.'
}
$ErrorActionPreference = 'Stop'

# The V4 Hub is a separate selector process. Every child cold-mounts the pinned pack.
# Logical Main paths remain exact; V4 profiles are isolated from old saves.
if ($ReturnTicket -and -not $WaitForExit) { throw 'ReturnTicket requires WaitForExit.' }
if ($WindowMode -eq 'Hidden' -and -not $ValidationProfilesRoot) {
    throw 'Hidden launch requires an explicit isolated E validation profile root.'
}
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

# Existing game-route profiles stay exact; only the selector receives a new one.
$routeProfiles = @{
    hub = 'track-copy-v4-hub-playtest-selector'
    standard = 'track-copy-v4-local-playtest'
    economic_save = 'track-copy-v4-native-save-candidate-playtest'
    warehouse_practice = 'track-copy-v4-local-playtest'
    combat_feedback = 'track-copy-v4-local-playtest'
}
$routeEntries = @{
    hub = 'res://scenes/candidates/V076PlaytestHub.tscn'
    standard = 'res://scenes/main.tscn'
    economic_save = 'res://scenes/candidates/V076NativeEconomicSaveMain.tscn'
    warehouse_practice = 'res://scenes/candidates/V076WarehouseFeedbackMain.tscn'
    combat_feedback = 'res://scenes/candidates/V076CombatFeedbackMain.tscn'
}
$entry = $routeEntries[$Route]
# Candidate-only cold overlay and separate persistent profiles; no legacy file rewrite.
$sourceVersion = 'Track Copy V4'
$packPath = 'E:/SpaceSyndicateData/evidence/ae850e00e6a28132/track-copy-candidate-20261005/track-copy-v4-candidate.pck'
$packSHA256 = 'b190ce5e63575ed17e68785e6f1c6e8506efb8678accbc9fbf54af6871400412'
$checkedPack = Assert-SpaceSyndicateOutputPath $packPath
if (-not (Test-Path -LiteralPath $checkedPack -PathType Leaf) -or (Get-FileHash -LiteralPath $checkedPack -Algorithm SHA256).Hash.ToLower() -ne $packSHA256) {
    throw 'V4 exact resource pack unavailable or modified; no old-source fallback.'
}
$profileBase = $storage.Profile
if ($ValidationProfilesRoot) {
    if (-not [IO.Path]::IsPathFullyQualified($ValidationProfilesRoot)) {
        throw 'ValidationProfilesRoot must be absolute.'
    }
    $checkedValidation = Assert-SpaceSyndicateOutputPath $ValidationProfilesRoot
    $validationNamespace = [IO.Path]::GetFullPath((Join-Path $storage.Profile 'validation')).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $checkedValidation = [IO.Path]::GetFullPath($checkedValidation).TrimEnd([IO.Path]::DirectorySeparatorChar)
    if (-not $checkedValidation.Equals($validationNamespace, [StringComparison]::OrdinalIgnoreCase) -and
        -not $checkedValidation.StartsWith($validationNamespace + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'ValidationProfilesRoot must remain under this project E profiles/validation namespace.'
    }
    $profileBase = New-GuardedDirectory $checkedValidation
}
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$profileRoot = New-GuardedDirectory (Join-Path $profileBase $routeProfiles[$Route])
$roamingPath = New-GuardedDirectory (Join-Path $profileRoot 'roaming')
$localPath = New-GuardedDirectory (Join-Path $profileRoot 'local')
$tempPath = New-GuardedDirectory (Join-Path $storage.Temp ('unified-playtest\' + $Route + '\' + $runId))
$evidencePath = New-GuardedDirectory (Join-Path $storage.Evidence ('unified-playtest\' + $Route + '\' + $runId))
$logPath = Assert-SpaceSyndicateOutputPath (Join-Path $evidencePath 'godot.log')
$manifestPath = Assert-SpaceSyndicateOutputPath (Join-Path $evidencePath 'launch.json')
# This project has no custom user-dir override; actual engine QA must confirm it.
$userDataRoot = Join-Path $roamingPath 'Godot\app_userdata\太空辛迪加'
$ticketPath = ''
if ($ReturnTicket) {
    if (-not [IO.Path]::IsPathFullyQualified($ReturnTicket)) { throw 'ReturnTicket must be absolute.' }
    $ticketPath = [IO.Path]::GetFullPath((Assert-SpaceSyndicateOutputPath $ReturnTicket))
    $evidenceNamespace = [IO.Path]::GetFullPath($storage.Evidence).TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    if (-not $ticketPath.StartsWith($evidenceNamespace, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetExtension($ticketPath) -ne '.json' -or (Test-Path -LiteralPath $ticketPath)) {
        throw 'ReturnTicket must be a new unique JSON file beneath this project E evidence root.'
    }
    New-GuardedDirectory ([IO.Path]::GetDirectoryName($ticketPath)) | Out-Null
}

function Write-OwnedReturnTicket {
    param([Parameter(Mandatory)][string]$State, [AllowNull()][object]$ProcessId,
        [AllowNull()][object]$ExitCode = $null, [string]$Reason = '')
    if (-not $ticketPath) { return }
    if (Test-Path -LiteralPath $ticketPath) {
        # Allow an atomic sibling rename while another reader holds this ticket.
        $share = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete
        $ticketReader = [IO.FileStream]::new($ticketPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
        try {
            if ($ticketReader.Length -lt 1 -or $ticketReader.Length -gt 16384) { throw 'Return ticket ownership bytes invalid.' }
            $reader = [IO.StreamReader]::new($ticketReader, [Text.UTF8Encoding]::new($false, $true), $false, 4096, $true)
            try { $ticketText = $reader.ReadToEnd() } finally { $reader.Dispose() }
        } finally { $ticketReader.Dispose() }
        $previous = $ticketText | ConvertFrom-Json -ErrorAction Stop
        if ($previous.schema -ne 'v076.unified_playtest_return.v1' -or $previous.run_id -ne $runId -or
            $previous.launcher_pid -ne $PID -or $previous.route -ne $Route) {
            throw 'Return ticket is not owned by this launcher. It was not changed.'
        }
    }
    $record = [ordered]@{
        candidate_source_version = $sourceVersion; candidate_pack_sha256 = $packSHA256
        schema = 'v076.unified_playtest_return.v1'; state = $State; run_id = $runId
        route = $Route; launcher_pid = $PID; process_id = $ProcessId; exit_code = $ExitCode
        profile = $profileRoot; profile_name = $routeProfiles[$Route]; entry = $entry
        log = $logPath; manifest = $manifestPath; evidence_root = $evidencePath; UserDataRoot = $userDataRoot; user_data_root = $userDataRoot
        capacity = $storage.Capacity; execution_flags = $executionFlags
        renderer = "gl_compatibility/$RenderingDriver"; expected_write_gib = $ExpectedWriteGiB
        window_mode = $WindowMode; window_size = $WindowSize
        validation_profile = [bool]$ValidationProfilesRoot; reason = $Reason
        updated_utc = [DateTime]::UtcNow.ToString('o')
        owns_only_created_game_process = $true
    }
    $bytes = [Text.UTF8Encoding]::new($false).GetBytes(($record | ConvertTo-Json -Depth 8))
    if ($bytes.Length -gt 16384) { throw 'Return ticket exceeded its bounded public schema.' }
    $temporary = $ticketPath + '.pending-' + $runId + '.tmp'
    Assert-SpaceSyndicateOutputPath $temporary | Out-Null
    $stream = [IO.FileStream]::new($temporary, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write, [IO.FileShare]::None)
    try { $stream.Write($bytes, 0, $bytes.Length); $stream.Flush($true) } finally { $stream.Dispose() }
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($temporary)) -cne [Convert]::ToBase64String($bytes)) {
        throw 'Return ticket temporary byte readback failed.'
    }
    if (Test-Path -LiteralPath $ticketPath) {
        [IO.File]::Move($temporary, $ticketPath, $true)
    } else {
        [IO.File]::Move($temporary, $ticketPath, $false)
    }
}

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
    '--rendering-method', 'gl_compatibility', '--rendering-driver', $RenderingDriver)
$arguments += @('--windowed', '--resolution', $WindowSize)
if ($WindowMode -eq 'Hidden') { $arguments += @('--position', '-32000,-32000', '--single-window') }
$arguments += @('--script', 'res://candidates/track_copy_v4/track_copy_v4_bootstrap.gd')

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
    SPACE_SYNDICATE_DIAGNOSTIC_BOUNDARY_PROFILE = $DiagnosticBoundaryProfile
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
    V076_NATIVE_TRACK_FINGERPRINT_SINGLE_DETACH = '0'
    V076_TRACK_FINGERPRINT_OWNED_COPY_REUSE = $TrackCopyReuse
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
    V076_DIAGNOSTIC_BOUNDARY_PROFILE = $DiagnosticBoundaryProfile
    NPM_CONFIG_CACHE = Join-Path $storage.Cache 'npm'
    PIP_CACHE_DIR = Join-Path $storage.Cache 'pip'
    UV_CACHE_DIR = Join-Path $storage.Cache 'uv'
}
foreach ($flagName in $executionFlags.Keys) { $childEnvironment[$flagName] = $executionFlags[$flagName] }
$childEnvironment.V076_TRACK_COPY_PACK = $packPath
$childEnvironment.V076_TRACK_COPY_PACK_SHA256 = $packSHA256
$childEnvironment.V076_TRACK_COPY_ENTRY = $entry
if ($Route -eq 'hub') {
    $childEnvironment.V076_UNIFIED_HUB_EVIDENCE = $evidencePath
    $childEnvironment.V076_UNIFIED_HUB_PWSH = (Get-Process -Id $PID -ErrorAction Stop).Path
    $childEnvironment.V076_UNIFIED_HUB_VALIDATION_ROOT = if ($ValidationProfilesRoot) { $profileBase } else { '' }
    $childEnvironment.V076_UNIFIED_HUB_WINDOW_MODE = $WindowMode
    $childEnvironment.V076_UNIFIED_HUB_WINDOW_SIZE = $WindowSize
    $childEnvironment.V076_UNIFIED_HUB_EXPECTED_WRITE_GIB = $ExpectedWriteGiB.ToString('R', [Globalization.CultureInfo]::InvariantCulture)
    $childEnvironment.V076_UNIFIED_HUB_RENDERING_DRIVER = $RenderingDriver
    $childEnvironment.V076_UNIFIED_HUB_SYNCHRONOUS_FALLBACK = if ($SynchronousFallback) { '1' } else { '0' }

}

$launchRecord = [ordered]@{
    candidate_source_version = $sourceVersion
    candidate_pack_sha256 = $packSHA256
    execution_flags = $executionFlags
    synchronous_fallback = [bool]$SynchronousFallback
    candidate_smoothness_accepted = $false
    entry = $entry.Substring(6)
    route = $Route
    window_mode = $WindowMode
    window_size = $WindowSize
    validation_profile = [bool]$ValidationProfilesRoot
    user_data_root = $userDataRoot
    return_ticket = $ticketPath
    capacity = $storage.Capacity
    expected_write_gib = $ExpectedWriteGiB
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
$launchRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
Write-OwnedReturnTicket -State 'starting' -ProcessId $null
try {
    $game = Start-Process -FilePath $enginePath -WorkingDirectory $projectRoot -ArgumentList $arguments `
        -WindowStyle $WindowMode -PassThru -Environment $childEnvironment
} catch {
    $launchRecord.state = 'launch_failed'
    $launchRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
    Write-OwnedReturnTicket -State 'failed' -ProcessId $null -Reason 'game_process_launch_failed'
    throw
}
$launchRecord.process_id = $game.Id
$launchRecord.state = 'started'
$launchRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
Write-OwnedReturnTicket -State 'started' -ProcessId $game.Id
Write-Output "Space Syndicate route $Route started. PID: $($game.Id)"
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
    $launchRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
    Write-Output "Startup observation: $($launchRecord.state)"
    if (Test-Path -LiteralPath $logPath -PathType Leaf) {
        Get-Content -LiteralPath $logPath -Tail 60 -Encoding utf8 | Write-Output
    }
    if ($exited -and $game.ExitCode -ne 0) {
        if ($WaitForExit) {
            Write-OwnedReturnTicket -State 'returned' -ProcessId $game.Id -ExitCode $game.ExitCode -Reason 'game_exited_during_startup_probe'
        }
        throw "The game exited during startup with code $($game.ExitCode). Inspect $logPath"
    }
}

if ($WaitForExit) {
    # Wait only for the Process returned by our own Start-Process. Never kill,
    # close, switch profiles of, or enumerate another user's game/editor.
    while (-not $game.WaitForExit(1000)) { }
    $game.Refresh()
    $launchRecord.state = 'returned'
    $launchRecord.exit_code = $game.ExitCode
    $launchRecord.returned_utc = [DateTime]::UtcNow.ToString('o')
    $launchRecord | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
    Write-OwnedReturnTicket -State 'returned' -ProcessId $game.Id -ExitCode $game.ExitCode -Reason 'owned_game_exited'
    Write-Output "Owned route process exited; selector may be shown again. Exit code: $($game.ExitCode)"
}
