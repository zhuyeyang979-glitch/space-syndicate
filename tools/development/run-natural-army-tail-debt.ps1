param([Parameter(Mandatory)][ValidatePattern('^[a-z0-9-]+$')][string]$EvidenceName)
$env:TEMP='D:\DevStorage\temp\ae850e00e6a28132'
$env:TMP=$env:TEMP
[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)
$ErrorActionPreference='Stop'
$project='D:\ss-v076-generation9-platform-qualification-7a2e10c7-001'
$entry=Join-Path $project 'tools/invoke_local_development.ps1'
$evidence=Join-Path 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930' $EvidenceName
$profile=Join-Path 'E:\SpaceSyndicateData\profiles\ae850e00e6a28132\validation' $EvidenceName
$check=(& $entry -Action Check -ExpectedWriteGiB .25 -TaskClass Small -EvidenceRoot $evidence -IsolatedUserDataRoot $profile|ConvertFrom-Json)
if(-not $check.Capacity.Ready){throw 'STORAGE_NOT_READY'}
if(Test-Path -LiteralPath $evidence){throw 'FRESH_EVIDENCE_DIRECTORY_REQUIRED'}
[IO.Directory]::CreateDirectory($evidence)|Out-Null
function Save-Json([string]$Name,$Object){[IO.File]::WriteAllText((Join-Path $evidence $Name),($Object|ConvertTo-Json -Depth 10),[Text.UTF8Encoding]::new($false))}
function Read-Sources {
 $names=@('v07_dbg_deck_core.gd','v076_commodity_runtime_core.gd','v076_commodity_install_authority_bridge.gd','v076_commodity_inventory_transaction.gd','v076_commodity_native_owner_facade.gd','v076_commodity_native_source_adapter.gd','v076_commodity_runtime_config.gd','v076_commodity_wire.gd','v076_commodity_chain_candidate_profile.gd','semantic_wire_v1.gd','v075_runtime_owner.gd','v073_sample_runtime_owner.gd','v074_player_map_projection_adapter.gd','v074_planet_presentation_adapter_v1.gd','v074_runtime_owner.gd','v074_application_flow.gd','v075_application_flow.gd','v074_virtualized_target_rail.gd','v074_sample_game_screen.gd','v075_sample_game_screen.gd','v075_public_action_batch_core.gd','v074_facility_runtime_core.gd','v075_combat_projection_adapter.gd','v07_asset_batch_core.gd','v07_unified_card_track_core.gd','v073_playtest_telemetry_service.gd','v075_public_action_arrangement.gd','v076_map_projection_worker_job.gd','v076_player_snapshot_tail.gd','v076_frozen_native_read_context.gd','v074_warehouse_runtime_policy.gd','v07_canonical_data_codec.gd','v074_dynamic_map_ai_observation_adapter.gd','v076_primitive_operation_profile_merge.gd','planet_map_view.gd','planet_board.gd','planet_district_node.gd','v076_authority_state_codec.gd','v076_deterministic_kernel.gd','v074_shared_sushi_track_core.gd','v075_card_definition_registry.gd','v074_card_definition_registry.gd','v072_card_definition_registry.gd','v074_facility_type_registry.gd')
 $sources=@(Get-ChildItem -LiteralPath (Join-Path $project 'scripts') -Recurse -File|Where-Object{$names -contains $_.Name}|ForEach-Object{[pscustomobject]@{path=$_.FullName.Substring($project.Length+1);sha256=(Get-FileHash -LiteralPath $_.FullName).Hash;bytes=$_.Length}})
 $driver=Join-Path $project 'tests/v076_natural_combat_debt_recovery_capture.gd'
 $sources+=[pscustomobject]@{path='tests/v076_natural_combat_debt_recovery_capture.gd';sha256=(Get-FileHash -LiteralPath $driver).Hash;bytes=(Get-Item -LiteralPath $driver).Length}
 $ledger=Join-Path $project 'tests/v076_natural_combat_publication_ledger_profile.gd'
 $sources+=[pscustomobject]@{path='tests/v076_natural_combat_publication_ledger_profile.gd';sha256=(Get-FileHash -LiteralPath $ledger).Hash;bytes=(Get-Item -LiteralPath $ledger).Length}
 $base=Join-Path $project 'tests/v076_natural_combat_projection_sections_profile.gd'
 $sources+=[pscustomobject]@{path='tests/v076_natural_combat_projection_sections_profile.gd';sha256=(Get-FileHash -LiteralPath $base).Hash;bytes=(Get-Item -LiteralPath $base).Length}
 return $sources
}
function Read-Memory {
 return @{utc=[DateTime]::UtcNow.ToString('o');os=(Get-CimInstance Win32_OperatingSystem|Select-Object TotalVisibleMemorySize,FreePhysicalMemory,TotalVirtualMemorySize,FreeVirtualMemory);pagefile=(Get-CimInstance Win32_PageFileUsage|Select-Object AllocatedBaseSize,CurrentUsage,PeakUsage);godot=(Get-Process -ErrorAction SilentlyContinue|Where-Object {$_.ProcessName -like 'Godot*'}|Select-Object Id,WorkingSet64,PrivateMemorySize64)}
}
$before=Read-Sources
Save-Json 'source-binding-before.json' @{utc=[DateTime]::UtcNow.ToString('o');sources=$before;pixel_readback=$false;configuration='8 players / 16 regions / seed 900626424 / 1600x960 / ANGLE / per-process experimental worker opt-in';storage=$check}
Save-Json 'system-memory-before.json' (Read-Memory)
$env:V076_COMBAT_CAPTURE_ROOT=$evidence
$env:V076_COMBAT_NO_FRAME_READBACK='1'
$env:SPACE_SYNDICATE_EXPERIMENTAL_MAP_WORKER='1'
$r=& $entry -Action Test -TestScript 'res://tests/v076_natural_combat_debt_recovery_capture.gd' -TestWindowMode Hidden -ExpectedWriteGiB .25 -TaskClass Small -EvidenceRoot $evidence -IsolatedUserDataRoot $profile -GodotPath 'C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe' -TimeoutSeconds 780 -ExpectedCompletionMarker 'V076_NATURAL_COMBAT_ANIMATION_CAPTURE|status=PASS' -TestArgument @('--rendering-method','gl_compatibility','--rendering-driver','opengl3_angle')
$code=$LASTEXITCODE
$o=($r -join "`n")|ConvertFrom-Json
Save-Json 'system-memory-after.json' (Read-Memory)
$after=Read-Sources
Save-Json 'source-binding-after.json' @{utc=[DateTime]::UtcNow.ToString('o');sources=$after;unchanged=(ConvertTo-Json $before -Depth 5 -Compress) -ceq (ConvertTo-Json $after -Depth 5 -Compress)}
$o|Select-Object status,duration_seconds,diagnostic_count,script_error_count,marker_found,run_id,stdout_log|ConvertTo-Json
exit $code