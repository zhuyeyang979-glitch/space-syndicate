param([Parameter(Mandatory)][ValidatePattern('^[a-z0-9-]+$')][string]$EvidenceName,[ValidateSet('1600x960','1280x800')][string]$Window='1600x960')
$env:TEMP='D:\DevStorage\temp\ae850e00e6a28132'
$env:TMP=$env:TEMP
[Console]::OutputEncoding=[Text.UTF8Encoding]::new($false)
$ErrorActionPreference='Stop'
$project='D:\ss-v076-generation9-platform-qualification-7a2e10c7-001'
$entry=Join-Path $project 'tools/invoke_local_development.ps1'
$evidence=Join-Path 'E:\SpaceSyndicateData\evidence\ae850e00e6a28132\combat-animation-20260930' $EvidenceName
$profile='E:\SpaceSyndicateData\profiles\ae850e00e6a28132\validation\natural-second-goods-138'
$check=(& $entry -Action Check -TaskClass Small -ExpectedWriteGiB .25 -EvidenceRoot $evidence -IsolatedUserDataRoot $profile|ConvertFrom-Json)
if(-not $check.Capacity.Ready){throw 'STORAGE_NOT_READY'}
if(Test-Path -LiteralPath $evidence){throw 'FRESH_EVIDENCE_REQUIRED'}
[IO.Directory]::CreateDirectory($evidence)|Out-Null
function Read-Sources {
 $names=@('v076_chapter_catalog.gd','v076_chapter_objective_adapter.gd','v076_chapter_second_revision1_compatibility.gd','v076_chapter_commodity_supply_profile.gd','v076_chapter_progress.gd','v076_chapter_coordinator.gd','v07_dbg_deck_core.gd','v07_unified_card_track_core.gd','v075_runtime_owner.gd','v075_application_flow.gd','v075_sample_game_screen.gd','v075_public_action_batch_core.gd','v07_asset_batch_core.gd','v076_commodity_runtime_core.gd','v076_commodity_install_authority_bridge.gd','v076_commodity_inventory_transaction.gd','v076_commodity_native_owner_facade.gd','v076_commodity_native_source_adapter.gd','v076_commodity_runtime_config.gd','v076_commodity_wire.gd','v076_commodity_chain_candidate_profile.gd','v076_chapter_selection_panel.gd')
 $files=@(Get-ChildItem -LiteralPath (Join-Path $project 'scripts') -Recurse -File | Where-Object {$names -contains $_.Name})
 $files+=Get-Item -LiteralPath (Join-Path $project 'tests/v076_natural_second_chapter_commodity_chain_capture.gd')
 $files+=Get-Item -LiteralPath (Join-Path $project 'tests/v076_natural_second_chapter_warehouse_resume_capture.gd')
 $files+=Get-Item -LiteralPath (Join-Path $project 'tools/development/run-natural-warehouse-candidate.ps1')
 return @($files|ForEach-Object {[pscustomobject]@{path=$_.FullName.Substring($project.Length+1);sha256=(Get-FileHash -LiteralPath $_.FullName).Hash;bytes=$_.Length}})
}
$before=Read-Sources
[IO.File]::WriteAllText((Join-Path $evidence 'source-binding-before.json'),(@{sources=$before;storage=$check;profile_prerequisite='copied original completed actual first-chapter save only; see natural-second-goods-138 real-progress-prerequisite.json';configuration=('actual Main chapter 2 revision 3 seed900626424 4p6 '+$Window+' ANGLE; completed Continue warehouse candidate');pixels='bounded actual stills only, no recording'}|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
$env:V076_CHAPTER_CAPTURE_ROOT=$evidence
$r=& $entry -Action Test -TaskClass Small -ExpectedWriteGiB .25 -TestScript 'res://tests/v076_natural_second_chapter_warehouse_resume_capture.gd' -TestWindowMode Hidden -EvidenceRoot $evidence -IsolatedUserDataRoot $profile -GodotPath 'C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7-stable_win64.exe' -TimeoutSeconds 660 -ExpectedCompletionMarker 'V076_NATURAL_SECOND_WAREHOUSE_RESUME|status=PASS' -TestArgument @('--rendering-method','gl_compatibility','--rendering-driver','opengl3_angle',("--loop-window="+$Window),'--loop-wall-seconds=600','--loop-phase-seconds=90','--loop-max-batches=12','--goods-max-preparation-batches=8','--loop-small-stills=true')
$code=$LASTEXITCODE
$o=($r -join "`n")|ConvertFrom-Json
$after=Read-Sources
[IO.File]::WriteAllText((Join-Path $evidence 'source-binding-after.json'),(@{sources=$after;unchanged=($before|ConvertTo-Json -Depth 5 -Compress) -ceq ($after|ConvertTo-Json -Depth 5 -Compress)}|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
$o|Select-Object status,duration_seconds,diagnostic_count,script_error_count,marker_found,run_id,stdout_log|ConvertTo-Json
exit $code