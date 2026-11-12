#requires -Version 7.4
[CmdletBinding()]
param(
    [string]$GodotPath,
    [ValidateRange(0,4096)][double]$ExpectedWriteGiB = 2,
    [ValidateRange(0, 60)][int]$StartupProbeSeconds = 0,
    [ValidateSet('opengl3', 'opengl3_angle')][string]$RenderingDriver = 'opengl3',
    [switch]$SynchronousFallback,
    [ValidateSet('hub', 'standard', 'economic_save', 'economic_save_gui_successor', 'warehouse_practice', 'combat_feedback', 'economic_save_dev')][string]$Route = 'hub',
    [ValidateSet('Normal', 'Hidden')][string]$WindowMode = 'Normal',
    [ValidateSet('1600x960', '1280x800')][string]$WindowSize = '1600x960',
    [string]$ValidationProfilesRoot = '',
    [string]$ReturnTicket = '',
    [switch]$WaitForExit
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# The Hub is a separate selector process. Game routes load their original Main
# directly, preserve profiles, and supply no test script/seed/card/asset injection.
if ($ReturnTicket -and -not $WaitForExit) { throw 'ReturnTicket requires WaitForExit.' }
if ($WindowMode -eq 'Hidden' -and -not $ValidationProfilesRoot) {
    throw 'Hidden launch requires an explicit isolated E validation profile root.'
}
$projectRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force -ErrorAction Stop
$storageOptions = @{}
$devProfileName = ''
if ($Route -eq 'economic_save_dev') {
    $requiredRoot = 'E:\SpaceSyndicateData'
    if ([string]::IsNullOrWhiteSpace($env:SPACE_SYNDICATE_STORAGE_ROOT)) {
        throw 'Current Economic Save requires E:\SpaceSyndicateData. Use Launch Current Economic Save.cmd.'
    }
    $approvedRoot = Assert-SpaceSyndicateOutputPath -Path $env:SPACE_SYNDICATE_STORAGE_ROOT -ApprovedRoot $requiredRoot
    if ($approvedRoot -ine $requiredRoot) {
        throw 'Current Economic Save requires the E:\SpaceSyndicateData root.'
    }
    $devManifestPath = Join-Path $projectRoot 'data\v076\native_run_candidate_sources_dev_v1.json'
    if (-not (Test-Path -LiteralPath $devManifestPath -PathType Leaf)) {
        throw 'Current Economic Save source manifest is missing.'
    }
    $devSourceFingerprint = (Get-FileHash -LiteralPath $devManifestPath -Algorithm SHA256).Hash
    # Lowercase unpadded Base32 keeps all 256 bits and leaves room for Godot's shader cache directories.
    $alphabet = 'abcdefghijklmnopqrstuvwxyz234567'
    $profileBuilder = [Text.StringBuilder]::new('s-', 54)
    $value = 0
    $bits = 0
    foreach ($byte in [Convert]::FromHexString($devSourceFingerprint)) {
        $value = ($value -shl 8) -bor $byte
        $bits += 8
        while ($bits -ge 5) {
            $bits -= 5
            [void]$profileBuilder.Append($alphabet[($value -shr $bits) -band 31])
        }
        $value = $value -band ((1 -shl $bits) - 1)
    }
    if ($bits -gt 0) {
        [void]$profileBuilder.Append($alphabet[($value -shl (5 - $bits)) -band 31])
    }
    $devProfileName = $profileBuilder.ToString()
    $storageOptions.StorageRoot = $requiredRoot
}
$storage = Get-SpaceSyndicateStorage -ProjectPath $projectRoot -ExpectedWriteGiB $ExpectedWriteGiB @storageOptions

function New-GuardedDirectory {
    param([Parameter(Mandatory)][string]$Path)
    $checked = Assert-SpaceSyndicateOutputPath -Path $Path -ApprovedRoot $storage.Root
    if ((Test-Path -LiteralPath $checked) -and
        -not (Test-Path -LiteralPath $checked -PathType Container)) {
        throw "Playtest destination is not a directory: $checked"
    }
    [IO.Directory]::CreateDirectory($checked) | Out-Null
    Assert-SpaceSyndicateOutputPath -Path $checked -ApprovedRoot $storage.Root
}

# Current Economic Save uses a profile keyed by its complete source manifest digest.
$routeProfiles = @{
    hub = 'hub-playtest-selector'
    standard = 'local-playtest'
    economic_save = 'native-save-candidate-playtest'
    economic_save_gui_successor = 'native-save-gui-successor-playtest'
    warehouse_practice = 'local-playtest'
    combat_feedback = 'local-playtest'
}
if ($Route -eq 'economic_save_dev') {
    $routeProfiles.economic_save_dev = $devProfileName
}
$routeEntries = @{
    hub = 'res://scenes/candidates/V076PlaytestHub.tscn'
    standard = 'res://scenes/main.tscn'
    economic_save = 'res://scenes/candidates/V076NativeEconomicSaveMain.tscn'
    economic_save_gui_successor = 'res://scenes/candidates/V076NativeEconomicSaveGuiSuccessorMain.tscn'
    economic_save_dev = 'res://scenes/candidates/V076NativeEconomicSaveDevMain.tscn'
    warehouse_practice = 'res://scenes/candidates/V076WarehouseFeedbackMain.tscn'
    combat_feedback = 'res://scenes/candidates/V076CombatFeedbackMain.tscn'
}
$entry = $routeEntries[$Route]
$profileBase = $storage.Profile
if ($ValidationProfilesRoot) {
    if (-not [IO.Path]::IsPathFullyQualified($ValidationProfilesRoot)) {
        throw 'ValidationProfilesRoot must be absolute.'
    }
    $checkedValidation = Assert-SpaceSyndicateOutputPath -Path $ValidationProfilesRoot -ApprovedRoot $storage.Root
    $validationNamespace = [IO.Path]::GetFullPath((Join-Path $storage.Profile 'validation')).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $checkedValidation = [IO.Path]::GetFullPath($checkedValidation).TrimEnd([IO.Path]::DirectorySeparatorChar)
    if (-not $checkedValidation.Equals($validationNamespace, [StringComparison]::OrdinalIgnoreCase) -and
        -not $checkedValidation.StartsWith($validationNamespace + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'ValidationProfilesRoot must remain under this project E profiles/validation namespace.'
    }
    if ($Route -eq 'economic_save_dev') {
        $checkedValidation = $validationNamespace + $checkedValidation.Substring($validationNamespace.Length)
    }
    $profileBase = New-GuardedDirectory $checkedValidation
}
$runId = [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$profileRoot = New-GuardedDirectory (Join-Path $profileBase $routeProfiles[$Route])
$roamingPath = if ($Route -eq 'economic_save_dev') {
    $profileRoot
} else {
    New-GuardedDirectory (Join-Path $profileRoot 'roaming')
}
$localPath = New-GuardedDirectory (Join-Path $profileRoot 'local')
$tempPath = New-GuardedDirectory (Join-Path $storage.Temp ('unified-playtest\' + $Route + '\' + $runId))
$evidencePath = New-GuardedDirectory (Join-Path $storage.Evidence ('unified-playtest\' + $Route + '\' + $runId))
$logPath = Assert-SpaceSyndicateOutputPath -Path (Join-Path $evidencePath 'godot.log') -ApprovedRoot $storage.Root
$manifestPath = Assert-SpaceSyndicateOutputPath -Path (Join-Path $evidencePath 'launch.json') -ApprovedRoot $storage.Root
# This project has no custom user-dir override; actual engine QA must confirm it.
$userDataRoot = Join-Path $roamingPath 'Godot\app_userdata\太空辛迪加'
$ticketPath = ''
if ($ReturnTicket) {
    if (-not [IO.Path]::IsPathFullyQualified($ReturnTicket)) { throw 'ReturnTicket must be absolute.' }
    $ticketPath = [IO.Path]::GetFullPath((Assert-SpaceSyndicateOutputPath -Path $ReturnTicket -ApprovedRoot $storage.Root))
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
    Assert-SpaceSyndicateOutputPath -Path $temporary -ApprovedRoot $storage.Root | Out-Null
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
$arguments += $entry

# Candidate execution paths preserve the rules and are process-local.
# -SynchronousFallback is a reversible diagnostic fallback, not a game mode.
$candidateValue = if ($SynchronousFallback) { '0' } else { '1' }
$executionFlags = [ordered]@{
    SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER = $candidateValue
    SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING = $candidateValue
    SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING = $candidateValue
    # Standard uses the stock scheduler while scoped region lanes await requalification.
    V076_PARALLEL_PUBLIC_LANES_EXPERIMENT = if ($Route -eq 'standard') { '0' } else { $candidateValue }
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
if ($Route -eq 'hub') {
    $childEnvironment.SPACE_SYNDICATE_STORAGE_ROOT = $storage.Root
    $childEnvironment.V076_UNIFIED_HUB_EVIDENCE_ROOT = $storage.Evidence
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
