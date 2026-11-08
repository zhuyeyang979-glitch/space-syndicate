# Guarded migrated-host entry for the formal three-seat natural PVE acceptance.
[CmdletBinding()]
param(
    [string]$ProjectPath = (Split-Path -Parent $PSScriptRoot),
    [string]$StorageRoot = 'C:\SSDev',
    [string]$GodotPath = $env:V075_GODOT_PATH,
    [ValidateRange(600,86400)][int]$TimeoutSeconds = 2700,
    [ValidateRange(600,7200)][int]$LoopWallSeconds = 2400,
    [switch]$StaticOnly
)

$ErrorActionPreference = 'Stop'
$ProjectPath = (Resolve-Path -LiteralPath $ProjectPath -ErrorAction Stop).Path
$testSourcePath = Join-Path $ProjectPath 'tests\v076_natural_loop_playability_capture.gd'
$localEntryPath = Join-Path $ProjectPath 'tools\invoke_local_development.ps1'

if (-not (Test-Path -LiteralPath $testSourcePath -PathType Leaf)) {
    throw 'THREE_SEAT_NATURAL_PVE_TEST_SOURCE_MISSING'
}
if (-not (Test-Path -LiteralPath $localEntryPath -PathType Leaf)) {
    throw 'THREE_SEAT_NATURAL_PVE_LOCAL_ENTRY_MISSING'
}

if ($StaticOnly) {
    $tokens = $null
    $parseErrors = $null
    [void][Management.Automation.Language.Parser]::ParseFile(
        $PSCommandPath,
        [ref]$tokens,
        [ref]$parseErrors
    )
    if (@($parseErrors).Count -ne 0) {
        throw ('THREE_SEAT_NATURAL_PVE_LAUNCHER_PARSE_FAILED:' + (@($parseErrors) -join ';'))
    }
    $source = Get-Content -LiteralPath $testSourcePath -Raw
    $required = @(
        '_loop_players not in [3, 4, 8]',
        '--loop-min-maintenance',
        '--loop-speed',
        'Speed1xButton',
        '_loop_maintenance_gate_passed()',
        'normal_Input.parse_input_event',
        'normal_terminal_new_run',
        'direct_gameplay_command_count": 0',
        'admin_sample_accelerate_count": 0'
    )
    foreach ($marker in $required) {
        if (-not $source.Contains($marker)) {
            throw ('THREE_SEAT_NATURAL_PVE_REQUIRED_SOURCE_MARKER_MISSING:' + $marker)
        }
    }
    foreach ($forbidden in @('Speed4xButton', 'e:/spacesyndicatedata/evidence/', 'sample.accelerate', 'pressed.emit(')) {
        if ($source.ToLowerInvariant().Contains($forbidden.ToLowerInvariant())) {
            throw ('THREE_SEAT_NATURAL_PVE_FORBIDDEN_SOURCE_ROUTE:' + $forbidden)
        }
    }
    [ordered]@{
        status = 'PASS'
        engine_started = $false
        test_source = $testSourcePath
        players = 3
        ai_players = 2
        visible_speed = 1
        minimum_maintenance_cycles = 2
        normal_input_required = $true
        natural_terminal_required = $true
        second_game_required = $true
        human_green = $false
    } | ConvertTo-Json -Compress | Write-Output
    exit 0
}

$existingGodot = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^godot' })
if ($existingGodot.Count -ne 0) {
    throw ('THREE_SEAT_NATURAL_PVE_GODOT_ALREADY_RUNNING:' + (($existingGodot.Id | Sort-Object) -join ','))
}

Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
$layout = Get-SpaceSyndicateStorage `
    -ProjectPath $ProjectPath `
    -StorageRoot $StorageRoot `
    -ExpectedWriteGiB 1 `
    -TaskClass Standard

$runId = '{0}-{1}' -f (Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss-fff'), ([guid]::NewGuid().ToString('N').Substring(0,8))
$evidenceRoot = Join-Path $layout.Evidence ('three-seat-natural-pve\' + $runId)
$oldCaptureRoot = $env:V076_LOOP_CAPTURE_ROOT
$oldStorageRoot = $env:SPACE_SYNDICATE_STORAGE_ROOT
try {
    $env:SPACE_SYNDICATE_STORAGE_ROOT = $layout.Root
    $env:V076_LOOP_CAPTURE_ROOT = $evidenceRoot
    & $localEntryPath `
        -Action Test `
        -ProjectPath $ProjectPath `
        -StorageRoot $layout.Root `
        -ExpectedWriteGiB 1 `
        -TaskClass Standard `
        -TestScript 'res://tests/v076_natural_loop_playability_capture.gd' `
        -TestWindowMode Hidden `
        -EvidenceRoot $evidenceRoot `
        -GodotPath $GodotPath `
        -TimeoutSeconds $TimeoutSeconds `
        -EnsureImported `
        -ExpectedCompletionMarker 'V076_NATURAL_LOOP_PLAYABILITY_CAPTURE|status=PASS' `
        -TestArgument @(
            '--loop-mode=full_loop',
            '--loop-strategy=economy',
            '--loop-players=3',
            '--loop-speed=1',
            '--loop-min-maintenance=2',
            '--loop-max-batches=30',
            '--loop-phase-seconds=600',
            ('--loop-wall-seconds=' + $LoopWallSeconds),
            '--loop-still-images=false'
        )
} finally {
    $env:V076_LOOP_CAPTURE_ROOT = $oldCaptureRoot
    $env:SPACE_SYNDICATE_STORAGE_ROOT = $oldStorageRoot
}
