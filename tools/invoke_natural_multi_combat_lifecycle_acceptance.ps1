# Guarded Godot 4.7 entry for two naturally-triggered combat windows and UI lifecycle.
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
$surfaceSourcePath = Join-Path $ProjectPath 'scripts\ui\v075\v075_combat_player_surface.gd'
$localEntryPath = Join-Path $ProjectPath 'tools\invoke_local_development.ps1'

foreach ($requiredPath in @($testSourcePath, $surfaceSourcePath, $localEntryPath)) {
    if (-not (Test-Path -LiteralPath $requiredPath -PathType Leaf)) {
        throw ('NATURAL_MULTI_COMBAT_REQUIRED_FILE_MISSING:' + $requiredPath)
    }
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
        throw ('NATURAL_MULTI_COMBAT_LAUNCHER_PARSE_FAILED:' + (@($parseErrors) -join ';'))
    }
    $testSource = Get-Content -LiteralPath $testSourcePath -Raw
    foreach ($marker in @(
        '--loop-require-multi-combat-lifecycle',
        'normal_combat_dock_automatic_popout',
        'normal_combat_shell_next_window',
        'normal_combat_shell_previous_window',
        'normal_combat_shell_popout',
        'normal_combat_pause_menu',
        'normal_combat_shell_close_window',
        'normal_combat_shell_reopen_window',
        'region_target_open',
        'settlement_open',
        'combat_and_target_reset'
    )) {
        if (-not $testSource.Contains($marker)) {
            throw ('NATURAL_MULTI_COMBAT_TEST_MARKER_MISSING:' + $marker)
        }
    }
    $surfaceSource = Get-Content -LiteralPath $surfaceSourcePath -Raw
    foreach ($path in @(
        'OverlayLayer/RegionPopup',
        'OverlayLayer/SettlementOverlay',
        'V073PlaytestQuestionnaire/QuestionnaireRoot'
    )) {
        if (-not $surfaceSource.Contains($path)) {
            throw ('NATURAL_MULTI_COMBAT_MODAL_MASK_MISSING:' + $path)
        }
    }
    foreach ($forbidden in @('Speed4xButton', 'e:/spacesyndicatedata/evidence/', 'sample.accelerate', 'pressed.emit(')) {
        if ($testSource.ToLowerInvariant().Contains($forbidden.ToLowerInvariant())) {
            throw ('NATURAL_MULTI_COMBAT_FORBIDDEN_ROUTE:' + $forbidden)
        }
    }
    [ordered]@{
        status = 'PASS'
        engine_started = $false
        main_scene = 'res://scenes/main.tscn'
        strategy = 'combat'
        players = 8
        visible_speed = 1
        natural_combat_windows_required = 2
        normal_input_required = $true
        fixture_receipt_count = 0
        direct_gameplay_command_count = 0
        direct_authority_state_write_count = 0
        human_green = $false
    } | ConvertTo-Json -Compress | Write-Output
    exit 0
}

$existingGodot = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^godot' })
if ($existingGodot.Count -ne 0) {
    throw ('NATURAL_MULTI_COMBAT_GODOT_ALREADY_RUNNING:' + (($existingGodot.Id | Sort-Object) -join ','))
}

Import-Module (Join-Path $PSScriptRoot 'local_storage_policy.psm1') -Force
$layout = Get-SpaceSyndicateStorage `
    -ProjectPath $ProjectPath `
    -StorageRoot $StorageRoot `
    -ExpectedWriteGiB 1 `
    -TaskClass Standard

$runId = '{0}-{1}' -f (Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss-fff'), ([guid]::NewGuid().ToString('N').Substring(0,8))
$evidenceRoot = Join-Path $layout.Evidence ('natural-multi-combat\' + $runId)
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
            '--loop-strategy=combat',
            '--loop-players=8',
            '--loop-speed=1',
            '--loop-min-maintenance=2',
            '--loop-max-batches=30',
            '--loop-phase-seconds=600',
            ('--loop-wall-seconds=' + $LoopWallSeconds),
            '--loop-require-multi-combat-lifecycle=true',
            '--loop-still-images=false'
        )
} finally {
    $env:V076_LOOP_CAPTURE_ROOT = $oldCaptureRoot
    $env:SPACE_SYNDICATE_STORAGE_ROOT = $oldStorageRoot
}
