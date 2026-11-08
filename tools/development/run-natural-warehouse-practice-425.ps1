[CmdletBinding()]
param(
    [string]$ProjectPath = 'D:\ss-v076-generation9-platform-qualification-7a2e10c7-001',
    [string]$PacketRoot = 'E:\SpaceSyndicateData\development\20261002\warehouse-main-practice-425-v2',
    [string]$GodotPath = 'C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe'
)
$ErrorActionPreference = 'Stop'
$taskEvidence = 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930\natural-warehouse-practice-overlay-425'
$taskProfile = 'E:\SpaceSyndicateData\profiles\ae850e00e6a28132\validation\natural-warehouse-practice-overlay-425'
$taskDriver = 'tests/v076_natural_warehouse_practice_overlay_capture.gd'
$taskEntry = Join-Path $ProjectPath 'tools/invoke_local_development.ps1'
$taskEncoding = [Text.UTF8Encoding]::new($false)
$taskSourcePaths = @(Get-Content -LiteralPath (Join-Path $PacketRoot 'source-root-dependencies.json') -Raw | ConvertFrom-Json)
$taskPrerequisite = Get-Content -LiteralPath (Join-Path $PacketRoot 'real-progress-prerequisite.json') -Raw | ConvertFrom-Json
function Write-TaskJson([string]$Path, $Value) {
    [IO.File]::WriteAllText($Path, ($Value | ConvertTo-Json -Depth 16), $taskEncoding)
}
function Read-TaskSources {
    @($taskSourcePaths | ForEach-Object {
        $sourcePath = Join-Path $ProjectPath $_
        $sourceItem = Get-Item -LiteralPath $sourcePath -ErrorAction Stop
        [pscustomobject]@{path=$_; bytes=$sourceItem.Length; sha256=(Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash}
    })
}
function Read-TaskProfile {
    @(Get-ChildItem -LiteralPath $taskProfile -Recurse -File -Filter '*.save' | ForEach-Object {
        [pscustomobject]@{path=$_.FullName.Substring($taskProfile.Length + 1); bytes=$_.Length; sha256=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash}
    } | Sort-Object path)
}
# Check before creation or launch; all task outputs stay under guarded E paths.
$guardText = (& $taskEntry -Action Check -TaskClass Small -ExpectedWriteGiB .25 -EvidenceRoot $taskEvidence -IsolatedUserDataRoot $taskProfile) -join "`n"
$guard = $guardText | ConvertFrom-Json
if (-not $guard.Capacity.Ready) { throw 'STORAGE_NOT_READY' }
if (Test-Path -LiteralPath $taskEvidence) { throw 'FRESH_EVIDENCE_DIRECTORY_REQUIRED' }
$candidateDriver = Join-Path $PacketRoot 'v076_natural_warehouse_practice_overlay_capture.gd'
if ((Get-FileHash -LiteralPath $candidateDriver).Hash -ne (Get-FileHash -LiteralPath (Join-Path $ProjectPath $taskDriver)).Hash) { throw 'ROOT_MCP_SELECTED_DRIVER_BYTE_MATCH_REQUIRED' }
if (@($taskPrerequisite).Count -ne 2) { throw 'EXACTLY_TWO_REAL_L1_SAVE_FILES_REQUIRED' }
foreach ($record in $taskPrerequisite) {
    if (-not $record.complete_byte_match -or $record.edited -or $record.original_real_run -ne 'natural-first-chapter-004-1600') { throw 'REAL_PROGRESS_PROVENANCE_REQUIRED' }
    if (-not $record.destination.StartsWith($taskProfile + '\', [StringComparison]::OrdinalIgnoreCase)) { throw 'PROFILE_COPY_OUTSIDE_FRESH_TASK_PROFILE' }
    foreach ($verifiedPath in @($record.source, $record.destination)) {
        $item = Get-Item -LiteralPath $verifiedPath -ErrorAction Stop
        if ($item.Length -ne 1888 -or (Get-FileHash -LiteralPath $verifiedPath).Hash -ne '3B4AB01FE258EADD1DCC3F04D6EE37F571B8C20894279550E2892559AEB75D0F') { throw 'REAL_L1_SAVE_SHA_OR_SIZE_CHANGED' }
    }
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($record.source)) -cne [Convert]::ToBase64String([IO.File]::ReadAllBytes($record.destination))) { throw 'REAL_PROGRESS_COPY_BYTES_CHANGED' }
}
$profileBefore = Read-TaskProfile
if ($profileBefore.Count -ne 2) { throw 'PRELAUNCH_PROFILE_MUST_CONTAIN_ONLY_TWO_ORIGINAL_SAVES' }
[IO.Directory]::CreateDirectory($taskEvidence) | Out-Null
Write-TaskJson (Join-Path $taskEvidence 'prelaunch-storage-guard.json') $guard
Write-TaskJson (Join-Path $taskEvidence 'real-progress-prerequisite.json') $taskPrerequisite
$sourceBefore = Read-TaskSources
$envValues = @{
    V076_CHAPTER_CAPTURE_ROOT=$taskEvidence
    V076_COMBAT_NO_FRAME_READBACK='1'
    V076_FACILITY_LIFECYCLE_TRACE='0'
    SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER='0'
    SPACE_SYNDICATE_EXPERIMENTAL_AI_TICK_PENDING='0'
    SPACE_SYNDICATE_EXPERIMENTAL_PRIVATE_DAMAGE_PENDING='0'
    V076_PARALLEL_PUBLIC_LANES_EXPERIMENT='0'
    SPACE_SYNDICATE_EXPERIMENTAL_BATCH_MAINTENANCE_PENDING='0'
}
$oldEnvironment = @{}
foreach ($name in $envValues.Keys) { $oldEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
$testArguments = @('--rendering-method','gl_compatibility','--rendering-driver','opengl3_angle','--pressure-warehouse=true','--loop-window=1280x800','--loop-wall-seconds=600','--loop-phase-seconds=90','--loop-small-stills=true')
Write-TaskJson (Join-Path $taskEvidence 'root-source-and-launch.json') @{
    schema='v076.warehouse_practice_425_rooted_source.v1'
    observed_utc=[DateTime]::UtcNow.ToString('o')
    sources=$sourceBefore; source_count=$sourceBefore.Count
    source_roots=@('scenes/main.tscn',$taskDriver,'tools/invoke_local_development.ps1','tools/invoke_godot_test.ps1','tools/local_storage_policy.psm1')
    inventory_method='explicit transitive res:// .gd/.tscn/.tres/.json references from current Main and inherited test chain; rooted reference set, not runtime loader-completeness proof'
    profile_before=$profileBefore
    scenario='actual Main / unlocked L2 warehouse_pressure_v1 / seed900631999 / map900626424 / 1280x800 / ANGLE'
    test_arguments=$testArguments; flags=$envValues
    native_gameplay_inputs_inherited=$true; observer_waits_only_at_original_paused_checkpoints=$true
    fixtures_or_progress_edits=0; expected_write_gib=.25; task_class='Small'; test_window_mode='Hidden'
    max_viewport_stills=3; per_frame_pixel_captures=0; status='RUN_REQUEST_PENDING'
}
$runExit = 1
$runFailure = $null
try {
    foreach ($name in $envValues.Keys) { [Environment]::SetEnvironmentVariable($name, $envValues[$name], 'Process') }
    $runnerOutput = & $taskEntry -Action Test -TaskClass Small -ExpectedWriteGiB .25 -TestScript ('res://' + $taskDriver) -TestWindowMode Hidden -EvidenceRoot $taskEvidence -IsolatedUserDataRoot $taskProfile -GodotPath $GodotPath -TimeoutSeconds 660 -ExpectedCompletionMarker 'V076_NATURAL_WAREHOUSE_PRESSURE|status=PASS' -TestArgument $testArguments
    $runExit = $LASTEXITCODE
    [IO.File]::WriteAllText((Join-Path $taskEvidence 'root-runner-console.json'), ($runnerOutput -join "`n"), $taskEncoding)
} catch {
    $runFailure = $_.Exception.Message
} finally {
    foreach ($name in $envValues.Keys) { [Environment]::SetEnvironmentVariable($name, $oldEnvironment[$name], 'Process') }
    $sourceAfter = Read-TaskSources
    $checks = @($sourceBefore | ForEach-Object {
        $beforeRow = $_
        $afterRow = $sourceAfter | Where-Object { $_.path -ceq $beforeRow.path } | Select-Object -First 1
        [pscustomobject]@{path=$beforeRow.path; before=$beforeRow.sha256; after=$afterRow.sha256; unchanged=($beforeRow.sha256 -ceq $afterRow.sha256 -and $beforeRow.bytes -eq $afterRow.bytes)}
    })
    Write-TaskJson (Join-Path $taskEvidence 'root-source-after.json') @{
        observed_utc=[DateTime]::UtcNow.ToString('o'); source_after=$sourceAfter; checks=$checks
        all_unchanged=(@($checks | Where-Object { -not $_.unchanged }).Count -eq 0)
        profile_after=(Read-TaskProfile); engine_exit_code=$runExit; runner_exception=$runFailure
    }
}
if ($runFailure) { throw $runFailure }
$result = Get-Content -LiteralPath (Join-Path $taskEvidence 'root-runner-console.json') -Raw | ConvertFrom-Json
$result | Select-Object run_id,status,duration_seconds,exit_code,script_error_count,diagnostic_count,marker_found,result_json | ConvertTo-Json
exit $runExit
